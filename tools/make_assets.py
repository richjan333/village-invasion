# Generates all stylized models as .glb. Run: blender -b --python tools/make_assets.py
# Conventions: +X is "forward" (Godot +X), Z is up, Blender -Y faces the camera.
# Characters have their origin at the feet, named pivots (LegL, LegR, ArmB, GunPivot).
import bpy, math, os

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models"))
os.makedirs(OUT, exist_ok=True)

def lin(h, a=1.0):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x ** 2.2 for x in c) + (a,)

def mat(name, hexcol, em=0.0, ehex=None, rough=0.8):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(hexcol)
    b.inputs["Roughness"].default_value = rough
    if em > 0:
        b.inputs["Emission Color"].default_value = lin(ehex or hexcol)
        b.inputs["Emission Strength"].default_value = em
    return m

JEANS = mat("jeans", "#2f4a7a"); SWEATER = mat("sweater", "#2a9d9a"); SKIN = mat("skin", "#f0c4a0")
HAIR = mat("hair", "#3a2418"); SHOE = mat("shoe", "#f2f2f2"); RED = mat("red", "#c8322d")
WOOD = mat("wood", "#7a4a2a"); DWOOD = mat("dwood", "#55331c"); IRON = mat("iron", "#3b3f4a")
BRASS = mat("brass", "#c9a23a", rough=0.4); ORANGE = mat("orange", "#ff8a2a"); DARK = mat("dark", "#1b1b24")
METAL = mat("emetal", "#3c4c66", rough=0.5); RUST = mat("rust", "#b5533a"); LMETAL = mat("lmetal", "#8896a8", rough=0.5)
NEON_M = mat("neon_m", "#ff3df0", 4.0); NEON_C = mat("neon_c", "#35f2ff", 4.0)
NEON_Y = mat("neon_y", "#ffc93c", 4.0); EYE_R = mat("eye_r", "#ff3030", 6.0)
GLASS = mat("glass", "#ff9a40", 1.15); SCREEN = mat("screen", "#40e0d0", 2.5)
CREAM = mat("cream", "#e8d9b8"); SALMON = mat("salmon", "#d98a7a"); SAGE = mat("sage", "#8fae8f")
MUSTARD = mat("mustard", "#d8b050"); TILE = mat("tile", "#8a3b2e"); SLATE = mat("slate", "#4a4f66")
FRAME = mat("frame", "#f1ece0"); STONE = mat("stone", "#8a8478"); SAND = mat("sand", "#b9a272")
GREEN = mat("green", "#3f6b4a"); DGREEN = mat("dgreen", "#2a4a3a"); HILL = mat("hill", "#3a2f55")
CARTEAL = mat("carteal", "#3fb5b0"); CARPINK = mat("carpink", "#d96aa0"); CHROME = mat("chrome", "#c7ccd6", rough=0.3)
BLUEHAIR = mat("grey", "#cfcfd6"); SCARF = mat("scarf", "#c4506a"); COAT = mat("coat", "#8a6a3a")
BLANKET = mat("blanket", "#b8483a"); SHEET = mat("sheet", "#e9e3d0"); BLACK = mat("black", "#101014")

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for blk in (bpy.data.meshes, bpy.data.objects):
        for x in list(blk):
            if x.users == 0:
                blk.remove(x)

