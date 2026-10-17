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


STEPS = {"pavement": pavement, "busstop": busstop, "fences": fences}

if __name__ == "__main__":
    sc = Scene()
    for name in sys.argv[1:] or STEPS:
        STEPS[name](sc)
    sc.save()
