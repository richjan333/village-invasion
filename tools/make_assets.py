# Generates all stylized models as .glb. Run: blender -b --python tools/make_assets.py
# Conventions: +X is "forward" (Godot +X), Z is up, Blender -Y faces the camera.
# Characters have their origin at the feet, named pivots (LegL, LegR, ArmB, GunPivot).
import bpy, math, os, random, sys

# optional: only (re)export the named models, e.g. blender -b --python make_assets.py -- hero villager_cap
ONLY = set(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else set()

OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models"))
os.makedirs(OUT, exist_ok=True)

def lin(h, a=1.0):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x ** 2.2 for x in c) + (a,)

def mat(name, hexcol, em=0.0, ehex=None, rough=0.8, metal=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(hexcol)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if em > 0:
        b.inputs["Emission Color"].default_value = lin(ehex or hexcol)
        b.inputs["Emission Strength"].default_value = em
    return m

def tone(m, f):
    """Darker/lighter copy of a material (same gloss), cached by name."""
    name = "%s_t%d" % (m.name, int(f * 100))
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    n = m.copy()
    n.name = name
    c = n.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
    n.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (min(c[0] * f, 1.0), min(c[1] * f, 1.0), min(c[2] * f, 1.0), 1.0)
    return n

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
CARTEAL = mat("carteal", "#3fb5b0", rough=0.22, metal=0.6); CARPINK = mat("carpink", "#d96aa0", rough=0.22, metal=0.6)
CHROME = mat("chrome", "#c7ccd6", rough=0.15, metal=1.0); CGLASS = mat("cglass", "#2b3d60", rough=0.05, metal=0.6)
PIPEM = mat("pipem", "#b8754a", rough=0.3, metal=0.8)
BLUEHAIR = mat("grey", "#cfcfd6"); SCARF = mat("scarf", "#c4506a"); COAT = mat("coat", "#8a6a3a")
BLANKET = mat("blanket", "#b8483a"); SHEET = mat("sheet", "#e9e3d0"); BLACK = mat("black", "#101014")

# --- prop surfaces: glossy (metal/varnish/glass/enamel) vs matt (wood, cloth, brick, foliage)
WOODB = mat("woodb", "#8a5a34", rough=0.9); STEEL = mat("steel", "#9aa3b2", rough=0.28, metal=1.0)
DSTEEL = mat("dsteel", "#3a3f4c", rough=0.38, metal=0.9); BRASS2 = mat("brass2", "#d1a63a", rough=0.25, metal=1.0)
DRUM = mat("drum", "#b5533a", rough=0.38, metal=0.5); HAZARD = mat("hazard", "#e0b030", rough=0.6)
RUSTM = mat("rustm", "#8a4a30", rough=0.95); RUSTSTEEL = mat("ruststeel", "#8a5a40", rough=0.6, metal=0.4)
BURLAP_A = mat("burlapA", "#b9a272", rough=1.0); BURLAP_B = mat("burlapB", "#a8925f", rough=1.0); BURLAP_C = mat("burlapC", "#c8b384", rough=1.0)
OLIVE = mat("olive", "#5a6a3a", rough=0.35, metal=0.4); SIGNRED = mat("signred", "#c8322d", rough=0.4)
PAINTW = mat("paintw", "#e8e0d0", rough=0.75); PAINTWB = mat("paintwb", "#d6cdb8", rough=0.85)
CONCRETE = mat("concrete", "#8a8790", rough=1.0); BRICK = mat("brick", "#9a4a3a", rough=0.95)
CURT = mat("curt", "#d9a05a", rough=1.0); LEAF = mat("leaf", "#4a8a4a", rough=1.0)
PINKF = mat("pinkf", "#ff7ab0", rough=1.0); YELLOWF = mat("yellowf", "#ffd34a", rough=0.9); REDF = mat("redf", "#e0403a", rough=1.0)
PAINTRED = mat("paintred", "#c8322d", rough=0.3, metal=0.5); BOTTLE = mat("bottle", "#2f7a4a", rough=0.1, metal=0.3)
AMBERGL = mat("amberglass", "#b8741a", rough=0.1, metal=0.3); BARK = mat("bark", "#4a3022", rough=1.0)
PINEB = mat("pineb", "#3a6a4a", rough=1.0); LEAFB = mat("leafb", "#4f8f55", rough=1.0); LEAFC = mat("leafc", "#356a45", rough=1.0)
WATER = mat("water", "#1f3b4a", rough=0.05, metal=0.3); ROPE = mat("rope", "#b59a6a", rough=1.0)
PLASTIC = mat("plastic", "#2b2b34", rough=0.5)

# --- interior surfaces
VARN = mat("varnish", "#6b3f22", rough=0.3); MIRROR = mat("mirror", "#cfd6e4", rough=0.03, metal=1.0)
FRIDGEP = mat("fridgep", "#6fd0c8", rough=0.25, metal=0.4); CABINET = mat("cabinet", "#d9c9a0", rough=0.7)
LAMINATE = mat("laminate", "#e8d8b0", rough=0.6); TILEW = mat("tilew", "#e9e4d6", rough=0.3)
ENAMEL = mat("enamel", "#e8e8e0", rough=0.3, metal=0.3); VINYL = mat("vinyl", "#c8322d", rough=0.3, metal=0.1)
SOFAF = mat("sofaf", "#c98a3a", rough=1.0); BEIGE = mat("beige", "#d8cfae", rough=0.5)
SCREENG = mat("screeng", "#2cff7a", em=2.0, ehex="#2cff7a"); PAINTBLUE = mat("paintblue", "#2f5d9a", rough=0.3, metal=0.4)
PAINTRED2 = mat("paintred2", "#d9304a", rough=0.25, metal=0.5); SODA = mat("soda", "#2a6ad0", rough=0.3, metal=0.8)
BERET = mat("beret", "#2e4a3a", rough=1.0); SILVERZ = mat("silverz", "#c8ccd4", rough=0.3, metal=0.9)

# --- 1980s Czechoslovak flat
VENEER = mat("veneer", "#7a4a2a", rough=0.3); SCREENW = mat("screenw", "#7fa8c4", em=0.8, ehex="#7fa8c4")
CRYSTAL = mat("crystal", "#cfe8f0", rough=0.03, metal=0.25); BAKELITE = mat("bakelite", "#8a2a22", rough=0.3, metal=0.1)
BROWNFAB = mat("brownfab", "#7a4326", rough=1.0); PARKA = mat("parka", "#4a5a3a", rough=1.0)
LEATHER = mat("leather", "#6a3a22", rough=0.5); FLAGBLUE = mat("flagblue", "#1b3f8f", rough=0.8)
FLAGRED = mat("flagred", "#c8232d", rough=0.8); POTGLAZE = mat("potglaze", "#d9702a", rough=0.25, metal=0.2)
LEAFP = mat("leafp", "#2f7a3a", rough=0.55)

# --- the village of Lhota
PANELC = mat("panelc", "#bdb5a6", rough=1.0); PANELB = mat("panelb", "#a69d8d", rough=1.0)
PANELP = mat("panelp", "#c9a99a", rough=1.0); PANELG = mat("panelg", "#a3b5a0", rough=1.0)
GARAGEM = mat("garagem", "#7a8a96", rough=0.4, metal=0.5); SIGNR = mat("signr", "#a8262a", rough=0.5)
SIGNY = mat("signy", "#e8c030", rough=0.5); HEDGE = mat("hedge", "#2f6a3a", rough=1.0); HEDGE2 = mat("hedge2", "#3f7a42", rough=1.0)
WIREG = mat("wireg", "#aab4bf", rough=0.3, metal=0.9); HAYB = mat("hayb", "#c8aa5a", rough=1.0)
TRACB = mat("tracb", "#2a5aa8", rough=0.35, metal=0.4); TRACR = mat("tracr", "#c8322d", rough=0.5)
FENCER = mat("fencer", "#b8262a", rough=0.35, metal=0.3)

# --- edge of the village
ETERNIT = mat("eternit", "#7d8a86", rough=0.8); SILOB = mat("silob", "#6f8fb0", rough=0.4, metal=0.5)
COWW = mat("coww", "#f0ece4", rough=1.0); COWMUZZLE = mat("cowmuzzle", "#e0a098", rough=0.9)
COWBLACK = mat("cowblack", "#1c1c20", rough=1.0); COWBROWN = mat("cowbrown", "#8a5230", rough=1.0)
SANDP = mat("sandp", "#d8c080", rough=1.0); PITCHG = mat("pitchg", "#4a8a45", rough=1.0)
STONEG = mat("stoneg", "#9a9a9a", rough=0.8); BLACKGRANITE = mat("blackgranite", "#26262c", rough=0.2, metal=0.2)
CANDLER = mat("candler", "#ff2a1a", em=2.2, ehex="#ff3a22"); CYPRESS = mat("cypress", "#1f4a34", rough=1.0)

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
    if ONLY and filename[:-4] not in ONLY:
        return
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

EYEW = mat("eyew", "#f4f0ea", rough=0.3); PUPIL = mat("pupil", "#18141a", rough=0.2)
LIPS = mat("lips", "#b8605a", rough=0.5); WHITES = mat("whites", "#f2f0ea", rough=0.6)
BROWHAIR = mat("browhair", "#2a1c14", rough=0.9); LENS = mat("lens", "#bfe4f0", rough=0.05, metal=0.2)
FOAM = mat("foam", "#ff7a1a", rough=0.9); BEIGEC = mat("beigec", "#d9c8a0", rough=0.8)

def person(root, shirt, pants, shoe, skin, hair, belly=0.0, slim=1.0):
    """Shared, more natural body (~1.74 m, hip pivot at 0.82): legs with knees, cuffs and shoes; torso with belly,
    shoulders and neck; head with ears, eyes, brows, nose, mouth and cheeks. Detail is drawn on the -Y side (camera side)."""
    hip = 0.82
    for n, y in (("LegL", -0.115 * slim), ("LegR", 0.115 * slim)):
        piv = empty(n, (0, y, hip), root)
        prim("cyl", n + "_thigh", (0, 0, -0.2), (0.25 * slim, 0.24 * slim, 0.42), pants, piv, seg=14)
        prim("sphere", n + "_knee", (0.015, 0, -0.42), (0.22 * slim, 0.21 * slim, 0.18), pants, piv, seg=12)
        prim("cyl", n + "_calf", (0, 0, -0.6), (0.19 * slim, 0.18 * slim, 0.34), pants, piv, seg=14)
        prim("cyl", n + "_cuff", (0, 0, -0.745), (0.215 * slim, 0.2 * slim, 0.05), tone(pants, 0.8), piv, seg=14)
        prim("cube", n + "_shoe", (0.07, 0, -0.775), (0.3, 0.15, 0.08), shoe, piv, bevel=0.03)
        prim("sphere", n + "_toe", (0.21, 0, -0.775), (0.13, 0.15, 0.08), shoe, piv, seg=10)
        prim("cube", n + "_sole", (0.09, 0, -0.812), (0.38, 0.165, 0.035), WHITES, piv, bevel=0.012)
        prim("cube", n + "_tongue", (0.02, 0, -0.73), (0.09, 0.1, 0.06), tone(shoe, 1.1), piv, bevel=0.015)
        for k in range(3):
            prim("cube", n + "_lace", (0.1 + k * 0.035, -0.078 * (1 if y < 0 else 0) if False else 0.0, -0.745 + k * 0.0), (0.012, 0.15, 0.012), WHITES, piv)
    # pelvis, torso with belly, shoulders, neck
    prim("sphere", "Pelvis", (0.0, 0, 0.86), (0.36 + belly * 0.4, 0.4 * slim, 0.3), pants, root, seg=14)
    prim("sphere", "Body", (0.0, 0, 1.13), (0.44 + belly, 0.44 * slim, 0.64), shirt, root, seg=16)
    if belly > 0.01:
        prim("sphere", "belly", (0.1 + belly * 0.3, 0, 0.99), (0.3 + belly * 0.6, 0.38 * slim, 0.3), shirt, root, seg=14)
    prim("cyl", "hem", (0.02, 0, 0.9), (0.4 + belly * 0.9, 0.4 * slim, 0.06), tone(shirt, 0.82), root, seg=18)
    prim("cube", "belt", (0.0, 0, 0.84), (0.36 + belly * 0.8, 0.4 * slim, 0.05), BLACK, root, bevel=0.01)
    prim("cube", "buckle", (0.19 + belly * 0.4, 0, 0.84), (0.03, 0.07, 0.06), BRASS2, root)
    for sy in (-1, 1):
        prim("sphere", "shoulder", (0.0, sy * 0.25 * slim, 1.33), (0.19, 0.18, 0.19), shirt, root, seg=10)
    prim("cyl", "neck", (0.015, 0, 1.47), (0.11, 0.11, 0.1), skin, root, seg=10)
    # head
    hz = 1.6
    prim("sphere", "Head", (0.03, 0, hz), (0.26, 0.23, 0.29), skin, root, seg=18)
    prim("sphere", "jaw", (0.05, 0, hz - 0.1), (0.22, 0.2, 0.14), skin, root, seg=12)
    for sy in (-1, 1):
        prim("sphere", "cheek", (0.08, sy * 0.085, hz - 0.045), (0.1, 0.07, 0.09), skin, root, seg=8)
        prim("sphere", "ear", (-0.005, sy * 0.118, hz - 0.01), (0.05, 0.03, 0.08), skin, root, seg=8)
        prim("sphere", "eyew", (0.125, sy * 0.082, hz + 0.03), (0.06, 0.03, 0.05), EYEW, root, seg=8)
        prim("sphere", "pupil", (0.152, sy * 0.082, hz + 0.03), (0.026, 0.026, 0.034), PUPIL, root, seg=6)
        prim("cube", "brow", (0.135, sy * 0.085, hz + 0.075), (0.05, 0.07, 0.014), BROWHAIR, root, rot=(0, 0, sy * 0.15))
    prim("sphere", "nose", (0.165, 0, hz - 0.01), (0.075, 0.06, 0.08), skin, root, seg=8)
    prim("cube", "mouth", (0.135, 0, hz - 0.085), (0.02, 0.07, 0.012), LIPS, root)

def make_hero():
    """Kája: a plump 1980s nerd with round glasses, a teal knit sweater over a collared shirt, jeans, sneakers,
    a Walkman on his belt and headphones round his neck. Pivots: LegL, LegR, ArmB, GunPivot."""
    root = empty("Hero")
    person(root, SWEATER, JEANS, SHOE, SKIN, HAIR, belly=0.14)
    hz = 1.6
    # sweater: ribbed collar, chest stripes, collared shirt and a red tie
    prim("cyl", "collar", (0.02, 0, 1.44), (0.2, 0.2, 0.04), tone(SWEATER, 0.85), root, seg=14)
    prim("cube", "shirtcollar", (0.1, -0.03, 1.42), (0.12, 0.05, 0.05), WHITES, root, rot=(0, 0.5, 0.3), bevel=0.01)
    prim("cube", "shirtcollar2", (0.1, 0.03, 1.42), (0.12, 0.05, 0.05), WHITES, root, rot=(0, 0.5, -0.3), bevel=0.01)
    prim("cube", "tie", (0.34, 0, 1.17), (0.05, 0.09, 0.4), RED, root, bevel=0.015, rot=(0, -0.1, 0))
    for k, c in enumerate((WHITES, RED)):
        prim("cube", "stripe", (0.0, -0.213, 1.26 - k * 0.07), (0.38, 0.03, 0.035), c, root)
    prim("cube", "pocket", (-0.02, -0.235, 1.02), (0.14, 0.02, 0.1), tone(SWEATER, 0.8), root, bevel=0.01)
    # hair: a brown mop with a fringe
    prim("sphere", "hair", (-0.02, 0, hz + 0.12), (0.31, 0.27, 0.17), HAIR, root, seg=14)
    prim("sphere", "hairb", (-0.1, 0, hz + 0.01), (0.2, 0.25, 0.24), HAIR, root, seg=12)
    prim("cube", "fringe", (0.13, 0, hz + 0.12), (0.09, 0.2, 0.05), HAIR, root, bevel=0.02, rot=(0, -0.3, 0))
    for sy in (-1, 1):
        prim("cube", "sideburn", (0.07, sy * 0.115, hz + 0.0), (0.04, 0.025, 0.1), HAIR, root)
    # round glasses
    prim("torus", "glasses", (0.158, -0.105, hz + 0.03), (0.2, 0.2, 0.2), BLACK, root, rot=(math.radians(90), 0, 0))
    prim("cube", "bridge", (0.17, -0.04, hz + 0.045), (0.02, 0.1, 0.014), BLACK, root)
    prim("cube", "temple", (0.06, -0.118, hz + 0.05), (0.2, 0.012, 0.012), BLACK, root)
    # headphones round the neck, cord to the Walkman
    prim("torus", "headphones", (0.0, 0, 1.45), (0.4, 0.4, 0.4), BLACK, root, rot=(math.radians(90), 0, 0))
    for sy in (-1, 1):
        prim("cyl", "cup", (0.0, sy * 0.2, 1.4), (0.11, 0.11, 0.05), FOAM, root, axis="y", seg=12)
    prim("cube", "walkman", (0.1, -0.265, 0.9), (0.1, 0.05, 0.16), ORANGE, root, bevel=0.015)
    prim("cube", "walkman_btn", (0.1, -0.295, 0.94), (0.05, 0.012, 0.05), NEON_C, root)
    prim("cube", "walkman_clip", (0.1, -0.25, 0.84), (0.03, 0.03, 0.08), STEEL, root)
    tube(root, "cord", (0.05, 1.38), (0.1, 0.99), 0.007, BLACK, y=-0.27)
    # back arm (swings while walking)
    armb = empty("ArmB", (0.0, 0.27, 1.34), root)
    prim("cyl", "arm", (0.0, 0, -0.15), (0.15, 0.15, 0.3), SWEATER, armb, seg=12)
    prim("sphere", "elbow", (0.0, 0, -0.31), (0.14, 0.14, 0.13), SWEATER, armb, seg=10)
    prim("cyl", "forearm", (0.0, 0, -0.43), (0.12, 0.12, 0.24), SWEATER, armb, seg=12)
    prim("cyl", "cuffb", (0.0, 0, -0.55), (0.14, 0.14, 0.04), tone(SWEATER, 0.8), armb, seg=12)
    prim("sphere", "hand", (0.0, 0, -0.62), (0.12, 0.1, 0.13), SKIN, armb, seg=10)
    gp = empty("GunPivot", (0.05, -0.3, 1.3), root)
    make_gun(gp)
    export(root, "hero.glb")

def make_villager(name, shirt, hat, armed, hair=HAIR, skin=SKIN, scarf=None):
    root = empty(name)
    pants = {"cap": mat("trackpants", "#23375a", rough=0.8), "scarf": mat("skirtg", "#4a3f55", rough=0.9), "beret": mat("oldtrou", "#4a4438", rough=0.9)}[hat]
    shoe = {"cap": mat("trainerb", "#d8d8d8", rough=0.6), "scarf": mat("clogs", "#6a3a22", rough=0.7), "beret": mat("boots", "#2a2018", rough=0.6)}[hat]
    person(root, shirt, pants, shoe, skin, hair, belly={"cap": 0.04, "scarf": 0.06, "beret": 0.12}[hat], slim={"cap": 1.0, "scarf": 0.95, "beret": 1.0}[hat])
    hz = 1.6
    if hat == "cap":
        # shell suit: collar, white stripes on sleeves and trousers, silver zip, chest pocket
        prim("cyl", "collar", (0.02, 0, 1.44), (0.19, 0.19, 0.05), tone(shirt, 0.8), root, seg=14)
        prim("cube", "stripe", (0.0, -0.218, 1.12), (0.04, 0.03, 0.6), CREAM, root)
        prim("cube", "legstripe", (0.0, -0.13, 0.5), (0.04, 0.03, 0.8), CREAM, root)
        prim("cube", "zip", (0.222, 0, 1.12), (0.02, 0.03, 0.56), SILVERZ, root)
        prim("cube", "pocket", (-0.02, -0.215, 1.0), (0.15, 0.02, 0.1), tone(shirt, 0.8), root, bevel=0.01)
        prim("sphere", "hairb", (-0.05, 0, hz + 0.03), (0.28, 0.25, 0.24), hair, root, seg=12)
        prim("sphere", "cap", (0.01, 0, hz + 0.095), (0.33, 0.3, 0.2), IRON, root, seg=16)
        prim("cube", "visor", (0.2, 0, hz + 0.075), (0.15, 0.22, 0.02), tone(IRON, 0.8), root, bevel=0.01, rot=(0, 0.25, 0))
        prim("sphere", "capbutton", (0.01, 0, hz + 0.195), (0.035, 0.035, 0.025), IRON, root, seg=6)
    elif hat == "scarf":
        # woman: headscarf with a knot and polka dots, cardigan with buttons, cream apron
        prim("sphere", "scarf", (0.0, 0, hz + 0.1), (0.31, 0.28, 0.2), SCARF, root, seg=14)
        prim("sphere", "scarfback", (-0.1, 0, hz + 0.0), (0.2, 0.27, 0.26), SCARF, root, seg=12)
        prim("sphere", "knot", (-0.14, 0, hz - 0.07), (0.1, 0.1, 0.09), tone(SCARF, 0.85), root, seg=8)
        for dx, dy, dz in ((0.09, -0.12, 0.21), (-0.04, -0.14, 0.18), (0.14, -0.04, 0.22), (0.0, -0.1, 0.25), (-0.12, -0.11, 0.12), (0.06, -0.14, 0.13)):
            prim("sphere", "dot", (dx, dy, hz + dz - 0.02), (0.04, 0.03, 0.04), CREAM, root, seg=6)
        prim("cube", "apron", (0.0, -0.205, 0.78), (0.4, 0.035, 0.5), CREAM, root, bevel=0.02)
        prim("cube", "apronpocket", (0.02, -0.228, 0.7), (0.2, 0.02, 0.14), tone(CREAM, 0.85), root, bevel=0.01)
        prim("cube", "apronstrap", (0.0, -0.2, 1.1), (0.04, 0.03, 0.34), CREAM, root, rot=(0, 0, 0.0))
        for k in range(4):
            prim("sphere", "button", (0.215, 0, 1.28 - k * 0.1), (0.03, 0.03, 0.03), CREAM, root, seg=6)
        prim("sphere", "earring", (0.0, -0.125, hz - 0.07), (0.025, 0.025, 0.025), BRASS2, root, seg=6)
    else:
        # old man: flat beret, white hair, moustache, braces over a shirt, rolled sleeves, glasses
        for sy in (-1, 1):
            prim("sphere", "hairside", (-0.02, sy * 0.115, hz + 0.02), (0.1, 0.07, 0.13), hair, root, seg=8)
            prim("cube", "brace", (0.08, sy * 0.15, 1.12), (0.05, 0.035, 0.6), BLANKET, root, bevel=0.01)
        prim("sphere", "beret", (0.0, 0.02, hz + 0.11), (0.37, 0.33, 0.15), BERET, root, seg=14)
        prim("sphere", "nub", (0.0, 0.02, hz + 0.19), (0.04, 0.04, 0.04), BERET, root, seg=6)
        prim("cube", "stache", (0.168, 0, hz - 0.06), (0.05, 0.17, 0.035), hair, root, bevel=0.012)
        prim("torus", "glasses", (0.16, -0.098, hz + 0.03), (0.17, 0.17, 0.17), DARK, root, rot=(math.radians(90), 0, 0))
        prim("cube", "vest", (0.02, -0.215, 1.1), (0.3, 0.02, 0.4), tone(shirt, 0.7), root, bevel=0.02)
        prim("sphere", "bignose", (0.175, 0, hz - 0.015), (0.09, 0.07, 0.1), skin, root, seg=8)
        prim("cube", "collar", (0.03, 0, 1.43), (0.1, 0.2, 0.05), CREAM, root, bevel=0.01)
    if armed:
        # armed neighbours: gun arm at the shoulder, break-action gun along +X (stock and barrel are rescaled in game)
        gp = empty("GunPivot", (0.05, -0.27, 1.3), root)
        prim("cyl", "arm", (0.17, 0, 0), (0.14, 0.14, 0.34), shirt, gp, axis="x", seg=12)
        prim("cyl", "cuff", (0.35, 0, 0), (0.12, 0.12, 0.04), tone(shirt, 0.8), gp, axis="x", seg=12)
        prim("sphere", "hand", (0.4, 0, 0), (0.12, 0.1, 0.11), skin, gp, seg=8)
        prim("cube", "stock", (0.45, 0, -0.05), (0.5, 0.08, 0.13), WOOD, gp, bevel=0.03)
        prim("cube", "lock", (0.62, 0, 0.01), (0.12, 0.09, 0.07), BRASS2, gp, bevel=0.01)
        prim("cube", "guard", (0.52, 0, -0.08), (0.1, 0.07, 0.015), DSTEEL, gp)
        prim("cyl", "barrel", (0.95, 0, 0.03), (0.06, 0.06, 0.7), IRON, gp, axis="x", seg=10)
        prim("cube", "band", (0.92, 0, 0.03), (0.04, 0.09, 0.09), BRASS2, gp)
        prim("cube", "sight", (1.28, 0, 0.075), (0.02, 0.02, 0.025), BRASS2, gp)
    armb = empty("ArmB", (0.0, 0.27, 1.34), root)
    prim("cyl", "arm", (0.0, 0, -0.15), (0.14, 0.14, 0.3), shirt, armb, seg=12)
    prim("sphere", "elbow", (0.0, 0, -0.31), (0.13, 0.13, 0.12), shirt, armb, seg=10)
    prim("cyl", "forearm", (0.0, 0, -0.43), (0.115, 0.115, 0.24), shirt, armb, seg=12)
    prim("sphere", "hand", (0.0, 0, -0.58), (0.11, 0.09, 0.12), skin, armb, seg=10)
    if not armed:
        # an unarmed neighbour keeps both arms down, slightly forward
        for n, y in (("ArmL", -0.27), ("ArmR", 0.27)):
            a = empty(n, (0, y, 1.34), root)
            prim("cyl", n + "_a", (0.04, 0, -0.17), (0.14, 0.14, 0.34), shirt, a, rot=(0, math.radians(-12), 0), seg=12)
            prim("cyl", n + "_f", (0.1, 0, -0.45), (0.115, 0.115, 0.26), shirt, a, rot=(0, math.radians(-12), 0), seg=12)
            prim("sphere", n + "_h", (0.13, 0, -0.62), (0.11, 0.09, 0.12), skin, a, seg=10)
    root.scale = (0.96, 0.96, 0.96)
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

# ---------------------------------------------------------------- props (street)
# Surface rules: painted/bare metal, varnish and glass are glossy (low roughness and/or metallic,
# which the game renders with real reflections); wood, burlap, brick, concrete and foliage stay matt.

def make_crate(name="crate", s=1.0, m=WOOD):
    root = empty(name)
    n = 4
    prim("cube", "core", (0, 0, s / 2), (s, s, s), DWOOD, root, bevel=0.03 * s)
    for i in range(n):
        z = s * (i + 0.5) / n
        prim("cube", "plank", (0, -s / 2 - 0.012, z), (s * 0.97, 0.035, s / n * 0.88), m if i % 2 else WOODB, root, bevel=0.01)
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim("cube", "post", (sx * (s / 2 - 0.05), sy * (s / 2 - 0.05), s / 2), (0.1, 0.1, s + 0.02), DWOOD, root, bevel=0.01)
    # diagonal brace, stencil label and steel corner brackets with rivets
    prim("cube", "brace", (0, -s / 2 - 0.04, s / 2), (s * 1.12, 0.035, 0.09 * s), DWOOD, root, rot=(0, math.radians(41), 0))
    prim("cube", "stencil", (-0.12 * s, -s / 2 - 0.058, 0.72 * s), (0.34 * s, 0.012, 0.15 * s), CREAM, root)
    prim("cube", "stencilbar", (-0.12 * s, -s / 2 - 0.066, 0.72 * s), (0.28 * s, 0.01, 0.04 * s), RED, root)
    for sx in (-1, 1):
        for zz in (0.09 * s, s - 0.09 * s):
            prim("cube", "bracket", (sx * (s / 2 - 0.09 * s), -s / 2 - 0.05, zz), (0.17 * s, 0.03, 0.17 * s), STEEL, root, bevel=0.008)
            prim("sphere", "rivet", (sx * (s / 2 - 0.09 * s), -s / 2 - 0.07, zz), (0.04 * s, 0.03, 0.04 * s), STEEL, root, seg=8)
    export(root, name + ".glb")

def make_barrel():
    root = empty("barrel")
    prim("cyl", "b", (0, 0, 0.45), (0.7, 0.7, 0.9), DRUM, root, seg=24)
    for z in (0.1, 0.45, 0.8):
        prim("cyl", "rib", (0, 0, z), (0.735, 0.735, 0.05), DSTEEL, root, seg=24)
    prim("cyl", "rim", (0, 0, 0.9), (0.72, 0.72, 0.04), STEEL, root, seg=24)
    prim("cyl", "lid", (0, 0, 0.915), (0.62, 0.62, 0.02), DSTEEL, root, seg=24)
    prim("cyl", "bung", (0.15, 0.08, 0.94), (0.11, 0.11, 0.05), BRASS2, root, seg=10)
    prim("cyl", "bung2", (-0.18, -0.12, 0.94), (0.08, 0.08, 0.04), BRASS2, root, seg=10)
    prim("cube", "label", (0, -0.355, 0.5), (0.3, 0.02, 0.22), HAZARD, root, bevel=0.005)
    prim("cube", "labelstripe", (0, -0.366, 0.5), (0.3, 0.01, 0.05), BLACK, root, rot=(0, math.radians(20), 0))
    for px, pz, sx, sz in ((0.22, 0.2, 0.2, 0.12), (-0.26, 0.7, 0.16, 0.14), (0.3, 0.62, 0.12, 0.1), (-0.1, 0.12, 0.2, 0.08)):
        prim("sphere", "rust", (px, -0.335, pz), (sx, 0.03, sz), RUSTM, root, seg=8)
    export(root, "barrel.glb")

def make_sandbags():
    root = empty("sandbags")
    rows = [(0.0, 5), (0.38, 4), (0.76, 3)]
    tones = [BURLAP_A, BURLAP_B, BURLAP_C]
    k = 0
    for z, n in rows:
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.62
            b = prim("sphere", "bag", (x, 0, z + 0.2), (0.7, 0.7, 0.42), tones[k % 3], root, seg=12)
            prim("cube", "seam", (x, -0.3, z + 0.3), (0.5, 0.02, 0.02), DWOOD, root, rot=(0, 0, math.radians(8 * (k % 3 - 1))))
            if i in (0, n - 1):
                prim("cone", "tie", (x + (0.38 if i else -0.38), 0, z + 0.22), (0.12, 0.12, 0.16), tones[(k + 1) % 3], root, axis="x", seg=8)
            k += 1
    for sx in (-1, 1):
        prim("cyl", "stake", (sx * 0.95, 0.45, 0.65), (0.1, 0.1, 1.3), WOOD, root, seg=6)
        prim("cone", "stakeTip", (sx * 0.95, 0.45, 1.35), (0.1, 0.1, 0.18), WOOD, root, seg=6)
    # corrugated steel sheet behind the bags
    for i in range(13):
        x = -0.9 + i * 0.15
        prim("cube", "ridge", (x, 0.5 + (0.02 if i % 2 else -0.02), 0.45), (0.08, 0.05, 0.7), STEEL if i % 3 else RUSTSTEEL, root)
    # barbed wire along the top
    prim("cyl", "wire", (0, 0.2, 1.25), (0.018, 0.018, 1.9), DSTEEL, root, axis="x", seg=6)
    for i in range(10):
        prim("cone", "barb", (-0.85 + i * 0.19, 0.2, 1.28), (0.05, 0.05, 0.1), DSTEEL, root, seg=4)
    # helmet and ammo box on the bags
    prim("sphere", "helmet", (-0.7, -0.05, 1.08), (0.34, 0.34, 0.2), OLIVE, root, seg=14)
    prim("cube", "ammo", (0.55, -0.02, 1.1), (0.34, 0.2, 0.2), OLIVE, root, bevel=0.02)
    prim("cube", "latch", (0.55, -0.13, 1.12), (0.08, 0.02, 0.06), BRASS2, root)
    export(root, "sandbags.glb")

def make_barricade_planks():
    root = empty("planks")
    rnd = random.Random(7)
    for i, z in enumerate((0.15, 0.5, 0.85)):
        ln = 2.6 - rnd.random() * 0.25
        prim("cube", "plank", (0.05 * (i - 1) + rnd.uniform(-0.05, 0.05), 0, z), (ln, 0.16, 0.3), WOOD if i != 1 else WOODB, root, bevel=0.03,
             rot=(0, math.radians(rnd.uniform(-1.5, 1.5)), 0))
        prim("cube", "crack", (rnd.uniform(-0.8, 0.8), -0.085, z), (0.02, 0.01, 0.26), DWOOD, root)
        for nx in (-1.15, 1.15):
            prim("cyl", "nail", (nx, -0.09, z + 0.07), (0.03, 0.03, 0.025), STEEL, root, axis="y", seg=6)
    for x in (-1.1, 1.1):
        prim("cube", "post", (x, 0.12, 0.6), (0.16, 0.16, 1.2), DWOOD, root, bevel=0.03)
        prim("cube", "postcap", (x, 0.12, 1.22), (0.2, 0.2, 0.05), WOODB, root, bevel=0.01)
    prim("cube", "cross", (0, -0.1, 0.55), (2.4, 0.06, 0.12), DSTEEL, root, rot=(0, math.radians(18), 0))
    for bx in (-0.5, 0.0, 0.5):
        prim("sphere", "bolt", (bx, -0.14, 0.55 - bx * 0.32), (0.05, 0.03, 0.05), STEEL, root, seg=8)
    # hazard tape and a hand-painted STOP sign
    for i in range(10):
        prim("cube", "tape", (-1.0 + i * 0.22, -0.11, 1.0 + 0.0), (0.11, 0.012, 0.07), HAZARD if i % 2 else BLACK, root)
    prim("cyl", "stop", (0.75, -0.12, 0.62), (0.34, 0.34, 0.02), SIGNRED, root, axis="y", seg=8)
    prim("cube", "stopbar", (0.75, -0.135, 0.62), (0.22, 0.01, 0.06), CREAM, root)
    prim("cyl", "tire", (-1.55, -0.1, 0.32), (0.64, 0.64, 0.24), BLACK, root, axis="y", seg=16)
    prim("cyl", "tirehub", (-1.55, -0.23, 0.32), (0.28, 0.28, 0.03), STEEL, root, axis="y", seg=10)
    export(root, "planks.glb")

def make_fence():
    root = empty("fence")
    rnd = random.Random(3)
    for i in range(5):
        h = 1.0 - (0.12 if i == 2 else 0.0)
        m = PAINTW if i % 2 else PAINTWB
        prim("cube", "slat", (-0.9 + i * 0.45, 0, h / 2), (0.2, 0.06, h), m, root, bevel=0.015, rot=(0, 0, math.radians(rnd.uniform(-1.2, 1.2))))
        prim("cone", "tip", (-0.9 + i * 0.45, 0, h + 0.06), (0.28, 0.085, 0.16), m, root, seg=4, rot=(0, 0, math.radians(45)))
        for z in (0.3, 0.75):
            prim("cyl", "nail", (-0.9 + i * 0.45, -0.035, z), (0.025, 0.025, 0.02), STEEL, root, axis="y", seg=6)
    prim("cube", "rail", (0, 0.05, 0.3), (2.1, 0.06, 0.1), DWOOD, root)
    prim("cube", "rail2", (0, 0.05, 0.75), (2.1, 0.06, 0.1), DWOOD, root)
    for x in (-1.08, 1.08):
        prim("cube", "post", (x, 0.04, 0.55), (0.12, 0.12, 1.1), DWOOD, root, bevel=0.02)
        prim("cube", "postcap", (x, 0.04, 1.12), (0.16, 0.16, 0.04), STEEL, root, bevel=0.01)
    export(root, "fence.glb")

def car_wheels(root, xs, y_side, R=0.32):
    for x in xs:
        for sy in (-1, 1):
            prim("cyl", "arch", (x, sy * 0.78, 0.34), (0.74, 0.74, 0.2), DARK, root, axis="y", seg=16)
            prim("cyl", "wheel", (x, sy * 0.8, R), (0.62, 0.62, 0.22), BLACK, root, axis="y", seg=16)
            prim("cyl", "rim", (x, sy * 0.915, R), (0.4, 0.4, 0.03), STEEL, root, axis="y", seg=16)
            prim("cyl", "capr", (x, sy * 0.935, R), (0.34, 0.34, 0.02), tone(STEEL, 0.75), root, axis="y", seg=16)
            prim("cyl", "hub", (x, sy * 0.95, R), (0.1, 0.1, 0.03), CHROME, root, axis="y", seg=8)
            for k in range(4):
                a = k * math.pi / 2 + 0.4
                prim("cube", "slot", (x + math.cos(a) * 0.12, sy * 0.94, R + math.sin(a) * 0.12), (0.05, 0.02, 0.05), DARK, root)

def make_skoda(name, body_mat):
    """Skoda 120-style notchback sedan: rear-engine, boxy three-box body, black plastic bumpers,
    rectangular headlamps and orange indicators, hub-capped steel wheels."""
    root = empty(name)
    B = body_mat
    prim("cube", "lower", (0, 0, 0.55), (3.7, 1.62, 0.58), B, root, bevel=0.1)
    prim("cube", "hood", (1.15, 0, 0.86), (1.2, 1.5, 0.1), B, root, bevel=0.04, rot=(0, math.radians(-3), 0))
    prim("cube", "trunk", (-1.4, 0, 0.9), (0.9, 1.5, 0.14), B, root, bevel=0.04)
    prim("cube", "cabin", (-0.2, 0, 1.15), (1.55, 1.42, 0.5), B, root, bevel=0.1)
    prim("cube", "roof", (-0.2, 0, 1.42), (1.35, 1.34, 0.06), B, root, bevel=0.03)
    prim("cube", "windshield", (0.58, 0, 1.17), (0.05, 1.3, 0.46), CGLASS, root, rot=(0, math.radians(-28), 0))
    prim("cube", "rearglass", (-0.98, 0, 1.15), (0.05, 1.26, 0.42), CGLASS, root, rot=(0, math.radians(30), 0))
    for sy in (-1, 1):
        prim("cube", "sideglass", (-0.2, sy * 0.715, 1.18), (1.3, 0.03, 0.34), CGLASS, root)
        prim("cube", "bpillar", (-0.18, sy * 0.72, 1.18), (0.07, 0.05, 0.36), DARK, root)
        prim("cube", "seamF", (0.52, sy * 0.822, 0.62), (0.015, 0.015, 0.4), DARK, root)
        prim("cube", "seamB", (-0.82, sy * 0.822, 0.62), (0.015, 0.015, 0.4), DARK, root)
        prim("cube", "handle", (0.3, sy * 0.835, 0.78), (0.14, 0.03, 0.03), CHROME, root)
        prim("cube", "handle2", (-0.55, sy * 0.835, 0.78), (0.14, 0.03, 0.03), CHROME, root)
        prim("cube", "mirror", (0.62, sy * 0.88, 1.0), (0.1, 0.1, 0.07), DARK, root, bevel=0.02)
        prim("cube", "sill", (0, sy * 0.82, 0.27), (3.0, 0.03, 0.08), DARK, root)
    # black plastic bumpers with rubber strips, grille and rectangular lamps
    prim("cube", "bumperF", (1.84, 0, 0.34), (0.18, 1.7, 0.2), PLASTIC, root, bevel=0.05)
    prim("cube", "bumperB", (-1.84, 0, 0.34), (0.18, 1.7, 0.2), PLASTIC, root, bevel=0.05)
    prim("cube", "grille", (1.85, 0, 0.62), (0.04, 0.7, 0.16), DARK, root)
    for i in range(3):
        prim("cube", "slat", (1.87, 0, 0.58 + i * 0.05), (0.02, 0.66, 0.012), CHROME, root)
    prim("cube", "badge", (1.88, 0, 0.74), (0.02, 0.1, 0.05), REDF, root)
    for sy in (-1, 1):
        prim("cube", "headlamp", (1.84, sy * 0.58, 0.68), (0.06, 0.3, 0.17), tone(GLASS, 1.0), root, bevel=0.02)
        prim("cube", "headrim", (1.83, sy * 0.58, 0.68), (0.05, 0.34, 0.2), CHROME, root, bevel=0.02)
        prim("cube", "indicator", (1.85, sy * 0.82, 0.55), (0.05, 0.12, 0.07), ORANGE, root)
        prim("cube", "tail", (-1.86, sy * 0.62, 0.7), (0.05, 0.34, 0.14), EYE_R, root, bevel=0.015)
        prim("cube", "tailind", (-1.86, sy * 0.62, 0.58), (0.05, 0.34, 0.06), ORANGE, root)
    prim("cube", "plateF", (1.95, 0, 0.3), (0.02, 0.44, 0.1), CREAM, root)
    prim("cube", "plateB", (-1.95, 0, 0.42), (0.02, 0.44, 0.1), CREAM, root)
    prim("cube", "csbadge", (-1.9, 0.5, 0.82), (0.02, 0.1, 0.05), CHROME, root)
    prim("cyl", "antenna", (-0.9, 0.6, 1.5), (0.02, 0.02, 0.8), CHROME, root, seg=6)
    prim("cube", "roofrack", (-0.2, 0, 1.47), (1.1, 1.1, 0.025), DSTEEL, root)
    car_wheels(root, (-1.2, 1.2), 0.8)
    export(root, name + ".glb")

def make_trabant(name, body_mat):
    """Trabant 601-style: tiny, upright, flat panels, duroplast body, round headlamps, chrome strips."""
    root = empty(name)
    B = body_mat
    prim("cube", "lower", (0, 0, 0.58), (3.55, 1.6, 0.62), B, root, bevel=0.07)
    prim("cube", "hood", (1.1, 0, 0.92), (1.25, 1.5, 0.08), B, root, bevel=0.03)
    prim("cube", "cabin", (-0.35, 0, 1.2), (1.9, 1.46, 0.6), B, root, bevel=0.07)
    prim("cube", "roof", (-0.35, 0, 1.5), (1.8, 1.4, 0.05), B, root, bevel=0.03)
    prim("cube", "windshield", (0.62, 0, 1.2), (0.05, 1.34, 0.54), CGLASS, root, rot=(0, math.radians(-12), 0))
    prim("cube", "rearglass", (-1.28, 0, 1.2), (0.05, 1.3, 0.5), CGLASS, root, rot=(0, math.radians(8), 0))
    for sy in (-1, 1):
        prim("cube", "sideglass", (-0.35, sy * 0.735, 1.22), (1.6, 0.03, 0.42), CGLASS, root)
        prim("cube", "pillar", (-0.55, sy * 0.74, 1.22), (0.07, 0.05, 0.46), B, root)
        prim("cube", "pillar2", (0.15, sy * 0.74, 1.22), (0.06, 0.05, 0.46), B, root)
        prim("cube", "chromestrip", (0, sy * 0.81, 0.5), (3.2, 0.02, 0.025), CHROME, root)
        prim("cube", "handle", (0.35, sy * 0.82, 0.83), (0.12, 0.03, 0.03), CHROME, root)
        prim("cube", "mirror", (0.5, sy * 0.88, 1.05), (0.08, 0.1, 0.07), CHROME, root, bevel=0.02)
        prim("cyl", "headlamp", (1.76, sy * 0.55, 0.72), (0.3, 0.3, 0.06), tone(GLASS, 1.0), root, axis="x", seg=14)
        prim("cyl", "headrim", (1.74, sy * 0.55, 0.72), (0.34, 0.34, 0.05), CHROME, root, axis="x", seg=14)
        prim("cube", "tail", (-1.79, sy * 0.6, 0.72), (0.05, 0.24, 0.2), EYE_R, root, bevel=0.015)
        prim("cube", "indicator", (1.78, sy * 0.78, 0.5), (0.04, 0.1, 0.07), ORANGE, root)
        prim("cube", "overrider", (1.95, sy * 0.4, 0.38), (0.08, 0.05, 0.22), CHROME, root, bevel=0.015)
        prim("cube", "overriderB", (-1.95, sy * 0.4, 0.38), (0.08, 0.05, 0.22), CHROME, root, bevel=0.015)
    prim("cube", "bumperF", (1.82, 0, 0.36), (0.1, 1.64, 0.12), CHROME, root, bevel=0.03)
    prim("cube", "bumperB", (-1.82, 0, 0.36), (0.1, 1.64, 0.12), CHROME, root, bevel=0.03)
    prim("cube", "grille", (1.78, 0, 0.6), (0.03, 0.5, 0.12), DARK, root)
    prim("cube", "badge", (1.79, 0, 0.8), (0.02, 0.2, 0.05), CHROME, root)
    prim("cube", "plateB", (-1.82, 0, 0.5), (0.02, 0.42, 0.1), CREAM, root)
    prim("cube", "exhaust", (-1.9, -0.45, 0.22), (0.1, 0.1, 0.1), CHROME, root)
    prim("cube", "roofbox", (-0.35, 0, 1.55), (1.0, 0.9, 0.12), tone(B, 0.8), root, bevel=0.03)
    car_wheels(root, (-1.15, 1.15), 0.8, 0.31)
    export(root, name + ".glb")

def shingles(root, center, size_x, length, ang, mat, rows=9, thick=0.05):
    """Rows of shingles on a tilted roof slab. ang = slab rotation about X (radians)."""
    u = (0, math.cos(ang), math.sin(ang))
    v = (0, -math.sin(ang), math.cos(ang))
    step = length / rows
    for k in range(rows):
        t = (k - (rows - 1) / 2) * step
        c = tuple(center[i] + u[i] * t + v[i] * 0.095 for i in range(3))
        prim("cube", "shingle", c, (size_x, step * 0.96, thick), mat if k % 2 else tone(mat, 0.82), root, bevel=0.008, rot=(ang, 0, 0))

def window_dressing(root, x, cz=1.8, curtain=CURT, flowers=True):
    # curtains at the sides of the lit glass, rod, and a planter on the sill
    for sx in (-1, 1):
        prim("cube", "curtain", (x + sx * 0.46, -0.105, cz), (0.22, 0.03, 1.38), curtain, root, bevel=0.01)
    prim("cyl", "rod", (x, -0.115, cz + 0.76), (0.025, 0.025, 1.3), BRASS2, root, axis="x", seg=8)
    if flowers:
        prim("cube", "planter", (x, -0.2, cz - 0.72), (1.3, 0.16, 0.14), tone(WOOD, 0.7), root, bevel=0.02)
        rnd = random.Random(int(x * 10) + 5)
        for i in range(8):
            fx = x - 0.55 + i * 0.157
            prim("sphere", "leaf", (fx, -0.2, cz - 0.6), (0.13, 0.1, 0.14), LEAF, root, seg=6)
            prim("sphere", "flower", (fx + rnd.uniform(-0.03, 0.03), -0.22, cz - 0.51), (0.07, 0.05, 0.07), rnd.choice([PINKF, YELLOWF, REDF]), root, seg=6)

def make_house(name, wall, roof, gable=True, chimney=True, antenna=True, floors=1):
    """Origin: bottom-front-center. Body extends toward +Y (back). 6 wide, 3 deep, walls 3.2 high (+3.0 per extra floor)."""
    root = empty(name)
    W, D = 6.0, 3.0
    H = 3.2 + 3.0 * (floors - 1)
    siding = tone(wall, 0.9)
    trim = tone(wall, 0.78)
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.04)
    # clapboard siding, corner boards, foundation
    z = 0.5
    while z < H - 0.05:
        prim("cube", "siding", (0, -0.018, z), (W - 0.1, 0.03, 0.05), siding, root)
        z += 0.2
    for sx in (-1, 1):
        prim("cube", "corner", (sx * (W / 2 - 0.06), -0.04, H / 2 + 0.15), (0.14, 0.1, H - 0.3), trim, root, bevel=0.01)
    prim("cube", "base", (0, D / 2 - 0.05, 0.15), (W + 0.15, D + 0.1, 0.3), CONCRETE, root, bevel=0.03)
    for i in range(12):
        prim("cube", "block", (-2.75 + i * 0.5, -0.1, 0.15), (0.02, 0.02, 0.28), tone(CONCRETE, 0.7), root)
    # roof: two tilted slabs with shingle rows, ridge cap, gutter and downspout
    for sgn in (-1, 1):
        ang = math.radians(-sgn * 30)
        c = (0, D / 2 + sgn * 0.87, H + 0.1)
        prim("cube", "roof", c, (W + 0.5, 2.0, 0.15), roof, root, bevel=0.03, rot=(ang, 0, 0))
        shingles(root, c, W + 0.52, 2.0, ang, roof)
    prim("cyl", "ridge", (0, D / 2, H + 0.72), (0.16, 0.16, W + 0.55), tone(roof, 0.6), root, axis="x", seg=8)
    prim("cyl", "gutter", (0, -0.27, H - 0.36), (0.1, 0.1, W + 0.5), STEEL, root, axis="x", seg=10)
    prim("cyl", "downspout", (W / 2 + 0.22, -0.2, (H - 0.36) / 2 + 0.15), (0.07, 0.07, H - 0.5), STEEL, root, seg=8)
    prim("cube", "gable", (0, 0.05, H + 0.3), (W, 0.06, 0.7), wall, root)
    prim("cyl", "atticvent", (0, -0.0, H + 0.4), (0.4, 0.4, 0.05), FRAME, root, axis="y", seg=16)
    prim("cyl", "atticglass", (0, -0.03, H + 0.4), (0.3, 0.3, 0.04), GLASS, root, axis="y", seg=16)
    # door with recessed panels, knob, step, porch light and canopy
    prim("cube", "door", (2.1, -0.04, 1.0), (1.0, 0.1, 2.0), DWOOD, root, bevel=0.03)
    prim("cube", "doorframe", (2.1, -0.02, 1.05), (1.2, 0.06, 2.15), FRAME, root, bevel=0.02)
    for pz in (0.55, 1.45):
        prim("cube", "panel", (2.1, -0.1, pz), (0.7, 0.03, 0.62 if pz < 1 else 0.7), tone(DWOOD, 1.3), root, bevel=0.01)
    prim("sphere", "knob", (1.7, -0.12, 1.0), (0.09, 0.09, 0.09), BRASS2, root, seg=10)
    prim("cube", "keyplate", (1.7, -0.1, 1.0), (0.06, 0.02, 0.2), BRASS2, root)
    prim("cube", "step", (2.1, -0.48, 0.08), (1.5, 0.7, 0.16), CONCRETE, root, bevel=0.02)
    prim("cube", "canopy", (2.1, -0.4, 2.25), (1.6, 0.9, 0.08), tone(roof, 0.8), root, bevel=0.02, rot=(math.radians(8), 0, 0))
    prim("sphere", "porchlight", (3.0 - 0.15, -0.1, 2.0), (0.14, 0.14, 0.16), GLASS, root, seg=8)
    prim("cube", "number", (2.1, -0.09, 2.18), (0.3, 0.02, 0.12), STEEL, root)
    for x in (-1.9, 0.0):
        prim("cube", "winframe", (x, -0.02, 1.8), (1.4, 0.06, 1.7), FRAME, root, bevel=0.03)
        prim("cube", "winglass", (x, -0.07, 1.8), (1.15, 0.05, 1.45), GLASS, root)
        prim("cube", "sill", (x, -0.3, 0.98), (1.7, 0.6, 0.12), WOOD, root, bevel=0.03)
        prim("cube", "winbar", (x, -0.11, 1.8), (0.06, 0.04, 1.45), FRAME, root)
        prim("cube", "winbar2", (x, -0.11, 1.8), (1.15, 0.04, 0.06), FRAME, root)
        window_dressing(root, x)
    # upper floors: a belt course and a row of three windows per floor
    for fl in range(1, floors):
        cz = 1.8 + 3.0 * fl
        prim("cube", "beltcourse", (0, -0.04, 3.0 * fl + 0.06), (W + 0.12, 0.1, 0.16), trim, root, bevel=0.02)
        for x in (-1.9, 0.0, 1.9):
            prim("cube", "winframe", (x, -0.02, cz), (1.4, 0.06, 1.7), FRAME, root, bevel=0.03)
            prim("cube", "winglass", (x, -0.07, cz), (1.15, 0.05, 1.45), GLASS, root)
            prim("cube", "sill", (x, -0.3, cz - 0.82), (1.7, 0.6, 0.12), WOOD, root, bevel=0.03)
            prim("cube", "winbar", (x, -0.11, cz), (0.06, 0.04, 1.45), FRAME, root)
            prim("cube", "winbar2", (x, -0.11, cz), (1.15, 0.04, 0.06), FRAME, root)
            window_dressing(root, x, cz)
    # mailbox on a post, glossy red enamel
    prim("cube", "mailpost", (-3.55, -0.75, 0.55), (0.1, 0.1, 1.1), DWOOD, root)
    prim("cube", "mailbox", (-3.55, -0.75, 1.2), (0.5, 0.26, 0.28), PAINTRED, root, bevel=0.06)
    prim("cube", "flag", (-3.4, -0.9, 1.3), (0.03, 0.03, 0.2), YELLOWF, root)
    if chimney:
        for k in range(10):
            prim("cube", "brick", (-2.0, D / 2 + 0.6, H + 0.45 + k * 0.14), (0.6, 0.6, 0.135), BRICK if k % 2 else tone(BRICK, 0.85), root, bevel=0.01)
        prim("cube", "chimcap", (-2.0, D / 2 + 0.6, H + 1.88), (0.74, 0.74, 0.1), CONCRETE, root, bevel=0.02)
        prim("cyl", "flue", (-2.0, D / 2 + 0.6, H + 2.0), (0.22, 0.22, 0.2), DSTEEL, root, seg=10)
    if antenna:
        prim("cyl", "mast", (1.6, D / 2, H + 1.6), (0.07, 0.07, 2.2), STEEL, root)
        for i, zz in enumerate((H + 2.2, H + 1.8, H + 1.4)):
            prim("cube", "arm", (1.6, D / 2, zz), (0.04, 0.9 - i * 0.2, 0.04), STEEL, root)
            for yy in (-0.3, 0.0, 0.3):
                prim("cube", "elem", (1.6, D / 2 + yy * (0.9 - i * 0.2) * 1.4, zz), (0.5 - i * 0.1, 0.02, 0.02), STEEL, root)
        prim("sphere", "blink", (1.6, D / 2, H + 2.75), (0.12, 0.12, 0.12), EYE_R, root)
    export(root, name + ".glb")

