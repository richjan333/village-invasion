import bpy, pathlib
root=pathlib.Path(__file__).resolve().parent
for name in ['house_a','house_c','house_bungalow','car_teal','fence','lamp']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(root/'assets'/(name+'.glb')))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes:o.select_set(True)
    bpy.context.view_layer.objects.active=meshes[0]
    bpy.ops.object.join()
    ob=bpy.context.object
    ob.name=name+'_static'
    if name in ['house_bungalow','car_teal']:
        bpy.ops.wm.save_as_mainfile(filepath=str(root/'blender'/(name+'_beveled.blend')))
    bpy.ops.export_scene.gltf(filepath=str(root/'assets'/(name+'.glb')),export_format='GLB',export_apply=True)
    print('STATIC_MERGE',name,'objects',len(meshes),'-> 1','materials',len(ob.data.materials))
