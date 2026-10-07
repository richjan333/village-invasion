import ast,json,math
from pathlib import Path
p=Path(__file__).resolve().parents[3]/'tools/codex/make_kaja.py';tree=ast.parse(p.read_text());scope={}
node=next(n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name=='catmull');exec(compile(ast.Module(body=[node],type_ignores=[]),str(p),'exec'),scope)
report={}
for n in tree.body:
 if isinstance(n,ast.Assign) and isinstance(n.targets[0],ast.Name) and n.targets[0].id in ('near_sleeve','far_sleeve'):
  control=ast.literal_eval(n.value.args[1]);c=[list(p) for p,r in control];lengths=[]
  for low,high in ((0,2),(2,5)):
   samples=[]
   for i in range(low,high):samples.extend(scope['catmull'](c[max(i-1,0)],c[i],c[i+1],c[min(i+2,len(c)-1)],k/100) for k in range(100))
   samples.append(c[high]);lengths.append(sum(math.dist(a,b) for a,b in zip(samples,samples[1:])))
  report[n.targets[0].id]={'shoulder_elbow_m':lengths[0],'elbow_wrist_m':lengths[1],'ratio':lengths[0]/lengths[1],'one_sweep':True,'radii':[r for p,r in control]}
  assert .8<lengths[0]/lengths[1]<1.25,report
Path(__file__).resolve().with_name('arm_proportions.json').write_text(json.dumps(report,indent=2)+'\n');print(report)
