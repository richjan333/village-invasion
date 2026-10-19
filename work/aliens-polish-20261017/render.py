import bpy,math,sys,os
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
source,mode,group,out=args
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
items=[('runner',-2.0),('heavy',0),('drone',2.0)] if group=='main' else [('rider',-.95),('burrower',.95)]
for name,offset in items:
    before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=source+'/'+name+'.glb')
    for r in [o for o in set(bpy.data.objects)-before if not o.parent]:
        r.location+=Vector((.8944*offset,.4472*offset,1.38 if name=='drone' else 0))
sc.world=bpy.data.worlds.new('Studio');sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.20,.24,.31,1);sc.world.node_tree.nodes['Background'].inputs[1].default_value=.35
def area(name,loc,power,size,col):
    d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size;d.color=col;o=bpy.data.objects.new(name,d);sc.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector((0,0,1))-o.location).to_track_quat('-Z','Y').to_euler()
area('Warm softbox',(1,-4,6),650,5,(1,.84,.71));area('Cool fill',(3,4,5),450,4,(.63,.79,1));area('Edge light',(-4,1,5),850,3,(.72,.82,1))
bpy.ops.mesh.primitive_plane_add(size=200);o=bpy.context.object;o.location.z=-.02
m=bpy.data.materials.new('Studio floor');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.105,.13,.17,1);m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.7;o.data.materials.append(m)
d=bpy.data.cameras.new('Camera');o=bpy.data.objects.new('Camera',d);sc.collection.objects.link(o);sc.camera=o
target=Vector((0,0,1.12 if group=='main' else .68));o.location=target+Vector((4,-8,3.0));o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler();d.type='ORTHO';d.ortho_scale=6.5 if group=='main' else 3.85
sc.render.resolution_x=2100 if group=='main' else 1600;sc.render.resolution_y=1150 if group=='main' else 1000;sc.render.resolution_percentage=100
if mode=='inspect':
    sc.render.engine='BLENDER_WORKBENCH';sc.display.shading.light='STUDIO';sc.display.shading.color_type='MATERIAL';sc.display.shading.show_cavity=True
else:
    sc.render.engine='CYCLES';sc.cycles.samples=24 if group=='main' else 16;sc.cycles.use_denoising=True;sc.cycles.max_bounces=5;sc.cycles.diffuse_bounces=2;sc.cycles.glossy_bounces=2
sc.view_settings.view_transform='AgX';sc.render.filepath=out
bpy.ops.render.render(write_still=True)
