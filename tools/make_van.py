# A Skoda 1203-style van (the boxy Czechoslovak minibus of the 1970s-80s): rounded box body with a short sloping nose, cream paint
# with an orange waist stripe, dark glass all round, chrome bumpers, round headlamps, steel wheels. ~4.4 m long, faces +X,
# origin on the ground under the middle.
#   flatpak run org.blender.Blender -b --python $PWD/tools/make_van.py -- [preview.png]
import bpy, math, os, sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "models", "van_1203.glb")
PREVIEW = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else None

bpy.ops.wm.read_factory_settings(use_empty=True)


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(h):
    h = h.lstrip("#")
    return tuple(lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))


def mat(name, col, rough=0.5, metal=0.0, em=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(col) + (1.0,)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if em:
        b.inputs["Emission Color"].default_value = srgb(col) + (1.0,)
        b.inputs["Emission Strength"].default_value = em
    return m


CREAM = mat("van_cream", "#e6dcc0", 0.45)
ORANGE = mat("van_orange", "#d0602a", 0.45)
GLASS = mat("van_glass", "#26334f", 0.05, 0.6)
CHROME = mat("van_chrome", "#d6dae2", 0.15, 1.0)
TYRE = mat("van_tyre", "#17171a", 0.9)
RIM = mat("van_rim", "#e6dcc0", 0.4, 0.3)
HEAD = mat("van_head", "#ffe9b0", 0.1, 0.0, 1.5)
DARK = mat("van_dark", "#1c1d21", 0.8)


def cube(name, loc, size, material, bevel=0.0, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        m = o.modifiers.new("bev", "BEVEL")
        m.width = bevel
        m.segments = 3
    o.data.materials.append(material)
    return o


def cylinder(name, loc, r, depth, material, rot=(math.pi / 2, 0, 0), verts=14):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=loc, rotation=rot, vertices=verts)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(material)
    return o


L, W, H = 4.36, 1.8, 1.92
Z0 = 0.32       # floor height
# the body: a rounded box, the nose a little lower and sloped back
cube("Karoserie", (-0.15, 0, Z0 + (H - Z0) / 2), (L - 0.3, W, H - Z0), CREAM, 0.14)
cube("Cumak", (L / 2 - 0.3, 0, Z0 + 0.42), (0.6, W - 0.02, 0.84), CREAM, 0.16)
cube("Celo", (L / 2 - 0.42, 0, Z0 + 1.05), (0.5, W - 0.04, 0.9), CREAM, 0.16, (0, math.radians(-14), 0))
cube("Pruh", (0.0, 0, Z0 + 0.55), (L - 0.05, W + 0.02, 0.16), ORANGE, 0.02)
# glass: windscreen, side windows in a band, rear window
cube("Celni_sklo", (L / 2 - 0.13, 0, Z0 + 1.15), (0.06, W - 0.22, 0.6), GLASS, 0.02, (0, math.radians(-14), 0))      # on the face of the sloped front
for s in (-1, 1):
    for i, x in enumerate((1.15, 0.35, -0.45, -1.25)):
        cube("Okno_%d_%d" % (s, i), (x, s * (W / 2 + 0.005), Z0 + 1.18), (0.68 if i else 0.55, 0.02, 0.5), GLASS, 0.01)
    cube("Dvere_spara_%d" % s, (0.75, s * (W / 2 + 0.006), Z0 + 0.7), (0.02, 0.02, 1.0), DARK)      # door seam
    cube("Klika_%d" % s, (0.6, s * (W / 2 + 0.02), Z0 + 0.82), (0.12, 0.02, 0.03), CHROME)
cube("Zadni_sklo", (-L / 2 + 0.01, 0, Z0 + 1.15), (0.02, W - 0.4, 0.5), GLASS, 0.01)
# bumpers, lamps, grille
cube("Narazik_P", (L / 2 + 0.02, 0, Z0 + 0.12), (0.08, W + 0.04, 0.1), CHROME, 0.03)
cube("Narazik_Z", (-L / 2 + 0.12, 0, Z0 + 0.12), (0.08, W + 0.04, 0.1), CHROME, 0.03)
cube("Maska", (L / 2 + 0.005, 0, Z0 + 0.45), (0.02, 0.8, 0.18), DARK)
for s in (-1, 1):
    cylinder("Svetlo_%d" % s, (L / 2 + 0.01, s * 0.62, Z0 + 0.46), 0.1, 0.04, HEAD, (0, math.pi / 2, 0))
    cylinder("Ramecek_%d" % s, (L / 2, s * 0.62, Z0 + 0.46), 0.12, 0.03, CHROME, (0, math.pi / 2, 0))
# wheels
for x in (1.35, -1.25):
    for s in (-1, 1):
        cylinder("Kolo_%d_%d" % (int(x * 10), s), (x, s * (W / 2 - 0.08), 0.33), 0.33, 0.2, TYRE)
        cylinder("Disk_%d_%d" % (int(x * 10), s), (x, s * (W / 2 - 0.02), 0.33), 0.19, 0.06, RIM)
cube("Podvozek", (0, 0, 0.3), (L - 0.6, W - 0.3, 0.2), DARK)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
print("exported", OUT)

if PREVIEW:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "CYCLES"
    scene.render.resolution_x = 960
    scene.render.resolution_y = 600
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.72, 0.78, 0.82, 1)
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
    sun.data.energy = 3.0
    bpy.context.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.location = (5.8, -5.8, 2.6)
    cam.rotation_euler = (math.radians(78), 0, math.radians(45))
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("preview", PREVIEW)
