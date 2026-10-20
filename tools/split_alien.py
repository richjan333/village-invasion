"""Split a Tripo alien into the enemy.gd pivots.
blender -b --factory-startup --python tools/split_alien.py -- IN.glb OUT.glb HEIGHT_M ROOT_NAME KIND   (KIND: walker | drone | rider)
walker: Body (torso, head, arms, tail) + LegL / LegR (near side = -Y) cut at HIP_FRACTION of the height, legs overlap the body by OVERLAP.
drone: Body + Spin (rotor above SPIN_FRACTION of the height, pivot at the hub).
Env: LEG_SPLIT=kmeans for wide stances (default: plane Y=0), FORWARD_AXIS (+Y default: Tripo's raw alien models face +Y), MIRROR_Y=1 to mirror, HIP_FRACTION, OVERLAP, SPIN_FRACTION."""
import math, os, sys
import bpy, bmesh
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index('--') + 1:]
src, dst, height, root_name, kind = os.path.abspath(a[0]), os.path.abspath(a[1]), float(a[2]), a[3], a[4]
HIP = float(os.environ.get('HIP_FRACTION', '0.48')); OVERLAP = float(os.environ.get('OVERLAP', '0.04')); SPIN = float(os.environ.get('SPIN_FRACTION', '0.78'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
bm = bmesh.new(); bm.from_mesh(ob.data); bm.transform(ob.matrix_world)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
ang = {'+X': 0.0, '+Y': -math.pi / 2, '-X': math.pi, '-Y': math.pi / 2}[os.environ.get('FORWARD_AXIS', '+Y')]
bm.transform(Matrix.Rotation(ang, 4, 'Z'))
if os.environ.get('MIRROR_Y'):
    bm.transform(Matrix.Scale(-1, 4, Vector((0, 1, 0)))); bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
vs = [v.co.copy() for v in bm.verts]
lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))); hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
s = height / (hi.z - lo.z)
if kind == 'walker':
    hips = [v for v in vs if lo.z + (hi.z - lo.z) * 0.35 < v.z < lo.z + (hi.z - lo.z) * 0.6]
    cx, cy = sum(v.x for v in hips) / len(hips), sum(v.y for v in hips) / len(hips)
elif kind == 'rider':
    low = [v for v in vs if v.z < lo.z + (hi.z - lo.z) * 0.03]      # the contact patch of the tyre: hub x/y
    cx, cy = sum(v.x for v in low) / len(low), sum(v.y for v in low) / len(low)
else:
    cx, cy = (lo.x + hi.x) / 2, (lo.y + hi.y) / 2
bm.transform(Matrix.Translation((-cx * s, -cy * s, -lo.z * s)) @ Matrix.Scale(s, 4))
def make(name, faces, origin):
    nb = bmesh.new(); uvl = bm.loops.layers.uv.active; mp = {}
    for f in faces:
        vv = []
        for v in f.verts:
            if v not in mp: mp[v] = nb.verts.new(v.co - origin)
            vv.append(mp[v])
        nf = nb.faces.new(vv); nf.material_index = f.material_index; nf.smooth = True
        if uvl:
            nuv = nb.loops.layers.uv.verify()
            for lo_, ln in zip(f.loops, nf.loops): ln[nuv].uv = lo_[uvl].uv
    me = bpy.data.meshes.new(name); nb.to_mesh(me); nb.free()
    for m in ob.data.materials: me.materials.append(m)
    return bpy.data.objects.new(name, me)
root = bpy.data.objects.new(root_name, None); bpy.context.collection.objects.link(root)
def empty(name, loc):
    e = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(e); e.parent = root; e.location = loc; return e
def attach(parent, mesh_name, faces, origin):
    m = make(mesh_name, faces, origin); bpy.context.collection.objects.link(m); m.parent = parent; return len(m.data.polygons)
