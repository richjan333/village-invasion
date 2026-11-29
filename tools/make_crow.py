# Low-poly crow standing on the ground (fields, verges): glossy blue-black body, grey beak and legs. About 0.45 m beak to tail, 0.33 m tall.
# Faces +X (Godot: the prop's yaw turns it). Replaces the three-box crows of detail_pass.gd (C1 playtest: they read as black cubes).
#   flatpak run org.blender.Blender -b --python tools/make_crow.py -- [preview.png]
import bpy, bmesh, math, os, sys
from mathutils import Matrix, Vector, Euler

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "models", "crow.glb")
PREVIEW = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else None

bpy.ops.wm.read_factory_settings(use_empty=True)


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(h):
    h = h.lstrip("#")
    return tuple(lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))


def mat_solid(name, col, rough=0.5):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(col) + (1.0,)
    b.inputs["Roughness"].default_value = rough
    return m


BLACK = mat_solid("crow_black", "#1c1e26", 0.42)
SHEEN = mat_solid("crow_wing", "#262a38", 0.35)      # wings a touch bluer: the glossy plumage
BEAK = mat_solid("crow_beak", "#3a3b40", 0.6)
EYE = mat_solid("crow_eye", "#6e6a5e", 0.25)


def ellipsoid(bm, centre, radii, rot=(0, 0, 0), seg=10, rings=6):
    geom = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    verts = geom["verts"]
    m = Matrix.Translation(Vector(centre)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((radii[0], radii[1], radii[2], 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=verts)


def cone(bm, base, tip, r, seg=6):
    d = Vector(tip) - Vector(base)
    geom = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=0.0, depth=d.length)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    m = Matrix.Translation((Vector(base) + Vector(tip)) / 2) @ rot
    bmesh.ops.transform(bm, matrix=m, verts=geom["verts"])


def box(bm, centre, size, rot=(0, 0, 0)):
    geom = bmesh.ops.create_cube(bm, size=1.0)
    m = Matrix.Translation(Vector(centre)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=geom["verts"])


def make(name, build, mat, smooth=False):
    bm = bmesh.new()
    build(bm)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def body(bm):
    ellipsoid(bm, (0.0, 0, 0.175), (0.15, 0.085, 0.095), (0, math.radians(-14), 0))      # chest up, back sloping to the tail
    ellipsoid(bm, (0.135, 0, 0.262), (0.062, 0.05, 0.056), (0, 0, 0), 9, 6)               # the head
    ellipsoid(bm, (0.09, 0, 0.225), (0.05, 0.055, 0.05), (0, 0, 0), 8, 5)                 # the neck between them
    box(bm, (-0.2, 0, 0.13), (0.15, 0.075, 0.016), (0, math.radians(22), 0))             # the tail, fanned a little
    box(bm, (-0.255, 0, 0.11), (0.05, 0.09, 0.014), (0, math.radians(22), 0))


def wings(bm):
    for s in (-1, 1):
        ellipsoid(bm, (-0.03, 0.078 * s, 0.185), (0.15, 0.022, 0.065), (math.radians(-8 * s), math.radians(-18), 0), 8, 5)
        cone(bm, (-0.12, 0.07 * s, 0.155), (-0.235, 0.05 * s, 0.12), 0.03, 5)           # the primaries crossing over the tail


def beak(bm):
    cone(bm, (0.185, 0, 0.262), (0.27, 0, 0.247), 0.024, 6)


def legs(bm):
    for s in (-1, 1):
        box(bm, (0.03, 0.03 * s, 0.05), (0.014, 0.014, 0.11), (0, math.radians(8), 0))
        for a in (-25, 0, 25):      # three toes forward, one back
            r = math.radians(a)
            box(bm, (0.065 * math.cos(r) + 0.02, 0.03 * s + 0.045 * math.sin(r), 0.004), (0.07, 0.008, 0.008), (0, 0, r))
        box(bm, (0.0, 0.03 * s, 0.004), (0.05, 0.008, 0.008))


def eyes(bm):
    for s in (-1, 1):
        ellipsoid(bm, (0.165, 0.04 * s, 0.272), (0.008, 0.007, 0.008), (0, 0, 0), 6, 4)


make("Vrana_telo", body, BLACK)
make("Vrana_kridla", wings, SHEEN)
make("Vrana_zobak", beak, BEAK)
make("Vrana_nohy", legs, BEAK)
make("Vrana_oci", eyes, EYE, smooth=True)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
print("exported", OUT)

if PREVIEW:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "CYCLES"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 600
    scene.render.image_settings.file_format = "PNG"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.78, 0.7, 1)
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
    sun.data.energy = 3.0
    bpy.context.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.location = (0.35, -0.75, 0.38)
    cam.rotation_euler = (math.radians(78), 0, math.radians(25))
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("preview", PREVIEW)
