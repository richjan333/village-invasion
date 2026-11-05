"""Rigged Tripo official -> the rigid-part contract of UvCommittee (scripts/uv_committee.gd).
blender -b --factory-startup --python tools/prepare_uv_official.py -- IN_rigged.glb OUT.glb HEIGHT_M [ARM_DOWN_RAD=0.3]
The Tripo biped is posed with its arms stretched forward (smooth skinning), then the mesh is split by dominant bone weight into
Body (torso + legs), Head, ArmL, ArmR (ArmL = viewer's left = Godot x < 0). Seam faces are duplicated into the moving part so rotations do not open cracks.
Output (Godot, Y-up, faces +Z, feet on y=0): Official/{Body(hips)/{BodyMesh, Head(neck)/HeadMesh}, ArmL(shoulder)/{ArmLMesh, HandL}, ArmR(shoulder)/{ArmRMesh, HandR}}."""
import math, os, sys
import bpy, bmesh
from mathutils import Vector, Matrix, Quaternion
a = sys.argv[sys.argv.index('--') + 1:]
src, dst, height = os.path.abspath(a[0]), os.path.abspath(a[1]), float(a[2])
arm_down = float(a[3]) if len(a) > 3 else 0.3
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
arm = next(o for o in sc.objects if o.type == 'ARMATURE')
mesh = next(o for o in sc.objects if o.type == 'MESH' and any(m.type == 'ARMATURE' for m in o.modifiers))
bones = arm.data.bones
def bw(b): return arm.matrix_world @ b.head_local
head0 = next(b for b in bones if b.name.endswith('Head_0'))
spine0 = next(b for b in bones if b.name.endswith('Spine_0'))
clav = [c for c in head0.children if not c.name.endswith('Head_1')]
if len(clav) != 2:      # some rigs hang the shoulder bones next to the head under the top spine bone instead of under Head_0
    clav = [c for c in head0.parent.children if c is not head0 and c.children and 'Limb' in c.children[0].name]
assert len(clav) == 2, [c.name for c in head0.children]
uppers = {}
for c in clav:
    u = c.children[0]
    side = 'ArmL' if bw(u).y < 0 else 'ArmR'       # facing +X: the character's right hand is at -Y = the viewer's left = ArmL
    uppers[side] = u
assert set(uppers) == {'ArmL', 'ArmR'}
def subtree(b): return [b] + [x for c in b.children for x in subtree(c)]
cls = {}
for b in bones: cls[b.name] = 'Body'
for b in subtree(head0):
    if b.name.endswith(('Head_0', 'Head_1', 'Head_2')): cls[b.name] = 'Head'
for side, u in uppers.items():
    for b in subtree(u): cls[b.name] = side
# pose: the upper arms rotate about the shoulder in the XZ plane so that shoulder->wrist points forward and arm_down below horizontal
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
hand_world = {}
for side, u in uppers.items():
    shoulder = bw(u)
    wrist = bw(u.children[0].children[0]) if u.children and u.children[0].children else bw(u.children[0])
    d = wrist - shoulder
    cur = math.atan2(d.z, d.x)                    # elevation in the XZ plane (arm hanging = about -pi/2)
    goal = -arm_down
    theta = goal - cur                            # rotate about +Y by -(goal-cur)... sign checked below
    pb = arm.pose.bones[u.name]
    R = Matrix.Rotation(-theta, 4, 'Y')
    T = Matrix.Translation(shoulder)
    arm_inv = arm.matrix_world.inverted()
    pb.matrix = arm_inv @ (T @ R @ T.inverted()) @ arm.matrix_world @ pb.bone.matrix_local
bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode='OBJECT')
dg = bpy.context.evaluated_depsgraph_get()
ev = mesh.evaluated_get(dg)
me = bpy.data.meshes.new_from_object(ev, depsgraph=dg)
me.transform(mesh.matrix_world)
wrist_pos = {}
for side, u in uppers.items():
    pb = arm.pose.bones[u.children[0].name].matrix
    wrist_pos[side] = (arm.matrix_world @ arm.pose.bones[u.children[0].children[0].name].head) if u.children[0].children else (arm.matrix_world @ pb.translation)
