#!/usr/bin/env python3
"""Create a Modern Slide HTML deck from the bundled template."""

from __future__ import annotations

import argparse
from pathlib import Path


def main() -> int:
    parser = argparse.ArgumentParser(description="Create a PowerPoint-sized HTML slide deck.")
    parser.add_argument("output", help="Output HTML file path")
    parser.add_argument("--title", default="Modern Slide Deck", help="Document title and title-slide heading")
    parser.add_argument("--subtitle", default="", help="Optional title-slide supporting copy")
    parser.add_argument("--force", action="store_true", help="Overwrite output if it already exists")
    args = parser.parse_args()

    skill_dir = Path(__file__).resolve().parents[1]
    template_path = skill_dir / "assets" / "template.html"
    output_path = Path(args.output).expanduser().resolve()

    if output_path.exists() and not args.force:
        parser.error(f"{output_path} already exists; pass --force to overwrite")

    html = template_path.read_text(encoding="utf-8")
    html = html.replace("<title>Modern Slide Deck</title>", f"<title>{escape_html(args.title)}</title>")
    html = html.replace("Modern slide system", escape_html(args.title), 1)
    if args.subtitle:
        html = html.replace(
            "Replace this copy with the core message. Keep the slide focused, concrete, and sized for a clean PowerPoint screenshot or export.",
            escape_html(args.subtitle),
            1,
        )

    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(html, encoding="utf-8")
    print(f"Created {output_path}")
    return 0


def escape_html(value: str) -> str:
    return (
        value.replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace('"', "&quot;")
    )


if __name__ == "__main__":
    raise SystemExit(main())
