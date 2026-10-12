# Low-poly stone lighthouse: tapered stone tower with bands, iron gallery, glass lantern, copper roof.
# Stone colour comes from per-face vertex colours (exports as COLOR_0).
#   blender -b --python tools/make_lighthouse.py -- [preview.png]
import bpy, bmesh, math, os, sys, random
from mathutils import Matrix, Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "models", "lighthouse.glb")
PREVIEW = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else None

random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(h):
    h = h.lstrip("#")
    return tuple(lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))


def mat_solid(name, col, rough=0.5, metal=0.0, alpha=1.0, em=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(col) + (1.0,)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
    if em:
        b.inputs["Emission Color"].default_value = srgb(col) + (1.0,)
        b.inputs["Emission Strength"].default_value = em
    return m


def mat_stone(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.8
    va = nt.nodes.new("ShaderNodeVertexColor")
    va.layer_name = "Col"
    nt.links.new(va.outputs["Color"], b.inputs["Base Color"])
    return m


def add_cyl(bm, segs, r1, r2, h, pos=(0, 0, 0)):
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h,
                          matrix=Matrix.Translation(Vector((pos[0], pos[1], pos[2] + h / 2))))


def add_box(bm, pos, size, ang=0.0):
    M = Matrix.Translation(Vector(pos)) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Diagonal(Vector((*size, 1.0)))
    bmesh.ops.create_cube(bm, size=1.0, matrix=M)


def add_ball(bm, pos, r, sub=2):
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r, matrix=Matrix.Translation(Vector(pos)))


def make(name, build, m, tint=None, flat=True):
    bm = bmesh.new()
    build(bm)
    if tint:
        lay = bm.loops.layers.color.new("Col")
        for f in bm.faces:
            j = random.uniform(0.82, 1.1)
            c = (tint[0] * j, tint[1] * j, tint[2] * j, 1.0)
            for lp in f.loops:
                lp[lay] = c
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = not flat
    me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def r_at(z):
    return 3.2 - (z - 1.2) / 24.8 * 1.1


STONE = mat_stone("MAT_Kamen_Vez")
STONE_DARK = srgb("#6f6b63")
STONE_LIGHT = srgb("#8c8677")
IRON = mat_solid("MAT_Zelezo_Litina", "#2f3136", rough=0.42, metal=0.75)
GLASS = mat_solid("MAT_Sklo_Lucerna", "#d4eef2", rough=0.03, alpha=0.18)
WINDOW = mat_solid("MAT_Sklo_Okna", "#1b2834", rough=0.04, metal=0.2)
WOOD = mat_solid("MAT_Drevo_Dvere", "#4a3320", rough=0.7)
LAMP = mat_solid("MAT_Svetlo_Lampa", "#ffe2a8", rough=0.3, em=30.0)
COPPER = mat_solid("MAT_Med_Strecha", "#3f7f6c", rough=0.35, metal=0.9)
CHROME = mat_solid("MAT_Chrom_Krytka", "#c8ccd4", rough=0.12, metal=1.0)

make("Podstavec", lambda bm: add_cyl(bm, 16, 5.0, 4.4, 1.2), STONE, tint=STONE_DARK)
make("Vez", lambda bm: add_cyl(bm, 14, 3.2, 2.1, 24.8, (0, 0, 1.2)), STONE, tint=STONE_LIGHT)


def bands(bm):
    for z in (4.0, 12.0, 20.0):
        add_cyl(bm, 14, r_at(z) + 0.14, r_at(z + 0.5) + 0.14, 0.5, (0, 0, z))


make("Pasy", bands, STONE, tint=STONE_LIGHT)


def openings(bm):
    for z in (7.0, 13.0, 19.0):
        for k in range(4):
            t = k * math.pi / 2
            r = r_at(z) - 0.1
            add_box(bm, (r * math.cos(t), r * math.sin(t), z), (0.3, 0.5, 1.4), ang=t)


make("Okna", openings, WINDOW)


def door(bm):
    t = -math.pi / 2
    r = r_at(2.4) - 0.05
    add_box(bm, (r * math.cos(t), r * math.sin(t), 2.4), (0.3, 1.1, 2.4), ang=t)


