"""Re-unwrap a Tripo model into large UV islands and bake its colour into a clean atlas.
Tripo's atlas is thousands of tiny patches: mipmapping at game distance blends them into muddy specks.
blender -b --factory-startup --python tools/rebake_neighbour_texture.py -- IN.glb OUT.glb [SIZE=2048]"""
import os, sys
import bpy
args = sys.argv[sys.argv.index('--') + 1:]
src_path, dst_path = os.path.abspath(args[0]), os.path.abspath(args[1])
size = int(args[2]) if len(args) > 2 else 2048
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src_path)
src = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
bpy.context.view_layer.objects.active = src
# a metallic surface has no diffuse colour: bake the plain base colour (the brass receiver would turn dull otherwise)
for m in src.data.materials:
    if m and m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                for l in list(n.inputs['Metallic'].links): m.node_tree.links.remove(l)
                n.inputs['Metallic'].default_value = 0.0
# normalised copy with the new UVs
dst = src.copy(); dst.data = src.data.copy(); dst.name = 'baked'
bpy.context.collection.objects.link(dst)
dst.data.materials.clear()
mat = bpy.data.materials.new('neighbour'); mat.use_nodes = True
img = bpy.data.images.new('neighbour_albedo', size, size, alpha=False)
node = mat.node_tree.nodes.new('ShaderNodeTexImage'); node.image = img
mat.node_tree.nodes.active = node
bsdf = mat.node_tree.nodes['Principled BSDF']
mat.node_tree.links.new(node.outputs['Color'], bsdf.inputs['Base Color'])
bsdf.inputs['Roughness'].default_value = 0.7
dst.data.materials.append(mat)
bpy.ops.object.select_all(action='DESELECT'); dst.select_set(True); bpy.context.view_layer.objects.active = dst
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004, area_weight=0.6, correct_aspect=True, scale_to_bounds=False)
bpy.ops.object.mode_set(mode='OBJECT')
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 1
bpy.ops.object.select_all(action='DESELECT'); src.select_set(True); dst.select_set(True); bpy.context.view_layer.objects.active = dst
bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_selected_to_active=True, cage_extrusion=0.004, max_ray_distance=0.02, margin=10, margin_type='EXTEND')
# keep only the new mesh; the baked image is packed into the exported material
bpy.data.objects.remove(src, do_unlink=True)
img.pack()
bpy.ops.object.select_all(action='DESELECT'); dst.select_set(True)
os.makedirs(os.path.dirname(dst_path), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=dst_path, export_format='GLB', use_selection=True, export_yup=True, export_animations=False)
print(f'REBAKE ok size={size} islands_tris={len(dst.data.polygons)}', flush=True)
sys.stdout.flush(); os._exit(0)