def make_house_flat(name, wall, trim):
    """Flat-roof shop/pub with an awning. Origin: bottom-front-center."""
    root = empty(name)
    W, D, H = 6.0, 3.0, 3.0
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.04)
    # brick plinth with mortar lines
    prim("cube", "plinth", (0, -0.02, 0.45), (W, 0.06, 0.9), BRICK, root)
    for k in range(6):
        prim("cube", "mortar", (0, -0.055, 0.1 + k * 0.15), (W, 0.01, 0.02), CONCRETE, root)
    prim("cube", "roof", (0, D / 2, H + 0.1), (W + 0.3, D + 0.3, 0.25), trim, root, bevel=0.04)
    prim("cube", "coping", (0, -0.1, H + 0.3), (W + 0.4, 0.12, 0.14), CONCRETE, root, bevel=0.02)
    # door with glass pane and push bar
    prim("cube", "door", (-2.0, -0.04, 1.0), (1.0, 0.1, 2.0), DWOOD, root, bevel=0.03)
    prim("cube", "doorglass", (-2.0, -0.1, 1.35), (0.65, 0.03, 1.0), GLASS, root)
    prim("cyl", "pushbar", (-1.65, -0.14, 1.0), (0.04, 0.04, 0.6), STEEL, root, axis="x", rot=(0, 0, 0), seg=8)
    prim("cube", "doorstep", (-2.0, -0.4, 0.07), (1.4, 0.6, 0.14), CONCRETE, root, bevel=0.02)
    # striped awning
    for i in range(12):
        prim("cube", "awning", (-1.1 + i * 0.3, -0.5, 2.7), (0.3, 1.1, 0.12), RED if i % 2 else FRAME, root, bevel=0.01, rot=(math.radians(12), 0, 0))
    prim("cube", "valance", (0.6, -1.0, 2.55), (3.6, 0.04, 0.22), RED, root, bevel=0.01)
    for x in (0.0, 1.9):
        prim("cube", "winframe", (x, -0.02, 1.8), (1.4, 0.06, 1.7), FRAME, root, bevel=0.03)
        prim("cube", "winglass", (x, -0.07, 1.8), (1.15, 0.05, 1.45), GLASS, root)
        prim("cube", "sill", (x, -0.3, 0.98), (1.7, 0.6, 0.12), WOOD, root, bevel=0.03)
        # shop display: bottles and boxes behind the glass
        for i in range(4):
            prim("cyl", "bottle", (x - 0.4 + i * 0.27, -0.12, 1.32), (0.07, 0.07, 0.28), BOTTLE if i % 2 else AMBERGL, root, seg=8)
        prim("cube", "dispbox", (x + 0.1, -0.12, 1.1), (0.3, 0.08, 0.16), CREAM, root, bevel=0.01)
    prim("cube", "opensign", (1.9, -0.13, 2.35), (0.5, 0.03, 0.16), NEON_C, root)
    prim("cube", "sign", (0.0, -0.1, 3.5), (3.2, 0.12, 0.6), DARK, root, bevel=0.03)
    prim("cube", "signneon", (0.0, -0.18, 3.5), (2.9, 0.04, 0.3), NEON_M, root)
    for sx in (-1.4, 0.0, 1.4):
        prim("cube", "signarm", (sx, -0.2, 3.85), (0.05, 0.28, 0.05), STEEL, root)
        prim("cone", "signlamp", (sx, -0.34, 3.85), (0.16, 0.16, 0.12), STEEL, root, seg=10)
    # roof gear: AC unit with fan, dish, drain pipe
    prim("cube", "ac", (1.8, D / 2, H + 0.5), (1.0, 0.7, 0.55), LMETAL, root, bevel=0.03)
    prim("cyl", "acfan", (1.8, D / 2 - 0.36, H + 0.5), (0.4, 0.4, 0.03), DSTEEL, root, axis="y", seg=12)
    prim("cyl", "mast", (-2.2, D / 2, H + 1.2), (0.07, 0.07, 2.2), STEEL, root)
    prim("sphere", "dish", (-2.2, D / 2 - 0.3, H + 2.1), (0.9, 0.18, 0.9), STEEL, root, seg=16)
    prim("cyl", "dishfeed", (-2.2, D / 2 - 0.6, H + 2.1), (0.04, 0.04, 0.45), DSTEEL, root, axis="y", seg=6)
    prim("cyl", "drain", (W / 2 + 0.15, -0.12, H / 2), (0.08, 0.08, H), STEEL, root, seg=8)
    export(root, name + ".glb")

