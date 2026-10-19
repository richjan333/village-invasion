#!/usr/bin/env python3
"""Scripted scenery fixes for part 1 (docs/PLAN_part1_fixes.md). Run from the repo root; each step is applied once and the result is committed
(git history is the undo). Steps are selected by name: tools/fix_part1.py pavement busstop fences ..."""
import sys
sys.path.insert(0, "tools")
from scenery_edit import Scene

PAVEMENT_VEG = ("hedge", "hedge2", "hedge3", "bush_round")


def pavement(sc):
    """B3: hedges and round bushes standing on the pavement (z 1.1 .. 1.4) are removed; gardens keep theirs."""
    gone = sc.delete(lambda n: n.model in PAVEMENT_VEG and n.pos and 1.1 <= n.pos[2] <= 1.4 and n.pos[0] < 920.0)
    print("pavement: removed", len(gone))


def busstop(sc):
    """B4: the bus stop (Blocks around x 68.5, z -0.9) moves from the garden line onto the pavement; the hero walks behind it."""
    sel = sc.find(lambda n: n.type == "MeshInstance3D" and n.pos and 66.5 <= n.pos[0] <= 70.6 and -1.6 <= n.pos[2] <= -0.1 and n.pos[1] > 0.22)
    for n in sel:
        n.move(dz=1.8)
    print("busstop: moved", len(sel))


FENCE_Z = -0.7
PANEL_HALF = 1.06     # fence_wire is 2.12 m wide
PILLAR_HALF = 0.29    # gate_pillar is 0.58 m wide


