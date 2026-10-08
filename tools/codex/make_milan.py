"""Unarmed Uncle Milan, matte vinyl pilot. Headless, deterministic, texture-free.

blender -b -t 8 --python-exit-code 1 --python tools/codex/make_milan.py -- --round=01
"""
import sys, math, json, shutil
from pathlib import Path
import bpy
from mathutils import Vector, Matrix
BASE=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(BASE/'tools/codex'))
import toylib as toy
ROUND=next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')),'01')
DEST=BASE/'docs/codex_milan'/f'round{ROUND}'
OUT=BASE/'assets/models_codex/milan_codex.glb'
DEST.mkdir(parents=True,exist_ok=True);OUT.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
ROOT=toy.empty('MilanCodex')
ROOT['forward']='+X';ROOT['walk_rotation_axis_blender']='Y'
ROOT['style']='Kaja milestone1 vinyl';ROOT['head_fraction']=.30
SKIN=toy.material('skin_peach','efa374',.64)
COAT=toy.material('coat_brown_tweed','79533d',.86)
TRIM=toy.material('coat_fold_brown','60402f',.83)
CREAM=toy.material('shirt_cream','eee2cb',.76)
RED=toy.material('suspenders_red','a83029',.78)
PANTS=toy.material('trousers_charcoal','343744',.8)
HEM=toy.material('trouser_cuff','41434d',.8)
LEATHER=toy.material('boot_brown_leather','70432b',.73)
RUBBER=toy.material('rubber_sole','352c25',.86)
BELT=toy.material('belt_leather','503629',.78)
BRASS=toy.material('buckle_brass','bc9252',.66,.25)
HAIR=toy.material('hair_silver','a9aaa8',.75)
HAT=toy.material('beret_dark_green','293e2d',.85)
WHITE=toy.material('eyes_ivory','f7efe1',.57)
BLUE=toy.material('eyes_blue','3c7baf',.57)
BLACK=toy.material('eyes_pupil','202126',.58)

def blob(n,p,s,m):return toy.blob(n,p,s,m,ROOT)
def box(n,p,d,m,b=.01):return toy.box(n,p,d,m,b,ROOT)
def tube(n,p,r,m):return toy.tube(n,p,r,m,ROOT)

# Rounded inner shirt provides a broad belly. The coat remains visibly open.
toy.loft('Shirt_body',[(0,0,.721,.183,.246),(0,0,.75,.205,.254),
    (0,0,.87,.232,.265),(.002,0,.99,.222,.250),(.008,0,1.11,.181,.208),
    (.021,0,1.215,.105,.135)],CREAM,ROOT,seg=40,steps=5,vertical=True)
toy.loft('Pelvis',[(0,0,.691,.154,.251),(0,0,.710,.177,.261),
    (0,0,.735,.175,.258)],PANTS,ROOT,seg=40,steps=3,vertical=True)
blob('Trouser_crotch_bridge',(0,0,.675),(.113,.031,.034),PANTS)
blob('Neck',(.035,0,1.225),(.091,.106,.115),SKIN)
# Angular open coat shell, smoothly lofted height rings with actual inner wall.
controls=[(.350,.240,.328,.69),(.385,.253,.340,.69),(.56,.264,.347,.65),
          (.75,.260,.339,.61),(.94,.248,.300,.59),(1.10,.213,.277,.60),
          (1.19,.166,.233,.64),(1.24,.114,.155,.77)]
samples=[]
for i in range(len(controls)-1):
 for k in range(4):samples.append(toy.catmull(controls[max(i-1,0)],controls[i],controls[i+1],controls[min(i+2,len(controls)-1)],k/4))
samples.append(controls[-1]);N=48;verts=[]
for inner in (False,True):
 for z,rx,ry,gap in samples:
  for j in range(N+1):
   a=gap+(2*math.pi-2*gap)*j/N
   verts.append((-.015+(rx-(.022 if inner else 0))*math.cos(a),
                 (ry-(.022 if inner else 0))*math.sin(a),z))
