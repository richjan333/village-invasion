# Těžkooděnec: masivní tvor s kanónem na levé paži; kratší hlaveň, ocelové pláty, čelo s obočím.
import common as C
from mathutils import Vector

PLATE = "alien_plate_edge"


def _centroid(names):
    pts = []
    for n in names:
        ob = C.obj(n)
        pts += [ob.matrix_world @ v.co for v in ob.data.vertices]
    return sum(pts, Vector()) / len(pts)


def it1():
    tris = sum(len(o.data.polygons) for o in C.mesh_objects())
    return (f"audit: kanón na levé paži přes 1,07 m, pancíř 'alien_plate_edge' se zbarvuje jako tělo, "
            f"oči a čelo bez výrazu; hlava s vizorem a ústy (dark/glow), {tris} trojúhelníků")


def it2():
    c = _centroid(["Cannon_shell"])
    C.warp(["Cannon_shell", "Cannon_muzzle"], lambda p: Vector((c.x + (p.x - c.x) * 0.8, p.y, p.z)))
    return "proporce: kanón zkrácen o 20 % (hlaveň 1,07 → 0,86 m), aby nevyčuhoval tak daleko od těla"


def it3():
    C.set_color(PLATE, "#5b5862", 0.5)
    return "kostým: pancíř ocelově šedofialový (#5b5862) místo tmavého chitinu, aby byl oddělený od tělových ploch"


def it4():
    plate = C.material(PLATE, "#5b5862", 0.5)
    head = C.obj("Head")
    for side, y in (("L", 0.11), ("R", -0.11)):
        C.prim(f"Brow_ridge_{side}", "box", plate, (0.46, y, 2.20), (0.06, 0.10, 0.04), head)
    for n in ("Mouth_dark", "Mouth_glow"):
        c = _centroid([n])
        C.warp([n], lambda p, c=c: Vector((p.x, c.y + (p.y - c.y) * 0.6, p.z)))
    return "obličej: dva ocelové obočí nad vizorem, ústa užší (bojovější výraz)"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
