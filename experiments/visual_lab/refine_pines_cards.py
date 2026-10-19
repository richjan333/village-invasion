"""Retain source pine trunk; replace primitive crown with shadow-casting needle fronds."""
import bpy, math, random, pathlib
from mathutils import Vector
root=pathlib.Path(__file__).resolve().parent
source=root.parents[1]/'assets/models'
N=512
random.seed(1984)
pixels=[0.0]*(N*N*4)
def line(a,b,width,col):
    x0,y0=a;x1,y1=b
    steps=max(1,int(math.hypot(x1-x0,y1-y0)*1.5))
    for i in range(steps+1):
        t=i/steps;x=x0+(x1-x0)*t;y=y0+(y1-y0)*t
        r=math.ceil(width)
        for yy in range(max(0,int(y)-r),min(N,int(y)+r+1)):
            for xx in range(max(0,int(x)-r),min(N,int(x)+r+1)):
                a=max(0,min(1,width+.5-math.hypot(xx-x,yy-y)))
                j=(yy*N+xx)*4
                if a>pixels[j+3]: pixels[j:j+4]=[*col,a]
line((256,18),(256,492),2.5,(.16,.12,.055))
for side in [-1,1]:
    for k in range(18):
        y=35+k*24;span=205*(1-k/19)**.65
        start=Vector((256,y));end=Vector((256+side*span,y+random.uniform(30,60)))
        line(start,end,1.7,(.16,.21,.075))
        for j in range(19):
            t=j/19;center=start.lerp(end,t)
            for direction in [-1,1]:
                tip=center+Vector((side*random.uniform(9,23),direction*random.uniform(12,25)+4))
                col=random.choice([(.12,.26,.10),(.19,.34,.12),(.24,.37,.15),(.10,.20,.085)])
                line(center,tip,1.1,col)
for variant in ['pine','pine2']:
    random.seed(1984 if variant=='pine' else 2010)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source/(variant+'.glb')))
    for o in list(bpy.context.scene.objects):
        if o.type=='MESH' and any('foliage' in m.name for m in o.data.materials if m):
            bpy.data.objects.remove(o,do_unlink=True)
    image=bpy.data.images.new('Needle frond',width=N,height=N,alpha=True)
    image.pixels.foreach_set(pixels);image.filepath_raw=str(root/'assets/needle_frond.png');image.file_format='PNG';image.save();image.pack()
    mat=bpy.data.materials.new('lab_needles_alpha');mat.use_nodes=True;mat.diffuse_color=(.2,.35,.14,1)
    mat.surface_render_method='DITHERED'
    nodes=mat.node_tree.nodes;bs=nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=.94
    tex=nodes.new('ShaderNodeTexImage');tex.image=image
    mat.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color']);mat.node_tree.links.new(tex.outputs['Alpha'],bs.inputs['Alpha'])
    verts=[];faces=[];uvs=[]
    def card(start,end,width,tilt):
        direction=(end-start).normalized();side=direction.cross(Vector((0,0,1))).normalized()
        across=(side*math.cos(tilt)+Vector((0,0,1))*math.sin(tilt))*width
        i=len(verts)
        verts.extend([start-across,start+across,end+across*.26,end-across*.26])
        faces.extend([(i,i+1,i+2),(i,i+2,i+3)])
        uvs.extend([((0,0),(1,0),(1,1)),((0,0),(1,1),(0,1))])
    for tier in range(15):
        z=.65+tier*.31
        radius=1.37*(1-tier/16)**.8
        branches=9 if tier<9 else 7
        phase=tier*2.399
        for b in range(branches):
            a=phase+b*math.tau/branches+random.uniform(-.15,.15)
            axis=Vector((math.cos(a),math.sin(a),0))
            start=axis*.04+Vector((0,0,z))
            end=axis*radius*random.uniform(.83,1.13)+Vector((0,0,z-random.uniform(.12,.4)))
            for tilt in [.30,1.05,-.55]:
                card(start,end,.38+radius*.13,tilt)
    # Fill the top and break the regular tiers with smaller upward tips.
    for b in range(9):
        a=b*math.tau/9
        card(Vector((0,0,4.65)),Vector((math.cos(a)*.15,math.sin(a)*.15,5.37)),.18,b*.4)
    mesh=bpy.data.meshes.new('Needle fronds');mesh.from_pydata(verts,[],faces);mesh.materials.append(mat);mesh.update()
    uv=mesh.uv_layers.new(name='UVMap')
    for p,coords in zip(mesh.polygons,uvs):
        for idx,c in zip(p.loop_indices,coords):uv.data[idx].uv=c
    ob=bpy.data.objects.new('Refined_needle_crown',mesh);bpy.context.collection.objects.link(ob)
    (root/'blender').mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'blender'/(variant+'_refined.blend')))
    bpy.ops.export_scene.gltf(filepath=str(root/'assets'/(variant+'.glb')),export_format='GLB',export_apply=True)
    print('PINE_CARD_REFINED',variant,len(faces),'triangles')
