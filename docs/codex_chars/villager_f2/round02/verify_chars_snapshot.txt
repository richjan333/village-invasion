"""Actual GLB contract and posed hand/weapon contacts; standard library only.

python tools/codex/verify_chars.py [--model=PATH] [--report=PATH]
"""
import argparse,json,math,copy
from pathlib import Path
from toylib import GLB,mirrored_surface_error,dot,sub
BASE=Path(__file__).resolve().parents[2]
MODELS=('villager_cap','villager_m3','villager_old','villager_scarf','villager_f2','villager_f3')

def point_triangle(p,tri):
    # Closest point on triangle (including edges), Ericson region tests.
    a,b,c=tri;ab=sub(b,a);ac=sub(c,a);ap=sub(p,a)
    d1=dot(ab,ap);d2=dot(ac,ap)
    if d1<=0 and d2<=0:return math.dist(p,a)
    bp=sub(p,b);d3=dot(ab,bp);d4=dot(ac,bp)
    if d3>=0 and d4<=d3:return math.dist(p,b)
    vc=d1*d4-d3*d2
    if vc<=0 and d1>=0 and d3<=0:
        t=d1/(d1-d3);return math.dist(p,tuple(a[i]+t*ab[i] for i in range(3)))
    cp=sub(p,c);d5=dot(ab,cp);d6=dot(ac,cp)
    if d6>=0 and d5<=d6:return math.dist(p,c)
    vb=d5*d2-d1*d6
    if vb<=0 and d2>=0 and d6<=0:
        t=d2/(d2-d6);return math.dist(p,tuple(a[i]+t*ac[i] for i in range(3)))
    va=d3*d6-d5*d4
    if va<=0 and d4-d3>=0 and d5-d6>=0:
        t=(d4-d3)/((d4-d3)+(d5-d6));return math.dist(p,tuple(b[i]+t*(c[i]-b[i]) for i in range(3)))
    total=va+vb+vc
    if abs(total)<1e-20:return min(math.dist(p,x) for x in tri)
    v=vb/total;w=vc/total
    return math.dist(p,tuple(a[i]+ab[i]*v+ac[i]*w for i in range(3)))

def descendants(g,i):
    out={i}
    for c in g.nodes[i].get('children',[]):out.update(descendants(g,c))
    return out

