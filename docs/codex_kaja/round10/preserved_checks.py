import json,struct,math
from scipy.spatial import cKDTree
from pathlib import Path
out=Path(__file__).resolve().parent;base=out.parents[2]
def load(path):
    raw=path.read_bytes();n=struct.unpack_from('<I',raw,12)[0];doc=json.loads(raw[20:20+n]);bin=raw[28+n:]
    def material_points(node,mat):
        node=next(n for n in doc['nodes'] if n['name']==node);pts=[]
        for prim in doc['meshes'][node['mesh']]['primitives']:
            if doc['materials'][prim['material']]['name']!=mat:continue
            a=doc['accessors'][prim['attributes']['POSITION']];v=doc['bufferViews'][a['bufferView']];offset=v.get('byteOffset',0)+a.get('byteOffset',0)
            pts.extend(struct.unpack_from('<fff',bin,offset+i*v.get('byteStride',12)) for i in range(a['count']))
        return set(pts)
    return doc,material_points
old,op=load(base/'docs/codex_kaja/round09/hero_codex_r09.glb');new,np=load(out/'hero_codex_r10.glb')
report={}
for material in ['skin_peach','ear_warm','jacket_teal','jacket_rib','glasses_black','sole_ivory','gun_walnut','gun_foreend_walnut','gun_blue_steel','muzzle_inside']:
    node='Near_arm_and_flintlock' if material.startswith('gun_') or material=='muzzle_inside' else 'Static_body_head_details'
    a,b=op(node,material),np(node,material)
    deviation = max(max(cKDTree(list(b)).query(list(a))[0]),max(cKDTree(list(a)).query(list(b))[0])) if a and b else 0
    report[material]={'unchanged_within_1_um':bool(deviation<1e-6),'max_vertex_deviation_m':float(deviation),'old_unique_vertices':len(a),'new_unique_vertices':len(b)}
for mat in ['skin_peach','ear_warm','jacket_teal','jacket_rib','glasses_black','gun_walnut','gun_foreend_walnut','gun_blue_steel','muzzle_inside']:
    assert report[mat]['unchanged_within_1_um'],(mat,report[mat])
report['pivots']={name:{'r09':next(n for n in old['nodes'] if n['name']==name).get('translation'),'r10':next(n for n in new['nodes'] if n['name']==name).get('translation')} for name in ['GunPivot','ArmB','LegL','LegR']}
(out/'preserved_geometry.json').write_text(json.dumps(report,indent=2)+'\n');print('PRESERVED_GEOMETRY_PASS')
