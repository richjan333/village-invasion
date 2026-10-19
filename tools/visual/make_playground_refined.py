"""Independent visual playground. Blender --python this.py -- OUTPUT_DIR"""
import bpy,math,sys,random
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[sys.argv.index('--')+1]);out.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(name,col,rough=.8,metal=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*[(int(col[i:i+2],16)/255)**2.2 for i in (0,2,4)],1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal;return m
red=mat('paintred','a34435',.55,.15);blue=mat('paintblue','4b7187',.6,.12);steel=mat('steel','adb4b0',.33,.75);dark=mat('dsteel','525955',.53,.65);wood=mat('dwood','927044');sand=mat('sand','b49b6c',.97);concrete=mat('concrete','95988e');buckets={}
def push(verts,faces,m):
 v,f=buckets.setdefault(m,([],[]));off=len(v);v.extend((p[0],-p[2],p[1]) for p in verts);f.extend(tuple(off+i for i in face) for face in faces)
def box(x,y,z,sx,sy,sz,m):
 v=[(x+dx*sx/2,y+dy*sy/2,z+dz*sz/2) for dx,dy,dz in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]]
 push(v,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)],m)
def tube(a,b,r,m,n=12):
 a,b=Vector(a),Vector(b);d=(b-a).normalized();u=d.cross(Vector((0,1,0)) if abs(d.y)<.9 else Vector((1,0,0))).normalized();v=d.cross(u);verts=[]
 for p in [a,b]:
  for j in range(n):verts.append(p+(u*math.cos(j*math.tau/n)+v*math.sin(j*math.tau/n))*r)
 faces=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)];faces.extend([tuple(reversed(range(n))),tuple(range(n,2*n))]);push(verts,faces,m)
def ring(cx,cy,cz,r,thick,m,n=32):
 for j in range(n):
  a,b=j*math.tau/n,(j+1)*math.tau/n;tube((cx+math.cos(a)*r,cy,cz+math.sin(a)*r),(cx+math.cos(b)*r,cy,cz+math.sin(b)*r),thick,m,8)
# A-frame swings with real paired chain attachment points.
for x in [-4.66,-2.54]:
 for z in [-.65,.65]:
  tube((x,0,z),(x,2.40,0),.045,blue)
  tube((x-.09,.025,z-.08),(x+.09,.025,z+.08),.07,concrete)
 tube((x,.8,-.43),(x,.8,.43),.026,blue)
tube((-4.85,2.42,0),(-2.35,2.42,0),.058,blue,16)
for cx in [-4.10,-3.10]:
 for xx in [cx-.20,cx+.20]:
  # Alternating oval links form chains rather than solid hanging poles.
  for j in range(25):
   yy=.66+j*.069
   for k in range(10):
    a,b=k*math.tau/10,(k+1)*math.tau/10
    if j%2:
     p=(xx+math.cos(a)*.025,yy+math.sin(a)*.044,0);q=(xx+math.cos(b)*.025,yy+math.sin(b)*.044,0)
    else:p=(xx,yy+math.sin(a)*.044,math.cos(a)*.025);q=(xx,yy+math.sin(b)*.044,math.cos(b)*.025)
    tube(p,q,.006,dark,6)
 box(cx,.60,0,.48,.055,.25,wood)
# Slide platform, guard rails, inclined ladder, formed sheet and rolled edges.
for x in [-1.0,-.2]:
 for z in [-.60,.20]:tube((x,.05,z),(x,1.52,z),.038,red)
for j in range(5):box(-.6,1.51,-.2+(j-2)*.16,.88,.06,.135,wood)
for z in [-.61,.21]:
 tube((-1.01,1.50,z),(-1.01,2.08,z),.026,red);tube((-.22,1.50,z),(-.22,2.08,z),.026,red);tube((-1.01,2.08,z),(-.22,2.08,z),.026,red)
for z in [-.43,.03]:
 tube((-1.75,.05,z),(-1.03,1.72,z),.029,red)
for j in range(6):
 t=(j+1)/6;tube((-1.75+.72*t,.05+1.52*t,-.43),(-1.75+.72*t,.05+1.52*t,.03),.021,steel)
points=[(-.20,1.52),(.04,1.47),(.31,1.28),(.68,.87),(1.03,.49),(1.36,.25),(1.64,.20)]
for (x0,y0),(x1,y1) in zip(points,points[1:]):
 v=[(x0,y0,-.45),(x0,y0,.05),(x1,y1,.05),(x1,y1,-.45),(x0,y0-.018,-.45),(x0,y0-.018,.05),(x1,y1-.018,.05),(x1,y1-.018,-.45)]
 push(v,[(0,1,2,3),(7,6,5,4),(0,4,5,1),(3,2,6,7)],steel)
 for z in [-.46,.06]:
  push([(x0,y0,z),(x1,y1,z),(x1,y1+.10,z),(x0,y0+.10,z)],[(0,1,2,3),(3,2,1,0)],red)
  tube((x0,y0+.10,z),(x1,y1+.10,z),.016,red,8)