def contacts(g,angle):
    posed=copy.deepcopy(g)
    for name,a in (('GunPivot',angle),('ArmB',angle+math.pi/2)):
        posed.nodes[posed.index(name)]['rotation']=[0,0,math.sin(a/2),math.cos(a/2)]
    posed._faces_cache={}
    gp=posed.index('GunPivot');pivot=posed.world((0,0,0),gp)
    # Distances on actual surfaces, restricting to grip sections before rotating.
    result={}
    neutral=copy.deepcopy(g)
    neutral.nodes[neutral.index('ArmB')]['rotation']=[0,0,math.sin(math.pi/4),math.cos(math.pi/4)]
    neutral._faces_cache={}
    for hand,weapon,lo,hi in (('Firing_arm_and_hand','stock',.27,.50),
                              ('Support_arm_and_hand','barrel',.58,.84)):
        skin='skin_vinyl'
        points=set(v for t in posed.faces(hand,[skin]) for v in t)
        # Mesh triangles are fixed order; filter grip by neutral local X.
        nf=neutral.faces(weapon);pf=posed.faces(weapon)
        x0=neutral.world((0,0,0),neutral.index('GunPivot'))[0]
        faces=[t for t,n in zip(pf,nf) if lo<=sum(v[0] for v in n)/3-x0<=hi]
        assert faces,(weapon,'missing grip geometry')
        # Sample vertices throughout the hand; actual triangle distance.
        ordered=sorted(points);points=ordered[::max(1,len(ordered)//180)]
        distance=min(point_triangle(p,t) for p in points for t in faces)
        assert distance<.025,(hand,'does not reach '+weapon,angle,distance)
        result[hand]={'surface_gap_m':distance,'hand_samples':len(points),'weapon_triangles':len(faces)}
    return result

def verify(path):
    model=next((m for m in MODELS if path.name.startswith(m)),None);assert model,path
    armed=model!='villager_old';g=GLB(path);d=g.doc;root=g.index(model+'Codex')
    assert d['scenes'][d.get('scene',0)]['nodes']==[root],'single root'
    names=('LegL','LegR','GunPivot','ArmB') if armed else ('LegL','LegR','ArmL','ArmR')
    pivots={n:g.index(n) for n in names}
    for n,i in pivots.items():
        assert g.parents[i]==root and 'mesh' not in g.nodes[i] and g.nodes[i].get('children'),n
        assert g.nodes[i].get('rotation',[0,0,0,1])==[0,0,0,1],n
        assert g.nodes[i].get('scale',[1,1,1])==[1,1,1],n
    assert not any(d.get(k) for k in ('images','textures','skins','animations','cameras'))
    assert all('uri' not in b for b in d['buffers'])
    assert all(m.get('alphaMode','OPAQUE')=='OPAQUE' and m.get('pbrMetallicRoughness',{}).get('baseColorFactor',[0,0,0,0])[3]==1 for m in d['materials'])
    tris=sum(d['accessors'][p['indices']]['count']//3 for m in d['meshes'] for p in m['primitives'])
    assert tris<=40000,tris
    bounds=g.bounds();height=bounds[1][1]-bounds[0][1]
    assert 1.549<height<1.751,height
    assert abs(bounds[0][1])<.001,bounds
    symmetry={'legs':mirrored_surface_error(g.faces('Left_leg'),g.faces('Right_leg'))}
    calf=g.faces('Left_leg',['pants_vinyl','skin_vinyl'])
    shoe=g.faces('Left_leg',['shoe_vinyl'])
    assert calf and shoe,'missing calf or footwear'
    ankle_gap=min(v[1] for t in calf for v in t)-max(v[1] for t in shoe for v in t)
    assert ankle_gap<.005,('disconnected ankle above footwear',ankle_gap)
    for n in ('Lower_dress','Lower_apron'):
        if any(v['name']==n+'_L' for v in g.nodes):symmetry[n]=mirrored_surface_error(g.faces(n+'_L'),g.faces(n+'_R'))
    l=g.nodes[pivots['LegL']]['translation'];r=g.nodes[pivots['LegR']]['translation']
    assert l[2]>0>r[2] and max(abs(l[k]-r[k]) for k in (0,1))<1e-7 and abs(l[2]+r[2])<1e-7
    head=g.bounds('Head');assert head[1][1]-head[0][1]>.32,'missing / undersized head'
    assert g.bounds('Nose')[1][0]>head[1][0],'+X face'
    assert all(any(v['name'].startswith(n) and 'mesh' in v for v in g.nodes) for n in ('Eye_white','Eye_iris','Eye_pupil','Mouth'))
    assert not any('skull' in n['name'].lower() for n in g.nodes),'unrequested skull accessory'
    # Lower garments disappear completely when legs are hidden in window mode.
    legs=descendants(g,pivots['LegL'])|descendants(g,pivots['LegR'])
    arms=set().union(*(descendants(g,i) for n,i in pivots.items() if n not in ('LegL','LegR')))
    hip=l[1];window=[]
    for i,n in enumerate(g.nodes):
        if 'mesh' not in n:continue
        if n['name'].startswith(('Left_leg','Right_leg','Lower_')):assert i in legs,n['name']
        if i not in legs and i not in arms:
            assert g.bounds(n['name'])[0][1]>=hip-.032,(n['name'],'static lower half visible in window')
        if i in legs:window.append(n['name'])
    contact={}
    if armed:
        gp=pivots['GunPivot'];ab=pivots['ArmB'];a=g.nodes[gp]['translation'];b=g.nodes[ab]['translation']
        assert a[2]>0>b[2] and abs(a[0]-b[0])<1e-7 and abs(a[1]-b[1])<1e-7
        for n,x in (('stock',.45),('barrel',.95)):
            i=g.index(n);assert g.parents[i]==gp and 'mesh' in g.nodes[i],n
            assert abs(g.nodes[i].get('translation',[0,0,0])[0]-x)<1e-7,(n,'runtime origin')
        assert abs(g.bounds('barrel')[1][0]-a[0]-1.3)<.002,'muzzle +X'
        for angle in (-1.15,-.6,0,.95,1.3):contact[str(angle)]=contacts(g,angle)
        # Actual NPC shotgun mutation is identity: reparent at .62, local X=.33.
        assert abs(.62+.33-g.nodes[g.index('barrel')]['translation'][0])<1e-7
    else:
        assert not any(n['name']=='GunPivot' for n in g.nodes)
        symmetry['arms']=mirrored_surface_error(g.faces('Left_arm_and_hand'),g.faces('Right_arm_and_hand'))
    return {'result':'PASS','model':model,'armed':armed,'height_m':height,'triangles':tris,
        'feet_y_up_m':bounds[0][1],'ankle_vertical_gap_m':ankle_gap,'bounds':bounds,'symmetry_error_m':symmetry,
        'pivots':{n:g.nodes[i]['translation'] for n,i in pivots.items()},
        'posed_contacts':contact,'window_hidden_meshes':window,'opaque_materials':len(d['materials']),
        'limitations':['NPC currently does not animate ArmB; integration must apply GP angle + pi/2.',
                        'Rest arm/body intersections accepted by user; reload hands do not track opening foreend.'] if armed else []}

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--model',type=Path);p.add_argument('--report',type=Path)
    a=p.parse_args();paths=[a.model] if a.model else [BASE/'assets/models_codex'/f'{m}_codex.glb' for m in MODELS]
    results=[verify(path) for path in paths]
    output=json.dumps(results[0] if a.model else results,indent=2)+'\n'
    if a.report:a.report.parent.mkdir(parents=True,exist_ok=True);a.report.write_text(output)
    print(output)
