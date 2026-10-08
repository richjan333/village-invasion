"""Round 12: left shoulder support arm, preserving all other r11 surfaces."""
import bpy, bmesh, math, sys, json, hashlib
from pathlib import Path
from mathutils import Vector, Matrix
BASE = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(BASE/'tools/codex'))
from functools import partial
from toylib import material, active, catmull, aim, light
import toylib
OUT = BASE/'assets/models_codex/hero_codex.glb'
ROUND = next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')), None)
PREVIEW = BASE/'docs/codex_kaja'
if ROUND: PREVIEW /= ROUND
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(BASE/'docs/codex_kaja/round11/hero_codex_r11.glb'))
ROOT=bpy.data.objects['HeroCodex']; GP=bpy.data.objects['GunPivot']; AB=bpy.data.objects['ArmB']
for o in (GP,AB): o.rotation_mode='XYZ'
TEAL=bpy.data.materials['jacket_teal']; RIB=bpy.data.materials['jacket_rib']; SKIN=bpy.data.materials['skin_peach']
# Bind only legacy defaults; explicit positional parent calls remain supported.
import types
for _name in ('finish','blob','box','mesh','loft','tube','ring'):
    _fn=getattr(toylib,_name)
    _defaults=tuple(ROOT if _k=='parent' else _v for _k,_v in
        zip(_fn.__code__.co_varnames[_fn.__code__.co_argcount-len(_fn.__defaults__):_fn.__code__.co_argcount],_fn.__defaults__))
    globals()[_name]=types.FunctionType(_fn.__code__,_fn.__globals__,_name,_defaults)
sleeve=partial(toylib.sleeve, teal=TEAL, rib=RIB)
capsule=partial(toylib.capsule, skin=SKIN)
glove=partial(toylib.glove, skin=SKIN)

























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
