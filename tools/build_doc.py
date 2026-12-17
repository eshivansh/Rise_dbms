"""Builds RISE_PhaseN_2510992681.docx from phaseN_text.md (N = 2, 3 or 4, default 2), the diagrams, SQL files and screenshots."""
import datetime
import io
import os
import re
import sys

from docx import Document
from docx.enum.section import WD_ORIENT
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

ROOT = os.path.join(os.path.dirname(__file__), "..")
NAVY, BLUE = RGBColor(0x1F, 0x4D, 0x78), RGBColor(0x2E, 0x74, 0xB5)
FONT = "Arial"

COL_WIDTHS = {  # by header row
    ("Entity", "Key attribute", "Other attributes"): (2.8, 3.2, 11.0),
    ("Column", "Data type", "Constraints"): (4.4, 3.0, 9.6),
    ("No.", "Relationship", "Cardinality", "Participation"): (1.3, 8.2, 2.7, 4.8),
    ("Foreign key", "References", "On delete", "From"): (6.2, 4.2, 3.2, 3.4),
    ("No.", "Entities", "Key attributes", "Cardinality", "Participation"): (1.2, 5.0, 5.6, 2.1, 3.1),
    ("Closure", "Steps (FD used: attributes added)", "Missing"): (3.0, 10.8, 3.2),
    ("Entity", "Phase 2 name", "Name in RISE_DATA"): (3.0, 7.0, 7.0),
    ("No.", "Functional dependency", "Reason"): (1.2, 9.4, 6.4),
    ("Step", "FD used", "Attributes added"): (1.1, 2.6, 13.3),
    ("Closure", "Result"): (4.6, 12.4),
    ("Term", "In RISE_DATA"): (3.0, 14.0),
    ("Partial dependency", "Part of K1"): (11.0, 6.0),
    ("Relation", "Attributes"): (3.0, 14.0),
    ("Relation", "Transitive dependency"): (3.0, 14.0),
    ("From", "New relations"): (3.0, 14.0),
    ("Table", "FDs inside the table", "Is every left side a superkey?"): (3.0, 7.6, 6.4),
    ("Table", "Attributes", "Other candidate keys"): (3.0, 10.0, 4.0),
    ("Table", "Highest normal form", "Why"): (3.0, 3.0, 11.0),
    ("No.", "Program", "Type", "What it does"): (1.2, 4.6, 2.2, 9.0),
    ("Handler or condition", "Used in", "What it does"): (6.0, 2.6, 8.4),
    ("Phase", "What was done", "Output"): (2.2, 10.0, 4.8),
    ("Keyword", "Meaning", "Where in RISE"): (4.2, 8.0, 4.8),
    ("Concept", "Where it is used in RISE", "Why it was used"): (3.4, 6.6, 7.0),
}
SHOT_CM_PER_PX = 13.5 / 1350  # console screenshots are 1350 px wide when uncropped
SHOT_PREFIX = "shot"  # Phase 4 screenshots are p4shotN.png
COMPACT = False  # Phase 4: no blank lines in code, smaller screenshots


def set_font(run_or_style, size=None, bold=None, color=None):
    f = run_or_style.font
    f.name = FONT
    rpr = run_or_style.element.get_or_add_rPr()
    fonts = rpr.find(qn("w:rFonts"))
    if fonts is None:
        fonts = OxmlElement("w:rFonts")
        rpr.insert(0, fonts)
    for k in ("w:ascii", "w:hAnsi", "w:cs", "w:eastAsia"):
        fonts.set(qn(k), FONT)
    for k in ("w:asciiTheme", "w:hAnsiTheme", "w:cstheme", "w:eastAsiaTheme"):
        fonts.attrib.pop(qn(k), None)
    if size:
        f.size = Pt(size)
    if bold is not None:
        f.bold = bold
    if color is not None:
        f.color.rgb = color


def shade(cell, hex_fill):
    tcpr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), hex_fill)
    tcpr.append(shd)


def borders(table, color="BFBFBF"):
    tblpr = table._tbl.tblPr
    b = OxmlElement("w:tblBorders")
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        e = OxmlElement(f"w:{edge}")
        e.set(qn("w:val"), "single")
        e.set(qn("w:sz"), "4")
        e.set(qn("w:color"), color)
        b.append(e)
    tblpr.append(b)


def page_number_footer(section):
    p = section.footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    fld = OxmlElement("w:fldSimple")
    fld.set(qn("w:instr"), "PAGE")
    r = OxmlElement("w:r")
    t = OxmlElement("w:t")
    t.text = "1"
    r.append(t)
    fld.append(r)
    p._p.append(fld)
    for run in p.runs:
        set_font(run, 8, color=RGBColor(0x66, 0x66, 0x66))


def margins(section):
    for side in ("top_margin", "bottom_margin", "left_margin", "right_margin"):
        setattr(section, side, Cm(2))