def empty(name, loc=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.location = loc
    if parent:
        o.parent = parent
    return o

def prim(kind, name, loc=(0, 0, 0), size=(1, 1, 1), m=None, parent=None, axis="z", bevel=0.0, rot=(0, 0, 0), seg=20):
    if kind == "cube":
        bpy.ops.mesh.primitive_cube_add(size=1)
    elif kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(6, seg // 2), radius=0.5)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=0.5, depth=1)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=0.5, radius2=0.0, depth=1)
    elif kind == "torus":
        bpy.ops.mesh.primitive_torus_add(major_segments=seg, minor_segments=8, major_radius=0.5, minor_radius=0.05)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if axis == "x":
        o.rotation_euler = (0, math.radians(90), 0)
    elif axis == "y":
        o.rotation_euler = (math.radians(90), 0, 0)
    if any(rot):
        o.rotation_euler = rot
    bpy.ops.object.transform_apply(rotation=True)
    if bevel > 0:
        md = o.modifiers.new("b", "BEVEL")
        md.width = bevel
        md.segments = 2
        bpy.ops.object.modifier_apply(modifier="b")
    try:
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    except Exception:
        bpy.ops.object.shade_smooth()
    o.location = loc
    if m:
        o.data.materials.append(m)
    if parent:
        o.parent = parent
    return o

def export(root, filename):
    bpy.ops.object.select_all(action="DESELECT")
    stack = [root]
    while stack:
        o = stack.pop()
        o.select_set(True)
        stack.extend(o.children)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, filename), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
    print("exported", filename)

# ---------------------------------------------------------------- characters

def make_gun(parent, rifle=False):
    """Arm + flintlock along +X from the pivot. Muzzle is ~1.5 from the pivot."""
    prim("cyl", "arm", (0.2, 0, 0), (0.17, 0.17, 0.42), SWEATER if not rifle else COAT, parent, axis="x")
    prim("sphere", "hand", (0.43, 0, 0), (0.17, 0.17, 0.17), SKIN, parent)
    prim("cube", "stock", (0.52, 0, -0.04), (0.55, 0.09, 0.15), WOOD, parent, bevel=0.03)
    prim("cyl", "barrel", (1.08, 0, 0.03), (0.065, 0.065, 0.78), IRON, parent, axis="x")
    prim("cone", "bell", (1.5, 0, 0.03), (0.15, 0.15, 0.14), BRASS, parent, axis="x", rot=(0, -math.radians(90), 0))
    prim("cube", "hammer", (0.48, 0, 0.13), (0.07, 0.05, 0.12), BRASS, parent, bevel=0.01)
    prim("cube", "band", (0.9, 0, 0.03), (0.05, 0.1, 0.1), BRASS, parent)

def make_hero():
    root = empty("Hero")
    for n, y in (("LegL", -0.13), ("LegR", 0.13)):
        piv = empty(n, (0, y, 0.62), root)
        prim("cyl", n + "_leg", (0, 0, -0.27), (0.27, 0.27, 0.55), JEANS, piv)
        prim("cube", n + "_shoe", (0.1, 0, -0.56), (0.44, 0.27, 0.17), SHOE, piv, bevel=0.05)
        prim("cube", n + "_sole", (0.1, 0, -0.63), (0.45, 0.28, 0.05), RED, piv)
    prim("sphere", "Body", (0, 0, 0.88), (0.92, 0.82, 0.82), SWEATER, root)
    prim("cube", "tie", (0.37, -0.2, 0.98), (0.07, 0.1, 0.38), RED, root, bevel=0.015)
    prim("cube", "walkman", (0.12, -0.38, 0.66), (0.2, 0.09, 0.28), ORANGE, root, bevel=0.02)
    prim("cube", "walkman_btn", (0.12, -0.44, 0.72), (0.08, 0.02, 0.08), NEON_C, root)
    prim("cube", "belt", (0, 0, 0.62), (0.9, 0.82, 0.07), DARK, root)
    prim("sphere", "Head", (0.04, 0, 1.42), (0.54, 0.5, 0.52), SKIN, root)
    prim("sphere", "hair", (-0.06, 0, 1.54), (0.56, 0.52, 0.34), HAIR, root)
    prim("sphere", "nose", (0.3, -0.02, 1.38), (0.12, 0.12, 0.12), SKIN, root)
    prim("torus", "glasses", (0.22, -0.26, 1.45), (0.24, 0.24, 0.24), DARK, root, rot=(math.radians(90), 0, 0))
    prim("cube", "temple", (0.0, -0.27, 1.46), (0.46, 0.025, 0.025), DARK, root)
    prim("cube", "bridge", (0.3, -0.12, 1.47), (0.04, 0.2, 0.025), DARK, root)
    armb = empty("ArmB", (0.0, 0.3, 1.08), root)
    prim("cyl", "arm", (0.0, 0, -0.2), (0.17, 0.17, 0.4), SWEATER, armb)
    prim("sphere", "hand", (0.0, 0, -0.43), (0.17, 0.17, 0.17), SKIN, armb)
    gp = empty("GunPivot", (0.05, -0.32, 1.1), root)
    make_gun(gp)
    export(root, "hero.glb")

def make_villager(name, shirt, hat, armed, hair=HAIR, skin=SKIN, scarf=None):
    root = empty(name)
    s = 0.9
    for n, y in (("LegL", -0.1), ("LegR", 0.1)):
        piv = empty(n, (0, y, 0.55), root)
        prim("cyl", n + "_leg", (0, 0, -0.25), (0.22, 0.22, 0.5), DWOOD if armed else IRON, piv)
        prim("cube", n + "_shoe", (0.08, 0, -0.52), (0.32, 0.22, 0.12), DARK, piv, bevel=0.03)
    prim("sphere", "Body", (0, 0, 0.82), (0.7, 0.55, 0.78), shirt, root)
    prim("sphere", "Head", (0.02, 0, 1.38), (0.44, 0.42, 0.44), skin, root)
    prim("sphere", "hairb", (-0.05, 0, 1.46), (0.46, 0.44, 0.3), hair, root)
    if hat == "cap":
        prim("cyl", "cap", (0.02, 0, 1.58), (0.5, 0.48, 0.1), IRON, root)
        prim("cube", "visor", (0.26, 0, 1.54), (0.2, 0.34, 0.03), IRON, root)
    elif hat == "scarf":
        prim("sphere", "scarf", (0.0, 0, 1.5), (0.5, 0.48, 0.3), SCARF, root)
    prim("sphere", "nose", (0.24, 0, 1.34), (0.09, 0.09, 0.09), skin, root)
    if armed:
        gp = empty("GunPivot", (0.05, -0.25, 1.0), root)
        prim("cyl", "arm", (0.18, 0, 0), (0.15, 0.15, 0.36), shirt, gp, axis="x")
        prim("sphere", "hand", (0.38, 0, 0), (0.15, 0.15, 0.15), skin, gp)
        prim("cube", "stock", (0.45, 0, -0.04), (0.5, 0.08, 0.14), WOOD, gp, bevel=0.03)
        prim("cyl", "barrel", (0.95, 0, 0.03), (0.06, 0.06, 0.7), IRON, gp, axis="x")
    else:
        for n, y in (("ArmL", -0.3), ("ArmR", 0.3)):
            a = empty(n, (0, y, 1.02), root)
            prim("cyl", n + "_a", (0.1, 0, 0.12), (0.14, 0.14, 0.4), shirt, a, rot=(0, math.radians(-20), 0))
            prim("sphere", n + "_h", (0.17, 0, 0.3), (0.15, 0.15, 0.15), skin, a)
    root.scale = (s, s, s)
    export(root, name + ".glb")

def make_runner():
    root = empty("Runner")
    for n, y in (("LegL", -0.14), ("LegR", 0.14)):
        piv = empty(n, (0, y, 0.6), root)
        prim("cyl", n + "_up", (0.05, 0, -0.18), (0.14, 0.14, 0.4), LMETAL, piv, rot=(0, math.radians(-25), 0))
        prim("cyl", n + "_lo", (-0.02, 0, -0.45), (0.12, 0.12, 0.4), METAL, piv, rot=(0, math.radians(20), 0))
        prim("cone", n + "_foot", (0.13, 0, -0.62), (0.22, 0.2, 0.16), RUST, piv, axis="x")
    prim("sphere", "Body", (0.0, 0, 0.88), (0.62, 0.5, 0.7), METAL, root)
    prim("cube", "back", (-0.28, 0, 0.92), (0.14, 0.3, 0.4), IRON, root, bevel=0.03)
    prim("torus", "neon", (0.0, 0, 0.8), (0.64, 0.5, 0.64), NEON_M, root)
    prim("sphere", "Head", (0.22, 0, 1.38), (0.44, 0.4, 0.34), METAL, root)
    prim("sphere", "eye", (0.43, -0.12, 1.4), (0.12, 0.12, 0.12), EYE_R, root)
    prim("cyl", "ant", (-0.05, 0.1, 1.68), (0.025, 0.025, 0.3), IRON, root)
    prim("sphere", "antl", (-0.05, 0.1, 1.85), (0.07, 0.07, 0.07), NEON_M, root)
    for n, y in (("ArmL", -0.3), ("ArmR", 0.3)):
        a = empty(n, (0.1, y, 1.05), root)
        prim("cyl", n + "_arm", (0.22, 0, -0.05), (0.1, 0.1, 0.5), LMETAL, a, axis="x")
        prim("cone", n + "_claw", (0.55, 0, -0.05), (0.2, 0.14, 0.24), RUST, a, axis="x")
    export(root, "runner.glb")

def make_heavy():
    root = empty("Heavy")
    for n, y in (("LegL", -0.28), ("LegR", 0.28)):
        piv = empty(n, (0, y, 0.85), root)
        prim("cube", n + "_up", (0, 0, -0.3), (0.34, 0.3, 0.7), METAL, piv, bevel=0.05)
        prim("cube", n + "_foot", (0.12, 0, -0.78), (0.6, 0.38, 0.22), IRON, piv, bevel=0.05)
    prim("cube", "Body", (0, 0, 1.45), (1.0, 0.9, 0.95), METAL, root, bevel=0.12)
    prim("cube", "plate", (0.2, -0.45, 1.5), (0.5, 0.06, 0.6), RUST, root, bevel=0.03)
    prim("cube", "Head", (0.12, 0, 2.15), (0.55, 0.5, 0.36), IRON, root, bevel=0.07)
    prim("cube", "visor", (0.4, -0.05, 2.17), (0.1, 0.4, 0.12), NEON_C, root)
    prim("cube", "shoulder", (-0.05, 0.5, 1.9), (0.5, 0.3, 0.3), RUST, root, bevel=0.06)
    prim("torus", "neon", (0.0, 0, 1.2), (1.0, 0.9, 1.0), NEON_C, root)
    cn = empty("Cannon", (0.1, -0.55, 1.65), root)
    prim("cube", "c_base", (0.15, 0, 0), (0.5, 0.35, 0.35), IRON, cn, bevel=0.05)
    prim("cyl", "c_barrel", (0.7, 0, 0), (0.2, 0.2, 0.7), METAL, cn, axis="x")
    prim("cyl", "c_tip", (1.1, 0, 0), (0.26, 0.26, 0.12), NEON_C, cn, axis="x")
    export(root, "heavy.glb")

def make_drone(name="Drone", scale=1.0):
    root = empty(name)
    prim("sphere", "Body", (0, 0, 0), (1.0, 1.0, 0.42), METAL, root)
    prim("sphere", "dome", (0.0, 0, 0.18), (0.5, 0.5, 0.36), LMETAL, root)
    prim("torus", "neon", (0, 0, 0.0), (1.02, 1.02, 1.02), NEON_Y, root)
    prim("sphere", "eye", (0.42, -0.1, 0.02), (0.18, 0.18, 0.18), EYE_R, root)
    sp = empty("Spin", (0, 0, 0.32), root)
    prim("cube", "r1", (0, 0, 0), (0.9, 0.06, 0.02), IRON, sp)
    prim("cube", "r2", (0, 0, 0), (0.06, 0.9, 0.02), IRON, sp)
    prim("cyl", "t1", (0.0, 0.3, -0.25), (0.12, 0.12, 0.14), NEON_M, root)
    prim("cyl", "t2", (0.0, -0.3, -0.25), (0.12, 0.12, 0.14), NEON_M, root)
    root.scale = (scale, scale, scale)
    export(root, name.lower() + ".glb")

def make_mothership():
    root = empty("Mothership")
    prim("sphere", "disc", (0, 0, 0), (14, 14, 3.0), METAL, root, seg=32)
    prim("sphere", "dome", (0, 0, 1.3), (6, 6, 3.4), LMETAL, root, seg=32)
    for i, r in enumerate((13.2, 9.5, 5.5)):
        prim("torus", "ring%d" % i, (0, 0, -0.2 - i * 0.2), (r, r, r), NEON_M if i % 2 == 0 else NEON_C, root, seg=48)
    for k in range(10):
        a = k / 10.0 * math.tau
        prim("sphere", "l%d" % k, (math.cos(a) * 6.0, math.sin(a) * 6.0, -1.3), (0.5, 0.5, 0.5), NEON_Y, root)
    export(root, "mothership.glb")

# ---------------------------------------------------------------- props

def make_crate(name="crate", s=1.0, m=WOOD):
    root = empty(name)
    prim("cube", "box", (0, 0, s / 2), (s, s, s), m, root, bevel=0.05 * s)
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim("cube", "post", (sx * (s / 2 - 0.05), sy * (s / 2 - 0.05), s / 2), (0.1, 0.1, s + 0.02), DWOOD, root)
    prim("cube", "band", (0, -s / 2 - 0.005, s / 2), (s * 0.9, 0.04, 0.1), DWOOD, root)
    export(root, name + ".glb")

def make_barrel():
    root = empty("barrel")
    prim("cyl", "b", (0, 0, 0.45), (0.7, 0.7, 0.9), RUST, root, seg=16)
    for z in (0.2, 0.7):
        prim("cyl", "ring", (0, 0, z), (0.74, 0.74, 0.07), IRON, root, seg=16)
    export(root, "barrel.glb")

def make_sandbags():
    root = empty("sandbags")
    rows = [(0.0, 5, 0.0), (0.38, 4, 0.25), (0.76, 3, 0.5)]
    for z, n, off in rows:
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.62
            prim("sphere", "bag", (x, 0, z + 0.2), (0.7, 0.7, 0.42), SAND, root, seg=10)
    prim("cube", "plank1", (-0.9, 0.45, 0.6), (0.14, 0.1, 1.2), WOOD, root, bevel=0.02)
    prim("cube", "plank2", (0.9, 0.45, 0.6), (0.14, 0.1, 1.2), WOOD, root, bevel=0.02)
    prim("cube", "sheet", (0, 0.5, 0.45), (2.0, 0.05, 0.7), LMETAL, root, bevel=0.01)
    export(root, "sandbags.glb")

def make_barricade_planks():
    root = empty("planks")
    for i, z in enumerate((0.15, 0.5, 0.85)):
        prim("cube", "plank", (0.05 * (i - 1), 0, z), (2.6, 0.16, 0.3), WOOD if i != 1 else DWOOD, root, bevel=0.03)
    for x in (-1.1, 1.1):
        prim("cube", "post", (x, 0.12, 0.6), (0.16, 0.16, 1.2), DWOOD, root, bevel=0.03)
    prim("cube", "cross", (0, -0.1, 0.55), (2.4, 0.06, 0.12), IRON, root, rot=(0, math.radians(18), 0))
    export(root, "planks.glb")

def make_fence():
    root = empty("fence")
    for i in range(5):
        prim("cube", "slat", (-0.9 + i * 0.45, 0, 0.5), (0.2, 0.06, 1.0), WOOD if i % 2 else DWOOD, root, bevel=0.015)
    prim("cube", "rail", (0, 0.05, 0.3), (2.1, 0.06, 0.1), DWOOD, root)
    prim("cube", "rail2", (0, 0.05, 0.75), (2.1, 0.06, 0.1), DWOOD, root)
    export(root, "fence.glb")

def make_car(name, body_mat):
    root = empty(name)
    prim("cube", "lower", (0, 0, 0.55), (3.6, 1.7, 0.7), body_mat, root, bevel=0.15)
    prim("cube", "cabin", (-0.2, 0, 1.1), (2.0, 1.5, 0.55), body_mat, root, bevel=0.15)
    prim("cube", "glass", (-0.2, -0.01, 1.12), (2.05, 1.52, 0.4), DARK, root, bevel=0.1)
    prim("cube", "stripe", (0, -0.86, 0.6), (3.4, 0.03, 0.12), NEON_Y, root)
    prim("cube", "lightF", (1.8, -0.5, 0.65), (0.06, 0.3, 0.16), GLASS, root)
    prim("cube", "lightB", (-1.8, -0.5, 0.65), (0.06, 0.3, 0.16), EYE_R, root)
    for x in (-1.15, 1.15):
        for y in (-0.8, 0.8):
            prim("cyl", "wheel", (x, y, 0.32), (0.64, 0.64, 0.28), BLACK, root, axis="y", seg=14)
            prim("cyl", "hub", (x, y * 1.04, 0.32), (0.3, 0.3, 0.3), CHROME, root, axis="y", seg=10)
    export(root, name + ".glb")

def make_house(name, wall, roof, gable=True, chimney=True, antenna=True):
    """Origin: bottom-front-center. Body extends toward +Y (back). 6 wide, 3 deep, walls 3.2 high."""
    root = empty(name)
    W, D, H = 6.0, 3.0, 3.2
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.04)
    prim("cube", "base", (0, D / 2 - 0.05, 0.15), (W + 0.15, D + 0.1, 0.3), STONE, root, bevel=0.03)
    # roof as two tilted slabs meeting at the ridge
    for sgn in (-1, 1):
        prim("cube", "roof", (0, D / 2 + sgn * 0.87, H + 0.1), (W + 0.5, 2.0, 0.15), roof, root, bevel=0.03,
             rot=(math.radians(-sgn * 30), 0, 0))
    prim("cube", "gable", (0, 0.05, H + 0.3), (W, 0.06, 0.7), wall, root)
    prim("cube", "door", (2.1, -0.04, 1.0), (1.0, 0.1, 2.0), DWOOD, root, bevel=0.03)
    prim("cube", "doorframe", (2.1, -0.02, 1.05), (1.2, 0.06, 2.15), FRAME, root, bevel=0.02)
    for x in (-1.9, 0.0):
        prim("cube", "winframe", (x, -0.02, 1.8), (1.4, 0.06, 1.7), FRAME, root, bevel=0.03)
        prim("cube", "winglass", (x, -0.07, 1.8), (1.15, 0.05, 1.45), GLASS, root)
        prim("cube", "sill", (x, -0.3, 0.98), (1.7, 0.6, 0.12), WOOD, root, bevel=0.03)
        prim("cube", "winbar", (x, -0.11, 1.8), (0.06, 0.04, 1.45), FRAME, root)
        prim("cube", "winbar2", (x, -0.11, 1.8), (1.15, 0.04, 0.06), FRAME, root)
    if chimney:
        prim("cube", "chimney", (-2.0, D / 2 + 0.6, H + 1.1), (0.6, 0.6, 1.4), STONE, root, bevel=0.03)
    if antenna:
        prim("cyl", "mast", (1.6, D / 2, H + 1.6), (0.07, 0.07, 2.2), IRON, root)
        for i, z in enumerate((H + 2.2, H + 1.8, H + 1.4)):
            prim("cube", "arm", (1.6, D / 2, z), (0.04, 0.9 - i * 0.2, 0.04), LMETAL, root)
        prim("sphere", "blink", (1.6, D / 2, H + 2.75), (0.12, 0.12, 0.12), EYE_R, root)
    export(root, name + ".glb")