tris = 0
if kind == 'walker':
    zc = height * HIP
    up, low = [], []
    for f in bm.faces:
        c = f.calc_center_median()
        if c.z >= zc: up.append(f)
        if c.z < zc + OVERLAP: low.append((f, c))
    # two legs: k-means on the face centres below the hip (a wide stance puts one leg across the Y=0 plane, so a plane split tears it)
    pts = [(c.x, c.y) for _, c in low]
    vx = max(p[0] for p in pts) - min(p[0] for p in pts); vy = max(p[1] for p in pts) - min(p[1] for p in pts)
    ax = 0 if vx > vy else 1
    ca = list(min(pts, key=lambda p: p[ax])); cb = list(max(pts, key=lambda p: p[ax]))
    for _ in range(12):
        ga = [p for p in pts if (p[0]-ca[0])**2 + (p[1]-ca[1])**2 <= (p[0]-cb[0])**2 + (p[1]-cb[1])**2]
        gb = [p for p in pts if p not in ga] if False else [p for p in pts if (p[0]-ca[0])**2 + (p[1]-ca[1])**2 > (p[0]-cb[0])**2 + (p[1]-cb[1])**2]
        ca = [sum(p[0] for p in ga)/len(ga), sum(p[1] for p in ga)/len(ga)]; cb = [sum(p[0] for p in gb)/len(gb), sum(p[1] for p in gb)/len(gb)]
    near_is_a = ca[1] < cb[1]     # the leg on the -Y (camera) side is LegL
    l, r = [], []
    for f, c in low:
        if os.environ.get('LEG_SPLIT') == 'kmeans':
            in_a = (c.x-ca[0])**2 + (c.y-ca[1])**2 <= (c.x-cb[0])**2 + (c.y-cb[1])**2
            (l if in_a == near_is_a else r).append(f)
        else:      # plane Y=0 (runner: its tail would pull a cluster away from the legs)
            (l if c.y < 0 else r).append(f)
    def pivot(fs):
        pts = [v.co for f in fs for v in f.verts if zc <= v.co.z <= zc + OVERLAP]
        return Vector((sum(p.x for p in pts) / len(pts), sum(p.y for p in pts) / len(pts), zc))
    pl, pr = pivot(l), pivot(r)
    tris += attach(empty('Body', Vector((0, 0, zc))), 'Body_surfaces', up, Vector((0, 0, zc)))
    tris += attach(empty('LegL', pl), 'LegL_surfaces', l, pl)
    tris += attach(empty('LegR', pr), 'LegR_surfaces', r, pr)
    info = f'hip_z={zc:.3f} legL={tuple(round(x, 3) for x in pl)} legR={tuple(round(x, 3) for x in pr)}'
elif kind == 'rider':
    # one big wheel: hub on the tyre contact point's x/y, radius WHEEL_R (fraction of the height), half width WHEEL_W (fraction of the height)
    R = height * float(os.environ.get('WHEEL_R', '0.5')); W = height * float(os.environ.get('WHEEL_W', '0.2'))
    hub = Vector((0, 0, R))
    def in_wheel(f):
        c = f.calc_center_median()
        return (c.x - hub.x) ** 2 + (c.z - hub.z) ** 2 <= (R * 1.01) ** 2 and abs(c.y - hub.y) <= W
    wheel = [f for f in bm.faces if in_wheel(f)]
    rest = [f for f in bm.faces if not in_wheel(f)]
    tris += attach(empty('Body', Vector((0, 0, 0))), 'Body_surfaces', rest, Vector((0, 0, 0)))
    tris += attach(empty('Wheel', hub), 'Wheel_surfaces', wheel, hub)
    info = f'wheel_hub={tuple(round(x, 3) for x in hub)} R={R:.3f} W={W:.3f} wheel_tris={len(wheel)}'
else:
    zs = height * SPIN
    top = [f for f in bm.faces if f.calc_center_median().z >= zs]
    rest = [f for f in bm.faces if f.calc_center_median().z < zs]
    pts = [v.co for f in top for v in f.verts]
    hub = Vector((sum(p.x for p in pts) / len(pts), sum(p.y for p in pts) / len(pts), zs))
    tris += attach(empty('Body', Vector((0, 0, 0))), 'Body_surfaces', rest, Vector((0, 0, 0)))
    spin_name = os.environ.get('SPIN_NAME', 'Spin')
    tris += attach(empty(spin_name, hub), spin_name + '_surfaces', top, hub)
    info = f'{spin_name}_hub={tuple(round(x, 3) for x in hub)}'
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.name != ob.name: o.select_set(True)
os.makedirs(os.path.dirname(dst), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True, export_animations=False)
print(f'SPLIT_ALIEN {root_name}: {kind} height={height} scale={s:.4f} tris={tris} {info}', flush=True)
sys.stdout.flush(); os._exit(0)
