"""Reference polish of existing Kaja; retains gameplay pivots and weapon sockets.
Run with Blender from repository root. Source and output passed after --.
"""
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.join(os.getcwd(),'tools'))
import charlib as L
args=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(args[0]))
root=bpy.data.objects['HeroCodex']
body=bpy.data.objects['Static_body_head_details']
center=Vector((0.10,0,1.45))
headm={'skin_peach','ear_warm','eyewhite_cream','pupilblack_dark'}
ids={i for i,m in enumerate(body.data.materials) if m.name in headm}
verts={v for f in body.data.polygons if f.material_index in ids for v in f.vertices}
for i in verts:
    v=body.data.vertices[i]
    w=max(0,min(1,(v.co.z-1.30)/0.06))
    v.co += (v.co-center)*0.10*w
for o in list(root.children_recursive):
    if o.name.startswith('glass_'):
        for v in o.data.vertices:
            p=o.matrix_world@v.co
            v.co=o.matrix_world.inverted()@(center+(p-center)*1.10)
old=bpy.data.objects.get('Hair')
if old: bpy.data.objects.remove(old,do_unlink=True)
hairmat=L.mat('hair_reference_chestnut','#35211d',rough=0.60)
rng=random.Random(38); curls=[]
hc=Vector((0.065,0,1.49))
# Broad individual curls, with staggered rows following the skull; open forehead.
for row,(z,radius,count) in enumerate([(-0.06,0.94,13),(0.22,0.98,15),(0.53,0.86,14),(0.80,0.62,10),(0.99,0.25,5)]):
    for j in range(count):
        a=math.tau*(j+0.47*(row%2))/count
        x=math.cos(a)*radius; y=math.sin(a)*radius
        if x>0.28 and z<0.52: continue
        p=hc+Vector((x*0.205+rng.uniform(-0.013,0.013),y*0.239+rng.uniform(-0.012,0.012),z*0.235+rng.uniform(-0.012,0.012)))
        r=rng.uniform(0.052,0.065)
        o=L.blob('sculpted_curl',(0,0,0),(r*1.10,r*0.88,r*0.85),hairmat,24)
        o.rotation_euler=(rng.random(),rng.random(),a)
        o.location=p; o.parent=root
        curls.append(o)
bpy.ops.object.select_all(action='DESELECT')
for o in curls:o.select_set(True)
bpy.context.view_layer.objects.active=curls[0]
bpy.ops.object.join(); bpy.context.object.name='Hair'
# Remove disconnected legacy hanging sleeve below the support arm.
arm=bpy.data.objects.get('Left_support_arm')
if arm:
    bm=bmesh.new(); bm.from_mesh(arm.data); todo=set(bm.verts); remove=[]
    while todo:
        start=todo.pop(); comp={start}; stack=[start]
        while stack:
            for edge in stack.pop().link_edges:
                for v in edge.verts:
                    if v in todo:todo.remove(v);comp.add(v);stack.append(v)
        zmax=max((arm.matrix_world@v.co).z for v in comp)
        if zmax<1.0: remove.extend(comp)
    if remove:bmesh.ops.delete(bm,geom=remove,context='VERTS')
    low=[v for v in bm.verts if (arm.matrix_world@v.co).z<0.92]
    if low:
        bmesh.ops.delete(bm,geom=low,context='VERTS')
        boundary=[e for e in bm.edges if e.is_boundary]
        if boundary:bmesh.ops.holes_fill(bm,edges=boundary,sides=0)
    bm.to_mesh(arm.data);bm.free()
# More legible material palette, matching the model sheet.
palette={'jacket_teal':'#237e80','jacket_rib':'#196369','jeans_indigo':'#3d568c','jeans_cuffs':'#4b6499','skin_peach':'#f2b48e','sole_ivory':'#f2eadb','sneaker_blue':'#355593','glasses_rim':'#211c20'}
for name,col in palette.items():
    m=bpy.data.materials.get(name)
    if m:
        c=L.lin(col);m.diffuse_color=c
        bs=m.node_tree.nodes.get('Principled BSDF')
        bs.inputs['Base Color'].default_value=c
        bs.inputs['Roughness'].default_value=0.60 if name!='glasses_rim' else 0.32
# Rounded knit ribs on existing cuff surfaces; keep original topology elsewhere.
for o in root.children_recursive:
    if o.type=='MESH':
        bm=bmesh.new();bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=0.000002)
        bm.to_mesh(o.data);bm.free()
        for p in o.data.polygons:p.use_smooth=True
        if o.data.has_custom_normals:o.data.normals_split_custom_set([(0,0,0)]*len(o.data.loops))
        if o.name in ('HandNear','HandSupport','CarbineHandNear','CarbineHandSupport'):
            mod=o.modifiers.new('Soft sculpt finish','SMOOTH');mod.factor=0.7;mod.iterations=3
            bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.object.select_all(action='DESELECT')
root.select_set(True)
for o in root.children_recursive:o.select_set(True)
bpy.context.view_layer.objects.active=root
bpy.ops.export_scene.gltf(filepath=os.path.abspath(args[1]),export_format='GLB',use_selection=True,export_yup=True,export_apply=True)
print('REFERENCE POLISH EXPORTED',args[1],flush=True)
