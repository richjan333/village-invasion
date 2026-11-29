# A stork's nest on an old concrete electricity pole: the pole (8 m), a steel platform, a nest of sticks and a white stork standing in it
# (black flight feathers, red beak and legs). A Czech village landmark of the 1980s. Origin at the foot of the pole, the stork faces +X.
#   flatpak run org.blender.Blender -b --python $PWD/tools/make_stork.py -- [preview.png]
import bpy, bmesh, math, os, sys, random
from mathutils import Matrix, Vector, Euler

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "models", "stork_nest.glb")
PREVIEW = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else None

random.seed(5)
bpy.ops.wm.read_factory_settings(use_empty=True)


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(h):
    h = h.lstrip("#")
    return tuple(lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))


def mat(name, col, rough=0.8):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(col) + (1.0,)
    b.inputs["Roughness"].default_value = rough
    return m


CONCRETE = mat("pole_concrete", "#9a978c")
STEEL = mat("pole_steel", "#4d5257", 0.6)
STICKS = mat("nest_sticks", "#6b5236")
STICKS_D = mat("nest_sticks_dark", "#4a3a28")
WHITE = mat("stork_white", "#eeece4", 0.6)
BLACK = mat("stork_black", "#1d1d20", 0.5)
RED = mat("stork_red", "#c8402a", 0.5)


def xf(bm, verts, centre, rot, scale):
    m = Matrix.Translation(Vector(centre)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=verts)


def box(bm, c, s, rot=(0, 0, 0)):
    g = bmesh.ops.create_cube(bm, size=1.0)
    xf(bm, g["verts"], c, rot, s)


def ell(bm, c, r, rot=(0, 0, 0), seg=10, rings=6):
    g = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    xf(bm, g["verts"], c, rot, r)


def cyl(bm, a, b, r1, r2, seg=8):
    a, b = Vector(a), Vector(b)
    d = b - a
    g = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=d.length)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot, verts=g["verts"])


def make(name, build, material, smooth=False):
    bm = bmesh.new()
    build(bm)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(material)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)


TOP = 8.0


def pole(bm):
    cyl(bm, (0, 0, 0), (0, 0, TOP), 0.17, 0.11, 8)          # tapering concrete pole
    box(bm, (0, 0, TOP - 0.9), (1.4, 0.12, 0.1))             # the old cross-arm, wires long gone
    for s in (-1, 1):
        cyl(bm, (0.62 * s, 0, TOP - 0.85), (0.62 * s, 0, TOP - 0.7), 0.04, 0.035, 6)   # insulators


def platform(bm):
    box(bm, (0, 0, TOP + 0.03), (1.3, 1.3, 0.06))
    for a in (45, -45):
        r = math.radians(a)
        cyl(bm, (0, 0, TOP - 0.7), (0.55 * math.cos(r), 0.55 * math.sin(r), TOP), 0.025, 0.025, 5)


def nest(bm):
    # a low ring of sticks laid every way, thicker at the rim
    for i in range(110):
        a = random.uniform(0, math.tau)
        rr = random.uniform(0.5, 0.8)
        z = TOP + 0.1 + random.uniform(0.0, 0.42) * min(1.0, (rr - 0.35) * 2.2)      # a raised rim: a bowl, not a cake
        l = random.uniform(0.5, 0.9)
        t = a + math.pi / 2 + random.uniform(-0.6, 0.6)
        c = Vector((rr * math.cos(a), rr * math.sin(a), z))
        d = Vector((math.cos(t), math.sin(t), random.uniform(-0.15, 0.15))) * l / 2
        cyl(bm, c - d, c + d, 0.022, 0.018, 4)


def nest_core(bm):
    g = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.5, radius2=0.62, depth=0.22)
    xf(bm, g["verts"], (0, 0, TOP + 0.17), (0, 0, 0), (1, 1, 1))


SZ = TOP + 0.27      # the stork stands in the nest


def body(bm):
    ell(bm, (0.0, 0, SZ + 0.55), (0.32, 0.17, 0.17), (0, math.radians(-12), 0))      # body
    cyl(bm, (0.2, 0, SZ + 0.62), (0.32, 0, SZ + 0.98), 0.06, 0.045, 8)             # neck
    ell(bm, (0.35, 0, SZ + 1.02), (0.08, 0.06, 0.065))                              # head
    cyl(bm, (-0.3, 0, SZ + 0.52), (-0.42, 0, SZ + 0.47), 0.07, 0.02, 6)            # tail


def wings(bm):
    for s in (-1, 1):
        ell(bm, (-0.12, 0.13 * s, SZ + 0.56), (0.3, 0.05, 0.12), (0, math.radians(-14), 0), 8, 5)


def red(bm):
    cyl(bm, (0.41, 0, SZ + 1.02), (0.66, 0, SZ + 0.95), 0.025, 0.006, 6)           # long red beak
    for s in (-1, 1):
        cyl(bm, (0.02, 0.06 * s, SZ + 0.42), (0.04, 0.06 * s, SZ + 0.02), 0.018, 0.014, 5)   # legs
        box(bm, (0.08, 0.06 * s, SZ + 0.02), (0.14, 0.03, 0.02))


def eyes(bm):
    for s in (-1, 1):
        ell(bm, (0.39, 0.045 * s, SZ + 1.04), (0.012, 0.01, 0.012), (0, 0, 0), 6, 4)


make("Sloup", pole, CONCRETE)
make("Plosina", platform, STEEL)
make("Hnizdo_jadro", nest_core, STICKS_D)
make("Hnizdo", nest, STICKS)
make("Cap_telo", body, WHITE, smooth=True)
make("Cap_kridla", wings, BLACK, smooth=True)
make("Cap_zobak_nohy", red, RED)
make("Cap_oci", eyes, BLACK)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
print("exported", OUT)

if PREVIEW:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "CYCLES"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 700
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.7, 0.78, 0.85, 1)
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(30))
    sun.data.energy = 3.0
    bpy.context.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.location = (2.6, -3.2, TOP + 1.6)
    cam.rotation_euler = (math.radians(78), 0, math.radians(38))
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("preview", PREVIEW)
