"""Enlarged six hand views, shape and actual triangulated wire overlay."""
import sys,runpy
from pathlib import Path
selected=set(next((a.split('=',1)[1] for a in sys.argv if a.startswith('--details=')), 'firing_side,firing_top,firing_front,support_side,support_top,support_front').split(','))
mode_arg=next((a.split('=',1)[1] for a in sys.argv if a.startswith('--mode=')), 'shape')
sys.argv=['render_kaja.py','--round=round11','--views=none','--aim=0','--samples=4','--resolution=600']
scope=runpy.run_path(str(Path(__file__).with_name('render_kaja.py')))
import bpy,bmesh
from mathutils import Vector
scene=scope['scene']; camera=scope['camera'];data=scope['camera_data'];aim=scope['aim']
out=scope['BASE']/'docs/codex_kaja/round11/details';out.mkdir(exist_ok=True)
# Isolated exported arm surfaces with an outlined wooden grip for orientation.
# All edits here are temporary preview geometry; the GLB is never written.
near=bpy.data.objects['Near_arm_and_flintlock'];far=bpy.data.objects['Far_support_arm']
for o in bpy.data.objects:
 if o.type=='MESH' and o not in (near,far) and o.name!='Studio_floor':o.hide_render=True
outline={}
for hand,allowed in [('firing',{'gun_walnut'}),('support',{'gun_foreend_walnut','gun_foreend_inset'})]:
 o=near.copy();o.data=near.data.copy();bpy.context.collection.objects.link(o)
 bm=bmesh.new();bm.from_mesh(o.data)
 bmesh.ops.delete(bm,geom=[f for f in bm.faces if o.data.materials[f.material_index].name not in allowed],context='FACES')
 bmesh.ops.delete(bm,geom=[e for e in bm.edges if not e.link_faces],context='EDGES')
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
 bm.to_mesh(o.data);bm.free()
 mod=o.modifiers.new('wood_outline','WIREFRAME');mod.thickness=.00045;mod.offset=0;mod.use_even_offset=False
 outline[hand]=o
bm=bmesh.new();bm.from_mesh(near.data)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if near.data.materials[f.material_index].name not in {'skin_peach','jacket_teal','jacket_rib'}],context='FACES')
bmesh.ops.delete(bm,geom=[e for e in bm.edges if not e.link_faces],context='EDGES')
bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
bm.to_mesh(near.data);bm.free()
# Render all existing silhouettes as context. Wire modifier is preview only.
for mode in (mode_arg,):
 overlay=[]
 if mode=='wire':
  scene.render.engine='BLENDER_WORKBENCH'
  scene.display.shading.light='STUDIO';scene.display.shading.color_type='MATERIAL'
  scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True
  scene.view_settings.view_transform='Standard'
  mat=bpy.data.materials.new('QA_wire');mat.diffuse_color=(.012,.015,.018,1);mat.use_nodes=True
  mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.012,.015,.018,1)
  for original in (bpy.data.objects['Near_arm_and_flintlock'],bpy.data.objects['Far_support_arm']):
   o=original.copy();o.data=original.data.copy();bpy.context.collection.objects.link(o)
   o.data.materials.clear();o.data.materials.append(mat)
   for f in o.data.polygons:f.material_index=0
   mod=o.modifiers.new('QA_wire','WIREFRAME');mod.thickness=.00055;mod.offset=1;mod.use_even_offset=False
   overlay.append((original,o))
 for hand,target in [('firing',(.340,-.355,1.157)),('support',(.551,-.336,1.185))]:
  near.hide_render=hand!='firing';far.hide_render=hand!='support'
  for key,o in outline.items():o.hide_render=key!=hand
  for original,o in overlay:o.hide_render=original.hide_render
  for view,offset in [('side',(0,-4,0)),('top',(0,0,4)),('front',(4,0,0))]:
   if f'{hand}_{view}' not in selected:continue
   data.ortho_scale=.37;camera.location=Vector(target)+Vector(offset);aim(camera,target)
   scene.render.filepath=str(out/f'{hand}_{view}_{mode}.png');bpy.ops.render.render(write_still=True)
 for original,o in overlay:bpy.data.objects.remove(o,do_unlink=True)
