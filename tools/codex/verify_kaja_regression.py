"""Require exact r12 surfaces, pivots and materials after toylib extraction."""
import argparse,json
from pathlib import Path
from toylib import GLB
BASE=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--report',type=Path,default=BASE/'docs/codex_milan/kaja_regression/geometry.json')
a=p.parse_args()
before=GLB(BASE/'docs/codex_kaja/round12/hero_codex_r12.glb');after=GLB(BASE/'assets/models_codex/hero_codex.glb')
assert before.doc['materials']==after.doc['materials'],'Material change'
assert before.nodes==after.nodes,'Node, pivot or hierarchy change'
metrics={}
for n in before.nodes:
 if 'mesh' not in n:continue
 name=n['name'];f=before.faces(name);g=after.faces(name)
 assert len(f)==len(g),(name,len(f),len(g))
 # Vertex and triangle ordering must remain exact too.
 error=max(abs(x-y) for t,u in zip(f,g) for v,w in zip(t,u) for x,y in zip(v,w))
 assert error==0,(name,error)
 assert before.bounds(name)==after.bounds(name)
 metrics[name]={'triangles':len(f),'max_vertex_error_m':error,'bounds':after.bounds(name)}
r={'result':'PASS','exact_nodes_materials_triangles':True,'meshes':metrics,
   'total_triangles':sum(m['triangles'] for m in metrics.values()),'bounds':after.bounds(),
   'note':'Original r12 verify_kaja fails on rest support/body collision; unchanged.'}
a.report.write_text(json.dumps(r,indent=2)+'\n');print(json.dumps(r,indent=2))
