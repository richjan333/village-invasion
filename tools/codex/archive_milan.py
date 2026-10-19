"""Commit a reviewed Milan round in isolated Git metadata and create its bundle.

python tools/codex/archive_milan.py 01 'Milan round 01: ...'
The workspace's Git metadata and main worktree are read-only and untouched.
"""
import sys,subprocess,json,hashlib
from pathlib import Path
BASE=Path(__file__).resolve().parents[2]
GIT=Path('/tmp/milan-history-v2/repo.git')
rnd,title=sys.argv[1:3];tag=f'milan-codex-r{rnd}';dest=BASE/'docs/codex_milan'/f'round{rnd}'
assert title.startswith(f'Milan round {rnd}: ')
if not GIT.exists():
 GIT.parent.mkdir(parents=True,exist_ok=True)
 subprocess.run(['git','clone','--bare','--no-hardlinks',str(BASE),str(GIT)],check=True)
def git(*args):
 return subprocess.check_output(['git',f'--git-dir={GIT}',f'--work-tree={BASE}',*args],text=True,cwd=BASE).strip()
# Exact snapshots for standalone reproducibility; refs live only in /tmp.
for name in ('make_milan','toylib','verify_milan','render_milan','compare_milan'):
 (dest/f'{name}_snapshot.txt').write_bytes((BASE/f'tools/codex/{name}.py').read_bytes())
files={str(p.relative_to(dest)):hashlib.sha256(p.read_bytes()).hexdigest() for p in dest.rglob('*') if p.is_file() and p.name!='manifest.json'}
(dest/'manifest.json').write_text(json.dumps({'tag':tag,'sha256':files},indent=2)+'\n')
paths=['AGENTS.md','tools/codex/toylib.py','tools/codex/make_kaja.py','tools/codex/verify_kaja.py','tools/codex/render_kaja.py',
 'tools/codex/verify_kaja_regression.py','tools/codex/make_milan.py','tools/codex/verify_milan.py',
 'tools/codex/render_milan.py','tools/codex/compare_milan.py','tools/codex/archive_milan.py','tools/codex/audit_milan.py',
 'assets/models_codex/hero_codex.glb','assets/models_codex/milan_codex.glb','docs/reference/milan_target.png',
 'docs/reference/milan_target_prompt.txt','docs/codex_milan/kaja_regression',f'docs/codex_milan/round{rnd}']
if (BASE/'docs/codex_milan/README.md').exists():paths.append('docs/codex_milan/README.md')
git('read-tree','HEAD')
git('add','--',*paths)
git('-c','user.name=Codex','-c','user.email=codex@local','commit','-m',title)
git('tag',tag)
bundle=BASE/'docs/codex_milan'/f'{tag}.bundle'
git('bundle','create',str(bundle),f'refs/tags/{tag}')
print(git('rev-parse',tag));print(git('bundle','verify',str(bundle)))