def make_tree(name, big=True):
    root = empty(name)
    rnd = random.Random(len(name) * 13 + 5)
    prim("cyl", "trunk", (0, 0, 0.8), (0.35, 0.35, 1.6), BARK, root, seg=8)
    prim("cone", "flare", (0, 0, 0.3), (0.85, 0.85, 0.5), BARK, root, seg=8)
    for i in range(3):
        a = rnd.random() * 6.28
        prim("cube", "root", (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.06), (0.4, 0.1, 0.12), BARK, root, rot=(0, 0, a))
    if big:
        tiers = ((1.45, 2.1), (2.15, 1.85), (2.85, 1.55), (3.5, 1.2), (4.1, 0.8))
        for i, (z, r) in enumerate(tiers):
            m = DGREEN if i % 2 == 0 else PINEB
            prim("cone", "needle", (0, 0, z), (r, r, 1.4), m, root, seg=10, rot=(0, 0, rnd.random()))
            for k in range(6):
                a = k * 1.047 + i
                prim("cone", "frond", (math.cos(a) * r * 0.42, math.sin(a) * r * 0.42, z - 0.55), (0.55, 0.55, 0.42), m, root, seg=6)
        prim("cone", "topper", (0, 0, 4.7), (0.4, 0.4, 0.8), PINEB, root, seg=8)
    else:
        for sgn, ang in ((-1, 30), (1, -35)):
            prim("cyl", "branch", (sgn * 0.45, 0, 1.7), (0.14, 0.14, 1.0), BARK, root, seg=6, rot=(0, math.radians(sgn * 35), 0))
        blobs = ((0, 0, 2.45, 2.3, 2.0, 1.9, 0), (-1.0, 0.1, 2.15, 1.5, 1.4, 1.3, 1), (1.0, -0.1, 2.25, 1.6, 1.4, 1.4, 2),
                 (-0.4, 0.2, 3.2, 1.5, 1.3, 1.2, 1), (0.5, -0.1, 3.1, 1.4, 1.3, 1.3, 2), (0.1, -0.5, 2.1, 1.1, 0.9, 1.0, 1))
        fm = [GREEN, LEAFB, LEAFC]
        for bx, by, bz, sx, sy, sz, mi in blobs:
            prim("sphere", "crown", (bx, by, bz), (sx, sy, sz), fm[mi], root, seg=10)
    export(root, name + ".glb")

def make_lamp():
    root = empty("lamp")
    prim("cyl", "plate", (0, 0, 0.06), (0.4, 0.4, 0.12), DSTEEL, root, seg=12)
    prim("cone", "flare", (0, 0, 0.45), (0.32, 0.32, 0.7), DSTEEL, root, seg=12)
    prim("cyl", "pole", (0, 0, 1.6), (0.1, 0.1, 2.8), DSTEEL, root, seg=10)
    for z in (0.75, 1.5, 2.55):
        prim("cyl", "ring", (0, 0, z), (0.16, 0.16, 0.06), STEEL, root, seg=10)
    for i in range(4):
        a = i * 1.57 + 0.4
        prim("cyl", "bolt", (math.cos(a) * 0.15, math.sin(a) * 0.15, 0.14), (0.04, 0.04, 0.05), STEEL, root, seg=6)
    # curved arm in three segments
    prim("cyl", "arm1", (0.06, 0, 3.05), (0.07, 0.07, 0.3), DSTEEL, root, seg=8, rot=(0, math.radians(25), 0))
    prim("cyl", "arm2", (0.28, 0, 3.15), (0.07, 0.07, 0.34), DSTEEL, root, seg=8, rot=(0, math.radians(75), 0))
    prim("cyl", "arm3", (0.52, 0, 3.08), (0.07, 0.07, 0.24), DSTEEL, root, seg=8, rot=(0, math.radians(115), 0))
    prim("cone", "shade", (0.62, 0, 3.0), (0.5, 0.5, 0.2), DSTEEL, root, seg=12)
    prim("sphere", "bulb", (0.62, 0, 2.9), (0.3, 0.3, 0.22), NEON_Y, root)
    prim("cube", "flyer", (0.0, -0.1, 1.9), (0.32, 0.02, 0.42), CREAM, root, rot=(0, math.radians(4), 0))
    prim("cube", "flyerstripe", (0.0, -0.115, 1.98), (0.22, 0.01, 0.08), NEON_M, root, rot=(0, math.radians(4), 0))
    export(root, "lamp.glb")

