"""Split Tripo uncle Milan (arms hanging in an A-pose, tools/tripo_specs.py milan_walk) into Upper + ArmL + ArmR + LegL + LegR pivots.
Same as split_neighbour_aim.py, plus arms cut off the torso: ARM_X (m, lateral) .. shoulder height ARM_TOP (fraction of height). Faces of the arm below the hip stay in Upper.
blender -b --factory-startup --python tools/split_neighbour_aim.py -- IN.glb OUT.glb HEIGHT_M ROOT_NAME
Result (forward +X, up Z in Blender, feet on Z=0): Upper (hip pivot, rigid torso + gun), LegL (near side, -Y), LegR,
GunPivot (shoulder, empty), ArmB (empty). Legs overlap the torso by OVERLAP so a rotating hip shows no gap."""
import math, os, sys
import bpy, bmesh
from mathutils import Vector, Matrix
src, dst, height, root_name = os.path.abspath(sys.argv[sys.argv.index('--') + 1]), os.path.abspath(sys.argv[sys.argv.index('--') + 2]), float(sys.argv[sys.argv.index('--') + 3]), sys.argv[sys.argv.index('--') + 4]
HIP_FRACTION = float(os.environ.get('HIP_FRACTION', '0.50'))   # crotch height / body height
OVERLAP = float(os.environ.get('OVERLAP', '0.06'))
# OVERLAP_INSET (m): pull the legs' copy of the overlap band towards the leg axis, so it hides under the torso instead of z-fighting with it (long coats)
OVERLAP_INSET = float(os.environ.get('OVERLAP_INSET', '0'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
bm = bmesh.new(); bm.from_mesh(ob.data); bm.transform(ob.matrix_world)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)   # glTF splits vertices at UV seams; weld them so smooth shading has no facets
vs = [v.co.copy() for v in bm.verts]
lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
# forward = the long horizontal axis (the gun), towards the farther extreme from the body centre of mass
body = [v for v in vs if lo.z + (hi.z - lo.z) * 0.45 < v.z < lo.z + (hi.z - lo.z) * 0.85]
cy = sum(v.y for v in body) / len(body)
fwd_sign = 1.0 if (hi.y - cy) > (cy - lo.y) else -1.0
rot = Matrix.Rotation(-math.pi / 2 if fwd_sign > 0 else math.pi / 2, 4, 'Z')   # +-Y forward -> +X
# Tripo orients each model differently (armed ones came out facing +-Y, others +X): FORWARD_AXIS overrides the guess, e.g. FORWARD_AXIS=+X
FORWARD_AXIS = os.environ.get('FORWARD_AXIS')
if FORWARD_AXIS:
    rot = Matrix.Rotation({'+X': 0.0, '+Y': -math.pi / 2, '-X': math.pi, '-Y': math.pi / 2}[FORWARD_AXIS], 4, 'Z')
bm.transform(rot)
vs = [v.co.copy() for v in bm.verts]
lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
s = height / (hi.z - lo.z)
hips = [v for v in vs if lo.z + (hi.z - lo.z) * 0.4 < v.z < lo.z + (hi.z - lo.z) * 0.6]
cx, cyy = sum(v.x for v in hips) / len(hips), sum(v.y for v in hips) / len(hips)
bm.transform(Matrix.Translation((-cx * s, -cyy * s, -lo.z * s)) @ Matrix.Scale(s, 4))
# the near (camera) side is -Y: the character's right side, where the trigger hand is
zc = height * HIP_FRACTION
tris = 0
faces_up, faces_l, faces_r = [], [], []
ARM_X = float(os.environ.get('ARM_X', '0.22')) * s
ARM_TOP = float(os.environ.get('ARM_TOP', '0.62')) * height
ARM_BOT = float(os.environ.get('ARM_BOT', '0.20')) * height
faces_al, faces_ar = [], []
for f in bm.faces:
    c = f.calc_center_median()
    if ARM_BOT < c.z < ARM_TOP and abs(c.y) > ARM_X:
        (faces_al if c.y < 0 else faces_ar).append(f)
        continue
    if c.z >= zc:
        faces_up.append(f)
    if c.z < zc + OVERLAP:
        (faces_l if c.y < 0 else faces_r).append(f)
def make(name, faces, origin):
    nb = bmesh.new()
    layers_uv = bm.loops.layers.uv.active
    mapping = {}
    for f in faces:
        vv = []
        for v in f.verts:
            if v not in mapping:
                co = v.co.copy()
                if OVERLAP_INSET and name != 'Torso' and co.z > zc:
                    d = Vector((co.x - origin.x, co.y - origin.y, 0.0))
                    co -= d.normalized() * min(OVERLAP_INSET * (co.z - zc) / OVERLAP, d.length * 0.5) if d.length > 1e-6 else Vector()
                mapping[v] = nb.verts.new(co - origin)
            vv.append(mapping[v])
        nf = nb.faces.new(vv); nf.material_index = f.material_index; nf.smooth = True
        if layers_uv:
            nuv = nb.loops.layers.uv.verify()
            for l_old, l_new in zip(f.loops, nf.loops):
                l_new[nuv].uv = l_old[layers_uv].uv
    me = bpy.data.meshes.new(name); nb.to_mesh(me); nb.free()
    for m in ob.data.materials: me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    return o
def band_center(faces):
    pts = [v.co for f in faces for v in f.verts if zc <= v.co.z <= zc + OVERLAP]
    return Vector((sum(p.x for p in pts) / len(pts), sum(p.y for p in pts) / len(pts), zc))
pivot_l, pivot_r = band_center(faces_l), band_center(faces_r)
root = bpy.data.objects.new(root_name, None); bpy.context.collection.objects.link(root)
def empty(name, loc):
    e = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(e); e.parent = root; e.location = loc; return e
upper = empty('Upper', Vector((0, 0, zc)))
lleg = empty('LegL', pivot_l); rleg = empty('LegR', pivot_r)
def shoulder(faces):
    pts = sorted((v.co for f in faces for v in f.verts), key=lambda p: -p.z)
    top = pts[:max(8, len(pts) // 12)]
    return Vector((sum(p.x for p in top) / len(top), (1 if faces[0].calc_center_median().y > 0 else -1) * ARM_X * 0.9, max(p.z for p in top) - 0.05))
pivot_al, pivot_ar = shoulder(faces_al), shoulder(faces_ar)
larm = empty('ArmL', pivot_al); rarm = empty('ArmR', pivot_ar)
for e, faces, name, piv in ((upper, faces_up, 'Torso', Vector((0, 0, zc))), (lleg, faces_l, 'Left_leg', pivot_l), (rleg, faces_r, 'Right_leg', pivot_r), (larm, faces_al, 'Left_arm', pivot_al), (rarm, faces_ar, 'Right_arm', pivot_ar)):
    m = make(name, faces, piv); bpy.context.collection.objects.link(m); m.parent = e
    tris += len(m.data.polygons)
# shoulder / gun pivot: highest point of the trigger-side arm is unknown, so use the chest centre at 78 % height
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.name != ob.name: o.select_set(True)
os.makedirs(os.path.dirname(dst), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True, export_animations=False)
print(f'SPLIT_MILAN {root_name}: height={height} scale={s:.4f} forward_sign={fwd_sign} hip_z={zc:.3f} tris_total={tris} armL_pivot={tuple(round(x,3) for x in pivot_al)} armR_pivot={tuple(round(x,3) for x in pivot_ar)} n_arm={len(faces_al)}/{len(faces_ar)} legL_pivot={tuple(round(x,3) for x in pivot_l)} legR_pivot={tuple(round(x,3) for x in pivot_r)}', flush=True)
sys.stdout.flush(); os._exit(0)
