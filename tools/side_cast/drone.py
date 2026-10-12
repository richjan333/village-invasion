# Dron-odstřelovač: zploštělý létající oční balon s červenou zorničkou a skleněnou čočkou.
import common as C
from mathutils import Vector

EYE_GLOW = "alien_cyan_emission"


def _centroid(names):
    pts = []
    for n in names:
        ob = C.obj(n)
        pts += [ob.matrix_world @ v.co for v in ob.data.vertices]
    return sum(pts, Vector()) / len(pts)


def it1():
    tris = sum(len(o.data.polygons) for o in C.mesh_objects())
    return (f"audit: tělo 0,98 m široké a 0,8 m vysoké (kulovité), oko a ústa v jantarové, vrtule nad tělem "
            f"(otáčí se z Spin empty), bez čočky a bez odlišení odstřelovací role, {tris} trojúhelníků")


def it2():
    c = _centroid(["Body"])
    C.warp(["Body"], lambda p: Vector((p.x, p.y, c.z + (p.z - c.z) * 0.9)))
    return "proporce: tělo zploštěno o 10 % na výšku, aby balon působil jako lehký létající disk, ne jako koule"


def it3():
    C.set_color(EYE_GLOW, "#ff3b2e", 0.4)
    return "kostým: zornice a záře oka červená (#ff3b2e), odlišná od azurových žláz běžce a od jantarové záře těžkooděnce"


def it4():
    lens = C.material("lens_glass", "#1a1020", 0.15)
    eye = C.obj("Eye")
    C.prim("Sniper_lens", "sphere", lens, (0.575, 0.0, 0.03), (0.06, 0.2, 0.2), eye, segs=16)
    c = _centroid(["Mouth_dark"])
    C.warp(["Mouth_dark"], lambda p: Vector((p.x, c.y + (p.y - c.y) * 0.45, p.z)))
    return "obličej: tmavá čočka před okem a užší štěrbina zornice, čitelná silueta odstřelovače"


def it5():
    before = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    merged = C.polish()
    after = sum(len(p.vertices) - 2 for o in C.mesh_objects() for p in o.data.polygons)
    return f"polish: sloučeno {merged} zdvojených vrcholů, normály přepočítány, trojúhelníky {before} -> {after}"


ITERATIONS = [it1, it2, it3, it4, it5]
