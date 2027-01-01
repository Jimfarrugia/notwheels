#!/usr/bin/env python3
"""Draws the code on the server room's monitor: assets/server_room/code.png, a piece of the game's own scripts/race_car.gd.
effects/typing_code.gdshader types it, and has the same numbers. Left of each line, a grey says how long it is.
Needs Pillow, and JetBrains Mono (OFL) or another font with letters of equal width, given as an argument. Then import."""
import re, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

LINES, WIDE, W, H = 64, 64, 10, 20   # lines, letters in a line, and the size of a letter in pixels
ROOT = Path(__file__).resolve().parent.parent
FONT = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/fonts/TTF/JetBrainsMonoNLNerdFontMono-Bold.ttf"
LOOKS = ((r"#.*", (106, 153, 120)), (r'"[^"]*"', (230, 160, 90)), (r"\b(func|var|const|return|if|elif|else|for|while|in|and|or|not|static|enum|match|pass)\b", (235, 110, 190)),
         (r"\b\d[\d.]*\b", (150, 220, 130)), (r"\b[A-Z]\w+\b", (90, 210, 220)), (r"\b\w+(?=\()", (250, 220, 120)))

lines = [line.replace("\t", "  ").rstrip() for line in (ROOT / "scripts" / "race_car.gd").read_text().split("\n")]
start = next(i for i, line in enumerate(lines) if line.startswith("func "))
lines = [line for line in lines[start:] if line and len(line) < WIDE][:LINES]
assert len(lines) == LINES
font = ImageFont.truetype(FONT, 16)
picture = Image.new("RGB", ((WIDE + 1) * W, LINES * H))
draw = ImageDraw.Draw(picture)
for row, line in enumerate(lines):
    draw.rectangle((0, row * H, W - 1, row * H + H - 1), fill=(round(len(line) / WIDE * 255),) * 3)
    colours = [(200, 215, 235)] * len(line)
    for look, colour in reversed(LOOKS):
        for found in re.finditer(look, line):
            colours[found.start():found.end()] = [colour] * len(found.group())
    for k, letter in enumerate(line):
        draw.text(((k + 1) * W, row * H), letter, font=font, fill=colours[k])
picture.save(ROOT / "assets" / "server_room" / "code.png", optimize=True)