def make_house_flat(name, wall, trim):
    """Flat-roof shop/pub with an awning. Origin: bottom-front-center."""
    root = empty(name)
    W, D, H = 6.0, 3.0, 3.0
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.04)
    prim("cube", "roof", (0, D / 2, H + 0.1), (W + 0.3, D + 0.3, 0.25), trim, root, bevel=0.04)
    prim("cube", "door", (-2.0, -0.04, 1.0), (1.0, 0.1, 2.0), DWOOD, root, bevel=0.03)
    prim("cube", "awning", (0.6, -0.5, 2.7), (3.6, 1.1, 0.12), RED, root, bevel=0.03, rot=(math.radians(12), 0, 0))
    for x in (0.0, 1.9):
        prim("cube", "winframe", (x, -0.02, 1.8), (1.4, 0.06, 1.7), FRAME, root, bevel=0.03)
        prim("cube", "winglass", (x, -0.07, 1.8), (1.15, 0.05, 1.45), GLASS, root)
        prim("cube", "sill", (x, -0.3, 0.98), (1.7, 0.6, 0.12), WOOD, root, bevel=0.03)
    prim("cube", "sign", (0.0, -0.1, 3.5), (3.2, 0.12, 0.6), DARK, root, bevel=0.03)
    prim("cube", "signneon", (0.0, -0.18, 3.5), (2.9, 0.04, 0.3), NEON_M, root)
    prim("cyl", "mast", (-2.2, D / 2, H + 1.2), (0.07, 0.07, 2.2), IRON, root)
    prim("cyl", "dish", (-2.2, D / 2 - 0.3, H + 2.1), (0.9, 0.9, 0.12), LMETAL, root, axis="y", seg=16)
    export(root, name + ".glb")

