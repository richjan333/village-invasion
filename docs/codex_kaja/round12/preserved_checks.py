"""Compare every accepted r10 surface and all pivot transforms to r11."""
import json,struct
from pathlib import Path
from scipy.spatial import cKDTree
out=Path(__file__).resolve().parent

def load(path):
 raw=path.read_bytes();n=struct.unpack_from('<I',raw,12)[0];doc=json.loads(raw[20:20+n]);binary=raw[28+n:]
 parents={c:i for i,n in enumerate(doc['nodes']) for c in n.get('children',[])}
 def transformed(p,n):
  p=[a*b for a,b in zip(p,n.get('scale',[1,1,1]))];x,y,z,w=n.get('rotation',[0,0,0,1]);u,v,q=p
  p=[(1-2*y*y-2*z*z)*u+(2*x*y-2*z*w)*v+(2*x*z+2*y*w)*q,(2*x*y+2*z*w)*u+(1-2*x*x-2*z*z)*v+(2*y*z-2*x*w)*q,(2*x*z-2*y*w)*u+(2*y*z+2*x*w)*v+(1-2*x*x-2*y*y)*q]
  return tuple(a+b for a,b in zip(p,n.get('translation',[0,0,0])))
 def points(node_name,mat):
  node=next(n for n in doc['nodes'] if n['name']==node_name);pts=set()
  for p in doc['meshes'][node['mesh']]['primitives']:
   if doc['materials'][p['material']]['name']!=mat:continue
   a=doc['accessors'][p['attributes']['POSITION']];v=doc['bufferViews'][a['bufferView']]
   off=v.get('byteOffset',0)+a.get('byteOffset',0)
   for i in range(a['count']):
    co=struct.unpack_from('<fff',binary,off+i*v.get('byteStride',12));k=doc['nodes'].index(node)
    while True:
     co=transformed(co,doc['nodes'][k])
     if k not in parents:break
     k=parents[k]
    pts.add(co)
  return pts
 return doc,points
old,op=load(out.parent/'round11/hero_codex_r11.glb');new,np=load(out/'hero_codex_r12.glb')
report={}
for name in ('Static_body_head_details','Left_jeans_and_sneaker','Right_jeans_and_sneaker','Near_arm_and_flintlock'):
 node=next(n for n in old['nodes'] if n['name']==name)
 mats={old['materials'][p['material']]['name'] for p in old['meshes'][node['mesh']]['primitives']}
 for mat in mats:
  a,b=op(name,mat),np(name,mat);assert a and b,(name,mat)
  delta=max(max(cKDTree(list(b)).query(list(a))[0]),max(cKDTree(list(a)).query(list(b))[0]))
  assert delta<1e-6,(name,mat,delta)
  report[name+'/'+mat]={'max_vertex_deviation_m':float(delta),'old_vertices':len(a),'new_vertices':len(b)}
for name in ('HeroCodex','GunPivot','LegL','LegR'):
 a=next(n for n in old['nodes'] if n['name']==name);b=next(n for n in new['nodes'] if n['name']==name)
 for field,default in (('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])):
  assert max(abs(x-y) for x,y in zip(a.get(field,default),b.get(field,default)))<1e-7,(name,field)
a={(x,y,.672-z) for x,y,z in op('Far_support_arm','skin_peach')}
b=np('Left_support_arm','skin_peach')
delta=max(max(cKDTree(list(b)).query(list(a))[0]),max(cKDTree(list(a)).query(list(b))[0]))
assert delta<1e-6, ('r11 glove shape changed',delta)
report['support_glove_reflected_r11_shape_max_deviation_m']=float(delta)
report['other_pivot_transforms_unchanged']=True
arm=next(n for n in new['nodes'] if n['name']=='ArmB')
assert abs(arm['translation'][2]+.30)<1e-7
report['ArmB_blender_y_m']=-arm['translation'][2]
(out/'preserved_geometry.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: complete r11 body, legs, weapon, firing arm and other pivots preserved within 1 µm')
