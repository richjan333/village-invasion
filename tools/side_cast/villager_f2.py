# Žena v domácím šatu s natáčkami: podpůrná paže svěšená u boku, tyrkysová šerpa, střídmé rty a obočí.
import bpy
import common as C
from mathutils import Vector

ARM_B = "ArmB"


def it1():
    tris = sum(len(o.data.polygons) for o in C.mesh_objects())
    return (f"audit: podpůrná paže (Support_arm_and_hand) zvednutá do z 1,20 a vyboulená na +Y (0,45), "
            f"ruka s manžetou přechází přes stehno na y −0,39; šerpa a manžety tmavě růžové/krémové, "
            f"{tris} trojúhelníků celkem")


def it2():
    cloth = bpy.data.materials["cloth_vinyl"]
    cuff = bpy.data.materials["cuff_vinyl"]
    skin = bpy.data.materials["skin_vinyl"]
    arm = C.obj(ARM_B)
    C.remove(["Support_arm_and_hand", "Support_cuff"])
    C.tube("Support_sleeve_upper", (0.0, 0.34, 1.08), (0.03, 0.38, 0.80), 0.072, 0.066, cloth, arm, segs=16)
    C.tube("Support_sleeve_fore", (0.03, 0.38, 0.80), (0.04, 0.38, 0.60), 0.066, 0.060, cloth, arm, segs=16)
    C.tube("Support_cuff", (0.04, 0.38, 0.60), (0.04, 0.38, 0.56), 0.063, 0.063, cuff, arm, segs=16)
    C.prim("Support_hand", "sphere", skin, (0.05, 0.38, 0.53), (0.085, 0.07, 0.11), arm, segs=14)
    return "proporce: podpůrná paže svěšená podél boku na y 0,38 (u okraje sukně), rameno v obrysu trupu, zvednutý boule a přechod přes stehno odstraněny"


def it3():
    C.set_color("housecoat_sash", "#4a7a78")
    C.set_color("cuff_vinyl", "#efe4cc")
    return "kostým: šerpa a mašle z tmavě růžové na tyrkysovou (#4a7a78), manžety a límec krémové (#efe4cc)"


def it4():
    C.set_color("lip_rose", "#a84f56", 0.6)
    C.warp(["Mouth"], lambda p: Vector((p.x, p.y, p.z + 0.008 * (p.y / 0.045) ** 2)))
    for n, s in (("Brow", -1), ("Brow.001", 1)):
        def brow(p, s=s):
            t = 1.0 - (p.y * s - 0.02) / 0.12
            return Vector((p.x, p.y, p.z + 0.006 * max(0.0, min(1.0, t))))
        C.warp([n], brow)
    return "obličej: rty teplejší a s mírným úsměvem, vnitřní konce obočí mírně zvednuty"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
