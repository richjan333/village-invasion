#!/usr/bin/env python3
"""Builds assets/fonts/alien_script.ttf, the writing of the mother ship's crew ("kroužkopis", ring script).

An original script: every glyph is a few strokes on a 4 x 6 grid made from a small vocabulary (spines, rings, orbits,
dots, hooks). Nothing here is copied from any existing alien alphabet.
It is a substitution cipher of the Czech alphabet: the glyph sits on the normal Latin code points, so the game
code keeps the Czech text and Label3D just draws it with this font. Letters with diacritics are the base glyph plus a mark
(caron = chevron, acute = slash, ring = small circle). Digits are base-5 tally numerals.
Key sheet: docs/alien_script.md and docs/alien_script_key.png (tools/alien_font/render_sheet.py).

Usage: python3 tools/alien_font/make_alien_font.py
"""
import math
import os

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "fonts", "alien_script.ttf")
S = 100            # font units per grid unit
STROKE = 82        # stroke width in font units
UPM = 1000
ADV = 560          # advance of a letter
ASC, DESC = 820, -200


# ---------------------------------------------------------------- primitives (grid units, x 0..4, y 0..6)
def line(x1, y1, x2, y2):
    return [("pl", [(x1, y1), (x2, y2)])]


def poly(*pts, closed=False):
    pts = list(pts)
    if closed:
        pts.append(pts[0])
    return [("pl", pts)]


def arc(cx, cy, r, a0, a1, n=None):
    n = n or max(6, int(abs(a1 - a0) / 12))
    return [("pl", [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
                     cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)])]


def ring(cx, cy, r):
    return arc(cx, cy, r, 0, 360, 28)


def dot(x, y, r=0.34):
    return [("dot", (x, y, r))]


def cat(*parts):
    out = []
    for p in parts:
        out += p
    return out


# ---------------------------------------------------------------- the letters
LETTERS = {
    "A": cat(ring(2, 3, 1.35), line(2, 4.35, 2, 6), line(2, 1.65, 2, 0)),
    "B": cat(line(0.45, 0, 0.45, 6), dot(2.3, 0.6), dot(2.3, 3), dot(2.3, 5.4), dot(3.7, 3)),
    "C": cat(arc(2.2, 3, 1.9, 45, 315), dot(2.2, 3, 0.3)),
    "D": cat(poly((0.2, 6), (3.8, 6), (2, 0.4), closed=True), dot(2, 4.4, 0.3)),
    "E": cat(line(0.2, 0, 3.8, 0), line(0.2, 3, 2.7, 3), line(0.2, 6, 1.6, 6), dot(3.4, 5.4)),
    "F": cat(poly((2, 0), (3.8, 3), (2, 6), (0.2, 3), closed=True), line(2, 0, 2, -0.6 + 0.6)),
    "G": cat(ring(1.9, 3, 1.7), line(1.9, 3, 4, 3)),
    "H": cat(ring(1, 4.6, 0.9), ring(3, 1.4, 0.9), line(1.55, 3.95, 2.45, 2.05)),
    "I": cat(line(2, 0, 2, 6), dot(0.45, 5.5), dot(3.55, 0.5)),
    "J": cat(ring(2, 5.4, 0.55), line(2, 4.85, 2, 0.4), arc(2, 2.6, 1.8, 200, 340)),
    "K": cat(line(3.6, 6, 0.6, 3), line(0.6, 3, 3.6, 0), dot(3.3, 3, 0.3)),
    "L": cat(line(0.4, 6, 0.4, 0.3), line(0.4, 0.3, 3.8, 0.3), ring(2.6, 2.6, 0.75)),
    "M": cat(line(0.5, 0, 0.5, 2), line(2, 0, 2, 4), line(3.5, 0, 3.5, 6), line(0, 0, 4, 0)),
    "N": cat(line(0.5, 0, 0.5, 6), line(2, 0, 2, 4), line(3.5, 0, 3.5, 2), line(0, 0, 4, 0), dot(3.5, 4.4, 0.3)),
    "O": cat(ring(2, 3, 1.9), ring(2, 3, 0.8)),
    "P": cat(ring(2, 4.4, 1.3), line(1.3, 3.2, 0.5, 0), line(2.7, 3.2, 3.5, 0)),
    "Q": cat(ring(1.9, 3.3, 1.7), line(2.9, 1.2, 3.9, -0.1), line(2.9, -0.1, 3.9, 1.2)),
    "R": cat(ring(2, 2.4, 1.2), line(2, 3.6, 2, 6), line(1, 5, 3, 5)),
    "S": cat([("pl", [(2 + (0.15 + 1.75 * i / 48) * math.cos(math.radians(i * 11.25)), 3 + (0.15 + 1.75 * i / 48) * math.sin(math.radians(i * 11.25))) for i in range(0, 49)])]),
    "T": cat(poly((0.2, 0.9), (3.8, 0.9), (2, 5.8), closed=True), dot(2, 0.05, 0.3)),
    "U": cat(arc(2.2, 3, 1.9, 90, 270), arc(3.4, 3, 2.25, 122.3, 237.7)),
    "V": cat(poly((0.4, 6), (2, 3.9), (3.6, 6)), poly((0.4, 3.1), (2, 1), (3.6, 3.1))),
    "W": cat([("pl", [(0.2 + 3.6 * i / 40, 3 + 1.3 * math.sin(i / 40 * 4 * math.pi)) for i in range(41)])], dot(0.5, 0.5, 0.3), dot(3.5, 5.5, 0.3)),
    "X": cat(poly((0.2, 6), (1.6, 3), (0.2, 0)), poly((3.8, 6), (2.4, 3), (3.8, 0)), dot(2, 3, 0.3)),
    "Y": cat(arc(2, 4.2, 1.8, 180, 360), line(2, 2.4, 2, 0), dot(0.45, 6, 0.3), dot(3.55, 6, 0.3)),
    "Z": cat(poly((3, 6), (1, 3.4), (3, 2.6), (1, 0)), dot(0.5, 5.6, 0.3)),
}
# F had a stray zero-length stroke in the first draft; keep it harmless but real: a short foot
LETTERS["F"] = cat(poly((2, 0.9), (3.8, 3.4), (2, 5.9), (0.2, 3.4), closed=True), line(2, 0.9, 2, 0))


