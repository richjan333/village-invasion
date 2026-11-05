"""Normalize a Tripo prop for the Committee room: non-uniform fit to the given size, origin at the bottom centre (or the hinge edge), optional yaw.
blender -b --factory-startup --python tools/prepare_uv_prop.py -- IN.glb OUT.glb SX SY SZ [YAW_DEG=0] [ORIGIN=bottom|hinge|center]
SX/SY/SZ are the final glTF (Godot) sizes in metres; a size of 0 keeps the proportion of the largest-given axis (uniform).
YAW (degrees about Godot +Y) is applied BEFORE the fit: Tripo's front looks to +X, yaw -90 turns it to +Z. hinge: origin at the bottom of the min-Z edge (the door's hinge)."""
import math, os, sys
import bpy
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index('--') + 1:]
src, dst = os.path.abspath(a[0]), os.path.abspath(a[1])
size = [float(a[2]), float(a[3]), float(a[4])]
yaw = float(a[5]) if len(a) > 5 else 0.0
origin = a[6] if len(a) > 6 else 'bottom'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
meshes = [o for o in sc.objects if o.type == 'MESH']
for o in meshes:
    o.parent = None
    o.data.transform(o.matrix_world)       # bake the importer's node transforms
    o.matrix_world = Matrix.Identity(4)
    o.data.transform(Matrix.Rotation(math.radians(yaw), 4, 'Z'))      # Blender +Z == glTF +Y: Tripo's front is glTF +X, yaw -90 turns it to +Z
for o in list(sc.objects):
    if o.type != 'MESH': bpy.data.objects.remove(o, do_unlink=True)
pts = [Vector(v.co) for o in meshes for v in o.data.vertices]
lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
ext = hi - lo       # Blender axes: x = glTF x, y = -glTF z, z = glTF y
gl = [ext.x, ext.z, ext.y]
given = [i for i in range(3) if size[i] > 0]
uni = size[given[0]] / gl[given[0]] if given else 1.0
k = [size[i] / gl[i] if size[i] > 0 else uni for i in range(3)]
S = Matrix.Diagonal((k[0], k[2], k[1], 1.0))      # Blender (x, y, z) = glTF (x, z, y)
ctr = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
for o in meshes:
    o.data.transform(Matrix.Translation(-ctr))
    o.data.transform(S)
if origin == 'center':
    for o in meshes: o.data.transform(Matrix.Translation((0, 0, -(hi.z - lo.z) * S[2][2] / 2)))      # origin at the centre of the bounding box (motherships)
if origin == 'hinge':
    off = Vector((0, max(Vector(v.co).y for o in meshes for v in o.data.vertices), 0))       # Blender +Y == glTF -Z; the min glTF z edge
    for o in meshes: o.data.transform(Matrix.Translation(-off))
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_yup=True, export_apply=True, export_animations=False)
tris = sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons)
print(f'UV_PROP {os.path.basename(dst)} size={size} raw={[round(x,3) for x in gl]} k={[round(x,3) for x in k]} tris={tris}', flush=True)
os._exit(0)
