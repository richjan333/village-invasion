import bpy, math, random, pathlib
from mathutils import Vector
root=pathlib.Path('/mnt/disk3/ai/projekty/richard/experiments/visual_lab')
for variant in ['pine','pine2']:
    random.seed(1984 if variant=='pine' else 1985)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(root/'assets'/(variant+'.glb')))
    # Keep the existing trunk. Rework the coarse stacked-cone crown on the lab copy.
    for o in list(bpy.context.scene.objects):
        if o.type=='MESH' and any('foliage' in m.name for m in o.data.materials if m):
            bpy.data.objects.remove(o,do_unlink=True)
    mats=[]
    for name,col in [('shadow',(0.055,0.13,0.10,1)),('green',(0.085,0.205,0.12,1)),('tips',(0.13,0.265,0.15,1)),('sun',(0.16,0.29,0.16,1))]:
        m=bpy.data.materials.new('lab_needles_'+name);m.diffuse_color=col;m.use_nodes=True
        bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=col;bs.inputs['Roughness'].default_value=.92
        mats.append(m)
    # Reuse a low subdivision tuft mesh; combine all boughs into one mesh/material set.
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1)
    ico=bpy.context.object
    unit=[v.co.copy() for v in ico.data.vertices];faces=[tuple(p.vertices) for p in ico.data.polygons]
    bpy.data.objects.remove(ico,do_unlink=True)
    verts=[];polys=[];ids=[]
    def tuft(center,axis,length,width,tone):
        q=Vector((0,0,1)).rotation_difference(axis.normalized())
        start=len(verts)
        for v in unit:
            v=Vector((v.x*width,v.y*width*.65,v.z*length))
            v*=random.uniform(.85,1.12)
            verts.append(q@v+center)
        polys.extend(tuple(start+i for i in f) for f in faces)
        ids.extend([tone]*len(faces))
    for tier in range(10):
        z=.82+tier*.43
        radius=1.25*(1-tier/11)**.85
        branches=8 if tier<6 else 6
        phase=tier*2.399+random.uniform(0,.4)
        for b in range(branches):
            a=phase+b*math.tau/branches+random.uniform(-.18,.18)
            direction=Vector((math.cos(a),math.sin(a),0))
            side=Vector((-direction.y,direction.x,0))
            size=radius*random.uniform(.8,1.12)
            for part in range(1,5):
                t=part/4
                center=direction*(t*size)+Vector((0,0,z-.23*t))
                tuft(center,direction+Vector((0,0,.4)),.23+.12*(1-t),.13+.10*(1-t),random.randrange(4))
                if part<4:
                    for s in [-1,1]:
                        axis=(direction*.5+side*s*.7+Vector((0,0,.25))).normalized()
                        tuft(center+side*s*.16+direction*.07,axis,.27,.13,random.randrange(3))
    tuft(Vector((0,0,5.05)),Vector((0,0,1)),.48,.16,2)
    mesh=bpy.data.meshes.new('Layered needle boughs');mesh.from_pydata(verts,[],polys);mesh.update()
    ob=bpy.data.objects.new('Refined_crown',mesh);bpy.context.collection.objects.link(ob)
    for m in mats:mesh.materials.append(m)
    for p,idx in zip(mesh.polygons,ids):p.material_index=idx;p.use_smooth=True
    bpy.ops.wm.save_as_mainfile(filepath=str(root/(variant+'_refined.blend')))
    bpy.ops.export_scene.gltf(filepath=str(root/'assets'/(variant+'.glb')),export_format='GLB',export_apply=True)
    print('PINE_REFINED',variant,len(polys),'triangles')