# digits: base-5 tally numerals (0 = small empty ring, 1-4 = ticks, 5-9 = a ring on top of 0-4 ticks)
def digit(d):
    parts = []
    ticks = d % 5
    if d == 0:
        return ring(2, 3, 1.2)
    base_y = 0.0
    parts += line(0.4, base_y, 3.6, base_y)
    for i in range(ticks):
        x = 2.0 + (i - (ticks - 1) / 2.0) * 0.95
        parts += line(x, base_y, x, 3.0)
    if d >= 5:
        parts += ring(2, 4.6, 1.15)
    return parts


PUNCT = {
    "-": line(0.8, 3, 3.2, 3),
    "–": line(0.4, 3, 3.6, 3),
    "—": line(0.2, 3, 3.8, 3),
    ".": dot(2, 0.45, 0.36),
    ",": cat(dot(2, 0.5, 0.34), line(2, 0.4, 1.4, -0.9)),
    ":": cat(dot(2, 1.0, 0.34), dot(2, 4.2, 0.34)),
    ";": cat(dot(2, 4.2, 0.34), dot(2, 1.0, 0.34), line(2, 0.9, 1.4, -0.4)),
    "!": cat(line(2, 6, 2, 2.2), dot(2, 0.5, 0.38)),
    "?": cat(arc(2, 4.3, 1.5, 160, -60), line(2.0, 2.8, 2.0, 2.2), dot(2, 0.5, 0.38)),
    "/": line(0.5, 0, 3.5, 6),
    "%": cat(ring(0.9, 4.9, 0.8), ring(3.1, 1.1, 0.8), line(0.4, 0, 3.6, 6)),
    "+": cat(line(0.6, 3, 3.4, 3), line(2, 1.6, 2, 4.4)),
    "×": cat(line(0.8, 1.2, 3.2, 4.8), line(0.8, 4.8, 3.2, 1.2)),
    "=": cat(line(0.6, 2.2, 3.4, 2.2), line(0.6, 3.8, 3.4, 3.8)),
    "(": arc(3.2, 3, 3.0, 125, 235),
    ")": arc(0.8, 3, 3.0, -55, 55),
    "·": dot(2, 3, 0.36),
    "'": line(2, 6, 2, 4.6),
    '"': cat(line(1.2, 6, 1.2, 4.6), line(2.8, 6, 2.8, 4.6)),
    "↑": cat(line(2, 0, 2, 5.6), poly((0.5, 3.8), (2, 5.8), (3.5, 3.8))),
    "→": cat(line(0, 3, 3.6, 3), poly((2.2, 4.8), (3.9, 3), (2.2, 1.2))),
    "▮": cat(poly((0.5, 0), (3.5, 0), (3.5, 6), (0.5, 6), closed=True), line(0.5, 0.5, 3.5, 0.5),
                  line(0.5, 1.5, 3.5, 1.5), line(0.5, 2.5, 3.5, 2.5), line(0.5, 3.5, 3.5, 3.5), line(0.5, 4.5, 3.5, 4.5),
                  line(0.5, 5.5, 3.5, 5.5)),      # solid bar (health bar, filled)
    "▯": poly((0.5, 0), (3.5, 0), (3.5, 6), (0.5, 6), closed=True),      # empty bar
    "●": dot(2, 3, 1.4),
}

