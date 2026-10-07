"""Round 11: immutable r10 body/weapon, completely rebuilt swept sleeves and gloves."""
import bpy, bmesh, math, sys, json, hashlib
from pathlib import Path
from mathutils import Vector, Matrix
BASE = Path(__file__).resolve().parents[2]
OUT = BASE/'assets/models_codex/hero_codex.glb'
ROUND = next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')), None)
PREVIEW = BASE/'docs/codex_kaja'
if ROUND: PREVIEW /= ROUND
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(BASE/'docs/codex_kaja/round10/hero_codex_r10.glb'))
ROOT=bpy.data.objects['HeroCodex']; GP=bpy.data.objects['GunPivot']; AB=bpy.data.objects['ArmB']
for o in (GP,AB): o.rotation_mode='XYZ'
TEAL=bpy.data.materials['jacket_teal']; RIB=bpy.data.materials['jacket_rib']; SKIN=bpy.data.materials['skin_peach']
# Remove every old arm surface; retain the original weapon triangles verbatim.
near=bpy.data.objects['Near_arm_and_flintlock']
bm=bmesh.new();bm.from_mesh(near.data)
remove=[f for f in bm.faces if near.data.materials[f.material_index].name in
        {'jacket_teal','jacket_rib','skin_peach','walkman_orange'}]
bmesh.ops.delete(bm,geom=remove,context='FACES')
bm.to_mesh(near.data);bm.free()
bpy.data.objects.remove(bpy.data.objects['Far_support_arm'],do_unlink=True)
def material(name, hex_color, rough=.56, metal=0):
    rgb = [int(hex_color[i:i+2], 16)/255 for i in (0, 2, 4)]
    rgb = [v/12.92 if v < .04045 else ((v+.055)/1.055)**2.4 for v in rgb]
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = (*rgb, 1)
    bs.inputs['Roughness'].default_value = rough
    bs.inputs['Metallic'].default_value = metal
    bs.inputs['Specular IOR Level'].default_value = .14 if name == 'hair_dark_cocoa' else .24
    return m


def finish(o, name, mat, parent=ROOT):
    o.name = name
    o.parent = parent
    o.data.materials.clear()
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def active(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def blob(name, pos, scale, mat, parent=ROOT, seg=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=pos)
    o = bpy.context.object
    o.scale = scale
    active(o)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, name, mat, parent)


def box(name, pos, dims, mat, bevel=.012, parent=ROOT):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o = bpy.context.object
    o.scale = dims
    active(o)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new('soft_edges', 'BEVEL')
    b.width = bevel
    b.segments = 4
    bpy.ops.object.modifier_apply(modifier=b.name)
    finish(o, name, mat, parent)
    # Flat panels, smoothly rounded edge loops. Weighted normals survive GLB.
    n = o.modifiers.new('panel_normals', 'WEIGHTED_NORMAL')
    n.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier=n.name)
    return o


def mesh(name, verts, faces, mat, parent=ROOT):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    return finish(o, name, mat, parent)


def catmull(a, b, c, d, t):
    return [.5*((2*bb)+(-aa+cc)*t+(2*aa-5*bb+4*cc-dd)*t*t+(-aa+3*bb-3*cc+dd)*t*t*t)
            for aa,bb,cc,dd in zip(a,b,c,d)]


def loft(name, control, mat, parent=ROOT, seg=32, steps=5, ref=(0, 1, 0), power=2, vertical=False):
    """Smooth tube, analytic rings: clean material boundaries, no voxel color cuts."""
    ctrl = [list(c) for c in control]
    samples = []
    for i in range(len(ctrl)-1):
        for k in range(steps):
            samples.append(catmull(ctrl[max(i-1, 0)], ctrl[i], ctrl[i+1], ctrl[min(i+2, len(ctrl)-1)], k/steps))
    samples.append(ctrl[-1])
    verts = []
    for i, c in enumerate(samples):
        p = Vector(c[:3])
        tangent = Vector(samples[min(i+1, len(samples)-1)][:3])-Vector(samples[max(0, i-1)][:3])
        tangent.normalize()
        if vertical:
            tangent = Vector((0,0,1))
        v = Vector(ref)
        if abs(v.dot(tangent)) > .94:
            v = Vector((0,0,1)) if abs(tangent.z) < .94 else Vector((1,0,0))
        v = (v-tangent*v.dot(tangent)).normalized()
        u = v.cross(tangent).normalized()
        for j in range(seg):
            a = 2*math.pi*j/seg
            co, si = math.cos(a), math.sin(a)
            co = math.copysign(abs(co)**(2/power), co)
            si = math.copysign(abs(si)**(2/power), si)
            verts.append(tuple(p+u*co*c[3]+v*si*c[4]))
    faces = []
    for i in range(len(samples)-1):
        for j in range(seg):
            faces.append((i*seg+j, i*seg+(j+1)%seg, (i+1)*seg+(j+1)%seg, (i+1)*seg+j))
    faces += [tuple(reversed(range(seg))), tuple((len(samples)-1)*seg+j for j in range(seg))]
    return mesh(name, verts, faces, mat, parent)


