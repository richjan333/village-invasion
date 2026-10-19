import bpy,json
from mathutils import Vector
bpy.ops.import_scene.gltf(filepath='/mnt/disk3/ai/projekty/richard/assets/models/hero.glb')
for n in ['GunPivot','ArmB','HandNear','HandSupport','Flintlock','CarbineHandNear','CarbineHandSupport']:
 o=bpy.data.objects.get(n)
 if o:
  b=[o.matrix_world@Vector(v) for v in o.bound_box] if o.type=='MESH' else []
  print('OLD',n,'world',list(o.matrix_world.translation),'bounds',[[min(v[i] for v in b),max(v[i] for v in b)] for i in range(3)] if b else [])
