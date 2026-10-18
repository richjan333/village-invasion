"""Build isolated panel-house variants. Blender: --python this.py -- OUTPUT_DIR"""
import bpy, math, random, sys
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1])
out.mkdir(parents=True,exist_ok=True)
def material(name,hexcol,rough=.8,metal=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];c=tuple((int(hexcol[i:i+2],16)/255)**2.2 for i in (0,2,4));p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal;return m
wall=material('panelc','aaa99a');edge=material('concrete','92958e');base=material('concrete_plinth','777b73');frame=material('frame','d1ccba');wood=material('dwood','65513c');glass=material('glass','314952',.21,.15);room=material('dark_interior','20282b');curtain=material('curt','b7b09c');steel=material('steel','626a68',.5,.55);roof=material('roof_membrane','5a5e5b');accent=material('balcony_paint','657f89');red=material('door_number','963a2d');terracotta=material('planter_clay','865849')
# Accumulate simple shapes by material, then bevel and export a few surfaces.
buckets={}
def box(name,x,y,z,sx,sy,sz,mat):
 # Coordinates are Godot X/Y(up)/Z(depth); conversion is explicit.
 verts,faces=buckets.setdefault(mat,([],[]));offset=len(verts)
 for dx,dy,dz in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:verts.append((x+dx*sx/2,(z+dz*sz/2),y+dy*sy/2))
 for f in [(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)]:faces.append(tuple(offset+i for i in reversed(f)))
def window(x,y,z,w=1.4,h=1.35,back=False,rng=None):
 # Facade is at z=0 (front); glazing is recessed 17 cm into the opening.
 d=-1 if back else 1
 gz=z+d*.17
 box('room',x,y,z+d*.30,w-.07,h-.07,.045,room)
 box('glass',x,y,gz,w-.13,h-.13,.018,glass)
 # outer frame flush inside reveal, two casements with a narrow top transom
 for xx in [x-w/2+.045,x+w/2-.045]:box('frame',xx,y,z+d*.105,.07,h,.085,frame)
 for yy in [y-h/2+.04,y+h/2-.04]:box('frame',x,yy,z+d*.105,w,.065,.085,frame)
 box('mullion',x-.15,y,z+d*.09,.045,h-.1,.08,frame)
 box('transom',x,y+.33,z+d*.09,w-.1,.04,.08,frame)
 box('sill',x,y-h/2-.035,z-d*.07,w+.16,.07,.34,edge)
 if rng and rng.random()<.68:
  side=-1 if rng.random()<.5 else 1
  box('curtain',x+side*w*.30,y-.03,z+d*.23,w*.23,h-.17,.025,curtain)

def front_floor(fl,rng):
 y0=fl*3.;sill=y0+.90;head=y0+2.25
 # Front windows: three residential bays and a narrow stairwell window.
 openings=[(-5.35,-3.95),(-2.95,-1.55),(-.55,.85),(1.57,2.23)]
 # The recessed loggia occupies x=2.85..5.60; its outer floor remains inside the footprint.
 box('front_sill',-1.575,(y0+sill)/2,0,8.85,sill-y0,.26,wall)
 box('front_head',-1.575,(head+y0+3)/2,0,8.85,y0+3-head,.26,wall)
 last=-6
 for left,right in openings:
  if left>last:box('pier',(last+left)/2,(sill+head)/2,0,left-last,head-sill,.26,wall)
  window((left+right)/2,(sill+head)/2,0,right-left,1.35,rng=rng)
  last=right
 if last<2.85:box('pier',(last+2.85)/2,(sill+head)/2,0,2.85-last,head-sill,.26,wall)
 # Structural returns and a proper setback wall behind each loggia.
 box('loggia_return',2.91,y0+1.5,.56,.18,3,1.38,wall)
 box('loggia_return',5.69,y0+1.5,.56,.22,3,1.38,wall)
 box('edge_pier',5.90,y0+1.5,0,.20,3,.26,wall)
 box('loggia_floor',4.27,y0+.10,.48,2.62,.16,1.28,edge)
 box('loggia_rear',4.27,y0+1.5,1.20,2.62,3,.18,wall)
 # Visible glazed door and window behind the railing.
 window(4.85,y0+1.55,1.08,.92,1.25,rng=rng)
 box('door',3.64,y0+1.18,1.07,.88,2.12,.07,frame)
 box('door_glass',3.64,y0+1.46,1.02,.71,1.36,.025,glass)
 box('door_lower',3.64,y0+.52,1.01,.71,.42,.035,wood)
 if fl>0:
  # Thin rail and three separated infill panels, 1.05 m above the slab.
  for x in [3.02,3.85,4.68,5.51]:box('post',x,y0+.68,-.17,.035,1.10,.045,steel)
  box('handrail',4.27,y0+1.23,-.17,2.60,.045,.065,steel)
  for x in [3.435,4.265,5.095]:box('infill',x,y0+.71,-.165,.77,.84,.025,accent)
  if fl%3==1:
   box('flowerpot',5.09,y0+.40,.45,.62,.34,.32,terracotta)
 else:
  box('entry_canopy',1.86,2.55,-.50,1.66,.13,1.25,edge)
  # Door occupies the stairwell bay below the small stair window.
  box('entry_door',1.88,1.10,-.16,1.08,2.15,.10,wood)
  box('entry_glass',1.88,1.40,-.22,.88,1.15,.025,glass)
  box('numberplate',1.12,1.80,-.17,.26,.18,.02,red)

