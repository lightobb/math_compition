"""将 problem1_semi.md 转为 LaTeX 并编译为 PDF"""
import re
import subprocess
import os
import sys
import io

# Fix encoding for Windows terminal
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

def escape_latex(text):
    """转义 LaTeX 特殊字符（但保留公式内容）"""
    # 保护数学公式
    math_blocks = []
    def save_math(m):
        math_blocks.append(m.group(0))
        return f'<<<MATH{len(math_blocks)-1}>>>'

    text = re.sub(r'\$\$.*?\$\$|\$.*?\$', save_math, text)

    # 转义特殊字符
    text = text.replace('\\', '\\textbackslash{}')
    text = text.replace('&', '\\&')
    text = text.replace('%', '\\%')
    text = text.replace('$', '\\$')
    text = text.replace('#', '\\#')
    text = text.replace('_', '\\_')
    text = text.replace('{', '\\{')
    text = text.replace('}', '\\}')
    text = text.replace('~', '\\textasciitilde{}')
    text = text.replace('^', '\\textasciicircum{}')

    # 但是不要转义 LaTeX 命令的反斜杠（已经转义的要还原）
    text = text.replace('\\textbackslash{}', '\\')

    # 还原数学公式
    for idx, mb in enumerate(math_blocks):
        text = text.replace(f'<<<MATH{idx}>>>', mb)

    return text

def process_inline_formatting(text):
    """处理行内格式：**粗体** → \\textbf{}，*斜体* → \\textit{}"""
    # 保护数学公式
    math_saved = []
    def save_math(m):
        math_saved.append(m.group(0))
        return f'<<M{len(math_saved)-1}>>'
    text = re.sub(r'\$\$.*?\$\$|\$[^$]+?\$', save_math, text)

    # **粗体** → \textbf{}
    text = re.sub(r'\*\*(.+?)\*\*', r'\\textbf{\1}', text)
    # *斜体* → \textit{}  (但要避免在公式中)
    text = re.sub(r'\*(.+?)\*', r'\\textit{\1}', text)

    # 还原数学公式
    for idx, mb in enumerate(math_saved):
        text = text.replace(f'<<M{idx}>>', mb)

    return text

# 读取 Markdown
with open('chapters/problem_full.md', 'r', encoding='utf-8') as f:
    content = f.read()

lines = content.split('\n')

# 构建 LaTeX 文档
latex = []
latex.append(r'\documentclass[12pt,a4paper]{ctexart}')
latex.append(r'')
latex.append(r'% 页面设置')
latex.append(r'\usepackage[top=2.5cm, bottom=2.5cm, left=2.5cm, right=2.5cm]{geometry}')
latex.append(r'\usepackage{amsmath,amssymb}')
latex.append(r'\usepackage{booktabs}')
latex.append(r'\usepackage{array}')
latex.append(r'\usepackage{longtable}')
latex.append(r'\usepackage{hyperref}')
latex.append(r'\usepackage{caption}')
latex.append(r'\usepackage{xcolor}')
latex.append(r'')
latex.append(r'% 行距')
latex.append(r'\linespread{1.5}')
latex.append(r'')
latex.append(r'% 标题格式')
latex.append(r'\ctexset{')
latex.append(r'  section={format={\heiti\zihao{3}}},')
latex.append(r'  subsection={format={\heiti\zihao{4}}},')
latex.append(r'  subsubsection={format={\heiti\zihao{-4}}},')
latex.append(r'}')
latex.append(r'')
latex.append(r'\begin{document}')
latex.append(r'')
latex.append(r'% 标题')
latex.append(r'\title{\heiti\zihao{2} "五一"五日自驾景点优选与行程规划}')
latex.append(r'\author{}')
latex.append(r'\date{}')
latex.append(r'\maketitle')
latex.append(r'')

i = 0
in_table = False
table_rows = []
in_code = False
table_counter = 0
in_list = False        # 是否在列表环境中
list_type = None       # 'itemize' 或 'enumerate'