faces=[];stride=N+1;block=len(samples)*stride
for wall in (0,1):
 for i in range(len(samples)-1):
  for j in range(N):
   q=(wall*block+i*stride+j,wall*block+i*stride+j+1,
      wall*block+(i+1)*stride+j+1,wall*block+(i+1)*stride+j)
   faces.append(q if wall else tuple(reversed(q)))
for i in range(len(samples)-1):
 for j in (0,N):
  a=i*stride+j;b=(i+1)*stride+j
  faces.append((a,b,b+block,a+block) if j==0 else (a+block,b+block,b,a))
for i in (0,len(samples)-1):
 for j in range(N):
  a=i*stride+j;faces.append((a,a+block,a+1+block,a+1) if i==0 else (a+1,a+1+block,a+block,a))
coat=toy.mesh('Open_long_coat',verts,faces,COAT,ROOT)
for side in (-1,1):
 blob('Coat_shoulder_saddle',(.005,side*.255,1.17),(.109,.104,.100),COAT)
# Rounded lapels taper from the collar and stay outside the shirt.
for s in (-1,1):
 lapel=toy.loft('Lapel',[(.12,s*.13,1.23,.009,.046),(.174,s*.153,1.15,.018,.065),
          (.207,s*.163,1.06,.017,.061),(.224,s*.16,.98,.007,.014)],TRIM,ROOT,seg=20,steps=4,vertical=True)
 # Suspenders and placket follow the actual ellipsoid profile.
 pts=[]
 for z in (.704,.78,.89,1.0,1.10,1.16):
  y=s*(.095 if z<1.1 else .075)
  x=.230*math.sqrt(max(.02,1-((z-.92)/.305)**2-(y/.263)**2))+.012
  pts.append((x,y,z))
 toy.loft('Red_suspender',[(*p,.009,.019) for p in pts],RED,ROOT,seg=12,steps=3,vertical=True)
 box('Suspender_clip',(pts[1][0]+.013,s*.095,.78),(.018,.037,.022),BRASS,.004)
 pocket=box('Coat_patch_pocket',(.189,s*.231,.56),(.041,.116,.122),TRIM,.012)
 pocket.rotation_euler.z=s*.4
 box('Pocket_flap',(.211,s*.231,.626),(.021,.119,.026),COAT,.007).rotation_euler.z=s*.4
for z in (.82,.94,1.06,1.15):
 x=.23*math.sqrt(max(.02,1-((z-.92)/.305)**2))+.015
 blob('Shirt_button',(x,0,z),(.008,.010,.010),BRASS)
for s in (-1,1):
 collar=box('Shirt_collar',(.140,s*.064,1.211),(.035,.071,.10),CREAM,.009)
 collar.rotation_euler.x=s*.42;collar.rotation_euler.y=-.32
# Visible central leather belt with closed rounded buckle frame.
toy.loft('Belt',[(.180,0,.672,.031,.205),(.196,0,.698,.029,.209),(.190,0,.720,.029,.204)],BELT,ROOT,seg=32,steps=2,vertical=True)
box('Buckle_back',(.226,0,.695),(.016,.074,.059),BRASS,.008)
box('Buckle_inset',(.237,0,.695),(.006,.048,.034),BELT,.005)
box('Buckle_tongue',(.243,0,.695),(.007,.037,.007),BRASS,.003)

