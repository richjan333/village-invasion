"""Read-only unarmed Milan contract, mirrored geometry and rest collision QA."""
import argparse,json,math
from pathlib import Path
from toylib import GLB,Solid,surface_samples,dot,sub,mirrored_surface_error
BASE=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--model',type=Path,default=BASE/'assets/models_codex/milan_codex.glb')
p.add_argument('--report',type=Path,default=BASE/'docs/codex_milan/contract_check.json')
a=p.parse_args();g=GLB(a.model);d=g.doc;root=g.index('MilanCodex')
names=('LegL','LegR','ArmL','ArmR');pivots={n:g.index(n) for n in names}
assert not any(n['name']=='GunPivot' for n in g.nodes)
assert not d.get('images') and not d.get('textures') and not d.get('skins') and not d.get('animations') and not d.get('cameras')
assert all('uri' not in b for b in d['buffers'])
assert all(m.get('alphaMode','OPAQUE')=='OPAQUE' and 'pbrMetallicRoughness' in m for m in d['materials'])
for name,i in pivots.items():
 n=g.nodes[i]
 assert g.parents[i]==root and 'mesh' not in n and n.get('children'),name
 assert n.get('rotation',[0,0,0,1])==[0,0,0,1] and n.get('scale',[1,1,1])==[1,1,1],name
for i,n in enumerate(g.nodes):
 if 'mesh' in n:assert g.parents[i] in {root,*pivots.values()},('Unexpected mesh parent',n['name'])
for left,right in (('ArmL','ArmR'),('LegL','LegR')):
 l=g.nodes[pivots[left]].get('translation',[0,0,0]);r=g.nodes[pivots[right]].get('translation',[0,0,0])
 assert l[2]>0 and r[2]<0,(left,right,'Blender left=-Y, GLB left=+Z',l,r)
 assert max(abs(l[k]-r[k]) for k in (0,1))<1e-7 and abs(l[2]+r[2])<1e-7
bounds=g.bounds();assert abs(bounds[0][1])<.002,bounds
height=bounds[1][1]-bounds[0][1];assert 1.65<height<1.75,height
triangles=sum(d['accessors'][p['indices']]['count']//3 for m in d['meshes'] for p in m['primitives'])
assert triangles<=40000,triangles
pairs=(('Left_leg_and_boot','Right_leg_and_boot'),('Left_arm_and_hand','Right_arm_and_hand'))
symmetry={}
for left,right in pairs:
 f=g.faces(left);h=g.faces(right)
 error=mirrored_surface_error(f,h)
 symmetry[left]={'triangles_per_side':len(f),'max_vertex_error_m':error,'mirrored_geometry_tolerance_m':1e-6}
# Arms hang down on their own lateral side. Their pivot's Y-up GLB Z is
# the lateral axis for walk rotation, with the sign mapped from Blender Y.
for name,pivot in (('Left_arm_and_hand','ArmL'),('Right_arm_and_hand','ArmR')):
 points=[p for t in g.faces(name) for p in t];shoulder=g.nodes[pivots[pivot]]['translation']
 assert all(p[2]*shoulder[2]>0 for p in points),(name,'crosses center plane')
 assert min(p[1] for p in points)<shoulder[1]-.42
 skin=[p for t in g.faces(name,('skin_peach',)) for p in t]
 assert max(p[1] for p in skin)<shoulder[1]-.33
# Actual exported surfaces: vertices, triangle centers, edge midpoints.
# Only attached shoulder (14cm) and hip (11cm) joints are excluded.
limbs={n for pair in pairs for n in pair}
body=[n['name'] for n in g.nodes if 'mesh' in n and n['name'] not in limbs]
body_solids={n:Solid(g.faces(n)) for n in body}
collision=[]
for name,pivot,radius in [('Left_arm_and_hand','ArmL',.14),('Right_arm_and_hand','ArmR',.14),
                          ('Left_leg_and_boot','LegL',.11),('Right_leg_and_boot','LegR',.11)]:
 shoulder=g.nodes[pivots[pivot]]['translation']
 samples=surface_samples(g.faces(name))
 free=[p for p in samples if dot(sub(p,shoulder),sub(p,shoulder))>radius**2]
 for other,solid in body_solids.items():
  hits=[p for p in free if solid.contains(p)]
  assert not hits,('Rest limb penetrates body',name,other,len(hits),hits[:3])
 # Reciprocal test also catches small body details fully inside a limb.
 solid=Solid(g.faces(name))
 reciprocal=0
 for other in body:
  candidates=surface_samples(g.faces(other))
  hits=[p for p in candidates if dot(sub(p,shoulder),sub(p,shoulder))>radius**2 and solid.contains(p)]
  assert not hits,('Body penetrates rest limb',name,other,len(hits),hits[:3])
  reciprocal+=len(candidates)
 collision.append({'limb':name,'limb_surface_samples':len(free),'body_surface_samples':reciprocal,'penetrations':0,'joint_exclusion_radius_m':radius})
for first,second in [('Left_arm_and_hand','Right_arm_and_hand'),('Left_leg_and_boot','Right_leg_and_boot'),
                     ('Left_arm_and_hand','Left_leg_and_boot'),('Right_arm_and_hand','Right_leg_and_boot')]:
 solid=Solid(g.faces(second));hits=[p for p in surface_samples(g.faces(first)) if solid.contains(p)]
 assert not hits,('Limb collision',first,second,len(hits))
# Eye placement and nose face +X.
assert g.bounds('Nose')[1][0]>.30
head_bounds=g.bounds('Milan_head');head_hat_top=g.bounds('Beret_stalk')[1][1]
head_fraction=(head_hat_top-head_bounds[0][1])/height
assert .26<head_fraction<.34,head_fraction
r={'result':'PASS','triangles':triangles,'height_m':height,'feet_y_up_m':bounds[0][1],
   'bounds_gltf_y_up':bounds,'head_with_beret_height_fraction':head_fraction,
   'pivots':{n:g.nodes[i]['translation'] for n,i in pivots.items()},
   'walk_rotation_axis_gltf':'Z (Blender lateral Y)','forward':'+X','gun_pivot':False,
   'symmetry':symmetry,'rest_collision_checks':collision,'opaque_materials':len(d['materials']),
   'external_textures':False,'collision_method':'bidirectional surface parity samples; attached joint exclusions only'}
a.report.parent.mkdir(parents=True,exist_ok=True);a.report.write_text(json.dumps(r,indent=2)+'\n');print(json.dumps(r,indent=2))
