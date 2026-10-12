# Villager s kšiltovkou a brokovnicí: tracksuit s lemovkami, levá (podpůrná) ruka vedená u boku, ne přes břicho.
import bpy
import common as C
from mathutils import Vector

ARM_B = "ArmB"
GUN = "GunPivot"
STRIPES = ["Sleeve_stripes_Support_arm_and_hand", "Sleeve_stripes_Firing_arm_and_hand"]


def _forearm_band(name, mesh_name, x0, x1, parent, mat):
    ob = C.obj(mesh_name)
    pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
    sl = [p for p in pts if x0 <= p.x <= x1]
    cy = sum(p.y for p in sl) / len(sl)
    cz = sum(p.z for p in sl) / len(sl)
    d = sorted(((p.y - cy) ** 2 + (p.z - cz) ** 2) ** 0.5 for p in sl)
    r = d[len(d) // 2]
    C.tube(name, (x0, cy, cz), (x1, cy, cz), r * 1.08, r * 1.08, mat, parent, segs=16)


def _upper_arm_ring(name, z, parent, mat):
    """Lemovka kolem svislého rukávu ve výšce z (střed a poloměr interpolované podle rukávu v ArmB)."""
    c0 = Vector((0.02, 0.30, 1.12))
    c1 = Vector((0.03, 0.36, 0.86))
    t = (c0.z - z) / (c0.z - c1.z)
    c = c0.lerp(c1, t)
    r = 0.075 + (0.068 - 0.075) * t
    C.lathe(name, [(z - 0.008, r * 1.02, r * 1.02), (z, r * 1.08, r * 1.08), (z + 0.008, r * 1.02, r * 1.02)],
            c.x, c.y, mat, parent, segs=18)


def it1():
    stripe_tris = sum(len(C.obj(n).data.polygons) for n in STRIPES)
    C.remove(STRIPES)
    return (f"audit: rameno ArmB vyčnívá do y 0,48 (trup ±0,30), ruka visí mimo tělo na y −0,42 (z 0,40); "
            f"tři pruhy na rukávech (2 meshe, {stripe_tris} polygonů) odstraněny jako značkové pruhy")


def it2():
    cloth = bpy.data.materials["cloth_vinyl"]
    cuff = bpy.data.materials["cuff_vinyl"]
    skin = bpy.data.materials["skin_vinyl"]
    arm = C.obj(ARM_B)
    C.remove(["Support_arm_and_hand"])
    C.tube("Support_sleeve_upper", (0.02, 0.30, 1.12), (0.03, 0.36, 0.86), 0.075, 0.068, cloth, arm, segs=16)
    C.tube("Support_sleeve_fore", (0.03, 0.36, 0.86), (0.04, 0.37, 0.64), 0.068, 0.06, cloth, arm, segs=16)
    C.tube("Support_cuff", (0.04, 0.37, 0.64), (0.04, 0.37, 0.60), 0.063, 0.063, cuff, arm, segs=16)
    C.prim("Support_hand", "sphere", skin, (0.05, 0.37, 0.55), (0.085, 0.07, 0.11), arm, segs=14)
    return "proporce: podpůrná ruka přestavěna jako svěšená paže u vnější strany stehna (rameno v obrysu trupu, zápěstí na 0,60 m), plovoucí ruka a boule odstraněny"


def it3():
    piping = C.material("piping_ochre", "#b8893a", 0.7)
    _upper_arm_ring("Support_piping", 0.93, C.obj(ARM_B), piping)
    _forearm_band("Firing_piping", "Firing_arm_and_hand", 0.18, 0.24, C.obj(GUN), piping)
    C.set_color("cloth_vinyl", "#1b3f7a")
    return "kostým: místo tří značkových pruhů jedna jednoduchá ochrová lemovka na obou rukávech; tracksuit o něco světlejší modř (#1b3f7a)"


def it4():
    C.set_color("hair_vinyl", "#4a3323", 0.7)
    lip = C.material("lip_rose", "#9a5244", 0.6)
    C.recolor(["Mouth"], lip)
    C.warp(["Mouth"], lambda p: Vector((p.x, p.y, p.z + 0.010 * (p.y / 0.045) ** 2)))
    return "obličej: ústa místo tmavého ořechu růžová s mírným úsměvem, vlasy a obočí světleji hnědé"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