# Build left limbs in world space; reflection creates identical right limbs.
LL=toy.empty('LegL',(0,-.16,.67),ROOT);LR=toy.empty('LegR',(0,.16,.67),ROOT)
AL=toy.empty('ArmL',(.005,-.32,1.175),ROOT);AR=toy.empty('ArmR',(.005,.32,1.175),ROOT)
before=set(bpy.data.objects)
toy.trouser_leg('Left_trousers',-.16,PANTS,HEM,ROOT)
toy.boot('Left_boot',(-.025,-.16,0),LEATHER,RUBBER,BRASS,ROOT)
left=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
leg=toy.join_parts('Left_leg_and_boot',left,LL)
right=toy.mirror_parts([leg],LR,'Right_');right[0].name='Right_leg_and_boot'
before=set(bpy.data.objects)
sleeve=toy.sleeve('Left_coat_sleeve',[( (.005,-.32,1.175),.104),
    ((.008,-.383,1.105),.111),((.012,-.408,.99),.103),
    ((.018,-.430,.89),.084),((.024,-.445,.84),.077)],ROOT,COAT,COAT)
toy.active(sleeve);mod=sleeve.modifiers.new('sleeve_budget','DECIMATE');mod.ratio=.23;mod.delimit={'MATERIAL'}
bpy.ops.object.modifier_apply(modifier=mod.name)
toy.loft('Left_coat_fold',[(.023,-.443,.889,.081,.081),(.024,-.445,.862,.084,.084),(.025,-.447,.842,.079,.079)],TRIM,ROOT,seg=32,steps=3)
toy.loft('Left_rolled_shirt_cuff',[(.024,-.445,.85,.075,.075),(.026,-.449,.822,.080,.080),
    (.030,-.450,.799,.071,.071)],CREAM,ROOT,seg=32,steps=3)
# Palm, separated capsule channels and opposing thumb. Rounded end hand.
fingers=[]
for i in range(4):
 x=-.030+i*.034
 length=(.050,.071,.065,.041)[i]
 fingers.append(([(x,-.459,.716),(x+.002,-.461,.716-length)],.014))
hand=toy.glove('Left_vinyl_hand',(.024,-.454,.739),(.077,.047,.064),fingers,
    [(.081,-.430,.758),(.095,-.423,.714)],ROOT,SKIN)
toy.active(hand);mod=hand.modifiers.new('hand_budget','DECIMATE');mod.ratio=.18
bpy.ops.object.modifier_apply(modifier=mod.name)
left=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
arm=toy.join_parts('Left_arm_and_hand',left,AL)
right=toy.mirror_parts([arm],AR,'Right_');right[0].name='Right_arm_and_hand'
# Large soft head, ears, readable blue eyes; no glasses or weapon.
toy.head('Milan_head',(.022,0,1.416),(.211,.247,.224),SKIN,ROOT)
for s in (-1,1):
 blob('Ear',(.02,s*.249,1.405),(.051,.032,.061),SKIN)
 blob('Ear_inner',(.043,s*.271,1.405),(.025,.008,.033),SKIN)
 toy.eye('Eye',(.216,s*.095,1.463),WHITE,BLUE,BLACK,ROOT,size=.047)
 toy.hair_lock('Grey_brow',[(.200,s*.040,1.536),(.192,s*.080,1.550),(.177,s*.123,1.536)],.023,HAIR,ROOT)
 blob('Nose_bridge',(.216,0,1.428),(.037,.037,.054),SKIN)
 # Side locks beneath beret. Chunky clumps, not strands.
 for j in range(4):
  blob('Side_grey_hair',(-.058-j*.027,s*(.210-.012*j),1.501-j*.026),(.052,.038,.056),HAIR)
 # One continuous drooping moustache lobe per side, softly welded ridges.
 lobe=toy.loft('Moustache_sculpt',[ (.252,s*.022,1.362,.021,.038),
     (.265,s*.060,1.351,.051,.058),(.258,s*.108,1.325,.053,.061),
     (.242,s*.150,1.283,.030,.043),(.231,s*.163,1.266,.002,.003)],HAIR,ROOT,
     seg=28,steps=5,ref=(1,0,0))
