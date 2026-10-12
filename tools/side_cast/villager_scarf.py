# Venkovanka v šatech s zástěrou a šátkem: podpůrná ruka vedená u boku, tlumené barvy šatů, mírnější výraz.
import bpy
import common as C
from mathutils import Vector

ARM_B = "ArmB"


def it1():
    tris = sum(len(o.data.polygons) for o in C.mesh_objects())
    return (f"audit: rameno ArmB vyčnívá do y 0,47 (trup ±0,29), ruka přechází přes tělo na y −0,41 (z 0,30–0,40), "
            f"podpůrná manžeta na −Y stranu; šaty jen na levé noze (Lower_dress_L), {tris} trojúhelníků celkem")


def it2():
    cloth = bpy.data.materials["cloth_vinyl"]
    cuff = bpy.data.materials["cuff_vinyl"]
    skin = bpy.data.materials["skin_vinyl"]
    arm = C.obj(ARM_B)
    C.remove(["Support_arm_and_hand", "Support_cuff"])
    C.tube("Support_sleeve_upper", (0.0, 0.30, 1.04), (0.03, 0.36, 0.80), 0.075, 0.068, cloth, arm, segs=16)
    C.tube("Support_sleeve_fore", (0.03, 0.36, 0.80), (0.04, 0.37, 0.60), 0.068, 0.06, cloth, arm, segs=16)
    C.tube("Support_cuff", (0.04, 0.37, 0.60), (0.04, 0.37, 0.56), 0.063, 0.063, cuff, arm, segs=16)
    C.prim("Support_hand", "sphere", skin, (0.05, 0.37, 0.49), (0.085, 0.07, 0.11), arm, segs=14)
    return "proporce: podpůrná paže přestavěna jako svěšená podél boku (rameno v obrysu trupu, zápěstí na 0,56 m), přechod přes tělo a plovoucí ruka odstraněny"


def it3():
    C.set_color("cloth_vinyl", "#a4606b")
    C.set_color("cream_trim", "#e0d0ae")
    return "kostým: šaty z výrazné růže na tlumenou stará růži (#a4606b), zástěra a lemy světleji krémové (#e0d0ae)"


def it4():
    for n, s in (("Brow", -1), ("Brow.001", 1)):
        def brow(p, s=s):
            t = 1.0 - (p.y * s - 0.02) / 0.12
            return Vector((p.x, p.y, p.z + 0.009 * max(0.0, min(1.0, t))))
        C.warp([n], brow)
    return "obličej: vnitřní konce obočí zvednuty (méně přísný výraz), ostatní tvary beze změny"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