while i < len(lines):
    line = lines[i].rstrip()

    # 代码块
    if line.startswith('```'):
        in_code = not in_code
        i += 1
        continue
    if in_code:
        i += 1
        continue

    # 空行
    if not line:
        # 关闭未闭合的列表
        if in_list and list_type:
            latex.append(r'\end{' + list_type + '}')
            latex.append('')
            in_list = False
            list_type = None
        else:
            latex.append('')
        i += 1
        continue

    # 表格
    if '|' in line and line.strip().startswith('|'):
        if not in_table:
            in_table = True
            table_rows = []
        table_rows.append(line)
        i += 1
        continue
    elif in_table:
        in_table = False
        table_counter += 1
        # 解析表格
        parsed = []
        for tr in table_rows:
            cells = [c.strip() for c in tr.split('|')[1:-1]]
            parsed.append(cells)

        if len(parsed) >= 2:
            # 检查分隔行
            sep_idx = None
            for idx, row in enumerate(parsed):
                if all(re.match(r'^:?-+:?$', c) for c in row):
                    sep_idx = idx
                    break

            if sep_idx is not None:
                headers = parsed[0]
                data = parsed[sep_idx+1:]
            else:
                headers = parsed[0]
                data = parsed[1:]

            # 生成 LaTeX 表格
            ncols = len(headers)
            col_spec = '|' + 'c|' * ncols
            latex.append(r'\begin{table}[htbp]')
            latex.append(r'\centering')
            latex.append(r'\caption{表' + str(table_counter) + r'}')
            latex.append(r'\begin{tabular}{' + col_spec + '}')
            latex.append(r'\hline')

            # 表头
            header_line = ' & '.join([escape_latex(h) for h in headers]) + r' \\'
            latex.append(header_line)
            latex.append(r'\hline')

            # 数据
            for row in data:
                row_line = ' & '.join([escape_latex(str(c)) for c in row]) + r' \\'
                latex.append(row_line)
                latex.append(r'\hline')

            latex.append(r'\end{tabular}')
            latex.append(r'\end{table}')
            latex.append('')

        table_rows = []
        continue

    # 需要先检查是否要关闭列表环境
    is_list_item = (line.strip().startswith('- ') or line.strip().startswith('* ')
                    or re.match(r'^\d+\.\s', line.strip()))
    if not is_list_item and in_list and list_type:
        latex.append(r'\end{' + list_type + '}')
        in_list = False
        list_type = None

    # 标题
    if line.startswith('# ') and not line.startswith('## '):
        title_text = line[2:]
        latex.append(r'\section*{' + title_text + '}')
    elif line.startswith('## ') and not line.startswith('### '):
        title_text = line[3:]
        latex.append(r'\section{' + title_text + '}')
    elif line.startswith('### ') and not line.startswith('#### '):
        title_text = line[4:]
        clean = re.sub(r'\$.*?\$', '', title_text).strip()
        latex.append(r'\subsection{' + clean + '}')
    elif line.startswith('#### '):
        title_text = line[5:]
        clean = re.sub(r'\$.*?\$', '', title_text).strip()
        latex.append(r'\subsubsection{' + clean + '}')

    # 水平线
    elif line.strip() == '---':
        latex.append(r'\bigskip\hrule\bigskip')

    # 数学公式块 $$...$$
    elif line.strip().startswith('$$') and line.strip().endswith('$$'):
        math_content = line.strip()[2:-2]
        latex.append(r'\begin{equation*}')
        latex.append(math_content)
        latex.append(r'\end{equation*}')

    # 行内公式的段落
    elif '$' in line:
        processed = process_inline_formatting(line)
        latex.append(processed + r'\par')

    # 列表
    elif line.strip().startswith('- ') or line.strip().startswith('* '):
        if not in_list:
            # 关闭前一个列表（如果有）
            if in_list and list_type:
                latex.append(r'\end{' + list_type + '}')
            in_list = True
            list_type = 'itemize'
            latex.append(r'\begin{itemize}')
        text = process_inline_formatting(line.strip()[2:])
        latex.append(r'\item ' + text)

    # 数字列表
    elif re.match(r'^\d+\.\s', line.strip()):
        if not in_list:
            if in_list and list_type:
                latex.append(r'\end{' + list_type + '}')
            in_list = True
            list_type = 'enumerate'
            latex.append(r'\begin{enumerate}')
        text = process_inline_formatting(line.strip())
        latex.append(r'\item ' + text)

    # 加粗前缀段落 **xxx**： or **xxx**:
    elif re.match(r'^\*\*.+?\*\*[：:]', line):
        text = process_inline_formatting(line)
        latex.append(text + r'\par')

    # [TODO:...] 标注 — 红色高亮
    elif '[TODO:' in line:
        processed = process_inline_formatting(line)
        processed = processed.replace('[TODO:', r'\textcolor{red}{\textbf{[TODO:}')
        # 找到对应的 ] 闭合
        if ']' in processed:
            # 找到 [TODO:...] 模式
            processed = re.sub(
                r'\\textcolor\{red\}\{\\textbf\{(\[TODO:.*?)\}\}?(.*?)\]',
                lambda m: r'\textcolor{red}{\textbf{' + m.group(1) + m.group(2) + r']}}',
                processed
            )
        latex.append(processed + r'\par')

    # 加粗段落 (整个段落为 **text**)
    elif line.strip().startswith('**') and line.strip().endswith('**') and line.strip().count('**') == 2:
        inner = line.strip()[2:-2]
        # 处理内部的行内格式（不再处理 **，因为已剥离）
        latex.append(r'\textbf{' + inner + r'}\par')

    # 普通段落
    else:
        processed = process_inline_formatting(line)
        latex.append(processed + r'\par')

    i += 1

latex.append(r'')
latex.append(r'\end{document}')

# 写入 .tex 文件
tex_content = '\n'.join(latex)
tex_path = 'problem_full.tex'
with open(tex_path, 'w', encoding='utf-8') as f:
    f.write(tex_content)

print('tex done: ' + tex_path)