def make_antenna():
    root = empty("antenna")
    # lattice tower: two legs with X bracing, cross rungs, top boom with yagi elements, guy wires
    for sx in (-1, 1):
        prim("cyl", "leg", (sx * 0.18, 0, 3.0), (0.07, 0.07, 6.0), STEEL, root, seg=8)
    for k in range(10):
        z = 0.7 + k * 0.5
        prim("cube", "rung", (0, 0, z), (0.36, 0.03, 0.03), STEEL, root)
        for sgn in (-1, 1):
            prim("cube", "diag", (0, 0, z + 0.25), (0.03, 0.03, 0.56), STEEL, root, rot=(0, math.radians(sgn * 35), 0))
    for z, l in ((5.4, 1.8), (4.7, 1.4), (4.0, 1.0)):
        prim("cube", "arm", (0, 0, z), (0.06, l, 0.06), STEEL, root)
        for yy in (-0.4, -0.15, 0.15, 0.4):
            prim("cube", "elem", (0, yy * l / 1.0, z), (0.5, 0.02, 0.02), STEEL, root)
    prim("sphere", "dish", (0.0, -0.3, 3.2), (0.7, 0.14, 0.7), LMETAL, root, seg=14)
    prim("sphere", "blink", (0, 0, 6.1), (0.2, 0.2, 0.2), EYE_R, root)
    for sx in (-1, 1):
        prim("cyl", "guy", (sx * 1.25, 0.0, 2.8), (0.015, 0.015, 5.6), DSTEEL, root, seg=4, rot=(0, math.radians(-sx * 24), 0))
        prim("cyl", "anchor", (sx * 2.5, 0.0, 0.1), (0.14, 0.14, 0.2), STEEL, root, seg=8)
    prim("cube", "feet", (0, 0, 0.2), (0.8, 0.8, 0.4), CONCRETE, root, bevel=0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim("cyl", "bolt", (sx * 0.3, sy * 0.3, 0.42), (0.06, 0.06, 0.05), STEEL, root, seg=6)
    prim("cube", "box", (0.0, -0.28, 1.0), (0.32, 0.12, 0.4), OLIVE, root, bevel=0.02)
    prim("sphere", "boxled", (0.1, -0.35, 1.1), (0.04, 0.03, 0.04), NEON_C, root, seg=6)
    export(root, "antenna.glb")

def make_well():
    root = empty("well")
    n = 14
    for row in range(3):
        for i in range(n):
            a = (i + 0.5 * (row % 2)) * 2 * math.pi / n
            prim("cube", "stone", (math.cos(a) * 0.8, math.sin(a) * 0.8, 0.15 + row * 0.3), (0.34, 0.2, 0.28),
                 STONE if (i + row) % 3 else tone(STONE, 0.78), root, bevel=0.03, rot=(0, 0, a + math.pi / 2))
    prim("cyl", "water", (0, 0, 0.78), (1.3, 1.3, 0.02), WATER, root, seg=16)
    for x in (-0.7, 0.7):
        prim("cube", "post", (x, 0, 1.4), (0.12, 0.12, 1.2), DWOOD, root, bevel=0.02)
    prim("cyl", "axle", (0, 0, 1.55), (0.07, 0.07, 1.5), STEEL, root, axis="x", seg=8)
    prim("cyl", "drum", (0, 0, 1.55), (0.2, 0.2, 0.5), WOOD, root, axis="x", seg=10)
    prim("cube", "crank", (0.85, 0, 1.4), (0.05, 0.05, 0.3), STEEL, root)
    prim("sphere", "crankknob", (0.85, 0, 1.25), (0.09, 0.09, 0.09), DWOOD, root, seg=8)
    prim("cyl", "rope", (0.0, 0, 1.2), (0.02, 0.02, 0.7), ROPE, root, seg=6)
    prim("cyl", "bucket", (0.0, 0, 0.78), (0.28, 0.28, 0.3), STEEL, root, seg=12)
    prim("cyl", "bucketring", (0.0, 0, 0.93), (0.3, 0.3, 0.03), DSTEEL, root, seg=12)
    prim("cube", "roof", (0, 0, 2.1), (1.9, 1.2, 0.12), TILE, root, bevel=0.03)
    prim("cone", "roof2", (0, 0, 2.35), (1.9, 1.2, 0.5), TILE, root, seg=4)
    for k in range(5):
        prim("cube", "tile", (-0.8 + k * 0.4, 0, 2.2), (0.36, 1.18, 0.04), tone(TILE, 1.15 if k % 2 else 0.85), root)
    prim("sphere", "moss", (0.55, -0.7, 0.2), (0.3, 0.1, 0.14), LEAF, root, seg=8)
    export(root, "well.glb")

def make_crt():
    root = empty("crt")
    prim("cube", "case", (0, 0, 0.3), (0.7, 0.55, 0.6), PLASTIC, root, bevel=0.06)
    prim("cube", "bezel", (0, -0.275, 0.33), (0.58, 0.03, 0.46), tone(PLASTIC, 1.8), root, bevel=0.02)
    prim("sphere", "screen", (0, -0.29, 0.34), (0.5, 0.05, 0.38), SCREEN, root, seg=14)
    prim("sphere", "glint", (-0.14, -0.318, 0.45), (0.16, 0.01, 0.05), CREAM, root, seg=8)
    for i in range(3):
        prim("cube", "slit", (0.0, -0.278, 0.07 + i * 0.03), (0.4, 0.01, 0.012), BLACK, root)
    for x in (0.22, 0.29):
        prim("cyl", "knob", (x, -0.285, 0.1), (0.05, 0.05, 0.03), BRASS2, root, axis="y", seg=10)
    for i in range(5):
        prim("cube", "vent", (-0.2 + i * 0.1, 0.05, 0.605), (0.05, 0.3, 0.01), BLACK, root)
    prim("cube", "foot", (-0.25, -0.1, 0.01), (0.1, 0.1, 0.03), BLACK, root)
    prim("cube", "foot2", (0.25, -0.1, 0.01), (0.1, 0.1, 0.03), BLACK, root)
    prim("cyl", "earbase", (0, 0, 0.64), (0.14, 0.14, 0.05), CHROME, root, seg=10)
    prim("cyl", "ant1", (0.1, 0, 0.9), (0.02, 0.02, 0.5), CHROME, root, rot=(0, math.radians(30), 0), seg=6)
    prim("cyl", "ant2", (-0.1, 0, 0.9), (0.02, 0.02, 0.5), CHROME, root, rot=(0, math.radians(-30), 0), seg=6)
    export(root, "crt.glb")

def make_boombox():
    root = empty("boombox")
    prim("cube", "case", (0, 0, 0.2), (0.8, 0.28, 0.4), PAINTRED, root, bevel=0.05)
    prim("cube", "faceplate", (0, -0.14, 0.2), (0.76, 0.02, 0.36), DARK, root, bevel=0.01)
    for x in (-0.25, 0.25):
        prim("cyl", "spkring", (x, -0.155, 0.2), (0.3, 0.3, 0.03), CHROME, root, axis="y", seg=16)
        prim("cyl", "spk", (x, -0.17, 0.2), (0.26, 0.26, 0.04), BLACK, root, axis="y", seg=16)
        prim("sphere", "dust", (x, -0.19, 0.2), (0.1, 0.04, 0.1), DSTEEL, root, seg=10)
    prim("cube", "tape", (0, -0.16, 0.3), (0.2, 0.03, 0.12), CGLASS, root)
    prim("cyl", "reel1", (-0.04, -0.18, 0.3), (0.05, 0.05, 0.01), CREAM, root, axis="y", seg=8)
    prim("cyl", "reel2", (0.04, -0.18, 0.3), (0.05, 0.05, 0.01), CREAM, root, axis="y", seg=8)
    for i, c in enumerate((NEON_M, NEON_C, NEON_Y, NEON_C, NEON_M)):
        prim("cube", "button", (-0.18 + i * 0.09, -0.16, 0.1), (0.07, 0.03, 0.04), c if i in (1, 3) else CHROME, root)
    for i in range(6):
        prim("cube", "led", (-0.06 + i * 0.024, -0.165, 0.4), (0.014, 0.01, 0.02 + (i % 3) * 0.01), EYE_R if i > 3 else NEON_Y, root)
    prim("cube", "handle", (0, 0, 0.45), (0.5, 0.05, 0.05), CHROME, root)
    for x in (-0.24, 0.24):
        prim("cube", "handleleg", (x, 0, 0.425), (0.04, 0.05, 0.06), CHROME, root)
    prim("cyl", "tele", (0.38, 0.1, 0.55), (0.015, 0.015, 0.4), CHROME, root, rot=(0, math.radians(-25), 0), seg=6)
    export(root, "boombox.glb")

def make_gate():
    root = empty("gate")
    for x in (-3.2, 3.2):
        for k in range(15):
            prim("cube", "brick", (x + (0.03 if k % 2 else -0.03), 0, 0.15 + k * 0.29), (0.9, 0.9, 0.28), tone(BRICK, 0.62) if k % 2 else tone(BRICK, 0.52), root, bevel=0.012)
        prim("cube", "cap", (x, 0, 4.5), (1.2, 1.2, 0.3), DSTEEL, root, bevel=0.04)
        prim("cube", "capspike", (x, 0, 4.78), (0.2, 0.2, 0.3), DSTEEL, root, bevel=0.02)
        prim("cone", "capspire", (x, 0, 5.0), (0.2, 0.2, 0.3), STEEL, root, seg=6)
        prim("cube", "lantern", (x, -0.55, 4.15), (0.35, 0.35, 0.4), DSTEEL, root, bevel=0.03)
        prim("sphere", "lamp", (x, -0.55, 4.15), (0.28, 0.28, 0.3), NEON_Y, root)
    prim("cube", "beam", (0, 0, 4.1), (7.4, 0.5, 0.5), DWOOD, root, bevel=0.05)
    for x in (-2.4, -1.2, 0.0, 1.2, 2.4):
        prim("cube", "strap", (x, -0.26, 4.1), (0.12, 0.03, 0.52), DSTEEL, root)
        prim("sphere", "strapbolt", (x, -0.28, 4.25), (0.05, 0.03, 0.05), STEEL, root, seg=8)
    prim("cube", "signp", (0, -0.3, 3.6), (4.2, 0.1, 0.55), DARK, root, bevel=0.03)
    prim("cube", "signn", (0, -0.37, 3.6), (3.9, 0.04, 0.3), NEON_C, root)
    prim("cyl", "chain", (-1.9, -0.32, 3.95), (0.02, 0.02, 0.28), DSTEEL, root, seg=6)
    prim("cyl", "chain2", (1.9, -0.32, 3.95), (0.02, 0.02, 0.28), DSTEEL, root, seg=6)
    export(root, "gate.glb")

# ---------------------------------------------------------------- hero's house interior
# Front of every piece faces -Y (the camera); origin at floor level, centred on its footprint.

def make_bed():
    root = empty("bed")
    prim("cube", "frame", (0, 0, 0.3), (2.3, 1.2, 0.3), VARN, root, bevel=0.04)
    prim("cube", "mattress", (0, 0, 0.55), (2.1, 1.1, 0.25), SHEET, root, bevel=0.08)
    # patchwork quilt: 5 x 3 squares in alternating colours
    cols = [BLANKET, tone(BLANKET, 0.7), CURT, tone(SWEATER, 1.0), tone(BLANKET, 1.3)]
    for i in range(5):
        for j in range(3):
            prim("cube", "patch", (0.05 + (i - 2) * 0.27, (j - 1) * 0.37, 0.7), (0.26, 0.36, 0.1), cols[(i + j) % 5], root, bevel=0.03)
    prim("cube", "fold", (-0.62, 0, 0.72), (0.2, 1.12, 0.12), SHEET, root, bevel=0.04)
    prim("cube", "pillow", (-0.85, -0.22, 0.78), (0.5, 0.5, 0.18), SHEET, root, bevel=0.07)
    prim("cube", "pillow2", (-0.85, 0.28, 0.78), (0.5, 0.5, 0.18), tone(SHEET, 0.9), root, bevel=0.07)
    prim("cube", "head", (-1.2, 0, 0.7), (0.1, 1.25, 0.9), VARN, root, bevel=0.03)
    prim("cube", "foot", (1.15, 0, 0.5), (0.08, 1.25, 0.5), VARN, root, bevel=0.03)
    for sy in (-1, 1):
        prim("sphere", "knob", (-1.2, sy * 0.62, 1.16), (0.1, 0.1, 0.1), BRASS2, root, seg=10)
        prim("sphere", "knobF", (1.15, sy * 0.62, 0.78), (0.09, 0.09, 0.09), BRASS2, root, seg=10)
        prim("cyl", "leg", (1.05, sy * 0.55, 0.1), (0.1, 0.1, 0.2), DWOOD, root)
    # teddy bear by the pillow
    prim("sphere", "bear", (-0.5, -0.45, 0.84), (0.2, 0.2, 0.2), WOODB, root, seg=10)
    prim("sphere", "bearhead", (-0.5, -0.45, 1.0), (0.13, 0.13, 0.13), WOODB, root, seg=10)
    export(root, "bed.glb")

def make_nightstand():
    root = empty("nightstand")
    prim("cube", "box", (0, 0, 0.3), (0.6, 0.5, 0.6), VARN, root, bevel=0.03)
    prim("cube", "drawer", (0, -0.255, 0.42), (0.5, 0.02, 0.2), tone(VARN, 1.2), root, bevel=0.01)
    prim("sphere", "pull", (0, -0.28, 0.42), (0.05, 0.04, 0.05), BRASS2, root, seg=8)
    prim("cube", "shelf", (0, -0.255, 0.15), (0.5, 0.02, 0.18), tone(VARN, 0.8), root)
    prim("cube", "clock", (-0.12, -0.08, 0.68), (0.24, 0.12, 0.14), DARK, root, bevel=0.02)
    prim("cube", "digits", (-0.12, -0.15, 0.68), (0.16, 0.02, 0.07), EYE_R, root)
    prim("cyl", "bell1", (-0.2, -0.08, 0.77), (0.07, 0.07, 0.03), STEEL, root, seg=8)
    prim("cyl", "bell2", (-0.04, -0.08, 0.77), (0.07, 0.07, 0.03), STEEL, root, seg=8)
    prim("cyl", "lampbase", (0.18, 0.05, 0.66), (0.14, 0.14, 0.1), DSTEEL, root)
    prim("cyl", "lamppole", (0.18, 0.05, 0.75), (0.03, 0.03, 0.18), BRASS2, root, seg=8)
    prim("cone", "shade", (0.18, 0.05, 0.9), (0.3, 0.3, 0.26), GLASS, root, seg=12)
    prim("cube", "books", (0.18, -0.12, 0.64), (0.2, 0.14, 0.05), tone(BLANKET, 0.9), root)
    prim("cyl", "glass", (0.05, -0.15, 0.66), (0.07, 0.07, 0.11), BOTTLE, root, seg=10)
    export(root, "nightstand.glb")

def make_wardrobe():
    root = empty("wardrobe")
    prim("cube", "box", (0, 0, 1.0), (1.2, 0.6, 2.0), VARN, root, bevel=0.04)
    prim("cube", "crown", (0, -0.02, 2.04), (1.3, 0.66, 0.1), tone(VARN, 0.8), root, bevel=0.02)
    prim("cube", "plinth", (0, -0.02, 0.05), (1.26, 0.64, 0.1), tone(VARN, 0.7), root, bevel=0.02)
    prim("cube", "door", (-0.3, -0.31, 1.0), (0.55, 0.03, 1.8), tone(VARN, 1.15), root, bevel=0.02)
    prim("cube", "door2", (0.3, -0.31, 1.0), (0.55, 0.03, 1.8), tone(VARN, 1.15), root, bevel=0.02)
    prim("cube", "mirror", (0.3, -0.335, 1.1), (0.4, 0.01, 1.2), MIRROR, root)
    prim("cube", "panel", (-0.3, -0.335, 1.4), (0.38, 0.015, 0.6), tone(VARN, 0.9), root, bevel=0.01)
    prim("cube", "panel2", (-0.3, -0.335, 0.5), (0.38, 0.015, 0.45), tone(VARN, 0.9), root, bevel=0.01)
    for x in (-0.06, 0.06):
        prim("cyl", "handle", (x, -0.345, 1.0), (0.03, 0.03, 0.2), BRASS2, root, seg=8)
    export(root, "wardrobe.glb")

def make_poster():
    root = empty("poster")
    prim("cube", "paper", (0, 0, 0), (0.8, 0.03, 1.1), DARK, root)
    prim("sphere", "sun", (0, -0.03, 0.15), (0.5, 0.03, 0.5), NEON_M, root)
    prim("cube", "grid", (0, -0.03, -0.35), (0.7, 0.03, 0.2), NEON_C, root)
    for i in range(4):
        prim("cube", "line", (0, -0.04, -0.28 - i * 0.045), (0.7, 0.01, 0.01), DARK, root)
    prim("cube", "frame", (0, 0.0, 0.57), (0.84, 0.04, 0.03), STEEL, root)
    prim("cube", "frameb", (0, 0.0, -0.57), (0.84, 0.04, 0.03), STEEL, root)
    export(root, "poster.glb")

def make_fridge():
    root = empty("fridge")
    W, D, H = 0.9, 0.75, 1.9
    prim("cube", "body", (0, 0, H / 2 + 0.05), (W, D, H - 0.05), FRIDGEP, root, bevel=0.09)
    prim("cube", "seam", (0, -D / 2 - 0.004, 1.32), (W * 0.98, 0.012, 0.03), DARK, root)
    prim("cube", "kickplate", (0, -0.03, 0.05), (W * 0.9, D * 0.9, 0.1), DARK, root)
    for z, ln in ((1.62, 0.34), (0.98, 0.55)):
        prim("cyl", "handle", (W / 2 - 0.1, -D / 2 - 0.07, z), (0.035, 0.035, ln), CHROME, root, seg=8)
        for dz in (-ln / 2 + 0.03, ln / 2 - 0.03):
            prim("cube", "mount", (W / 2 - 0.1, -D / 2 - 0.03, z + dz), (0.04, 0.06, 0.04), CHROME, root)
    prim("cube", "badge", (-0.12, -D / 2 - 0.012, 1.76), (0.22, 0.012, 0.05), CHROME, root, bevel=0.005)
    prim("cube", "note", (-0.18, -D / 2 - 0.012, 1.05), (0.22, 0.01, 0.28), CREAM, root, rot=(0, math.radians(4), 0))
    prim("cube", "drawing", (0.05, -D / 2 - 0.012, 1.52), (0.2, 0.01, 0.16), YELLOWF, root, rot=(0, math.radians(-6), 0))
    for mx, mz, mm in ((-0.18, 1.14, REDF), (0.05, 1.58, PINKF), (0.12, 1.46, NEON_C)):
        prim("cyl", "magnet", (mx, -D / 2 - 0.02, mz), (0.045, 0.045, 0.015), mm, root, axis="y", seg=10)
    export(root, "fridge.glb")

def make_kitchen():
    """2.0 wide counter run: stove at -x, sink at +x. Origin floor, centred, against the back wall (+Y)."""
    root = empty("kitchen")
    W, D = 2.0, 0.65
    prim("cube", "base", (0, 0, 0.43), (W, D, 0.86), CABINET, root, bevel=0.02)
    prim("cube", "kick", (0, -0.03, 0.04), (W, D - 0.06, 0.08), DARK, root)
    for x in (-0.05, 0.4, 0.85):
        prim("cube", "door", (x, -D / 2 - 0.012, 0.45), (0.42, 0.025, 0.7), tone(CABINET, 1.12), root, bevel=0.012)
        prim("sphere", "knob", (x + 0.15, -D / 2 - 0.035, 0.7), (0.04, 0.04, 0.04), BRASS2, root, seg=8)
    prim("cube", "top", (0, -0.02, 0.89), (W + 0.06, D + 0.08, 0.05), LAMINATE, root, bevel=0.008)
    # tiled backsplash
    for r in range(4):
        for c in range(10):
            prim("cube", "tile", (-0.9 + c * 0.2, D / 2 - 0.02, 0.97 + r * 0.2), (0.19, 0.012, 0.19), TILEW if (r + c) % 2 else tone(TILEW, 0.9), root, bevel=0.006)
    # stove
    sx = -0.65
    prim("cube", "stove", (sx, -0.03, 0.45), (0.72, D, 0.9), ENAMEL, root, bevel=0.03)
    for bx, by in ((-0.15, -0.12), (0.15, -0.12), (-0.15, 0.12), (0.15, 0.12)):
        prim("cyl", "burner", (sx + bx, by, 0.92), (0.2, 0.2, 0.02), BLACK, root, seg=14)
        prim("cyl", "burnerring", (sx + bx, by, 0.935), (0.13, 0.13, 0.01), DSTEEL, root, seg=12)
    for k in range(4):
        prim("cyl", "dial", (sx - 0.24 + k * 0.16, -D / 2 - 0.02, 0.8), (0.05, 0.05, 0.03), CHROME, root, axis="y", seg=10)
    prim("cube", "ovenglass", (sx, -D / 2 - 0.02, 0.4), (0.55, 0.02, 0.32), CGLASS, root, bevel=0.01)
    prim("cyl", "ovenbar", (sx, -D / 2 - 0.07, 0.62), (0.025, 0.025, 0.52), CHROME, root, axis="x", seg=8)
    prim("sphere", "kettle", (sx - 0.15, -0.12, 1.04), (0.22, 0.22, 0.2), STEEL, root, seg=14)
    prim("cyl", "spout", (sx - 0.04, -0.12, 1.07), (0.04, 0.04, 0.14), STEEL, root, rot=(0, math.radians(70), 0), seg=8)
    prim("cube", "hood", (sx, 0.12, 1.95), (0.8, 0.5, 0.14), STEEL, root, bevel=0.03)
    prim("cube", "hoodpipe", (sx, 0.3, 2.35), (0.3, 0.2, 0.7), STEEL, root, bevel=0.02)
    prim("cube", "hoodlight", (sx, -0.1, 1.87), (0.5, 0.05, 0.01), GLASS, root)
    # sink with chrome tap
    kx = 0.5
    prim("cube", "sink", (kx, -0.02, 0.89), (0.75, 0.45, 0.06), STEEL, root, bevel=0.01)
    prim("cube", "basin", (kx, -0.02, 0.9), (0.6, 0.34, 0.06), WATER, root)
    prim("cyl", "tap", (kx, 0.2, 1.05), (0.045, 0.045, 0.3), CHROME, root, seg=8)
    prim("cyl", "spout2", (kx, 0.1, 1.2), (0.04, 0.04, 0.22), CHROME, root, axis="y", seg=8)
    prim("cyl", "tapknob", (kx - 0.1, 0.2, 0.98), (0.04, 0.04, 0.06), CHROME, root, seg=8)
    prim("cyl", "tapknob2", (kx + 0.1, 0.2, 0.98), (0.04, 0.04, 0.06), CHROME, root, seg=8)
    # counter clutter
    prim("cube", "toaster", (0.05, 0.05, 1.0), (0.3, 0.2, 0.16), CHROME, root, bevel=0.03)
    prim("cube", "toastslot", (0.05, 0.05, 1.085), (0.2, 0.03, 0.01), BLACK, root)
    prim("cube", "breadbox", (-0.18, 0.18, 1.02), (0.3, 0.22, 0.2), tone(CURT, 0.8), root, bevel=0.03)
    prim("cube", "board", (0.95, 0.12, 0.93), (0.3, 0.2, 0.025), WOOD, root, bevel=0.01)
    prim("sphere", "apple", (0.95, 0.12, 0.98), (0.07, 0.07, 0.07), REDF, root, seg=8)
    prim("cyl", "mug", (0.28, -0.2, 0.96), (0.08, 0.08, 0.1), CREAM, root, seg=10)
    prim("cyl", "mug2", (0.72, -0.12, 0.96), (0.08, 0.08, 0.1), NEON_M, root, seg=10)
    export(root, "kitchen.glb")

def make_chair():
    """Faces +X, backrest at -X."""
    root = empty("chair")
    prim("cube", "seat", (0, 0, 0.45), (0.45, 0.45, 0.07), VINYL, root, bevel=0.03)
    prim("cube", "back", (-0.2, 0, 0.78), (0.06, 0.42, 0.42), VINYL, root, bevel=0.03)
    for sx in (-0.18, 0.18):
        for sy in (-0.18, 0.18):
            prim("cyl", "leg", (sx, sy, 0.21), (0.035, 0.035, 0.42), CHROME, root, seg=8)
    prim("cyl", "rail", (-0.2, 0, 0.55), (0.03, 0.03, 0.4), CHROME, root, axis="y", seg=8)
    export(root, "chair.glb")

def make_sofa():
    root = empty("sofa")
    prim("cube", "base", (0, 0.05, 0.3), (2.0, 0.85, 0.34), SOFAF, root, bevel=0.08)
    prim("cube", "back", (0, 0.33, 0.65), (2.0, 0.22, 0.55), SOFAF, root, bevel=0.09)
    for sx in (-1, 1):
        prim("cube", "arm", (sx * 0.93, 0.03, 0.5), (0.2, 0.85, 0.5), tone(SOFAF, 0.88), root, bevel=0.08)
    for i in range(3):
        prim("cube", "seatcush", (-0.6 + i * 0.6, -0.04, 0.5), (0.58, 0.64, 0.14), tone(SOFAF, 1.1), root, bevel=0.06)
        prim("cube", "backcush", (-0.6 + i * 0.6, 0.18, 0.78), (0.56, 0.14, 0.4), tone(SOFAF, 1.05), root, bevel=0.06, rot=(math.radians(-8), 0, 0))
    prim("cube", "pillow", (-0.7, -0.05, 0.78), (0.34, 0.12, 0.34), tone(SWEATER, 1.0), root, bevel=0.05, rot=(0, math.radians(14), 0))
    prim("cube", "blanket", (0.72, -0.12, 0.62), (0.5, 0.5, 0.06), BLANKET, root, bevel=0.03, rot=(0, math.radians(-8), math.radians(12)))
    for sx in (-0.9, 0.9):
        prim("cyl", "leg", (sx, -0.3, 0.06), (0.08, 0.08, 0.12), DWOOD, root)
        prim("cyl", "legb", (sx, 0.35, 0.06), (0.08, 0.08, 0.12), DWOOD, root)
    export(root, "sofa.glb")

def make_tvstand():
    root = empty("tvstand")
    prim("cube", "body", (0, 0, 0.32), (1.3, 0.5, 0.56), VARN, root, bevel=0.03)
    prim("cube", "glassdoor", (-0.3, -0.255, 0.32), (0.55, 0.015, 0.4), CGLASS, root)
    prim("cube", "vcr", (0.3, -0.255, 0.38), (0.5, 0.02, 0.1), DARK, root, bevel=0.01)
    prim("cube", "vcrled", (0.5, -0.27, 0.38), (0.04, 0.01, 0.02), EYE_R, root)
    prim("cube", "vcrslot", (0.3, -0.268, 0.4), (0.3, 0.01, 0.02), BLACK, root)
    for i in range(3):
        prim("cube", "tape", (-0.45 + i * 0.1, -0.2, 0.15), (0.1, 0.1, 0.014), BLACK if i != 1 else CREAM, root)
    for sx in (-0.58, 0.58):
        prim("cube", "leg", (sx, 0, 0.02), (0.08, 0.4, 0.04), DWOOD, root)
    export(root, "tvstand.glb")

def make_floorlamp():
    root = empty("floorlamp")
    prim("cyl", "base", (0, 0, 0.03), (0.34, 0.34, 0.06), DSTEEL, root, seg=14)
    prim("cyl", "pole", (0, 0, 0.8), (0.035, 0.035, 1.5), BRASS2, root, seg=8)
    prim("cone", "shade", (0, 0, 1.62), (0.5, 0.5, 0.4), GLASS, root, seg=14)
    prim("cyl", "shadetop", (0, 0, 1.83), (0.14, 0.14, 0.03), BRASS2, root, seg=10)
    export(root, "floorlamp.glb")

def make_desk():
    """Desk with an 80s beige computer, keyboard, lamp and mug. Width 1.5."""
    root = empty("desk")
    prim("cube", "top", (0, 0, 0.74), (1.5, 0.7, 0.05), VARN, root, bevel=0.015)
    for sx in (-0.7, 0.7):
        prim("cube", "side", (sx, 0, 0.36), (0.06, 0.64, 0.72), tone(VARN, 0.8), root, bevel=0.01)
    prim("cube", "drawerblock", (0.45, 0, 0.5), (0.5, 0.62, 0.42), tone(VARN, 0.9), root, bevel=0.015)
    for z in (0.6, 0.4):
        prim("cube", "drawer", (0.45, -0.32, z), (0.44, 0.015, 0.16), tone(VARN, 1.15), root, bevel=0.01)
        prim("sphere", "pull", (0.45, -0.34, z), (0.04, 0.03, 0.04), BRASS2, root, seg=8)
    prim("cube", "monitor", (-0.25, 0.08, 1.0), (0.5, 0.45, 0.42), BEIGE, root, bevel=0.04)
    prim("cube", "monfront", (-0.25, -0.15, 1.01), (0.42, 0.03, 0.34), tone(BEIGE, 0.85), root, bevel=0.015)
    prim("sphere", "monscreen", (-0.25, -0.17, 1.02), (0.36, 0.04, 0.28), SCREENG, root, seg=12)
    prim("cube", "greenline", (-0.3, -0.2, 1.06), (0.2, 0.01, 0.015), CREAM, root)
    prim("cube", "greenline2", (-0.3, -0.2, 1.0), (0.14, 0.01, 0.015), CREAM, root)
    prim("cube", "unit", (-0.25, 0.1, 0.8), (0.55, 0.42, 0.07), BEIGE, root, bevel=0.015)
    prim("cube", "floppyslot", (-0.1, -0.12, 0.8), (0.14, 0.01, 0.02), BLACK, root)
    prim("cube", "keyboard", (-0.25, -0.22, 0.785), (0.46, 0.16, 0.03), BEIGE, root, bevel=0.01)
    for r in range(3):
        for c in range(10):
            prim("cube", "key", (-0.45 + c * 0.04, -0.27 + r * 0.04, 0.805), (0.032, 0.032, 0.012), tone(BEIGE, 1.0 if (c + r) % 4 else 0.7), root)
    prim("cube", "floppy", (0.1, -0.2, 0.775), (0.1, 0.1, 0.006), DARK, root, rot=(0, 0, math.radians(20)))
    prim("cyl", "mug", (0.12, -0.05, 0.8), (0.08, 0.08, 0.1), CREAM, root, seg=10)
    prim("cyl", "lampbase", (-0.62, 0.15, 0.78), (0.14, 0.14, 0.04), DSTEEL, root, seg=10)
    prim("cyl", "lamparm", (-0.58, 0.15, 0.98), (0.02, 0.02, 0.4), STEEL, root, rot=(0, math.radians(20), 0), seg=6)
    prim("cone", "lamphead", (-0.5, 0.15, 1.18), (0.18, 0.18, 0.12), STEEL, root, seg=10)
    prim("sphere", "lampbulb", (-0.5, 0.15, 1.12), (0.08, 0.08, 0.06), NEON_Y, root)
    export(root, "desk.glb")

def make_bookshelf():
    root = empty("bookshelf")
    W, D, H = 1.1, 0.34, 2.0
    for sx in (-1, 1):
        prim("cube", "side", (sx * (W / 2 - 0.02), 0, H / 2), (0.04, D, H), VARN, root, bevel=0.008)
    prim("cube", "back", (0, 0.15, H / 2), (W, 0.02, H), tone(VARN, 0.7), root)
    rnd = random.Random(9)
    cols = [REDF, PINKF, YELLOWF, tone(SWEATER, 1.0), tone(BLANKET, 0.8), CREAM, tone(CURT, 0.9), DSTEEL, NEON_C]
    for k in range(5):
        z = 0.05 + k * 0.4
        prim("cube", "shelf", (0, 0, z), (W, D, 0.035), VARN, root, bevel=0.008)
        if k == 4:
            break
        x = -W / 2 + 0.08
        while x < W / 2 - 0.12:
            w = rnd.uniform(0.04, 0.08)
            h = rnd.uniform(0.22, 0.34)
            if rnd.random() < 0.12:
                x += 0.12
                continue
            m = rnd.choice(cols)
            prim("cube", "book", (x + w / 2, -0.02, z + 0.02 + h / 2), (w, 0.22, h), m, root, bevel=0.004,
                 rot=(0, math.radians(rnd.uniform(-3, 3)), 0))
            x += w + 0.005
    prim("cube", "crown", (0, -0.02, H + 0.02), (W + 0.06, D + 0.04, 0.05), tone(VARN, 0.8), root, bevel=0.01)
    prim("sphere", "globe", (0.3, -0.04, 2.2), (0.3, 0.3, 0.3), PAINTBLUE, root, seg=16)
    prim("cyl", "globefoot", (0.3, -0.04, 2.05), (0.12, 0.12, 0.03), BRASS2, root, seg=10)
    prim("cyl", "trophy", (-0.3, -0.04, 2.14), (0.08, 0.08, 0.16), BRASS2, root, seg=10)
    prim("sphere", "trophytop", (-0.3, -0.04, 2.26), (0.12, 0.12, 0.1), BRASS2, root, seg=10)
    export(root, "bookshelf.glb")

def make_guitar():
    """Electric guitar, upright (neck up); origin at the bottom of the body."""
    root = empty("guitar")
    prim("cube", "body", (0, 0, 0.27), (0.36, 0.06, 0.46), PAINTRED2, root, bevel=0.07)
    prim("cube", "waist", (0, 0, 0.5), (0.26, 0.06, 0.18), PAINTRED2, root, bevel=0.05)
    prim("cube", "pickguard", (0, -0.035, 0.26), (0.26, 0.012, 0.32), CREAM, root, bevel=0.03)
    for z in (0.19, 0.3):
        prim("cube", "pickup", (0, -0.045, z), (0.2, 0.014, 0.04), CHROME, root)
    prim("cube", "bridge", (0, -0.045, 0.1), (0.14, 0.014, 0.03), CHROME, root)
    for x, z in ((0.1, 0.07), (0.1, 0.14)):
        prim("cyl", "knob", (x, -0.05, z), (0.04, 0.04, 0.02), CHROME, root, axis="y", seg=8)
    prim("cube", "neck", (0, -0.01, 0.95), (0.055, 0.035, 0.9), WOODB, root)
    prim("cube", "fretboard", (0, -0.03, 0.95), (0.05, 0.01, 0.9), DWOOD, root)
    for k in range(10):
        prim("cube", "fret", (0, -0.036, 0.55 + k * 0.08), (0.05, 0.004, 0.006), CHROME, root)
    prim("cube", "head", (0, -0.01, 1.46), (0.1, 0.03, 0.17), PAINTRED2, root, bevel=0.015)
    for k in range(3):
        for sx in (-1, 1):
            prim("cyl", "peg", (sx * 0.06, -0.01, 1.4 + k * 0.045), (0.02, 0.02, 0.025), CHROME, root, axis="x", seg=6)
    export(root, "guitar.glb")

def make_amp():
    root = empty("amp")
    prim("cube", "body", (0, 0, 0.3), (0.64, 0.3, 0.6), BLACK, root, bevel=0.025)
    prim("cube", "grille", (0, -0.155, 0.27), (0.54, 0.015, 0.36), tone(CURT, 0.55), root)
    for k in range(7):
        prim("cube", "gline", (0, -0.165, 0.12 + k * 0.05), (0.54, 0.006, 0.006), DARK, root)
    prim("cube", "panel", (0, -0.155, 0.53), (0.58, 0.015, 0.1), STEEL, root)
    for k in range(5):
        prim("cyl", "dial", (-0.2 + k * 0.1, -0.17, 0.53), (0.04, 0.04, 0.02), DARK, root, axis="y", seg=8)
    prim("sphere", "led", (0.26, -0.17, 0.53), (0.025, 0.02, 0.025), EYE_R, root, seg=6)
    for sx in (-0.28, 0.28):
        prim("cube", "corner", (sx, -0.155, 0.04), (0.06, 0.02, 0.06), STEEL, root)
        prim("cube", "cornert", (sx, -0.155, 0.56), (0.06, 0.02, 0.06), STEEL, root)
    export(root, "amp.glb")

def make_pizza_pile():
    root = empty("pizza_pile")
    prim("cube", "box1", (0, 0, 0.025), (0.45, 0.45, 0.05), CREAM, root, bevel=0.01, rot=(0, 0, math.radians(12)))
    prim("cube", "box2", (0.02, 0.0, 0.07), (0.45, 0.45, 0.04), tone(CREAM, 0.92), root, bevel=0.01, rot=(0, 0, math.radians(-6)))
    prim("cube", "logo", (0.02, -0.226, 0.075), (0.2, 0.005, 0.03), REDF, root, rot=(0, 0, math.radians(-6)))
    for i, (x, y) in enumerate(((0.38, 0.05), (0.5, -0.12), (0.62, 0.1))):
        prim("cyl", "can", (x, y, 0.065), (0.065, 0.065, 0.13), SODA if i != 1 else PAINTRED, root, seg=10)
        prim("cyl", "cantop", (x, y, 0.132), (0.055, 0.055, 0.008), STEEL, root, seg=10)
    export(root, "pizza_pile.glb")

def make_cabinet_wall():
    """Small wall shelf with cassettes and a boombox slot. Width 1.3."""
    root = empty("wallshelf")
    prim("cube", "board", (0, 0, 0), (1.3, 0.22, 0.04), VARN, root, bevel=0.01)
    for sx in (-0.5, 0.5):
        prim("cube", "bracket", (sx, 0.0, -0.1), (0.04, 0.2, 0.16), DSTEEL, root, rot=(0, 0, 0))
    rnd = random.Random(21)
    x = -0.58
    while x < 0.1:
        c = rnd.choice([BLACK, CREAM, tone(CURT, 1.0), NEON_C, DARK])
        prim("cube", "cassette", (x, -0.03, 0.06), (0.1, 0.014, 0.07), c, root)
        x += 0.065
    prim("sphere", "plant", (0.45, -0.02, 0.13), (0.2, 0.15, 0.17), LEAF, root, seg=8)
    prim("cyl", "pot", (0.45, -0.02, 0.04), (0.12, 0.12, 0.08), REDF, root, seg=10)
    export(root, "wallshelf.glb")


# ---------------------------------------------------------------- upstairs: an 80s Czechoslovak flat
# Walnut-veneer "sektorový nábytek", cut crystal, Tesla electronics, a carpet on the wall.

def make_sofa_cs():
    root = empty("sofa_cs")
    prim("cube", "base", (0, 0.05, 0.28), (2.1, 0.85, 0.36), BROWNFAB, root, bevel=0.06)
    prim("cube", "back", (0, 0.34, 0.62), (2.1, 0.2, 0.5), BROWNFAB, root, bevel=0.07)
    for sx in (-1, 1):
        prim("cube", "arm", (sx * 0.98, 0.03, 0.46), (0.18, 0.85, 0.42), tone(BROWNFAB, 0.85), root, bevel=0.05)
        prim("cube", "armtop", (sx * 0.98, 0.03, 0.69), (0.22, 0.88, 0.04), VENEER, root, bevel=0.01)
        prim("cyl", "leg", (sx * 0.95, -0.34, 0.06), (0.06, 0.06, 0.12), VENEER, root, seg=8)
        prim("cyl", "legb", (sx * 0.95, 0.38, 0.06), (0.06, 0.06, 0.12), VENEER, root, seg=8)
    for i in range(3):
        prim("cube", "seat", (-0.62 + i * 0.62, -0.05, 0.5), (0.6, 0.66, 0.12), tone(BROWNFAB, 1.12), root, bevel=0.04)
    for i in range(2):
        prim("cyl", "bolster", (-0.4 + i * 0.8, 0.2, 0.85), (0.22, 0.22, 0.62), tone(BROWNFAB, 0.95), root, axis="x", seg=12)
    prim("cube", "pillow", (0.75, -0.08, 0.72), (0.32, 0.1, 0.3), ORANGE, root, bevel=0.04, rot=(0, math.radians(-12), 0))
    prim("cube", "pillow2", (-0.75, -0.08, 0.72), (0.32, 0.1, 0.3), tone(CURT, 0.9), root, bevel=0.04, rot=(0, math.radians(10), 0))
    export(root, "sofa_cs.glb")

def make_wallunit():
    """3.6 m walnut-veneer wall unit: vitrine with crystal, TV niche, bookshelf, bar, cupboards."""
    root = empty("wallunit")
    oy = -0.15   # contents sit in front of the carcass face so they read as recessed shelves
    W, D, H = 3.6, 0.45, 2.1
    prim("cube", "carcass", (0, 0, H / 2), (W, D, H), VENEER, root, bevel=0.015)
    prim("cube", "plinth", (0, -0.02, 0.04), (W - 0.1, D - 0.04, 0.08), DARK, root)
    # lower cupboards with chrome pulls
    for i in range(6):
        x = -1.5 + i * 0.6
        prim("cube", "door", (x, -D / 2 - 0.012, 0.42), (0.57, 0.024, 0.68), tone(VENEER, 1.12), root, bevel=0.01)
        prim("cube", "pull", (x + 0.2, -D / 2 - 0.035, 0.6), (0.02, 0.03, 0.16), CHROME, root)
    # mid band: dark cavities, then contents
    mids = [(-1.4, 0.8, "vitrine"), (-0.35, 1.0, "tv"), (0.7, 0.85, "books"), (1.5, 0.75, "bar")]
    for x, w, kind in mids:
        prim("cube", "cavity", (x, -D / 2 + 0.01, 1.28), (w, 0.04, 0.84), tone(DARK, 0.7), root)
        prim("cube", "frameT", (x, -D / 2 - 0.005, 1.7), (w + 0.04, 0.3, 0.03), tone(VENEER, 0.7), root)
        prim("cube", "frameB", (x, -D / 2 - 0.005, 0.86), (w + 0.04, 0.3, 0.03), tone(VENEER, 0.7), root)
        prim("cube", "frameL", (x - w / 2, -D / 2 - 0.005, 1.28), (0.03, 0.3, 0.86), tone(VENEER, 0.7), root)
        prim("cube", "frameR", (x + w / 2, -D / 2 - 0.005, 1.28), (0.03, 0.3, 0.86), tone(VENEER, 0.7), root)
    # vitrine: glass shelves, cut-crystal glasses, a porcelain figurine
    for z in (1.05, 1.4):
        prim("cube", "gshelf", (-1.4, oy - 0.1, z), (0.78, 0.2, 0.012), CRYSTAL, root)
        for k in range(4):
            prim("cyl", "glassfoot", (-1.7 + k * 0.2, oy - 0.1, z + 0.04), (0.04, 0.04, 0.006), CRYSTAL, root, seg=8)
            prim("cyl", "glassstem", (-1.7 + k * 0.2, oy - 0.1, z + 0.08), (0.012, 0.012, 0.08), CRYSTAL, root, seg=6)
            prim("cone", "glassbowl", (-1.7 + k * 0.2, oy - 0.1, z + 0.16), (0.07, 0.07, 0.09), CRYSTAL, root, seg=10, rot=(math.radians(180), 0, 0))
    prim("cyl", "vase", (-1.2, oy - 0.1, 1.5), (0.1, 0.1, 0.16), CRYSTAL, root, seg=10)
    prim("sphere", "figurine", (-1.55, oy - 0.1, 1.1), (0.07, 0.07, 0.1), CREAM, root, seg=8)
    # TV niche with a Tesla Color set
    prim("cube", "tvcase", (-0.35, oy - 0.05, 1.27), (0.9, 0.38, 0.7), tone(VENEER, 0.8), root, bevel=0.02)
    prim("cube", "tvbezel", (-0.4, oy - 0.245, 1.3), (0.62, 0.02, 0.5), BLACK, root, bevel=0.015)
    prim("sphere", "tvscreen", (-0.4, oy - 0.258, 1.3), (0.56, 0.04, 0.44), SCREENW, root, seg=12)
    prim("cube", "tvpanel", (-0.02, oy - 0.245, 1.28), (0.1, 0.02, 0.5), tone(BEIGE, 0.6), root)
    for k in range(3):
        prim("cyl", "tvknob", (-0.02, oy - 0.26, 1.46 - k * 0.1), (0.045, 0.045, 0.02), CHROME, root, axis="y", seg=10)
    for k in range(5):
        prim("cube", "tvbtn", (-0.07 + k * 0.025, oy - 0.26, 1.15), (0.018, 0.018, 0.03), NEON_Y if k == 0 else tone(BEIGE, 0.5), root)
    # books and framed photo
    rnd = random.Random(14)
    cols = [REDF, tone(SWEATER, 1.0), YELLOWF, CREAM, tone(CURT, 0.8), tone(BLANKET, 0.7), PAINTBLUE]
    for z in (0.88, 1.28):
        x = 0.35
        while x < 1.05:
            w = rnd.uniform(0.035, 0.07)
            h = rnd.uniform(0.2, 0.34)
            prim("cube", "book", (x + w / 2, oy - 0.06, z + 0.01 + h / 2), (w, 0.22, h), rnd.choice(cols), root, bevel=0.004)
            x += w + 0.004
    prim("cube", "photoframe", (0.9, oy - 0.08, 1.52), (0.16, 0.02, 0.2), BRASS2, root, rot=(math.radians(-8), 0, 0))
    # bar: bottles and tumblers
    for k, m in enumerate((BOTTLE, AMBERGL, BOTTLE, tone(CURT, 0.8), AMBERGL)):
        prim("cyl", "bottle", (1.25 + k * 0.12, oy - 0.08, 1.0), (0.06, 0.06, 0.24), m, root, seg=8)
        prim("cyl", "neck", (1.25 + k * 0.12, oy - 0.08, 1.17), (0.025, 0.025, 0.1), m, root, seg=6)
    for k in range(3):
        prim("cyl", "tumbler", (1.35 + k * 0.1, oy - 0.1, 1.4), (0.06, 0.06, 0.1), CRYSTAL, root, seg=10)
    # upper cupboards with brass handles, radio and a crystal bowl on top
    for i in range(4):
        x = -1.35 + i * 0.9
        prim("cube", "udoor", (x, -D / 2 - 0.012, 1.9), (0.86, 0.024, 0.36), tone(VENEER, 1.12), root, bevel=0.01)
        prim("cube", "uhandle", (x + 0.3, -D / 2 - 0.035, 1.9), (0.12, 0.025, 0.02), BRASS2, root)
    prim("cyl", "bowl", (1.3, -0.05, H + 0.04), (0.3, 0.3, 0.07), CRYSTAL, root, seg=14)
    prim("cube", "clock", (-0.6, -0.05, H + 0.08), (0.2, 0.1, 0.16), BEIGE, root, bevel=0.02)
    prim("cyl", "bottlebig", (0.4, -0.05, H + 0.14), (0.1, 0.1, 0.28), BOTTLE, root, seg=8)
    export(root, "wallunit.glb")

def make_bunkbed():
    root = empty("bunkbed")
    W, D, H = 2.1, 0.95, 1.75
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim("cube", "post", (sx * (W / 2 - 0.04), sy * (D / 2 - 0.04), H / 2), (0.07, 0.07, H), VARN, root, bevel=0.01)
    for z, quilt in ((0.38, ORANGE), (1.12, tone(CURT, 0.85))):
        prim("cube", "frame", (0, 0, z), (W, D, 0.08), VARN, root, bevel=0.01)
        prim("cube", "mattress", (0, 0, z + 0.1), (W - 0.1, D - 0.1, 0.12), SHEET, root, bevel=0.04)
        for i in range(4):
            prim("cube", "stripe", (0.1 + (i - 1.5) * 0.3, 0, z + 0.17), (0.28, D - 0.12, 0.05), quilt if i % 2 else tone(quilt, 0.7), root, bevel=0.02)
        prim("cube", "pillow", (-0.8, 0, z + 0.2), (0.4, 0.5, 0.1), SHEET, root, bevel=0.04)
    prim("cube", "guardF", (0, -D / 2 + 0.03, 1.38), (W - 0.1, 0.04, 0.26), VARN, root, bevel=0.01)
    for k in range(5):
        prim("cyl", "rung", (W / 2 + 0.02, -D / 2 - 0.02, 0.15 + k * 0.27), (0.03, 0.03, 0.36), VARN, root, axis="y", seg=6)
    prim("sphere", "bear", (0.6, 0.0, 1.38), (0.18, 0.16, 0.18), WOODB, root, seg=10)
    prim("sphere", "bearhead", (0.6, 0.0, 1.5), (0.11, 0.11, 0.11), WOODB, root, seg=10)
    export(root, "bunkbed.glb")

def make_phonetable():
    root = empty("phonetable")
    prim("cube", "top", (0, 0, 0.7), (0.62, 0.36, 0.04), VARN, root, bevel=0.01)
    prim("cube", "shelf", (0, 0, 0.28), (0.56, 0.32, 0.03), VARN, root, bevel=0.01)
    for sx in (-0.26, 0.26):
        for sy in (-0.13, 0.13):
            prim("cyl", "leg", (sx, sy, 0.35), (0.035, 0.035, 0.7), CHROME, root, seg=8)
    prim("cube", "phone", (0, 0.0, 0.76), (0.24, 0.2, 0.08), BAKELITE, root, bevel=0.03)
    prim("cyl", "dial", (0, -0.1, 0.8), (0.12, 0.12, 0.02), STEEL, root, axis="y", seg=14)
    prim("cube", "handset", (0, 0.02, 0.83), (0.26, 0.05, 0.05), BAKELITE, root, bevel=0.02)
    for sx in (-0.12, 0.12):
        prim("sphere", "cup", (sx, 0.02, 0.83), (0.07, 0.07, 0.06), BAKELITE, root, seg=8)
    prim("cube", "pad", (-0.2, -0.05, 0.725), (0.12, 0.16, 0.008), CREAM, root)
    prim("cube", "book", (0.0, 0.0, 0.31), (0.3, 0.2, 0.05), tone(BLANKET, 0.9), root)
    export(root, "phonetable.glb")

def make_coatrack():
    """Wall coat rack with parka, denim jacket, a knitted hat, a red pioneer scarf and boots below."""
    root = empty("coatrack")
    prim("cube", "board", (0, 0.0, 1.75), (1.3, 0.04, 0.14), VARN, root, bevel=0.01)
    for x in (-0.5, -0.17, 0.17, 0.5):
        prim("cyl", "hook", (x, -0.05, 1.75), (0.025, 0.025, 0.08), CHROME, root, axis="y", seg=6)
        prim("sphere", "hooktip", (x, -0.09, 1.75), (0.04, 0.04, 0.04), CHROME, root, seg=6)
    prim("cube", "parka", (-0.5, -0.1, 1.2), (0.46, 0.14, 1.0), PARKA, root, bevel=0.05)
    prim("sphere", "hood", (-0.5, -0.1, 1.72), (0.24, 0.16, 0.18), PARKA, root, seg=10)
    prim("cube", "fur", (-0.5, -0.19, 1.62), (0.3, 0.04, 0.05), CREAM, root)
    prim("cube", "pocket", (-0.5, -0.18, 1.0), (0.2, 0.02, 0.18), tone(PARKA, 0.8), root)
    prim("cube", "jacket", (-0.17, -0.09, 1.38), (0.42, 0.12, 0.7), JEANS, root, bevel=0.04)
    prim("cube", "jstitch", (-0.17, -0.155, 1.38), (0.01, 0.01, 0.65), tone(JEANS, 1.6), root)
    prim("sphere", "hat", (0.17, -0.09, 1.6), (0.2, 0.2, 0.2), tone(BLANKET, 0.9), root, seg=10)
    prim("sphere", "bobble", (0.17, -0.09, 1.72), (0.06, 0.06, 0.06), CREAM, root, seg=8)
    prim("cube", "scarf", (0.5, -0.09, 1.5), (0.14, 0.04, 0.5), REDF, root, rot=(0, math.radians(-4), 0))
    prim("cone", "pioneerknot", (0.5, -0.12, 1.74), (0.1, 0.05, 0.1), REDF, root, seg=3)
    for x in (-0.3, 0.1):
        prim("cube", "boot", (x, -0.25, 0.12), (0.2, 0.1, 0.24), BLACK, root, bevel=0.04)
        prim("cube", "bootsole", (x, -0.27, 0.02), (0.24, 0.12, 0.04), tone(WOODB, 0.6), root)
    export(root, "coatrack.glb")

def make_radio():
    """Tesla table radio: walnut cabinet, cloth speaker, glowing dial, knobs."""
    root = empty("radio")
    prim("cube", "cabinet", (0, 0, 0.14), (0.5, 0.2, 0.28), VENEER, root, bevel=0.025)
    prim("cube", "cloth", (-0.08, -0.105, 0.14), (0.28, 0.01, 0.2), tone(CURT, 0.5), root)
    prim("cube", "dial", (0.17, -0.105, 0.2), (0.14, 0.01, 0.1), NEON_Y, root)
    prim("cube", "needle", (0.19, -0.112, 0.2), (0.005, 0.005, 0.1), REDF, root)
    for z in (0.2, 0.08):
        prim("cyl", "knob", (0.17, -0.11, z - 0.07 if z > 0.1 else z), (0.04, 0.04, 0.025), BAKELITE, root, axis="y", seg=10)
    prim("cube", "badge", (-0.2, -0.108, 0.25), (0.08, 0.005, 0.02), BRASS2, root)
    export(root, "radio.glb")

def make_chandelier():
    """Hangs from its origin (ceiling) downwards: brass arms, cut-glass tulips, crystal drops."""
    root = empty("chandelier")
    prim("cyl", "canopy", (0, 0, -0.03), (0.2, 0.2, 0.06), BRASS2, root, seg=12)
    prim("cyl", "rod", (0, 0, -0.35), (0.025, 0.025, 0.6), BRASS2, root, seg=8)
    prim("sphere", "hub", (0, 0, -0.68), (0.18, 0.18, 0.18), BRASS2, root, seg=12)
    for k in range(5):
        a = k * 2 * math.pi / 5 + 0.3
        ax, ay = math.cos(a), math.sin(a)
        prim("cube", "armh", (ax * 0.25, ay * 0.25, -0.72), (0.5, 0.025, 0.025), BRASS2, root, rot=(0, 0, a))
        prim("cone", "tulip", (ax * 0.5, ay * 0.5, -0.66), (0.16, 0.16, 0.18), CRYSTAL, root, seg=10, rot=(math.radians(180), 0, 0))
        prim("sphere", "bulb", (ax * 0.5, ay * 0.5, -0.69), (0.07, 0.07, 0.07), GLASS, root, seg=8)
        for j in range(3):
            prim("sphere", "drop", (ax * (0.28 + j * 0.1), ay * (0.28 + j * 0.1), -0.78 - (j % 2) * 0.05), (0.035, 0.035, 0.05), CRYSTAL, root, seg=6)
    prim("sphere", "centerdrop", (0, 0, -0.9), (0.06, 0.06, 0.1), CRYSTAL, root, seg=8)
    export(root, "chandelier.glb")

def make_kidsdesk():
    root = empty("kidsdesk")
    prim("cube", "top", (0, 0, 0.74), (1.5, 0.7, 0.05), VARN, root, bevel=0.015)
    for sx in (-0.7, 0.7):
        prim("cube", "side", (sx, 0, 0.36), (0.06, 0.64, 0.72), tone(VARN, 0.8), root, bevel=0.01)
    prim("cube", "drawerblock", (-0.4, 0, 0.5), (0.5, 0.62, 0.42), tone(VARN, 0.9), root, bevel=0.015)
    prim("cube", "drawer", (-0.4, -0.32, 0.55), (0.44, 0.015, 0.3), tone(VARN, 1.15), root, bevel=0.01)
    prim("sphere", "pull", (-0.4, -0.34, 0.55), (0.04, 0.03, 0.04), BRASS2, root, seg=8)
    # school satchel (leather), books, a Merkur crane (red and silver girders), pencils and a lamp
    prim("cube", "satchel", (0.5, 0.05, 0.9), (0.42, 0.12, 0.3), LEATHER, root, bevel=0.03)
    prim("cube", "flap", (0.5, -0.02, 0.98), (0.4, 0.04, 0.16), tone(LEATHER, 1.2), root, bevel=0.01)
    prim("cube", "buckle", (0.5, -0.05, 0.93), (0.05, 0.015, 0.05), BRASS2, root)
    prim("cube", "book1", (0.1, 0.05, 0.78), (0.26, 0.2, 0.04), tone(BLANKET, 0.9), root)
    prim("cube", "book2", (0.1, 0.05, 0.82), (0.24, 0.18, 0.04), PAINTBLUE, root)
    prim("cube", "craneBase", (-0.45, 0.0, 0.8), (0.2, 0.2, 0.05), PAINTRED, root, bevel=0.01)
    prim("cube", "craneMast", (-0.45, 0.0, 1.05), (0.04, 0.04, 0.5), STEEL, root)
    prim("cube", "craneMast2", (-0.4, 0.0, 1.05), (0.02, 0.02, 0.5), PAINTRED, root)
    prim("cube", "craneArm", (-0.28, 0.0, 1.28), (0.5, 0.03, 0.03), PAINTRED, root)
    prim("cube", "craneBrace", (-0.26, 0.0, 1.2), (0.42, 0.015, 0.015), STEEL, root, rot=(0, math.radians(-20), 0))
    prim("cyl", "craneRope", (-0.05, 0.0, 1.15), (0.006, 0.006, 0.22), DSTEEL, root, seg=4)
    prim("cube", "craneLoad", (-0.05, 0.0, 1.03), (0.07, 0.07, 0.05), YELLOWF, root)
    prim("cyl", "pencilcup", (0.75 - 0.1, -0.2, 0.82), (0.08, 0.08, 0.1), STEEL, root, seg=10)
    for k in range(4):
        prim("cyl", "pencil", (0.65 + k * 0.012, -0.2, 0.92), (0.01, 0.01, 0.12), [REDF, YELLOWF, PAINTBLUE, CREAM][k], root, seg=5, rot=(math.radians(k * 6 - 9), 0, 0))
    prim("cyl", "lampbase", (0.28, -0.1, 0.78), (0.14, 0.14, 0.04), PAINTRED, root, seg=10)
    prim("cyl", "lamparm", (0.3, -0.1, 0.96), (0.018, 0.018, 0.34), PAINTRED, root, rot=(0, math.radians(14), 0), seg=6)
    prim("cone", "lamphead", (0.36, -0.1, 1.15), (0.15, 0.15, 0.1), PAINTRED, root, seg=10)
    prim("sphere", "lampbulb", (0.36, -0.1, 1.1), (0.06, 0.06, 0.05), NEON_Y, root)
    export(root, "kidsdesk.glb")

def make_poster_misha():
    root = empty("poster_misha")
    prim("cube", "paper", (0, 0, 0), (0.8, 0.03, 1.1), CREAM, root)
    prim("sphere", "face", (0, -0.03, 0.12), (0.5, 0.04, 0.5), WOODB, root, seg=14)
    for sx in (-1, 1):
        prim("sphere", "ear", (sx * 0.22, -0.03, 0.34), (0.16, 0.04, 0.16), WOODB, root, seg=10)
        prim("sphere", "eye", (sx * 0.1, -0.055, 0.18), (0.05, 0.02, 0.05), BLACK, root, seg=8)
    prim("sphere", "muzzle", (0, -0.055, 0.04), (0.2, 0.04, 0.16), tone(WOODB, 1.5), root, seg=10)
    prim("sphere", "nose", (0, -0.075, 0.08), (0.06, 0.02, 0.04), BLACK, root, seg=8)
    for k, c in enumerate((PAINTBLUE, YELLOWF, BLACK, GREEN, REDF)):
        prim("torus", "ring", (-0.28 + k * 0.14, -0.04, -0.36 + (k % 2) * -0.1 * -1), (0.2, 0.2, 0.2), c, root, rot=(math.radians(90), 0, 0), seg=16)
    prim("cube", "title", (0, -0.035, -0.5), (0.5, 0.01, 0.05), REDF, root)
    prim("cube", "frame", (0, 0.0, 0.57), (0.84, 0.04, 0.03), VARN, root)
    prim("cube", "frameb", (0, 0.0, -0.57), (0.84, 0.04, 0.03), VARN, root)
    export(root, "poster_misha.glb")

def make_poster_cs():
    root = empty("poster_cs")
    prim("cube", "paper", (0, 0, 0), (0.8, 0.03, 1.1), CREAM, root)
    prim("cube", "red", (0, -0.025, 0.25), (0.8, 0.012, 0.3), FLAGRED, root)
    prim("cube", "blue", (0, -0.025, -0.25), (0.8, 0.012, 0.3), FLAGBLUE, root)
    prim("cone", "tri", (-0.2, -0.03, 0.0), (0.6, 0.6, 0.012), FLAGBLUE, root, seg=3, rot=(math.radians(90), math.radians(90), 0))
    prim("cube", "stick", (0.1, -0.05, 0.05), (0.7, 0.025, 0.04), WOODB, root, rot=(0, math.radians(-35), 0))
    prim("cyl", "puck", (0.28, -0.06, -0.12), (0.12, 0.12, 0.04), BLACK, root, axis="y", seg=12)
    prim("cube", "title", (0, -0.035, -0.5), (0.55, 0.01, 0.06), REDF, root)
    prim("cube", "frame", (0, 0.0, 0.57), (0.84, 0.04, 0.03), VARN, root)
    prim("cube", "frameb", (0, 0.0, -0.57), (0.84, 0.04, 0.03), VARN, root)
    export(root, "poster_cs.glb")

def make_coffeetable():
    root = empty("coffeetable")
    prim("cube", "top", (0, 0, 0.42), (1.1, 0.6, 0.03), CRYSTAL, root, bevel=0.01)
    prim("cube", "frame", (0, 0, 0.4), (1.14, 0.64, 0.03), VENEER, root, bevel=0.01)
    for sx in (-0.5, 0.5):
        for sy in (-0.25, 0.25):
            prim("cone", "leg", (sx, sy, 0.2), (0.07, 0.07, 0.4), VENEER, root, seg=8, rot=(math.radians(180), 0, 0))
    prim("cube", "shelf", (0, 0, 0.12), (1.0, 0.5, 0.02), tone(VENEER, 0.8), root)
    prim("cyl", "ashtray", (-0.3, 0.05, 0.46), (0.16, 0.16, 0.035), CRYSTAL, root, seg=12)
    prim("cube", "magazine", (0.1, -0.05, 0.445), (0.28, 0.2, 0.012), REDF, root, rot=(0, 0, math.radians(14)))
    prim("cyl", "cup", (0.38, 0.1, 0.47), (0.07, 0.07, 0.07), CREAM, root, seg=10)
    prim("cyl", "saucer", (0.38, 0.1, 0.447), (0.12, 0.12, 0.01), CREAM, root, seg=12)
    export(root, "coffeetable.glb")

def make_plant():
    root = empty("plant")
    prim("cyl", "pot", (0, 0, 0.17), (0.34, 0.34, 0.34), POTGLAZE, root, seg=12)
    prim("cyl", "rim", (0, 0, 0.35), (0.38, 0.38, 0.05), POTGLAZE, root, seg=12)
    prim("cyl", "soil", (0, 0, 0.36), (0.3, 0.3, 0.02), BARK, root, seg=10)
    rnd = random.Random(31)
    for k in range(14):
        a = k * 2.4
        r = 0.1 + (k % 4) * 0.07
        h = 0.5 + (k % 5) * 0.18
        prim("cyl", "stem", (math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, 0.36 + h / 2), (0.012, 0.012, h), LEAF, root, seg=4,
             rot=(math.sin(a) * 0.25, -math.cos(a) * 0.25, 0))
        prim("sphere", "leaf", (math.cos(a) * r, math.sin(a) * r, 0.36 + h), (0.3, 0.05, 0.2), LEAFP, root, seg=8,
             rot=(0, math.radians(rnd.uniform(-25, 25)), a))
    export(root, "plant.glb")


# ---------------------------------------------------------------- the village of Lhota: prefab houses, estate block, services
# Origin: bottom-front-centre, body extends toward +Y. Window sills at z=0.98 and window centres at
# x = -1.9, 0.0 (and 1.9 / 2.1 where noted) so villagers can lean out exactly like in the old houses.

MERGE_NAMES = set()

def merge_static(root):
    """Join all child meshes that share a material (fewer scene nodes for big static props)."""
    groups = {}
    for o in list(root.children):
        if o.type == "MESH" and o.data.materials:
            groups.setdefault(o.data.materials[0].name, []).append(o)
    for objs in groups.values():
        if len(objs) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.join()

def export_static(root, name):
    merge_static(root)
    export(root, name + ".glb")

def seams(root, W, H, y, x0=None, pw=1.5, ph=3.0, col=None, z0=0.0):
    """Grid of panel joints on a facade at depth y (a prefab concrete look)."""
    col = col or tone(PANELC, 0.72)
    x0 = -W / 2 if x0 is None else x0
    k = 0
    while x0 + k * pw <= W / 2 + 0.01:
        prim("cube", "vseam", (x0 + k * pw, y, z0 + H / 2), (0.03, 0.03, H), col, root)
        k += 1
    k = 0
    while z0 + k * ph <= z0 + H + 0.01:
        prim("cube", "hseam", (0, y, z0 + k * ph), (W, 0.03, 0.03), col, root)
        k += 1

def win(root, x, z, w=1.4, h=1.7, frame=None, curtain=True):
    frame = frame or FRAME
    prim("cube", "winframe", (x, -0.02, z), (w, 0.06, h), frame, root, bevel=0.025)
    prim("cube", "winglass", (x, -0.07, z), (w - 0.25, 0.05, h - 0.25), GLASS, root)
    prim("cube", "winbar", (x, -0.11, z), (0.05, 0.04, h - 0.25), frame, root)
    prim("cube", "winbar2", (x, -0.11, z), (w - 0.25, 0.04, 0.05), frame, root)
    prim("cube", "sill", (x, -0.2, z - h / 2 - 0.04), (w + 0.2, 0.4, 0.08), CONCRETE, root, bevel=0.015)
    if curtain:
        for sx in (-1, 1):
            prim("cube", "curtain", (x + sx * (w / 2 - 0.22), -0.105, z), (0.2, 0.03, h - 0.3), CURT, root, bevel=0.01)

def win_back(root, x, z, back, w=1.4, h=1.7):
    """A window in the back wall (the face at y = back, looking toward +Y): frame, glass, cross bars and a sill."""
    prim("cube", "winframe", (x, back + 0.02, z), (w, 0.06, h), FRAME, root, bevel=0.025)
    prim("cube", "winglass", (x, back + 0.07, z), (w - 0.25, 0.05, h - 0.25), GLASS, root)
    prim("cube", "winbar", (x, back + 0.11, z), (0.05, 0.04, h - 0.25), FRAME, root)
    prim("cube", "winbar2", (x, back + 0.11, z), (w - 0.25, 0.04, 0.05), FRAME, root)
    prim("cube", "sill", (x, back + 0.2, z - h / 2 - 0.04), (w + 0.2, 0.4, 0.08), CONCRETE, root, bevel=0.015)

def door(root, x, w=1.0, h=2.0, mat=None, step=True):
    mat = mat or DWOOD
    prim("cube", "door", (x, -0.04, h / 2), (w, 0.1, h), mat, root, bevel=0.03)
    prim("cube", "doorframe", (x, -0.02, h / 2 + 0.05), (w + 0.2, 0.06, h + 0.15), FRAME, root, bevel=0.02)
    prim("sphere", "knob", (x - w / 2 + 0.15, -0.12, h / 2), (0.09, 0.09, 0.09), BRASS2, root, seg=10)
    if step:
        prim("cube", "step", (x, -0.45, 0.08), (w + 0.5, 0.7, 0.16), CONCRETE, root, bevel=0.02)

def make_house_kostka(name, wall, roof):
    """Two-storey prefab 'cube' family house (kostka) with a hipped tile roof and a balcony over the door."""
    root = empty(name)
    W, D, H = 7.0, 6.0, 5.6
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.04)
    seams(root, W, H, -0.02, pw=1.75, ph=2.8, col=tone(wall, 0.8))
    prim("cube", "base", (0, D / 2 - 0.05, 0.15), (W + 0.15, D + 0.1, 0.3), CONCRETE, root, bevel=0.03)
    prim("cube", "eave", (0, D / 2, H + 0.1), (W + 0.7, D + 0.7, 0.18), tone(wall, 0.6), root, bevel=0.03)
    prim("cone", "roof", (0, D / 2, H + 1.0), (W * 1.5, D * 1.5, 1.7), roof, root, seg=4, rot=(0, 0, math.radians(45)))
    prim("cyl", "gutter", (0, -0.36, H - 0.0), (0.1, 0.1, W + 0.7), STEEL, root, axis="x", seg=10)
    prim("cyl", "downspout", (W / 2 + 0.3, -0.3, H / 2), (0.07, 0.07, H), STEEL, root, seg=8)
    for x in (-1.9, 0.0):
        win(root, x, 1.8)
    door(root, 2.1)
    prim("cube", "canopy", (2.1, -0.4, 2.35), (1.5, 0.9, 0.08), tone(roof, 0.8), root, bevel=0.02, rot=(math.radians(8), 0, 0))
    # upper floor: three windows and a balcony with railing
    for x in (-1.9, 0.0):
        win(root, x, 4.5)
    prim("cube", "balconyslab", (2.1, -0.65, 3.0), (1.9, 1.2, 0.16), CONCRETE, root, bevel=0.02)
    for k in range(7):
        prim("cube", "baluster", (1.25 + k * 0.28, -1.2, 3.55), (0.04, 0.04, 0.9), PAINTRED2, root)
    prim("cube", "handrail", (2.1, -1.2, 4.0), (1.95, 0.06, 0.06), PAINTRED2, root)
    for sx in (-0.9, 0.9):
        prim("cube", "balsides", (2.1 + sx, -0.7, 3.55), (0.04, 1.1, 0.9), PAINTRED2, root)
    prim("cube", "balcdoor", (2.1, -0.04, 4.0), (0.9, 0.1, 1.9), DWOOD, root, bevel=0.03)
    prim("cube", "balcglass", (2.1, -0.1, 4.2), (0.6, 0.03, 1.1), GLASS, root)
    for k, c in enumerate((REDF, PINKF, YELLOWF)):
        prim("cyl", "pot", (1.5 + k * 0.5, -1.15, 3.3), (0.18, 0.18, 0.2), POTGLAZE, root, seg=8)
        prim("sphere", "bloom", (1.5 + k * 0.5, -1.15, 3.5), (0.16, 0.16, 0.14), c, root, seg=6)
    prim("cube", "numberplate", (-3.0, -0.07, 1.9), (0.3, 0.02, 0.2), STEEL, root)
    prim("cube", "chimney", (-2.0, D / 2 + 0.4, H + 1.2), (0.7, 0.7, 1.4), BRICK, root, bevel=0.02)
    prim("cube", "chimcap", (-2.0, D / 2 + 0.4, H + 1.95), (0.85, 0.85, 0.1), CONCRETE, root)
    export_static(root, name)

