"""Read-only GLB contract check, Python standard library only."""
import argparse
import json
import math
import struct
from pathlib import Path

BASE = Path(__file__).resolve().parents[2]
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--model',type=Path,default=BASE/'assets/models_codex/hero_codex.glb')
parser.add_argument('--report',type=Path,default=BASE/'docs/codex_kaja/contract_check.json')
args=parser.parse_args()
data = args.model.read_bytes()
magic, version, length = struct.unpack_from('<4sII', data)
assert (magic, version, length) == (b'glTF', 2, len(data))
json_len, kind = struct.unpack_from('<II', data, 12)
assert kind == 0x4E4F534A
doc = json.loads(data[20:20+json_len])
bin_len, kind = struct.unpack_from('<II', data, 20+json_len)
assert kind == 0x004E4942
binary = data[28+json_len:28+json_len+bin_len]
nodes = doc['nodes']
parents = {c:i for i,n in enumerate(nodes) for c in n.get('children', [])}
root = next(i for i,n in enumerate(nodes) if n['name'] == 'HeroCodex')
pivots = {name:next(i for i,n in enumerate(nodes) if n['name'] == name)
          for name in ('LegL','LegR','ArmB','GunPivot')}
for name,i in pivots.items():
    assert parents[i] == root, name
    assert 'mesh' not in nodes[i] and nodes[i].get('children'), name
    assert nodes[i].get('rotation', [0,0,0,1]) == [0,0,0,1], name
    assert nodes[i].get('scale', [1,1,1]) == [1,1,1], name
assert not doc.get('images') and not doc.get('textures'), 'Texture-free contract'
assert all('uri' not in b for b in doc['buffers']), 'External GLB buffer'
assert not doc.get('cameras') and not doc.get('skins') and not doc.get('animations')
assert all(m.get('alphaMode','OPAQUE') == 'OPAQUE' for m in doc['materials'])
assert all('baseColorFactor' in m['pbrMetallicRoughness'] for m in doc['materials'])
triangles = sum(doc['accessors'][p['indices']]['count']//3
                for m in doc['meshes'] for p in m['primitives'])
assert triangles <= 40000


def transformed(p, n):
    """glTF quaternion TRS, recursively applied to model-space vertices."""
    p = [a*b for a,b in zip(p,n.get('scale',[1,1,1]))]
    x,y,z,w = n.get('rotation',[0,0,0,1])
    u,v,q = p
    p = [(1-2*y*y-2*z*z)*u+(2*x*y-2*z*w)*v+(2*x*z+2*y*w)*q,
         (2*x*y+2*z*w)*u+(1-2*x*x-2*z*z)*v+(2*y*z-2*x*w)*q,
         (2*x*z-2*y*w)*u+(2*y*z+2*x*w)*v+(1-2*x*x-2*y*y)*q]
    return [a+b for a,b in zip(p,n.get('translation',[0,0,0]))]


def positions(primitive):
    a = doc['accessors'][primitive['attributes']['POSITION']]
    assert a['componentType'] == 5126 and a['type'] == 'VEC3'
    b = doc['bufferViews'][a['bufferView']]
    off = b.get('byteOffset',0)+a.get('byteOffset',0)
    for i in range(a['count']):
        yield struct.unpack_from('<fff',binary,off+i*b.get('byteStride',12))


bounds = [[math.inf]*3,[-math.inf]*3]
for i,n in enumerate(nodes):
    if 'mesh' not in n:
        continue
    assert parents[i] == root or parents[i] in pivots.values(), n['name']
    for primitive in doc['meshes'][n['mesh']]['primitives']:
        for p in positions(primitive):
            index = i
            while True:
                p = transformed(p,nodes[index])
                if index not in parents:
                    break
                index = parents[index]
            for axis in range(3):
                bounds[0][axis] = min(bounds[0][axis],p[axis])
                bounds[1][axis] = max(bounds[1][axis],p[axis])
assert abs(bounds[0][1]) < .002, bounds
assert 1.5 < bounds[1][1] < 1.75, bounds
gun_pivot_x = nodes[pivots['GunPivot']].get('translation', [0,0,0])[0]
muzzle_x_offset = bounds[1][0] - gun_pivot_x
assert abs(muzzle_x_offset - 1.05) < .01, muzzle_x_offset
toe_spans = []
for n in nodes:
    if n['name'] not in ('Left_jeans_and_sneaker','Right_jeans_and_sneaker'):
        continue
    sets = {}
    for primitive in doc['meshes'][n['mesh']]['primitives']:
        name = doc['materials'][primitive['material']]['name']
        if name in ('shirt_cream','sneaker_blue'):
            sets.setdefault(name,set()).update(tuple(round(x,5) for x in p) for p in positions(primitive))
    boundary = sets['shirt_cream'] & sets['sneaker_blue']
    assert len(boundary) >= 12
    span = max(p[0] for p in boundary)-min(p[0] for p in boundary)
    assert span < .00002, f"Jagged shoe material boundary: {span}"
    toe_spans.append(span)
