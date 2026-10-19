"""Read-only diagnostic: report failures, never convert them into a PASS."""
import ast, math, json, sys
from pathlib import Path
BASE=Path(__file__).resolve().parents[3]
p=BASE/'tools/codex/verify_kaja.py';source=p.read_text()
g={'__file__':str(p)}
exec(source[:source.index('bounds =')],g)
for node in ast.parse(source).body:
    if isinstance(node,(ast.FunctionDef,ast.ClassDef)) and node.name in (
            'cross','dot','sub','triangles_for','Solid','surface_samples'):
        exec(compile(ast.Module(body=[node],type_ignores=[]),str(p),'exec'),g)
t=g['triangles_for'];Solid=g['Solid'];samples=g['surface_samples']
sub=g['sub'];dot=g['dot'];cross=g['cross']
shoulder=g['nodes'][g['pivots']['ArmB']]['translation']
gun=g['nodes'][g['pivots']['GunPivot']]['translation']
body_names=('Static_body_head_details','Left_jeans_and_sneaker','Right_jeans_and_sneaker')
bodies={name:Solid(t(name,None)) for name in body_names}
report={'result':'NO-SHIP','milestone1':False,
        'pivot_blender_y_m':{'ArmB':-shoulder[2],'GunPivot':-gun[2]},
        'opposite_shoulders':shoulder[2]*gun[2]<0,'poses':[]}
area_total=area_left=0.
for a,b,c in t('Left_support_arm',None):
    n=cross(sub(b,a),sub(c,a));area=math.sqrt(dot(n,n))/2;area_total+=area
    if (a[2]+b[2]+c[2])/3*shoulder[2]>0:area_left+=area
report['rest_arm_surface_fraction_on_left']=area_left/area_total
report['rest_arm_mostly_on_left']=area_left/area_total>.5
for angle in (None,-.6,0.,.6):
    free=[p for p in samples(t('Left_support_arm',None,angle))
          if dot(sub(p,shoulder),sub(p,shoulder))>.145**2]
    collision={name:sum(solid.contains(p) for p in free) for name,solid in bodies.items()}
    row={'gun_angle_rad':angle,'ArmB_angle_rad':0 if angle is None else angle+math.pi/2,
         'body_surface_penetrations':collision,'body_sample_count':len(free)}
    if angle is not None:
        other=Solid(t('Near_arm_and_flintlock',('skin_peach','jacket_teal','jacket_rib'),angle))
        row['firing_arm_surface_penetrations']=sum(other.contains(p) for p in free)
        foreend=t('Near_arm_and_flintlock',('gun_foreend_walnut','gun_foreend_inset'),angle)
        planes={}
        for a,b,c in foreend:
            normal=cross(sub(b,a),sub(c,a));length=math.sqrt(dot(normal,normal))
            if length>1e-12:
                normal=tuple(x/length for x in normal);offset=dot(a,normal)
                planes[tuple(round(x,6) for x in (*normal,offset))]=(normal,offset)
        skin=samples(t('Left_support_arm',('skin_peach',),angle))
        separations=[max(dot(p,n)-d for n,d in planes.values()) for p in skin]
        row['skin_foreend_min_separation_m']=min(separations)
        row['skin_foreend_contact_pass']= -.0001<=min(separations)<=.001
        arm_separations=[max(dot(p,n)-d for n,d in planes.values()) for p in free]
        row['sleeve_or_hand_foreend_penetrations']=sum(d<-.0001 for d in arm_separations)
        row['metal_surface_penetrations']={}
        for mat in ('gun_blue_steel','gun_brass'):
            solid=Solid(t('Near_arm_and_flintlock',(mat,),angle))
            row['metal_surface_penetrations'][mat]=sum(solid.contains(p) for p in free)
    report['poses'].append(row)
    print(json.dumps(row),flush=True)
points=samples(t('Left_support_arm',('skin_peach',)))
report['rest_hand_blender_y_range_m']=[min(-p[2] for p in points),max(-p[2] for p in points)]
diameter_bound=math.sqrt(sum((max(p[k] for p in points)-min(p[k] for p in points))**2 for k in range(3)))
foreend_points=samples(t('Near_arm_and_flintlock',('gun_foreend_walnut','gun_foreend_inset'),0))
foreend_max_lateral=max(-p[2] for p in foreend_points)
report['r11_glove_diameter_upper_bound_m']=diameter_bound
report['foreend_max_blender_y_m']=foreend_max_lateral
report['maximum_possible_glove_blender_y_when_contacting_foreend_m']=foreend_max_lateral+.001+diameter_bound
report['rig_limitation']='Rotation about Blender Y / glTF Z preserves lateral depth of every vertex, including the support hand.'
(Path(__file__).parent/'candidate_checks.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report,indent=2))
