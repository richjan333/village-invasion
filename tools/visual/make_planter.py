import bpy,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(name,col):
 m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);return m
concrete=mat('preview_concrete',(.48,.46,.41));soil=mat('preview_soil',(.09,.075,.048))
def box(name,pos,size,m):
 bpy.ops.mesh.primitive_cube_add(size=1,location=(pos[0],-pos[2],pos[1]));o=bpy.context.object;o.name=name;o.dimensions=(size[0],size[2],size[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
 b=o.modifiers.new('Rounded casting','BEVEL');b.width=.025;b.segments=3;bpy.ops.object.modifier_apply(modifier=b.name)
for x in [-1.32,1.32]:box('Side',(x,.75,0),(.16,1.5,1.4),concrete)
for z in [-.62,.62]:box('Wall',(0,.75,z),(2.56,1.5,.16),concrete)
for x in [-1.32,1.32]:box('Lip',(x,1.52,0),(.20,.16,1.44),concrete)
for z in [-.62,.62]:box('Lip',(0,1.52,z),(2.48,.16,.20),concrete)
box('Soil',(0,1.42,0),(2.4,.06,1.05),soil)
bpy.ops.export_scene.gltf(filepath=str(out/'preview_planter.glb'),export_format='GLB')