def fences(sc):
    """B1: the front fences butt end to end. A gate is two pillars 2.6 m apart (opening 2.0 m); every other hole shorter than 6 m is filled with
    (slightly stretched) panels; where a fence ends at a side street or other long opening it gets an end post, so it only ever ends in a post."""
    els = sc.find(lambda n: n.model in ("fence_wire", "gate_pillar") and n.pos and abs(n.pos[2] - FENCE_Z) < 0.01 and 0.0 <= n.pos[0] < 925.0)
    iv = []
    pillars = sorted(n.pos[0] for n in els if n.model == "gate_pillar")
    for n in els:
        x = n.pos[0]
        h = PANEL_HALF if n.model == "fence_wire" else PILLAR_HALF
        iv.append((x - h, x + h, n.model))
    for a, b in zip(pillars, pillars[1:]):
        if abs((b - a) - 2.6) < 0.06:
            iv.append((a, b, "gate"))
    iv.sort()
    holes = []
    cur_end, cur_kind = iv[0][1], iv[0][2]
    for a, b, k in iv[1:]:
        if a - cur_end > 0.04:
            holes.append((cur_end, a, cur_kind, k))
        if b > cur_end:
            cur_end, cur_kind = b, k
    filled = posts = 0
    for a, b, kl, kr in holes:
        w = b - a
        if w < 6.0:
            n = max(1, int(-(-w // 2.0)))
            seg = w / n
            for i in range(n):
                cx = a + seg * (i + 0.5)
                sc.add_prop("fence_wire", cx, 0.0, FENCE_Z, scale=((seg + 0.1) / (2 * PANEL_HALF), 1.0, 1.0))
                filled += 1
        elif w < 25.0:
            if kl == "fence_wire":
                sc.add_prop("gate_pillar", a - PILLAR_HALF + 0.05, 0.0, FENCE_Z)
                posts += 1
            if kr == "fence_wire":
                sc.add_prop("gate_pillar", b + PILLAR_HALF - 0.05, 0.0, FENCE_Z)
                posts += 1
    print("fences: holes", len(holes), "filled with", filled, "panels, end posts", posts)


def banners(sc):
    """A4: the two slogan banners on posts (VZORNÁ OBEC at 370-380, SPARTAKIÁDA at 498-508) stood right at a street lamp: centred between the lamps
    (377.5 and 513.5). Their text is a label in level.gd (_signs), moved there by the same amount."""
    n = 0
    for x0, dx in ((370.0, 2.5), (498.0, 10.5)):
        for b in sc.find(lambda b: b.type == "MeshInstance3D" and b.pos and x0 - 0.2 <= b.pos[0] <= x0 + 10.2 and abs(b.pos[2] - 1.8) < 0.01 and b.pos[1] > 2.0):
            b.move(dx=dx)
            n += 1
    print("banners: moved", n)


ESTATES = ((340.0, 680.0), (813.0, 856.0))
PANEL_BLOCKS = ("panelak_t5", "panelak_t6", "panelak_t7", "panelak3", "panelak3b")


def _in_estate(x):
    return any(a <= x < b for a, b in ESTATES)


def estate(sc):
    """C1: the prefab estates have no garden fences at all (wire panels, gate pillars, their concrete plinths and the privet behind them go);
    instead a row of flower beds runs along the front wall of every block on the street (the entrance with its canopy stays free)."""
    def fence(n):
        p = n.pos
        if not p or not _in_estate(p[0]):
            return False
        if n.model in ("fence_wire", "gate_pillar") and abs(p[2] + 0.7) < 0.01:
            return True
        if n.model in ("hedge", "hedge2", "hedge3") and abs(p[2] + 1.3) < 0.1:
            return True
        return n.type == "MeshInstance3D" and n.size == (2.0, 0.4, 0.2) and abs(p[2] + 0.6) < 0.01
    gone = sc.delete(fence)
    beds = 0
    for b in sc.find(lambda n: n.model in PANEL_BLOCKS and n.pos and _in_estate(n.pos[0]) and abs(n.pos[2] + 6.0) < 0.01):
        bx = b.pos[0]
        for k in range(5):
            sc.add_prop("flowerbed", bx - 5.0 + k * 1.8, 0.0, -5.5)
            beds += 1
    print("estate: removed", len(gone), "fence pieces, added", beds, "flower beds")


CAR_PARKS = ((416.0, 24.0), (544.0, 22.0), (642.0, 24.0))     # level.gd ESTATES: x0 and length of every car park
GARAGE_DOORS = ((0.55, 0.33, 0.24), (0.36, 0.45, 0.36), (0.42, 0.47, 0.55), (0.62, 0.52, 0.32), (0.5, 0.28, 0.24))


def garages(sc, x0, x1, z_front, rng):
    """A row of the concrete lock-up garages every estate has (doors toward the street), as Blocks."""
    n = int((x1 - x0) // 3.0)
    w = n * 3.0
    cx = (x0 + x1) / 2.0
    sc.add_block((cx, 1.2, z_front - 2.6), (w, 2.4, 5.2), (0.62, 0.6, 0.57))
    sc.add_block((cx, 2.5, z_front - 2.5), (w + 0.3, 0.2, 5.6), (0.45, 0.44, 0.43))
    for i in range(n):
        gx = cx - w / 2.0 + 1.5 + i * 3.0
        sc.add_block((gx, 1.05, z_front + 0.03), (2.5, 2.0, 0.06), rng.choice(GARAGE_DOORS))
        sc.add_block((gx, 1.05, z_front + 0.07), (0.05, 1.8, 0.04), (0.25, 0.25, 0.27))


def background(sc):
    """C3: the estates looked empty behind the car parks and the supermarket. Each car park gets a row of garages at its back and a block of flats
    behind that with trees between; the supermarket (x 489) gets a block of flats behind it."""
    import random
    rng = random.Random(1985)
    blocks = ("panelak_t5", "panelak_t6", "panelak_t7")
    for x0, ln in CAR_PARKS:
        garages(sc, x0 + 1.0, x0 + ln - 1.0, -17.2, rng)
        cx = x0 + ln / 2.0
        sc.add_prop(rng.choice(blocks), cx, 0.0, -34.0, shadow=False)
        for k in range(4):
            sc.add_prop(rng.choice(("oak", "oak2", "pine", "fruit_tree")), x0 + 2.0 + k * (ln - 4.0) / 3.0 + rng.uniform(-1, 1), 0.0, -25.0 + rng.uniform(-1.5, 1.5),
                        scale=(1.0,) * 3, shadow=False)
    sc.add_prop("panelak_t6", 489.0, 0.0, -30.0, shadow=False)
    for tx in (484.0, 494.0):
        sc.add_prop("oak", tx, 0.0, -18.0 + rng.uniform(-1, 1), shadow=False)
    print("background: garages and blocks behind", len(CAR_PARKS), "car parks, a block behind the supermarket")


def kiosk(sc, x, z):
    """A newspaper kiosk (trafika) of Blocks; its TRAFIKA sign text is a label in level.gd (_signs, OLD_VILLAGE_SIGNS)."""
    sc.add_block((x, 1.2, z), (2.4, 2.4, 1.8), (0.86, 0.8, 0.66))
    sc.add_block((x, 2.48, z + 0.1), (2.9, 0.16, 2.3), (0.55, 0.16, 0.14))
    sc.add_block((x, 2.78, z + 0.92), (2.4, 0.42, 0.06), (0.95, 0.82, 0.25))
    sc.add_block((x, 1.45, z + 0.91), (1.9, 0.95, 0.04), (0.55, 0.72, 0.78))
    sc.add_block((x, 0.95, z + 1.05), (2.0, 0.06, 0.3), (0.5, 0.33, 0.2))
    for k, c in enumerate(((0.9, 0.9, 0.86), (0.85, 0.25, 0.2), (0.3, 0.45, 0.75), (0.95, 0.85, 0.4))):
        sc.add_block((x - 0.75 + k * 0.5, 1.5, z + 0.94), (0.34, 0.46, 0.02), c)


def old_village(sc):
    """D1: the stretch 680-855 m (old village, Tuzex and the fire station, the second estate) was half empty. Front row: a pub at 684.3, a block of
    flats between the chapel and Tuzex, a butcher's beside Tuzex, a newspaper kiosk by the fire station; behind the village green a row of old
    family houses; panel blocks in the back row all the way. Shop signs: level.gd OLD_VILLAGE_SIGNS."""
    import random
    rng = random.Random(1986)
    # the pub stands where the fence ran in front of nothing: those panels and their plinths go, the fence ends in a post
    gone = sc.delete(lambda n: n.pos and 679.5 <= n.pos[0] <= 688.5 and ((n.model == "fence_wire" and abs(n.pos[2] + 0.7) < 0.01)
                     or (n.type == "MeshInstance3D" and n.size == (2.0, 0.4, 0.2) and abs(n.pos[2] + 0.6) < 0.01)))
    sc.add_prop("gate_pillar", 688.2, 0.0, -0.7)
    sc.add_prop("shop_a", 684.3, 0.0, -6.0)
    sc.add_prop("panelak3", 767.5, 0.0, -6.0)
    for k in range(5):
        sc.add_prop("flowerbed", 762.5 + k * 1.8, 0.0, -5.5)
    sc.add_prop("shop_a", 786.4, 0.0, -6.0)
    kiosk(sc, 802.6, -3.2)
    sc.add_prop("oak2", 811.5, 0.0, -4.5, shadow=False)
    # behind the village green: old family houses facing the street, and fruit trees
    for hx, m in ((703.0, "house_b"), (716.5, "house_e"), (730.0, "house_g"), (743.5, "house_h")):
        sc.add_prop(m, hx, 0.0, -18.0, shadow=False)
        sc.add_prop("fruit_tree", hx + 6.0, 0.0, -16.0 + rng.uniform(-1, 1), shadow=False)
    # the back row of panel blocks
    for bx, m in ((690.0, "panelak_t6"), (723.0, "panelak_t5"), (752.0, "panelak_t7"), (782.0, "panelak_t5"), (798.0, "panelak_t7"),
                  (828.0, "panelak_t6"), (845.0, "panelak_t5")):
        sc.add_prop(m, bx, 0.0, -34.0, shadow=False)
    print("old_village: removed", len(gone), "fence pieces; pub, block, butcher's, kiosk, 4 houses, 7 back blocks")


STEPS = {"pavement": pavement, "busstop": busstop, "fences": fences, "banners": banners, "estate": estate, "background": background, "old_village": old_village}

if __name__ == "__main__":
    sc = Scene()
    for name in sys.argv[1:] or STEPS:
        STEPS[name](sc)
    sc.save()