def make_tree(name, big=True):
    root = empty(name)
    prim("cyl", "trunk", (0, 0, 0.8), (0.35, 0.35, 1.6), DWOOD, root, seg=8)
    if big:
        for i, (z, r) in enumerate(((1.8, 2.0), (2.9, 1.6), (3.8, 1.1))):
            prim("cone", "needle", (0, 0, z), (r, r, 1.7), DGREEN, root, seg=10)
    else:
        prim("sphere", "crown", (0, 0, 2.3), (2.2, 2.0, 1.9), GREEN, root, seg=10)
    export(root, name + ".glb")

def make_lamp():
    root = empty("lamp")
    prim("cyl", "pole", (0, 0, 1.5), (0.1, 0.1, 3.0), IRON, root, seg=8)
    prim("cube", "arm", (0.3, 0, 3.0), (0.7, 0.07, 0.07), IRON, root)
    prim("sphere", "bulb", (0.62, 0, 2.92), (0.3, 0.3, 0.22), NEON_Y, root)
    export(root, "lamp.glb")

def make_antenna():
    root = empty("antenna")
    prim("cyl", "mast", (0, 0, 3.0), (0.14, 0.14, 6.0), IRON, root, seg=8)
    for z, l in ((5.4, 1.8), (4.7, 1.4), (4.0, 1.0)):
        prim("cube", "arm", (0, 0, z), (0.06, l, 0.06), LMETAL, root)
    prim("sphere", "blink", (0, 0, 6.1), (0.2, 0.2, 0.2), EYE_R, root)
    prim("cube", "feet", (0, 0, 0.2), (0.8, 0.8, 0.4), STONE, root, bevel=0.04)
    export(root, "antenna.glb")

