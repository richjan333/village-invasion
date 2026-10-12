# Mladá žena v pruhovaném svetru s culíkem: podpůrná paže svěšená u boku s pruhy, malinové doplňky, čitelné oči.
import bpy
import common as C
from mathutils import Vector

ARM_B = "ArmB"
SLEEVE_UP = ((0.0, 0.28, 1.04), 0.070, (0.03, 0.32, 0.78), 0.065)
SLEEVE_FORE = ((0.03, 0.32, 0.78), 0.065, (0.04, 0.33, 0.58), 0.058)


def _band(name, z, c0, r0, c1, r1, parent, mat):
    t = (c0.z - z) / (c0.z - c1.z)
    c = c0.lerp(c1, t)
    r = r0 + (r1 - r0) * t
    C.lathe(name, [(z - 0.006, r * 1.0, r * 1.0), (z, r * 1.07, r * 1.07), (z + 0.006, r * 1.0, r * 1.0)],
            c.x, c.y, mat, parent, segs=18)


def it1():
    tris = sum(len(o.data.polygons) for o in C.mesh_objects())
    return (f"audit: podpůrný rukáv (Support_striped_sleeve) vyboulený na y 0,39 v úrovni ramene, "
            f"ruka s navy manžetou přes boky na y −0,34 (z 0,31–0,49); pruhy svetru jsou geometrie trupu, "
            f"{tris} trojúhelníků celkem")


def it2():
    cloth = bpy.data.materials["cloth_vinyl"]
    cuff = bpy.data.materials["cuff_vinyl"]
    skin = bpy.data.materials["skin_vinyl"]
    arm = C.obj(ARM_B)
    C.remove(["Support_striped_sleeve", "Support_arm_and_hand", "Support_cuff"])
    C.tube("Support_sleeve_upper", SLEEVE_UP[0], SLEEVE_UP[2], SLEEVE_UP[1], SLEEVE_UP[3], cloth, arm, segs=16)
    C.tube("Support_sleeve_fore", SLEEVE_FORE[0], SLEEVE_FORE[2], SLEEVE_FORE[1], SLEEVE_FORE[3], cloth, arm, segs=16)
    C.tube("Support_cuff", (0.04, 0.33, 0.58), (0.04, 0.33, 0.54), 0.060, 0.060, cuff, arm, segs=16)
    C.prim("Support_hand", "sphere", skin, (0.05, 0.33, 0.50), (0.085, 0.07, 0.11), arm, segs=14)
    return "proporce: podpůrná paže svěšená podél boku na y 0,33 (u okraje svetru, mimo boky), boule ramene a přechod přes boky odstraněny"


def it3():
    navy = bpy.data.materials["cuff_vinyl"]
    arm = C.obj(ARM_B)
    up0, up1 = Vector(SLEEVE_UP[0]), Vector(SLEEVE_UP[2])
    fo0, fo1 = Vector(SLEEVE_FORE[0]), Vector(SLEEVE_FORE[2])
    for z in (0.95, 0.88):
        _band(f"Support_stripe_{int(z * 100)}", z, up0, SLEEVE_UP[1], up1, SLEEVE_UP[3], arm, navy)
    for z in (0.72, 0.66):
        _band(f"Support_stripe_{int(z * 100)}", z, fo0, SLEEVE_FORE[1], fo1, SLEEVE_FORE[3], arm, navy)
    C.set_color("accent_vinyl", "#c23b5a")
    return "kostým: svetrové pruhy přeneseny na podpůrný rukáv jako navy kroužky (2 nahoře, 2 na předloktí); doplňky a sponky místo růžové na malinovou (#c23b5a)"


def it4():
    C.set_color("lip_rose", "#b35a5a", 0.6)
    C.warp(["Mouth"], lambda p: Vector((p.x, p.y, p.z + 0.008 * (p.y / 0.045) ** 2)))
    for n in ("Eye_pupil", "Eye_pupil.001"):
        ob = C.obj(n)
        pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
        c = sum(pts, Vector()) / len(pts)
        C.warp([n], lambda p, c=c: Vector((p.x, c.y + (p.y - c.y) * 1.2, c.z + (p.z - c.z) * 1.2)))
    return "obličej: rty teplejší s mírným úsměvem, zornice o 20 % větší (čitelnější oči na herní vzdálenost)"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