def tube(name, pts, radius, mat, parent=ROOT, seg=8, steps=4):
    return loft(name, [(*p, radius, radius) for p in pts], mat, parent, seg, steps)


def ring(name, center, r1, r2, thickness, mat, parent=ROOT, plane='YZ', segments=40):
    # Closed torus topology: no coincident end caps at the frame's seam.
    axis_a, axis_b = {
        'YZ': ((0,1,0),(0,0,1)), 'XY': ((1,0,0),(0,1,0)),
        'XZ': ((1,0,0),(0,0,1))}[plane]
    axis_a, axis_b = Vector(axis_a), Vector(axis_b)
    normal = axis_a.cross(axis_b)
    center = Vector(center)
    verts, faces = [], []
    cross_segments = 8
    for i in range(segments):
        t = i*2*math.pi/segments
        p = center+axis_a*r1*math.cos(t)+axis_b*r2*math.sin(t)
        radial = (axis_a*math.cos(t)/r1+axis_b*math.sin(t)/r2).normalized()
        for j in range(cross_segments):
            a = j*2*math.pi/cross_segments
            verts.append(tuple(p+thickness*(normal*math.cos(a)+radial*math.sin(a))))
    for i in range(segments):
        for j in range(cross_segments):
            ni, nj = (i+1)%segments, (j+1)%cross_segments
            faces.append((i*cross_segments+j,i*cross_segments+nj,
                          ni*cross_segments+nj,ni*cross_segments+j))
    return mesh(name,verts,faces,mat,parent)



def sleeve(name, points, parent):
    """One continuous circular profile, monotonic taper and integral ribbed cuff."""
    first=Vector(points[0][0]); direction=(Vector(points[1][0])-first).normalized()
    control=[(*(first-direction*.045),.025,.025)]+[(*p,r,r) for p,r in points]
    o=loft(name,control,TEAL,parent,seg=48,steps=10)
    o.data.materials.append(RIB)
    rings=(len(control)-1)*10+1
    # Last section is cuff: shallow longitudinal ribbing in the same mesh.
    for v in o.data.vertices:
        k=v.index//48
        if k>=rings-12:
            center=Vector(catmull(control[-3],control[-2],control[-1],control[-1],
                                 (k-(rings-11))/10)[:3]) if k>=rings-11 else None
            # Rib depth stays subtle; no extra torus or cuff blobs.
            if center is not None:
                delta=v.co-center
                v.co += delta.normalized()*(.0016*math.cos(2*math.pi*(v.index%48)/6))
    for f in o.data.polygons:
        if 48*(rings-12)<=f.index<48*(rings-1) or f.index==48*(rings-1)+1: f.material_index=1
    return o

def capsule(name, centers, radius, parent):
    # Rounded end profiles rather than flat-ended tubes or knuckle spheres.
    a,b=Vector(centers[0]),Vector(centers[1]);d=(b-a).normalized()
    z,w=Vector(centers[-1]),Vector(centers[-2]);e=(z-w).normalized()
    ctrl=[(*(a-d*radius),.0002,.0002),(*(a-d*radius*.7),radius*.714,radius*.714),
          (*a,radius,radius)]
    ctrl += [(*p,radius,radius) for p in centers[1:]]
    ctrl += [(*(z+e*radius*.7),radius*.714,radius*.714),(*(z+e*radius),.0002,.0002)]
    return loft(name,ctrl,SKIN,parent,seg=20,steps=4,ref=(1,0,0))

