"""将 Markdown 论文转换为 Word 文档"""
import re
from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn

# 匹配 $...$ 或 **...** 的 tokenizer
TOKEN_RE = re.compile(r'(\$[^$]+\$|\*\*[^*]+\*\*)')

def add_formatted_run(paragraph, text, font_size=11, font_name='宋体', bold=False, italic=False, color=None):
    """向段落添加一段格式化文本"""
    run = paragraph.add_run(text)
    run.bold = bold
    run.italic = italic
    run.font.name = font_name
    run._element.rPr.rFonts.set(qn('w:eastAsia'), font_name)
    run.font.size = Pt(font_size)
    if color:
        run.font.color.rgb = color
    return run

def add_formatted_text(paragraph, text, font_size=11, base_font='宋体'):
    """解析文本中的 $...$ 和 **...** 标记, 分段添加到段落"""
    parts = TOKEN_RE.split(text)
    for part in parts:
        if part.startswith('$') and part.endswith('$'):
            add_formatted_run(paragraph, part[1:-1], font_size, 'Cambria Math', italic=True)
        elif part.startswith('**') and part.endswith('**'):
            add_formatted_run(paragraph, part[2:-2], font_size, base_font, bold=True)
        else:
            add_formatted_run(paragraph, part, font_size, base_font)

def add_formatted_paragraph(doc, text, font_size=11, alignment=None):
    """添加带格式的段落"""
    p = doc.add_paragraph()
    p.paragraph_format.space_after = Pt(6)
    if alignment is not None:
        p.alignment = alignment
    add_formatted_text(p, text, font_size)
    return p

def add_heading_styled(doc, text, level):
    """添加自定义标题"""
    sizes = {0: 18, 1: 15, 2: 13, 3: 12}
    p = doc.add_paragraph()
    if level == 0:
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER

    # 标题中移除 ** 标记, 统一加粗
    clean_text = text.replace('**', '')
    add_formatted_run(p, clean_text, sizes.get(level, 12), '黑体', bold=True)

    p.paragraph_format.space_before = Pt(12)
    p.paragraph_format.space_after = Pt(6)
    return p

def add_table_from_md(doc, lines, start_idx):
    """解析 Markdown 表格并添加到 Word 文档"""
    table_lines = []
    i = start_idx
    while i < len(lines) and '|' in lines[i]:
        table_lines.append(lines[i])
        i += 1

    if len(table_lines) < 2:
        return i

    rows = []
    for tl in table_lines:
        cells = [c.strip() for c in tl.split('|')]
        cells = [c for c in cells if c and not re.match(r'^:?-+:?$', c)]
        if cells:
            rows.append(cells)

    if len(rows) < 2:
        return i

    n_cols = max(len(r) for r in rows)
    table = doc.add_table(rows=len(rows), cols=n_cols, style='Table Grid')
    table.alignment = WD_TABLE_ALIGNMENT.CENTER

    for r_idx, row_data in enumerate(rows):
        for c_idx, cell_text in enumerate(row_data):
            if c_idx < n_cols:
                cell = table.rows[r_idx].cells[c_idx]
                cell.text = ''
                p = cell.paragraphs[0]
                # 单元格内也处理 ** 和 $ 标记
                add_formatted_text(p, cell_text, font_size=9)
                # 表头加粗
                if r_idx == 0:
                    for run in p.runs:
                        run.bold = True
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER

    doc.add_paragraph()
    return i

def add_code_block(doc, code_lines):
    """添加代码块"""
    for line in code_lines:
        p = doc.add_paragraph()
        add_formatted_run(p, line, font_size=8, font_name='Consolas', color=RGBColor(0x33, 0x33, 0x33))
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.space_before = Pt(0)
    doc.add_paragraph()

def convert_md_to_docx(md_path, docx_path):
    doc = Document()

    section = doc.sections[0]
    section.page_width = Cm(21)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(2.54)
    section.bottom_margin = Cm(2.54)
    section.left_margin = Cm(3.17)
    section.right_margin = Cm(3.17)

    with open(md_path, 'r', encoding='utf-8') as f:
        lines = f.readlines()

    i = 0
    while i < len(lines):
        line = lines[i].rstrip()

        if not line:
            i += 1
            continue

        # 代码块
        if line.startswith('```'):
            code_lines = []
            i += 1
            while i < len(lines) and not lines[i].rstrip().startswith('```'):
                code_lines.append(lines[i].rstrip())
                i += 1
            i += 1
            add_code_block(doc, code_lines)
            continue

        # 标题
        h_match = re.match(r'^(#{1,4})\s+(.*)', line)
        if h_match:
            level = len(h_match.group(1)) - 1
            heading_text = h_match.group(2)
            add_heading_styled(doc, heading_text, level)
            i += 1
            continue

        # 表格
        if '|' in line and i+1 < len(lines) and re.match(r'^[\|\s\-:]+$', lines[i+1].rstrip()):
            i = add_table_from_md(doc, lines, i)
            continue

        # 水平线
        if re.match(r'^---+$', line):
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(6)
            p.paragraph_format.space_after = Pt(6)
            i += 1
            continue

        # 普通段落 (列表项也作为普通段落处理)
        add_formatted_paragraph(doc, line, font_size=11)
        i += 1

    doc.save(docx_path)
    print(f'Word 文档已保存到: {docx_path}')

if __name__ == '__main__':
    import os
    base = os.path.dirname(os.path.abspath(__file__))
    md_file = os.path.join(base, '论文_烟幕干扰弹投放策略.md')
    docx_file = os.path.join(base, '论文_烟幕干扰弹投放策略.docx')
    convert_md_to_docx(md_file, docx_file)
