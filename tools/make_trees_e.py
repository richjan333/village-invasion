# Trees and hedges in "variant E": a real branch skeleton with leaf-card clusters (no more balls).
# Run:  blender -b --python tools/make_trees_e.py            (writes assets/models/oak.glb, oak2.glb, oak3.glb, hedge.glb, hedge2.glb, hedge3.glb)
#       blender -b --python tools/make_trees_e.py -- oak     (only the listed models)
# Contract = the old models: origin at the centre of the base on the ground, same overall size, opaque materials, vertex colours for the leaf tones
# (material name contains "vertex" so Art._restyle keeps it on the toon shader; "leafcard" turns the outline off, outlines on thin cards look dirty).
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "models")
ONLY = set(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else set()

PALETTES = {
    "green":  ((0.04, 0.20, 0.07), (0.15, 0.42, 0.10), (0.50, 0.74, 0.17)),
    "autumn": ((0.30, 0.10, 0.03), (0.78, 0.34, 0.06), (1.00, 0.72, 0.18)),
    "lime":   ((0.10, 0.30, 0.06), (0.36, 0.58, 0.10), (0.78, 0.86, 0.22)),
    "hedge":  ((0.03, 0.18, 0.06), (0.13, 0.40, 0.09), (0.44, 0.70, 0.14)),
}
BARK = (0.20, 0.10, 0.05)

def lerp3(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))

def tone(pal, t):
    t = max(0.0, min(1.0, t))
    return lerp3(pal[0], pal[1], t * 2) if t < 0.5 else lerp3(pal[1], pal[2], (t - 0.5) * 2)

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mat_plain(name, rgb, rough=0.85):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    return m

def mat_vertex(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    a = nt.nodes.new("ShaderNodeVertexColor")
    a.layer_name = "Col"
    nt.links.new(a.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    return m

# ---------------------------------------------------------------- geometry builders (bmesh, one big mesh each, joined at the end)
def add_leaf(bm, centre, size, normal, rnd, double=True, rich=True):
    """One leaf card, two-sided (the game's toon material culls back faces)."""
    w, l = size * 0.6, size
    if rich:
        pts = [(0, 0, 0), (-w * .5, l * .3, w * .12), (w * .5, l * .3, w * .12), (-w * .38, l * .7, w * .1), (w * .38, l * .7, w * .1), (0, l, 0), (0, l * .45, w * .22)]
        faces = [(0, 1, 6), (0, 6, 2), (1, 3, 6), (2, 6, 4), (3, 5, 6), (6, 5, 4)]
    else:
        pts = [(-w * .5, 0, 0), (0, l * .35, w * .25), (w * .5, 0, 0), (0, l, 0)]
        faces = [(0, 1, 3), (1, 2, 3)]
    q = normal.to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Rotation(rnd.uniform(0, 6.283), 4, "Z")
    vs = [bm.verts.new(centre + (q @ Vector(p))) for p in pts]
    for f in faces:
        try:
            bm.faces.new([vs[i] for i in f])
        except ValueError:
            pass
        if double:
            try:
                bm.faces.new([vs[i] for i in reversed(f)])
            except ValueError:
                pass
    return vs

def add_branch(bm, a, b, r0, r1, segs=7):
    d = b - a
    q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    rings = []
    for k, (z, r) in enumerate(((0.0, r0), (d.length, r1))):
        ring = []
        for i in range(segs):
            ang = i / segs * 6.28318
            ring.append(bm.verts.new(a + q @ Vector((math.cos(ang) * r, math.sin(ang) * r, z))))
        rings.append(ring)
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))

def finish(bm_leaf, bm_wood, pal, name, jitter=0.16, bottom=0.0, top=1.0):
    """bmesh -> objects with vertex colours; leaf tone by height; wood in bark colour. Returns one joined object."""
    objs = []
    for bm, kind in ((bm_wood, "wood"), (bm_leaf, "leaf")):
        me = bpy.data.meshes.new(name + "_" + kind)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name + "_" + kind, me)
        bpy.context.scene.collection.objects.link(ob)
        ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        rnd = random.Random(11)
        zs = [v.co.z for v in me.vertices] or [0.0, 1.0]
        z0, z1 = bottom, top
        for p in me.polygons:
            zc = sum(me.vertices[i].co.z for i in p.vertices) / len(p.vertices)
            if kind == "leaf":
                c = tone(pal, (zc - z0) / max(z1 - z0, 1e-6) + rnd.uniform(-jitter, jitter))
            else:
                c = BARK
            for li in p.loop_indices:
                ca.data[li].color = (*c, 1.0)
            p.use_smooth = kind == "wood"
        ob.data.materials.append(mat_plain("MAT_bark", BARK) if kind == "wood" else mat_vertex("MAT_vertex_leafcard"))
        objs.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    return ob

