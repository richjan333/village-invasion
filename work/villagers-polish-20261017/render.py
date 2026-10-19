import bpy,math,sys,os,json
from mathutils import Vector
source,mode,group,out=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
groups={'men':['villager_cap','villager_m3','villager_old','milan'],'women':['villager_scarf','villager_f2','villager_f3'],'faces':['villager_cap','villager_old']}
names=groups[group];audit={}
for i,name in enumerate(names):
    before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=source+'/'+name+'.glb')
    objects=set(bpy.data.objects)-before
    gp=next((o for o in objects if o.type=='EMPTY' and o.name.startswith('GunPivot')),None)
    rest=next((o for o in objects if o.type=='EMPTY' and (o.name=='RestArm' or o.name.startswith('RestArm.'))),None)
    if gp and rest:
        for part in gp.children_recursive:part.hide_render=True
    audit[name]=[]
    for ob in objects:
        if ob.type=='MESH':
            pts=[ob.matrix_world@Vector(c) for c in ob.bound_box]
            audit[name].append({'name':ob.name,'parent':ob.parent.name if ob.parent else '', 'bounds':[[round(f(p[j] for p in pts),4) for j in range(3)] for f in (min,max)],'materials':[m.name for m in ob.data.materials]})
    offset=(i-(len(names)-1)/2)*1.72
    for r in [o for o in objects if not o.parent]:r.location+=Vector((.8*offset,.6*offset,0))
sc=bpy.context.scene;sc.world=bpy.data.worlds.new('Studio');sc.world.use_nodes=True
sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.25,.28,.34,1);sc.world.node_tree.nodes['Background'].inputs[1].default_value=.28
def area(name,loc,power,size,col):
    d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size;d.color=col
    o=bpy.data.objects.new(name,d);sc.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector((0,0,.9))-o.location).to_track_quat('-Z','Y').to_euler()
area('Warm softbox',(2,-4,5),600,5,(1,.86,.73));area('Cool fill',(3,4,4),350,4,(.74,.84,1));area('Rim light',(-4,1,5),700,4,(1,.87,.75))
bpy.ops.mesh.primitive_plane_add(size=200);o=bpy.context.object;o.location.z=-.018
m=bpy.data.materials.new('Studio_floor');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.18,.20,.23,1);m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.8;o.data.materials.append(m)
d=bpy.data.cameras.new('Camera');o=bpy.data.objects.new('Camera',d);sc.collection.objects.link(o);sc.camera=o
target=Vector((.1,0,1.43 if group=='faces' else .90));o.location=target+Vector((6,-8,2.35));o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler();d.type='ORTHO';d.ortho_scale=6.4 if group=='men' else 5.0
sc.render.resolution_x=2400 if group=='men' else 2000;sc.render.resolution_y=1000;sc.render.resolution_percentage=100
if mode=='inspect':
    sc.render.engine='BLENDER_WORKBENCH';sc.display.shading.light='STUDIO';sc.display.shading.color_type='MATERIAL';sc.display.shading.show_cavity=True
else:
    sc.render.engine='CYCLES';sc.cycles.samples=20;sc.cycles.use_denoising=True;sc.cycles.max_bounces=5;sc.cycles.diffuse_bounces=2;sc.cycles.glossy_bounces=2
if mode=='draft':
    sc.render.resolution_percentage=40;sc.cycles.samples=8;sc.cycles.max_bounces=3
if group=='faces':
    d.ortho_scale=2.9;sc.render.resolution_x=1400;sc.render.resolution_y=800;sc.render.resolution_percentage=100;sc.cycles.samples=10;sc.cycles.max_bounces=3
sc.view_settings.view_transform='AgX';sc.render.filepath=out
with open(out+'.json','w') as f:json.dump(audit,f,indent=2)
bpy.ops.render.render(write_still=True)
