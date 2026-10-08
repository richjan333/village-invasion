"""Archive a visually reviewed round in isolated metadata, preserving HEAD.

python tools/codex/archive_chars.py villager_cap 01 'villager_cap round 01: ...'
"""
import sys,subprocess,json,hashlib,shutil
from pathlib import Path
BASE=Path(__file__).resolve().parents[2];GIT=Path('/tmp/codex-villager-history/repo.git')
model,rnd,title=sys.argv[1:4];tag=f'{model}-codex-r{rnd}'
assert model in ('villager_cap','villager_m3','villager_old','villager_scarf','villager_f2','villager_f3')
assert title.startswith(f'{model} round {rnd}: ')
dest=BASE/'docs/codex_chars'/model/f'round{rnd}'
for n in ('comparison.png','contract_check.json','README.md'):assert (dest/n).exists(),n
report=json.loads((dest/'contract_check.json').read_text());assert report['result']=='PASS'
review=json.loads((dest/'review.json').read_text());assert review['reviewed'] and review['model_sha256']==hashlib.sha256((dest/f'{model}_codex_r{rnd}.glb').read_bytes()).hexdigest()
if not GIT.exists():
    GIT.parent.mkdir(parents=True,exist_ok=True)
    subprocess.run(['git','clone','--bare','--no-hardlinks',str(BASE),str(GIT)],check=True)
def git(*args):return subprocess.check_output(['git',f'--git-dir={GIT}',f'--work-tree={BASE}',*args],cwd=BASE,text=True).strip()
assert subprocess.run(['git',f'--git-dir={GIT}','show-ref','--verify','--quiet',f'refs/tags/{tag}']).returncode!=0,'existing immutable tag'
for name in ('villagers','toylib','make_milan','verify_chars','render_chars','compare_chars','archive_chars','verify_chars_regression','run_char_round','review_char_round',f'make_{model}'):
    source=BASE/f'tools/codex/{name}.py'
    if source.exists():shutil.copy2(source,dest/f'{name}_snapshot.txt')
files={str(p.relative_to(dest)):hashlib.sha256(p.read_bytes()).hexdigest() for p in dest.rglob('*') if p.is_file() and p.name!='manifest.json'}
(dest/'manifest.json').write_text(json.dumps({'tag':tag,'sha256':files},indent=2)+'\n')
paths=['AGENTS.md',f'assets/models_codex/{model}_codex.glb',f'docs/reference/{model}_target.png',
       f'docs/reference/{model}_target_prompt.txt',f'docs/codex_chars/{model}/round{rnd}',
       'docs/codex_chars/README.md','docs/codex_chars/regression']
paths += [str(p.relative_to(BASE)) for p in (BASE/'tools/codex').glob('*.py') if p.name in
    ('villagers.py','toylib.py','make_milan.py','verify_chars.py','render_chars.py','compare_chars.py','archive_chars.py','verify_chars_regression.py','run_char_round.py','review_char_round.py',f'make_{model}.py')]
paths.append('tools/codex/check_chars.gd')
paths.extend(['docs/codex_chars/overview.png','docs/codex_chars/batch_report.json'])
paths=[p for p in paths if (BASE/p).exists()]
git('read-tree','HEAD');git('add','--',*paths)
git('-c','user.name=Codex','-c','user.email=codex@local','commit','-m',title);git('tag',tag)
bundle=BASE/'docs/codex_chars'/f'{tag}.bundle';git('bundle','create',str(bundle),f'refs/tags/{tag}')
sha=git('rev-parse',tag);print(sha);print(git('bundle','verify',str(bundle)))
(dest/'archive_receipt.json').write_text(json.dumps({'tag':tag,'commit':sha,'bundle':str(bundle.relative_to(BASE)),
    'bundle_sha256':hashlib.sha256(bundle.read_bytes()).hexdigest()},indent=2)+'\n')