static = next(n for n in nodes if n['name']=='Static_body_head_details')
sets = {}
for primitive in doc['meshes'][static['mesh']]['primitives']:
    name=doc['materials'][primitive['material']]['name']
    if name in ('jacket_teal','jacket_rib'):
        sets.setdefault(name,set()).update(tuple(round(x,5) for x in p) for p in positions(primitive))
hem_boundary=sets['jacket_teal'] & sets['jacket_rib']
assert len(hem_boundary)>=24
hem_span=max(p[1] for p in hem_boundary)-min(p[1] for p in hem_boundary)
assert hem_span < .00002, f'Jagged jacket hem: {hem_span}'


def cross(a,b):
    return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])


def dot(a,b):
    return sum(x*y for x,y in zip(a,b))


def sub(a,b):
    return tuple(x-y for x,y in zip(a,b))


# Geometry checks apply the actual game rotations to BOTH exported pivots.
def triangles_for(node_name, materials, aim_angle=None):
    ni=next(i for i,n in enumerate(nodes) if n['name']==node_name)
    result=[]
    for primitive in doc['meshes'][nodes[ni]['mesh']]['primitives']:
        if materials is not None and doc['materials'][primitive['material']]['name'] not in materials:
            continue
        points=[]
        for p in positions(primitive):
            k=ni
            while True:
                node=nodes[k]
                if aim_angle is not None and k in (pivots['ArmB'], pivots['GunPivot']):
                    angle = aim_angle + (math.pi/2 if k == pivots['ArmB'] else 0)
                    node=dict(node,rotation=[0,0,math.sin(angle/2),math.cos(angle/2)])
                p=transformed(p,node)
                if k not in parents: break
                k=parents[k]
            points.append(tuple(p))
        accessor=doc['accessors'][primitive['indices']]
        view=doc['bufferViews'][accessor['bufferView']]
        fmt={5123:'H',5125:'I'}[accessor['componentType']]
        indices=struct.unpack_from('<'+fmt*accessor['count'],binary,
            view.get('byteOffset',0)+accessor.get('byteOffset',0))
        result.extend(tuple(points[j] for j in indices[k:k+3]) for k in range(0,len(indices),3))
    return result


# Lateral Blender Y maps to -glTF Z, not the vertical glTF Y.
arm_lateral=-nodes[pivots['ArmB']]['translation'][2]
gun_lateral=-nodes[pivots['GunPivot']]['translation'][2]
assert arm_lateral>0 and gun_lateral<0 and arm_lateral*gun_lateral<0, \
    ('Support shoulder must be opposite firing shoulder',arm_lateral,gun_lateral)
rest_arm=triangles_for('Left_support_arm',None)
area_total=area_left=0.
for a,b,c in rest_arm:
    area=math.sqrt(dot(cross(sub(b,a),sub(c,a)),cross(sub(b,a),sub(c,a))))/2
    area_total+=area
    if -(a[2]+b[2]+c[2])/3*arm_lateral>0:area_left+=area
left_area_fraction=area_left/area_total
assert left_area_fraction>.5, ('Rest arm is predominantly on wrong side',left_area_fraction)

# GLB is Y-up: Blender lateral Y is glTF -Z. Mirror depth, reverse winding.
leg_faces = [triangles_for(name,None) for name in
             ('Left_jeans_and_sneaker','Right_jeans_and_sneaker')]
mirrored_right = [tuple((p[0],p[1],-p[2]) for p in reversed(t)) for t in leg_faces[1]]
leg_metrics=[]
for faces in (leg_faces[0],mirrored_right):
    points=[p for t in faces for p in t]
    lo=[min(p[k] for p in points) for k in range(3)]
    hi=[max(p[k] for p in points) for k in range(3)]
    # Sum oriented tetrahedra of the actual material triangle shells.
    volume=abs(sum(dot(a,cross(b,c))/6 for a,b,c in faces))
    leg_metrics.append({'min':lo,'max':hi,'dimensions':[b-a for a,b in zip(lo,hi)],
                        'volume_m3':volume})
leg_dimension_error=[abs(a-b)/max(a,b) for a,b in
    zip(leg_metrics[0]['dimensions'],leg_metrics[1]['dimensions'])]
