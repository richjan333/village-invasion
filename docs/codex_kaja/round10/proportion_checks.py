"""Measure the builder's lifted Catmull-Rom sleeve centerlines against r09."""
import ast,json,math
from pathlib import Path
folder=Path(__file__).resolve().parent
base=folder.parents[2]
def measurements(path):
    tree=ast.parse(path.read_text());scope={}
    cat=next(n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name=='catmull')
    exec(compile(ast.Module(body=[cat],type_ignores=[]),str(path),'exec'),scope)
    result={}
    for n in tree.body:
        if not (isinstance(n,ast.Assign) and isinstance(n.targets[0],ast.Name) and n.targets[0].id in ('near_sleeve','far_sleeve','armed_far_sleeve') and isinstance(n.value,ast.Call) and isinstance(n.value.func,ast.Name) and n.value.func.id=='loft'):continue
        name=n.targets[0].id;ctrl=ast.literal_eval(n.value.args[1]);lengths=[]
        def lifted(p):
            return (p[0],p[1],p[2]+.06*min(1,max(0,p[0]/(.402 if name=='far_sleeve' else .265))))
        for lo,hi in ((0,2),(2,4)):
            samples=[]
            for i in range(lo,hi):
                samples.extend(lifted(scope['catmull'](ctrl[max(i-1,0)],ctrl[i],ctrl[i+1],ctrl[min(i+2,len(ctrl)-1)],k/100)) for k in range(100))
            samples.append(lifted(ctrl[hi]));lengths.append(sum(math.dist(a,b) for a,b in zip(samples,samples[1:])))
        result[name]={'upper_arc_m':lengths[0],'forearm_arc_m':lengths[1],'total_arc_m':sum(lengths),'upper_to_forearm_ratio':lengths[0]/lengths[1],'radius_profile_m':[p[3:5] for p in ctrl]}
    return result
old=measurements(folder.parent/'round09/builder_snapshot.txt');new=measurements(folder/'builder_snapshot.txt')
for arm in ('near_sleeve','far_sleeve'):
    for segment in ('upper_arc_m','forearm_arc_m'):
        assert new[arm][segment]<old[arm][segment],(arm,segment,old[arm],new[arm])
    assert .8<new[arm]['upper_to_forearm_ratio']<1.25
for arm in new:
    assert new[arm]['total_arc_m']<old[arm]['total_arc_m']
(folder/'arm_proportions.json').write_text(json.dumps({'r09':old,'r10':new},indent=2)+'\n')
print('PASS: both segments shorter for firing and support sleeves; near-equal proportions')