shoulder_pos = {s: arm.matrix_world @ arm.pose.bones[u.name].head for s, u in uppers.items()}
hips = arm.matrix_world @ arm.pose.bones[spine0.name].head
neck = arm.matrix_world @ arm.pose.bones[head0.name].head
groups = {g.index: cls.get(g.name, 'Body') for g in mesh.vertex_groups}
W = []
for v in mesh.data.vertices:
    w = {'Body': 0.0, 'Head': 0.0, 'ArmL': 0.0, 'ArmR': 0.0}
    for g in v.groups: w[groups.get(g.group, 'Body')] += g.weight
    s = sum(w.values()) or 1.0
    W.append({k: x / s for k, x in w.items()})
parts = {k: [] for k in W[0]}
for p in me.polygons:
    fw = {k: sum(W[i][k] for i in p.vertices) / len(p.vertices) for k in parts}
    best = max(fw, key=fw.get)
    parts[best].append(p.index)
    for k in ('Head', 'ArmL', 'ArmR'):
        if k != best and fw[k] > 0.12: parts[k].append(p.index)      # seam overlap
# final space: rotate to face -Y (glTF +Z), scale to height, feet on z=0, centred on the hips
pts = [v.co for v in me.vertices]
lo, hi = min(p.z for p in pts), max(p.z for p in pts)
s = height / (hi - lo)
Rz = Matrix.Rotation(-math.pi / 2, 4, 'Z')
def fin(p):
    q = Rz @ (Vector(p) - Vector((hips.x, hips.y, lo)))
    return q * s
for v in me.vertices: v.co = fin(v.co)
hips_f = fin(hips) ; neck_f = fin(neck)
sh_f = {k: fin(p) for k, p in shoulder_pos.items()}; wr_f = {k: fin(p) for k, p in wrist_pos.items()}
for o in list(sc.objects): bpy.data.objects.remove(o, do_unlink=True)
root = bpy.data.objects.new('Official', None); sc.collection.objects.link(root)
def empty(name, parent, at):
    e = bpy.data.objects.new(name, None); sc.collection.objects.link(e)
    e.parent = parent; e.matrix_parent_inverse = parent.matrix_world.inverted(); e.location = at      # world position; the parent inverse makes the exported local offset relative
    bpy.context.view_layer.update(); return e
body = empty('Body', root, Vector((0, 0, hips_f.z)))
headp = empty('Head', body, neck_f - Vector((0, 0, 0)) )
armp = {'ArmL': empty('ArmL', root, sh_f['ArmL']), 'ArmR': empty('ArmR', root, sh_f['ArmR'])}
pivots = {'Body': body, 'Head': headp, **armp}
tri = 0
for k, faces in parts.items():
    m2 = me.copy(); m2.name = k + 'Mesh'
    bm = bmesh.new(); bm.from_mesh(m2); bm.faces.ensure_lookup_table()
    keep = set(faces)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.to_mesh(m2); bm.free()
    o = bpy.data.objects.new(k + 'Mesh', m2); sc.collection.objects.link(o)
    o.parent = pivots[k]; o.matrix_parent_inverse = pivots[k].matrix_world.inverted()
    tri += sum(len(p.vertices) - 2 for p in m2.polygons)
    print('PART', k, len(m2.polygons), 'faces')
for side in ('ArmL', 'ArmR'):
    h = bpy.data.objects.new('Hand' + side[-1], None); sc.collection.objects.link(h)
    h.parent = armp[side]; h.matrix_parent_inverse = armp[side].matrix_world.inverted(); h.location = wr_f[side]
bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_yup=True, export_apply=False, export_animations=False, export_skins=False)
print(f'UV_OFFICIAL height={height} scale={s:.4f} tris={tri} hips_y={hips_f.z:.3f} neck_y={neck_f.z:.3f} shoulderL={tuple(round(x,3) for x in sh_f["ArmL"])} wristL={tuple(round(x,3) for x in wr_f["ArmL"])}', flush=True)
os._exit(0)