# marks above a capital letter (Czech diacritics)
MARKS = {
    "caron": poly((1.0, 7.5), (2.0, 6.7), (3.0, 7.5)),
    "acute": line(1.4, 6.7, 2.7, 7.7),
    "ring": ring(2, 7.2, 0.5),
    "tick": line(3.3, 6.6, 3.9, 5.5),      # the apostrophe of ď and ť
}
ACCENTED = {
    "Á": ("A", "acute"), "Č": ("C", "caron"), "Ď": ("D", "tick"), "É": ("E", "acute"), "Ě": ("E", "caron"),
    "Í": ("I", "acute"), "Ň": ("N", "caron"), "Ó": ("O", "acute"), "Ř": ("R", "caron"), "Š": ("S", "caron"),
    "Ť": ("T", "tick"), "Ú": ("U", "acute"), "Ů": ("U", "ring"), "Ý": ("Y", "acute"), "Ž": ("Z", "caron"),
}


# ---------------------------------------------------------------- private-use copies (the learnable script, 2026-11-30)
# Every glyph is also at a private-use code point, PUA_SCALE larger (the default font's capitals are ~1.2x taller than these glyphs).
# AlienScript then gives a Label3D the game's normal font with this font as its fallback and writes the letters the hero has not
# learned yet (AlienPrimer) as private-use characters: one label can mix Czech letters and the script, at the same size as the
# Czech text. Keep pua() in sync with AlienScript.pua() and HIGH with AlienScript.HIGH.
PUA_SCALE = 1.2
HIGH = "–—↑→▮▯●"


def pua(ch):
    c = ord(ch)
    if c < 0x1000:
        return 0xE000 + c
    return 0xF000 + HIGH.index(ch)


# ---------------------------------------------------------------- outline building
def _octagon(cx, cy, r):
    return [(cx + r * math.cos(math.radians(22.5 + 45 * i)), cy + r * math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]


def _area(pts):
    return sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts))) / 2.0


def contours_for(prims, dx=0.0):
    """Every stroke is a capsule (rectangle + octagon caps), all clockwise, so the nonzero fill makes their union."""
    out = []
    hw = STROKE / 2.0
    for kind, data in prims:
        if kind == "dot":
            x, y, r = data
            out.append(_octagon((x + dx) * S, y * S, r * S))
            continue
        pts = [((x + dx) * S, y * S) for x, y in data]
        for a, b in zip(pts, pts[1:]):
            ax, ay = a
            bx, by = b
            ln = math.hypot(bx - ax, by - ay)
            if ln < 0.01:
                continue
            nx, ny = -(by - ay) / ln * hw, (bx - ax) / ln * hw
            out.append([(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)])
        for p in pts:
            out.append(_octagon(p[0], p[1], hw))
    fixed = []
    for c in out:
        if _area(c) > 0:      # TrueType outer contours run clockwise
            c = c[::-1]
        fixed.append(c)
    return fixed


def make_glyph(prims, dx=0.0, k=1.0):
    pen = TTGlyphPen(None)
    for c in contours_for(prims, dx):
        pen.moveTo((round(c[0][0] * k), round(c[0][1] * k)))
        for p in c[1:]:
            pen.lineTo((round(p[0] * k), round(p[1] * k)))
        pen.closePath()
    return pen.glyph()


def build():
    glyphs = {".notdef": make_glyph(poly((0.5, 0), (3.5, 0), (3.5, 6), (0.5, 6), closed=True), 0.0)}
    advances = {".notdef": ADV}
    cmap = {}
    order = [".notdef"]

    def add(name, prims, adv=ADV, codes=()):
        glyphs[name] = make_glyph(prims, (adv / S - 4.0) / 2.0 if prims else 0.0)
        advances[name] = adv
        order.append(name)
        for c in codes:
            cmap[ord(c)] = name
        if codes and prims:      # the same glyph PUA_SCALE larger at its private-use code point (see pua())
            glyphs["U_" + name] = make_glyph(prims, (adv / S - 4.0) / 2.0, PUA_SCALE)
            advances["U_" + name] = round(adv * PUA_SCALE)
            order.append("U_" + name)
            for c in codes:
                cmap[pua(c)] = "U_" + name

    add("space", [], 300, (" ", " "))
    for ch, prims in LETTERS.items():
        add("L_%04X" % ord(ch), prims, ADV, (ch, ch.lower()))
    for ch, (base, mark) in ACCENTED.items():
        add("L_%04X" % ord(ch), cat(LETTERS[base], MARKS[mark]), ADV, (ch, ch.lower()))
    for d in range(10):
        add("D_%d" % d, digit(d), ADV, (str(d),))
    for ch, prims in PUNCT.items():
        narrow = ch in ".,:;!'·\"|"
        add("P_%04x" % ord(ch), prims, 340 if narrow else ADV, (ch,))
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({n: (advances[n], 0) for n in order})
    fb.setupHorizontalHeader(ascent=ASC, descent=DESC)
    fb.setupNameTable({"familyName": "AlienScript", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=ASC, sTypoDescender=DESC, usWinAscent=ASC + 100, usWinDescent=-DESC)
    fb.setupPost()
    path = os.path.normpath(OUT)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fb.save(path)
    print("wrote", path, len(order), "glyphs")


if __name__ == "__main__":
    build()
