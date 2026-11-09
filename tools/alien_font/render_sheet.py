#!/usr/bin/env python3
"""Renders the key sheet of the alien script (docs/alien_script_key.png): Czech letter above its glyph."""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
FONT = os.path.join(ROOT, "assets", "fonts", "alien_script.ttf")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "alien_script_key.png")
ROWS = ["AÁBCČDĎEÉĚFGH", "IÍJKLMNŇOÓPQ", "RŘSŠTŤUÚŮVWX", "YÝZŽ0123456789", ".,:!?-%/↑▮▯"]
alien = ImageFont.truetype(FONT, 96)
latin = ImageFont.truetype("/usr/share/fonts/liberation/LiberationSans-Bold.ttf", 28) if os.path.exists("/usr/share/fonts/liberation/LiberationSans-Bold.ttf") else ImageFont.load_default()
cell_w, cell_h = 110, 190
w = 1700
h = len(ROWS) * cell_h + 130
img = Image.new("RGB", (w, h), (12, 20, 30))
d = ImageDraw.Draw(img)
for ri, row in enumerate(ROWS):
    for ci, ch in enumerate(row):
        x, y = 30 + ci * cell_w, 30 + ri * cell_h
        d.text((x + 20, y), ch, font=latin, fill=(244, 239, 224))
        d.text((x, y + 40), ch, font=alien, fill=(73, 255, 240))
sample = "ZAPLOMBOVÁNO – VSTUP DO LODI 12 / 3  ŘÍZENÍ ČMELÁK ŠŤASTNÝ ŮŽ"
d.text((30, h - 110), sample, font=latin, fill=(244, 239, 224))
d.text((30, h - 80), sample, font=ImageFont.truetype(FONT, 64), fill=(73, 255, 240))
img.save(OUT)
print("wrote", OUT)