def glove(name, palm, scale, fingers, thumb, parent):
    # Palm is one broad vinyl form; four evenly spaced capsule fingers.
    o=blob(name+'_palm',palm,scale,SKIN,parent,seg=40,rings=24)
    parts=[o]
    for i,(path,r) in enumerate(fingers): parts.append(capsule(name+'_finger_'+str(i),path,r,parent))
    parts.append(capsule(name+'_thumb',thumb,.022,parent))
    # A single shallow weld makes a clean palm/finger base; channels remain open.
    bpy.ops.object.select_all(action='DESELECT')
    for part in parts:part.select_set(True)
    bpy.context.view_layer.objects.active=o;bpy.ops.object.join()
    mod=o.modifiers.new('vinyl_base_weld','REMESH');mod.mode='VOXEL'
    mod.voxel_size=.0022;mod.use_smooth_shade=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mod=o.modifiers.new('vinyl_surface','SMOOTH');mod.factor=.35;mod.iterations=2
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return o

# World-space design is rebased to the unchanged game pivots at the end.
# Both halves are short and similarly long; no redundant second support sleeve.
near_sleeve=sleeve('Firing_sleeve',[
 ((.087,-.245,1.205),.105),((.120,-.310,1.135),.099),
 ((.150,-.370,1.095),.089),((.230,-.395,1.120),.077),
 ((.285,-.400,1.145),.064),((.304,-.389,1.156),.060)],GP)
far_sleeve=sleeve('Support_sleeve',[
 ((.035,-.350,1.184),.098),((.139,-.392,1.124),.093),
 ((.247,-.402,1.102),.086),((.358,-.370,1.122),.075),
 ((.447,-.344,1.139),.064),((.474,-.337,1.150),.060)],AB)
firing=glove('Firing_glove',(.312,-.437,1.151),(.065,.043,.075),[
 ([(.340,-.434,z),(.382,-.438,z),(.386,-.351,z),(.377,-.315,z)],.014)
 for z in (1.191,1.159,1.127,1.095)],
 [(.295,-.432,1.187),(.338,-.382,1.214)],GP)
support=glove('Support_glove',(.553,-.336,1.154),(.086,.050,.027),[
 ([(x,-.367,1.150),(x,-.413,1.181),(x,-.415,1.215),(x,-.413,1.235)],.019)
 for x in (.481,.526,.571,.616)],
 [(.499,-.314,1.154),(.514,-.256,1.212)],AB)
support.location.z += .001
# World coordinates → parent-local; support sleeve and glove inverse-baked to rest.
bpy.context.view_layer.update()
for o in (near_sleeve,firing,far_sleeve,support):
    active(o)
    mod=o.modifiers.new('new_arm_budget','DECIMATE');mod.ratio=.26 if 'sleeve' in o.name.lower() else (.045 if o==firing else .05);mod.delimit={'MATERIAL'}
    bpy.ops.object.modifier_apply(modifier=mod.name)
    parent=o.parent
    o.data.transform(Matrix.Translation(-parent.location))
    # blob has an object translation; include it before the rebase.
    if o.location.length:
        o.data.transform(Matrix.Translation(o.location));o.location=(0,0,0)
    if parent==AB: o.data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
# Contact cavities cut only the hidden glove surfaces, never the accepted gun.
AB.rotation_euler.y=-math.pi/2
bpy.context.view_layer.update()
cutters=[]
for matname in ('gun_walnut','gun_foreend_walnut','gun_blue_steel','gun_brass'):
    bm=bmesh.new();bm.from_mesh(near.data)
    allowed=(matname,'gun_foreend_inset') if matname=='gun_foreend_walnut' else (matname,)
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if near.data.materials[f.material_index].name not in allowed],context='FACES')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
    pending=set(bm.verts)
    while pending:
        group={pending.pop()};todo=list(group)
        while todo:
            v=todo.pop()
            for e in v.link_edges:
                other=e.other_vert(v)
                if other in pending:pending.remove(other);group.add(other);todo.append(other)
        faces={f for v in group for f in v.link_faces}
        data=bpy.data.meshes.new('QA_'+matname)
        verts=list(group);index={v:i for i,v in enumerate(verts)}
        data.from_pydata([tuple(v.co) for v in verts],[],[[index[v] for v in f.verts] for f in faces]);data.update()
        part=bmesh.new();part.from_mesh(data)
        if matname=='gun_foreend_walnut' or any(len(e.link_faces)!=2 for e in part.edges):
            coords=[v.co.copy() for v in part.verts];part.free();part=bmesh.new()
            for co in coords:part.verts.new(co)
            bmesh.ops.convex_hull(part,input=list(part.verts),use_existing_faces=False)
            bmesh.ops.delete(part,geom=[v for v in part.verts if not v.link_faces],context='VERTS')
        bmesh.ops.recalc_face_normals(part,faces=list(part.faces));part.normal_update()
        for v in part.verts:v.co+=v.normal*.0003
        part.to_mesh(data);part.free()
        tool=near.copy();tool.data=data;bpy.context.collection.objects.link(tool);cutters.append(tool)
    bm.free()