make("Dvere", door, WOOD)


def gallery(bm):
    add_cyl(bm, 16, 2.9, 2.9, 0.35, (0, 0, 26.0))
    add_cyl(bm, 12, 2.0, 2.0, 0.15, (0, 0, 26.35))
    for i in range(16):
        t = 2 * math.pi * i / 16
        add_cyl(bm, 4, 0.045, 0.045, 1.0, (2.75 * math.cos(t), 2.75 * math.sin(t), 26.35))
        tm = t + math.pi / 16
        chord = 2 * 2.75 * math.sin(math.pi / 16)
        add_box(bm, (2.75 * math.cos(tm), 2.75 * math.sin(tm), 27.35), (chord, 0.07, 0.07), ang=tm + math.pi / 2)


make("Vyhlidka", gallery, IRON)


def lantern_frame(bm):
    for k in range(12):
        t = 2 * math.pi * k / 12
        add_box(bm, (1.92 * math.cos(t), 1.92 * math.sin(t), 28.15), (0.1, 0.1, 3.6), ang=t)


make("Lucerna_ramy", lantern_frame, IRON)
make("Lucerna_sklo", lambda bm: add_cyl(bm, 12, 1.9, 1.9, 3.6, (0, 0, 26.35)), GLASS)
make("Svetlo", lambda bm: add_ball(bm, (0, 0, 28.15), 0.7), LAMP, flat=False)
make("Strecha", lambda bm: add_cyl(bm, 12, 2.3, 0.08, 1.5, (0, 0, 29.95)), COPPER)
make("Vetrak", lambda bm: add_cyl(bm, 8, 0.25, 0.25, 0.4, (0, 0, 31.45)), IRON)
make("Krytka", lambda bm: add_ball(bm, (0, 0, 32.1), 0.3), CHROME, flat=False)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True,
                          export_lights=False, export_cameras=False)
print("exported", OUT)

if PREVIEW:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 128
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "None"

    world = bpy.data.worlds.new("Noc")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.012, 0.02, 0.045, 1.0)
    scene.world = world

    make("Zem", lambda bm: add_cyl(bm, 40, 60, 60, 0.05, (0, 0, -0.05)), mat_solid("MAT_Mokry_kamen", "#1c1f1e", rough=0.5))
    make("More", lambda bm: add_cyl(bm, 48, 900, 900, 0.5, (0, 0, -2.5)), mat_solid("MAT_More", "#0f2233", rough=0.04))

    C = Vector((32, -48, 9))
    T = Vector((0, 0, 16))
    az = math.atan2(C.y - T.y, C.x - T.x) + math.radians(25)
    el = math.radians(22)
    moon_dir = Vector((math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el)))

    moon_light = bpy.data.lights.new("Mesic", "SUN")
    moon_light.energy = 2.6
    moon_light.angle = 0.02
    moon_light.color = (0.55, 0.7, 1.0)
    sun_ob = bpy.data.objects.new("Mesic", moon_light)
    sun_ob.rotation_euler = Vector((0, 0, -1)).rotation_difference(-moon_dir).to_euler()
    bpy.context.collection.objects.link(sun_ob)

    make("Mesic_disk", lambda bm: add_ball(bm, moon_dir * 400, 1.8, sub=3),
         mat_solid("MAT_Mesic", "#e6eeff", em=40.0), flat=False)

    lamp_light = bpy.data.lights.new("Lucerna_svetlo", "POINT")
    lamp_light.energy = 350.0
    lamp_light.color = (1.0, 0.78, 0.45)
    lamp_light.shadow_soft_size = 0.6
    lamp_ob = bpy.data.objects.new("Lucerna_svetlo", lamp_light)
    lamp_ob.location = (0, 0, 28.15)
    bpy.context.collection.objects.link(lamp_ob)

    cam_d = bpy.data.cameras.new("Kamera")
    cam_d.lens = 28
    cam = bpy.data.objects.new("Kamera", cam_d)
    cam.location = C
    cam.rotation_euler = (T - C).to_track_quat("-Z", "Y").to_euler()
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("preview", PREVIEW)
