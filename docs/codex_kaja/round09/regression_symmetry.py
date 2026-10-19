"""Negative regression cases for verify_kaja.py using temporary mutated GLBs."""
import copy
import json
import struct
import subprocess
import tempfile
from pathlib import Path

base=Path(__file__).resolve().parents[3]
raw=(base/'assets/models_codex/hero_codex.glb').read_bytes()
length=struct.unpack_from('<I',raw,12)[0]
original=json.loads(raw[20:20+length])
binary_chunk=raw[20+length:]
for case in ('dimensions','volume'):
    doc=copy.deepcopy(original)
    leg=next(n for n in doc['nodes'] if n['name']=='Left_jeans_and_sneaker')
    if case=='dimensions':
        leg['scale']=[1.04,1,1]
    else:
        # Keep POSITION accessors and bounding boxes unchanged; remove shell faces.
        for primitive in doc['meshes'][leg['mesh']]['primitives']:
            accessor=doc['accessors'][primitive['indices']]
            accessor['count']=int(accessor['count']*.5)//3*3
    payload=json.dumps(doc,separators=(',',':')).encode()
    payload+=b' '*((-len(payload))%4)
    body=struct.pack('<II',len(payload),0x4e4f534a)+payload+binary_chunk
    with tempfile.TemporaryDirectory(prefix='kaja-symmetry-') as folder:
        model=Path(folder)/'mutated.glb'
        model.write_bytes(struct.pack('<4sII',b'glTF',2,12+len(body))+body)
        result=subprocess.run(['python',str(base/'tools/codex/verify_kaja.py'),
            '--model',str(model),'--report',str(Path(folder)/'report.json')],
            capture_output=True,text=True)
        expected=f'Asymmetric leg {case}'
        assert result.returncode and expected in result.stderr, result.stderr
        print(f'PASS: {case} mutation rejected: {expected}')
