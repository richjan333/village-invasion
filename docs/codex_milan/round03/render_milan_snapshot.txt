"""Render actual exported Milan GLB; shared Kaja matte studio lighting."""
import sys
from pathlib import Path
import bpy
from mathutils import Vector
BASE=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(BASE/'tools/codex'))
import toylib as toy

def render(model,dest,resolution=700,samples=20,views=None):
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(model))
    scene=bpy.context.scene;scene.render.engine='CYCLES'
    scene.cycles.samples=samples;scene.cycles.use_denoising=True
    scene.render.resolution_x=resolution;scene.render.resolution_y=resolution
    scene.render.resolution_percentage=100
    scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.32,.32,.32,1)
    scene.world.node_tree.nodes['Background'].inputs[1].default_value=.4
    scene.view_settings.view_transform='AgX'
    floor=toy.material('studio_floor','aeb0b4',.75)
    toy.box('Studio_floor',(0,0,-.045),(200,200,.08),floor,.005)
    toy.light('Key',(1.2,-3.2,4.5),450,4,(1,.94,.86))
    toy.light('Fill',(3,2,2.8),230,3,(.76,.86,1))
    toy.light('Rim',(-2,1,3),350,2.5,(1,.70,.4))
    data=bpy.data.cameras.new('Preview_camera');camera=bpy.data.objects.new('Preview_camera',data)
    bpy.context.collection.objects.link(camera);scene.camera=camera;data.type='ORTHO'
    for name,position,target,scale in [
        ('three_quarter',(3,-6,2.9),(0,0,.85),2.10),
        ('left_side',(0,-6,1.75),(0,0,.85),2.10),
        ('front',(6,0,1.75),(0,0,.85),2.10),
        ('back',(-6,0,1.75),(0,0,.85),2.10),
        ('face_detail',(4,-6,2.5),(.08,0,1.47),.67),
        ('hands_detail',(3,-6,1.5),(.025,-.44,.745),.37)]:
        if views is not None and name not in views:continue
        camera.location=position;toy.aim(camera,target);data.ortho_scale=scale
        scene.render.filepath=str(dest/f'{name}.png')
        bpy.ops.render.render(write_still=True)
    print('MILAN_PREVIEWS_COMPLETE',dest,flush=True)

if __name__=='__main__':
    rnd=next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')),'01')
    dest=BASE/'docs/codex_milan'/f'round{rnd}'
    views=next((set(a.split('=',1)[1].split(',')) for a in sys.argv if a.startswith('--views=')),None)
    render(dest/f'hero_milan_codex_r{rnd}.glb',dest,views=views)
