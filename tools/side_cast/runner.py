# Běžec: tmavě červený drápatý tvor se světelnými žlázami; užší tělo, kratší ocas, čitelné oči.
import common as C
from mathutils import Vector

GLOW = "alien_cyan_emission"


def _centroid(name):
    ob = C.obj(name)
    pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
    return sum(pts, Vector()) / len(pts)


def it1():
    tris = sum(len(o.data.polygons) for o in C.mesh_objects())
    return (f"audit: tělo široké (y ±0,33), ocas 1,06 m, světelné žlázy a ústa jsou materiál "
            f"'alien_cyan_emission', ale barva je jantarová (1,0/0,6/0,02); oči nejsou čitelné, {tris} trojúhelníků")


def it2():
    cen = _centroid("Body")
    C.warp(["Body"], lambda p: Vector((p.x, cen.y + (p.y - cen.y) * 0.88, p.z)))
    tail = _centroid("Tail")
    C.warp(["Tail"], lambda p: Vector((tail.x + (p.x - tail.x) * 0.75, p.y, p.z)))
    return "proporce: tělo zúženo o 12 % na šířku, ocas zkrácen o čtvrtinu, aby běžec působil lehčeji a rychleji"


def it3():
    C.set_color(GLOW, "#34d8e6", 0.45)
    C.set_color("alien_chitin", "#3d0a10", 0.6)
    return "kostým: žlázy a ústní záře skutečně azurová (#34d8e6), chitin tmavší (#3d0a10) pro kontrast se světlejšími hřbety"


def it4():
    glow = C.material(GLOW, "#34d8e6", 0.45)
    for side, y in (("L", 0.09), ("R", -0.09)):
        C.prim(f"Eye_glow_{side}", "sphere", glow, (0.62, y, 1.45), (0.06, 0.07, 0.06), C.obj("Head"), segs=12)
    return "obličej: dvě azurové oční žlázy na čele hlavy, lépe čitelné na herní vzdálenost než ústa"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
