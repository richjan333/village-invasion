"""Fast independent GLB round-trip preview: blender -b --python this_file."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

base = Path(__file__).resolve().parents[2]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=str(base/'assets/models_codex/hero_codex.glb'))
arm = bpy.data.objects['ArmB']
# The importer uses quaternion rotation mode; switch before assigning Euler aim.
arm.rotation_mode = 'XYZ'
arm.rotation_euler.y = -math.pi/2
scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.render.resolution_x = scene.render.resolution_y = 1000
shade = scene.display.shading
shade.light = 'STUDIO'
shade.color_type = 'MATERIAL'
shade.show_shadows = True
shade.show_cavity = True
shade.cavity_type = 'BOTH'
shade.curvature_ridge_factor = 1.1
shade.curvature_valley_factor = .7
shade.show_specular_highlight = True
shade.background_type = 'WORLD'
scene.world.color = (.32,.32,.32)
bpy.ops.object.camera_add(location=(3,-6,2.7))
camera = bpy.context.object
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 2.22
camera.rotation_euler = (Vector((.31,0,.83))-camera.location).to_track_quat('-Z','Y').to_euler()
scene.camera = camera
scene.render.filepath = str(base/'docs/codex_kaja/workbench.png')
bpy.ops.render.render(write_still=True)