for hand in (firing,support):
    active(hand)
    for tool in cutters:
        mod=hand.modifiers.new('wood_and_metal_clearance','BOOLEAN')
        mod.operation='DIFFERENCE';mod.solver='MANIFOLD';mod.object=tool
        bpy.ops.object.modifier_apply(modifier=mod.name)
        print('GLOVE_CUT',hand.name,tool.name,len(hand.data.polygons),flush=True)
    bm=bmesh.new();bm.from_mesh(hand.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
    bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),dist=.000001)
    boundary=[e for e in bm.edges if e.is_boundary]
    if boundary:bmesh.ops.holes_fill(bm,edges=boundary,sides=0)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(hand.data);bm.free()
    hand.data.materials.clear();hand.data.materials.append(SKIN)
    for f in hand.data.polygons:f.material_index=0
for tool in cutters:bpy.data.objects.remove(tool,do_unlink=True)
AB.rotation_euler.y=0
bpy.context.view_layer.update()
# Rigid game rest would put the back of the support glove into the wide r10 thigh.
# Trim only hidden interiors, retaining the shoulder seam and all visible forms.
bm=bmesh.new()
for source in ROOT.children_recursive:
    if source.type!='MESH' or source.parent in (AB,GP):continue
    for v in source.data.vertices:bm.verts.new(source.matrix_world@v.co)
bmesh.ops.convex_hull(bm,input=list(bm.verts),use_existing_faces=False)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.normal_update()
for v in bm.verts:v.co+=v.normal*.003
bodymesh=bpy.data.meshes.new('QA_body');bm.to_mesh(bodymesh);bm.free()
bodytool=bpy.data.objects.new('QA_body',bodymesh);bpy.context.collection.objects.link(bodytool)
seam=blob('QA_seam',AB.location,(.140,.140,.140),TEAL,parent=None)
active(bodytool);mod=bodytool.modifiers.new('keep_shoulder_seam','BOOLEAN')
mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=seam
bpy.ops.object.modifier_apply(modifier=mod.name);bpy.data.objects.remove(seam,do_unlink=True)
for angle in (0,math.pi/2-.6,math.pi/2,math.pi/2+.6):
    AB.rotation_euler.y=-angle;bpy.context.view_layer.update()
    for part in (far_sleeve,support):
        active(part);mod=part.modifiers.new('hidden_body_clearance','BOOLEAN')
        mod.operation='DIFFERENCE';mod.solver='EXACT';mod.object=bodytool
        bpy.ops.object.modifier_apply(modifier=mod.name)
AB.rotation_euler.y=0;bpy.data.objects.remove(bodytool,do_unlink=True)
bpy.context.view_layer.update()
# Remove tiny detached boolean slivers before exporting the new arm surfaces.
for part in (near_sleeve,firing,far_sleeve,support):
    bm=bmesh.new();bm.from_mesh(part.data)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
    slivers=[f for f in bm.faces if sum(e.is_boundary for e in f.edges)>=2
             and any(len(e.link_faces)>2 for e in f.edges)]
    if slivers:bmesh.ops.delete(bm,geom=slivers,context='FACES')
    # A boolean can leave two surface fans touching along one microscopic edge.
    # Separate their topology and give the duplicate fan 10 µm of clearance.
    replacements={}
    for v in {v for e in bm.edges if len(e.link_faces)>2 for v in e.verts}:
        remaining=set(v.link_faces);fans=[]
        while remaining:
            fan={remaining.pop()};todo=list(fan)
            while todo:
                f=todo.pop()
                for e in f.edges:
                    if v not in e.verts or len(e.link_faces)!=2:continue
                    for other in e.link_faces:
                        if other in remaining:remaining.remove(other);fan.add(other);todo.append(other)
            fans.append(fan)
        for fan in fans[1:]:
            normal=sum((f.normal for f in fan),Vector()).normalized()
            duplicate=bm.verts.new(v.co+normal*.00001)
            for f in fan:replacements.setdefault(f,{})[v]=duplicate
    for f,changes in replacements.items():
        verts=[changes.get(v,v) for v in f.verts];material_index=f.material_index
        bm.faces.remove(f);new=bm.faces.new(verts);new.material_index=material_index
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(part.data);bm.free()
    for f in part.data.polygons:f.use_smooth=True