def build(name,floors,tint):
 global buckets
 buckets={};rng=random.Random(floors*1984)
 H=floors*3.
 # Side and rear walls; front wall consists of strips around true openings.
 for x in [-5.87,5.87]:box('side',x,H/2,2.75,.26,H,5.5,wall)
 for fl in range(floors):
  y=fl*3
  front_floor(fl,rng)
  box('rear_lower',0,y+.45,5.50,12,.9,.26,wall)
  box('rear_upper',0,y+2.625,5.50,12,.75,.26,wall)
  windows=[-4.5,-1.5,1.5,4.5];last=-6
  for x in windows:
   l,r=x-.70,x+.70
   box('rear_pier',(last+l)/2,y+1.575,5.5,l-last,1.35,.26,wall)
   window(x,y+1.575,5.5,back=True,rng=rng);last=r
  box('rear_pier',(last+6)/2,y+1.575,5.5,6-last,1.35,.26,wall)
  # Subtle horizontal panel joints, short of the loggia opening.
  for z in [-.139,5.639]:box('joint',-1.60 if z<0 else 0,y+.025,z,8.8 if z<0 else 12,.022,.012,edge)
  # Vertical joints and quieter strips on the blind end walls.
  for xx in [-3.6,-1.2,1.2]:box('joint',xx,y+1.5,-.14,.018,2.95,.012,edge)
  for x in [-6.009,6.009]:
   box('side_joint',x,y+.025,2.75,.012,.025,5.5,edge)
   box('side_joint',x,y+1.5,2.75,.012,2.95,.022,edge)
 box('plinth_front',-1.6,.20,-.14,8.8,.40,.10,base)
 for x in [-5.99,5.99]:box('plinth_side',x,.2,2.75,.08,.40,5.5,base)
 box('roof_slab',0,H+.08,2.75,12.12,.16,5.60,edge)
 box('roofing',0,H+.20,2.75,11.70,.035,5.20,roof)
 for x in [-5.96,5.96]:box('coping',x,H+.37,2.75,.16,.4,5.6,wall)
 for z in [0,5.5]:box('coping',0,H+.37,z,12,.4,.16,wall)
 box('liftroom',1.9,H+.9,3.4,1.75,1.35,2.1,wall)
 box('liftcap',1.9,H+1.62,3.4,1.9,.12,2.25,edge)
 for x in [-4.5,-2.8]:
  box('vent',x,H+.52,4.1,.42,.62,.44,edge);box('cap',x,H+.86,4.1,.55,.07,.57,steel)
 for x in [-2.6,.2]:
  box('antenna',x,H+1.25,2.5,.035,2,.035,steel)
  for j in range(4):box('antenna_arm',x,H+1.3+j*.2,2.5,.025,.025,.85-j*.12,steel)
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for mat,(verts,faces) in buckets.items():
  mesh=bpy.data.meshes.new(mat.name);mesh.from_pydata(verts,[],faces);mesh.update();obj=bpy.data.objects.new(mat.name,mesh);bpy.context.collection.objects.link(obj);obj.data.materials.append(mat)
  bpy.context.view_layer.objects.active=obj;obj.select_set(True)
  bevel=obj.modifiers.new('Small edge radii','BEVEL');bevel.width=.008;bevel.segments=2;bevel.limit_method='ANGLE';bpy.ops.object.modifier_apply(modifier=bevel.name);obj.select_set(False)
 # Each variant keeps its height and footprint; color variants remain muted.
 old=wall.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value[:]
 wall.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*tint,1)
 bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_yup=True)
 wall.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=old
 print('PANEL_REFINED',name,'footprint 12 x 5.5 m','storey 3 m','window 1.4 x 1.35 m','loggia 2.62 x 1.28 m',flush=True)
for name,floors,tint in [('panelak_t5_refined',5,(.43,.42,.37)),('panelak_t6_refined',6,(.37,.42,.35)),('panelak_t7_refined',7,(.46,.40,.36))]:build(name,floors,tint)
