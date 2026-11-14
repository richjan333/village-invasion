#!/usr/bin/env python3
"""Check the real tile scripts in a small Godot project, without game imports.

One timed Godot process at a time. Also compile the batch fragment algorithm
with glslangValidator; this does not replace a GPU check inside the game.
"""
import re
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def main():
    project = Path(tempfile.mkdtemp(prefix='codex-art-check-'))
    (project / 'project.godot').write_text('config_version=5\n[application]\nconfig/name="Tile checks"\n')
    for folder in ['scripts/visual', 'assets/textures/world']:
        (project / folder).mkdir(parents=True)
    for name in ['tile_tex.gd', 'tile_classify.gd', 'tile_array.gd', 'visual_style.gd']:
        shutil.copyfile(ROOT / 'scripts/visual' / name, project / 'scripts/visual' / name)
    for path in (ROOT / 'assets/textures/world').glob('*.png'):
        shutil.copyfile(path, project / 'assets/textures/world' / path.name)
    shutil.copyfile(ROOT / 'tools/check_codex_art_tiles.gd', project / 'check.gd')
    shutil.copytree(ROOT / 'shaders', project / 'shaders')
    environment = os.environ.copy()
    environment['XDG_CONFIG_HOME'] = str(project / 'config')
    environment['XDG_DATA_HOME'] = str(project / 'data')
    subprocess.run(['timeout', '60', 'godot', '--headless', '--path', str(project), '--editor', '--quit'], check=True, env=environment)
    for flags in [[], ['--no-tile-blocks'], ['--no-tiles']]:
        subprocess.run(['timeout', '30', 'godot', '--headless', '--path', str(project),
                        '--script', 'res://check.gd', '--', *flags], check=True, env=environment)
    source = (ROOT / 'shaders/visual/batch_detail.gdshader').read_text()
    # Validate the fragment code and palette math as GLSL. Wind/vertex code is unchanged.
    source = re.sub(r'^shader_type.*$|^render_mode.*$|^#include.*$', '', source, flags=re.M)
    source = re.sub(r' : source_color[^;]*;', ';', source)
    source = re.sub(r'void vertex\(\) \{.*?\n\}', '', source, flags=re.S)
    source = source.replace('varying ', 'in ')
    source = '#version 330\nin vec4 COLOR;\nout vec4 result;\nvec3 ALBEDO, EMISSION;\nfloat ROUGHNESS;\n' + source
    source += '\nvoid main() { fragment(); result = vec4(ALBEDO, 1.0); }\n'
    shader = project / 'batch.frag'
    shader.write_text(source)
    subprocess.run(['glslangValidator', '-S', 'frag', str(shader)], check=True)
    print('GLSL fragment check PASS; isolated artifacts:', project)


if __name__ == '__main__':
    main()