def make_well():
    root = empty("well")
    prim("cyl", "ring", (0, 0, 0.45), (1.6, 1.6, 0.9), STONE, root, seg=14)
    for x in (-0.7, 0.7):
        prim("cube", "post", (x, 0, 1.4), (0.12, 0.12, 1.2), DWOOD, root)
    prim("cube", "roof", (0, 0, 2.1), (1.9, 1.2, 0.12), TILE, root, bevel=0.03)
    prim("cone", "roof2", (0, 0, 2.35), (1.9, 1.2, 0.5), TILE, root, seg=4)
    export(root, "well.glb")

def make_crt():
    root = empty("crt")
    prim("cube", "case", (0, 0, 0.3), (0.7, 0.55, 0.6), DARK, root, bevel=0.06)
    prim("cube", "screen", (0, -0.28, 0.32), (0.55, 0.04, 0.42), SCREEN, root, bevel=0.02)
    prim("cyl", "ant1", (0.1, 0, 0.8), (0.02, 0.02, 0.5), CHROME, root, rot=(0, math.radians(30), 0))
    prim("cyl", "ant2", (-0.1, 0, 0.8), (0.02, 0.02, 0.5), CHROME, root, rot=(0, math.radians(-30), 0))
    export(root, "crt.glb")

def make_boombox():
    root = empty("boombox")
    prim("cube", "case", (0, 0, 0.2), (0.8, 0.28, 0.4), RED, root, bevel=0.05)
    for x in (-0.25, 0.25):
        prim("cyl", "spk", (x, -0.15, 0.2), (0.26, 0.26, 0.04), DARK, root, axis="y", seg=14)
    prim("cube", "tape", (0, -0.15, 0.3), (0.2, 0.03, 0.12), NEON_C, root)
    prim("cube", "handle", (0, 0, 0.45), (0.5, 0.05, 0.05), CHROME, root)
    export(root, "boombox.glb")

