"""Comparison sheet pieces: blender -b --python tools/render_neighbour_sheet.py -- OLD.glb NEW.glb OUTDIR NAME
Renders old 3/4 and new front / 3/4 / side / back (both models face +X)."""
import math, os, sys
import bpy
from mathutils import Vector
old, new, outdir, name = sys.argv[sys.argv.index('--') + 1:]
os.makedirs(outdir, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(path))
    objs = set(bpy.data.objects) - before
    pivot = bpy.data.objects.new('pivot', None); bpy.context.collection.objects.link(pivot)
    for o in objs:
        if o.parent is None:
            o.parent = pivot
    return [pivot]
sc = bpy.context.scene
old_roots, new_roots = load(old), load(new)
sc.world = bpy.data.worlds.new('W'); sc.world.use_nodes = True
bg = sc.world.node_tree.nodes['Background']; bg.inputs[0].default_value = (.62, .64, .70, 1); bg.inputs[1].default_value = .9
def area(loc, power, size, col):
    d = bpy.data.lights.new('L', 'AREA'); d.energy = power; d.shape = 'DISK'; d.size = size; d.color = col
    o = bpy.data.objects.new('L', d); sc.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector((0, 0, .9)) - o.location).to_track_quat('-Z', 'Y').to_euler()
area((-1, -5, 4), 700, 5, (1, .92, .82)); area((4, -3, 3), 300, 4, (.8, .88, 1)); area((-4, 3, 4), 500, 4, (1, .9, .8))
cam = bpy.data.cameras.new('C'); cam.type = 'ORTHO'; cam.ortho_scale = 2.2
co = bpy.data.objects.new('C', cam); sc.collection.objects.link(co); sc.camera = co
co.location = Vector((0, -8, 1.0)); co.rotation_euler = (math.pi / 2, 0, 0)
sc.render.engine = os.environ.get('ENGINE','CYCLES'); sc.cycles.samples = 24; sc.cycles.use_denoising = True
sc.render.resolution_x = 560; sc.render.resolution_y = 760
sc.view_settings.view_transform = 'AgX'
def show(roots, on):
    for r in roots:
        for o in [r, *r.children_recursive]:
            o.hide_render = not on
def shot(label, roots, rotz):
    show(old_roots, roots is old_roots); show(new_roots, roots is new_roots)
    for r in roots: r.rotation_euler.z = rotz
    sc.render.filepath = os.path.join(outdir, f'{name}_{label}.png')
    bpy.ops.render.render(write_still=True)
    print('rendered', label, flush=True)
shot('old_34', old_roots, math.radians(-45))
shot('new_front', new_roots, math.radians(-90))
shot('new_34', new_roots, math.radians(-45))
shot('new_side', new_roots, 0)
shot('new_back', new_roots, math.radians(90))
sys.stdout.flush(); os._exit(0)
