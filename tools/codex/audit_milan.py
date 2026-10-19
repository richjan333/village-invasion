"""Audit actual GLB topology without altering production meshes."""
import bpy,bmesh,json,math,sys
from pathlib import Path
BASE=Path(__file__).resolve().parents[2]
rnd=next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')),'03')
dest=BASE/'docs/codex_milan'/f'round{rnd}'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(dest/f'hero_milan_codex_r{rnd}.glb'))
rows=[]
for o in bpy.context.scene.objects:
 if o.type!='MESH':continue
 bm=bmesh.new();bm.from_mesh(o.data)
 bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-6)
 rows.append({'mesh':o.name,'triangles':len(o.data.polygons),'boundary_edges':sum(e.is_boundary for e in bm.edges),
              'nonmanifold_edges':sum(len(e.link_faces)>2 for e in bm.edges),
              'zero_area_faces':sum(f.calc_area()<1e-12 for f in bm.faces),
              'nonfinite_vertices':sum(not all(math.isfinite(c) for c in v.co) for v in bm.verts)})
 bm.free()
(dest/'geometry_audit.json').write_text(json.dumps(rows,indent=2)+'\n')
print(json.dumps([r for r in rows if any(r[k] for k in ('boundary_edges','nonmanifold_edges','zero_area_faces','nonfinite_vertices'))],indent=2))
assert all(not r[k] for r in rows for k in ('boundary_edges','nonmanifold_edges','zero_area_faces','nonfinite_vertices'))