blob('Nose',(.290,0,1.407),(.069,.059,.048),SKIN)
tube('Mouth',[ (.199,-.043,1.283),(.210,0,1.273),(.199,.043,1.283)],.005,TRIM)
# Beret asymmetric crown, broad band, small stalk.
beret=toy.blob('Green_beret',(-.019,.015,1.631),(.243,.279,.086),HAT,ROOT,seg=48,rings=24)
beret.rotation_euler.x=math.radians(-7)
toy.loft('Beret_band',[(-.009,0,1.580,.193,.237),(-.009,0,1.604,.211,.248),
    (-.009,0,1.620,.207,.245)],HAT,ROOT,seg=40,steps=3,vertical=True)
blob('Beret_stalk',(-.065,.032,1.701),(.019,.016,.018),HAT)
# Back seam stays subtly raised on the outer coat.
tube('Coat_back_seam',[(-.263,0,.385),(-.282,0,.56),(-.277,0,.75),
    (-.265,0,.94),(-.232,0,1.10)],.0025,TRIM)
# Export only game hierarchy before adding studio objects.
bpy.ops.object.select_all(action='DESELECT');ROOT.select_set(True)
for o in ROOT.children_recursive:o.select_set(True)
bpy.context.view_layer.objects.active=ROOT
tris=sum(len(p.vertices)-2 for o in ROOT.children_recursive if o.type=='MESH' for p in o.data.polygons)
# Allocate a global polygon budget after shaping; material borders remain fixed.
if tris>36000:
    ratio=34000/tris
    for o in ROOT.children_recursive:
        if o.type!='MESH' or o.name in ('Right_leg_and_boot','Right_arm_and_hand','Green_beret'):continue
        toy.active(o)
        mod=o.modifiers.new('game_triangle_budget','DECIMATE')
        mod.ratio=ratio;mod.delimit={'MATERIAL'}
        bpy.ops.object.modifier_apply(modifier=mod.name)
    for left_name,right_name,pivot in [('Left_leg_and_boot','Right_leg_and_boot',LR),('Left_arm_and_hand','Right_arm_and_hand',AR)]:
        toy.active(bpy.data.objects[left_name])
        mod=bpy.data.objects[left_name].modifiers.new('explicit_mirror_triangles','TRIANGULATE')
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(bpy.data.objects[right_name],do_unlink=True)
        toy.mirror_parts([bpy.data.objects[left_name]],pivot,'Mirror_')[0].name=right_name
    tris=sum(len(p.vertices)-2 for o in ROOT.children_recursive if o.type=='MESH' for p in o.data.polygons)
assert tris<=40000,tris
bpy.ops.object.select_all(action='DESELECT');ROOT.select_set(True)
for o in ROOT.children_recursive:o.select_set(True)
bpy.context.view_layer.objects.active=ROOT
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',use_selection=True,export_yup=True,export_apply=True)
# Freeze only serialization: regenerated positions/oriented triangles must match
# r03 exactly before restoring its triangle order, unused UVs and float32 normals.
FROZEN=BASE/'docs/codex_milan/round03/hero_milan_codex_r03.glb'
if FROZEN.exists():
    print('MILAN_FROZEN_SERIALIZATION',toy.preserve_frozen_vinyl_export(OUT,FROZEN),flush=True)
shutil.copy2(OUT,DEST/f'hero_milan_codex_r{ROUND}.glb')
for file in ('make_milan.py','toylib.py','verify_milan.py'):
 source=BASE/'tools/codex'/file
 if source.exists():shutil.copy2(source,DEST/(file.removesuffix('.py')+'_snapshot.txt'))
(DEST/'model_stats.json').write_text(json.dumps({'triangles':tris,'round':ROUND,'pivot_positions_blender':{p.name:list(p.location) for p in (LL,LR,AL,AR)}},indent=2)+'\n')
print('MILAN_EXPORT',tris,flush=True)
if '--export-only' not in sys.argv:
    import render_milan
    views=next((set(a.split('=',1)[1].split(',')) for a in sys.argv if a.startswith('--views=')),None)
    render_milan.render(OUT,DEST,views=views)
