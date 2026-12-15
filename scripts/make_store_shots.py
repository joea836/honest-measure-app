#!/usr/bin/env python3
"""Builds the App Store pictures: a headline over a real screenshot of the app.

Usage: python3 scripts/make_store_shots.py <folder of screenshots> <output folder>

The screenshots come from the App workflow (branch ci-screenshots-main). Output is 1320 x 2868,
the size Apple asks for on its largest iPhone, which it scales down for every other iPhone.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONTS = Path(__file__).resolve().parent.parent / "HonestMeasure" / "Fonts"
SIZE = (1320, 2868)
NIGHT = (14, 15, 17)
PAPER = (244, 244, 240)
YELLOW = (232, 255, 58)
MUTED = (185, 187, 180)
EDGE = (51, 54, 60)

# (screenshot, first line, second line in yellow, small line underneath)
SHOTS = [
    ("40-store-calculator", "FEET, INCHES, FRACTIONS.", "NO CONVERTING.", "Type it the way it reads on your tape."),
    ("41-store-stairs", "STAIRS,", "EVERY STEP WORKED OUT.", "Risers, treads and stringer from one size."),
    ("42-store-spacing", "BALUSTERS AND STUDS,", "EVERY PENCIL MARK.", "Even gaps, marked from the start of your tape."),
    ("43-store-concrete", "CONCRETE TO ORDER,", "WASTE INCLUDED.", "Slabs, footings and post holes, in yards and in bags."),
    ("07-tape", "EVERY SUM KEPT", "ON THE TAPE.", "Check your work or use an answer again."),
    ("31-daylight-calculator", "PAY ONCE.", "KEEP IT FOR GOOD.", "No subscription. No account. Works with no signal."),
]


def fitted(draw, text, path, largest, width):
    """The biggest size, up to `largest`, at which the text fits the width."""
    size = largest
    while size > 36:
        font = ImageFont.truetype(str(path), size)
        if draw.textlength(text, font=font) <= width:
            return font
        size -= 2
    return ImageFont.truetype(str(path), size)


def build(source: Path, first: str, second: str, small: str) -> Image.Image:
    page = Image.new("RGB", SIZE, NIGHT)
    draw = ImageDraw.Draw(page)
    margin = 96
    width = SIZE[0] - margin * 2

    bold = FONTS / "BarlowCondensed-Bold.ttf"
    # Both lines share one size, set by the longer of the two.
    longer = first if len(first) >= len(second) else second
    head = fitted(draw, longer, bold, 168, width)
    line = int(head.size * 0.92)
    top = 150
    draw.text((margin, top), first, font=head, fill=PAPER)
    draw.text((margin, top + line), second, font=head, fill=YELLOW)
    body = fitted(draw, small, FONTS / "Barlow-Regular.ttf", 54, width)
    draw.text((margin, top + line * 2 + 44), small, font=body, fill=MUTED)

    # The phone screen, with rounded corners and a hairline, running off the bottom of the picture.
    shot = Image.open(source).convert("RGB")
    shown = 1080
    shot = shot.resize((shown, round(shot.height * shown / shot.width)), Image.LANCZOS)
    radius = 110
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, shot.width - 1, shot.height - 1], radius=radius, fill=255)
    left = (SIZE[0] - shown) // 2
    y = top + line * 2 + 44 + 54 + 110
    frame = 6
    draw.rounded_rectangle(
        [left - frame, y - frame, left + shown + frame - 1, y + shot.height + frame - 1],
        radius=radius + frame, fill=EDGE,
    )
    page.paste(shot, (left, y), mask)
    return page


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    shots, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    for number, (name, first, second, small) in enumerate(SHOTS, start=1):
        source = shots / f"{name}.jpg"
        if not source.exists():
            sys.exit(f"Missing screenshot: {source}")
        build(source, first, second, small).save(out / f"{number}-{name.split('-', 1)[1]}.png")
    print(f"{len(SHOTS)} App Store pictures written to {out}")


if __name__ == "__main__":
    main()