leg_volume_error=abs(leg_metrics[0]['volume_m3']-leg_metrics[1]['volume_m3'])/max(
    m['volume_m3'] for m in leg_metrics)
assert max(leg_dimension_error)<=.02, ('Asymmetric leg dimensions',leg_metrics)
assert leg_volume_error<=.02, ('Asymmetric leg volume',leg_metrics)
for k in range(3):
    tolerance=.02*leg_metrics[0]['dimensions'][k]
    for bound in ('min','max'):
        assert abs(leg_metrics[0][bound][k]-leg_metrics[1][bound][k])<=tolerance, \
            ('Asymmetric mirrored leg bounds',leg_metrics)
assert all(abs(m['min'][1])<.002 for m in leg_metrics), 'Unequal foot heights'


def ray_distance(origin,direction,tri):
    a,b,c=tri
    e1,e2=sub(b,a),sub(c,a)
    h=cross(direction,e2);det=dot(e1,h)
    if abs(det)<1e-12: return None
    delta=sub(origin,a);u=dot(delta,h)/det
    if not 0<=u<=1: return None
    q=cross(delta,e1);v=dot(direction,q)/det
    if v<0 or u+v>1: return None
    t=dot(e2,q)/det
    return t if t>1e-8 else None


clothing=[]
for name in ('Static_body_head_details','Left_jeans_and_sneaker','Right_jeans_and_sneaker'):
    clothing.extend(triangles_for(name,('jeans_indigo','jacket_teal','jacket_rib')))
clothing=[t for t in clothing if min(p[1] for p in t)<=.72 and max(p[1] for p in t)>=.65]
leather=triangles_for('Static_body_head_details',('belt_dark_brown',))
buckle=triangles_for('Static_body_head_details',('gun_brass',))
buckle=[t for t in buckle if all(.65<=p[1]<=.72 for p in t)]
belt_samples=set(p for t in leather+buckle for p in t)
belt_samples.update(tuple(sum(p[k] for p in t)/3 for k in range(3)) for t in leather+buckle)
belt_samples.update(tuple((a[k]+b[k])/2 for k in range(3))
                    for t in leather+buckle for a,b in zip(t,t[1:]+t[:1]))
# Index waist triangles by height to avoid scanning the full mesh per sample.
waist_bands={}
for tri in clothing:
    for band in range(math.floor(min(p[1] for p in tri)/.005),
                      math.floor(max(p[1] for p in tri)/.005)+1):
        waist_bands.setdefault(band,[]).append(tri)
belt_clearances=[]
for p in belt_samples:
    origin=(-.025,p[1],0)
    delta=sub(p,origin);radius=math.sqrt(dot(delta,delta))
    direction=tuple(x/radius for x in delta)
    hits=[d for t in waist_bands.get(math.floor(p[1]/.005),[]) if min(v[1] for v in t)-1e-8<=p[1]<=max(v[1] for v in t)+1e-8
          and (d:=ray_distance(origin,direction,t)) is not None]
    assert hits, ('No underlying waist surface',p)
    belt_clearances.append(radius-max(hits))
assert min(belt_clearances)>.0005, ('Belt penetrates waist',min(belt_clearances))

support_materials=('skin_peach',)
pose_checks=[]
for angle in (-.6, 0., .6):
    foreend=triangles_for('Near_arm_and_flintlock',
                         ('gun_foreend_walnut','gun_foreend_inset'),aim_angle=angle)
    assert foreend, 'Missing foreend geometry'
    # Convex bevel-box halfspaces: inside ALL outward planes means penetration.
    planes=[]
    for a,b,c in foreend:
        normal=cross(sub(b,a),sub(c,a));length=math.sqrt(dot(normal,normal))
        if length>1e-12: planes.append((a,tuple(x/length for x in normal)))
    assert max(dot(sub(p,a),n) for t in foreend for p in t for a,n in planes)<.00001, \
        'Foreend must remain convex for halfspace penetration checks'
    skin_groups={name:triangles_for('Left_support_arm',(name,),aim_angle=angle)
                 for name in support_materials}
    assert all(skin_groups.values()), 'Missing supporting glove'
    skin=[t for group in skin_groups.values() for t in group]
    skin_samples=set(p for t in skin for p in t)
    skin_samples.update(tuple(sum(p[k] for p in t)/3 for k in range(3)) for t in skin)
    skin_samples.update(tuple((a[k]+b[k])/2 for k in range(3))
                        for t in skin for a,b in zip(t,t[1:]+t[:1]))
    separations=[max(dot(sub(p,a),n) for a,n in planes) for p in skin_samples]
    assert min(separations)>=-.0001, ('Support skin penetrates foreend',angle,min(separations))
    contact_gaps={}
    for name,group in skin_groups.items():
        points=set(p for t in group for p in t)
        gap=min(max(dot(sub(p,a),n) for a,n in planes) for p in points)
        assert gap<=.001, ('Support palm/finger does not reach foreend',angle,name,gap)
        contact_gaps[name]=gap
    pose_checks.append({'gun_godot_z_rad':angle, 'arm_godot_z_rad':angle+math.pi/2,
                        'component_contact_gaps_m':contact_gaps,
                        'min_foreend_separation_m':min(separations)})