def build_oak(palette, seed, name):
    rnd = random.Random(seed)
    pal = PALETTES[palette]
    bw, bl = bmesh.new(), bmesh.new()
    # trunk with a little flare, then a central leader and 8 limbs
    add_branch(bw, Vector((0, 0, 0)), Vector((0, 0, 1.55)), 0.26, 0.15, 9)
    add_branch(bw, Vector((0, 0, 1.45)), Vector((0.05, 0.0, 2.95)), 0.15, 0.06, 8)
    tips = []
    for k in range(8):
        a = k / 8 * 6.283 + rnd.uniform(-0.3, 0.3)
        start = Vector((0, 0, rnd.uniform(1.55, 2.4)))
        end = start + Vector((math.cos(a) * rnd.uniform(0.75, 1.15), math.sin(a) * rnd.uniform(0.35, 0.6), rnd.uniform(0.45, 0.85)))
        add_branch(bw, start, end, 0.075, 0.03, 6)
        tips.append(end)
        tips.append((start + end) / 2 + Vector((0, 0, 0.3)))
    tips.append(Vector((0.05, 0, 3.15)))
    for t in tips:
        for _ in range(82):
            off = Vector((rnd.gauss(0, 0.33), rnd.gauss(0, 0.2), rnd.gauss(0, 0.28)))
            n = (off + Vector((0, 0, 0.35))).normalized() if off.length > 0.01 else Vector((0, 0, 1))
            add_leaf(bl, t + off, rnd.uniform(0.30, 0.44), n, rnd)
    return finish(bl, bw, pal, name, bottom=1.5, top=3.8)

def build_hedge(height, palette, seed, name, flowers=False):
    rnd = random.Random(seed)
    pal = PALETTES[palette]
    bw, bl = bmesh.new(), bmesh.new()
    HW, HD = 0.88, 0.27
    # twig framework in the lower part (you see wood and mulch under the leaves) ...
    for i in range(9):
        x = -HW + (i + 0.5) * (2 * HW / 9)
        add_branch(bw, Vector((x, rnd.uniform(-.1, .1), 0.0)), Vector((x + rnd.uniform(-.08, .08), rnd.uniform(-.12, .12), height * 0.55)), 0.03, 0.015, 5)
    # ... and a dense shell of small leaf cards that keeps the clipped-block silhouette
    n = int(1500 * height / 1.2)
    made = 0
    while made < n:
        x = rnd.uniform(-HW, HW); y = rnd.uniform(-HD, HD); z = rnd.uniform(0.18, height)
        edge = max(abs(x) / HW, abs(y) / HD, (z - 0.18) / (height - 0.18))
        if edge < 0.62:
            continue
        nv = Vector((x / HW * 0.5, y / HD * 1.4, (z - height * 0.45) / (height * 0.55))).normalized()
        add_leaf(bl, Vector((x, y, z)), rnd.uniform(0.13, 0.2), nv, rnd, rich=False)
        made += 1
    return finish(bl, bw, pal, name, jitter=0.16, bottom=0.2, top=height)

def export(ob, filename):
    # origin at the base centre (already), apply transforms, export only this object
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, filename), export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_lights=False, export_cameras=False)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    dims = tuple(round(x, 2) for x in ob.dimensions)
    print("EXPORTED", filename, "tris", tris, "dims", dims)

JOBS = {
    "oak":    lambda: build_oak("green", 3, "oak"),
    "oak2":   lambda: build_oak("autumn", 8, "oak2"),
    "oak3":   lambda: build_oak("lime", 15, "oak3"),
    "hedge":  lambda: build_hedge(1.2, "hedge", 5, "hedge"),
    "hedge2": lambda: build_hedge(1.44, "hedge", 9, "hedge2"),
    "hedge3": lambda: build_hedge(0.8, "hedge", 13, "hedge3"),
}
for key, fn in JOBS.items():
    if ONLY and key not in ONLY:
        continue
    clear()
    export(fn(), key + ".glb")
