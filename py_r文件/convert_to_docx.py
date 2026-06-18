"""Convert manuscript markdown to .docx (reads from 正文/manuscript_full.md)"""
import re
from pathlib import Path
from docx import Document
from docx.shared import Pt, Inches, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn

BASE = Path(__file__).parent
MD_PATH = BASE / "正文" / "manuscript_full.md"
DOCX_PATH = BASE / "正文" / "manuscript_full.docx"

def set_font(run, name="Times New Roman", size=12, bold=False, italic=False, color=None):
    run.font.name = name
    run._element.rPr.rFonts.set(qn('w:eastAsia'), name)
    run.font.size = Pt(size)
    run.bold = bold
    run.italic = italic
    if color:
        run.font.color.rgb = RGBColor(*color)

def add_heading_styled(doc, text, level):
    p = doc.add_paragraph()
    sizes = {0: 16, 1: 14, 2: 13, 3: 12}
    sz = sizes.get(level, 12)
    if level == 0:
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = p.add_run(text)
        set_font(run, size=sz, bold=True)
        p.space_after = Pt(12)
    else:
        run = p.add_run(text)
        set_font(run, size=sz, bold=True)
        p.space_before = Pt(18 - level*3)
        p.space_after = Pt(8 - level)
    return p

def add_paragraph_styled(doc, text, indent=True):
    p = doc.add_paragraph()
    if indent:
        p.paragraph_format.first_line_indent = Cm(0.75)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.line_spacing = 1.5
    parts = re.split(r'(\*\*.*?\*\*|\*[^*\n]+\*)', text)
    for part in parts:
        if part.startswith("**") and part.endswith("**"):
            run = p.add_run(part[2:-2])
            set_font(run, bold=True)
        elif part.startswith("*") and part.endswith("*") and not part.startswith("**"):
            inner = part[1:-1]
            if re.match(r'^[a-zA-Z]\s*[<>=]', inner) or re.match(r'^[<>]', inner) or inner.strip() in ('n', 'N', 'p', 'r', 'F', 't', 'df', 'SD', 'M', 'κ', 'χ²'):
                run = p.add_run(part)
                set_font(run)
            else:
                run = p.add_run(inner)
                set_font(run, italic=True)
        else:
            run = p.add_run(part)
            set_font(run)
    return p

def add_ref_paragraph(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(1.27)
    p.paragraph_format.first_line_indent = Cm(-1.27)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.5
    parts = re.split(r'(\*.*?\*)', text)
    for part in parts:
        if part.startswith("*") and part.endswith("*") and len(part) > 2:
            run = p.add_run(part[1:-1])
            set_font(run, size=11, italic=True)
        else:
            run = p.add_run(part)
            set_font(run, size=11)
    return p

def add_table_from_md(doc, lines):
    if len(lines) < 2:
        return
    data_lines = [l for l in lines if not re.match(r'^[\|\s\-:]+$', l.strip())]
    if not data_lines:
        return
    rows = []
    for line in data_lines:
        cells = [c.strip() for c in line.strip().strip('|').split('|')]
        rows.append(cells)
    ncols = max(len(r) for r in rows) if rows else 0
    if ncols == 0:
        return
    table = doc.add_table(rows=len(rows), cols=ncols)
    table.style = 'Light Grid Accent 1'
    for i, row_data in enumerate(rows):
        for j, cell_text in enumerate(row_data):
            if j < ncols:
                cell = table.cell(i, j)
                cell.text = cell_text
                for paragraph in cell.paragraphs:
                    for run in paragraph.runs:
                        set_font(run, size=10)
    doc.add_paragraph()
    return table

# Build docx
doc = Document()
section = doc.sections[0]
section.page_width  = Cm(21.0)
section.page_height = Cm(29.7)
section.left_margin   = Cm(2.54)
section.right_margin  = Cm(2.54)
section.top_margin    = Cm(2.54)
section.bottom_margin = Cm(2.54)

with open(MD_PATH, "r", encoding="utf-8") as f:
    lines = f.readlines()

i = 0
table_buffer = []
in_table = False
in_refs = False

while i < len(lines):
    line = lines[i].rstrip()

    if line.strip() == "## References":
        in_refs = True
        add_heading_styled(doc, "References", level=2)
        i += 1
        continue

    if line.strip().startswith("|") and line.strip().endswith("|"):
        if not in_table:
            in_table = True
            table_buffer = []
        table_buffer.append(line)
        i += 1
        continue
    else:
        if in_table:
            add_table_from_md(doc, table_buffer)
            table_buffer = []
            in_table = False

    if not line.strip():
        i += 1
        continue

    stripped = line.strip()

    if re.match(r'^[-=]{10,}$', stripped) or stripped == "---":
        i += 1
        continue

    if stripped.startswith("# ") and not stripped.startswith("## "):
        add_heading_styled(doc, stripped[2:], level=0 if "Divergent" in stripped else 1)
    elif stripped.startswith("## "):
        add_heading_styled(doc, stripped[3:], level=2)
    elif stripped.startswith("### "):
        add_heading_styled(doc, stripped[4:], level=3)
    elif stripped.startswith("#### "):
        add_heading_styled(doc, stripped[5:], level=3)
    elif stripped.startswith(">"):
        p = doc.add_paragraph()
        p.paragraph_format.left_indent = Cm(1.5)
        p.paragraph_format.space_after = Pt(4)
        run = p.add_run(stripped[1:].strip())
        set_font(run, size=11, color=(80, 80, 80))
    else:
        if in_refs:
            add_ref_paragraph(doc, stripped)
        else:
            if stripped.startswith("**[Insert Figure"):
                i += 1
                continue
            add_paragraph_styled(doc, stripped)

    i += 1

if in_table and table_buffer:
    add_table_from_md(doc, table_buffer)

doc.save(str(DOCX_PATH))
print(f"Saved: {DOCX_PATH}")
