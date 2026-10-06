# Concept cast for the character-style study: five organic (skin-modifier + subdivision) humanoids and an alien.
# Run: blender -b --python tools/concepts/concept_chars.py -- <out_dir>
# Each character is exported twice: smooth (<name>.glb) and faceted low-poly (<name>_flat.glb).
import bpy, bmesh, math, os, random, sys
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp/concepts"
os.makedirs(OUT, exist_ok=True)

def lin(h, a=1.0):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x ** 2.2 for x in c) + (a,)

_mats = {}
def mat(hexcol, rough=0.7, metal=0.0, em=0.0):
    key = (hexcol, rough, metal, em)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("m%d" % len(_mats))
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(hexcol)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if em > 0:
        b.inputs["Emission Color"].default_value = lin(hexcol)
        b.inputs["Emission Strength"].default_value = em
    _mats[key] = m
    return m

def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for blk in (bpy.data.meshes, bpy.data.objects):
        for x in list(blk):
            if x.users == 0:
                blk.remove(x)

def link(o):
    bpy.context.collection.objects.link(o)
    return o

def skin_object(name, joints, edges, subsurf=2):
    """joints: list of (x, y, z, rx, ry). Returns an evaluated (modifiers applied) mesh object."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([(j[0], j[1], j[2]) for j in joints], edges, [])
    o = link(bpy.data.objects.new(name, me))
    bpy.context.view_layer.objects.active = o
    o.modifiers.new("Skin", "SKIN")
    sk = o.modifiers["Skin"]
    sk.branch_smoothing = 0.8
    sk.use_smooth_shade = True
    for i, j in enumerate(joints):
        d = me.skin_vertices[""].data[i]
        d.radius = (j[3], j[4])
        d.use_root = (i == 0)
    ss = o.modifiers.new("Sub", "SUBSURF")
    ss.levels = subsurf
    ss.render_levels = subsurf
    return bake(o)

def bake(o):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = o.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    n = link(bpy.data.objects.new(o.name + "_b", me))
    n.matrix_world = o.matrix_world.copy()
    bpy.data.objects.remove(o)
    return n

def shade(o, smooth=True):
    for p in o.data.polygons:
        p.use_smooth = smooth

def blob(name, loc, size, m, seg=20, rot=(0, 0, 0), subsurf=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(8, seg // 2), radius=0.5, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size[0] * 2, size[1] * 2, size[2] * 2)   # `size` = semi-axes
    o.rotation_euler = rot
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    o.data.materials.append(m)
    shade(o)
    return o

def cube(name, loc, size, m, bevel=0.01, rot=(0, 0, 0), subsurf=1):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    o.rotation_euler = rot
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    md = o.modifiers.new("b", "BEVEL")
    md.width = bevel
    md.segments = 3
    bpy.ops.object.modifier_apply(modifier="b")
    o.data.materials.append(m)
    shade(o)
    return o

def cyl(name, loc, r, depth, m, rot=(0, 0, 0), seg=16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    shade(o)
    return o

# ------------------------------------------------------------------ body

def body(cfg):
    h = cfg["h"]
    b = cfg.get("belly", 1.0)
    w = cfg.get("shoulder", 0.2)
    k = h / 1.75
    sk = cfg.get("stoop", 0.0)
    legy = cfg.get("stride", 0.05)
    J = []
    def j(x, y, z, rx, ry):
        J.append((x * k, y * k, z * k, rx * k, ry * k)); return len(J) - 1
    pel = j(0, 0, 0.95, 0.19 * b, 0.145 * b)
    sp1 = j(0, -0.03 * b - sk * 0.3, 1.13, 0.2 * b, 0.165 * b)
    ch = j(0, -0.01 - sk * 0.6, 1.33, 0.205, 0.135)
    nk = j(0, -0.01 - sk, 1.50, 0.062, 0.06)
    E = [(pel, sp1), (sp1, ch), (ch, nk)]
    for s in (-1, 1):
        sh = j(s * w, 0.0 - sk * 0.6, 1.40, 0.082, 0.075)
        el = j(s * (w + 0.06), -0.04 + 0.02 * s, 1.12, 0.058, 0.056)
        wr = j(s * (w + 0.09), -0.09 + 0.03 * s, 0.88, 0.042, 0.04)
        hd = j(s * (w + 0.09), -0.10 + 0.03 * s, 0.80, 0.058, 0.04)
        E += [(ch, sh), (sh, el), (el, wr), (wr, hd)]
        hp = j(s * 0.095, 0.0, 0.92, 0.105, 0.11)
        kn = j(s * 0.1, -0.02 - s * legy, 0.50, 0.085 * (1 + 0.15 * (b - 1)), 0.085)
        an = j(s * 0.095, 0.0 - s * legy * 0.6, 0.10, 0.058, 0.056)
        ft = j(s * 0.095, -0.12 - s * legy * 0.6, 0.045, 0.058, 0.07)
        E += [(pel, hp), (hp, kn), (kn, an), (an, ft)]
    o = skin_object("body", J, E, 2)
    me = o.data
    me.materials.clear()
    for m in (cfg["m_skin"], cfg["m_shirt"], cfg["m_pants"], cfg["m_shoes"]):
        me.materials.append(m)
    waist = 0.97 * k
    neck = 1.47 * k
    sleeve_to = cfg.get("sleeve_z", 0.0) * k
    for p in me.polygons:
        c = p.center
        z = c.z
        ax = abs(c.x)
        idx = 0
        if z < 0.115 * k:
            idx = 3
        elif z < waist and ax < (w + 0.03) * k:
            idx = 2
        elif z < waist:
            idx = 0 if z < 0.0 else (1 if (ax > (w + 0.03) * k and z > sleeve_to and z > 0.92 * k) else 0)
            if z >= 0.88 * k and ax > (w + 0.03) * k:
                idx = 1 if z > sleeve_to else 0
        elif z < neck:
            idx = 1
            if ax > (w + 0.03) * k and z < sleeve_to:
                idx = 0
        else:
            idx = 0
        if ax > (w + 0.03) * k and z < 0.90 * k and z >= waist * 0.9:
            idx = 0
        p.material_index = idx
    shade(o, True)
    return o

def head(cfg, base_z):
    k = cfg["h"] / 1.75
    hs = cfg.get("head", 1.0) * 1.3 * k
    z = (1.50 + 0.115 * 1.3 * cfg.get("head", 1.0)) * k + cfg.get("head_lift", 0.0)
    y0 = -cfg.get("stoop", 0.0) * k
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, radius=1.0, location=(0, y0, z))
    o = bpy.context.active_object
    o.name = "head"
    me = o.data
    sx, sy, sz = 0.085 * hs, 0.10 * hs, 0.115 * hs
    fat = cfg.get("face_fat", 1.0)
    for v in me.vertices:
        x, y, zz = v.co.x, v.co.y, v.co.z
        # jaw taper and chin
        if zz < -0.1:
            t = (-zz - 0.1) / 0.9
            x *= 1 - 0.28 * t / fat
            y *= 1 - 0.1 * t
            if y < 0:
                y -= 0.05 * math.exp(-((zz + 0.75) ** 2) / 0.05) * (0.6 + 0.4 * (1 - abs(x)))
        # cheeks
        x *= 1 + 0.08 * fat * math.exp(-((zz + 0.2) ** 2) / 0.08)
        # nose bridge and tip
        if y < -0.3:
            y -= cfg.get("nose", 0.2) * math.exp(-(x ** 2) / 0.012) * math.exp(-((zz - 0.0) ** 2) / 0.06)
            y -= 0.07 * math.exp(-(x ** 2) / 0.02) * math.exp(-((zz + 0.18) ** 2) / 0.012)
        # brow ridge
        if y < -0.4 and abs(x) < 0.7:
            y -= 0.04 * math.exp(-((zz - 0.22) ** 2) / 0.012)
        # eye sockets
        if y < -0.5:
            y += 0.03 * math.exp(-((abs(x) - 0.36) ** 2) / 0.01) * math.exp(-((zz - 0.12) ** 2) / 0.012)
        v.co = Vector((x * sx, y * sy, zz * sz))
    me.materials.append(cfg["m_skin"])
    shade(o)
    parts = [o]
    # eyes
    for s in (-1, 1):
        ex, ey, ez = s * 0.034 * hs, y0 - 0.088 * hs, z + 0.018 * hs
        parts.append(blob("eye", (ex, ey, ez), (0.017 * hs, 0.012 * hs, 0.015 * hs), mat("#f4f1ea", 0.3), 12))
        parts.append(blob("iris", (ex, ey - 0.007 * hs, ez), (0.011 * hs, 0.008 * hs, 0.011 * hs), cfg["m_eye"], 10))
        parts.append(blob("pupil", (ex, ey - 0.011 * hs, ez), (0.0055 * hs, 0.005 * hs, 0.0055 * hs), mat("#0a0a0a", 0.2), 8))
        parts.append(blob("brow", (s * 0.032 * hs, y0 - 0.088 * hs, z + 0.045 * hs), (0.03 * hs, 0.009 * hs, 0.008 * hs), cfg["m_hair"], 10, rot=(0, math.radians(-s * 8), 0)))
        parts.append(blob("ear", (s * 0.092 * hs, y0 + 0.004 * hs, z - 0.006 * hs), (0.012 * hs, 0.02 * hs, 0.034 * hs), cfg["m_skin"], 10))
    # mouth
    parts.append(blob("lips", (0, y0 - 0.088 * hs, z - 0.05 * hs), (0.028 * hs, 0.008 * hs, 0.008 * hs), mat("#b4504c", 0.5), 10))
    return parts, (y0, z, hs)

def hair(cfg, hinfo):
    y0, z, hs = hinfo
    st = cfg.get("hair", "short")
    parts = []
    mh = cfg["m_hair"]
    if st == "curly":
        parts.append(blob("hairbase", (0, y0 + 0.006 * hs, z + 0.03 * hs), (0.093 * hs, 0.104 * hs, 0.092 * hs), mh, 20))
        rnd = random.Random(4)
        for i in range(34):
            a = rnd.uniform(0, math.tau)
            e = rnd.uniform(0.15, 1.2)
            r = 0.062 * hs
            parts.append(blob("curl", (math.cos(a) * math.cos(e) * 0.082 * hs, y0 + 0.006 * hs + math.sin(a) * math.cos(e) * 0.09 * hs, z + 0.03 * hs + math.sin(e) * 0.09 * hs),
                              (0.03 * hs, 0.03 * hs, 0.028 * hs), mh, 8))
    elif st == "short":
        parts.append(blob("hairbase", (0, y0 + 0.01 * hs, z + 0.028 * hs), (0.09 * hs, 0.102 * hs, 0.09 * hs), mh, 20))
    elif st == "gray":
        for s in (-1, 1):
            parts.append(blob("hairside", (s * 0.075 * hs, y0 + 0.012 * hs, z - 0.004 * hs), (0.022 * hs, 0.05 * hs, 0.05 * hs), mh, 10))
        parts.append(blob("hairback", (0, y0 + 0.05 * hs, z + 0.004 * hs), (0.082 * hs, 0.04 * hs, 0.07 * hs), mh, 12))
    return parts

def accessory(cfg, hinfo, bd):
    y0, z, hs = hinfo
    k = cfg["h"] / 1.75
    parts = []
    for acc in cfg.get("acc", []):
        if acc == "glasses":
            dark = mat("#15151a", 0.3)
            for s in (-1, 1):
                bpy.ops.mesh.primitive_torus_add(major_radius=0.034 * hs, minor_radius=0.0035 * hs, major_segments=24, minor_segments=8,
                                                 location=(s * 0.034 * hs, y0 - 0.1 * hs, z + 0.014 * hs), rotation=(math.radians(90), 0, 0))
                t = bpy.context.active_object; t.data.materials.append(dark); shade(t); parts.append(t)
            parts.append(cube("bridge", (0, y0 - 0.1 * hs, z + 0.02 * hs), (0.012 * hs, 0.004 * hs, 0.004 * hs), dark, 0.001))
            for s in (-1, 1):
                parts.append(cube("temple", (s * 0.074 * hs, y0 - 0.052 * hs, z + 0.02 * hs), (0.003 * hs, 0.1 * hs, 0.004 * hs), dark, 0.001))
        elif acc == "beret":
            parts.append(blob("beret", (0.012 * hs, y0 + 0.004 * hs, z + 0.07 * hs), (0.12 * hs, 0.125 * hs, 0.045 * hs), mat("#2e3f36", 0.95), 24))
            parts.append(blob("nub", (0.012 * hs, y0 + 0.004 * hs, z + 0.098 * hs), (0.01 * hs, 0.01 * hs, 0.012 * hs), mat("#2e3f36", 0.95), 8))
            parts.append(cyl("band", (0.012 * hs, y0 - 0.002 * hs, z + 0.058 * hs), 0.088 * hs, 0.012 * hs, mat("#222b26", 0.9), seg=24))
        elif acc == "mustache":
            m = cfg["m_hair"]
            for s in (-1, 1):
                parts.append(blob("stache", (s * 0.018 * hs, y0 - 0.094 * hs, z - 0.032 * hs), (0.024 * hs, 0.01 * hs, 0.011 * hs), m, 10, rot=(0, math.radians(s * 14), 0)))
        elif acc == "cap":
            parts.append(blob("capdome", (0, y0 + 0.004 * hs, z + 0.036 * hs), (0.098 * hs, 0.108 * hs, 0.086 * hs), mat(cfg.get("cap", "#2d4f9a"), 0.8), 22))
            parts.append(cube("visor", (0, y0 - 0.11 * hs, z + 0.04 * hs), (0.09 * hs, 0.05 * hs, 0.008 * hs), mat(cfg.get("cap", "#2d4f9a"), 0.8), 0.003, rot=(math.radians(-10), 0, 0)))
        elif acc == "headscarf":
            sc = mat("#c4506a", 0.9)
            parts.append(blob("scarf", (0, y0 + 0.012 * hs, z + 0.02 * hs), (0.103 * hs, 0.112 * hs, 0.098 * hs), sc, 24))
            parts.append(blob("knot", (0, y0 - 0.035 * hs, z - 0.075 * hs), (0.038 * hs, 0.022 * hs, 0.026 * hs), sc, 10))
            rnd = random.Random(7)
            for i in range(14):
                a = rnd.uniform(-1.3, 1.3); e = rnd.uniform(0.2, 1.1)
                parts.append(blob("dot", (math.sin(a) * math.cos(e) * 0.104 * hs, y0 + 0.012 * hs - math.cos(a) * math.cos(e) * 0.108 * hs, z + 0.02 * hs + math.sin(e) * 0.098 * hs),
                                  (0.009 * hs, 0.004 * hs, 0.009 * hs), mat("#f5efe6", 0.9), 6))
        elif acc == "walkman":
            b_ = cfg.get("belly", 1.0)
            parts.append(cube("walkman", (0.13 * k, -(0.145 * b_ + 0.02) * k, 0.97 * k), (0.09 * k, 0.04 * k, 0.12 * k), mat("#ff8a2a", 0.4), 0.008))
            parts.append(cube("wkbtn", (0.13 * k, -(0.145 * b_ + 0.042) * k, 1.0 * k), (0.03 * k, 0.006 * k, 0.03 * k), mat("#35f2ff", 0.3, 0, 3.0), 0.002))
            parts.append(blob("hp_l", (-0.088 * hs, y0, z), (0.014 * hs, 0.028 * hs, 0.036 * hs), mat("#1c1c22", 0.4), 10))
            parts.append(blob("hp_r", (0.088 * hs, y0, z), (0.014 * hs, 0.028 * hs, 0.036 * hs), mat("#1c1c22", 0.4), 10))
        elif acc == "tie":
            parts.append(cube("tie", (0, -0.152 * k, 1.27 * k), (0.04 * k, 0.014 * k, 0.22 * k), mat("#c8322d", 0.5), 0.004))
            parts.append(blob("knot", (0, -0.15 * k, 1.385 * k), (0.026 * k, 0.014 * k, 0.02 * k), mat("#c8322d", 0.5), 8))
        elif acc == "braces":
            pc = mat("#b8483a", 0.8)
            for s in (-1, 1):
                parts.append(cube("brace", (s * 0.09 * k, -(0.107 * cfg.get("belly", 1.0) + 0.05) * k, 1.2 * k), (0.026 * k, 0.012 * k, 0.4 * k), pc, 0.003))
        elif acc == "stripes":
            wc = mat("#f4f1ea", 0.7)
            for s in (-1, 1):
                parts.append(cube("armstripe", (s * (cfg.get("shoulder", 0.2) + 0.065) * k, -0.04 * k + (0.02 * s) * k, 1.12 * k), (0.012 * k, 0.07 * k, 0.5 * k), wc, 0.002))
                parts.append(cube("legstripe", (s * 0.13 * k, -0.0 * k, 0.5 * k), (0.012 * k, 0.12 * k, 0.8 * k), wc, 0.002))
        elif acc == "apron":
            ac = mat("#efe6d6", 0.9)
            parts.append(cube("apron", (0, -(0.15 * cfg.get("belly", 1.0) + 0.02) * k, 0.82 * k), (0.32 * k, 0.014 * k, 0.42 * k), ac, 0.02))
            parts.append(cube("apronpocket", (0, -(0.15 * cfg.get("belly", 1.0) + 0.034) * k, 0.74 * k), (0.12 * k, 0.008 * k, 0.09 * k), mat("#d9cdb8", 0.9), 0.01))
        elif acc == "skirt":
            sc = mat(cfg.get("dress", "#6a8a4a"), 0.9)
            bpy.ops.mesh.primitive_cone_add(vertices=28, radius1=0.30 * k, radius2=0.17 * k, depth=0.5 * k, location=(0, 0.0, 0.76 * k))
            sk = bpy.context.active_object
            sk.data.materials.append(sc); shade(sk); parts.append(sk)
        elif acc == "spikes":
            sp = mat("#ff8a2a", 0.4)
            for i in range(7):
                parts.append(None)
                bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.045 * k, depth=0.22 * k * (1.1 - i * 0.07), location=(0, 0.1 * k, (1.6 - i * 0.12) * k), rotation=(math.radians(-55), 0, 0))
                c = bpy.context.active_object; c.data.materials.append(sp); shade(c); parts[-1] = c
        elif acc == "visor_eyes":
            for s in (-1, 1):
                parts.append(blob("alieneye", (s * 0.04 * hs, y0 - 0.095 * hs, z + 0.02 * hs), (0.032 * hs, 0.014 * hs, 0.046 * hs), mat("#35f2ff", 0.2, 0, 5.0), 12, rot=(0, math.radians(s * 22), 0)))
        elif acc == "armor":
            ar = mat("#3a3f55", 0.35, 0.8)
            parts.append(blob("chestplate", (0, -0.03 * k, 1.28 * k), (0.2 * k, 0.12 * k, 0.17 * k), ar, 16))
            for s in (-1, 1):
                parts.append(blob("shoulderpad", (s * 0.235 * k, 0.0, 1.42 * k), (0.1 * k, 0.09 * k, 0.07 * k), ar, 12))
                parts.append(blob("kneepad", (s * 0.1 * k, -0.07 * k, 0.5 * k), (0.07 * k, 0.05 * k, 0.07 * k), ar, 10))
        elif acc == "cardigan":
            cm = mat(cfg.get("cardigan", "#8a6a3a"), 0.95)
            parts.append(blob("cardi", (0, 0.0, 1.2 * k), (0.215 * k, 0.15 * k, 0.2 * k), cm, 20))
    return parts

def build(name, cfg, flat=False):
    clear()
    objs = []
    bd = body(cfg)
    objs.append(bd)
    hp, hinfo = head(cfg, 0)
    objs += hp
    objs += hair(cfg, hinfo)
    objs += [a for a in accessory(cfg, hinfo, bd) if a]
    # neck bridge
    k = cfg["h"] / 1.75
    objs.append(cyl("neck", (0, -cfg.get("stoop", 0) * k * 0.7, 1.5 * k), 0.046 * k, 0.1 * k, cfg["m_skin"]))
    root = link(bpy.data.objects.new(name, None))
    for o in objs:
        o.parent = root
    if flat:
        for o in objs:
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            if o.type == "MESH" and len(o.data.polygons) > 200:
                md = o.modifiers.new("d", "DECIMATE")
                md.ratio = 0.16
                bpy.ops.object.modifier_apply(modifier="d")
            for p in o.data.polygons:
                p.use_smooth = False
    bpy.ops.object.select_all(action="DESELECT")
    stack = [root]
    while stack:
        t = stack.pop(); t.select_set(True); stack.extend(t.children)
    bpy.context.view_layer.objects.active = root
    fn = name + ("_flat" if flat else "") + ".glb"
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fn), export_format="GLB", use_selection=True, export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
    print("exported", fn)

SK_FAIR = mat("#f0c4a0", 0.6); SK_TAN = mat("#e0a880", 0.6); SK_OLD = mat("#e8b898", 0.65)
CAST = {
    "kaja": dict(h=1.72, belly=1.5, shoulder=0.2, head=1.0, face_fat=1.25, nose=0.18, stride=0.04, m_skin=SK_FAIR, m_eye=mat("#4a3020"), m_hair=mat("#2a1a12", 0.8),
                 m_shirt=mat("#2a9d9a", 0.9), m_pants=mat("#2f4a7a", 0.85), m_shoes=mat("#f2f2f2", 0.6), sleeve_z=0.0, hair="curly", acc=["glasses", "tie", "walkman"]),
    "milan": dict(h=1.68, belly=1.2, shoulder=0.185, head=0.98, face_fat=1.0, nose=0.3, stoop=0.06, stride=0.03, m_skin=SK_OLD, m_eye=mat("#5a6a7a"), m_hair=mat("#d6d6dc", 0.85),
                  m_shirt=mat("#e9e3d0", 0.9), m_pants=mat("#5a5348", 0.9), m_shoes=mat("#3a2a20", 0.6), sleeve_z=0.0, hair="gray", acc=["beret", "mustache", "braces"]),
    "soused": dict(h=1.8, belly=1.1, shoulder=0.215, head=1.0, face_fat=1.1, nose=0.22, stride=0.05, m_skin=SK_TAN, m_eye=mat("#3a3020"), m_hair=mat("#4a3322", 0.8),
                   m_shirt=mat("#2c5fbf", 0.5), m_pants=mat("#2c5fbf", 0.5), m_shoes=mat("#d8d8d8", 0.6), sleeve_z=0.0, hair="short", acc=["cap", "stripes"], cap="#c8322d"),
    "sousedka": dict(h=1.62, belly=1.25, shoulder=0.18, head=0.97, face_fat=1.15, nose=0.14, stride=0.03, m_skin=SK_FAIR, m_eye=mat("#4a5a3a"), m_hair=mat("#8a8a90", 0.85),
                     m_shirt=mat("#8a6a3a", 0.95), m_pants=mat("#6a8a4a", 0.9), m_shoes=mat("#3a2a20", 0.6), sleeve_z=0.0, hair="short", acc=["headscarf", "skirt", "apron"], dress="#6a8a4a"),
    "vetrelec": dict(h=1.95, belly=0.7, shoulder=0.19, head=1.25, face_fat=0.6, nose=0.0, stride=0.12, stoop=0.08, m_skin=mat("#4a3a66", 0.35, 0.3), m_eye=mat("#35f2ff", 0.2, 0, 3.0),
                     m_hair=mat("#2a2040", 0.4), m_shirt=mat("#3a2f55", 0.35, 0.5), m_pants=mat("#2a2040", 0.4, 0.4), m_shoes=mat("#ff8a2a", 0.4, 0.3), sleeve_z=0.0, hair="none", acc=["visor_eyes", "armor", "spikes"]),
}
for n, c in CAST.items():
    build(n, c, False)
    build(n, c, True)
print("DONE")
