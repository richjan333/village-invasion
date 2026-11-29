# A 1970s-80s Czechoslovak moped (the Jawa "Pionýr" look): red tank and side covers, black saddle, chrome fenders and handlebar,
# spoked-look wheels as tyres with hubs, on its stand. ~1.75 m long, origin on the ground under the middle, facing +X.
#   flatpak run org.blender.Blender -b --python $PWD/tools/make_moped.py -- [preview.png]
import bpy, bmesh, math, os, sys
from mathutils import Matrix, Vector, Euler

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "assets", "models", "moped.glb")
PREVIEW = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else None

bpy.ops.wm.read_factory_settings(use_empty=True)


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(h):
    h = h.lstrip("#")
    return tuple(lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))


def mat(name, col, rough=0.5, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(col) + (1.0,)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


RED = mat("moped_red", "#b3261e", 0.35)
BLACK = mat("moped_black", "#1e1e20", 0.7)
CHROME = mat("moped_chrome", "#c8cdd2", 0.2, 0.9)
RUBBER = mat("moped_tyre", "#26272a", 0.9)
CREAM = mat("moped_cream", "#e8dfc6", 0.5)


def xf(bm, verts, c, rot, s):
    m = Matrix.Translation(Vector(c)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((s[0], s[1], s[2], 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=verts)


def box(bm, c, s, rot=(0, 0, 0)):
    g = bmesh.ops.create_cube(bm, size=1.0)
    xf(bm, g["verts"], c, rot, s)


def ell(bm, c, r, rot=(0, 0, 0), seg=12, rings=6):
    g = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    xf(bm, g["verts"], c, rot, r)


def cyl(bm, a, b, r1, r2=None, seg=8):
    r2 = r1 if r2 is None else r2
    a, b = Vector(a), Vector(b)
    d = b - a
    g = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=d.length)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ rot, verts=g["verts"])


def torus(bm, c, R, r):
    g = bmesh.ops.create_circle(bm, segments=20, radius=R)
    # build a tube by sweeping small boxes round the circle (cheap, low-poly)
    n = 20
    for i in range(n):
        a0 = i / n * math.tau
        a1 = (i + 1) / n * math.tau
        p0 = Vector((c[0] + R * math.cos(a0), c[1], c[2] + R * math.sin(a0)))
        p1 = Vector((c[0] + R * math.cos(a1), c[1], c[2] + R * math.sin(a1)))
        cyl(bm, p0, p1, r, r, 6)
    bmesh.ops.delete(bm, geom=g["verts"], context="VERTS")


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


WR = 0.3        # wheel radius
FX, RX = 0.62, -0.6


def tyres(bm):
    for x in (FX, RX):
        torus(bm, (x, 0, WR), WR - 0.035, 0.04)


def chrome(bm):
    for x in (FX, RX):
        cyl(bm, (x, -0.06, WR), (x, 0.06, WR), 0.06, 0.06, 10)        # hubs
        for k in range(8):                                               # spokes
            a = k / 8 * math.tau
            cyl(bm, (x, 0, WR), (x + (WR - 0.06) * math.cos(a), 0, WR + (WR - 0.06) * math.sin(a)), 0.006, 0.006, 4)
    # fenders
    for x, a0, a1 in ((FX, 0.15, 2.2), (RX, 0.9, 3.0)):
        n = 7
        for i in range(n):
            t0 = a0 + (a1 - a0) * i / n
            t1 = a0 + (a1 - a0) * (i + 1) / n
            p0 = (x + (WR + 0.05) * math.cos(t0), 0, WR + (WR + 0.05) * math.sin(t0))
            p1 = (x + (WR + 0.05) * math.cos(t1), 0, WR + (WR + 0.05) * math.sin(t1))
            box(bm, ((p0[0] + p1[0]) / 2, 0, (p0[2] + p1[2]) / 2), (math.dist(p0, p1) + 0.01, 0.09, 0.012), (0, -math.atan2(p1[2] - p0[2], p1[0] - p0[0]), 0))
    cyl(bm, (FX, 0, WR), (0.46, 0, 0.92), 0.022)                         # front fork
    cyl(bm, (0.46, -0.3, 0.98), (0.46, 0.3, 0.98), 0.016)                # handlebar
    cyl(bm, (0.46, 0, 0.92), (0.46, 0, 0.98), 0.02)
    cyl(bm, (-0.2, 0.09, 0.22), (-0.75, 0.09, 0.3), 0.03, 0.025)          # exhaust
    ell(bm, (0.5, 0, 0.86), (0.06, 0.07, 0.06))                           # headlamp shell


def frame(bm):
    cyl(bm, (0.46, 0, 0.9), (-0.05, 0, 0.32), 0.03)                       # down tube
    cyl(bm, (-0.05, 0, 0.32), (RX, 0, WR), 0.025)                         # chain stay
    cyl(bm, (-0.25, 0, 0.72), (RX, 0, WR), 0.022)                         # seat stay
    cyl(bm, (-0.6, 0.0, 0.12), (-0.4, 0.0, 0.3), 0.015)                    # stand
    box(bm, (0.0, 0, 0.3), (0.26, 0.18, 0.2))                             # engine block


def red(bm):
    ell(bm, (0.2, 0, 0.82), (0.2, 0.1, 0.075), (0, math.radians(14), 0))  # tank
    box(bm, (-0.2, 0, 0.55), (0.3, 0.2, 0.24))                            # side covers
    box(bm, (-0.42, 0, 0.62), (0.32, 0.12, 0.05))                         # rear carrier plate


def seat(bm):
    box(bm, (-0.2, 0, 0.75), (0.42, 0.18, 0.08))


def lamp(bm):
    cyl(bm, (0.56, 0, 0.86), (0.565, 0, 0.86), 0.05, 0.05, 10)


make("Pneu", tyres, RUBBER)
make("Chrom", chrome, CHROME)
make("Ram", frame, BLACK)
make("Nadrz_kryty", red, RED, smooth=True)
make("Sedlo", seat, BLACK)
make("Svetlo", lamp, CREAM)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
print("exported", OUT)

if PREVIEW:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "CYCLES"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 600
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.78, 0.8, 1)
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
    sun.data.energy = 3.0
    bpy.context.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.location = (1.2, -2.6, 1.0)
    cam.rotation_euler = (math.radians(82), 0, math.radians(22))
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
    print("preview", PREVIEW)
