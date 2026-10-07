"""Round 12: left shoulder support arm, preserving all other r11 surfaces."""
import bpy, bmesh, math, sys, json, hashlib
from pathlib import Path
from mathutils import Vector, Matrix
BASE = Path(__file__).resolve().parents[2]
OUT = BASE/'assets/models_codex/hero_codex.glb'
ROUND = next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')), None)
PREVIEW = BASE/'docs/codex_kaja'
if ROUND: PREVIEW /= ROUND
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(BASE/'docs/codex_kaja/round11/hero_codex_r11.glb'))
ROOT=bpy.data.objects['HeroCodex']; GP=bpy.data.objects['GunPivot']; AB=bpy.data.objects['ArmB']
for o in (GP,AB): o.rotation_mode='XYZ'
TEAL=bpy.data.materials['jacket_teal']; RIB=bpy.data.materials['jacket_rib']; SKIN=bpy.data.materials['skin_peach']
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

# Preserve the clean r11 hand. Unbake it to horizontal aim, reflect to the
# far side of the foreend, and rebase onto the actual left shoulder.
original=bpy.data.objects['Far_support_arm']
AB.rotation_euler.y=-math.pi/2
bpy.context.view_layer.update()
hand_world=original.matrix_world.copy()
bm=bmesh.new();bm.from_mesh(original.data)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if original.data.materials[f.material_index].name!='skin_peach'],context='FACES')
bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
for v in bm.verts:
    v.co=hand_world@v.co
    v.co.y=2*(-.336)-v.co.y
bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
data=bpy.data.meshes.new('Support_glove_r11');bm.to_mesh(data);bm.free()
support=bpy.data.objects.new('Support_glove',data);bpy.context.collection.objects.link(support)
# Skin index is normalized when transferring to the single skin slot.
finish(support,'Support_glove',SKIN,AB)
for f in data.polygons:f.material_index=0
bpy.data.objects.remove(original,do_unlink=True)
AB.rotation_euler.y=0
AB.location.y=.30
# The elbow stays outside the chest on the left. Only the forearm crosses
# in front of the torso; no pivot displacement is used to fake reach.
far_sleeve=sleeve('Support_sleeve',[
 ((.035,.300,1.184),.098),((.120,.330,1.055),.093),
 ((.275,.310,.980),.086),((.395,.180,.950),.075),
 ((.457,-.095,1.060),.064),((.474,-.336,1.150),.060)],AB)
active(far_sleeve)
mod=far_sleeve.modifiers.new('r11_sleeve_budget','DECIMATE');mod.ratio=.26;mod.delimit={'MATERIAL'}
bpy.ops.object.modifier_apply(modifier=mod.name)
for o in (far_sleeve,support):
    o.data.transform(Matrix.Rotation(math.pi/2,4,'Y')@Matrix.Translation(-AB.location))
    o.location=(0,0,0)
# Join without touching any accepted r11 body, weapon or firing arm surface.
bpy.ops.object.select_all(action='DESELECT')
for o in (far_sleeve,support):o.select_set(True)
bpy.context.view_layer.objects.active=far_sleeve;bpy.ops.object.join()
far_sleeve.name='Left_support_arm'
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
        ('top', (.35,0,6),(.35,0,.85)),
        ('far_side', (0,6,1.65),(.35,0,.85)),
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
