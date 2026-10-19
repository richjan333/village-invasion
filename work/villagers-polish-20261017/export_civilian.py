"""Export viewer-friendly civilian versions; game assets retain both arm poses."""
import bpy,os,sys
src,out=sys.argv[sys.argv.index('--')+1:];os.makedirs(out,exist_ok=True)
for name in ['villager_cap','villager_m3','villager_old','milan','villager_scarf','villager_f2','villager_f3']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src+'/'+name+'.glb')
    gun=bpy.data.objects.get('GunPivot')
    if gun:
        for o in list(gun.children_recursive):bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.objects.remove(gun,do_unlink=True)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=out+'/'+name+'.glb',export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_cameras=False,export_lights=False)
    print('CIVILIAN_EXPORT',name,flush=True)