tube((.70,0,-.42),(.70,.86,-.42),.03,red);tube((.70,0,.02),(.70,.86,.02),.03,red)
# Rocket: open tubular hoops, real climbing bars, thin sheet fins.
rx,rz=2.4,-.3
for j in range(10):
 a=j*math.tau/10;x,z=rx+math.cos(a)*.5,rz+math.sin(a)*.5
 tube((x,.04,z),(x,2.4,z),.022,dark,10)
for y in [.3,.9,1.5,2.1,2.4]:ring(rx,y,rz,.52,.026,red)
verts=[(rx,3.48,rz)]+[(rx+math.cos(j*math.tau/24)*.65,2.4,rz+math.sin(j*math.tau/24)*.65) for j in range(24)]
push(verts,[(0,1+(j+1)%24,1+j) for j in range(24)],red)
for sign in [-1,1]:
 x=rx+sign*.5
 push([(x,.1,rz-.025),(x+sign*.45,.1,rz-.025),(x,1.1,rz-.025),(x,.1,rz+.025),(x+sign*.45,.1,rz+.025),(x,1.1,rz+.025)],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2)],red)
# Sandbox has separate timber boards, a slightly irregular granular surface, hollow bucket.
for x in [3.26,5.14]:box(x,.14,-.20,.14,.28,1.5,wood)
for z in [-.92,.52]:box(4.2,.14,z,1.86,.28,.14,wood)
rng=random.Random(1984)
verts=[]
for i in range(19):
 for j in range(14):
  x=3.36+i*1.68/18;z=-.83+j*1.26/13;verts.append((x,.19+.009*math.sin(x*7+z*3)+.005*math.cos(z*11),z))
faces=[]
for i in range(18):
 for j in range(13):
  k=i*14+j;faces.extend([(k,k+1,k+15),(k,k+15,k+14)])
push(verts,faces,sand)
ring(4.0,.40,0,.105,.014,blue,20);ring(4.0,.23,0,.08,.012,blue,20)
for j in range(20):
 a,b=j*math.tau/20,(j+1)*math.tau/20
 push([(4+math.cos(a)*.08,.23,math.sin(a)*.08),(4+math.cos(b)*.08,.23,math.sin(b)*.08),(4+math.cos(b)*.105,.4,math.sin(b)*.105),(4+math.cos(a)*.105,.4,math.sin(a)*.105)],[(0,1,2,3),(3,2,1,0)],blue)
tube((4.0,.42,-.10),(4.0,.54,0),.009,dark,6);tube((4.0,.54,0),(4.0,.42,.10),.009,dark,6)
box(4.5,.23,-.1,.045,.025,.30,red);box(4.5,.235,-.27,.13,.025,.12,red)
# Matching slatted benches, and a steel bin with a rim and open top.
for x in [-2.,3.3]:
 for j in range(4):box(x,.45,-1.3+(j-1.5)*.11,1.5,.055,.085,wood)
 for j in range(3):box(x,.60+j*.13,-1.5,1.5,.10,.045,wood)
 for xx in [x-.59,x+.59]:tube((xx,.03,-1.15),(xx,.46,-1.15),.026,dark);tube((xx,.03,-1.48),(xx,.92,-1.48),.026,dark)
ring(5.5,.81,-1,.20,.025,red,24);ring(5.5,.1,-1,.17,.022,dark,24)
for j in range(16):
 a=j*math.tau/16;tube((5.5+math.cos(a)*.18,.11,-1+math.sin(a)*.18),(5.5+math.cos(a)*.20,.79,-1+math.sin(a)*.20),.016,red,8)
# Export one mesh per surface class with small bevels on box edges.
for material,(v,f) in buckets.items():
 mesh=bpy.data.meshes.new(material.name);mesh.from_pydata(v,[],f);mesh.update();obj=bpy.data.objects.new(material.name,mesh);bpy.context.collection.objects.link(obj);obj.data.materials.append(material)
 bpy.context.view_layer.objects.active=obj;obj.select_set(True)
 b=obj.modifiers.new('Soft edges','BEVEL');b.width=.003;b.segments=2;b.limit_method='ANGLE';bpy.ops.object.modifier_apply(modifier=b.name);obj.select_set(False)
bpy.ops.export_scene.gltf(filepath=str(out/'hriste_refined.glb'),export_format='GLB',export_yup=True)
print('PLAYGROUND_REFINED exported',flush=True)
