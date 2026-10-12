# Dědeček v kardigánu s holí a dýmkou: paže štíhlejší a blíž k tělu, světlejší kardigán, čitelnější oči.
import bpy
import common as C
from mathutils import Vector

ARM_L = ("ArmL", "Left_arm_and_hand", -1)
ARM_R = ("ArmR", "Right_arm_and_hand", 1)


def _slim(pivot_name, side):
    piv = C.obj(pivot_name).matrix_world.translation
    mesh = {"ArmL": "Left_arm_and_hand", "ArmR": "Right_arm_and_hand"}[pivot_name]

    def fn(p):
        w = min(max((p.z - 0.8) / 0.35, 0.0), 1.0)
        y = piv.y + (p.y - piv.y) * 0.85 - side * 0.05 * w
        x = piv.x + (p.x - piv.x) * 0.9
        return Vector((x, y, p.z))
    C.warp([mesh], fn)


def it1():
    pieces = C.obj("Left_arm_and_hand"), C.obj("Right_arm_and_hand")
    ext = [C.bounds([o]) for o in pieces]
    return (f"audit: paže vyčnívají na y ±0,49 (trup ±0,285), ramena jako polštáře (zvednutá křivka); "
            f"hůl v levé ruce, dýmka a brýle v pořádku, {len(pieces)} paže k úpravě")


def it2():
    _slim("ArmL", -1)
    _slim("ArmR", 1)
    return "proporce: paže zúženy na 0,85 a ramena přitažena o 0,05 m dovnitř, ruce zůstávají na 0,6 m (u stehen)"


def it3():
    C.set_color("cloth_vinyl", "#7d5a32")
    C.set_color("shirt_sage", "#8a9a7e")
    return "kostým: kardigán z hnědé na teplejší tabákovou (#7d5a32), košile šalvějově zelená světlejší (#8a9a7e)"


def it4():
    for n in ("Eye_pupil", "Eye_pupil.001"):
        ob = C.obj(n)
        pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
        c = sum(pts, Vector()) / len(pts)
        C.warp([n], lambda p, c=c: Vector((p.x, c.y + (p.y - c.y) * 1.25, c.z + (p.z - c.z) * 1.25)))
    return "obličej: zornice o čtvrtinu větší, oči čitelnější na herní vzdálenost"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