def add_runs(p, text, size=9, bold=None, color=None):
    """Plain text with __underline__ (primary key) and *italic* (foreign key) markers."""
    for part in re.split(r"(__.+?__|\*[^*\s][^*]*?\*)", text):
        if not part:
            continue
        if part.startswith("__") and part.endswith("__"):
            for sub in re.split(r"(\*[^*\s][^*]*?\*)", part[2:-2]):  # an FK can sit inside a key
                if sub:
                    r = p.add_run(sub.strip("*"))
                    set_font(r, size, bold=bold, color=color)
                    r.font.underline = True
                    r.font.italic = sub.startswith("*")
        elif part.startswith("*") and part.endswith("*"):
            r = p.add_run(part[1:-1])
            set_font(r, size, bold=bold, color=color)
            r.font.italic = True
        else:
            set_font(p.add_run(part), size, bold=bold, color=color)


def add_code(doc, path, first=None, last=None):
    """SQL file in a shaded box; first/last pick a range of its "-- shot N" or "-- part N" sections."""
    t = doc.add_table(rows=1, cols=1)
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    borders(t)
    c = t.cell(0, 0)
    c.width = Cm(17)
    shade(c, "F5F5F5")
    text = open(path, encoding="utf-8").read()
    if first:
        parts = re.split(r"(?m)^(?=-- (?:shot|part) \d+:)", text)[1:]
        text = "".join(parts[first - 1:last])  # each part already ends with a newline
    lines = re.sub(r"(?m)^-- (?:shot|part) \d+: ", "-- ", text).rstrip().splitlines()
    if COMPACT:
        lines = [l for l in lines if l.strip()]
    for k, line in enumerate(lines):
        p = c.paragraphs[0] if k == 0 else c.add_paragraph()
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.0
        r = p.add_run(line or " ")
        r.font.name = "Consolas"
        r.element.get_or_add_rPr().get_or_add_rFonts().set(qn("w:hAnsi"), "Consolas")
        r.font.size = Pt(7)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)


def cropped_console(path):
    """Cut the empty black area under the last line and right of the widest line; returns (png, width_px)."""
    from PIL import Image
    im = Image.open(path).convert("RGB")
    grey = im.convert("L")
    px, w, h = grey.load(), grey.width, grey.height
    last = max(y for y in range(40, h) if any(px[x, y] > 120 for x in range(0, w - 40, 3)))
    right = max(x for x in range(0, w - 40) if any(px[x, y] > 120 for y in range(40, last + 1, 2)))
    right = min(w, right + 24)
    buf = io.BytesIO()
    im.crop((0, 0, right, min(h, last + 14))).save(buf, "PNG")
    buf.seek(0)
    return buf, right


def add_screenshots(doc, shots):
    """One screenshot, or two side by side in a borderless table, each with its caption."""
    imgs = [(n, cap, *cropped_console(os.path.join(ROOT, "screenshots", f"{SHOT_PREFIX}{n}.png"))) for n, cap in shots]
    widths = [w * SHOT_CM_PER_PX for *_, w in imgs]
    scale = min(0.8 if COMPACT else 1.0, (17.0 - 0.4 * (len(imgs) - 1)) / sum(widths))
    if len(imgs) == 1:
        cells = [doc]
    else:
        t = doc.add_table(rows=1, cols=len(imgs))
        t.alignment = WD_TABLE_ALIGNMENT.CENTER
        cells = [t.cell(0, k) for k in range(len(imgs))]
    for cell, (n, caption, png, _), w in zip(cells, imgs, widths):
        p = cell.paragraphs[0] if cell is not doc else doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.keep_with_next = True
        p.paragraph_format.space_after = Pt(2)
        p.add_run().add_picture(png, width=Cm(w * scale))
        cap = cell.add_paragraph()
        cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
        cap.paragraph_format.space_after = Pt(10)
        set_font(cap.add_run(f"Screenshot {n}: {caption}"), 8, color=RGBColor(0x59, 0x59, 0x59))


def add_table(doc, rows, note_follows=False):
    header = tuple(rows[0])
    t = doc.add_table(rows=len(rows), cols=len(header))
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    t.autofit = False
    borders(t)
    widths = COL_WIDTHS.get(header)
    if widths:  # LibreOffice reads the grid, not the cell widths
        for gc, w in zip(t._tbl.tblGrid.findall(qn("w:gridCol")), widths):
            gc.set(qn("w:w"), str(round(w / 2.54 * 1440)))
    for i, row in enumerate(rows):
        for j, text in enumerate(row):
            c = t.cell(i, j)
            if widths:
                c.width = Cm(widths[j])
            p = c.paragraphs[0]
            p.paragraph_format.space_after = Pt(1)
            p.paragraph_format.space_before = Pt(1)
            if i < 2 or (note_follows and i == len(rows) - 1):  # header + first row stay together; note stays with table
                p.paragraph_format.keep_with_next = True
            if i == 0:
                add_runs(p, text, 8, bold=True, color=NAVY)
                shade(c, "EEF1F5")
            else:
                add_runs(p, text, 8)
        if i == 0:
            trpr = t.rows[0]._tr.get_or_add_trPr()
            trpr.append(OxmlElement("w:tblHeader"))
    if not note_follows:
        doc.add_paragraph().paragraph_format.space_after = Pt(2)


