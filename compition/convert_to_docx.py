"""将 problem1_semi.md 转为 Word 文档 (.docx)"""
import re
from docx import Document
from docx.shared import Pt, Inches, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn

doc = Document()

# 页面设置
style = doc.styles['Normal']
font = style.font
font.name = '宋体'
font.size = Pt(12)
style.element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')

# 设置默认段落间距
pf = style.paragraph_format
pf.space_before = Pt(0)
pf.space_after = Pt(0)
pf.line_spacing = 1.5

def add_heading_custom(text, level):
    """添加标题，黑体"""
    h = doc.add_heading(text, level=level)
    for run in h.runs:
        run.font.name = '黑体'
        run._element.rPr.rFonts.set(qn('w:eastAsia'), '黑体')
        if level == 0:
            run.font.size = Pt(16)
        elif level == 1:
            run.font.size = Pt(14)
        elif level == 2:
            run.font.size = Pt(13)
        elif level == 3:
            run.font.size = Pt(12)
    return h

def add_para_bold_prefix(prefix, rest):
    """加粗前缀 + 普通文本段落"""
    p = doc.add_paragraph()
    run_b = p.add_run(prefix)
    run_b.bold = True
    run_b.font.name = '宋体'
    run_b._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
    run_b.font.size = Pt(12)
    run_n = p.add_run(rest)
    run_n.font.name = '宋体'
    run_n._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
    run_n.font.size = Pt(12)
    return p

def add_para(text):
    """普通段落"""
    p = doc.add_paragraph()
    run = p.add_run(text)
    run.font.name = '宋体'
    run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
    run.font.size = Pt(12)
    return p

def add_rich_para(segments):
    """富文本段落，segments = [(text, bold, italic), ...]"""
    p = doc.add_paragraph()
    for text, bold, italic in segments:
        run = p.add_run(text)
        run.bold = bold
        run.italic = italic
        run.font.name = '宋体'
        run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
        run.font.size = Pt(12)
    return p

def parse_inline(text):
    """解析行内格式: **粗体**, *斜体*, $行内公式$ """
    segments = []
    pattern = re.compile(r'(\*\*(.+?)\*\*|\*(.+?)\*|\$(.+?)\$|\[TODO:(.+?)\])')
    last = 0
    for m in pattern.finditer(text):
        if m.start() > last:
            segments.append((text[last:m.start()], False, False))
        if m.group(2):  # **bold**
            segments.append((m.group(2), True, False))
        elif m.group(3):  # *italic*
            segments.append((m.group(3), False, True))
        elif m.group(4):  # $math$
            segments.append((m.group(4), False, True))  # 用斜体表示公式
        elif m.group(5):  # [TODO:...]
            segments.append((f'[TODO: {m.group(5)}]', True, False))
        last = m.end()
    if last < len(text):
        segments.append((text[last:], False, False))
    return segments

def handle_math_para(text):
    """处理包含大量$公式$的段落，将公式设为斜体"""
    p = doc.add_paragraph()
    # 简单拆分 $$...$$ 和 $...$
    parts = re.split(r'(\$\$.*?\$\$|\$.*?\$)', text)
    for part in parts:
        if part.startswith('$$') and part.endswith('$$'):
            run = p.add_run(part[2:-2])
            run.italic = True
            run.font.name = 'Times New Roman'
            run.font.size = Pt(12)
        elif part.startswith('$') and part.endswith('$'):
            run = p.add_run(part[1:-1])
            run.italic = True
            run.font.name = 'Times New Roman'
            run.font.size = Pt(12)
        else:
            run = p.add_run(part)
            run.font.name = '宋体'
            run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
            run.font.size = Pt(12)
    return p

def add_math_paragraph(text):
    """添加含公式的段落"""
    return handle_math_para(text)

def add_table(headers, rows, col_widths=None):
    """添加表格"""
    table = doc.add_table(rows=1 + len(rows), cols=len(headers))
    table.style = 'Table Grid'
    table.alignment = WD_TABLE_ALIGNMENT.CENTER

    # 表头
    for j, h in enumerate(headers):
        cell = table.rows[0].cells[j]
        cell.text = ''
        p = cell.paragraphs[0]
        run = p.add_run(h.strip())
        run.bold = True
        run.font.name = '宋体'
        run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
        run.font.size = Pt(10)
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER

    # 数据行
    for i, row in enumerate(rows):
        for j, val in enumerate(row):
            cell = table.rows[i+1].cells[j]
            cell.text = ''
            p = cell.paragraphs[0]
            run = p.add_run(str(val).strip())
            run.font.name = '宋体'
            run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
            run.font.size = Pt(10)
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER

    doc.add_paragraph()  # 表后空行
    return table

