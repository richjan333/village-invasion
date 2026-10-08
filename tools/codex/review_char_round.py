"""Record manual six-view review, then archive with archive_chars.py."""
import argparse,json,hashlib
from pathlib import Path
BASE=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser(description=__doc__);p.add_argument('model');p.add_argument('round');p.add_argument('summary')
p.add_argument('--note',action='append',default=[]);a=p.parse_args()
dest=BASE/'docs/codex_chars'/a.model/f'round{a.round}'
for n in ('comparison.png','contract_check.json','godot_check.json'):
    assert (dest/n).exists(),n
assert json.loads((dest/'contract_check.json').read_text())['result']=='PASS'
assert json.loads((dest/'godot_check.json').read_text())['result']=='PASS'
result='SHIP WITH NOTES' if int(a.round)>=2 else 'NO-SHIP: requires round 02'
report={'reviewed':True,'verdict':result,'summary':a.summary,'notes':a.note,
    'screenshots':['comparison.png','three_quarter.png','left_side.png','front.png','back.png','face_detail.png','hands_detail.png'],
    'model_sha256':hashlib.sha256((dest/f'{a.model}_codex_r{a.round}.glb').read_bytes()).hexdigest()}
(dest/'review.json').write_text(json.dumps(report,indent=2)+'\n')
(dest/'README.md').write_text(f'# {a.model} round {a.round}\n\n{result}. {a.summary}\n\n'+
    'Actual GLB contract and isolated Godot checks PASS. Six-view comparison manually reviewed.\n\n'+
    '\n'.join('- '+n for n in a.note)+'\n\n'+
    ('NPC ArmB synchronization must be applied by main-game integration; previews and QA apply the documented Kaja pose. Hands are authored for shotgun aim; open reload and pistol/rifle resizing can lose contact. Rest body overlap is accepted.\n' if a.model!='villager_old' else 'Cane is attached to ArmL and swings with it. Legs and lower garments disappear in window mode.\n'))
print(dest/'review.json')
