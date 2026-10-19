import bpy
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/mnt/disk3/ai/projekty/richard/work/tripo-kaja/rig/model.glb')
dg=bpy.context.evaluated_depsgraph_get()
for o in bpy.context.scene.objects:
 print('OBJ',o.name,o.type,'pos',list(o.location),'rot',list(o.rotation_euler),'scale',list(o.scale))
 if o.type=='MESH':
  eo=o.evaluated_get(dg); bb=[eo.matrix_world@Vector(v) for v in eo.bound_box]
  print('BOUNDS',[[min(v[i] for v in bb),max(v[i] for v in bb)] for i in range(3)])
 if o.type=='ARMATURE':
  for b in o.data.bones:
   print('BONE',b.name,list(o.matrix_world@b.head_local))