# ============================================================
# 解析 Markdown 并生成 Word
# ============================================================
with open('chapters/problem_full.md', 'r', encoding='utf-8') as f:
    lines = f.readlines()

i = 0
in_table = False
table_lines = []
in_code = False

while i < len(lines):
    line = lines[i].rstrip()

    # 跳过代码块
    if line.startswith('```'):
        in_code = not in_code
        i += 1
        continue

    if in_code:
        i += 1
        continue

    # 表格处理
    if '|' in line and line.strip().startswith('|'):
        if not in_table:
            in_table = True
            table_lines = []
        table_lines.append(line)
        i += 1
        continue
    elif in_table:
        # 表格结束，处理表格
        in_table = False
        # 解析表格
        rows_data = []
        for tl in table_lines:
            cells = [c.strip() for c in tl.split('|')[1:-1]]  # 去掉首尾空
            rows_data.append(cells)

        if len(rows_data) >= 2:
            # 检查是否有分隔行
            if all(re.match(r'^:?-+:?$', c) for c in rows_data[1]):
                headers = rows_data[0]
                data = rows_data[2:]
            else:
                headers = rows_data[0]
                data = rows_data[1:]
            add_table(headers, data)
        table_lines = []
        # 不增加 i，继续处理当前行
        continue

    # 空行
    if not line:
        i += 1
        continue

    # 标题
    if line.startswith('# ') and not line.startswith('## '):
        add_heading_custom(line[2:], level=0)
    elif line.startswith('## '):
        add_heading_custom(line[3:], level=1)
    elif line.startswith('### '):
        add_heading_custom(line[4:], level=2)

    # 水平线
    elif line.strip() == '---':
        doc.add_paragraph('_' * 60)

    # 数学公式块 $$...$$
    elif line.strip().startswith('$$') and line.strip().endswith('$$'):
        p = doc.add_paragraph()
        run = p.add_run(line.strip()[2:-2])
        run.italic = True
        run.font.name = 'Times New Roman'
        run.font.size = Pt(12)
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER

    # 带编号的公式 (4.x.x)
    elif re.match(r'^\$\$.*\\quad.*\(\d', line.strip()):
        p = doc.add_paragraph()
        run = p.add_run(line.strip()[2:].rstrip('$$'))
        run.italic = True
        run.font.name = 'Times New Roman'
        run.font.size = Pt(12)
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER

    # 含行内公式的普通文本
    elif '$' in line:
        add_math_paragraph(line)

    # 列表项
    elif line.strip().startswith('- ') or line.strip().startswith('* '):
        text = line.strip()[2:]
        p = doc.add_paragraph(style='List Bullet')
        # 清除默认run并添加
        for run_obj in p.runs:
            run_obj.text = ''
        run = p.add_run(text)
        run.font.name = '宋体'
        run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
        run.font.size = Pt(12)

    # 数字列表
    elif re.match(r'^\d+\.\s', line.strip()):
        text = line.strip()
        p = doc.add_paragraph(style='List Number')
        for run_obj in p.runs:
            run_obj.text = ''
        run = p.add_run(text)
        run.font.name = '宋体'
        run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
        run.font.size = Pt(12)

    # 加粗前缀 **xxx**： 或 **xxx**:
    elif re.match(r'^\*\*.+?\*\*[：:]', line):
        m = re.match(r'^\*\*(.+?)\*\*[：:](.*)', line)
        if m:
            add_para_bold_prefix(m.group(1) + '：', m.group(2))
        else:
            add_math_paragraph(line)

    # 加粗段落标题
    elif line.strip().startswith('**') and line.strip().endswith('**'):
        text = line.strip()[2:-2]
        p = doc.add_paragraph()
        run = p.add_run(text)
        run.bold = True
        run.font.name = '黑体'
        run._element.rPr.rFonts.set(qn('w:eastAsia'), '黑体')
        run.font.size = Pt(12)

    # [TODO:...] 标注
    elif '[TODO:' in line:
        p = doc.add_paragraph()
        # 用红色标注 TODO
        parts = line.split('[TODO:', 1)
        if parts[0]:
            run = p.add_run(parts[0])
            run.font.name = '宋体'
            run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
            run.font.size = Pt(12)
        todo_text = '[TODO: ' + parts[1] if len(parts) > 1 else line
        run = p.add_run(todo_text)
        run.bold = True
        run.font.color.rgb = RGBColor(200, 0, 0)
        run.font.name = '宋体'
        run._element.rPr.rFonts.set(qn('w:eastAsia'), '宋体')
        run.font.size = Pt(12)

    # 普通段落
    else:
        add_math_paragraph(line)

    i += 1

# 保存
output_path = 'problem_full_solve.docx'
doc.save(output_path)
print(f'Word 文档已保存: {output_path}')
