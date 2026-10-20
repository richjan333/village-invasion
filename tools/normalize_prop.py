"""Normalise a rebaked Tripo prop for the game: length along X (front towards +X), centred, lowest point on Z=0, one root empty.
blender -b --factory-startup --python tools/normalize_prop.py -- IN.glb OUT.glb LENGTH_M ROOT_NAME [FORWARD_AXIS=+X]
FORWARD: '+' or '-' = the front points to the positive or negative end of the model's longest horizontal axis (found automatically). Also reports the size."""
import math, os, sys
import bpy
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index('--') + 1:]
src, dst, length, name = os.path.abspath(a[0]), os.path.abspath(a[1]), float(a[2]), a[3]
fwd = a[4] if len(a) > 4 else '+'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
me = ob.data
me.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4)
ob.parent = None
vs0 = [v.co for v in me.vertices]
ex = max(v.x for v in vs0) - min(v.x for v in vs0); ey = max(v.y for v in vs0) - min(v.y for v in vs0)
long_axis = 'X' if ex >= ey else 'Y'
if os.environ.get('FORWARD_AXIS'):      # explicit model axis the front points to, e.g. +Y
    long_axis, fwd = os.environ['FORWARD_AXIS'][1], os.environ['FORWARD_AXIS'][0]
angle = {('X', '+'): 0.0, ('X', '-'): math.pi, ('Y', '+'): -math.pi / 2, ('Y', '-'): math.pi / 2}[(long_axis, fwd)]
rot = Matrix.Rotation(angle, 4, 'Z')
me.transform(rot)
vs = [v.co for v in me.vertices]
lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
s = length / ((hi.z - lo.z) if os.environ.get('BY_HEIGHT') else (hi.x - lo.x))
me.transform(Matrix.Scale(s, 4) @ Matrix.Translation((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
for p in me.polygons: p.use_smooth = True
root = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(root); ob.parent = root
bpy.ops.object.select_all(action='DESELECT'); root.select_set(True); ob.select_set(True)
os.makedirs(os.path.dirname(dst), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True, export_animations=False)
dims = [(hi.x - lo.x) * s, (hi.y - lo.y) * s, (hi.z - lo.z) * s]
print(f'NORMALIZE_PROP {name}: size_xyz={tuple(round(x, 2) for x in dims)} tris={len(me.polygons)}', flush=True)
sys.stdout.flush(); os._exit(0)
