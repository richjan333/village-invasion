"""Sequential build/QA/render runner. Review and archive separately."""
import sys,subprocess,shutil,os
from pathlib import Path
BASE=Path(__file__).resolve().parents[2];model,rnd=sys.argv[1:3]
dest=BASE/'docs/codex_chars'/model/f'round{rnd}';dest.mkdir(parents=True,exist_ok=True)
def run(label,args,timeout=180,env=None):
    print(model,rnd,label,flush=True)
    with (dest/f'{label}.log').open('w') as log:
        subprocess.run(args,cwd=BASE,stdout=log,stderr=subprocess.STDOUT,check=True,timeout=timeout,env=env)
if '--skip-build' not in sys.argv:
    run('build',['blender','-b','-t','8','--python-exit-code','1','--python',f'tools/codex/make_{model}.py','--',f'--round={rnd}'])
run('verify',[sys.executable,'tools/codex/verify_chars.py',f'--model={dest}/{model}_codex_r{rnd}.glb',f'--report={dest}/contract_check.json'])
for label,views in [('render_a','three_quarter,left_side,front'),('render_b','back,face_detail,hands_detail')]:
    if '--resume' in sys.argv:
        views=','.join(v for v in views.split(',') if not (dest/f'{v}.png').exists())
        if not views:continue
    run(label,['blender','-b','-t','8','--python-exit-code','1','--python','tools/codex/render_chars.py','--',f'--model={model}',f'--round={rnd}',f'--views={views}','--resolution=650','--samples=16'])
project=Path('/tmp/codex-village-godot');project.mkdir(exist_ok=True)
shutil.copy2(BASE/'tools/codex/check_chars.gd',project/'check.gd')
(project/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Codex isolated character QA"\n')
env=os.environ.copy();env['XDG_DATA_HOME']=str(project/'data');env['XDG_CACHE_HOME']=str(project/'cache')
run('godot',['godot','--headless','--path',str(project),'--script','res://check.gd','--',str(dest/f'{model}_codex_r{rnd}.glb'),str(dest/'godot_check.json')],timeout=40,env=env)
shutil.copy2(BASE/'tools/codex/check_chars.gd',dest/'check_chars_snapshot.txt')
run('compare',[sys.executable,'tools/codex/compare_chars.py',model,rnd])
print('ROUND_READY_FOR_VISUAL_REVIEW',model,rnd,flush=True)
