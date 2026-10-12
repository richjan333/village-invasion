# Shared helpers for the side-cast iterations (run by tools/side_cast/run.py inside Blender).
# Coordinates: Blender Z-up, +X is the game's forward direction, origin at the feet (same as the glTF export).
import bpy, bmesh, math, os, subprocess
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
BASE_REV = "d6e0850"
MODELS = os.path.join(ROOT, "assets", "models")


def baseline(name, scratch):
    path = os.path.join(scratch, "baseline", name + ".glb")
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        data = subprocess.run(["git", "-C", ROOT, "show", f"{BASE_REV}:assets/models/{name}.glb"], check=True, capture_output=True).stdout
        with open(path, "wb") as f:
            f.write(data)
    return path


def fresh():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path):
    fresh()
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.context.scene.objects if o.parent is None and o.type != "CAMERA"]


def obj(name):
    o = bpy.data.objects.get(name)
    if o is None:
        raise KeyError(f"no object {name!r} in the model")
    return o


def mesh_objects():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def export(name, roots, out_dir=None):
    path = os.path.join(out_dir or MODELS, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    stack = list(roots)
    while stack:
        o = stack.pop()
        o.select_set(True)
        stack.extend(o.children)
    bpy.context.view_layer.objects.active = roots[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_lights=False, export_cameras=False)
    return path


def _lin(hexcol):
    h = hexcol.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x ** 2.2 for x in c) + (1.0,)


def material(name, hexcol, rough=0.8, metal=0.0):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = _lin(hexcol)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
    m.diffuse_color = _lin(hexcol)
    return m


def fabric(kind, a, b=None, c=None, perim=1.0, params=(0, 0, 0, 0), rough=0.9):
    """Procedural fabric material; the game reads the name 'pat|kind|A|B|C|perimeter|p1,p2,p3,p4' (scripts/art.gd)."""
    b = b or a
    c = c or a
    name = "pat|%s|%s|%s|%s|%.2f|%s" % (kind, a, b, c, perim, ",".join("%.3f" % p for p in params))
    return material(name, a, rough)


def _place(ob, parent):
    ob.parent = parent
    if parent is not None:
        ob.matrix_parent_inverse = parent.matrix_world.inverted()
    return ob


def _new(name, bm, mat, parent, smooth):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return _place(ob, parent)


def prim(name, kind, mat, loc, size, parent=None, rot=(0, 0, 0), segs=16, smooth=True):
    """Box / sphere / cylinder given in world coordinates; the mesh is baked, so the parent does not move it."""
    bm = bmesh.new()
    if kind == "box":
        bmesh.ops.create_cube(bm, size=1.0)
    elif kind == "sphere":
        bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=max(6, segs // 2), radius=0.5)
    elif kind == "cylinder":
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=0.5, radius2=0.5, depth=1.0)
    else:
        raise ValueError(kind)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Euler(rot).to_matrix(), verts=bm.verts)
    bmesh.ops.translate(bm, vec=loc, verts=bm.verts)
    return _new(name, bm, mat, parent, smooth and kind != "box")


