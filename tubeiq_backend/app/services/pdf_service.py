from typing import Any
from fpdf import FPDF


def _safe_text(text: str) -> str:
    """Normalize common Unicode punctuation and ensure Latin-1 compatibility for built-in PDF fonts."""
    replacements = {
        "\u2018": "'",
        "\u2019": "'",
        "\u201c": '"',
        "\u201d": '"',
        "\u2013": "-",
        "\u2014": "--",
        "\u2022": "-",
        "\u2026": "...",
    }
    for src, dst in replacements.items():
        text = text.replace(src, dst)
    return text.encode("latin-1", "replace").decode("latin-1")


def generate_summary_pdf(video_id: str, summary: dict[str, Any]) -> bytes:
    """Render a structured VideoSummary dictionary into downloadable PDF bytes."""
    pdf = FPDF()
    pdf.set_auto_page_break(auto=True, margin=15)
    pdf.add_page()

    # Header banner
    pdf.set_font("Helvetica", "B", 11)
    pdf.set_text_color(90, 90, 90)
    pdf.cell(0, 8, _safe_text(f"TubeIQ Study Summary  |  Video ID: {video_id}"), new_x="LMARGIN", new_y="NEXT")
    pdf.ln(2)

    # Title
    pdf.set_font("Helvetica", "B", 18)
    pdf.set_text_color(20, 20, 20)
    pdf.multi_cell(pdf.epw, 9, _safe_text(summary.get("title", "Video Summary")), new_x="LMARGIN", new_y="NEXT")
    pdf.ln(4)

    # Overview
    overview = summary.get("overview", "")
    if overview:
        pdf.set_font("Helvetica", "B", 13)
        pdf.set_text_color(30, 64, 175)
        pdf.cell(0, 8, "Overview", new_x="LMARGIN", new_y="NEXT")
        pdf.set_font("Helvetica", "", 11)
        pdf.set_text_color(40, 40, 40)
        pdf.multi_cell(pdf.epw, 6, _safe_text(overview), new_x="LMARGIN", new_y="NEXT")
        pdf.ln(4)

    # Key Takeaways
    takeaways = summary.get("key_takeaways", [])
    if takeaways:
        pdf.set_font("Helvetica", "B", 13)
        pdf.set_text_color(30, 64, 175)
        pdf.cell(0, 8, "Key Takeaways", new_x="LMARGIN", new_y="NEXT")
        pdf.set_font("Helvetica", "", 11)
        pdf.set_text_color(40, 40, 40)
        for item in takeaways:
            pdf.multi_cell(pdf.epw, 6, _safe_text(f"- {item}"), new_x="LMARGIN", new_y="NEXT")
        pdf.ln(4)

    # Detailed Sections
    for section in summary.get("sections", []):
        heading = section.get("heading", "")
        points = section.get("points", [])
        if heading:
            pdf.set_font("Helvetica", "B", 13)
            pdf.set_text_color(30, 64, 175)
            pdf.multi_cell(pdf.epw, 8, _safe_text(heading), new_x="LMARGIN", new_y="NEXT")
        pdf.set_font("Helvetica", "", 11)
        pdf.set_text_color(40, 40, 40)
        for point in points:
            pdf.multi_cell(pdf.epw, 6, _safe_text(f"  - {point}"), new_x="LMARGIN", new_y="NEXT")
        pdf.ln(3)

    return bytes(pdf.output())