# Fuse groups without decimating any accepted r10 geometry.
for parent,name in ((GP,'Near_arm_and_flintlock'),(AB,'Far_support_arm')):
    objects=[o for o in parent.children if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0];bpy.ops.object.join()
    bpy.context.object.name=name
OUT.parent.mkdir(parents=True,exist_ok=True);PREVIEW.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='DESELECT');ROOT.select_set(True)
for o in ROOT.children_recursive:o.select_set(True)
bpy.context.view_layer.objects.active=ROOT
triangles=sum(sum(len(f.vertices)-2 for f in o.data.polygons) for o in ROOT.children_recursive if o.type=='MESH')
assert triangles<=40000,triangles
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',use_selection=True,export_yup=True,export_apply=True)
(PREVIEW/'model_stats.json').write_text(json.dumps({'triangles':triangles,'round':ROUND,'builder_sha256':hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),'pivot_positions_blender':{o.name:list(o.location) for o in (GP,AB)}},indent=2)+'\n')
print('KAJA_EXPORT',triangles,flush=True)
if '--export-only' in sys.argv:sys.exit(0)
# Studio preview, soft plastic rather than glossy metal. Export has simple BSDF.
AB.rotation_euler.y = -math.pi/2
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.render.resolution_x = 800
scene.render.resolution_y = 800
scene.render.resolution_percentage = 100
scene.world.use_nodes = True
scene.world.node_tree.nodes['Background'].inputs[0].default_value = (.32,.32,.32,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value = .4
scene.view_settings.view_transform = 'AgX'
floor_mat = material('studio_floor', 'aeb0b4', .75)
box('Studio_floor', (0,0,-.045), (200,200,.08), floor_mat, .005, parent=None)


def aim(o, target):
    o.rotation_euler = (Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()


def light(name, pos, energy, size, color):
    data = bpy.data.lights.new(name,'AREA')
    data.energy = energy
    data.shape = 'DISK'
    data.size = size
    data.color = color
    o = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(o)
    o.location = pos
    aim(o,(0,0,.85))


light('Key', (1.2,-3.2,4.5), 450, 4, (1,.94,.86))
light('Fill', (3,2,2.8), 230, 3, (.76,.86,1))
light('Rim', (-2,1,3), 350, 2.5, (1,.70,.4))
camera_data = bpy.data.cameras.new('Preview_camera')
camera = bpy.data.objects.new('Preview_camera',camera_data)
bpy.context.collection.objects.link(camera)
scene.camera = camera
camera_data.type = 'ORTHO'
camera_data.ortho_scale = 2.22
for name, position, target in [
        ('three_quarter', (3,-6,2.7),(.31,0,.83)),
        ('left_side', (0,-6,1.65),(.35,0,.85)),
        ('front', (6,0,2.0),(.20,0,.83)),
        ('back', (-6,0,1.65),(.10,0,.83)),
        ('waist_detail', (2,-6,1.6),(-.025,0,.695)),
        ('shoes_detail', (0,-6,1.20),(-.005,-.03,.16))]:
    camera_data.ortho_scale = .85 if name == 'shoes_detail' else (.65 if name == 'waist_detail' else 2.22)
    camera.location = position
    aim(camera,target)
    scene.render.filepath = str(PREVIEW/f'{name}.png')
    bpy.ops.render.render(write_still=True)
# Detail of the face helps inspect glasses, hair and contact of accessories.
camera_data.ortho_scale = .83
camera.location = (3,-6,2.4)
aim(camera,(.17,-.015,1.40))
scene.render.filepath = str(PREVIEW/'face_detail.png')
bpy.ops.render.render(write_still=True)
camera_data.ortho_scale = .68
camera.location = (2,-6,2.2)
aim(camera,(.48,-.085,1.11))
scene.render.filepath = str(PREVIEW/'hands_detail.png')
bpy.ops.render.render(write_still=True)
print('KAJA_PREVIEWS_COMPLETE')
