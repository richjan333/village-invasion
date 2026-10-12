# Milan: starší muž v kabátu (baret, tvíd, kalhoty, šle). Hlava a obličej se mění kolem páteře, pivoty zůstávají.
import math
from mathutils import Vector
import common as C

HEAD = ["Milan_head", "Ear", "Ear.001", "Ear_inner", "Ear_inner.001", "Eye_glint", "Eye_glint.001", "Eye_iris", "Eye_iris.001",
        "Eye_pupil", "Eye_pupil.001", "Eye_white", "Eye_white.001", "Grey_brow", "Grey_brow.001", "Moustache_sculpt",
        "Moustache_sculpt.001", "Mouth", "Nose", "Nose_bridge", "Green_beret", "Beret_band", "Beret_stalk"] + \
       ["Side_grey_hair" + s for s in ["", ".001", ".002", ".003", ".004", ".005", ".006", ".007"]]
NECK_Z = 1.19
HEAD_S = 0.84


def it1():
    C.remove(["Nose_bridge.001"])
    return "audit: odstraněn duplicitní Nose_bridge.001 (stejné hranice); hlava 0,45 m z 1,75 m (~1:3,9), ramenní sedla přečnívají, obočí jako dvě pásky"


def it2():
    c = Vector((0.0, 0.0, NECK_Z))
    C.warp([o for o in HEAD if o != "Nose_bridge.001"], lambda p: c + (p - c) * HEAD_S)
    def hem(p):
        if p.z < 0.55:
            p = Vector((p.x, p.y, p.z + 0.12 * (0.55 - p.z) / 0.20))
        return p
    C.warp(["Open_long_coat"], hem)
    return "proporce: hlava 0,84× kolem krku, hem kabátu zvednut o ~0,12 m (nohy čitelnější)"


def it3():
    C.set_color("coat_brown_tweed", "#5e4229")
    C.set_color("coat_fold_brown", "#4a331f")
    C.set_color("trousers_charcoal", "#2b3038")
    C.set_color("shirt_cream", "#d9d0b6")
    C.set_color("beret_dark_green", "#2f4a33")
    C.prim("Beret_badge", "box", C.material("buckle_brass", "#b08a3a", 0.35, 0.8), (0.205, 0.0, 1.575), (0.012, 0.045, 0.045), C.obj("MilanCodex"))
    C.tube("Watch_chain", (0.18, -0.12, 0.95), (0.22, -0.03, 0.82), 0.006, 0.006, C.material("buckle_brass", "#b08a3a", 0.35, 0.8), C.obj("MilanCodex"), segs=8)
    return "kostým: tvíd hnědší (#5e4229), kalhoty uhel, košile smetanová, baret tmavě zelený, odznak na baretu a řetízek hodinek"


def it4():
    for n, s in (("Grey_brow", -1), ("Grey_brow.001", 1)):
        def brow(p, s=s):
            t = 1.0 - (p.y * s - 0.02) / 0.13
            return Vector((p.x, p.y, p.z + 0.010 * max(0.0, min(1.0, t))))
        C.warp([n], brow)
    lip = C.material("lip_rose", "#9a5244", 0.6)
    C.recolor(["Mouth"], lip)
    C.warp(["Mouth"], lambda p: Vector((p.x, p.y, p.z + 0.012 * (p.y / 0.04) ** 2)))
    return "obličej: vnitřní konce obočí zvednuty (laskavější, méně zamračený výraz), ústa růžová s mírným úsměvem"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
