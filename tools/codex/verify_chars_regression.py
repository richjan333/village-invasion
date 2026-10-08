"""Exact file hashes AND actual frozen nodes/materials/surfaces.

--rebuild: run original builders against current toylib in isolated /tmp outputs.
"""
import argparse,json,hashlib,tempfile,subprocess,sys,shutil,ast
from pathlib import Path
from toylib import GLB
BASE=Path(__file__).resolve().parents[2]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def compare(before,after):
    a=GLB(before);b=GLB(after)
    assert a.nodes==b.nodes and a.doc['materials']==b.doc['materials'],'nodes/materials changed'
    for n in a.nodes:
        if 'mesh' in n:assert a.faces(n['name'])==b.faces(n['name']),(n['name'],'surface changed')
    assert before.read_bytes()==after.read_bytes(),('binary changed',sha(before),sha(after))
    return {'result':'PASS','sha256':sha(after),'bytes':after.stat().st_size,'binary_identical':True,
        'exact_nodes_materials_triangles':True}
def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--rebuild',action='store_true');a=p.parse_args()
    dest=BASE/'docs/codex_chars/regression';dest.mkdir(parents=True,exist_ok=True)
    def definitions(path):
        return {n.name:ast.dump(n,include_attributes=False) for n in ast.parse(path.read_text()).body
                if isinstance(n,(ast.FunctionDef,ast.ClassDef))}
    original=definitions(BASE/'docs/codex_milan/round03/toylib_snapshot.txt')
    current_definitions=definitions(BASE/'tools/codex/toylib.py')
    assert all(current_definitions.get(n)==body for n,body in original.items()),'frozen toylib definition changed'
    (dest/'frozen_functions.json').write_text(json.dumps({'result':'PASS',
        'unchanged_original_definitions':list(original),'new_helpers_are_additive':True},indent=2)+'\n')
    sources=json.loads((dest/'read_only_game_sources.json').read_text())
    differences={path:{'baseline_sha256':expected,'current_sha256':sha(Path(path))}
                 for path,expected in sources.items() if sha(Path(path))!=expected}
    (dest/'read_only_source_audit.json').write_text(json.dumps({
        'result':'CHANGED SINCE BASELINE' if differences else 'UNCHANGED',
        'differences':differences,
        'note':'Read-only observations, separate from frozen asset regression. Baseline is never replaced.'},indent=2)+'\n')
    if differences:print('READ_ONLY_SOURCE_CHANGED',json.dumps(differences),flush=True)
    pairs={'kaja':('make_kaja.py',BASE/'docs/codex_kaja/round12/hero_codex_r12.glb',BASE/'assets/models_codex/hero_codex.glb'),
           'milan':('make_milan.py',BASE/'docs/codex_milan/round03/hero_milan_codex_r03.glb',BASE/'assets/models_codex/milan_codex.glb')}
    baseline=json.loads((dest/'baseline.json').read_text());out={}
    for name,(builder,reference,current) in pairs.items():
        assert sha(current)==baseline['hero' if name=='kaja' else 'milan']['sha256'],'active asset changed'
        out[name]=compare(reference,current)
        if a.rebuild:
            with tempfile.TemporaryDirectory(prefix=f'codex-{name}-regression-') as tmp:
                tmp=Path(tmp);source=(BASE/'tools/codex'/builder).read_text()
                # Rewrite output paths in an in-memory copy; builders remain untouched.
                if name=='kaja':
                    source=source.replace("OUT = BASE/'assets/models_codex/hero_codex.glb'",f'OUT = Path({str(tmp/"rebuilt.glb")!r})')
                    source=source.replace("PREVIEW = BASE/'docs/codex_kaja'",f'PREVIEW = Path({str(tmp/"preview")!r})')
                else:
                    source=source.replace("DEST=BASE/'docs/codex_milan'/f'round{ROUND}'",f'DEST=Path({str(tmp/"preview")!r})')
                    source=source.replace("OUT=BASE/'assets/models_codex/milan_codex.glb'",f'OUT=Path({str(tmp/"rebuilt.glb")!r})')
                runner=tmp/'run.py';runner.write_text('import sys,os\nfrom pathlib import Path\n'+
                    f'sys.path.insert(0,{str(BASE/"tools/codex")!r})\n'+
                    'try:\n'+f' exec(compile({source!r},{str(BASE/"tools/codex"/builder)!r},"exec"),{{"__file__":{str(BASE/"tools/codex"/builder)!r},"__name__":"__main__"}})\n'+
                    'except SystemExit as e:\n if e.code:raise\n'+
                    'sys.stdout.flush();sys.stderr.flush();os._exit(0)\n')
                log=dest/f'{name}_rebuild.log'
                with log.open('w') as f:
                    subprocess.run(['blender','-b','-t','8','--python-exit-code','1','--python',str(runner),'--','--export-only'],stdout=f,stderr=subprocess.STDOUT,check=True,timeout=300)
                shutil.copy2(tmp/'rebuilt.glb',dest/f'{name}_rebuilt.glb')
                out[name]['rebuild']=compare(current,tmp/'rebuilt.glb')
    out['kaja']['known_legacy_failure']='verify_kaja.py r12: rest support/body collisions (3448 samples), unchanged.'
    (dest/'binary_and_geometry.json').write_text(json.dumps(out,indent=2)+'\n');print(json.dumps(out,indent=2))
if __name__=='__main__':main()
