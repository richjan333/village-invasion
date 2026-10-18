import bpy,math,sys
from pathlib import Path
project=Path(sys.argv[sys.argv.index('--')+1])
src=project/'assets/models';out=project/'assets/visual'
out.mkdir(parents=True,exist_ok=True)
for name in ['house_a','house_c','house_bungalow','car_teal','car_pink','car_wartburg','fence','lamp']:
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=str(src/(name+'.glb')))
 count=0
 for obj in list(bpy.context.scene.objects):
  if obj.type!='MESH' or len(obj.data.polygons)>15000 or any(s in obj.name.lower() for s in ['glass','leaf','wire','light']):continue
  bpy.context.view_layer.objects.active=obj
  mod=obj.modifiers.new('F3 edge highlights','BEVEL');mod.width=.008 if name.startswith('car_') else .012;mod.segments=2;mod.limit_method='ANGLE';mod.angle_limit=math.radians(35)
  bpy.ops.object.modifier_apply(modifier=mod.name);count+=1
 bpy.ops.export_scene.gltf(filepath=str(out/(name+'_bevel.glb')),export_format='GLB',export_yup=True)
 print('F3_BEVEL',name,count,flush=True)