def tube(name, p0, p1, r0, r1, mat, parent=None, segs=14, cap=True):
    """Tapered cylinder from world point p0 (radius r0) to p1 (radius r1)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    length = d.length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=length)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=q, verts=bm.verts)
    bmesh.ops.translate(bm, vec=(p0 + p1) * 0.5, verts=bm.verts)
    return _new(name, bm, mat, parent, True)


def lathe(name, profile, cx, cy, mat, parent=None, segs=28, arc=(0.0, 1.0)):
    """Surface of revolution around the vertical axis through (cx, cy). profile = [(z, rx, ry), ...] from bottom to top.
    arc = (start, end) as fractions of a full turn, so a partial shell can be left open at the front."""
    bm = bmesh.new()
    a0, a1 = arc
    closed = (a1 - a0) >= 0.999
    n = segs if closed else segs + 1
    rings = []
    for z, rx, ry in profile:
        ring = []
        for k in range(n):
            t = (a0 + (a1 - a0) * k / (segs if not closed else segs)) * 2 * math.pi
            ring.append(bm.verts.new((cx + rx * math.cos(t), cy + ry * math.sin(t), z)))
        rings.append(ring)
    bm.verts.ensure_lookup_table()
    for r in range(len(rings) - 1):
        a, b = rings[r], rings[r + 1]
        for k in range(n - 1 if not closed else n):
            k2 = (k + 1) % n
            try:
                bm.faces.new((a[k], a[k2], b[k2], b[k]))
            except ValueError:
                pass
    if closed:
        for ring, flip in ((rings[0], True), (rings[-1], False)):
            try:
                bm.faces.new(ring if not flip else list(reversed(ring)))
            except ValueError:
                pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _new(name, bm, mat, parent, True)


def recolor(names_or_objs, mat):
    for o in names_or_objs:
        ob = obj(o) if isinstance(o, str) else o
        ob.data.materials.clear()
        ob.data.materials.append(mat)


def bounds(objs=None):
    objs = objs or mesh_objects()
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            lo = Vector((min(lo.x, w.x), min(lo.y, w.y), min(lo.z, w.z)))
            hi = Vector((max(hi.x, w.x), max(hi.y, w.y), max(hi.z, w.z)))
    return lo, hi


def snapshot(tag, out_dir, size=520):
    """Workbench renders of the current scene: profile (camera on -Y), front (camera on +X, facing the viewer), game (3/4 from the front, above)."""
    os.makedirs(out_dir, exist_ok=True)
    scn = bpy.context.scene
    lo, hi = bounds()
    center = Vector(((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, lo.z + (hi.z - lo.z) * 0.5))
    span = max(hi.z - lo.z, 0.5)
    scn.render.engine = "BLENDER_WORKBENCH"
    sh = scn.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.show_object_outline = True
    scn.world = bpy.data.worlds.get("snap") or bpy.data.worlds.new("snap")
    scn.world.color = (0.62, 0.62, 0.66)
    scn.render.resolution_x = scn.render.resolution_y = size
    scn.render.image_settings.file_format = "PNG"
    cam = bpy.data.objects.get("snapcam")
    if cam is None:
        cam = bpy.data.objects.new("snapcam", bpy.data.cameras.new("snapcam"))
        scn.collection.objects.link(cam)
    cam.data.lens = 50
    scn.camera = cam
    views = {"profile": (0, -1, 0), "front": (1, 0, 0), "game": (0.6, -0.8, 0.25)}
    for v, d in views.items():
        cam.location = center + Vector(d).normalized() * span * 2.1
        cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
        scn.render.filepath = os.path.join(out_dir, f"{tag}_{v}.png")
        bpy.ops.render.render(write_still=True)


def warp(names_or_objs, fn):
    """Move mesh vertices in world space with fn(Vector) -> Vector; the objects and their pivots stay where they are."""
    for o in names_or_objs:
        ob = obj(o) if isinstance(o, str) else o
        inv = ob.matrix_world.inverted()
        for v in ob.data.vertices:
            v.co = inv @ fn(ob.matrix_world @ v.co)
        ob.data.update()


def remove(names):
    for n in names:
        ob = obj(n)
        me = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if me.users == 0:
            bpy.data.meshes.remove(me)


def set_color(mat_name, hexcol, rough=None):
    m = bpy.data.materials.get(mat_name)
    if m is None:
        raise KeyError(f"no material {mat_name!r}")
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = _lin(hexcol)
    if rough is not None:
        b.inputs["Roughness"].default_value = rough
    m.diffuse_color = _lin(hexcol)
    return m


def polish(objs=None, dist=1e-5):
    """Merge duplicate vertices and recompute normals; returns the number of vertices merged."""
    removed = 0
    for ob in objs or mesh_objects():
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        n0 = len(bm.verts)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=dist)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        removed += n0 - len(bm.verts)
        bm.to_mesh(ob.data)
        bm.free()
        ob.data.update()
    return removed