def make_house_bungalow(name, wall, roof):
    """Single-storey prefab bungalow with a flat roof and an integral garage."""
    root = empty(name)
    W, D, H = 9.0, 3.4, 3.0
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.04)
    seams(root, W, H, -0.02, pw=1.5, ph=3.0, col=tone(wall, 0.8))
    prim("cube", "base", (0, D / 2 - 0.05, 0.15), (W + 0.15, D + 0.1, 0.3), CONCRETE, root, bevel=0.03)
    prim("cube", "roof", (0, D / 2, H + 0.12), (W + 0.5, D + 0.5, 0.24), PANELB, root, bevel=0.04)
    prim("cube", "parapet", (0, -0.28, H + 0.34), (W + 0.5, 0.1, 0.2), CONCRETE, root, bevel=0.02)
    for x in (-1.9, 0.0):
        win(root, x, 1.8)
    door(root, -3.4)
    prim("cube", "canopy", (-3.4, -0.4, 2.35), (1.4, 0.9, 0.08), PANELB, root, bevel=0.02)
    # garage with a ribbed metal up-and-over door
    prim("cube", "garageframe", (3.1, -0.03, 1.2), (2.9, 0.06, 2.4), CONCRETE, root, bevel=0.02)
    prim("cube", "garagedoor", (3.1, -0.07, 1.15), (2.6, 0.05, 2.2), GARAGEM, root, bevel=0.015)
    for k in range(7):
        prim("cube", "rib", (3.1, -0.1, 0.25 + k * 0.32), (2.6, 0.02, 0.025), tone(GARAGEM, 0.7), root)
    prim("cube", "garagehandle", (3.1, -0.12, 0.95), (0.4, 0.03, 0.04), CHROME, root)
    prim("cube", "garagelight", (3.1, -0.1, 2.55), (0.4, 0.08, 0.1), GLASS, root)
    prim("cyl", "flue", (-2.2, D / 2, H + 0.7), (0.25, 0.25, 0.9), DSTEEL, root, seg=10)
    prim("cyl", "mast", (2.6, D / 2, H + 1.6), (0.07, 0.07, 2.2), STEEL, root)
    for i, zz in enumerate((H + 2.2, H + 1.8, H + 1.4)):
        prim("cube", "arm", (2.6, D / 2, zz), (0.04, 0.9 - i * 0.2, 0.04), STEEL, root)
    prim("cyl", "gutter", (0, -0.28, H - 0.15), (0.07, 0.07, W), STEEL, root, axis="x", seg=8)
    export_static(root, name)

def balcony(root, x, zc, infill, laundry=None, prnd=None):
    """A real balcony sticking 1.1 m out of the facade (not a flat coloured patch): a dark door/window behind it, a floor slab, two side walls,
    a coloured front parapet with a steel handrail on top and some laundry on a line inside. zc = window centre of the floor."""
    prim("cube", "loggia", (x, 0.05, zc), (1.8, 0.4, 2.0), DARK, root)
    prim("cube", "balcslab", (x, -0.55, zc - 1.0), (2.3, 1.1, 0.16), CONCRETE, root, bevel=0.02)
    prim("cube", "balcsoffit", (x, -0.55, zc - 1.1), (2.24, 1.04, 0.04), tone(CONCRETE, 0.7), root)
    for sx in (-1.11, 1.11):
        prim("cube", "balcside", (x + sx, -0.55, zc - 0.45), (0.08, 1.1, 0.95), tone(CONCRETE, 1.08), root, bevel=0.01)
    prim("cube", "infill", (x, -1.07, zc - 0.45), (2.3, 0.07, 0.95), infill, root, bevel=0.015)
    prim("cube", "handrail", (x, -1.07, zc + 0.06), (2.34, 0.1, 0.06), DSTEEL, root)
    if laundry:
        prim("cyl", "line", (x, -0.75, zc + 0.6), (0.01, 0.01, 2.0), DSTEEL, root, axis="x", seg=4)
        for k, c in enumerate(laundry):
            if prnd is None or prnd.random() < 0.6:
                prim("cube", "laundry", (x - 0.55 + k * 0.36, -0.75, zc + 0.32 - (k % 2) * 0.12), (0.22, 0.03, 0.45), c, root)