def make_gate():
    root = empty("gate")
    for x in (-3.2, 3.2):
        prim("cube", "pillar", (x, 0, 2.2), (0.9, 0.9, 4.4), STONE, root, bevel=0.06)
        prim("cube", "cap", (x, 0, 4.5), (1.2, 1.2, 0.3), IRON, root, bevel=0.04)
        prim("sphere", "lamp", (x, -0.5, 4.2), (0.35, 0.35, 0.35), NEON_Y, root)
    prim("cube", "beam", (0, 0, 4.1), (7.4, 0.5, 0.5), DWOOD, root, bevel=0.05)
    prim("cube", "signp", (0, -0.3, 3.6), (4.2, 0.1, 0.55), DARK, root, bevel=0.03)
    prim("cube", "signn", (0, -0.37, 3.6), (3.9, 0.04, 0.3), NEON_C, root)
    export(root, "gate.glb")

def make_bed():
    root = empty("bed")
    prim("cube", "frame", (0, 0, 0.3), (2.3, 1.2, 0.3), WOOD, root, bevel=0.04)
    prim("cube", "mattress", (0, 0, 0.55), (2.1, 1.1, 0.25), SHEET, root, bevel=0.08)
    prim("cube", "blanket", (0.3, 0, 0.7), (1.4, 1.15, 0.12), BLANKET, root, bevel=0.05)
    prim("cube", "pillow", (-0.85, 0, 0.78), (0.5, 0.8, 0.18), SHEET, root, bevel=0.07)
    prim("cube", "head", (-1.2, 0, 0.7), (0.1, 1.2, 0.8), DWOOD, root, bevel=0.03)
    prim("cyl", "leg1", (1.05, -0.5, 0.1), (0.1, 0.1, 0.2), DWOOD, root)
    prim("cyl", "leg2", (1.05, 0.5, 0.1), (0.1, 0.1, 0.2), DWOOD, root)
    export(root, "bed.glb")

