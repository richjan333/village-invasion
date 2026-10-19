"""Normalize the downloaded Tripo rig for Godot; run with Blender in background.
blender -b --factory-startup --python tools/prepare_kaja_tripo.py -- INPUT.glb OUTPUT.glb
"""
import os, sys
import bpy
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(args[0]))
rig = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH' and any(m.type == 'ARMATURE' and m.object == rig for m in o.modifiers)]
assert meshes, 'No skinned body found'
dg = bpy.context.evaluated_depsgraph_get()
points = [o.evaluated_get(dg).matrix_world @ Vector(p) for o in meshes for p in o.evaluated_get(dg).bound_box]
lo = min(p.z for p in points)
hi = max(p.z for p in points)
scale = 1.80 / (hi - lo)
root = bpy.data.objects.new('KajaTripo', None)
bpy.context.collection.objects.link(root)
for o in [rig, *meshes]:
 if o.parent not in [rig, *meshes]:
  world = o.matrix_world.copy()
  o.parent = root
  o.matrix_world = world
root.scale = (scale,) * 3
root.location.z = -lo * scale
# Export only the character, never the importer's custom bone-display objects.
bpy.ops.object.select_all(action='DESELECT')
for o in [root, rig, *meshes]: o.select_set(True)
bpy.context.view_layer.objects.active = root
os.makedirs(os.path.dirname(os.path.abspath(args[1])), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(args[1]), export_format='GLB', use_selection=True, export_yup=True, export_animations=False)
print(f'KAJA_TRIPO exported: height=1.80m, scale={scale:.6f}, source bounds=({lo:.6f},{hi:.6f})')
