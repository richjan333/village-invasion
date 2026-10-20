"""Normalize a Tripo neighbour for the game: height, feet on Z=0, facing +X (Blender), root empty.
blender -b --factory-startup --python tools/prepare_neighbour_tripo.py -- IN.glb OUT.glb HEIGHT_M ROOT_NAME
Measured: after the glTF import Tripo's front already looks toward +X like the other characters."""
import math, os, sys
import bpy
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
src, dst, height, root_name = os.path.abspath(args[0]), os.path.abspath(args[1]), float(args[2]), args[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
rig = next((o for o in bpy.context.scene.objects if o.type == 'ARMATURE'), None)
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
if rig:
    # the importer adds bone-display shapes (an Icosphere); only the skinned body counts
    meshes = [o for o in meshes if any(m.type == 'ARMATURE' and m.object == rig for m in o.modifiers)]
assert meshes, 'no mesh'
dg = bpy.context.evaluated_depsgraph_get()
pts = [o.evaluated_get(dg).matrix_world @ Vector(c) for o in meshes for c in o.evaluated_get(dg).bound_box]
lo, hi = min(p.z for p in pts), max(p.z for p in pts)
cx = (min(p.x for p in pts) + max(p.x for p in pts)) / 2
cy = (min(p.y for p in pts) + max(p.y for p in pts)) / 2
scale = height / (hi - lo)
root = bpy.data.objects.new(root_name, None)
bpy.context.collection.objects.link(root)
tops = [o for o in [rig, *meshes] if o is not None and (o.parent is None or o.parent not in [rig, *meshes])]
for o in tops:
    world = o.matrix_world.copy()
    o.parent = root
    o.matrix_world = world
ANGLE = 0.0  # measured: Tripo's front already looks toward Blender +X after import, no extra turn needed
root.rotation_euler.z = ANGLE
root.scale = (scale,) * 3
# centre on the origin after the turn: pelvis column on X=Y=0, soles on Z=0
c = Vector((cx, cy, 0)) * scale
c.rotate(root.rotation_euler)
root.location = Vector((-c.x, -c.y, -lo * scale))
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
for o in {root, *tops, *([rig] if rig else []), *meshes}: o.select_set(True)
bpy.context.view_layer.objects.active = root
os.makedirs(os.path.dirname(dst), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_yup=True, export_animations=False)
tris = sum(len(m.data.polygons) for m in meshes)
print(f'NEIGHBOUR_TRIPO {root_name}: height={height} m scale={scale:.5f} faces={tris}', flush=True)
sys.stdout.flush(); os._exit(0)
