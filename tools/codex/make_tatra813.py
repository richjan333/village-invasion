"""Build the stylized Tatra 813 tanker. Blender +X forward, +Z up."""
import math, os, sys
from pathlib import Path
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
BASE = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(BASE / 'tools/codex'))
import toylib as toy

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
green = toy.material('army_green', '4d5a3a')
cream = toy.material('tank_cream', 'd9d4bf')
dark = toy.material('rubber_and_frame', '252b27')
metal = toy.material('steel', '8d9387', .5, .22)
glass = toy.material('blue_grey_glass', '78949b', .35)
lamp = toy.material('headlights', 'f6e6b3', .38)
red = toy.material('tail_lights', 'a64b3f')

def box(name, pos, size, mat, bevel=.05):
    return toy.box(name, pos, size, mat, bevel=bevel)

def cylinder(name, pos, radius, depth, mat, axis='Z', vertices=32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=pos)
    o = bpy.context.object
    o.rotation_euler = {'X': (0, math.pi/2, 0), 'Y': (math.pi/2, 0, 0), 'Z': (0, 0, 0)}[axis]
    toy.finish(o, name, mat)
    bevel = o.modifiers.new('rounded_rims', 'BEVEL')
    bevel.width = .035
    bevel.segments = 3
    toy.active(o)
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    return o

def rod(name, a, b, radius, mat):
    a, b = Vector(a), Vector(b)
    o = cylinder(name, (a+b)/2, radius, (b-a).length, mat)
    o.rotation_euler = (b-a).to_track_quat('Z', 'Y').to_euler()
    return o

# Long chassis and four paired axles.
box('chassis', (0, 0, .79), (8.65, 1.6, .28), dark)
for x in (-2.8, -1.55, 1.55, 2.8):
    cylinder('axle', (x, 0, .56), .11, 2.1, metal, 'Y', 16)
    for y in (-1.02, 1.02):
        cylinder('tyre', (x, y, .55), .55, .40, dark, 'Y')
        cylinder('hub', (x, y + (-.21 if y < 0 else .21), .55), .24, .045, metal, 'Y')
# Flat-fronted cab, split glazing and grille.
box('cab', (3.12, 0, 1.84), (2.35, 2.15, 2.06), green, .13)
box('cab_roof', (3.08, 0, 2.91), (2.42, 2.2, .16), green, .07)
for y in (-.53, .53):
    box('windscreen', (4.303, y, 2.42), (.035, .96, .66), glass, .025)
for y in (-1.083, 1.083):
    box('side_window', (3.05, y, 2.38), (1.4, .035, .60), glass, .025)
    box('door_handle', (2.95, y * 1.02, 1.91), (.30, .035, .045), metal, .015)
    rod('mirror_arm', (3.9, y, 2.43), (4.0, y*1.12, 2.43), .035, metal)
    box('mirror', (4.0, y*1.12, 2.44), (.11, .12, .32), dark, .035)
box('grille', (4.312, 0, 1.55), (.04, 1.15, .40), dark, .025)
for z in (1.43, 1.54, 1.65):
    box('grille_bar', (4.34, 0, z), (.035, 1.03, .025), metal, .01)
for y in (-.79, .79):
    cylinder('headlight_rim', (4.32, y, 1.48), .26, .07, metal, 'X')
    cylinder('headlight', (4.365, y, 1.48), .205, .035, lamp, 'X')
box('front_bumper', (4.46, 0, .91), (.22, 2.26, .24), dark)
# Tank along X, cradled behind the cab.
for x in (-3.25, -.1):
    box('tank_cradle', (x, 0, 1.14), (.32, 1.85, .45), green)
cylinder('tank', (-1.28, 0, 1.89), .99, 5.65, cream, 'X', 48)
for x in (-3.7, 1.14):
    cylinder('tank_band', (x, 0, 1.89), 1.005, .10, metal, 'X', 48)
cylinder('hatch_base', (-1.6, 0, 2.89), .34, .10, green)
cylinder('hatch', (-1.6, 0, 2.97), .26, .08, metal)
box('rear_bumper', (-4.37, 0, .78), (.25, 2.2, .20), dark)
for y in (-.8, .8):
    box('rear_light', (-4.51, y, 1.02), (.05, .24, .16), red, .02)
# Ladder and hose are mounted on the rear face, within the overall envelope.
for y in (.38, .91):
    rod('ladder_rail', (-4.20, y, .84), (-4.20, y, 2.65), .035, metal)
for z in (1.0, 1.30, 1.60, 1.90, 2.20, 2.50):
    rod('ladder_rung', (-4.22, .38, z), (-4.22, .91, z), .025, metal)
# Loop made of connected, rounded hose segments.
pts = [(-4.22, -.25, 2.4), (-4.25, -.65, 2.35), (-4.26, -.88, 2.05),
       (-4.26, -.88, 1.55), (-4.26, -.65, 1.32), (-4.26, -.35, 1.5), (-4.26, -.35, 1.9)]
for a, b in zip(pts, pts[1:]):
    rod('rear_hose', a, b, .055, dark)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(BASE / 'assets/tripo/story/tatra813_tanker.glb'), export_format='GLB', export_yup=True, export_apply=True)
print('Tatra export complete', flush=True)
sys.stdout.flush()
sys.stderr.flush()
os._exit(0)