def make_nightstand():
    root = empty("nightstand")
    prim("cube", "box", (0, 0, 0.3), (0.6, 0.5, 0.6), WOOD, root, bevel=0.03)
    prim("cube", "clock", (-0.1, -0.1, 0.68), (0.22, 0.12, 0.14), DARK, root, bevel=0.02)
    prim("cube", "digits", (-0.1, -0.17, 0.68), (0.16, 0.02, 0.07), EYE_R, root)
    prim("cyl", "lampbase", (0.15, 0.05, 0.66), (0.14, 0.14, 0.1), IRON, root)
    prim("cone", "shade", (0.15, 0.05, 0.85), (0.3, 0.3, 0.26), GLASS, root, seg=12)
    export(root, "nightstand.glb")

def make_wardrobe():
    root = empty("wardrobe")
    prim("cube", "box", (0, 0, 1.0), (1.2, 0.6, 2.0), DWOOD, root, bevel=0.04)
    prim("cube", "door", (-0.3, -0.31, 1.0), (0.55, 0.03, 1.8), WOOD, root, bevel=0.02)
    prim("cube", "door2", (0.3, -0.31, 1.0), (0.55, 0.03, 1.8), WOOD, root, bevel=0.02)
    export(root, "wardrobe.glb")

def make_poster():
    root = empty("poster")
    prim("cube", "paper", (0, 0, 0), (0.8, 0.03, 1.1), DARK, root)
    prim("sphere", "sun", (0, -0.03, 0.15), (0.5, 0.03, 0.5), NEON_M, root)
    prim("cube", "grid", (0, -0.03, -0.35), (0.7, 0.03, 0.2), NEON_C, root)
    export(root, "poster.glb")

