"""
Convert manuscript_ch1-3.md to a formatted .docx file.
Usage: python md2docx.py
"""
import re
from pathlib import Path
from docx import Document
from docx.shared import Pt, Inches, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn

BASE = Path(__file__).resolve().parent
MD_FILE  = BASE / "manuscript_ch1-3.md"
OUT_FILE = BASE / "manuscript_ch1-3.docx"

def set_font(run, name="Times New Roman", size=12, bold=False, italic=False, color=None):
    run.font.name = name
    run._element.rPr.rFonts.set(qn('w:eastAsia'), name)
    run.font.size = Pt(size)
    run.bold = bold
    run.italic = italic
    if color:
        run.font.color.rgb = RGBColor(*color)

def add_heading_styled(doc, text, level):
    """Add a heading with Times New Roman styling."""
    p = doc.add_paragraph()
    if level == 0:  # Title
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = p.add_run(text)
        set_font(run, size=16, bold=True)
        p.space_after = Pt(12)
    elif level == 1:  # #
        run = p.add_run(text)
        set_font(run, size=14, bold=True)
        p.space_before = Pt(18)
        p.space_after = Pt(8)
    elif level == 2:  # ##
        run = p.add_run(text)
        set_font(run, size=13, bold=True)
        p.space_before = Pt(14)
        p.space_after = Pt(6)
    elif level == 3:  # ###
        run = p.add_run(text)
        set_font(run, size=12, bold=True)
        p.space_before = Pt(10)
        p.space_after = Pt(4)
    return p

def add_paragraph_styled(doc, text):
    """Add body text — may contain **bold**, *italic*, or inline code."""
    p = doc.add_paragraph()
    p.paragraph_format.first_line_indent = Cm(0.75)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.line_spacing = 1.5

    # Parse inline formatting: **bold**, *italic*
    parts = re.split(r'(\*\*.*?\*\*|\*.*?\*)', text)
    for part in parts:
        if part.startswith("**") and part.endswith("**"):
            run = p.add_run(part[2:-2])
            set_font(run, bold=True)
        elif part.startswith("*") and part.endswith("*") and not part.startswith("**"):
            inner = part[1:-1]
            # Don't italicize if it looks like a stat notation (e.g., *p* < 0.001)
            if re.match(r'^[a-zA-Z]\s*[<>=]', inner) or re.match(r'^[<>]', inner) or inner in ('n', 'N', 'p', 'r', 'F', 't', 'df', 'SD', 'M', 'κ'):
                run = p.add_run(part)
                set_font(run)
            else:
                run = p.add_run(inner)
                set_font(run, italic=True)
        else:
            run = p.add_run(part)
            set_font(run)
    return p

def add_blockquote(doc, text):
    """Indented, slightly smaller, grey text for blockquotes."""
    p = doc.add_paragraph()
    p.paragraph_format.left_indent = Cm(1.5)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.5
    run = p.add_run(text)
    set_font(run, size=11, color=(80, 80, 80))
    return p

def add_table_from_md(doc, lines):
    """Convert a markdown table block to a Word table."""
    if len(lines) < 2:
        return
    # Filter out separator line (---|---)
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
    doc.add_paragraph()  # spacer
    return table

def convert():
    doc = Document()

    # Page setup
    section = doc.sections[0]
    section.page_width  = Cm(21.0)
    section.page_height = Cm(29.7)
    section.left_margin   = Cm(2.54)
    section.right_margin  = Cm(2.54)
    section.top_margin    = Cm(2.54)
    section.bottom_margin = Cm(2.54)

    with open(MD_FILE, "r", encoding="utf-8") as f:
        lines = f.readlines()

    i = 0
    table_buffer = []
    in_table = False
    in_refs = False

    while i < len(lines):
        line = lines[i].rstrip()

        # Detect References section start
        if line.strip().startswith("## References"):
            in_refs = True

        # Detect table block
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

        # Skip empty lines
        if not line.strip():
            i += 1
            continue

        stripped = line.strip()

        # Title (starts with # )
        if stripped.startswith("# ") and not stripped.startswith("## "):
            text = stripped[2:]
            # Check if it's the main title or chapter heading
            if "Divergent Narratives" in text:
                add_heading_styled(doc, text, level=0)
            else:
                add_heading_styled(doc, text, level=1)
        # ## heading
        elif stripped.startswith("## "):
            add_heading_styled(doc, stripped[3:], level=2)
        # ### heading
        elif stripped.startswith("### "):
            add_heading_styled(doc, stripped[4:], level=3)
        # Separator line
        elif stripped == "---":
            doc.add_paragraph()
        # Horizontal rule in references
        elif re.match(r'^={10,}$', stripped) or re.match(r'^-{3,}$', stripped):
            doc.add_paragraph()
        # Blockquote
        elif stripped.startswith(">"):
            text = stripped[1:].strip()
            add_blockquote(doc, text)
        # Regular paragraph
        else:
            # Skip pure separator lines
            if re.match(r'^[-=]{10,}$', stripped):
                i += 1
                continue
            add_paragraph_styled(doc, stripped)

        i += 1

    # Flush any remaining table
    if in_table and table_buffer:
        add_table_from_md(doc, table_buffer)

    doc.save(str(OUT_FILE))
    print(f"Saved: {OUT_FILE}")

if __name__ == "__main__":
    convert()