def make_panelak(name, wall, accent):
    """Small three-storey prefab block of flats: panel joints, loggias with laundry, stairwell window, roof antennas."""
    root = empty(name)
    W, D, H = 12.0, 4.5, 9.4
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.03)
    seams(root, W, H, -0.02, x0=-5.4, pw=1.8, ph=3.0, z0=0.0, col=tone(wall, 0.78))
    prim("cube", "plinth", (0, -0.03, 0.4), (W + 0.1, 0.08, 0.8), tone(wall, 0.65), root)
    prim("cube", "roof", (0, D / 2, H + 0.1), (W + 0.3, D + 0.3, 0.22), tone(wall, 0.7), root, bevel=0.03)
    prim("cube", "parapet", (0, -0.12, H + 0.35), (W + 0.3, 0.1, 0.4), tone(wall, 0.85), root, bevel=0.02)
    # weathered concrete: every panel a slightly different tone, rain streaks under the windows (cheap: merged by material)
    prnd = random.Random(sum(ord(ch) for ch in name))
    for k in range(7):
        for fl in range(3):
            f = prnd.choice((0.95, 0.97, 1.0, 1.02, 1.04))
            prim("cube", "panelplate", (-4.5 + k * 1.8, -0.03, 1.5 + fl * 3.0), (1.74, 0.012, 2.94), tone(wall, f), root)
    for fl in range(3):
        for x in (-4.0, -1.9, 0.0, 2.1):
            prim("cube", "stain", (x, -0.032, 0.6 + fl * 3.0), (0.5 + prnd.random() * 0.4, 0.01, 1.1 + prnd.random() * 0.7), tone(wall, 0.8), root)
    for fl in range(3):
        zc = 1.8 + fl * 3.0
        for x in (-4.0, -1.9, 0.0):
            win(root, x, zc, curtain=True)
        if fl == 0:
            win(root, 2.1, zc)
        else:
            balcony(root, 2.1, zc, accent if fl == 1 else tone(accent, 0.8), (REDF, CREAM, tone(SWEATER, 1.0), YELLOWF))
    # stairwell: tall window strip and the entrance with a concrete canopy
    for fl in range(3):
        prim("cube", "stairwin", (4.4, -0.03, 3.3 + fl * 3.0), (0.9, 0.06, 1.1), tone(FRAME, 0.95), root, bevel=0.02)
        prim("cube", "stairglass", (4.4, -0.07, 3.3 + fl * 3.0), (0.7, 0.05, 0.9), GLASS, root)
    door(root, 4.4, 1.1, 2.1, tone(DWOOD, 1.2), True)
    prim("cube", "entrycanopy", (4.4, -0.7, 2.55), (1.9, 1.5, 0.14), CONCRETE, root, bevel=0.02)
    for sx in (-0.85, 0.85):
        prim("cube", "entrypost", (4.4 + sx, -1.35, 1.25), (0.1, 0.1, 2.5), CONCRETE, root)
    prim("cube", "mailboxes", (3.6, -0.1, 1.2), (0.4, 0.05, 0.5), DSTEEL, root)
    for k in range(6):
        prim("cube", "mailslot", (3.5 + (k % 2) * 0.17, -0.14, 1.0 + (k // 2) * 0.16), (0.12, 0.01, 0.1), YELLOWF, root)
    # roof: forest of TV antennas, chimney vents, water tank
    for ax in (-4.5, -2.5, -0.5, 1.5, 3.2):
        prim("cyl", "mast", (ax, D / 2, H + 1.4), (0.05, 0.05, 2.2), STEEL, root, seg=6)
        for i, zz in enumerate((H + 2.2, H + 1.8, H + 1.4)):
            prim("cube", "arm", (ax, D / 2, zz), (0.03, 0.9 - i * 0.2, 0.03), STEEL, root)
    for vx in (-5.0, 5.0):
        prim("cyl", "vent", (vx, D / 2 + 0.5, H + 0.7), (0.4, 0.4, 0.9), DSTEEL, root, seg=10)
        prim("cone", "ventcap", (vx, D / 2 + 0.5, H + 1.25), (0.55, 0.55, 0.2), DSTEEL, root, seg=10)
    prim("cube", "stairroof", (4.4, 0.5, H + 0.7), (2.0, 2.2, 1.0), tone(wall, 0.9), root, bevel=0.02)
    prim("sphere", "blink", (-4.5, D / 2, H + 2.65), (0.12, 0.12, 0.12), EYE_R, root)
    export_static(root, name)

def make_panelak_tall(name, floors, wall, accent, accent2):
    """Tall prefab block of flats (milestone 5): a strict 2 m panel grid, every window centred in its panel, floor slabs on a 3 m grid,
    loggias over the whole height, a stairwell strip with the entrance, a roof with a lift house, antennas and a water tank."""
    root = empty(name)
    W, D, FH = 12.0, 5.5, 3.0
    H = floors * FH
    prnd = random.Random(sum(ord(ch) for ch in name))
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), wall, root, bevel=0.03)
    prim("cube", "plinth", (0, -0.04, 0.45), (W + 0.12, 0.1, 0.9), tone(wall, 0.62), root)
    # panel plates on the exact 2 x 3 m grid, a tone each, and the joints between them
    for k in range(6):
        for fl in range(floors):
            f = prnd.choice((0.95, 0.97, 1.0, 1.02, 1.04))
            prim("cube", "panelplate", (-5.0 + k * 2.0, -0.03, 1.5 + fl * FH), (1.94, 0.012, 2.94), tone(wall, f), root)
    for k in range(7):
        prim("cube", "vseam", (-6.0 + k * 2.0, -0.02, H / 2), (0.04, 0.04, H), tone(wall, 0.74), root)
    for fl in range(floors + 1):
        prim("cube", "hseam", (0, -0.02, fl * FH), (W, 0.04, 0.05), tone(wall, 0.74), root)
    # a slightly darker band at every floor slab and a cornice
    for fl in range(1, floors):
        prim("cube", "slabband", (0, -0.06, fl * FH), (W + 0.06, 0.08, 0.22), tone(wall, 0.9), root)
    prim("cube", "roof", (0, D / 2, H + 0.12), (W + 0.4, D + 0.4, 0.26), tone(wall, 0.68), root, bevel=0.03)
    prim("cube", "parapet", (0, -0.13, H + 0.42), (W + 0.4, 0.12, 0.5), tone(wall, 0.84), root, bevel=0.02)
    # windows: bays at x = -5, -3, -1, 1; the bay at x = 3 is a window on the ground floor and a loggia above; the stairwell bay is x = 5
    for fl in range(floors):
        zc = 1.8 + fl * FH
        for x in (-5.0, -3.0, -1.0, 1.0):
            win(root, x, zc, curtain=True)
        if fl == 0:
            win(root, 3.0, zc)
        else:
            balcony(root, 3.0, zc, accent if fl % 2 else accent2, (REDF, CREAM, tone(SWEATER, 1.0), YELLOWF), prnd)
        prim("cube", "stairwin", (5.0, -0.03, zc + 1.4 if fl else 3.3), (0.9, 0.06, 1.1), tone(FRAME, 0.95), root, bevel=0.02)
        prim("cube", "stairglass", (5.0, -0.07, zc + 1.4 if fl else 3.3), (0.7, 0.05, 0.9), GLASS, root)
    # the back of the block has windows too (seen at the end of the street, where the blocks stand across it at the square)
    for k in range(6):
        for fl in range(floors):
            prim("cube", "panelplate", (-5.0 + k * 2.0, D + 0.03, 1.5 + fl * FH), (1.94, 0.012, 2.94), tone(wall, prnd.choice((0.93, 0.97, 1.0, 1.03))), root)
    for fl in range(floors):
        for x in (-5.0, -3.0, -1.0, 1.0, 3.0, 5.0):
            win_back(root, x, 1.8 + fl * FH, D)
        prim("cube", "slabband", (0, D + 0.06, (fl + 1) * FH), (W + 0.06, 0.08, 0.22), tone(wall, 0.9), root)
    for fl in range(floors):       # rain streaks under the windows
        for x in (-5.0, -3.0, -1.0, 1.0):
            prim("cube", "stain", (x, -0.032, 0.65 + fl * FH), (0.5 + prnd.random() * 0.4, 0.01, 0.9 + prnd.random() * 0.7), tone(wall, 0.82), root)
    door(root, 5.0, 1.1, 2.1, tone(DWOOD, 1.2), True)
    prim("cube", "entrycanopy", (5.0, -0.7, 2.55), (1.9, 1.5, 0.14), CONCRETE, root, bevel=0.02)
    for sx in (-0.85, 0.85):
        prim("cube", "entrypost", (5.0 + sx, -1.35, 1.25), (0.1, 0.1, 2.5), CONCRETE, root)
    prim("cube", "mailboxes", (4.1, -0.1, 1.2), (0.4, 0.05, 0.5), DSTEEL, root)
    # roof: lift house, water tank, forest of TV antennas, vents, a blinking light
    prim("cube", "liftroom", (5.0, D / 2, H + 0.9), (2.2, 2.6, 1.3), tone(wall, 0.9), root, bevel=0.02)
    prim("cyl", "tank", (-4.6, D / 2, H + 0.9), (1.4, 1.4, 1.2), LMETAL, root, seg=14)
    for ax in (-2.8, -1.0, 0.8, 2.6):
        prim("cyl", "mast", (ax, D / 2, H + 1.6), (0.05, 0.05, 2.6), STEEL, root, seg=6)
        for i, zz in enumerate((H + 2.6, H + 2.1, H + 1.6)):
            prim("cube", "arm", (ax, D / 2, zz), (0.03, 0.9 - i * 0.2, 0.03), STEEL, root)
    prim("sphere", "blink", (-4.6, D / 2, H + 2.0), (0.12, 0.12, 0.12), EYE_R, root)
    export_static(root, name)

# --- the square (milestone 6): rocket monument, brutalist culture house, closed department store, the Central Committee building (UV)
BCONC = mat("bconc", "#9c9a96", rough=1.0); BCONC2 = mat("bconc2", "#85837f", rough=1.0); BCONC3 = mat("bconc3", "#b0aea8", rough=1.0)
BFORM = mat("bform", "#6d6b68", rough=1.0); STARRED = mat("starred", "#d8261e", rough=0.5, em=0.6, ehex="#ff3a2a")
SHUTTER = mat("shutter", "#59616b", rough=0.55, metal=0.6); ROCKETW = mat("rocketw", "#e8e6df", rough=0.35, metal=0.3)
UVSTONE = mat("uvstone", "#b9b3a4", rough=0.9); UVDARK = mat("uvdark", "#3b2a22", rough=0.8)

def star(root, x, y, z, r, m):
    """A flat five-point star made of two crossed diamonds and a bar (cheap, reads fine at distance)."""
    for k in range(5):
        a = math.radians(90 + k * 72)
        prim("cube", "starray", (x + math.cos(a) * r * 0.5, y, z + math.sin(a) * r * 0.5), (r * 0.34, 0.12, r * 1.0), m, root, rot=(0, a - math.radians(90), 0))
    prim("cyl", "starhub", (x, y, z), (r * 0.7, r * 0.7, 0.14), m, root, axis="y", seg=10)

def stairs(root, x, w, steps, rise, run, y0=0.0, m=None):
    for i in range(steps):
        prim("cube", "step", (x, y0 - run * (steps - 1 - i) - run / 2, rise * (i + 1) / 2), (w, run, rise * (i + 1)), m or BCONC3, root, bevel=0.02)

def make_raketa(name):
    """Monument: a Vostok-like rocket on a stepped plinth with a red star. Footprint 6 x 6, 16 m tall."""
    root = empty(name)
    prim("cube", "base1", (0, 0, 0.25), (7.0, 7.0, 0.5), BCONC3, root, bevel=0.04)
    prim("cube", "base2", (0, 0, 0.9), (5.4, 5.4, 0.8), BCONC, root, bevel=0.04)
    prim("cube", "plinth", (0, 0, 2.4), (3.6, 3.6, 2.2), BCONC2, root, bevel=0.04)
    prim("cube", "plaque", (0, -1.82, 2.0), (2.0, 0.06, 0.9), tone(BRASS2, 0.9), root)
    star(root, 0, -1.84, 3.0, 0.9, STARRED)
    prim("cube", "cap", (0, 0, 3.6), (3.9, 3.9, 0.25), BCONC3, root, bevel=0.03)
    # the rocket: four boosters around a core, red bands, nose cone, little ring fins
    prim("cyl", "core", (0, 0, 9.0), (1.5, 1.5, 10.0), ROCKETW, root, seg=24)
    prim("cone", "nose", (0, 0, 15.2), (1.5, 1.5, 3.2), ROCKETW, root, seg=24)
    prim("cyl", "band1", (0, 0, 11.0), (1.56, 1.56, 0.5), STARRED, root, seg=24)
    prim("cyl", "band2", (0, 0, 7.2), (1.56, 1.56, 0.5), STARRED, root, seg=24)
    for k in range(4):
        a = math.radians(45 + k * 90)
        bx, by = math.cos(a) * 1.15, math.sin(a) * 1.15
        prim("cyl", "booster", (bx, by, 6.6), (0.75, 0.75, 6.0), ROCKETW, root, seg=16)
        prim("cone", "boosternose", (bx, by, 10.3), (0.75, 0.75, 1.4), ROCKETW, root, seg=16)
        prim("cube", "fin", (bx * 1.9, by * 1.9, 4.6), (0.1, 0.9, 1.6), STARRED, root, rot=(0, 0, a))
    prim("cyl", "nozzlering", (0, 0, 4.2), (1.7, 1.7, 0.4), DSTEEL, root, seg=20)
    prim("cube", "gantry", (0, 0, 8.0), (0.2, 0.2, 9.0), DSTEEL, root)
    export_static(root, name)

def make_kulturni_dum(name):
    """Brutalist culture house: a heavy board-marked concrete box, an overhanging upper volume on square piers, deep window slits, wide steps. 20 x 14, 13 m."""
    root = empty(name)
    W, D = 20.0, 14.0
    prim("cube", "plinth", (0, D / 2, 0.4), (W + 0.4, D + 0.4, 0.8), BFORM, root, bevel=0.03)
    prim("cube", "ground", (0, D / 2 + 1.5, 2.4), (W - 4.0, D - 3.0, 3.2), BCONC2, root, bevel=0.04)       # recessed ground floor
    for px in (-8.5, -5.5, -2.5, 0.5, 3.5, 6.5, 9.5):                                                     # piers carrying the upper volume
        if abs(px - 0.5) < 0.1:
            continue
        prim("cube", "pier", (px, 1.4, 3.2), (1.2, 1.2, 6.4), BCONC, root, bevel=0.03)
    prim("cube", "upper", (0, D / 2 + 0.3, 8.6), (W, D + 0.6, 4.8), BCONC, root, bevel=0.04)             # the overhanging volume
    prim("cube", "top", (-3.0, D / 2 + 1.5, 11.9), (W * 0.6, D - 3.0, 1.8), BCONC3, root, bevel=0.04)    # a stepped top
    prim("cube", "cornice", (0, D / 2 + 0.3, 11.1), (W + 0.5, D + 0.9, 0.35), BFORM, root, bevel=0.03)
    # board-marked formwork lines on the upper face and deep window slits with concrete frames
    for k in range(10):
        prim("cube", "formline", (0, -0.03, 6.4 + k * 0.5), (W, 0.03, 0.04), BFORM, root)
    for k in range(8):
        wx = -8.4 + k * 2.4
        prim("cube", "slitframe", (wx, -0.14, 8.6), (1.3, 0.34, 3.2), BFORM, root, bevel=0.03)
        prim("cube", "slit", (wx, -0.34, 8.6), (0.8, 0.06, 2.8), CGLASS, root)
        if k % 3 == 1:
            prim("cube", "slitlit", (wx, -0.37, 8.4), (0.7, 0.03, 1.4), GLASS, root)
    # the ground floor: a glass wall behind the piers, double doors, a canopy and wide steps
    prim("cube", "glasswall", (0.5, 1.4, 2.3), (8.0, 0.12, 3.4), CGLASS, root)
    for k in range(9):
        prim("cube", "mullion", (-3.2 + k * 0.8, 1.32, 2.3), (0.06, 0.06, 3.4), DSTEEL, root)
    prim("cube", "lobbyglow", (0.5, 1.3, 1.9), (6.0, 0.03, 2.4), GLASS, root)
    prim("cube", "canopy", (0.5, -0.7, 4.55), (8.4, 3.6, 0.25), BCONC3, root, bevel=0.03)
    stairs(root, 0.5, 11.0, 6, 0.16, 0.5, y0=0.9, m=BCONC3)
    # a relief panel and the lettering band
    prim("cube", "relief", (-6.5, -0.12, 2.6), (3.0, 0.12, 3.0), BCONC3, root, bevel=0.03)
    for k in range(5):
        prim("cube", "reliefbar", (-7.6 + k * 0.55, -0.2, 2.6 + (k % 2) * 0.4 - 0.2), (0.3, 0.1, 1.2 + (k % 3) * 0.3), BFORM, root)
    prim("cube", "signband", (0.5, -0.45, 5.15), (8.0, 0.16, 0.8), STARRED, root, bevel=0.02)
    star(root, -9.2, -0.3, 8.6, 0.9, STARRED)
    for k in range(3):
        prim("cyl", "flagpole", (7.5 + k * 0.8, -2.8, 3.5), (0.05, 0.05, 7.0), STEEL, root, seg=6)
        prim("cube", "flag", (7.8 + k * 0.8, -2.8, 6.4), (0.6, 0.02, 0.4), [FLAGRED, FLAGBLUE, CREAM][k], root)
    for ax in (4.0, 6.0, 8.0):
        prim("cyl", "ac", (ax, D / 2, 12.5), (0.9, 0.9, 0.5), LMETAL, root, seg=12)
    export_static(root, name)

def make_obchodni_dum(name):
    """A department store, shut: a concrete frame filled with roll-down shutters and boarded glass, a sign band on top. 20 x 12, 10 m."""
    root = empty(name)
    W, D, H = 20.0, 12.0, 10.0
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), BCONC3, root, bevel=0.03)
    prim("cube", "plinth", (0, D / 2, 0.35), (W + 0.3, D + 0.3, 0.7), BFORM, root, bevel=0.03)
    # a grid of tall panels: shutters at the ground floor, tinted ribbon windows above, concrete mullions between
    for k in range(9):
        x = -8.0 + k * 2.0
        prim("cube", "shutter", (x, -0.1, 2.2), (1.7, 0.14, 3.0), SHUTTER, root, bevel=0.015)
        for r in range(6):
            prim("cube", "shutterrib", (x, -0.19, 0.9 + r * 0.5), (1.7, 0.03, 0.05), DSTEEL, root)
        prim("cube", "lockbox", (x, -0.2, 0.85), (0.4, 0.05, 0.14), BRASS2, root)
    for fl in range(2):
        z = 5.6 + fl * 2.2
        prim("cube", "ribbon", (0, -0.12, z), (W - 0.6, 0.12, 1.5), CGLASS, root)
        for k in range(11):
            prim("cube", "mull", (-9.0 + k * 1.8, -0.2, z), (0.2, 0.2, 1.7), BCONC, root, bevel=0.02)
    # boards on a few broken panes and the lights of the night watchman
    for x, z in ((-5.4, 5.6), (1.8, 7.8), (6.6, 5.6)):
        prim("cube", "board", (x, -0.3, z), (1.6, 0.04, 1.2), WOODB, root, rot=(0, 0, math.radians(3)))
    prim("cube", "watchlight", (-1.8, -0.22, 7.8), (1.4, 0.03, 1.2), GLASS, root)
    prim("cube", "roof", (0, D / 2, H + 0.2), (W + 0.6, D + 0.6, 0.4), BFORM, root, bevel=0.03)
    prim("cube", "signband", (0, -0.5, H - 0.6), (W - 1.0, 0.18, 1.0), SIGNR, root, bevel=0.02)
    prim("cube", "signglow", (0, -0.62, H - 0.6), (W - 1.4, 0.03, 0.7), tone(SIGNR, 1.3), root)
    prim("cube", "closed", (0, -0.3, 3.9), (3.4, 0.05, 0.7), CREAM, root)         # a paper notice on the shutters ("closed")
    for sx in (-1, 1):
        prim("cube", "pylon", (sx * 7.2, -1.2, 12.0), (0.5, 0.5, 4.0), DSTEEL, root)
    export_static(root, name)

def make_uv(name):
    """Central Committee building: monumental, symmetrical, a columned portico, a pediment, wide steps and a double door. 22 x 12, 16 m."""
    root = empty(name)
    W, D, H = 22.0, 12.0, 14.0
    prim("cube", "body", (0, D / 2, H / 2), (W, D, H), UVSTONE, root, bevel=0.05)
    prim("cube", "plinth", (0, D / 2, 0.6), (W + 0.5, D + 0.5, 1.2), BCONC2, root, bevel=0.04)
    for k in range(9):                                       # strict rows of tall windows on the two wings
        for side in (-1, 1):
            wx = side * (5.5 + (k % 3) * 2.6)
            wz = 4.0 + (k // 3) * 3.5
            prim("cube", "winrec", (wx, -0.1, wz), (1.4, 0.3, 2.2), BCONC, root, bevel=0.02)
            prim("cube", "win", (wx, -0.26, wz), (1.0, 0.05, 1.8), CGLASS, root)
    prim("cube", "cornice", (0, D / 2, H + 0.3), (W + 0.8, D + 0.8, 0.6), BCONC3, root, bevel=0.04)
    prim("cube", "attic", (0, D / 2, H + 1.2), (W - 1.0, D - 1.0, 1.2), UVSTONE, root, bevel=0.04)
    # the portico: six square columns, an entablature and a shallow pediment
    for k in range(6):
        prim("cube", "column", (-4.5 + k * 1.8, -2.2, 5.2), (0.9, 0.9, 8.6), BCONC3, root, bevel=0.03)
    prim("cube", "porticoroof", (0, -0.5, 10.0), (11.2, 4.8, 0.9), BCONC, root, bevel=0.03)
    prim("cube", "pediment", (0, -2.6, 11.2), (11.6, 0.5, 1.4), BCONC3, root, bevel=0.03)
    prim("cone", "pedimenttop", (0, -2.9, 11.8), (11.8, 1.2, 1.6), BCONC3, root, seg=3, rot=(math.radians(90), 0, 0))
    star(root, 0, -2.95, 11.2, 1.1, STARRED)
    # the big double door at the centre, bronze, with a dark recess
    prim("cube", "doorrec", (0, 0.3, 3.4), (4.4, 0.6, 5.4), UVDARK, root, bevel=0.02)
    prim("cube", "doorL", (-1.0, -0.1, 3.0), (1.9, 0.14, 4.8), tone(BRASS2, 0.6), root, bevel=0.03)
    prim("cube", "doorR", (1.0, -0.1, 3.0), (1.9, 0.14, 4.8), tone(BRASS2, 0.6), root, bevel=0.03)
    prim("cube", "doorbar", (0, -0.2, 3.0), (0.08, 0.06, 4.8), DSTEEL, root)
    stairs(root, 0, 12.0, 8, 0.15, 0.5, y0=-0.3, m=BCONC3)
    # a lettered band, flags on the roof and a red star at the very top
    prim("cube", "uvband", (0, -0.25, 8.4), (13.0, 0.14, 0.7), STARRED, root, bevel=0.02)
    for k in range(3):
        prim("cyl", "flagpole", (-8.0 + k * 8.0, -0.3, H + 3.0), (0.07, 0.07, 6.0), STEEL, root, seg=6)
        prim("cube", "flag", (-7.6 + k * 8.0, -0.3, H + 5.3), (0.8, 0.02, 0.5), [FLAGRED, FLAGBLUE, FLAGRED][k], root)
    star(root, 0, 3.0, H + 3.6, 1.4, STARRED)
    export_static(root, name)

def make_samoska(name):
    """Samoobsluha (self-service shop): flat pavilion with a glass front, concrete frame and a sign band."""
    root = empty(name)
    W, D, H = 9.0, 4.0, 3.3
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), PANELC, root, bevel=0.03)
    prim("cube", "frame", (0.3, -0.04, 1.65), (7.8, 0.1, 2.9), CONCRETE, root, bevel=0.02)
    prim("cube", "glassfront", (0.3, -0.1, 1.55), (7.5, 0.06, 2.4), CGLASS, root)
    for k in range(9):
        prim("cube", "mullion", (-3.2 + k * 0.85, -0.14, 1.55), (0.07, 0.05, 2.4), DSTEEL, root)
    # lit window panes for the two NPC windows (x = 0.0 and 1.9) and a sales counter glow
    for x in (0.0, 1.9):
        prim("cube", "winlit", (x, -0.17, 1.65), (1.5, 0.03, 1.5), GLASS, root)
        prim("cube", "winframe2", (x, -0.15, 1.65), (1.65, 0.03, 1.65), FRAME, root)
        prim("cube", "winlit2", (x, -0.18, 1.65), (1.38, 0.03, 1.38), GLASS, root)
        prim("cube", "sill", (x, -0.3, 0.85), (1.8, 0.5, 0.1), CONCRETE, root, bevel=0.015)
    for k, c in enumerate((REDF, YELLOWF, PAINTBLUE, CREAM)):
        prim("cube", "shelfstock", (-2.9 + k * 0.5, -0.12, 1.2), (0.3, 0.05, 0.4), c, root)
        prim("cube", "shelfstock2", (-2.9 + k * 0.5, -0.12, 1.9), (0.3, 0.05, 0.35), tone(c, 0.8), root)
    door(root, -2.0, 1.2, 2.1, tone(GARAGEM, 1.0), True)
    prim("cube", "doorglass", (-2.0, -0.12, 1.3), (0.9, 0.03, 1.4), GLASS, root)
    prim("cube", "roof", (0, D / 2 - 0.3, H + 0.14), (W + 0.7, D + 1.2, 0.28), CONCRETE, root, bevel=0.03)
    prim("cube", "signband", (0.3, -0.35, H - 0.05), (7.6, 0.14, 0.7), SIGNR, root, bevel=0.02)
    prim("cube", "signbandlight", (0.3, -0.43, H - 0.05), (7.3, 0.02, 0.5), tone(SIGNR, 1.25), root)
    # milk crates, shopping baskets on a trolley, bottles
    for i in range(2):
        for j in range(3):
            prim("cube", "milkcrate", (3.0 + i * 0.5, -0.6, 0.15 + j * 0.28), (0.45, 0.35, 0.26), tone(REDF, 0.9) if (i + j) % 2 else tone(PAINTBLUE, 0.9), root, bevel=0.02)
    prim("cube", "trolley", (3.9, -0.8, 0.55), (0.6, 0.4, 0.04), STEEL, root)
    prim("cube", "trolleybasket", (3.9, -0.8, 0.8), (0.55, 0.35, 0.35), STEEL, root, bevel=0.015)
    for sx in (-0.25, 0.25):
        prim("cyl", "trolleywheel", (3.9 + sx, -0.8, 0.08), (0.12, 0.12, 0.04), BLACK, root, axis="y", seg=8)
    prim("cube", "fridgeunit", (-3.9, -0.5, 0.7), (0.8, 0.6, 1.4), ENAMEL, root, bevel=0.03)
    prim("cube", "fridgeicon", (-3.9, -0.82, 1.1), (0.5, 0.02, 0.3), tone(PAINTBLUE, 1.2), root)
    prim("cyl", "ac", (3.5, D / 2, H + 0.5), (0.9, 0.9, 0.5), LMETAL, root, seg=12)
    export_static(root, name)