def add_figure(doc, n, landscape=False):
    name = "complete_er.png" if n == 16 else f"R{n:02d}.png"
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(4)
    p.add_run().add_picture(os.path.join(ROOT, "diagrams", name), width=Cm(25 if landscape else 11.5))


def new_section(doc, landscape):
    s = doc.add_section()
    w, h = s.page_width, s.page_height
    if landscape != (w > h):
        s.page_width, s.page_height = h, w
    s.orientation = WD_ORIENT.LANDSCAPE if landscape else WD_ORIENT.PORTRAIT
    margins(s)


def main(phase=2):
    global SHOT_PREFIX, COMPACT
    SHOT_PREFIX = "p4shot" if phase == 4 else "shot"
    COMPACT = phase in (4, "viva")
    doc = Document()
    normal = doc.styles["Normal"]
    set_font(normal, 9)
    normal.paragraph_format.space_after = Pt(3)
    normal.paragraph_format.line_spacing = 1.15
    for style, size, color in (("Heading 1", 13, BLUE), ("Heading 2", 10.5, BLUE)):
        st = doc.styles[style]
        set_font(st, size, bold=True, color=color)
        st.font.italic = False
        st.paragraph_format.space_before = Pt(8 if style == "Heading 1" else 4)
        st.paragraph_format.space_after = Pt(3)

    s0 = doc.sections[0]
    s0.page_width, s0.page_height = Cm(21), Cm(29.7)
    margins(s0)
    page_number_footer(s0)

    src = f"phase{phase}_text.md" if isinstance(phase, int) else f"{phase}_text.md"
    lines = open(os.path.join(ROOT, src), encoding="utf-8").read().splitlines()
    i = 0
    landscape = False
    while i < len(lines):
        line = lines[i]
        if line.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
                if not all(re.fullmatch(r"-+", c) for c in cells):
                    rows.append(cells)
                i += 1
            nxt = next((l for l in lines[i:] if l.strip()), "")
            note = bool(nxt) and not nxt.startswith(("#", "|", "["))
            add_table(doc, rows, note)
            if note:
                p = doc.add_paragraph()
                p.paragraph_format.space_before = Pt(4)
                p.paragraph_format.space_after = Pt(8)
                add_runs(p, nxt)
                i = lines.index(nxt, i) + 1
            continue
        if line.startswith("# "):
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            set_font(p.add_run(line[2:]), 28, bold=True, color=NAVY)
        elif line.startswith("## "):
            if "COMPLETE ER" in line:  # Phase 2: the complete ER gets its own landscape page
                new_section(doc, True)
                landscape = True
            elif landscape:
                new_section(doc, False)
                landscape = False
            doc.add_heading(line[3:], level=1)
        elif line.startswith("### "):
            h = doc.add_heading(line[4:], level=2)
            h.paragraph_format.keep_with_next = True
        elif m := re.fullmatch(r"\[Figure (\d+)\]", line):
            add_figure(doc, int(m.group(1)), landscape=m.group(1) == "16")
        elif m := re.fullmatch(r"\[SQL (\S+)(?: (?:shots|parts) (\d+)-(\d+))?\]", line):
            add_code(doc, os.path.join(ROOT, "sql", m.group(1)), *(int(g) for g in m.groups()[1:] if g))
        elif shots := re.findall(r"\[Screenshot (\d+): ([^\]]+)\]", line):
            add_screenshots(doc, [(int(n), cap) for n, cap in shots])
        elif line.startswith("- "):
            p = doc.add_paragraph(style="List Bullet")
            p.paragraph_format.space_after = Pt(2)
            add_runs(p, line[2:])
        elif re.match(r"Q\d+\. ", line):  # viva question: whole line bold, answer follows
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(4)
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.keep_with_next = True
            add_runs(p, line, bold=True, color=NAVY)
        elif line.strip():
            p = doc.add_paragraph()
            label = re.match(r"[A-Z][\w .]{0,28}?:(?= |$)", line)
            if label:
                add_runs(p, label.group(0), bold=True)
                add_runs(p, line[len(label.group(0)):])
                if re.match(r"(Keys|Cardinality|Participation|Project Title|Student Name|Roll No\.|Section|Phase \d)", line):
                    p.paragraph_format.space_after = Pt(1)
            else:
                add_runs(p, line)
        i += 1

    cp = doc.core_properties
    cp.author = cp.last_modified_by = "Shivansh Singla"
    cp.title = f"RISE Phase {phase}" if isinstance(phase, int) else "RISE Viva Guide"
    cp.subject = cp.keywords = cp.comments = cp.category = ""
    cp.created = cp.modified = datetime.datetime.now()
    cp.revision = 1
    out = os.path.join(ROOT, f"RISE_Phase{phase}_2510992681.docx" if isinstance(phase, int) else f"RISE_{phase.capitalize()}_Guide_2510992681.docx")
    doc.save(out)
    print("saved", os.path.abspath(out))


if __name__ == "__main__":
    arg = sys.argv[1] if len(sys.argv) > 1 else "2"
    main(int(arg) if arg.isdigit() else arg)  # "viva" builds RISE_Viva_Guide from viva_text.md
