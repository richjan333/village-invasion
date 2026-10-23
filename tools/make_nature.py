"""Simplify the two Tripo nature models (work/tripo-nature) into MultiMesh-ready GLBs under assets/nature.
Run: blender -b --python tools/make_nature.py
Variants: tree_oak (full), tree_dead (bark only), bush (crown clumps only, squashed), grass (tuft).
Faces are classed leaf/bark by the texture colour under their UV centroid."""
import bpy, bmesh, glob, os, sys
from mathutils import Vector
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets/nature")

def load(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glob.glob(f"{ROOT}/work/tripo-nature/{name}/tripo-out/*/model.glb")[0])
    ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]
    # glTF import: Y-up converted to Blender Z-up; apply transforms
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob

def image_of(ob):
    for m in ob.data.materials:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE':
                return n.image

_PX = {}
def classify(ob, img):
    """returns list of bool per polygon: True = leaf (green dominant)"""
    if "px" not in _PX:
        _PX["px"] = (img.size[0], img.size[1], list(img.pixels))
    w, h, px = _PX["px"]
    uv = ob.data.uv_layers.active.data
    res = []
    for p in ob.data.polygons:
        u = sum(uv[i].uv.x for i in p.loop_indices) / len(p.loop_indices)
        v = sum(uv[i].uv.y for i in p.loop_indices) / len(p.loop_indices)
        x = min(w - 1, max(0, int(u * w))); y = min(h - 1, max(0, int(v * h)))
        r, g, b = px[(y * w + x) * 4: (y * w + x) * 4 + 3]
        res.append(g > r * 1.02 and g > b)
    return res

def normalize(ob, height, keep_xy=True):
    bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    zmin = min(v.z for v in bb); zmax = max(v.z for v in bb)
    cx = sum(v.x for v in bb) / 8; cy = sum(v.y for v in bb) / 8
    s = height / (zmax - zmin)
    for v in ob.data.vertices:
        v.co = Vector(((v.co.x - cx) * s, (v.co.y - cy) * s, (v.co.z - zmin) * s))

def decimate(ob, tris):
    n = len(ob.data.polygons)
    if n <= tris: return
    mod = ob.modifiers.new("d", 'DECIMATE'); mod.ratio = tris / n
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier="d")

def delete_faces(ob, pred):
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if pred(f)], context='FACES')
    bm.to_mesh(ob.data); bm.free()

def export(ob, name, tex=512):
    img = image_of(ob)
    if img and max(img.size) > tex:
        img.scale(tex, tex)
    for m in ob.data.materials:   # opaque, rough, no metal
        b = [n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'][0]
        b.inputs['Metallic'].default_value = 0; b.inputs['Roughness'].default_value = 1
    for o in list(bpy.data.objects):
        o.select_set(o is ob)
    bpy.context.view_layer.objects.active = ob
    ob.name = name
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format='GLB', use_selection=True, export_yup=True,
                              export_image_format='JPEG', export_image_quality=82)
    print("EXPORT", name, len(ob.data.polygons), tuple(round(d, 2) for d in ob.dimensions), flush=True)

def tree_variants():
    ob = load("oak"); img = image_of(ob)
    leaf = classify(ob, img)
    # decimate with the classification baked into a face attribute through a material-free vertex group is
    # overkill; instead classify AFTER decimating (texture lookups stay valid because UVs survive).
    normalize(ob, 1.0)
    decimate(ob, 3200)
    leaf = classify(ob, img)
    # full
    export(ob, "tree_oak")
    # bare: remove leaves
    bm = None
    ob2 = load("oak"); img = image_of(ob2); normalize(ob2, 1.0); decimate(ob2, 3200)
    leaf2 = classify(ob2, img)
    delete_faces(ob2, lambda f: leaf2[f.index])
    export(ob2, "tree_dead")
    # bush: crown clumps only, upper half, squashed
    ob3 = load("oak"); img = image_of(ob3); normalize(ob3, 1.0); decimate(ob3, 3200)
    leaf3 = classify(ob3, img)
    delete_faces(ob3, lambda f: (not leaf3[f.index]) or f.calc_center_median().z < 0.30)
    bpy.context.view_layer.objects.active = ob3
    # re-seat on ground, make it a low wide shrub
    zmin = min(v.co.z for v in ob3.data.vertices)
    for v in ob3.data.vertices:
        v.co = Vector((v.co.x * 0.55, v.co.y * 0.55, (v.co.z - zmin) * 0.75))
    export(ob3, "bush")

def grass():
    ob = load("grass"); normalize(ob, 1.0); decimate(ob, 500)
    export(ob, "grass", 256)

tree_variants(); grass()
os._exit(0)