def make_posta(name):
    root = empty(name)
    W, D, H = 6.0, 3.0, 3.6
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), tone(CREAM, 1.0), root, bevel=0.04)
    seams(root, W, H, -0.02, pw=1.5, ph=3.6, col=tone(CREAM, 0.8))
    prim("cube", "base", (0, D / 2 - 0.05, 0.15), (W + 0.15, D + 0.1, 0.3), CONCRETE, root, bevel=0.03)
    prim("cube", "roof", (0, D / 2, H + 0.12), (W + 0.5, D + 0.5, 0.24), PANELB, root, bevel=0.04)
    prim("cube", "band", (0, -0.05, H - 0.4), (W, 0.1, 0.65), SIGNY, root, bevel=0.01)
    for x in (-1.9, 0.0):
        win(root, x, 1.8)
    door(root, 2.1)
    prim("cyl", "posthorn", (-2.6, -0.2, 2.7), (0.45, 0.45, 0.04), PAINTBLUE, root, axis="y", seg=16)
    prim("cube", "hornmark", (-2.6, -0.23, 2.7), (0.3, 0.02, 0.18), SIGNY, root)
    prim("cube", "postbox", (-3.4, -0.75, 0.8), (0.4, 0.25, 0.9), SIGNY, root, bevel=0.04)
    prim("cube", "postboxslot", (-3.4, -0.9, 1.05), (0.25, 0.02, 0.04), BLACK, root)
    prim("cube", "postboxpost", (-3.4, -0.75, 0.2), (0.12, 0.12, 0.4), DSTEEL, root)
    prim("cyl", "mast", (2.0, D / 2, H + 1.5), (0.07, 0.07, 2.0), STEEL, root)
    prim("cyl", "gutter", (0, -0.28, H - 0.2), (0.07, 0.07, W), STEEL, root, axis="x", seg=8)
    export_static(root, name)

def make_kulturak(name):
    """Kulturni dum: flat concrete hall with pilasters, a glass entrance, banners and display cases."""
    root = empty(name)
    W, D, H = 12.0, 5.0, 5.2
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), PANELB, root, bevel=0.03)
    for k in range(7):
        prim("cube", "pilaster", (-5.0 + k * 1.67, -0.25, H / 2), (0.45, 0.5, H), CONCRETE, root, bevel=0.02)
    prim("cube", "glasswall", (0, -0.1, 2.0), (9.5, 0.08, 3.4), CGLASS, root)
    for k in range(10):
        prim("cube", "mullion", (-4.4 + k * 0.98, -0.16, 2.0), (0.06, 0.05, 3.4), DSTEEL, root)
    prim("cube", "lobbylight", (0, -0.2, 1.8), (6.5, 0.02, 2.6), GLASS, root)
    prim("cube", "roof", (0, D / 2, H + 0.15), (W + 0.8, D + 0.8, 0.3), CONCRETE, root, bevel=0.03)
    prim("cube", "frieze", (0, -0.55, H - 0.5), (W - 0.6, 0.12, 0.9), SIGNR, root, bevel=0.01)
    for x in (-2.0, 0.0, 2.0):
        door(root, x, 1.1, 2.4, tone(GARAGEM, 1.0), False)
    prim("cube", "ramp", (0, -1.0, 0.1), (6.0, 1.8, 0.2), CONCRETE, root, bevel=0.02)
    for k in range(3):
        prim("cyl", "flagpole", (-5.6 + k * 0.5, -1.2, 3.0), (0.05, 0.05, 6.0), STEEL, root, seg=6)
        prim("cube", "flag", (-5.35 + k * 0.5, -1.2, 5.3), (0.5, 0.02, 0.33), [FLAGRED, FLAGBLUE, CREAM][k], root)
    for sx in (-5.2, 5.2):
        prim("cube", "vitrine", (sx, -0.2, 1.4), (1.0, 0.1, 1.2), DSTEEL, root, bevel=0.02)
        prim("cube", "vitrineglass", (sx, -0.27, 1.4), (0.85, 0.03, 1.05), CREAM, root)
    prim("cyl", "mast", (4.0, D / 2, H + 1.7), (0.07, 0.07, 2.5), STEEL, root)
    export_static(root, name)

def make_hasicarna(name):
    root = empty(name)
    W, D, H = 8.0, 4.0, 4.0
    prim("cube", "walls", (-0.5, D / 2, H / 2), (W - 1.0, D, H), PANELC, root, bevel=0.03)
    prim("cube", "roof", (-0.5, D / 2, H + 0.12), (W - 0.4, D + 0.5, 0.24), PANELB, root, bevel=0.03)
    for x in (-2.2, 0.8):
        prim("cube", "gframe", (x, -0.04, 1.6), (2.6, 0.08, 3.2), CONCRETE, root, bevel=0.02)
        prim("cube", "gdoor", (x, -0.09, 1.55), (2.4, 0.05, 3.0), PAINTRED, root, bevel=0.015)
        for k in range(8):
            prim("cube", "grib", (x, -0.12, 0.2 + k * 0.38), (2.4, 0.02, 0.03), tone(PAINTRED, 0.6), root)
        prim("cube", "gwin", (x, -0.12, 2.6), (1.8, 0.02, 0.3), GLASS, root)
    prim("cube", "signband", (-0.7, -0.1, H - 0.3), (6.0, 0.1, 0.5), PAINTRED, root, bevel=0.01)
    # hose tower with a siren on top
    prim("cube", "tower", (3.5, 1.2, 4.5), (1.8, 1.8, 9.0), PANELC, root, bevel=0.03)
    prim("cube", "towerroof", (3.5, 1.2, 9.2), (2.1, 2.1, 0.2), tone(PANELB, 0.8), root, bevel=0.02)
    prim("cone", "towercap", (3.5, 1.2, 9.7), (2.2, 2.2, 0.9), TILE, root, seg=4, rot=(0, 0, math.radians(45)))
    for z in (3.0, 5.2, 7.4):
        prim("cube", "towerwin", (3.5, 0.28, z), (0.5, 0.05, 0.8), GLASS, root)
    prim("cyl", "sirenpole", (3.5, 1.2, 10.4), (0.06, 0.06, 1.0), STEEL, root, seg=6)
    for k in range(3):
        a = k * 2.09
        prim("cone", "sirenhorn", (3.5 + math.cos(a) * 0.3, 1.2 + math.sin(a) * 0.3, 10.7), (0.35, 0.35, 0.45), STEEL, root, seg=10)
    prim("cyl", "emblem", (-3.9, -0.2, 3.1), (0.5, 0.5, 0.04), CREAM, root, axis="y", seg=16)
    prim("cube", "emblemmark", (-3.9, -0.23, 3.1), (0.12, 0.02, 0.4), REDF, root)
    prim("cube", "emblemmark2", (-3.9, -0.23, 3.1), (0.4, 0.02, 0.12), REDF, root)
    export_static(root, name)

def make_trafo(name):
    root = empty(name)
    W, D, H = 2.4, 2.4, 6.0
    prim("cube", "tower", (0, 0.6, H / 2), (W, D, H), CONCRETE, root, bevel=0.03)
    prim("cube", "ribs", (0, -0.62, 3.0), (0.06, 0.04, 5.0), tone(CONCRETE, 0.7), root)
    prim("cone", "roof", (0, 0.6, H + 0.6), (W * 1.5, D * 1.5, 1.2), tone(PANELB, 0.7), root, seg=4, rot=(0, 0, math.radians(45)))
    prim("cube", "door", (0, -0.62, 1.1), (0.9, 0.06, 2.0), DSTEEL, root, bevel=0.02)
    prim("cube", "warn", (0.0, -0.68, 2.5), (0.5, 0.02, 0.5), SIGNY, root, rot=(0, math.radians(45), 0))
    prim("cube", "bolt", (0.0, -0.7, 2.5), (0.08, 0.02, 0.3), BLACK, root, rot=(0, math.radians(20), 0))
    for k in range(3):
        prim("cyl", "insul", (-0.8 + k * 0.8, 0.6, H + 1.6), (0.12, 0.12, 0.5), CREAM, root, seg=8)
    prim("cube", "crossarm", (0, 0.6, H + 1.3), (2.4, 0.08, 0.08), DSTEEL, root)
    export_static(root, name)

def make_kaple(name):
    root = empty(name)
    W, D, H = 4.6, 5.0, 3.6
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), CREAM, root, bevel=0.04)
    prim("cube", "base", (0, D / 2, 0.15), (W + 0.2, D + 0.2, 0.3), CONCRETE, root, bevel=0.03)
    for sgn in (-1, 1):
        prim("cube", "roof", (sgn * 1.35, D / 2, H + 0.65), (2.9, D + 0.5, 0.15), TILE, root, bevel=0.03, rot=(0, math.radians(-sgn * 32), 0))
    prim("cube", "gablefill", (0, -0.02, H + 0.55), (W, 0.1, 1.1), CREAM, root, rot=(0, 0, 0))
    prim("cube", "arch", (0, -0.05, 1.0), (1.2, 0.1, 2.0), DWOOD, root, bevel=0.03)
    prim("cyl", "archtop", (0, -0.05, 2.0), (1.2, 1.2, 0.1), DWOOD, root, axis="y", seg=14)
    prim("cube", "archframe", (0, -0.03, 1.15), (1.5, 0.06, 2.4), CONCRETE, root, bevel=0.03)
    prim("cube", "rosette", (0, -0.07, 3.4), (0.5, 0.04, 0.5), GLASS, root, rot=(0, math.radians(45), 0))
    prim("cube", "belltower", (0, 0.5, H + 1.6), (1.1, 1.1, 1.4), CREAM, root, bevel=0.03)
    prim("cone", "bellroof", (0, 0.5, H + 2.7), (1.3, 1.3, 1.2), TILE, root, seg=4, rot=(0, 0, math.radians(45)))
    prim("cube", "belllouvre", (0, -0.06, H + 1.6), (0.6, 0.04, 0.8), DARK, root)
    prim("cube", "crossV", (0, 0.5, H + 3.5), (0.07, 0.07, 0.6), BRASS2, root)
    prim("cube", "crossH", (0, 0.5, H + 3.65), (0.35, 0.07, 0.07), BRASS2, root)
    export_static(root, name)

def make_hedge(name):
    """2 m of clipped privet hedge (zivy plot): rounded blobs on a dense base, matt foliage."""
    root = empty(name)
    prim("cube", "base", (0, 0, 0.45), (2.0, 0.7, 0.9), HEDGE, root, bevel=0.2)
    rnd = random.Random(55)
    for i in range(9):
        x = -0.85 + i * 0.21
        prim("sphere", "puff", (x, rnd.uniform(-0.12, 0.12), 0.95 + rnd.uniform(-0.04, 0.08)), (0.4, 0.55, 0.32), HEDGE if i % 2 else HEDGE2, root, seg=8)
    for i in range(14):
        prim("sphere", "bud", (rnd.uniform(-0.9, 0.9), -0.3, rnd.uniform(0.3, 1.05)), (0.05, 0.05, 0.05), YELLOWF if i % 3 else CREAM, root, seg=5)
    export_static(root, name)

def make_fence_wire(name):
    """2 m of red-painted wire-mesh fence (pletivo): enamel posts and rails, galvanised diamond mesh."""
    root = empty(name)
    H = 1.35
    for sx in (-1, 1):
        prim("cyl", "post", (sx * 0.98, 0, H / 2), (0.08, 0.08, H + 0.1), FENCER, root, seg=8)
        prim("sphere", "cap", (sx * 0.98, 0, H + 0.1), (0.1, 0.1, 0.1), FENCER, root, seg=6)
    for z in (0.1, H - 0.05):
        prim("cyl", "rail", (0, 0, z), (0.05, 0.05, 1.96), FENCER, root, axis="x", seg=6)
    # diamond mesh: two rows of crossing diagonal wires, kept between the posts
    for row_z in (0.42, 0.95):
        for k in range(8):
            x = -0.84 + k * 0.24
            for sgn in (-1, 1):
                prim("cyl", "wire", (x, 0, row_z), (0.011, 0.011, 0.74), WIREG, root, seg=4, rot=(0, math.radians(sgn * 40), 0))
    for z in (0.35, 0.65, 0.95):
        prim("cyl", "hwire", (0, 0, z), (0.012, 0.012, 1.94), WIREG, root, axis="x", seg=4)
    export_static(root, name)

def make_lamp():
    """CSSR street lamp: slim tapered concrete pole, 'cobra' sodium head on a curved arm, public-address horns."""
    root = empty("lamp")
    prim("cyl", "foot", (0, 0, 0.15), (0.34, 0.34, 0.3), CONCRETE, root, seg=12)
    prim("cone", "pole", (0, 0, 2.9), (0.34, 0.34, 5.6), CONCRETE, root, seg=12)
    for z in (0.7, 1.7, 2.7, 3.7, 4.5):
        prim("cyl", "band", (0, 0, z), (0.2 - z * 0.012, 0.2 - z * 0.012, 0.05), tone(CONCRETE, 0.75), root, seg=12)
    prim("cube", "slit", (0, -0.1, 1.2), (0.05, 0.03, 0.7), BLACK, root)
    prim("cube", "numplate", (0.0, -0.11, 2.0), (0.14, 0.02, 0.1), SIGNY, root)
    # arm and cobra head
    prim("cyl", "arm1", (0.18, 0, 5.75), (0.09, 0.09, 0.7), DSTEEL, root, seg=8, rot=(0, math.radians(60), 0))
    prim("cyl", "arm2", (0.62, 0, 5.98), (0.08, 0.08, 0.9), DSTEEL, root, seg=8, rot=(0, math.radians(82), 0))
    prim("cube", "head", (1.3, 0, 5.9), (1.0, 0.36, 0.2), LMETAL, root, bevel=0.07)
    prim("cube", "lens", (1.3, 0, 5.78), (0.84, 0.28, 0.05), NEON_Y, root, bevel=0.02)
    prim("cube", "headtop", (1.3, 0, 6.02), (0.9, 0.3, 0.06), DSTEEL, root, bevel=0.02)
    # two public-address horns back to back
    prim("cyl", "hornbody", (0, 0, 4.3), (0.13, 0.13, 0.2), DSTEEL, root, axis="x", seg=8)
    for sx in (-1, 1):
        prim("cone", "horn", (sx * 0.28, 0, 4.3), (0.4, 0.4, 0.45), LMETAL, root, axis="x", seg=12, rot=(0, math.radians(90) * sx * -1, 0))
    prim("cube", "bracket", (0, 0, 4.3), (0.14, 0.14, 0.14), DSTEEL, root)
    export_static(root, "lamp")

def make_lamp2():
    """Older cast-iron lamp with two enamel dish shades."""
    root = empty("lamp2")
    prim("cyl", "plate", (0, 0, 0.06), (0.4, 0.4, 0.12), DSTEEL, root, seg=12)
    prim("cone", "flare", (0, 0, 0.5), (0.34, 0.34, 0.8), DSTEEL, root, seg=12)
    prim("cyl", "pole", (0, 0, 2.2), (0.11, 0.11, 3.7), DSTEEL, root, seg=10)
    for z in (1.0, 2.2, 3.8):
        prim("cyl", "ring", (0, 0, z), (0.17, 0.17, 0.06), STEEL, root, seg=10)
    for sx in (-1, 1):
        prim("cyl", "arm", (sx * 0.35, 0, 4.0), (0.05, 0.05, 0.8), DSTEEL, root, axis="x", seg=6)
        prim("cone", "dish", (sx * 0.7, 0, 3.92), (0.55, 0.55, 0.16), ENAMEL, root, seg=14)
        prim("sphere", "bulb", (sx * 0.7, 0, 3.8), (0.2, 0.2, 0.16), NEON_Y, root)
    prim("sphere", "finial", (0, 0, 4.1), (0.16, 0.16, 0.16), BRASS2, root, seg=8)
    export_static(root, "lamp2")

def make_tractor(name="tractor"):
    """Zetor-style farm tractor: blue bonnet and cab, big red rear wheels, exhaust stack."""
    root = empty(name)
    prim("cube", "chassis", (0, 0, 0.7), (3.0, 1.0, 0.35), DSTEEL, root, bevel=0.04)
    prim("cube", "bonnet", (0.9, 0, 1.25), (1.4, 0.9, 0.85), TRACB, root, bevel=0.1)
    prim("cube", "grille", (1.62, 0, 1.2), (0.05, 0.7, 0.55), DARK, root)
    for k in range(5):
        prim("cube", "grslat", (1.66, 0, 0.98 + k * 0.1), (0.02, 0.68, 0.02), CHROME, root)
    prim("cube", "cab", (-0.55, 0, 1.95), (1.2, 1.0, 1.35), TRACB, root, bevel=0.07)
    prim("cube", "cabglass", (-0.55, 0, 2.0), (1.22, 0.9, 0.9), CGLASS, root)
    prim("cube", "cabroof", (-0.55, 0, 2.7), (1.4, 1.2, 0.1), tone(TRACB, 0.8), root, bevel=0.03)
    prim("cyl", "stack", (1.15, 0.28, 2.0), (0.1, 0.1, 1.2), CHROME, root, seg=8)
    prim("cone", "stackcap", (1.15, 0.28, 2.65), (0.14, 0.14, 0.12), DSTEEL, root, seg=8)
    for sy in (-1, 1):
        prim("cyl", "rearwheel", (-0.8, sy * 0.65, 0.78), (1.55, 1.55, 0.4), BLACK, root, axis="y", seg=16)
        prim("cyl", "rearrim", (-0.8, sy * 0.86, 0.78), (0.85, 0.85, 0.05), TRACR, root, axis="y", seg=14)
        for k in range(10):
            a = k * 0.628
            prim("cube", "lug", (-0.8 + math.cos(a) * 0.78, sy * 0.65, 0.78 + math.sin(a) * 0.78), (0.14, 0.4, 0.07), BLACK, root, rot=(0, -a, 0))
        prim("cyl", "frontwheel", (1.3, sy * 0.5, 0.42), (0.85, 0.85, 0.22), BLACK, root, axis="y", seg=14)
        prim("cyl", "frontrim", (1.3, sy * 0.62, 0.42), (0.45, 0.45, 0.04), TRACR, root, axis="y", seg=12)
        prim("cyl", "headlamp", (1.65, sy * 0.35, 1.45), (0.2, 0.2, 0.06), GLASS, root, axis="x", seg=10)
    prim("cube", "hitch", (-1.7, 0, 0.6), (0.4, 0.5, 0.12), DSTEEL, root)
    export_static(root, name)

def make_phonebooth(name="phonebooth"):
    root = empty(name)
    prim("cube", "base", (0, 0, 0.1), (1.0, 1.0, 0.2), CONCRETE, root)
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim("cube", "post", (sx * 0.46, sy * 0.46, 1.1), (0.08, 0.08, 2.2), SIGNY, root, bevel=0.01)
    prim("cube", "roof", (0, 0, 2.25), (1.1, 1.1, 0.1), tone(SIGNY, 0.8), root, bevel=0.02)
    for sy in (-1, 1):
        prim("cube", "pane", (0, sy * 0.46, 1.3), (0.84, 0.02, 1.5), CGLASS, root)
    prim("cube", "paneside", (-0.46, 0, 1.3), (0.02, 0.84, 1.5), CGLASS, root)
    prim("cube", "phoneset", (-0.4, 0, 1.4), (0.12, 0.3, 0.4), DSTEEL, root, bevel=0.02)
    prim("cube", "sign", (0, -0.5, 2.0), (0.5, 0.02, 0.2), PAINTBLUE, root)
    export_static(root, name)

def make_barricade_panels():
    """Leaning concrete wall panels with rebar loops - the CSSR building-site barricade."""
    root = empty("panels")
    for k in range(3):
        x = -0.9 + k * 0.9
        prim("cube", "slab", (x, 0, 0.62), (0.85, 0.16, 1.24), PANELC if k % 2 else PANELB, root, bevel=0.02, rot=(0, math.radians((-1) ** k * 4), 0))
        for j in range(3):
            prim("cube", "hjoint", (x, -0.085, 0.3 + j * 0.4), (0.8, 0.01, 0.015), tone(PANELB, 0.6), root)
        prim("cyl", "rebar", (x + 0.2, 0, 1.3), (0.03, 0.03, 0.25), RUSTSTEEL, root, seg=5)
        prim("cyl", "rebar2", (x - 0.2, 0, 1.3), (0.03, 0.03, 0.2), RUSTSTEEL, root, seg=5)
        prim("cube", "lift", (x, -0.1, 1.15), (0.12, 0.04, 0.1), DSTEEL, root)
    prim("cube", "pallet", (0, 0, 0.04), (3.0, 0.9, 0.08), WOODB, root)
    prim("cube", "label", (0.9, -0.1, 0.9), (0.3, 0.01, 0.2), SIGNY, root)
    export_static(root, "panels")

def make_barricade_hay():
    root = empty("hay")
    for row, (z, n) in enumerate(((0.45, 3), (1.2, 2))):
        for i in range(n):
            x = (i - (n - 1) / 2) * 1.0
            prim("cyl", "bale", (x, 0, z), (0.95, 0.95, 1.0), HAYB, root, axis="y", seg=16)
            for s in (-0.3, 0.0, 0.3):
                prim("cyl", "strap", (x, s, z), (0.97, 0.97, 0.03), tone(HAYB, 0.55), root, axis="y", seg=16)
    prim("cube", "forkhandle", (1.5, 0.2, 0.9), (0.04, 0.04, 1.6), WOODB, root, rot=(0, math.radians(12), 0))
    for k in range(3):
        prim("cube", "tine", (1.37 + k * 0.05, 0.2, 0.1), (0.015, 0.015, 0.28), STEEL, root, rot=(0, math.radians(12), 0))
    export_static(root, "hay")


# ---------------------------------------------------------------- the edge of the village: cowshed (JZD), playground, pitch, cemetery

def make_kravin(name):
    """JZD cowshed: long prefab-panel barn with a corrugated asbestos-cement roof, sliding doors, milk churns and a tower silo."""
    root = empty(name)
    W, D, H = 15.0, 7.0, 4.0
    prim("cube", "walls", (0, D / 2, H / 2), (W, D, H), PANELC, root, bevel=0.03)
    seams(root, W, H, -0.02, x0=-7.5, pw=1.5, ph=2.0, col=tone(PANELC, 0.72))
    prim("cube", "plinth", (0, -0.03, 0.4), (W + 0.1, 0.1, 0.8), tone(PANELC, 0.62), root)
    # gable roof: two slabs, corrugated ribs and a long ridge ventilator
    for sgn in (-1, 1):
        ang = math.radians(-sgn * 17)
        c = (0, D / 2 + sgn * 1.7, H + 0.55)
        prim("cube", "roof", c, (W + 1.0, 3.9, 0.14), ETERNIT, root, bevel=0.01, rot=(ang, 0, 0))
        u = (0, math.cos(ang), math.sin(ang)); v = (0, -math.sin(ang), math.cos(ang))
        for k in range(32):
            x = -W / 2 - 0.4 + k * 0.5
            prim("cube", "rib", (x, c[1], c[2] + 0.09), (0.06, 3.9, 0.05), tone(ETERNIT, 0.8 if k % 2 else 1.1), root, rot=(ang, 0, 0))
    prim("cube", "ridgevent", (0, D / 2, H + 1.15), (W - 1.0, 0.7, 0.45), tone(ETERNIT, 0.7), root, bevel=0.03)
    for k in range(18):
        prim("cube", "ventslat", (-W / 2 + 1.1 + k * 0.78, D / 2 - 0.37, H + 1.15), (0.5, 0.03, 0.3), DARK, root)
    prim("cube", "gablefill", (0, -0.0, H + 0.5), (W, 0.12, 0.9), tone(PANELC, 0.9), root, rot=(0, 0, 0))
    # ribbon windows under the eaves
    for k in range(7):
        prim("cube", "ribbon", (-5.4 + k * 1.8, -0.06, 3.3), (1.4, 0.05, 0.45), GLASS, root)
        prim("cube", "ribbonframe", (-5.4 + k * 1.8, -0.04, 3.3), (1.5, 0.04, 0.55), FRAME, root)
    # big sliding doors on a rail
    prim("cube", "rail", (-2.0, -0.2, 3.1), (7.5, 0.06, 0.08), DSTEEL, root)
    for x in (-3.0, 0.0):
        prim("cube", "sdoor", (x, -0.14, 1.5), (2.8, 0.1, 2.9), DWOOD, root, bevel=0.02)
        for k in range(6):
            prim("cube", "plank", (x, -0.2, 0.3 + k * 0.5), (2.8, 0.02, 0.05), tone(DWOOD, 0.7), root)
        prim("cube", "brace", (x, -0.21, 1.5), (3.2, 0.03, 0.12), DWOOD, root, rot=(0, math.radians(46), 0))
        prim("cube", "handle", (x + 1.1, -0.22, 1.2), (0.05, 0.05, 0.5), STEEL, root)
    prim("cube", "ramp", (-1.5, -1.0, 0.1), (6.5, 1.8, 0.2), CONCRETE, root, bevel=0.02)
    # trough, milk churns, a hay bale and a manure heap
    prim("cube", "trough", (5.3, -0.9, 0.3), (3.4, 0.5, 0.6), CONCRETE, root, bevel=0.03)
    prim("cube", "feed", (5.3, -0.9, 0.58), (3.1, 0.38, 0.12), HAYB, root, bevel=0.03)
    for k in range(4):
        x = 3.0 + k * 0.4
        prim("cyl", "churn", (x, -0.8, 0.45), (0.32, 0.32, 0.8), STEEL, root, seg=12)
        prim("cyl", "churnlid", (x, -0.8, 0.88), (0.36, 0.36, 0.06), DSTEEL, root, seg=12)
        prim("cyl", "churnneck", (x, -0.8, 0.8), (0.26, 0.26, 0.1), STEEL, root, seg=10)
    prim("cyl", "bale", (-6.2, -1.0, 0.5), (0.95, 0.95, 1.0), HAYB, root, axis="y", seg=16)
    prim("cyl", "bale2", (-6.2, -1.0, 1.4), (0.95, 0.95, 1.0), tone(HAYB, 0.9), root, axis="y", seg=16)
    prim("sphere", "manure", (-4.8, -1.3, 0.3), (1.8, 1.2, 0.6), BARK, root, seg=10)
    prim("cube", "signboard", (-5.8, -0.1, 2.6), (2.2, 0.06, 0.6), SIGNR, root, bevel=0.01)
    # tower silo with ribbed bands, ladder cage and a domed lid
    sx = 9.2
    prim("cyl", "silo", (sx, 1.6, 5.0), (3.2, 3.2, 10.0), SILOB, root, seg=20)
    for k in range(10):
        prim("cyl", "siloband", (sx, 1.6, 0.6 + k * 1.0), (3.28, 3.28, 0.06), tone(SILOB, 0.7), root, seg=20)
    prim("sphere", "silodome", (sx, 1.6, 10.0), (3.2, 3.2, 1.4), tone(SILOB, 1.2), root, seg=16)
    for sy in (-1, 1):
        prim("cyl", "ladderrail", (sx + sy * 0.3, -0.08, 5.0), (0.05, 0.05, 9.6), DSTEEL, root, seg=6)
    for k in range(24):
        prim("cube", "rung", (sx, -0.08, 0.5 + k * 0.4), (0.6, 0.04, 0.04), DSTEEL, root)
    prim("cyl", "feedpipe", (sx - 1.9, 0.8, 1.2), (0.2, 0.2, 2.6), DSTEEL, root, axis="x", seg=8)
    export_static(root, name)

