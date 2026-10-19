"""Read-only topology audit of the exported GLB; run with blender -b --python."""
import bpy, bmesh, json, math
from pathlib import Path
base=Path(__file__).resolve().parents[2]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(base/'assets/models_codex/hero_codex.glb'))
report=[]
for obj in bpy.context.scene.objects:
    if obj.type != 'MESH':
        continue
    bm=bmesh.new(); bm.from_mesh(obj.data)
    # glTF duplicates vertices at material/normal boundaries. Weld a temporary
    # audit copy; do not change the imported mesh or export.
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=0.000001)
    report.append({'mesh':obj.name,'triangles':len(obj.data.polygons),
        'boundary_edges_after_weld':sum(e.is_boundary for e in bm.edges),
        'edges_with_more_than_two_faces':sum(len(e.link_faces)>2 for e in bm.edges),
        'zero_area_faces':sum(f.calc_area()<1e-12 for f in bm.faces),
        'nonfinite_vertices':sum(not all(math.isfinite(c) for c in v.co) for v in bm.verts)})
    bm.free()
(base/'docs/codex_kaja/geometry_audit.json').write_text(json.dumps(report,indent=2)+'\n')
print('KAJA_GEOMETRY_AUDIT',json.dumps(report),flush=True)
assert all(not row[key] for row in report for key in ('boundary_edges_after_weld','edges_with_more_than_two_faces','zero_area_faces','nonfinite_vertices')), report
