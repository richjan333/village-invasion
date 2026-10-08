"""Render exported GLB with the builder's studio; supports short resumable batches.

blender -b --python tools/codex/render_kaja.py -- --round=round02 \
    --views=back,face_detail,hands_detail
Uses the archived GLB and builder for numbered rounds, otherwise current files.
"""
import ast
import sys
from pathlib import Path
import bpy

BASE = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(BASE/'tools/codex'))
ROUND = next((a.split('=',1)[1] for a in sys.argv if a.startswith('--round=')), None)
PREVIEW = BASE/'docs/codex_kaja'
if ROUND:
    PREVIEW /= ROUND
PREVIEW.mkdir(parents=True, exist_ok=True)
VIEWS = next((set(a.split('=',1)[1].split(',')) for a in sys.argv if a.startswith('--views=')),
             {'three_quarter','left_side','front','back','face_detail','hands_detail','shoes_detail','waist_detail'})
builder = PREVIEW/'builder_snapshot.txt' if ROUND else BASE/'tools/codex/make_kaja.py'
source = builder.read_text()
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
model = PREVIEW/f'hero_codex_r{ROUND.removeprefix("round")}.glb' if ROUND else None
if model is None or not model.exists():
    model = BASE/'assets/models_codex/hero_codex.glb'
bpy.ops.import_scene.gltf(filepath=str(model))
ROOT = bpy.data.objects['HeroCodex']
from toylib import box, material, aim, light
AB = bpy.data.objects['ArmB']
GP = bpy.data.objects['GunPivot']
GP.rotation_mode = 'XYZ'
AIM = float(next((a.split('=',1)[1] for a in sys.argv if a.startswith('--aim=')), '0'))
REST = '--rest' in sys.argv
if REST:
    for obj in (GP, *GP.children_recursive):
        obj.hide_render = True
AB.rotation_mode = 'XYZ'
# Reuse helpers and exact studio settings without rebuilding or exporting.
for node in ast.parse(source).body:
    if isinstance(node, (ast.Import, ast.ImportFrom)) or (isinstance(node, ast.FunctionDef)
            and node.name in {'material','finish','active','box','aim','light'}):
        exec(compile(ast.Module(body=[node], type_ignores=[]), str(builder), 'exec'), globals())
studio = source[source.index('# Studio preview,'):]
SAMPLES = int(next((a.split('=',1)[1] for a in sys.argv if a.startswith('--samples=')), '24'))
RESOLUTION = int(next((a.split('=',1)[1] for a in sys.argv if a.startswith('--resolution=')), '800'))
studio = studio.replace('scene.cycles.samples = 24', f'scene.cycles.samples = {SAMPLES}')
studio = studio.replace('scene.render.resolution_x = 800', f'scene.render.resolution_x = {RESOLUTION}')
studio = studio.replace('scene.render.resolution_y = 800', f'scene.render.resolution_y = {RESOLUTION}')
studio = studio.replace('AB.rotation_euler.y = -math.pi/2',
    'AB.rotation_euler.y = 0 if REST else -(AIM + math.pi/2)\nGP.rotation_euler.y = -AIM')
studio = studio.replace('    camera.location = position',
    "    if name not in VIEWS:\n        continue\n    camera.location = position")
# Keep the hand close-up centered on the grip even at the extreme aim angles.
studio = studio.replace('camera.location = (2,-6,2.2)\naim(camera,(.48,-.085,1.11))',
    'bpy.context.view_layer.update()\ncontact = GP.matrix_world @ Vector((.48,-.075,.02))\n'
    'camera.location = contact + Vector((1.5,-6,1.2))\naim(camera,contact)')
# Detail renders sit outside the full-body camera loop.
face = studio.index('# Detail of the face')
hands = studio.index('camera_data.ortho_scale = .68', face)
end = studio.index("print('KAJA_PREVIEWS_COMPLETE')", hands)
face_code, hands_code = studio[face:hands], studio[hands:end]
studio = studio[:face] + "if 'face_detail' in VIEWS:\n" + ''.join('    '+line+'\n' for line in face_code.splitlines())
studio += "if 'hands_detail' in VIEWS:\n" + ''.join('    '+line+'\n' for line in hands_code.splitlines())
# Angle-specific renders share studio settings but live in separate folders.
if '--rest' in sys.argv:
    PREVIEW /= 'rest'
elif any(a.startswith('--aim=') for a in sys.argv):
    PREVIEW /= f'aim_{AIM:+.1f}'
PREVIEW.mkdir(parents=True, exist_ok=True)
exec(compile(studio, str(builder), 'exec'), globals())
for view, offset in [('firing_arm_side', (0,-4,0)), ('firing_arm_top', (0,0,4))]:
    if view not in VIEWS:
        continue
    bpy.context.view_layer.update()
    target = GP.matrix_world @ Vector((.145,-.095,-.070))
    camera_data.ortho_scale = .72
    camera.location = target + Vector(offset)
    aim(camera, target)
    scene.render.filepath = str(PREVIEW/f'{view}.png')
    bpy.ops.render.render(write_still=True)
print('KAJA_PREVIEWS_COMPLETE', sorted(VIEWS), flush=True)