def make_cow(name, coat):
    """Holstein-style dairy cow facing +X; `coat` is the patch colour (black or brown)."""
    root = empty(name)
    prim("cube", "body", (0, 0, 1.0), (1.9, 0.78, 0.8), COWW, root, bevel=0.2)
    prim("cube", "belly", (0, 0, 0.78), (1.6, 0.7, 0.4), tone(COWW, 0.95), root, bevel=0.15)
    for px, pz, sx, sz in ((-0.5, 1.2, 0.55, 0.4), (0.35, 0.95, 0.5, 0.5), (-0.2, 0.7, 0.4, 0.3), (0.6, 1.3, 0.3, 0.25)):
        prim("sphere", "patch", (px, -0.36, pz), (sx, 0.12, sz), coat, root, seg=8)
        prim("sphere", "patchb", (px, 0.36, pz), (sx, 0.12, sz), coat, root, seg=8)
    prim("cube", "head", (1.15, 0, 1.2), (0.55, 0.42, 0.5), COWW, root, bevel=0.1)
    prim("cube", "muzzle", (1.42, 0, 1.08), (0.22, 0.38, 0.3), COWMUZZLE, root, bevel=0.08)
    for sy in (-1, 1):
        prim("sphere", "ear", (1.05, sy * 0.3, 1.38), (0.16, 0.16, 0.1), coat, root, seg=6)
        prim("cone", "horn", (1.02, sy * 0.18, 1.5), (0.07, 0.07, 0.18), CREAM, root, seg=6)
        prim("sphere", "eye", (1.33, sy * 0.19, 1.28), (0.05, 0.03, 0.05), BLACK, root, seg=6)
    prim("sphere", "udder", (-0.5, 0, 0.62), (0.32, 0.4, 0.22), COWMUZZLE, root, seg=8)
    prim("cyl", "tail", (-1.02, 0, 0.95), (0.05, 0.05, 0.7), coat, root, seg=6, rot=(0, math.radians(8), 0))
    prim("sphere", "tailtuft", (-1.05, 0, 0.55), (0.1, 0.1, 0.12), BLACK, root, seg=6)
    for lx in (-0.65, 0.7):
        for sy in (-0.27, 0.27):
            prim("cyl", "leg", (lx, sy, 0.38), (0.15, 0.15, 0.76), COWW, root, seg=8)
            prim("cyl", "hoof", (lx, sy, 0.04), (0.17, 0.17, 0.08), DARK, root, seg=8)
    export_static(root, name)

def make_hriste(name):
    """Playground: swing set, slide, rocket climbing frame, sandbox, benches. About 9 m wide."""
    root = empty(name)
    # swing set
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim("cyl", "swleg", (-3.6 + sx * 0.9 + (-sx) * 0.0, sy * 0.45 + 0.0, 1.2), (0.09, 0.09, 2.6), PAINTBLUE, root, seg=8, rot=(math.radians(-sy * 10), 0, 0))
    prim("cyl", "swtop", (-3.6, 0.0, 2.4), (0.1, 0.1, 2.1), PAINTBLUE, root, axis="x", seg=8)
    for k, x in enumerate((-4.0, -3.2)):
        for sy in (-0.1, 0.1):
            prim("cyl", "chain", (x + sy * 0.4, 0.0, 1.5), (0.015, 0.015, 1.8), DSTEEL, root, seg=4)
        prim("cube", "seat", (x, 0.0, 0.62 + k * 0.12), (0.45, 0.22, 0.05), WOODB, root, bevel=0.015)
    # slide with ladder, platform and a steel chute
    prim("cube", "platform", (-0.6, 0.2, 1.5), (0.9, 0.9, 0.08), WOODB, root)
    for sx in (-1, 1):
        for sy in (-1, 1):
            prim("cyl", "slpost", (-0.6 + sx * 0.4, 0.2 + sy * 0.4, 0.75), (0.07, 0.07, 1.5), PAINTRED, root, seg=6)
    prim("cube", "chute", (0.55, 0.2, 0.78), (1.9, 0.5, 0.05), STEEL, root, rot=(0, math.radians(-38), 0))
    for sy in (-1, 1):
        prim("cube", "chuterail", (0.55, 0.2 + sy * 0.26, 0.83), (1.9, 0.04, 0.12), PAINTRED, root, rot=(0, math.radians(-38), 0))
    for k in range(5):
        prim("cube", "ladderstep", (-1.1, 0.2, 0.25 + k * 0.28), (0.04, 0.5, 0.04), STEEL, root)
    prim("cube", "ladderrail", (-1.1, 0.0, 0.8), (0.04, 0.04, 1.4), PAINTRED, root)
    prim("cube", "ladderrail2", (-1.1, 0.42, 0.8), (0.04, 0.04, 1.4), PAINTRED, root)
    # rocket climbing frame (a staple of every housing estate)
    rx = 2.4
    prim("cone", "nose", (rx, 0.3, 3.0), (0.95, 0.95, 1.1), PAINTRED, root, seg=14)
    for k in range(10):
        a = k * math.tau / 10
        prim("cyl", "bar", (rx + math.cos(a) * 0.5, 0.3 + math.sin(a) * 0.5, 1.2), (0.035, 0.035, 2.4), STEEL, root, seg=5)
    for z in (0.3, 0.9, 1.5, 2.1):
        prim("cyl", "ring", (rx, 0.3, z), (1.05, 1.05, 0.04), PAINTRED if int(z * 10) % 2 else CREAM, root, seg=20)
    for sx in (-1, 1):
        prim("cube", "fin", (rx + sx * 0.7, 0.3, 0.7), (0.5, 0.08, 1.2), PAINTRED, root, rot=(0, math.radians(sx * 15), 0))
    prim("cube", "fin2", (rx, -0.45, 0.7), (0.08, 0.5, 1.2), PAINTRED, root)
    # sandbox with toys
    prim("cube", "sandframe", (4.2, 0.2, 0.14), (1.9, 1.5, 0.28), WOODB, root, bevel=0.02)
    prim("cube", "sand", (4.2, 0.2, 0.2), (1.7, 1.3, 0.2), SANDP, root, bevel=0.04)
    prim("cyl", "bucket", (4.0, 0.0, 0.38), (0.22, 0.22, 0.2), PAINTBLUE, root, seg=10)
    prim("cube", "spade", (4.5, 0.1, 0.34), (0.05, 0.3, 0.03), PAINTRED, root, rot=(0, 0, math.radians(30)))
    # benches and a bin
    for bx in (-2.0, 3.3):
        prim("cube", "benchseat", (bx, 1.3, 0.45), (1.5, 0.4, 0.06), WOODB, root)
        prim("cube", "benchback", (bx, 1.5, 0.75), (1.5, 0.05, 0.4), WOODB, root)
        for sx in (-0.6, 0.6):
            prim("cube", "benchleg", (bx + sx, 1.3, 0.22), (0.07, 0.35, 0.44), DSTEEL, root)
    prim("cyl", "bin", (5.5, 1.0, 0.45), (0.4, 0.4, 0.8), SIGNR, root, seg=10)
    export_static(root, name)

def make_pitch(name):
    """Small football pitch behind a wire fence: grass patch with lines, a goal at each end, corner flags."""
    root = empty(name)
    prim("cube", "grass", (0, 3.2, 0.02), (13.0, 6.5, 0.04), PITCHG, root)
    for k in range(7):
        prim("cube", "mow", (-6.0 + k * 2.0, 3.2, 0.045), (1.0, 6.4, 0.01), tone(PITCHG, 1.12), root)
    for (x, y, sx, sy) in ((0, 0.2, 13.0, 0.06), (0, 6.2, 13.0, 0.06), (-6.4, 3.2, 0.06, 6.0), (6.4, 3.2, 0.06, 6.0), (0, 3.2, 0.06, 6.0)):
        prim("cube", "line", (x, y, 0.055), (sx, sy, 0.012), CREAM, root)
    prim("cyl", "circle", (0, 3.2, 0.05), (2.6, 2.6, 0.01), CREAM, root, seg=24)
    prim("cyl", "circlein", (0, 3.2, 0.055), (2.5, 2.5, 0.01), PITCHG, root, seg=24)
    for gx in (-6.4, 6.4):
        s = 1 if gx < 0 else -1
        for gy in (-1.2, 1.2):
            prim("cyl", "post", (gx, 3.2 + gy, 1.0), (0.1, 0.1, 2.0), CREAM, root, seg=8)
        prim("cyl", "crossbar", (gx, 3.2, 2.0), (0.1, 0.1, 2.5), CREAM, root, axis="y", seg=8)
        for k in range(6):
            prim("cube", "netv", (gx + s * 0.6, 3.2 - 1.2 + k * 0.48, 1.0), (0.02, 0.02, 2.0), CREAM, root, rot=(0, math.radians(-s * 10), 0))
        for k in range(5):
            prim("cube", "neth", (gx + s * 0.55, 3.2, 0.2 + k * 0.45), (0.02, 2.4, 0.02), CREAM, root)
    for fx, fy in ((-6.4, 0.2), (6.4, 0.2), (-6.4, 6.2), (6.4, 6.2)):
        prim("cyl", "flagpole", (fx, fy, 0.6), (0.03, 0.03, 1.2), CREAM, root, seg=5)
        prim("cube", "flag", (fx + 0.15, fy, 1.05), (0.3, 0.02, 0.2), REDF, root)
    prim("sphere", "ball", (1.0, 1.0, 0.2), (0.4, 0.4, 0.4), CREAM, root, seg=10)
    export_static(root, name)

def make_hrbitov(name):
    """Village cemetery: plastered wall with an iron gate, headstones, crosses, red candle lanterns, cypresses."""
    root = empty(name)
    W = 13.0
    # low wall with pilasters either side of the gate
    for sx in (-1, 1):
        prim("cube", "wall", (sx * 3.9, 0.0, 0.65), (5.4, 0.4, 1.3), CREAM, root, bevel=0.03)
        prim("cube", "wallcap", (sx * 3.9, 0.0, 1.34), (5.5, 0.5, 0.1), CONCRETE, root, bevel=0.02)
    for x in (-6.5, -1.3, 1.3, 6.5):
        prim("cube", "pilaster", (x, 0.0, 0.95), (0.55, 0.55, 1.9), CREAM, root, bevel=0.03)
        prim("cube", "pilcap", (x, 0.0, 1.95), (0.7, 0.7, 0.12), CONCRETE, root, bevel=0.02)
    for sx in (-1, 1):
        prim("cube", "gatepost", (sx * 1.0, 0.0, 1.15), (0.2, 0.2, 2.3), DSTEEL, root, bevel=0.02)
    prim("cube", "gateleaf", (0, 0.0, 1.0), (2.0, 0.06, 1.7), DSTEEL, root)
    for k in range(11):
        prim("cyl", "bar", (-0.9 + k * 0.18, -0.02, 1.0), (0.03, 0.03, 1.7), DSTEEL, root, seg=5)
        prim("cone", "spear", (-0.9 + k * 0.18, -0.02, 1.9), (0.06, 0.06, 0.14), DSTEEL, root, seg=5)
    prim("cube", "gatearch", (0, -0.02, 2.2), (2.4, 0.08, 0.1), DSTEEL, root)
    prim("cube", "gatecross", (0, -0.02, 2.5), (0.07, 0.07, 0.5), BRASS2, root)
    prim("cube", "gatecross2", (0, -0.02, 2.62), (0.3, 0.07, 0.07), BRASS2, root)
    # graves in rows behind the wall
    rnd = random.Random(88)
    stones = [STONEG, tone(STONEG, 0.8), tone(CONCRETE, 0.9), BLACKGRANITE]
    for row, yy in enumerate((1.6, 2.8, 4.0)):
        x = -5.6 + rnd.uniform(0, 0.4)
        while x < 5.8:
            m = rnd.choice(stones)
            h = rnd.uniform(0.9, 1.7)
            w = rnd.uniform(0.6, 0.9)
            kind = rnd.random()
            prim("cube", "slab", (x, yy, 0.06), (w + 0.2, 1.7, 0.12), tone(m, 0.85), root, bevel=0.01)
            if kind < 0.55:
                prim("cube", "stone", (x, yy + 0.7, h / 2), (w, 0.14, h), m, root, bevel=0.03)
                prim("cyl", "stonetop", (x, yy + 0.7, h), (w, w, 0.14), m, root, axis="y", seg=12)
            elif kind < 0.85:
                prim("cube", "crossv", (x, yy + 0.7, h / 2 + 0.2), (0.12, 0.12, h + 0.4), DSTEEL, root, bevel=0.01)
                prim("cube", "crossh", (x, yy + 0.7, h * 0.9), (0.55, 0.12, 0.12), DSTEEL, root, bevel=0.01)
            else:
                prim("cube", "obelisk", (x, yy + 0.7, h * 0.6), (0.4, 0.4, h * 1.2), m, root, bevel=0.03)
                prim("cone", "obeliskcap", (x, yy + 0.7, h * 1.2 + 0.15), (0.5, 0.5, 0.3), m, root, seg=4, rot=(0, 0, math.radians(45)))
            if rnd.random() < 0.8:
                c = rnd.choice((PINKF, REDF, YELLOWF, CREAM))
                prim("sphere", "wreath", (x - 0.2, yy + 0.05, 0.22), (0.3, 0.2, 0.2), c, root, seg=6)
                prim("sphere", "wreath2", (x + 0.1, yy + 0.1, 0.2), (0.22, 0.18, 0.16), LEAF, root, seg=6)
            if rnd.random() < 0.75:
                prim("cyl", "candle", (x + 0.25, yy + 0.35, 0.25), (0.15, 0.15, 0.24), CANDLER, root, seg=8)
                prim("cyl", "candlecap", (x + 0.25, yy + 0.35, 0.38), (0.12, 0.12, 0.04), DSTEEL, root, seg=8)
            x += w + rnd.uniform(0.7, 1.1)
    # a stone calvary, cypress trees, a bench and a watering tap
    prim("cube", "calvaryfoot", (0.0, 4.9, 0.25), (1.0, 0.8, 0.5), STONEG, root, bevel=0.03)
    prim("cube", "calvarycross", (0.0, 4.9, 1.6), (0.25, 0.25, 2.2), STONEG, root, bevel=0.03)
    prim("cube", "calvarycross2", (0.0, 4.9, 2.2), (1.0, 0.25, 0.25), STONEG, root, bevel=0.03)
    for tx in (-5.8, 5.9, -3.2, 3.4):
        prim("cyl", "trunk", (tx, 5.2, 0.6), (0.2, 0.2, 1.2), BARK, root, seg=6)
        prim("cone", "cypress", (tx, 5.2, 3.0), (1.1, 1.1, 5.0), CYPRESS, root, seg=8)
    prim("cube", "bench", (-2.0, 0.9, 0.4), (1.4, 0.4, 0.06), WOODB, root)
    for sx in (-0.6, 0.6):
        prim("cube", "benchleg", (-2.0 + sx, 0.9, 0.2), (0.06, 0.35, 0.4), DSTEEL, root)
    prim("cyl", "tap", (3.0, 0.9, 0.5), (0.12, 0.12, 1.0), DSTEEL, root, seg=8)
    prim("cyl", "can", (3.4, 0.9, 0.22), (0.25, 0.25, 0.4), PAINTBLUE, root, seg=8)
    export_static(root, name)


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

# ---------------------------------------------------------------- junk for the barricades (carried and piled up by the neighbours)

def tube(root, name, p1, p2, r, m, y=0.0):
    """Cylinder between two points in the XZ plane."""
    dx, dz = p2[0] - p1[0], p2[1] - p1[1]
    length = math.hypot(dx, dz)
    ang = math.atan2(dx, dz)
    return prim("cyl", name, ((p1[0] + p2[0]) / 2, y, (p1[1] + p2[1]) / 2), (r * 2, r * 2, length), m, root, rot=(0, ang, 0), seg=8)

def junk_bike(root):
    for x in (-0.55, 0.55):
        prim("cyl", "tire", (x, 0, 0.34), (0.68, 0.68, 0.07), BLACK, root, axis="y", seg=20)
        prim("cyl", "rim", (x, 0, 0.34), (0.5, 0.5, 0.08), CHROME, root, axis="y", seg=16)
        prim("cyl", "hole", (x, 0, 0.34), (0.44, 0.44, 0.09), tone(DARK, 0.6), root, axis="y", seg=16)
        prim("sphere", "hub", (x, 0, 0.34), (0.07, 0.1, 0.07), STEEL, root, seg=8)
        for a in range(4):
            tube(root, "spoke", (x + 0.2 * math.cos(a * 0.785), 0.34 + 0.2 * math.sin(a * 0.785)), (x - 0.2 * math.cos(a * 0.785), 0.34 - 0.2 * math.sin(a * 0.785)), 0.006, STEEL)
    A, B, C, D, E = (-0.55, 0.34), (0.55, 0.34), (-0.05, 0.30), (-0.2, 0.86), (0.42, 0.82)
    for p, q in ((A, C), (C, D), (D, A), (D, E), (C, E), (E, B)):
        tube(root, "frame", p, q, 0.022, PAINTRED)
    prim("cyl", "bar", (0.40, 0, 0.93), (0.04, 0.04, 0.58), CHROME, root, axis="y", seg=8)
    prim("cube", "saddle", (-0.22, 0, 0.9), (0.3, 0.14, 0.07), BLACK, root, bevel=0.02)
    prim("cube", "pedal", (-0.05, 0.12, 0.28), (0.14, 0.06, 0.03), DARK, root)

def junk_beam(root):
    prim("cube", "beam", (0, 0, 0.1), (2.3, 0.14, 0.2), WOODB, root, bevel=0.01)
    prim("cube", "grain", (0.1, -0.075, 0.1), (2.0, 0.01, 0.03), tone(WOODB, 0.7), root)
    for x in (-1.0, 0.9):
        prim("cyl", "nail", (x, -0.08, 0.12), (0.03, 0.03, 0.06), DARK, root, axis="y", seg=6)

def junk_planks(root):
    rnd = random.Random(4)
    for i in range(5):
        prim("cube", "board", (rnd.uniform(-0.08, 0.08), (i - 2) * 0.035, 0.02 + i * 0.04), (1.7 + rnd.uniform(-0.2, 0.2), 0.22, 0.035), tone(WOODB, rnd.uniform(0.8, 1.15)), root, rot=(0, 0, rnd.uniform(-0.04, 0.04)))
    prim("cube", "cross", (0.5, 0, 0.23), (0.12, 0.28, 0.04), WOODB, root)

def junk_wire(root):
    prim("cyl", "roll", (0, 0, 0.36), (0.72, 0.72, 0.9), WIREG, root, axis="y", seg=18)
    prim("cyl", "core", (0, 0, 0.36), (0.3, 0.3, 0.93), DSTEEL, root, axis="y", seg=12)
    for y in (-0.44, 0.44):
        prim("cyl", "ring", (0, y, 0.36), (0.74, 0.74, 0.03), STEEL, root, axis="y", seg=18)
    for k in range(8):
        a = k * 0.78
        prim("cube", "cross", (0.36 * math.cos(a), 0, 0.36 + 0.36 * math.sin(a)), (0.02, 0.92, 0.02), tone(WIREG, 0.8), root, rot=(0, -a, 0))

def junk_tire(root):
    prim("cyl", "tire", (0, 0, 0.34), (0.68, 0.68, 0.22), BLACK, root, axis="y", seg=22)
    prim("cyl", "rim", (0, -0.1, 0.34), (0.36, 0.36, 0.05), tone(STEEL, 0.8), root, axis="y", seg=14)
    prim("cyl", "hub", (0, -0.13, 0.34), (0.12, 0.12, 0.05), STEEL, root, axis="y", seg=10)

def junk_barrow(root):
    prim("cube", "tub", (0.1, 0, 0.5), (0.95, 0.6, 0.3), HAZARD, root, bevel=0.06, rot=(0, 0.0, 0))
    prim("cube", "tubfront", (0.52, 0, 0.58), (0.2, 0.52, 0.2), HAZARD, root, bevel=0.05, rot=(0, -0.5, 0))
    prim("cyl", "wheel", (0.62, 0, 0.19), (0.38, 0.38, 0.1), BLACK, root, axis="y", seg=14)
    prim("cyl", "hub", (0.62, 0, 0.19), (0.12, 0.12, 0.13), STEEL, root, axis="y", seg=8)
    for y in (-0.25, 0.25):
        tube(root, "handle", (-0.35, 0.56), (-1.0, 0.62), 0.022, DWOOD, y)
        tube(root, "leg", (-0.3, 0.45), (-0.4, 0.0), 0.02, DSTEEL, y)
        tube(root, "frame", (-0.35, 0.5), (0.58, 0.2), 0.02, DSTEEL, y)

def junk_ladder(root):
    for y in (-0.22, 0.22):
        prim("cube", "rail", (0, y, 0.05), (2.0, 0.05, 0.06), WOODB, root)
    for i in range(8):
        prim("cube", "rung", (-0.85 + i * 0.245, 0, 0.05), (0.05, 0.46, 0.04), tone(WOODB, 1.1), root)

def junk_door(root):
    prim("cube", "slab", (0, 0, 0.04), (1.95, 0.85, 0.06), DWOOD, root, bevel=0.01)
    for sx in (-0.45, 0.45):
        prim("cube", "panel", (sx, 0, 0.075), (0.7, 0.62, 0.02), tone(DWOOD, 1.25), root, bevel=0.01)
    prim("sphere", "knob", (0.8, 0, 0.1), (0.07, 0.07, 0.07), BRASS2, root, seg=8)
    prim("cube", "hinge", (-0.95, -0.44, 0.04), (0.05, 0.03, 0.2), STEEL, root)

def junk_mattress(root):
    prim("cube", "body", (0, 0, 0.1), (1.9, 0.9, 0.16), SHEET, root, bevel=0.06)
    for i in range(6):
        prim("cube", "stripe", (-0.8 + i * 0.32, 0, 0.1), (0.14, 0.92, 0.17), BLANKET, root, bevel=0.03)
    for i in range(5):
        for j in range(2):
            prim("sphere", "button", (-0.65 + i * 0.32, -0.2 + j * 0.4, 0.19), (0.05, 0.05, 0.03), DARK, root, seg=6)

def junk_bucket(root):
    prim("cyl", "pail", (0, 0, 0.17), (0.34, 0.34, 0.34), STEEL, root, seg=14)
    prim("cyl", "water", (0, 0, 0.3), (0.3, 0.3, 0.02), WATER, root, seg=14)
    prim("cyl", "rim", (0, 0, 0.34), (0.37, 0.37, 0.025), tone(STEEL, 0.7), root, seg=14)
    prim("torus", "handle", (0, 0, 0.36), (0.6, 0.6, 1.0), DSTEEL, root, rot=(math.radians(90), 0, 0), seg=14)

def junk_gnome(root):
    prim("cyl", "feet", (0, 0, 0.04), (0.3, 0.3, 0.08), STONE, root, seg=10)
    prim("cyl", "body", (0, 0, 0.22), (0.26, 0.26, 0.28), PAINTBLUE, root, seg=10)
    prim("sphere", "beard", (0, -0.1, 0.34), (0.26, 0.2, 0.3), SHEET, root, seg=8)
    prim("sphere", "face", (0, -0.1, 0.42), (0.14, 0.12, 0.12), SKIN, root, seg=8)
    prim("sphere", "nose", (0, -0.18, 0.42), (0.05, 0.05, 0.05), PINKF, root, seg=6)
    prim("cone", "hat", (0, 0, 0.62), (0.26, 0.26, 0.42), PAINTRED2, root, seg=10)

def junk_chair(root):
    prim("cube", "seat", (0, 0, 0.45), (0.42, 0.42, 0.04), VARN, root, bevel=0.01)
    for sx in (-0.18, 0.18):
        for sy in (-0.18, 0.18):
            prim("cyl", "leg", (sx, sy, 0.22), (0.03, 0.03, 0.44), CHROME, root, seg=6)
    prim("cube", "back", (-0.2, 0, 0.72), (0.04, 0.4, 0.34), VARN, root, bevel=0.01)
    for sy in (-0.18, 0.18):
        prim("cyl", "post", (-0.2, sy, 0.64), (0.03, 0.03, 0.4), CHROME, root, seg=6)

JUNK = {"bike": junk_bike, "beam": junk_beam, "planks": junk_planks, "wire": junk_wire, "tire": junk_tire, "barrow": junk_barrow,
        "ladder": junk_ladder, "door": junk_door, "mattress": junk_mattress, "bucket": junk_bucket, "gnome": junk_gnome, "chair": junk_chair}

def make_junk(kind):
    root = empty("junk_" + kind)
    JUNK[kind](root)
    export(root, "junk_%s.glb" % kind)

def build(fn, *a, **k):
    clear()
    fn(*a, **k)

build(make_hero)
build(make_villager, "villager_cap", mat("shirtA", "#2c5fbf"), "cap", True)
build(make_villager, "villager_scarf", mat("shirtB", "#6a8a4a"), "scarf", True, mat("hair2", "#8a8a90"))
build(make_villager, "villager_old", mat("shirtC", "#7a6a55"), "beret", False, mat("hair3", "#d8d8e0"))
build(make_runner); build(make_heavy); build(make_drone, "Drone", 1.4); build(make_mothership)
build(make_crate, "crate", 1.0); build(make_crate, "crate_small", 0.6)
build(make_barrel); build(make_sandbags); build(make_barricade_planks); build(make_fence)
build(make_skoda, "car_teal", CARTEAL); build(make_trabant, "car_pink", CARPINK)
build(make_house, "house_a", CREAM, TILE, floors=2); build(make_house, "house_b", SALMON, SLATE, floors=3)
build(make_house, "house_c", SAGE, TILE, floors=2); build(make_house, "house_d", MUSTARD, SLATE, floors=3)
# more variety for the villa district: stucco in beige/ochre/grey/white with red-clay or brown tiles, one to three floors
build(make_house, "house_e", mat("wallbeige", "#d8c8a4"), TILE, floors=1, antenna=False)
build(make_house, "house_f", mat("wallochre", "#dcc27a"), TILE, floors=2, chimney=False)
build(make_house, "house_g", mat("wallgrey", "#b4b0a4"), mat("tilebrown", "#6f4636"), floors=1)
build(make_house, "house_h", mat("wallwhite", "#e4e0d4"), mat("tilebrown", "#6f4636"), floors=2, antenna=False)
build(make_house_flat, "shop_a", mat("wallshop", "#b6c2d8"), SLATE)
build(make_tree, "pine", True); build(make_tree, "oak", False)
build(make_lamp); build(make_antenna); build(make_well); build(make_crt); build(make_boombox)
build(make_gate); build(make_bed); build(make_nightstand); build(make_wardrobe); build(make_poster)
build(make_fridge); build(make_kitchen); build(make_chair); build(make_sofa); build(make_tvstand)
build(make_floorlamp); build(make_desk); build(make_bookshelf); build(make_guitar); build(make_amp)
build(make_pizza_pile); build(make_cabinet_wall)
build(make_sofa_cs); build(make_wallunit); build(make_bunkbed); build(make_phonetable); build(make_coatrack)
build(make_radio); build(make_chandelier); build(make_kidsdesk); build(make_poster_misha); build(make_poster_cs)
build(make_coffeetable); build(make_plant)
build(make_house_kostka, "house_kostka", PANELP, TILE); build(make_house_kostka, "house_kostka2", PANELG, SLATE)
build(make_house_bungalow, "house_bungalow", PANELC, SLATE); build(make_house_bungalow, "house_bungalow2", PANELP, SLATE)
build(make_panelak, "panelak3", PANELC, ORANGE); build(make_panelak, "panelak3b", PANELG, tone(PAINTBLUE, 1.1))
build(make_panelak_tall, "panelak_t5", 5, PANELC, ORANGE, tone(ORANGE, 0.8)); build(make_panelak_tall, "panelak_t6", 6, PANELG, tone(PAINTBLUE, 1.1), tone(PAINTBLUE, 0.85)); build(make_panelak_tall, "panelak_t7", 7, PANELP, tone(GREEN, 1.3), tone(MUSTARD, 1.0))
build(make_raketa, "raketa"); build(make_kulturni_dum, "kulturni_dum"); build(make_obchodni_dum, "obchodni_dum"); build(make_uv, "uv")
build(make_samoska, "samoska"); build(make_posta, "posta"); build(make_kulturak, "kulturak"); build(make_hasicarna, "hasicarna")
build(make_trafo, "trafo"); build(make_kaple, "kaple"); build(make_hedge, "hedge"); build(make_fence_wire, "fence_wire")
build(make_kravin, "kravin"); build(make_cow, "cow", COWBLACK); build(make_cow, "cow2", COWBROWN)
build(make_hriste, "hriste"); build(make_pitch, "pitch"); build(make_hrbitov, "hrbitov")
build(make_lamp2); build(make_tractor); build(make_phonebooth); build(make_barricade_panels); build(make_barricade_hay)
build(make_flintlock_pickup); build(make_hill, "hill", HILL, 30, 10)
for _k in JUNK:
    build(make_junk, _k)
print("ALL DONE")
