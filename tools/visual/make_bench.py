import bpy,sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
m=bpy.data.materials.new('weathered_wood');m.diffuse_color=(.29,.19,.10,1)
def box(name,x,y,z,sx,sy,sz):
 bpy.ops.mesh.primitive_cube_add(size=1,location=(x,-z,y));o=bpy.context.object;o.name=name;o.dimensions=(sx,sz,sy);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
 b=o.modifiers.new('Soft worn corners','BEVEL');b.width=.008;b.segments=3;bpy.ops.object.modifier_apply(modifier=b.name)
for j in range(4):box('Seat slat',0,.45,-.18+j*.12,1.62,.065,.095)
for j in range(3):box('Back slat',0,.59+j*.135,-.24,1.62,.105,.055)
bpy.ops.export_scene.gltf(filepath=str(out/'bench_slats.glb'),export_format='GLB')
