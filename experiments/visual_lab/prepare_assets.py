import bpy, json, pathlib, math
from mathutils import Vector

SOURCE = pathlib.Path(__file__).resolve().parents[2] / 'assets/models'
DEST = pathlib.Path(__file__).resolve().parent / 'assets'
DEST.mkdir(parents=True, exist_ok=True)
names = ['hero','house_a','house_c','house_bungalow','fence','car_teal','oak','oak2','pine','pine2','bush_round','lamp','panelak3','drone','runner']
audit = {}
for name in names:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE / (name+'.glb')))
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    points = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lower = [min(p[i] for p in points) for i in range(3)]
    upper = [max(p[i] for p in points) for i in range(3)]
    audit[name] = {'min':lower,'max':upper,'meshes':len(meshes),'materials':[m.name for m in bpy.data.materials], 'beveled':0}
    # Preserve every original. Apply modest bevels on architecture / fence / car copies.
    if name in ['house_a','house_c','house_bungalow','fence','car_teal','lamp']:
        for o in meshes:
            label = o.name.lower()
            if len(o.data.polygons) > 3000 or len(o.data.polygons) < 6:
                continue
            if any(k in label for k in ['glass','leaf','flower','tile','wire','light','pane']):
                continue
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            bevel = o.modifiers.new('Lab soft edge', 'BEVEL')
            bevel.width = 0.012 if name != 'car_teal' else 0.008
            bevel.segments = 2
            bevel.limit_method = 'ANGLE'
            bevel.angle_limit = math.radians(35)
            try:
                bpy.ops.object.modifier_apply(modifier=bevel.name)
                audit[name]['beveled'] += 1
            except RuntimeError:
                o.modifiers.remove(bevel)
            o.select_set(False)
    # Original material palette retained; Godot lab adds world-scale surface response.
    bpy.ops.export_scene.gltf(filepath=str(DEST/(name+'.glb')),export_format='GLB',export_apply=True,export_yup=True)
    print('LAB_ASSET', name, json.dumps(audit[name]))
(DEST.parent/'asset_audit.json').write_text(json.dumps(audit, indent=2))
