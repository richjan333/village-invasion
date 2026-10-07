import bpy, bmesh, json, sys
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
out=Path(__file__).resolve().parent; base=out.parents[2]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(base/'assets/models_codex/hero_codex.glb'))
def section_widths(obj, material, z):
    points=[]
    for f in obj.data.polygons:
        if obj.data.materials[f.material_index].name.split('.')[0] != material:continue
        vs=[obj.matrix_world@obj.data.vertices[i].co for i in f.vertices]
        for a,b in zip(vs,vs[1:]+vs[:1]):
            if (a.z-z)*(b.z-z)<0:
                points.append(a+(b-a)*((z-a.z)/(b.z-a.z)))
    assert points,(material,z)
    return [max(p[k] for p in points)-min(p[k] for p in points) for k in (0,1)]
sections=[('jeans_indigo',.23),('jeans_indigo',.36),('jeans_indigo',.46),('jeans_indigo',.60),('jeans_cuffs',.165)]
new_widths=[section_widths(bpy.data.objects['Left_jeans_and_sneaker'],m,z) for m,z in sections]
current=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(base/'docs/codex_kaja/round09/hero_codex_r09.glb'))
imported=set(bpy.data.objects)-current
old_leg=next(o for o in imported if o.name.startswith('Left_jeans_and_sneaker'))
old_widths=[section_widths(old_leg,m,z) for m,z in sections]
section_report=[{'material':m,'height_m':z,'r09_xy_width_m':a,'r10_xy_width_m':b,'xy_ratio':[y/x for x,y in zip(a,b)]} for (m,z),a,b in zip(sections,old_widths,new_widths)]
assert all(1.17<r<1.23 for row in section_report for r in row['xy_ratio']),section_report
for o in imported:bpy.data.objects.remove(o,do_unlink=True)
(out/'leg_sections.json').write_text(json.dumps(section_report,indent=2)+'\n')
report={}
left=bpy.data.objects['Left_jeans_and_sneaker'];right=bpy.data.objects['Right_jeans_and_sneaker']; body=bpy.data.objects['Static_body_head_details']
def tree(o):
    vs=[o.matrix_world@v.co for v in o.data.vertices]; fs=[list(p.vertices) for p in o.data.polygons]
    return BVHTree.FromPolygons(vs,fs,all_triangles=True),vs
lt,lv=tree(left);rt,rv=tree(right);bt,bv=tree(body)
report['leg_leg_triangle_intersections']=len(lt.overlap(rt));assert not lt.overlap(rt)
# Hip insertion is a necessary closed-shell joint. Check the visible leg below it.
pairs=lt.overlap(bt)
visible=[(a,b) for a,b in pairs if body.data.materials[body.data.polygons[b].material_index].name != 'jeans_indigo' and max(lv[i].z for i in left.data.polygons[a].vertices)<.625]
report['leg_body_accessory_intersections_outside_pelvis_joint']=len(visible);assert not visible,visible[:10]
right_visible=[(a,b) for a,b in rt.overlap(bt) if body.data.materials[body.data.polygons[b].material_index].name != 'jeans_indigo' and max(rv[i].z for i in right.data.polygons[a].vertices)<.625]
report['right_leg_body_accessory_intersections_outside_pelvis_joint']=len(right_visible);assert not right_visible,right_visible[:10]
report['hip_seam_triangle_intersections']=len(pairs)
# Clearance across all jean vertices, not only their bounding boxes.
pts=[left.matrix_world@v.co for p in left.data.polygons if left.data.materials[p.material_index].name.startswith('jeans_') for i in p.vertices for v in [left.data.vertices[i]]]
report['minimum_gap_between_mirrored_denim_m']=2*min(abs(p.y) for p in pts)
report['feet_z_m']=[min(p.z for p in lv),min(p.z for p in rv)]
# Topology audit (material boundaries welded on a temporary copy).
audit=[]
for o in bpy.context.scene.objects:
    if o.type!='MESH':continue
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
    row={'mesh':o.name,'triangles':len(o.data.polygons),'boundary_edges_after_weld':sum(e.is_boundary for e in bm.edges),'edges_with_more_than_two_faces':sum(len(e.link_faces)>2 for e in bm.edges),'zero_area_faces':sum(f.calc_area()<1e-12 for f in bm.faces)}
    audit.append(row);bm.free()
    assert not any(row[k] for k in ('boundary_edges_after_weld','edges_with_more_than_two_faces','zero_area_faces')),row
(out/'geometry_audit.json').write_text(json.dumps(audit,indent=2)+'\n')
(out/'leg_clearance.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