# In rest the supporting skin must be below the shoulder, with a vertical reach.
rest_skin=triangles_for('Left_support_arm',support_materials)
rest_points=[p for t in rest_skin for p in t]
shoulder_y=nodes[pivots['ArmB']]['translation'][1]
assert max(p[1] for p in rest_points)<shoulder_y-.35, 'Rest hand does not hang down'
assert max(abs(p[0]-nodes[pivots['ArmB']]['translation'][0]) for p in rest_points)<.16, \
    'Rest hand extends forward instead of hanging'
# Spatially indexed parity rays through the actual exported closed surfaces.
# Each ray is along depth (glTF Z); triangles are indexed in the X/Y plane.
class Solid:
    def __init__(self, faces):
        self.cells={}
        self.step=.07
        for tri in faces:
            a,b,c=tri
            determinant=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
            if abs(determinant)<1e-12: continue
            record=(a,b,c,determinant)
            lo=[math.floor(min(p[k] for p in tri)/self.step) for k in (0,1)]
            hi=[math.floor(max(p[k] for p in tri)/self.step) for k in (0,1)]
            for x in range(lo[0],hi[0]+1):
                for y in range(lo[1],hi[1]+1):
                    self.cells.setdefault((x,y),[]).append(record)

    def contains(self,p):
        # Offset avoids shared edges; coalescing hits avoids duplicate surfaces.
        x,y,z=p[0]+3.1e-8,p[1]+7.3e-8,p[2]
        hits=[]
        for a,b,c,det in self.cells.get((math.floor(x/self.step),math.floor(y/self.step)),[]):
            u=((x-a[0])*(c[1]-a[1])-(c[0]-a[0])*(y-a[1]))/det
            v=((b[0]-a[0])*(y-a[1])-(x-a[0])*(b[1]-a[1]))/det
            if u>=0 and v>=0 and u+v<=1:
                distance=a[2]+u*(b[2]-a[2])+v*(c[2]-a[2])-z
                if abs(distance)<1e-5: return False  # surface tolerance 0.01 mm
                if distance>0: hits.append(round(distance,7))
        return len(set(hits))%2==1


def surface_samples(faces):
    points=set(p for tri in faces for p in tri)
    points.update(tuple(sum(p[k] for p in tri)/3 for k in range(3)) for tri in faces)
    points.update(tuple((a[k]+b[k])/2 for k in range(3))
                  for tri in faces for a,b in zip(tri,tri[1:]+tri[:1]))
    return points

# Both gloves share the body skin material. Check actual finger channels rather
# than relying on four duplicate skin materials as component identifiers.
def occupied_intervals(solid, points):
    count=0;inside=False
    for p in points:
        hit=solid.contains(p)
        if hit and not inside:count+=1
        inside=hit
    return count
firing_faces=triangles_for('Near_arm_and_flintlock',('skin_peach',),aim_angle=0)
support_faces=triangles_for('Left_support_arm',('skin_peach',),aim_angle=0)
firing_solid=Solid(firing_faces);support_solid=Solid(support_faces)
finger_channels={
 'firing':occupied_intervals(firing_solid,((.381,1.08+i*.0005,.375) for i in range(260))),
 'support':occupied_intervals(support_solid,((.45+i*.0005,1.215,.260) for i in range(380)))}
assert all(n==4 for n in finger_channels.values()), ('Four separate fingers required',finger_channels)
# The old verifier demanded skin INSIDE wood. New hands instead touch its
# outside surface. Test all sampled skin surfaces for solid penetration.
firing_samples=surface_samples(firing_faces)
for mat in ('gun_walnut','gun_foreend_walnut','gun_blue_steel','gun_brass'):
    prop=Solid(triangles_for('Near_arm_and_flintlock',(mat,),aim_angle=0))
    penetrating=[p for p in firing_samples if prop.contains(p)]
    assert not penetrating, ('Firing glove penetrates weapon',mat,len(penetrating),penetrating[:3])
