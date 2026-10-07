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


# Regression for the palm/stock depth gap, using the actual exported triangles.
# This point is inside both the rear palm and pistol grip when they contact.
def material_hits(node_name, contact_point, names, aiming=False):
    direction=(1,.173,.071)
    hits={name:0 for name in names}
    node_index=next(i for i,n in enumerate(nodes) if n['name']==node_name)
    for primitive in doc['meshes'][nodes[node_index]['mesh']]['primitives']:
        name=doc['materials'][primitive['material']]['name']
        if name not in hits:
            continue
        points=[]
        for p in positions(primitive):
            k=node_index
            while True:
                node = nodes[k]
                if aiming and k == pivots['ArmB']:
                    node = dict(node, rotation=[0,0,math.sin(.5),math.cos(.5)])
                p=transformed(p,node)
                if k not in parents:
                    break
                k=parents[k]
            points.append(p)
        accessor=doc['accessors'][primitive['indices']]
        view=doc['bufferViews'][accessor['bufferView']]
        fmt={5123:'H',5125:'I'}[accessor['componentType']]
        off=view.get('byteOffset',0)+accessor.get('byteOffset',0)
        indices=struct.unpack_from('<'+fmt*accessor['count'],binary,off)
        for k in range(0,len(indices),3):
            a,b,c=(points[i] for i in indices[k:k+3])
            e1,e2=sub(b,a),sub(c,a)
            h=cross(direction,e2)
            determinant=dot(e1,h)
            if abs(determinant)<1e-10:
                continue
            inv=1/determinant
            s=sub(contact_point,a)
            u=inv*dot(s,h)
            q=cross(s,e1)
            v=inv*dot(direction,q)
            t=inv*dot(e2,q)
            if 0<=u<=1 and 0<=v and u+v<=1 and t>1e-8:
                hits[name]+=1
    return hits


# Raised by the same 60 mm as the prop and right hand in the generator.
hits=material_hits('Near_arm_and_flintlock',(.346,1.159,.089),('skin_peach','gun_walnut'))
assert all(count%2==1 for count in hits.values()), f'Palm not seated on grip: {hits}'
# Geometry checks use actual GLB triangles at Godot Z=+1.0 rad.
def triangles_for(node_name, materials, aiming=False):
    ni=next(i for i,n in enumerate(nodes) if n['name']==node_name)
    result=[]
    for primitive in doc['meshes'][nodes[ni]['mesh']]['primitives']:
        if doc['materials'][primitive['material']]['name'] not in materials:
            continue
        points=[]
        for p in positions(primitive):
            k=ni
            while True:
                node=nodes[k]
                if aiming and k==pivots['ArmB']:
                    node=dict(node,rotation=[0,0,math.sin(.5),math.cos(.5)])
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
belt_clearances=[]
for p in belt_samples:
    origin=(-.025,p[1],0)
    delta=sub(p,origin);radius=math.sqrt(dot(delta,delta))
    direction=tuple(x/radius for x in delta)
    hits=[d for t in clothing if min(v[1] for v in t)-1e-8<=p[1]<=max(v[1] for v in t)+1e-8
          and (d:=ray_distance(origin,direction,t)) is not None]
    assert hits, ('No underlying waist surface',p)
    belt_clearances.append(radius-max(hits))
assert min(belt_clearances)>.0005, ('Belt penetrates waist',min(belt_clearances))

foreend=triangles_for('Near_arm_and_flintlock',('gun_foreend_walnut','gun_foreend_inset'))
assert foreend, 'Missing foreend geometry'
# Convex bevel-box halfspaces: a point inside ALL outward planes penetrates.
planes=[]
for a,b,c in foreend:
    normal=cross(sub(b,a),sub(c,a));length=math.sqrt(dot(normal,normal))
    if length>1e-12: planes.append((a,tuple(x/length for x in normal)))
assert max(dot(sub(p,a),n) for t in foreend for p in t for a,n in planes)<.00001, \
    'Foreend must remain convex for halfspace penetration checks'
support_materials=('skin_peach','support_index_peach','support_middle_peach',
                   'support_ring_peach','support_little_peach')
skin_groups={name:triangles_for('Far_support_arm',(name,),aiming=True) for name in support_materials}
assert all(skin_groups.values()), 'Missing supporting palm or one of four fingers'
skin=[t for group in skin_groups.values() for t in group]
skin_samples=set(p for t in skin for p in t)
skin_samples.update(tuple(sum(p[k] for p in t)/3 for k in range(3)) for t in skin)
separations=[max(dot(sub(p,a),n) for a,n in planes) for p in skin_samples]
assert min(separations)>=-.0001, ('Support skin penetrates foreend',min(separations))
contact_gaps={}
for name,group in skin_groups.items():
    points=set(p for t in group for p in t)
    gap=min(max(dot(sub(p,a),n) for a,n in planes) for p in points)
    assert gap<=.001, ('Support palm/finger does not reach foreend at Z=1.0',name,gap)
    contact_gaps[name]=gap
report = {'result':'PASS','triangles':triangles,'height_m':round(bounds[1][1],4),
          'foot_height_m':round(bounds[0][1],5),'bounds_gltf_y_up':bounds,
          'pivots_direct_children':list(pivots),'opaque_materials':len(doc['materials']),
          'muzzle_x_offset_m':round(muzzle_x_offset,5), 'external_textures':False,
          'toe_material_boundary_max_x_span_m':max(toe_spans),
          'jacket_hem_material_boundary_height_span_m':hem_span,
          'palm_stock_contact_verified':True, 'support_palm_foreend_contact_verified':True,
          'support_aim_godot_z_rad':1.0, 'support_skin_groups':len(skin_groups),
          'support_component_contact_gaps_m':contact_gaps,
          'support_min_foreend_separation_m':min(separations),
          'belt_raycast_samples':len(belt_samples),
          'belt_min_surface_clearance_m':min(belt_clearances)}
print(json.dumps(report,indent=2))
args.report.write_text(json.dumps(report,indent=2)+'\n')
