#!/usr/bin/env python3
"""Builds the App Store pictures: a short headline, a real screenshot of the app in a phone,
and the answer that matters pulled out large, so each picture reads at search-result size.

Usage: python3 scripts/make_store_shots.py <folder of screenshots> <output folder>

The screenshots come from the App workflow (branch ci-screenshots-main). Output is 1320 x 2868,
the size Apple asks for on its largest iPhone, which it scales down for every other iPhone.

A strip of tape measure runs along the top of all six, one foot per picture, so the set reads
as one long tape when it scrolls past in the App Store.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONTS = Path(__file__).resolve().parent.parent / "HonestMeasure" / "Fonts"
SIZE = (1320, 2868)
NIGHT = (14, 15, 17)
PAPER = (244, 244, 240)
YELLOW = (232, 255, 58)
INK = (14, 15, 17)
MUTED_DARK = (172, 175, 168)
MUTED_LIGHT = (52, 56, 40)
BEZEL = (6, 6, 7)
EDGE = (60, 63, 70)

BOLD = FONTS / "BarlowCondensed-Bold.ttf"
MEDIUM = FONTS / "Barlow-Medium.ttf"
SEMI = FONTS / "Barlow-SemiBold.ttf"

# (screenshot, ground, first line, second line, small line, pulled-out answer, its label)
SHOTS = [
    # The first picture swaps its small line for the stamp, so the pay-once promise shows in search.
    ("40-store-calculator", "yellow", "FEET, INCHES", "& FRACTIONS.",
     "STAMP", None, None),
    ("41-store-stairs", "night", "STAIRS,", "WORKED OUT.",
     "Risers, treads and stringer from one size.", "15", "STEPS"),
    ("42-store-spacing", "night", "BALUSTERS,", "EVENLY SPACED.",
     "Every gap the same, every mark from your tape.", "3 11/16″", "GAP"),
    ("43-store-concrete", "yellow", "CONCRETE,", "TO THE YARD.",
     "Slabs, footings and post holes, waste included.", "1.63", "CU YD"),
    ("44-store-rafter", "night", "RAFTERS FROM", "RUN & PITCH.",
     "Type any two sizes. It draws the rest.", "13′ 5″", "RAFTER"),
    ("31-daylight-calculator", "night", "PAY ONCE.", "KEEP IT FOR GOOD.",
     "No subscription. No account. Works with no signal.", None, None),
]


def font(path, size):
    return ImageFont.truetype(str(path), size)


def fitted(draw, text, path, largest, width):
    """The biggest size, up to `largest`, at which the text fits the width."""
    size = largest
    while size > 36:
        f = font(path, size)
        if draw.textlength(text, font=f) <= width:
            return f
        size -= 2
    return font(path, size)


def tape(page, foot):
    """One foot of tape measure across the top: 1/16 ticks, inch numbers, a foot mark."""
    draw = ImageDraw.Draw(page)
    height = 128
    draw.rectangle([0, 0, SIZE[0], height], fill=YELLOW)
    draw.rectangle([0, height, SIZE[0], height + 4], fill=INK)
    inch = SIZE[0] / 12
    numbers = font(BOLD, 46)
    for sixteenth in range(12 * 16 + 1):
        x = round(sixteenth * inch / 16)
        if sixteenth % 16 == 0:
            length, width = 62, 5
        elif sixteenth % 8 == 0:
            length, width = 44, 4
        elif sixteenth % 4 == 0:
            length, width = 32, 3
        elif sixteenth % 2 == 0:
            length, width = 22, 2
        else:
            length, width = 14, 2
        draw.rectangle([x - width // 2, 0, x - width // 2 + width - 1, length], fill=INK)
    for n in range(1, 13):
        total = foot * 12 + n
        x = n * inch
        if n == 12:
            # Tapes mark each foot in red: here as a black block with the foot number in yellow.
            label = f"{foot + 1}F"
            w = draw.textlength(label, font=numbers)
            draw.rectangle([x - w - 26, 66, x - 8, 122], fill=INK)
            draw.text((x - w - 17, 68), label, font=numbers, fill=YELLOW)
        else:
            label = str(total)
            w = draw.textlength(label, font=numbers)
            draw.text((x - w - 10, 68), label, font=numbers, fill=INK)
    return height + 4


def phone(page, source, top, width=1150):
    """The screenshot in a plain black phone with rounded corners, running off the bottom."""
    shot = Image.open(source).convert("RGB")
    shot = shot.resize((width, round(shot.height * width / shot.width)), Image.LANCZOS)
    left = (SIZE[0] - width) // 2
    bezel, radius = 22, 120
    # A soft shadow under the phone, so it sits on the yellow pictures rather than on top of them.
    shadow = Image.new("L", SIZE, 0)
    ImageDraw.Draw(shadow).rounded_rectangle(
        [left - bezel, top - bezel + 30, left + width + bezel, SIZE[1] + 400], radius=radius + bezel, fill=120)
    shadow = shadow.filter(ImageFilter.GaussianBlur(40))
    page.paste(Image.new("RGB", SIZE, (0, 0, 0)), (0, 0), shadow)
    draw = ImageDraw.Draw(page)
    draw.rounded_rectangle(
        [left - bezel - 3, top - bezel - 3, left + width + bezel + 2, SIZE[1] + 400],
        radius=radius + bezel + 3, fill=EDGE)
    draw.rounded_rectangle(
        [left - bezel, top - bezel, left + width + bezel - 1, SIZE[1] + 400], radius=radius + bezel, fill=BEZEL)
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, shot.width - 1, shot.height + 400], radius=radius, fill=255)
    page.paste(shot, (left, top), mask)


def badge(page, value, label, y, yellow_ground):
    """The answer that matters, large, on a tag that hangs over the right edge of the phone."""
    draw = ImageDraw.Draw(page)
    big, small = font(BOLD, 190), font(BOLD, 64)
    fill, ink = (INK, YELLOW) if yellow_ground else (YELLOW, INK)
    vw = draw.textlength(value, font=big)
    lw = draw.textlength(label, font=small)
    pad = 48
    w = int(max(vw, lw) + pad * 2)
    h = 300
    right = SIZE[0] - 40
    left = right - w
    shadow = Image.new("L", SIZE, 0)
    ImageDraw.Draw(shadow).rounded_rectangle([left, y + 24, right, y + h + 24], radius=36, fill=150)
    shadow = shadow.filter(ImageFilter.GaussianBlur(26))
    page.paste(Image.new("RGB", SIZE, (0, 0, 0)), (0, 0), shadow)
    draw.rounded_rectangle([left, y, right, y + h], radius=36, fill=fill)
    draw.text((right - pad - vw, y + 6), value, font=big, fill=ink)
    draw.text((right - pad - lw, y + 206), label, font=small, fill=ink)


def stamp(page, left, y, yellow_ground):
    """"PAY ONCE · NO SUBSCRIPTION", set like a stencilled sign. Returns its height."""
    draw = ImageDraw.Draw(page)
    text = "PAY ONCE  ·  NO SUBSCRIPTION"
    f = font(BOLD, 76)
    w = draw.textlength(text, font=f)
    fill, ink = (INK, YELLOW) if yellow_ground else (YELLOW, INK)
    draw.rounded_rectangle([left, y, left + w + 80, y + 116], radius=22, fill=fill)
    draw.text((left + 40, y + 14), text, font=f, fill=ink)
    return 116


def build(foot, source, ground, first, second, small, value, label):
    yellow_ground = ground == "yellow"
    page = Image.new("RGB", SIZE, YELLOW if yellow_ground else NIGHT)
    below_tape = tape(page, foot)
    draw = ImageDraw.Draw(page)
    margin = 84
    width = SIZE[0] - margin * 2
    longer = first if draw.textlength(first, font=font(BOLD, 100)) >= draw.textlength(second, font=font(BOLD, 100)) else second
    head = fitted(draw, longer, BOLD, 232, width)
    line = int(head.size * 0.9)
    top = below_tape + 96
    first_ink = INK if yellow_ground else PAPER
    second_ink = INK if yellow_ground else YELLOW
    draw.text((margin, top), first, font=head, fill=first_ink)
    draw.text((margin, top + line), second, font=head, fill=second_ink)
    small_y = top + line * 2 + 34
    if small == "STAMP":
        phone_top = small_y + 20 + stamp(page, margin, small_y + 20, yellow_ground) + 110
    else:
        body = fitted(draw, small, MEDIUM, 56, width)
        draw.text((margin, small_y), small, font=body, fill=MUTED_LIGHT if yellow_ground else MUTED_DARK)
        phone_top = small_y + 56 + 120
    phone(page, source, phone_top)
    if value:
        badge(page, value, label, phone_top + 1060, yellow_ground)
    return page


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    shots, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    for foot, (name, *rest) in enumerate(SHOTS):
        source = shots / f"{name}.jpg"
        if not source.exists():
            sys.exit(f"Missing screenshot: {source}")
        build(foot, source, *rest).save(out / f"{foot + 1}-{name.split('-', 1)[1]}.png")
    print(f"{len(SHOTS)} App Store pictures written to {out}")


if __name__ == "__main__":
    main()
