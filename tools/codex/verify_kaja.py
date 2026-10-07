"""Read-only GLB contract check, Python standard library only."""
import json
import math
import struct
from pathlib import Path

BASE = Path(__file__).resolve().parents[2]
data = (BASE / 'assets/models_codex/hero_codex.glb').read_bytes()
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
                    node = dict(node, rotation=[0,0,math.sin(math.pi/4),math.cos(math.pi/4)])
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
# Test the supporting palm against the underside of the foreend in the actual
# aiming pose, including Godot's ArmB rotation of +pi/2 around glTF Z.
support_point=(.520,1.197,.070)
support_skin=material_hits('Far_support_arm',support_point,('skin_peach',),aiming=True)
support_wood=material_hits('Near_arm_and_flintlock',support_point,('gun_walnut',))
assert all(count%2==1 for count in (*support_skin.values(),*support_wood.values())), (support_skin,support_wood)
report = {'result':'PASS','triangles':triangles,'height_m':round(bounds[1][1],4),
          'foot_height_m':round(bounds[0][1],5),'bounds_gltf_y_up':bounds,
          'pivots_direct_children':list(pivots),'opaque_materials':len(doc['materials']),
          'muzzle_x_offset_m':round(muzzle_x_offset,5), 'external_textures':False,
          'toe_material_boundary_max_x_span_m':max(toe_spans),
          'jacket_hem_material_boundary_height_span_m':hem_span,
          'palm_stock_contact_verified':True, 'support_palm_foreend_contact_verified':True}
print(json.dumps(report,indent=2))
(BASE/'docs/codex_kaja/contract_check.json').write_text(json.dumps(report,indent=2)+'\n')