def make_flintlock_pickup():
    root = empty("flintlock")
    gp = empty("g", (-0.75, 0, 0), root)
    prim("cube", "stock", (0.52, 0, -0.04), (0.55, 0.09, 0.15), WOOD, gp, bevel=0.03)
    prim("cyl", "barrel", (1.08, 0, 0.03), (0.065, 0.065, 0.78), IRON, gp, axis="x")
    prim("cone", "bell", (1.5, 0, 0.03), (0.15, 0.15, 0.14), BRASS, gp, axis="x", rot=(0, -math.radians(90), 0))
    prim("cube", "hammer", (0.48, 0, 0.13), (0.07, 0.05, 0.12), BRASS, gp, bevel=0.01)
    export(root, "flintlock.glb")

def make_hill(name, color, w, h):
    root = empty(name)
    prim("sphere", "h", (0, 0, 0), (w, 6, h), color, root, seg=24)
    export(root, name + ".glb")

def build(fn, *a, **k):
    clear()
    fn(*a, **k)

build(make_hero)
build(make_villager, "villager_cap", mat("shirtA", "#b8643a"), "cap", True)
build(make_villager, "villager_scarf", mat("shirtB", "#6a8a4a"), "scarf", True, mat("hair2", "#8a8a90"))
build(make_villager, "villager_old", mat("shirtC", "#7a6aa0"), "none", False, mat("hair3", "#d8d8e0"))
build(make_runner); build(make_heavy); build(make_drone, "Drone", 1.4); build(make_mothership)
build(make_crate, "crate", 1.0); build(make_crate, "crate_small", 0.6)
build(make_barrel); build(make_sandbags); build(make_barricade_planks); build(make_fence)
build(make_car, "car_teal", CARTEAL); build(make_car, "car_pink", CARPINK)
build(make_house, "house_a", CREAM, TILE); build(make_house, "house_b", SALMON, SLATE)
build(make_house, "house_c", SAGE, TILE); build(make_house, "house_d", MUSTARD, SLATE)
build(make_house_flat, "shop_a", mat("wallshop", "#b6c2d8"), SLATE)
build(make_tree, "pine", True); build(make_tree, "oak", False)
build(make_lamp); build(make_antenna); build(make_well); build(make_crt); build(make_boombox)
build(make_gate); build(make_bed); build(make_nightstand); build(make_wardrobe); build(make_poster)
build(make_flintlock_pickup); build(make_hill, "hill", HILL, 30, 10)
print("ALL DONE")