wood=triangles_for('Near_arm_and_flintlock',('gun_walnut',),aim_angle=0)
grip_points=[p for t in firing_faces for p in t if .29<p[0]<.40 and 1.08<p[1]<1.22]
firing_gap=min(d for p in set(grip_points) for direction in ((-1,0,0),(1,0,0),(0,0,-1),(0,0,1))
               for t in wood if (d:=ray_distance(p,direction,t)) is not None)
assert firing_gap<=.001, ('Firing glove does not reach stock grip',firing_gap)
# Buttplate must meet the near shoulder rather than float in front of chest.
buttplate=triangles_for('Near_arm_and_flintlock',('gun_wood_detail',))
butt_points=surface_samples(buttplate)
near_sleeve=Solid(triangles_for('Near_arm_and_flintlock',('jacket_teal','jacket_rib')))
butt_contact_samples=sum(near_sleeve.contains(p) for p in butt_points)
assert butt_contact_samples>0, 'Buttplate does not seat in near shoulder'
butt_center=[sum(p[k] for p in butt_points)/len(butt_points) for k in range(3)]
gun_pivot=nodes[pivots['GunPivot']]['translation']
assert 0<butt_center[0]-gun_pivot[0]<.1, ('Stock too far forward',butt_center)
assert abs(butt_center[2]-gun_pivot[2])<.06, ('Stock on wrong shoulder',butt_center)

body_solids=[Solid(triangles_for(name,None)) for name in
             ('Static_body_head_details','Left_jeans_and_sneaker','Right_jeans_and_sneaker')]
shoulder=nodes[pivots['ArmB']]['translation']
collision_checks=[]
for angle in (None,-.6,0.,.6):
    arm=triangles_for('Left_support_arm',None,aim_angle=angle)
    samples=surface_samples(arm)
    # Only the upper shoulder seam intentionally meets the torso.
    free_samples=[p for p in samples if dot(sub(p,shoulder),sub(p,shoulder))>.145**2]
    for solid in body_solids:
        penetrating=[p for p in free_samples if solid.contains(p)]
        assert not penetrating, ('Support arm penetrates body/head/legs',angle,len(penetrating),penetrating[:3])
    skin=triangles_for('Left_support_arm',support_materials,aim_angle=angle)
    skin_points=surface_samples(skin)
    # The game hides GunPivot in unarmed rest; only aimed poses test weapon collision.
    for metal in (() if angle is None else ('gun_blue_steel','gun_brass')):
        barrel=Solid(triangles_for('Near_arm_and_flintlock',(metal,),aim_angle=angle))
        penetrating=[p for p in skin_points if barrel.contains(p)]
        assert not penetrating, ('Support hand penetrates barrel/metal',angle,metal,len(penetrating),penetrating[:3])
    collision_checks.append({'gun_godot_z_rad':angle,'arm_godot_z_rad':0 if angle is None else angle+math.pi/2,
                             'arm_body_samples':len(free_samples),'skin_metal_samples':len(skin_points),
                             'penetrations':0})
report = {'result':'PASS','triangles':triangles,'height_m':round(bounds[1][1],4),
          'foot_height_m':round(bounds[0][1],5),'bounds_gltf_y_up':bounds,
          'pivots_direct_children':list(pivots),'opaque_materials':len(doc['materials']),
          'muzzle_x_offset_m':round(muzzle_x_offset,5), 'external_textures':False,
          'toe_material_boundary_max_x_span_m':max(toe_spans),
          'jacket_hem_material_boundary_height_span_m':hem_span,
          'buttplate_shoulder_contact_samples':butt_contact_samples,
          'buttplate_center_gltf_y_up':butt_center,
          'leg_symmetry':{'tolerance':.02,'mirrored_metrics':leg_metrics,
              'relative_dimension_errors':leg_dimension_error,'relative_volume_error':leg_volume_error},
          'palm_stock_contact_verified':True,'firing_grip_contact_gap_m':firing_gap,
          'readable_finger_intervals':finger_channels, 'support_palm_foreend_contact_verified':True,
          'combined_aim_pose_checks':pose_checks,
          'rest_hand_hangs_down':True,
          'left_shoulder_blender_y_m':arm_lateral,
          'firing_shoulder_blender_y_m':gun_lateral,
          'rest_support_area_on_left_fraction':left_area_fraction,
          'collision_pose_checks':collision_checks,
          'shoulder_seam_exclusion_radius_m':.145,
          'belt_raycast_samples':len(belt_samples),
          'belt_min_surface_clearance_m':min(belt_clearances)}
print(json.dumps(report,indent=2))
args.report.write_text(json.dumps(report,indent=2)+'\n')
