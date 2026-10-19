"""Render archived exported villagers, in short resumable batches."""
import sys,math
from pathlib import Path
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
import toylib as toy
BASE=Path(__file__).resolve().parents[2]
def argument(key,default):return next((v.split('=',1)[1] for v in sys.argv if v.startswith('--'+key+'=')),default)
model=argument('model','villager_cap');rnd=argument('round','02')
dest=BASE/'docs/codex_chars'/model/f'round{rnd}'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(dest/f'{model}_codex_r{rnd}.glb'))
gp=bpy.data.objects.get('GunPivot');ab=bpy.data.objects.get('ArmB')
angle=float(argument('aim','0'))
if gp:
    gp.rotation_mode=ab.rotation_mode='XYZ'
    gp.rotation_euler.y=-angle;ab.rotation_euler.y=-(angle+math.pi/2)
if '--window' in sys.argv:
    for name in ('LegL','LegR'):
        for o in bpy.data.objects[name].children_recursive:o.hide_render=True
    dest=dest/'window';dest.mkdir(exist_ok=True)
elif any(v.startswith('--aim=') for v in sys.argv):
    dest=dest/f'aim_{angle:+.2f}';dest.mkdir(exist_ok=True)
scene=bpy.context.scene;scene.render.engine='CYCLES'
scene.cycles.samples=int(argument('samples','20'));scene.cycles.use_denoising=True
scene.render.resolution_x=scene.render.resolution_y=int(argument('resolution','700'))
scene.render.resolution_percentage=100
scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.32,.32,.32,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value=.4
scene.view_settings.view_transform='AgX'
floor=toy.material('studio_floor','aeb0b4',.75);toy.box('Studio_floor',(0,0,-.045),(200,200,.08),floor,.005)
toy.light('Key',(1.2,-3.2,4.5),450,4,(1,.94,.86));toy.light('Fill',(3,2,2.8),230,3,(.76,.86,1))
toy.light('Rim',(-2,1,3),350,2.5,(1,.70,.4))
data=bpy.data.cameras.new('Preview_camera');camera=bpy.data.objects.new('Preview_camera',data)
bpy.context.collection.objects.link(camera);scene.camera=camera;data.type='ORTHO'
height=max((o.matrix_world@Vector(c)).z for o in bpy.context.scene.objects if o.type=='MESH' and o.name!='Studio_floor' for c in o.bound_box)
face=(.12,0,height-.24)
hands=tuple(gp.matrix_world@Vector((.53,0,-.07))) if gp else (.14,-.40,.68)
views=set(argument('views','three_quarter,left_side,front,back,face_detail,hands_detail').split(','))
for name,pos,target,scale in [
 ('three_quarter',(3,-6,2.7),(.35 if gp else 0,0,height*.49),2.45 if gp else 2.06),
 ('left_side',(0,-6,1.6),(.40 if gp else 0,0,height*.49),2.45 if gp else 2.06),
 ('front',(6,0,1.65),(.15,0,height*.49),2.06),
 ('back',(-6,0,1.65),(.0,0,height*.49),2.06),
 ('face_detail',(3,-6,2.5),face,.74),
 ('hands_detail',Vector(hands)+Vector((2,-6,1.3)),hands,.88 if gp else .52)]:
    if name not in views:continue
    camera.location=pos;toy.aim(camera,target);data.ortho_scale=scale
    scene.render.filepath=str(dest/f'{name}.png');bpy.ops.render.render(write_still=True)
print('CHAR_PREVIEWS_COMPLETE',dest,flush=True)

# Avoid this host's PulseAudio shutdown deadlock after all renders are saved.
import os
sys.stdout.flush(); sys.stderr.flush(); os._exit(0)
