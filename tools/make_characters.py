# Organic (lofted / sculpted) character models for the game: the hero Kaja, uncle Milan, three neighbours,
# three neighbour women and the alien invaders. Style: semi-realistic 1980s caricature.
#
#   blender -b --python tools/make_characters.py                 # all characters -> assets/models/*.glb
#   blender -b --python tools/make_characters.py -- hero milan   # only the named ones
#
# Game contract (scripts/player.gd, npc.gd, enemy.gd): +X forward, Z up, origin at the feet; named pivots
# LegL/LegR (hip), ArmB (back arm), ArmL/ArmR, GunPivot (shoulder, gun along +X), Cannon, Spin.
import bpy, bmesh, math, os, random, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charlib as L
from charlib import mat, fabric, loft, blob, box, strand, cyl, head, face_parts, empty, clear, join, smoothstep, gauss, sample_ctrl
from mathutils import Vector, Euler

OUT = os.environ.get("CHAR_OUT") or os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models"))
ONLY = set(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else set()
os.makedirs(OUT, exist_ok=True)

def export(root, name):
    if ONLY and name not in ONLY:
        return
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.data.validate()
    bpy.ops.object.select_all(action="DESELECT")
    stack = [root]
    while stack:
        o = stack.pop()
        o.select_set(True)
        stack.extend(o.children)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_lights=False, export_cameras=False)
    print("exported", name)

# ------------------------------------------------------------------ shared materials

def skin_mat(hexcol, flush="#ffcdb8"):
    return fabric("skin", hexcol, flush, hexcol, 0.5, rough=0.6)

IRON = mat("iron", "#3b3f4a", rough=0.4, metal=0.8)
STEEL = mat("steel", "#9aa3b2", rough=0.28, metal=1.0)
BRASS = mat("brass", "#d1a63a", rough=0.25, metal=1.0)
WOOD = mat("gunwood", "#7a4a2a", rough=0.5)
DWOOD = mat("gundwood", "#4a2a16", rough=0.5)
BLACKM = mat("blackm", "#141418", rough=0.5)
WHITEM = mat("whitem", "#f1eee6", rough=0.6)
RUBBER = mat("rubber", "#222226", rough=0.8)

# ------------------------------------------------------------------ body parts

def section_at(ctrl, z, n=240):
    """(x, rx, ry, ox) of a vertical torso loft at height z."""
    full = []
    for c in ctrl:
        c = list(c)
        while len(c) < 8:
            c.append([2.0, 0.0, 0.0][len(c) - 5])
        full.append(c)
    S = sample_ctrl(full, n)
    best = min(S, key=lambda s: abs(s[2] - z))
    return best

def leg_loft(name, pivot, sp, mats, bands=None, th=1.0, x_off=0.0):
    ctrl = [
        (0.0, 0, 0.07, 0.125 * th, 0.115 * th),
        (0.004, 0, -0.14, 0.113 * th, 0.106 * th),
        (0.012 + x_off, 0, -0.30, 0.097 * th, 0.091 * th),
        (0.02 + x_off, 0, -0.44, 0.083 * th, 0.078 * th),
        (0.0, 0, -0.58, 0.079 * th, 0.073 * th),
        (-0.006, 0, -0.69, 0.065 * th, 0.06 * th),
        (-0.006, 0, -0.775, 0.062 * th, 0.058 * th),
    ]
    return loft(name, ctrl, mats, bands=bands, rings=26, segs=20, parent=pivot, perim=2 * math.pi * 0.085 * th, jitter=0.0015, seed=len(name))

def shoe(pivot, side, kind, col, sole_col, accent=None):
    """Footwear in leg-pivot space: sole bottom at z = -0.84 (hip pivot at 0.84)."""
    out = []
    if kind in ("sneaker", "trainer"):
        up_ctrl = [(-0.115, 0, -0.735, 0.07, 0.045, 2.4), (-0.03, 0, -0.742, 0.068, 0.052, 2.6), (0.07, 0, -0.766, 0.052, 0.058, 2.6),
                   (0.18, 0, -0.792, 0.04, 0.054, 2.6), (0.265, 0, -0.806, 0.026, 0.038, 2.4)]
        out.append(loft("shoe", up_ctrl, [col, accent or col], bands=[(1.0, 0)], rings=18, segs=16, parent=pivot, ref=(0, 0, 1), perim=0.3))
        sole = [(-0.12, 0, -0.822, 0.019, 0.047, 2.4), (-0.02, 0, -0.822, 0.019, 0.054, 3.0), (0.1, 0, -0.822, 0.019, 0.06, 3.0),
                (0.2, 0, -0.822, 0.019, 0.055, 3.0), (0.275, 0, -0.822, 0.019, 0.04, 2.4)]
        out.append(loft("sole", sole, [sole_col], rings=16, segs=14, parent=pivot, ref=(0, 0, 1), perim=0.3))
        # tongue, laces, heel tab and a side stripe
        out.append(box("tongue", (0.0, 0, -0.705), (0.03, 0.04, 0.045), col, 0.008, rot=(0, -0.5, 0), parent=pivot))
        for k in range(4):
            out.append(box("lace", (0.015 + k * 0.04, 0, -0.742 - k * 0.0095), (0.007, 0.047, 0.005), WHITEM, 0.002, parent=pivot, seg=1))
        if accent:
            out.append(strand("swoosh", [(-0.07, -0.046, -0.756), (0.0, -0.057, -0.775), (0.1, -0.06, -0.788)], 0.008, 0.008, accent, parent=pivot, segs=5, flat=0.5)) if side < 0 else None
            if side > 0:
                out.append(strand("swoosh", [(-0.07, 0.046, -0.756), (0.0, 0.057, -0.775), (0.1, 0.06, -0.788)], 0.008, 0.008, accent, parent=pivot, segs=5, flat=0.5))
    elif kind == "boot":
        up_ctrl = [(-0.12, 0, -0.66, 0.15, 0.058, 2.4), (-0.04, 0, -0.69, 0.115, 0.062, 2.4), (0.06, 0, -0.752, 0.062, 0.062, 2.4),
                   (0.17, 0, -0.792, 0.04, 0.056, 2.6), (0.27, 0, -0.806, 0.026, 0.042, 2.4)]
        out.append(loft("shoe", up_ctrl, [col], rings=20, segs=16, parent=pivot, ref=(0, 0, 1), perim=0.3))
        sole = [(-0.13, 0, -0.826, 0.014, 0.05), (-0.02, 0, -0.826, 0.014, 0.058), (0.1, 0, -0.826, 0.014, 0.062), (0.2, 0, -0.826, 0.014, 0.058), (0.285, 0, -0.826, 0.014, 0.044)]
        out.append(loft("sole", sole, [sole_col], rings=14, segs=14, parent=pivot, ref=(0, 0, 1), perim=0.3))
        out.append(box("heel", (-0.085, 0, -0.832), (0.04, 0.05, 0.01), sole_col, 0.004, parent=pivot, seg=1))
    elif kind == "clog":
        up_ctrl = [(-0.115, 0, -0.775, 0.05, 0.05), (-0.03, 0, -0.775, 0.05, 0.055), (0.08, 0, -0.77, 0.05, 0.06), (0.2, 0, -0.795, 0.04, 0.056), (0.27, 0, -0.808, 0.025, 0.04)]
        out.append(loft("shoe", up_ctrl, [col], rings=16, segs=14, parent=pivot, ref=(0, 0, 1), perim=0.3))
        sole = [(-0.12, 0, -0.826, 0.014, 0.05), (0.1, 0, -0.826, 0.014, 0.062), (0.28, 0, -0.826, 0.014, 0.042)]
        out.append(loft("sole", sole, [sole_col], rings=12, segs=12, parent=pivot, ref=(0, 0, 1), perim=0.3))
    return out

def hand_relaxed(parent, pos, direction, skin, side=1, scale=1.0, curl=0.5, grip=False):
    """Hand with a palm, four fingers and a thumb. `direction` = where the fingers point; `side` = +1/-1 for thumb side."""
    d = Vector(direction).normalized()
    up = Vector((0, 1, 0)) if abs(d.y) < 0.9 else Vector((1, 0, 0))
    right = d.cross(up).normalized()
    nrm = right.cross(d).normalized()
    p0 = Vector(pos)
    out = []
    palm = [(*(p0), 0.026 * scale, 0.036 * scale), (*(p0 + d * 0.04 * scale), 0.025 * scale, 0.042 * scale), (*(p0 + d * 0.08 * scale), 0.02 * scale, 0.038 * scale)]
    out.append(loft("palm", palm, [skin], rings=8, segs=10, parent=parent, ref=tuple(nrm), perim=0.2))
    for k in range(4):
        off = right * (k - 1.5) * 0.0215 * scale
        ln = (0.052 if k not in (1, 2) else 0.06) * scale
        base = p0 + d * 0.078 * scale + off
        mid = base + d * ln * 0.55 + nrm * (curl * 0.012 * scale)
        tip = base + d * ln * (1.0 - curl * 0.35) + nrm * (curl * 0.04 * scale)
        out.append(strand("finger", [tuple(base), tuple(mid), tuple(tip)], 0.0105 * scale, 0.0078 * scale, skin, parent=parent, segs=6, rings=7, ref=tuple(nrm)))
    tb = p0 + d * 0.015 * scale + right * (-side * 0.035 * scale) * 1.0 + nrm * 0.0
    out.append(strand("thumb", [tuple(tb), tuple(tb + d * 0.03 * scale + right * (-side * 0.012 * scale)), tuple(tb + d * 0.058 * scale + right * (-side * 0.004 * scale) + nrm * 0.008 * scale)],
                      0.0125 * scale, 0.009 * scale, skin, parent=parent, segs=6, rings=6, ref=tuple(nrm)))
    return out

def arm_loft(name, pivot, sleeve, skin, sp, path=None, ref=(1, 0, 0), thick=1.0, cuff=None, bend=0.02, hand_dir=None, side=1, short=False, hand_scale=None, curl=0.5):
    """Arm in pivot space, hanging along -Z from the shoulder (or along +X for `path`)."""
    t = thick
    if path is None:
        ctrl = [(0.0, 0, 0.05, 0.075 * t, 0.075 * t), (0.0, 0, -0.1, 0.07 * t, 0.07 * t), (0.012 + bend, 0, -0.28, 0.058 * t, 0.056 * t),
                (0.03 + bend, 0, -0.43, 0.05 * t, 0.048 * t), (0.045 + bend, 0, -0.545, 0.038 * t, 0.036 * t), (0.05 + bend, 0, -0.575, 0.035 * t, 0.034 * t)]
        wrist = Vector((0.05 + bend, 0, -0.575))
        dirv = (0.05, 0.0, -1.0)
    else:
        ctrl = path
        wrist = Vector(path[-1][:3])
        dirv = hand_dir
    n = len(ctrl)
    if short:
        # short sleeve: sleeve material on the upper 40 %, skin below
        bands = [(0.4, 0), (1.0, 1)]
        mats = [sleeve, skin]
    else:
        bands = [(0.93, 0), (1.0, 2 if cuff else 0)]
        mats = [sleeve, skin, cuff or sleeve]
    a = loft(name, ctrl, mats, bands=bands, rings=22, segs=18, parent=pivot, ref=ref, perim=2 * math.pi * 0.052 * t, jitter=0.001, seed=3)
    h = hand_relaxed(pivot, tuple(wrist), dirv, skin, side=side, scale=(hand_scale or 1.0 * min(max(t, 0.9), 1.15)), curl=curl)
    return [a] + h

# ------------------------------------------------------------------ hair

def hair_cap(head_obj, hmat, coverage, thick=0.014, seed=1, name="hair", noise_amp=0.004, cell=None):
    """Hair shell that hugs the skull: duplicates the head faces with coverage > 0 and pushes them out by thick*coverage."""
    me = head_obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    sx = max(v.co.x for v in bm.verts)
    sy = max(v.co.y for v in bm.verts)
    sz = max(v.co.z for v in bm.verts)
    cov = {}
    for v in bm.verts:
        n = Vector((v.co.x / sx, v.co.y / sy, v.co.z / sz))
        cov[v.index] = coverage(n)
    keep = [f for f in bm.faces if max(cov[v.index] for v in f.verts) > 0.03]
    nb = bmesh.new()
    mp = {}
    for f in keep:
        for v in f.verts:
            if v.index not in mp:
                c = cov[v.index]
                k = smoothstep(0.0, 0.5, c)
                nz = (noise_amp * (L.noise.noise(v.co * 40.0 + Vector((seed, 0, 0))))) if noise_amp else 0.0
                mp[v.index] = nb.verts.new(v.co + v.normal * (0.0025 + thick * k + nz * k))
    uv = nb.loops.layers.uv.new("UVMap")
    for f in keep:
        nf = nb.faces.new([mp[v.index] for v in f.verts])
        nf.smooth = True
        for l in nf.loops:
            co = l.vert.co
            # u: angle around the vertical axis (strands run top to bottom), v: down from the crown
            ang = math.atan2(co.y / sy, co.x / sx)
            l[uv].uv = (ang * 0.1, (sz - co.z))
    bm.free()
    return L._finish(name, nb, [hmat], head_obj, (0, 0, 0))

def standard_hairline(front=0.46, back=-0.1, side=0.2, soft=0.16, wobble=0.04, seed=1):
    """Hair coverage as a smooth curve: height of the hairline depends on the azimuth around the head
    (front -> temples -> above the ears -> nape), with a little wobble so the edge is not a perfect circle."""
    def cov(n):
        x, y, z = n
        az = abs(math.atan2(y, x))
        zl = front + (side - front) * smoothstep(0.45, 1.5, az) + (back - side) * smoothstep(1.9, 2.8, az)
        zl += wobble * L.noise.noise(Vector((x * 3.0 + seed, y * 3.0, z * 3.0)))
        return smoothstep(zl, zl + soft, z)
    return cov

# ------------------------------------------------------------------ the person builder

DEFAULT = dict(
    hs=1.0,                      # overall scale
    belly=0.0,                   # forward bulge of the belly (m)
    chest=1.0, shoulder=1.0, hip=1.0, thigh=1.0, arm=1.0,
    skin="#f0c4a0", eye="#4a3020", hair_col="#2a1a12", hair2="#5a3a22", brow_col=None, lip="#b4605a",
    head=dict(sx=0.12, sy=0.094, sz=0.135, nose=1.0, chin=1.0, jaw=1.0, cheek=1.0, brow=1.0, double_chin=0.0),
    yaw=-0.5,
    stride=0.0,
)

HEAD_SCALE = 1.14

def build_person(name, sp, armed=False, gun="flint", unarmed_arms=True):
    S = dict(DEFAULT)
    S.update(sp)
    hd_spec = dict(DEFAULT["head"])
    hd_spec.update(sp.get("head", {}))
    S["head"] = hd_spec
    root = empty(name)
    skin = skin_mat(S["skin"])
    b = S["belly"]
    hip_z = 0.84
    # ---------------- legs
    leg_pivots = []
    for pname, y in (("LegL", -0.105 * S["hip"]), ("LegR", 0.105 * S["hip"])):
        piv = empty(pname, (0, y, hip_z), root)
        leg_pivots.append(piv)
        leg = S["legs"](S, piv, 1 if y > 0 else -1)
        for o in shoe(piv, 1 if y > 0 else -1, S["shoe"], S["shoe_col"], S["sole_col"], S.get("shoe_accent")):
            pass
    # ---------------- torso (pelvis to neck base)
    tw = S["chest"]
    sw = S["shoulder"]
    tctrl = [
        (0.0, 0, 0.78, 0.15, 0.17 * S["hip"], 2.3, 0.0, 0.0),
        (0.0, 0, 0.93, 0.19 + b * 0.4, 0.2 * S["hip"], 2.3, b * 0.5, 0.0),
        (0.005, 0, 1.08, 0.2 + b * 0.5, 0.215 * tw, 2.4, b * 0.55, 0.0),
        (0.0, 0, 1.22, 0.185 + b * 0.25, 0.235 * tw, 2.5, b * 0.28, 0.0),
        (-0.006, 0, 1.36, 0.145, 0.235 * sw, 3.0, 0.0, 0.0),
        (0.0, 0, 1.47, 0.07, 0.078, 2.2, 0.0, 0.0),
    ]
    st = S.get("stoop", 0.0)
    bu = S.get("bust", 0.0)
    tctrl = [list(c) for c in tctrl]
    for c in tctrl:
        c[0] += st * ((c[2] - 0.78) / 0.7) ** 2
    tctrl[3][3] += bu * 0.5
    tctrl[3][6] += bu
    tctrl[2][3] += bu * 0.3
    tctrl[2][6] += bu * 0.5
    tctrl = [tuple(c) for c in tctrl]
    S["tctrl"] = tctrl
    torso_mats, torso_bands, torso_rfun = S["torso"](S, skin)
    torso = loft("torso", tctrl, torso_mats, bands=torso_bands, rings=34, segs=26, parent=root, perim=2 * math.pi * 0.2, rfun=torso_rfun, jitter=0.0015, seed=11)
    # ---------------- neck
    nx = st
    neck = loft("neck", [(nx * 0.0, 0, 1.40, 0.074 + b * 0.08, 0.072 + b * 0.07), (0.006 + nx * 0.8, 0, 1.49, 0.07 + b * 0.05, 0.066 + b * 0.05), (0.02 + nx, 0, 1.55, 0.06, 0.057), (0.03 + nx, 0, 1.6, 0.054, 0.052)], [skin], rings=8, segs=14, parent=root, perim=0.35)
    # ---------------- arms
    sh_y = 0.245 * sw
    armb = empty("ArmB", (st * 0.9, sh_y, 1.38), root)
    S["arm_fn"](S, armb, skin, 1)
    if armed:
        gp = empty("GunPivot", (0.05, -sh_y - 0.03, 1.38), root)
        make_gun_arm(S, gp, skin, gun)
    elif unarmed_arms:
        for pname, y, sd in (("ArmL", -sh_y, -1), ("ArmR", sh_y, 1)):
            a = empty(pname, (0.0, y, 1.38), root)
            S["arm_fn"](S, a, skin, sd)
    # ---------------- head
    hs = dict(S["head"])
    for kk in ("sx", "sy", "sz"):
        hs[kk] *= HEAD_SCALE
    S["head"] = hs
    head_center = (0.035 + b * 0.05 + st * 1.1, 0.0, 1.43 + hs["sz"] + 0.02)
    ho, hh = head("Head", head_center, hs["sx"], hs["sy"], hs["sz"], skin, parent=root, nose=hs["nose"], nose_hook=hs.get("hook", 0.0), nose_up=hs.get("nose_up", 0.0),
                  chin=hs["chin"], jaw=hs["jaw"], cheek=hs["cheek"], brow=hs["brow"], double_chin=hs["double_chin"], forehead=hs.get("forehead", 1.0), lip=hs.get("lip", 1.0),
                  ear=hs.get("ear", 1.0), eye_gap=hs.get("eye_gap", 0.34), yaw=S["yaw"], seed=sum(map(ord, name)), noise_amp=hs.get("noise", 0.0))
    brow_m = fabric("hair", S["brow_col"] or S["hair_col"], S["hair2"], S["hair_col"], 0.5)
    lip_m = mat("lipm_" + S["lip"], S["lip"], rough=0.45)
    iris_m = mat("iris_" + S["eye"], S["eye"], rough=0.2)
    face_parts(ho, None, hh, skin, iris_m, brow_m, lip_m, **S.get("face", {}))
    if "head_fn" in S:
        S["head_fn"](S, ho, hh)
    # a ground-contact "origin" check shape is not needed: the game supplies its own collision
    root.scale = (S["hs"],) * 3
    return root, S

def make_gun_arm(S, gp, skin, kind):
    """Right arm raised along +X and the gun. Names 'stock' and 'barrel' are looked up by npc.gd."""
    sleeve = S["sleeve"]
    ctrl = [(0.0, 0, 0.0, 0.075, 0.075), (0.12, 0, -0.025, 0.066, 0.064), (0.24, 0, -0.045, 0.052, 0.05), (0.34, 0, -0.042, 0.042, 0.04), (0.4, 0, -0.035, 0.034, 0.034)]
    arm_loft("arm", gp, sleeve, skin, S, path=ctrl, ref=(0, 0, 1), cuff=S.get("cuff"), hand_dir=(1, 0, 0.0), side=1, thick=1.0)
    if kind == "flint":
        # hero's grandfather's flintlock: slim carved stock with a swept butt, lock plate, cock, pan, long barrel, brass muzzle
        loft("stock", [(-0.36, 0, -0.02, 0.05, 0.02), (-0.22, 0, -0.045, 0.04, 0.02), (-0.06, 0, -0.06, 0.03, 0.018), (0.1, 0, -0.045, 0.027, 0.016), (0.3, 0, -0.012, 0.022, 0.016)],
             [WOOD], rings=16, segs=12, parent=gp, loc=(0.5, 0, -0.012), ref=(0, 0, 1), perim=0.3)
        box("lock", (0.58, -0.016, 0.0), (0.06, 0.006, 0.026), BRASS, 0.004, parent=gp)
        box("hammer", (0.55, 0, 0.065), (0.012, 0.01, 0.04), BRASS, 0.003, rot=(0, -0.5, 0), parent=gp)
        box("pan", (0.62, 0, 0.028), (0.026, 0.012, 0.007), BRASS, 0.002, parent=gp)
        cyl("barrel", (1.08, 0, 0.03), 0.032, 0.78, IRON, axis="x", seg=14, parent=gp)
        cyl("bell", (1.5, 0, 0.03), 0.054, 0.07, BRASS, axis="x", seg=14, parent=gp, r2=0.034)
        for x in (0.82, 1.0, 1.2):
            cyl("band", (x, 0, 0.03), 0.04, 0.026, BRASS, axis="x", seg=12, parent=gp)
        box("guard", (0.46, 0, -0.06), (0.05, 0.007, 0.01), BRASS, 0.003, parent=gp)
        box("ramrod", (0.95, 0, -0.012), (0.42, 0.006, 0.006), mat("ramrod", "#c9b27a", rough=0.5), 0.002, parent=gp)
    else:
        # neighbour's break-action shotgun / rifle: stock rescaled and barrel hinged by npc.gd
        loft("stock", [(-0.2, 0, 0.0, 0.052, 0.03), (-0.05, 0, -0.016, 0.056, 0.032), (0.1, 0, -0.01, 0.044, 0.028), (0.22, 0, 0.012, 0.032, 0.024)], [WOOD], rings=14, segs=12, parent=gp, loc=(0.45, 0, -0.05), ref=(0, 0, 1), perim=0.3)
        box("lock", (0.62, 0, 0.01), (0.06, 0.045, 0.034), BRASS, 0.005, parent=gp)
        box("guard", (0.52, 0, -0.08), (0.05, 0.034, 0.008), IRON, 0.003, parent=gp)
        cyl("barrel", (0.95, 0, 0.03), 0.032, 0.7, IRON, axis="x", seg=12, parent=gp)
        box("sight", (1.28, 0, 0.07), (0.012, 0.01, 0.014), BRASS, 0.002, parent=gp)
        cyl("band", (0.92, 0, 0.03), 0.04, 0.025, BRASS, axis="x", seg=10, parent=gp)

def finish(root, name, join_head=True):
    """Merge each part group into a few meshes (fewer draw calls) while keeping pivots and named gun parts."""
    for host in [root] + [c for c in root.children if c.type == "EMPTY"]:
        kids = [c for c in host.children if c.type == "MESH" and c.name.split(".")[0] not in ("stock", "barrel", "bell", "band", "Head")]
        if len(kids) > 1:
            join(kids, "Body" if host is root else host.name + "_mesh", parent=host)
    head_obj = next((c for c in root.children if c.name.split(".")[0] == "Head"), None)
    if head_obj:
        kids = [c for c in head_obj.children if c.type == "MESH"]
        if kids:
            bpy.ops.object.select_all(action="DESELECT")
            for k in kids:
                k.select_set(True)
            head_obj.select_set(True)
            bpy.context.view_layer.objects.active = head_obj
            bpy.ops.object.join()
    export(root, name)

# ================================================================== helpers for clothing details

def front_x(S, z):
    s = section_at(S["tctrl"], z)
    return s[0] + s[6] + s[3], s

def ring_band(S, z0, z1, scale, m, parent, name="band", grow=0.0):
    """A thin loft that follows the torso section between two heights (belt, hem, collar)."""
    a = section_at(S["tctrl"], z0)
    b = section_at(S["tctrl"], z1)
    ctrl = [(a[0], 0, z0, a[3] * scale + grow, a[4] * scale + grow, a[5], a[6], a[7]), (b[0], 0, z1, b[3] * scale + grow, b[4] * scale + grow, b[5], b[6], b[7])]
    return loft(name, ctrl, [m], rings=6, segs=26, parent=parent, perim=1.2, cap_start=False, cap_end=False)

def buttons(S, parent, zs, m, r=0.011, y=0.0):
    out = []
    for z in zs:
        fx, s = front_x(S, z)
        out.append(blob("button", (fx + 0.004, y, z), (0.006, r, r), m, 8, parent=parent))
    return out

def headphones(ho, hh, m_band, m_cup, m_pad):
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    pts = []
    for k in range(13):
        a = math.radians(-92 + k * (184 / 12))
        pts.append((-0.012, 1.2 * sy * math.sin(a), 0.02 * sz + 1.28 * sz * math.cos(a) - 0.01))
    strand("hp_band", pts, 0.0095, 0.0095, m_band, parent=ho, segs=8, rings=26, flat=1.0, ref=(1, 0, 0))
    for sgn in (-1, 1):
        cyl("hp_cup", (-0.034, sgn * 1.26 * sy, -0.012), 0.036, 0.024, m_cup, axis="y", seg=16, parent=ho)
        cyl("hp_pad", (-0.034, sgn * 1.07 * sy, -0.012), 0.034, 0.014, m_pad, axis="y", seg=16, parent=ho)

def glasses(ho, hh, m, eye_z=0.12, r=0.036, bridge=True, off=0.013, lens=None):
    """Round glasses whose lens plane follows the face surface at each eye (rim never sinks into the cheek), with temples to the ears."""
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    hit = hh["hit"]
    ez = eye_z * sz
    for sgn in (-1, 1):
        y = sgn * hh["eye_gap"] * sy
        e = 0.012
        x = hit(y, ez)
        dxy = (hit(y + e, ez) - hit(y - e, ez)) / (2 * e)        # slope of the surface across the face
        dxz = (hit(y, ez + e) - hit(y, ez - e)) / (2 * e)
        n = Vector((1.0, -dxy, -dxz)).normalized()
        ctr = Vector((x + off, y, ez))
        # torus axis must point along the surface normal
        q = Vector((0, 0, 1)).rotation_difference(n)
        bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=0.0032, major_segments=30, minor_segments=7, location=ctr)
        t = bpy.context.active_object
        t.name = "rim"
        t.rotation_mode = "QUATERNION"
        t.rotation_quaternion = q
        t.data.materials.append(m)
        for p in t.data.polygons:
            p.use_smooth = True
        t.parent = ho
        if lens:
            lz = cyl("lens", tuple(ctr + n * 0.001), r, 0.0015, lens, axis="z", seg=30, parent=ho)
            lz.rotation_mode = "QUATERNION"
            lz.rotation_quaternion = q
        # temple arm: from the outer rim back along the head side to the ear
        outer = ctr + Vector((0, sgn * r, 0)) - Vector((0.002, 0, 0))
        pts = [tuple(outer), (outer.x - 0.04, sgn * (abs(outer.y) + 0.012), ez + 0.002), (-0.045 * sx, sgn * sy * 1.0, ez - 0.004)]
        strand("temple", pts, 0.0034, 0.0034, m, parent=ho, segs=5, rings=10)
    if bridge:
        yb = hh["eye_gap"] * sy
        xb = hit(0, ez) + off + 0.004
        strand("bridge", [(hit(-yb, ez) + off, -yb + r, ez + 0.006), (xb, 0, ez + 0.012), (hit(yb, ez) + off, yb - r, ez + 0.006)], 0.0028, 0.0028, m, parent=ho, segs=5, rings=11)

def fringe(ho, hh, hmat, n=7, z_top=0.5, z_end=0.25, seed=1, spread=0.8, thick=0.011, sweep=0.03):
    """Locks of hair combed down over the forehead (a fringe), hugging the skull."""
    rnd = random.Random(seed)
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    hit = hh["hit"]
    for i in range(n):
        yy = (i / (n - 1) - 0.5) * 2 * spread * sy
        zt, ze = z_top * sz, (z_end + rnd.uniform(-0.04, 0.05)) * sz
        pts = []
        for t in (0.0, 0.35, 0.7, 1.0):
            zz = zt + (ze - zt) * t
            y2 = yy + sweep * t * (1 if yy > 0 else -1) * (0.5 + rnd.random())
            pts.append((hit(y2, zz) + 0.004 + 0.012 * math.sin(t * 2.6), y2, zz))
        strand("lock", pts, thick, thick * 0.3, hmat, parent=ho, segs=7, rings=12, flat=1.6, ref=(1, 0, 0))

def curls(ho, hh, hmat, cov, count=90, rmin=0.018, rmax=0.03, seed=3, out=1.0, rscale=1.0):
    rnd = random.Random(seed)
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    made = 0
    tries = 0
    while made < count and tries < count * 40:
        tries += 1
        v = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.5, 1)))
        if v.length < 0.2:
            continue
        v.normalize()
        if cov((v.x, v.y, v.z)) < 0.55:
            continue
        r = rnd.uniform(rmin, rmax) * rscale
        blob("curl", (v.x * (sx + 0.012) * out, v.y * (sy + 0.014) * out, v.z * (sz + 0.012) * out), (r, r * rnd.uniform(0.8, 1.1), r * rnd.uniform(0.8, 1.1)), hmat, 9, parent=ho)
        made += 1


# ================================================================== KAJA (hero)

def build_hero():
    clear()
    jeans = fabric("denim", "#3f66a3", "#2c4b82", "#e0b868", 0.53)
    jeans_cuff = fabric("denim", "#6f93c9", "#4c72ae", "#e0b868", 0.53)
    knit = fabric("knit", "#1f9a96", "#0e5b5b", "#0e5b5b", 1.25, params=(1, 0, 0, 0))
    knit_arm = fabric("knit", "#1f9a96", "#0e5b5b", "#0e5b5b", 0.33, params=(0, 0, 0, 0))
    rib = fabric("knit", "#16817e", "#0a4a4a", "#0a4a4a", 0.33)
    white_shirt = fabric("plain", "#f4f2ea", "#e0ddd0", "#f4f2ea", 0.5)
    red = mat("tie_red", "#c8322d", rough=0.5)
    hair_m = fabric("hair", "#2b1a12", "#6a4a38", "#2b1a12", 0.5)
    black = mat("rim_black", "#17171c", rough=0.3, metal=0.4)
    sole = mat("sole_white", "#f1eee6", rough=0.7)
    shoe_w = fabric("leather", "#f4f1ea", "#d9d4c6", "#f4f1ea", 0.3, rough=0.5)
    accent = mat("sneaker_blue", "#2a4ea2", rough=0.5)
    orange = mat("walkman_o", "#ff8a2a", rough=0.4)

    def legs(S, piv, side):
        return leg_loft("leg", piv, S, [jeans, jeans_cuff], bands=[(0.9, 0), (1.0, 1)], th=1.12, x_off=0.0)

    def torso(S, skin):
        return [jeans, knit, rib], [(0.2, 0), (0.25, 2), (0.93, 1), (1.0, 2)], (lambda f, th, p: 1.0 + 0.05 * gauss(f, 0.235, 0.03) + 0.012 * gauss(f, 0.0, 0.03))

    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, knit_arm, skin, S, cuff=rib, thick=1.08, side=side)

    spec = dict(hs=1.0, belly=0.115, chest=1.05, shoulder=0.98, hip=1.1, thigh=1.1, skin="#f0c4a0", eye="#4a3020", hair_col="#2b1a12", hair2="#5a3a22",
                head=dict(sx=0.105, sy=0.092, sz=0.136, nose=0.8, chin=0.75, jaw=1.2, cheek=1.5, brow=0.85, double_chin=0.5, forehead=1.0),
                face=dict(smile=0.25, eye_size=1.05, mouth_w=0.19, brow_tilt=0.15),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=knit_arm, cuff=rib, shoe="sneaker", shoe_col=shoe_w, sole_col=sole, shoe_accent=accent, yaw=-0.6)

    def head_fn(S, ho, hh):
        cov = standard_hairline(front=0.36, back=-0.25)
        hair_cap(ho, hair_m, cov, thick=0.018, seed=2)
        curls(ho, hh, hair_m, cov, count=105, rmin=0.019, rmax=0.032, seed=5)
        fringe(ho, hh, hair_m, n=9, z_top=0.5, z_end=0.2, seed=4)
        glasses(ho, hh, black, eye_z=0.15, r=0.037)
        headphones(ho, hh, black, mat("hp_orange", "#ff7a1a", rough=0.7), mat("hp_pad", "#222226", rough=0.9))
    spec["head_fn"] = head_fn

    root, S = build_person("Hero", spec, armed=True, gun="flint")
    # ---- sweater details
    fx, s = front_x(S, 1.0)
    for z0, z1, sc, m in ((1.455, 1.5, 1.45, rib),):
        ring_band(S, 1.46, 1.505, 1.0, rib, root, "neckrib", grow=0.012)
    # shirt collar peeking out with two points and the red tie
    ring_band(S, 1.475, 1.51, 1.0, white_shirt, root, "shirtring", grow=0.014)
    for sgn in (-1, 1):
        box("collarpt", (0.03, sgn * 0.052, 1.505), (0.052, 0.022, 0.006), white_shirt, 0.003, rot=(0, 0.45, sgn * -0.5), parent=root)
    tx, ts = front_x(S, 1.46)
    strand("tie", [(tx - 0.012, 0, 1.47), (tx + 0.002, 0, 1.4), (tx + 0.012, 0, 1.28), (tx + 0.034, 0, 1.14)], 0.014, 0.034, red, parent=root, segs=8, rings=14, flat=1.0, ref=(1, 0, 0)) if False else None
    tie_ctrl = [(tx - 0.004, 0, 1.468, 0.008, 0.016), (tx + 0.006, 0, 1.43, 0.008, 0.022), (tx + 0.02, 0, 1.3, 0.008, 0.027), (tx + 0.052, 0, 1.17, 0.008, 0.032), (tx + 0.082, 0, 1.095, 0.008, 0.002)]
    loft("tie", tie_ctrl, [red], rings=18, segs=12, parent=root, ref=(1, 0, 0), perim=0.1)
    blob("tieknot", (tx + 0.002, 0, 1.462), (0.016, 0.024, 0.02), red, 10, parent=root)
    # belt, buckle and the orange Walkman clipped to it with a cord up to the headphones
    belt_m = fabric("leather", "#2a1a12", "#1a0e0a", "#2a1a12", 1.0, rough=0.5)
    ring_band(S, 0.925, 0.955, 1.045, belt_m, root, "belt")
    bx, bs = front_x(S, 0.94)
    box("buckle", (bx + 0.03, 0, 0.94), (0.007, 0.024, 0.02), mat("buckle_b", "#d1a63a", rough=0.25, metal=1.0), 0.003, parent=root)
    wx = bs[0] + bs[6] + bs[3] * 0.62
    wy = -bs[4] * 0.8
    box("walkman", (wx + 0.04, wy - 0.03, 0.9), (0.032, 0.014, 0.065), orange, 0.006, rot=(0, 0, -0.35), parent=root)
    box("wk_window", (wx + 0.047, wy - 0.042, 0.915), (0.014, 0.003, 0.018), mat("wk_win", "#35f2ff", rough=0.2, em=1.2), 0.002, rot=(0, 0, -0.35), parent=root)
    box("wk_btns", (wx + 0.047, wy - 0.043, 0.875), (0.02, 0.003, 0.006), mat("wk_btn", "#f1eee6", rough=0.5), 0.002, rot=(0, 0, -0.35), parent=root)
    box("wk_clip", (wx + 0.02, wy - 0.01, 0.955), (0.01, 0.004, 0.02), mat("wk_clip", "#9aa3b2", rough=0.3, metal=1.0), 0.002, parent=root)
    # jeans pockets and fly
    for sgn in (-1, 1):
        box("pocket", (bx - 0.05, sgn * 0.17, 0.82), (0.045, 0.004, 0.06), jeans_cuff, 0.004, rot=(0, 0.3, sgn * 0.5), parent=root) if False else None
    finish(root, "hero")



# ================================================================== shared head accessories

def moustache(ho, hh, m, size=1.0, droop=0.0, z=-0.27, curl=0.0):
    sz, sy = hh["sz"], hh["sy"]
    hit = hh["hit"]
    for sgn in (-1, 1):
        pts = []
        for t in (0.0, 0.35, 0.7, 1.0):
            yy = sgn * (0.01 + 0.035 * t * size) * (sy / 0.092)
            zz = z * sz - droop * t * 0.02 + curl * 0.012 * t * t
            pts.append((hit(yy, zz) + 0.006 + 0.004 * (1 - t), yy, zz))
        strand("stache", pts, 0.0105 * size, 0.0035, m, parent=ho, segs=7, rings=10, flat=0.9, ref=(1, 0, 0))

def beard(ho, hh, m, amount=1.0):
    sz, sy = hh["sz"], hh["sy"]
    hit = hh["hit"]
    for t in range(9):
        a = (t / 8 - 0.5) * 2.0
        yy = a * 0.7 * sy
        pts = [(hit(yy, -0.55 * sz) + 0.003, yy, -0.55 * sz), (hit(yy * 0.9, -0.8 * sz) + 0.01, yy * 0.9, -0.8 * sz), (hit(yy * 0.6, -1.0 * sz) + 0.012, yy * 0.6, -1.0 * sz - 0.01 * amount)]
        strand("beard", pts, 0.012, 0.006, m, parent=ho, segs=6, rings=8, flat=1.0, ref=(1, 0, 0))

def bushy_brows(ho, hh, m, size=1.4):
    pass

def beret(ho, hh, m, band_m, tilt=0.12, size=1.0):
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    blob("beret", (-0.012, 0.012, sz * 0.62), (sx * 1.42 * size, sy * 1.5 * size, sz * 0.4), m, 24, rot=(tilt, 0.05, 0), parent=ho)
    blob("beretnub", (0.0, 0.012, sz * 0.98), (0.01, 0.01, 0.011), m, 8, parent=ho)
    # band round the head under the beret
    loft("beretband", [(-0.005, 0.005, sz * 0.22, sx * 1.04, sy * 1.06, 2.2), (-0.005, 0.005, sz * 0.38, sx * 1.07, sy * 1.1, 2.2)], [band_m], rings=4, segs=24, parent=ho, cap_start=False, cap_end=False, perim=0.6)

def baseball_cap(ho, hh, m, m2, logo=None):
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    cap_cov = standard_hairline(front=0.3, back=0.12, side=0.16, soft=0.1, wobble=0.01)
    hair_cap(ho, m, cap_cov, thick=0.024, seed=9, name="capshell", noise_amp=0.0)
    # curved visor sticking out over the eyes
    loft("visor", [(sx * 0.7, 0, sz * 0.52, 0.004, sy * 0.8), (sx * 1.05, 0, sz * 0.47, 0.004, sy * 1.05), (sx * 1.4, 0, sz * 0.38, 0.004, sy * 0.95), (sx * 1.62, 0, sz * 0.28, 0.004, sy * 0.55)], [m2], rings=12, segs=16, parent=ho, ref=(0, 0, 1), perim=0.5)
    blob("capbutton", (0.0, 0, sz * 1.0 + 0.01), (0.01, 0.01, 0.007), m2, 8, parent=ho)
    if logo:
        box("caplogo", (sx * 0.98, 0, sz * 0.46), (0.004, 0.03, 0.018), logo, 0.003, rot=(0, -0.25, 0), parent=ho)

def headscarf(ho, hh, m, knot_m=None, low=0.0):
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    hair_cap(ho, m, standard_hairline(front=0.3, back=-0.75, side=-0.28, soft=0.1, wobble=0.015), thick=0.017, seed=4, name="scarf", noise_amp=0.0)
    km = knot_m or m
    blob("knot", (-sx * 0.98, 0, -sz * 0.52), (0.026, 0.034, 0.03), km, 12, parent=ho)
    for sgn in (-1, 1):
        strand("scarftail", [(-sx * 1.0, sgn * 0.01, -sz * 0.5), (-sx * 1.12, sgn * 0.035, -sz * 0.7), (-sx * 1.1, sgn * 0.05, -sz * 0.92)], 0.014, 0.01, km, parent=ho, segs=6, rings=9, flat=2.2, ref=(0, 1, 0))
    # tied under the chin: bands passing in front of the ears down to the knot
    for sgn in (-1, 1):
        strand("scarfband", [(-0.005, sgn * sy * 0.98, 0.05 * sz), (-0.02, sgn * sy * 1.0, -0.4 * sz), (-sx * 0.5, sgn * sy * 0.8, -sz * 0.78), (-sx * 0.95, sgn * 0.03, -sz * 0.55)], 0.012, 0.01, m, parent=ho, segs=6, rings=14, flat=1.6, ref=(1, 0, 0))

def ponytail(ho, hh, m, drop=0.22, side=0.0, high=0.35, ring_m=None):
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    base = (-sx * 0.95, side * sy, sz * high)
    pts = [base, (base[0] - 0.04, side * sy * 1.2, base[2] - 0.01), (base[0] - 0.07, side * sy * 1.5, base[2] - drop * 0.55), (base[0] - 0.05, side * sy * 1.7, base[2] - drop)]
    strand("ponytail", pts, 0.026, 0.008, m, parent=ho, segs=9, rings=16, flat=1.2, ref=(1, 0, 0))
    blob("scrunchie", (base[0] + 0.003, base[1], base[2] - 0.004), (0.018, 0.026, 0.026), ring_m or m, 10, parent=ho)

def curlers(ho, hh, m, count=9, seed=1):
    rnd = random.Random(seed)
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    spots = [(0.42, 0.0, 0.88), (0.1, 0.0, 1.02), (-0.28, 0.0, 0.95), (0.3, 0.45, 0.8), (0.3, -0.45, 0.8), (-0.1, 0.5, 0.82), (-0.1, -0.5, 0.82), (0.05, 0.72, 0.55), (0.05, -0.72, 0.55), (-0.5, 0.0, 0.6)]
    for (a, b, c) in spots[:count]:
        v = Vector((a, b, c)).normalized()
        cyl("curler", (v.x * (sx + 0.022), v.y * (sy + 0.022), v.z * (sz + 0.02)), 0.021, 0.07, m, axis="y", seg=10, parent=ho)

def mullet(ho, hh, m, length=0.3):
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    for i in range(9):
        a = (i / 8 - 0.5) * 1.8
        yy = a * sy * 0.8
        pts = [(-sx * 0.55, yy, sz * 0.25), (-sx * 0.95, yy * 1.05, -sz * 0.1), (-sx * 1.12, yy * 1.1, -sz * 0.7), (-sx * 1.05, yy * 1.2, -sz * 1.0 - length * 0.7 + 0.1)]
        strand("mullet", pts, 0.022, 0.006, m, parent=ho, segs=7, rings=14, flat=1.0, ref=(1, 0, 0))

def simple_hair(ho, hh, m, front=0.4, back=-0.2, thick=0.016, seed=2):
    hair_cap(ho, m, standard_hairline(front=front, back=back), thick=thick, seed=seed)

def spec_head(**kw):
    d = dict(sx=0.105, sy=0.09, sz=0.134, nose=1.0, chin=1.0, jaw=1.0, cheek=1.0, brow=1.0, double_chin=0.0)
    d.update(kw)
    return d

# ================================================================== MILAN (uncle)

def build_milan():
    clear()
    tweed = fabric("tweed", "#6a4a2c", "#8a6a44", "#3a2818", 1.0)
    tweed_in = fabric("tweed", "#5a3c22", "#7a5a3a", "#2e1e12", 0.4)
    shirt = fabric("plain", "#d9d2bd", "#b9b29c", "#d9d2bd", 0.5)
    trou = fabric("tweed", "#3d3a34", "#58544a", "#2a2824", 0.5)
    boot_m = fabric("leather", "#3a2418", "#241408", "#3a2418", 0.3, rough=0.5)
    rubber = mat("bootsole", "#1c1410", rough=0.8)
    brace = mat("braces", "#a8372e", rough=0.7)
    hair_g = fabric("hair", "#d8d8de", "#ffffff", "#b4b4bc", 0.5)
    beret_m = fabric("tweed", "#2f4036", "#40554a", "#202e26", 0.5)

    def legs(S, piv, side):
        return leg_loft("leg", piv, S, [trou], bands=[(1.0, 0)], th=0.98)
    def torso(S, skin):
        return [trou, shirt], [(0.2, 0), (1.0, 1)], None
    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, shirt, skin, S, thick=0.95, side=side, cuff=shirt)
    spec = dict(hs=0.98, belly=0.07, chest=0.95, shoulder=0.92, hip=1.0, stoop=0.05, skin="#e3b48f", eye="#5f7586", hair_col="#d8d8de", hair2="#ffffff",
                head=spec_head(sx=0.108, sy=0.088, sz=0.136, nose=1.7, hook=0.8, chin=1.25, jaw=0.85, cheek=0.55, brow=1.6, forehead=1.1),
                face=dict(bags=1.0, brow_thick=1.9, brow_len=1.3, brow_tilt=-0.25, eye_size=0.95, smile=0.1, mouth_w=0.26),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=shirt, cuff=shirt, shoe="boot", shoe_col=boot_m, sole_col=rubber, yaw=-0.6)
    def head_fn(S, ho, hh):
        # gray hair at the sides and nape under the beret, bushy moustache, big brows
        hair_cap(ho, hair_g, standard_hairline(front=0.5, back=-0.55, side=0.0), thick=0.014, seed=8)
        for sgn in (-1, 1):
            strand("sidehair", [(-0.02, sgn * hh["sy"] * 0.98, hh["sz"] * 0.35), (-0.045, sgn * hh["sy"] * 1.08, hh["sz"] * 0.05), (-0.06, sgn * hh["sy"] * 1.1, -hh["sz"] * 0.4)], 0.03, 0.012, hair_g, parent=ho, segs=8, rings=10, flat=0.8, ref=(1, 0, 0))
        moustache(ho, hh, hair_g, size=1.55, droop=1.4, z=-0.3, curl=-1.0)
        beret(ho, hh, beret_m, mat("beret_band", "#171f1a", rough=0.8), tilt=0.1)
    spec["head_fn"] = head_fn
    root, S = build_person("Milan", spec, armed=False)
    # long open tweed coat, suspenders, shirt collar, rolled sleeves
    coat_ctrl = [(0.0, 0, 1.40, 0.14, 0.255, 2.8), (0.0, 0, 1.2, 0.2, 0.255, 2.4), (0.01, 0, 0.95, 0.215, 0.26, 2.3), (0.02, 0, 0.72, 0.22, 0.28, 2.3), (0.03, 0, 0.55, 0.22, 0.3, 2.3)]
    coat_ctrl[0] = (S["tctrl"][4][0] - 0.01, 0, 1.40, 0.15, 0.255 * 0.92 + 0.014, 2.8)
    loft("coat", coat_ctrl, [tweed], rings=24, segs=26, parent=root, arc=(0.13, 0.87), perim=1.5, cap_start=False, cap_end=False, jitter=0.002, seed=4)
    for sgn in (-1, 1):
        strand("lapel", [(0.12, sgn * 0.075, 1.42), (0.205, sgn * 0.11, 1.26), (0.22, sgn * 0.14, 1.05)], 0.012, 0.014, tweed, parent=root, segs=6, rings=10, flat=2.8, ref=(1, 0, 0))
    # coat sleeves (over the shirt arms)
    # suspenders over the shirt
    for sgn in (-1, 1):
        fx1, _s1 = front_x(S, 1.35)
        fx2, _s2 = front_x(S, 1.0)
        strand("brace", [(fx1 + 0.002, sgn * 0.075, 1.42), (fx1 + 0.012, sgn * 0.085, 1.3), (fx2 + 0.006, sgn * 0.095, 1.0), (fx2 + 0.0, sgn * 0.1, 0.9)], 0.014, 0.012, brace, parent=root, segs=6, rings=14, flat=0.35, ref=(1, 0, 0))
    ring_band(S, 1.465, 1.5, 1.0, shirt, root, "shirtcollar", grow=0.014)
    belt_m = fabric("leather", "#2a1a12", "#1a0e0a", "#2a1a12", 1.0, rough=0.5)
    ring_band(S, 0.915, 0.945, 1.05, belt_m, root, "belt")
    bx, bs = front_x(S, 0.93)
    box("buckle", (bx + 0.03, 0, 0.93), (0.006, 0.02, 0.016), mat("buckle_b", "#d1a63a", rough=0.25, metal=1.0), 0.003, parent=root)
    finish(root, "milan")

# ================================================================== neighbours (men)

def build_shellsuit_man(name="villager_cap"):
    clear()
    blue = "#2a4fa8"
    jacket = fabric("chevron", blue, "#1c9aa0", "#f2f0ea", 1.2, params=(0.28, 0.1, 0, 0))
    jacket_arm = fabric("shell", blue, "#f2f0ea", blue, 0.33, params=(0.022, 0, 0, 0))
    pants = fabric("shell", "#27479b", "#f2f0ea", "#27479b", 0.5, params=(0.024, 0, 0, 0))
    cuff = fabric("knit", "#1a3a82", "#10265a", "#10265a", 0.33)
    cap_m = fabric("plain", "#2f56a8", "#2f56a8", "#2f56a8", 0.5)
    cap2 = mat("capvisor", "#f2f0ea", rough=0.6)
    logo = mat("caplogo", "#c8322d", rough=0.6)
    trainer = fabric("leather", "#f2f0ea", "#d6d2c4", "#f2f0ea", 0.3, rough=0.5)
    sole = mat("sole_gray", "#bdb8aa", rough=0.8)
    hair_b = fabric("hair", "#4a3322", "#8a6a48", "#4a3322", 0.5)
    def legs(S, piv, side):
        return leg_loft("leg", piv, S, [pants, cuff], bands=[(0.94, 0), (1.0, 1)], th=1.0)
    def torso(S, skin):
        return [pants, jacket, cuff], [(0.2, 0), (0.25, 2), (0.93, 1), (1.0, 2)], (lambda f, th, p: 1.0 + 0.04 * gauss(f, 0.235, 0.03))
    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, jacket_arm, skin, S, cuff=cuff, thick=1.03, side=side)
    spec = dict(hs=1.0, belly=0.09, chest=1.05, shoulder=1.02, hip=1.0, skin="#e2a982", eye="#3a3020", hair_col="#4a3322", hair2="#8a6a48",
                head=spec_head(sx=0.108, sy=0.093, sz=0.136, nose=1.2, chin=1.1, jaw=1.15, cheek=1.1, brow=1.1, double_chin=0.2),
                face=dict(smile=0.05, brow_thick=1.4, eye_size=0.95, mouth_w=0.26),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=jacket_arm, cuff=cuff, shoe="sneaker", shoe_col=trainer, sole_col=sole, shoe_accent=mat("acc_b", "#2a4fa8", rough=0.5), yaw=-0.6)
    def head_fn(S, ho, hh):
        simple_hair(ho, hh, hair_b, front=0.3, back=-0.3)
        baseball_cap(ho, hh, cap_m, cap2, logo)
        moustache(ho, hh, hair_b, size=1.25, droop=0.8)
    spec["head_fn"] = head_fn
    root, S = build_person(name, spec, armed=True, gun="shotgun")
    fx, s = front_x(S, 1.3)
    # zip down the front, collar stand-up and a chest pocket
    box("zip", (fx + 0.005, 0, 1.18), (0.003, 0.004, 0.19), mat("zipper", "#c9ccd2", rough=0.3, metal=1.0), 0.001, parent=root)
    ring_band(S, 1.45, 1.51, 1.0, jacket_arm, root, "stand", grow=0.02)
    belt_y = 0.94
    finish(root, name)

def build_rocker():
    clear()
    vest = fabric("denim", "#4a6aa0", "#34507f", "#c8b070", 1.2)
    tee = fabric("plain", "#1a1a1e", "#1a1a1e", "#1a1a1e", 1.2)
    tee_arm = fabric("plain", "#1a1a1e", "#1a1a1e", "#1a1a1e", 0.33)
    jeans = fabric("denim", "#8aa0c4", "#5d7aa8", "#e8e0c8", 0.5)
    boots = fabric("leather", "#1a1410", "#0e0a08", "#1a1410", 0.3, rough=0.4)
    sole = mat("bootsole2", "#0f0c0a", rough=0.8)
    hair_m = fabric("hair", "#3a2418", "#7a5434", "#3a2418", 0.5)
    def legs(S, piv, side):
        return leg_loft("leg", piv, S, [jeans], bands=[(1.0, 0)], th=0.95)
    def torso(S, skin):
        return [jeans, tee], [(0.2, 0), (1.0, 1)], None
    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, tee_arm, skin, S, thick=0.98, side=side, short=True)
    spec = dict(hs=1.02, belly=0.0, chest=1.0, shoulder=1.0, hip=0.95, skin="#ecc19c", eye="#3b5a7a", hair_col="#3a2418", hair2="#7a5434",
                head=spec_head(sx=0.106, sy=0.088, sz=0.136, nose=1.1, chin=1.0, jaw=1.0, cheek=0.7, brow=1.0),
                face=dict(smile=0.15, eye_size=0.95, brow_tilt=0.4, mouth_w=0.27, brow_thick=1.1),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=tee_arm, shoe="boot", shoe_col=boots, sole_col=sole, yaw=-0.6)
    def head_fn(S, ho, hh):
        simple_hair(ho, hh, hair_m, front=0.34, back=-0.2, thick=0.02)
        mullet(ho, hh, hair_m)
        fringe(ho, hh, hair_m, n=7, z_top=0.5, z_end=0.3, seed=2, sweep=0.04)
        moustache(ho, hh, hair_m, size=1.1)
        sgn = 1
        blob("earring", (-0.045 * hh["sx"], -hh["sy"] * 1.02, -0.17 * hh["sz"]), (0.006, 0.004, 0.009), mat("hoop", "#d1a63a", rough=0.25, metal=1.0), 8, parent=ho)
    spec["head_fn"] = head_fn
    root, S = build_person("villager_m3", spec, armed=True, gun="shotgun")
    # sleeveless denim vest: open at the front (arc), with collar and band patches
    v_ctrl = [(S["tctrl"][4][0], 0, 1.40, 0.15, 0.245, 2.8), (0.0, 0, 1.2, 0.205, 0.235, 2.4), (0.0, 0, 1.0, 0.215, 0.23, 2.3), (0.0, 0, 0.92, 0.21, 0.225, 2.3)]
    loft("vest", v_ctrl, [vest], rings=16, segs=24, parent=root, arc=(0.1, 0.9), perim=1.3, cap_start=False, cap_end=False, seed=5)
    patch_cols = ["#c8322d", "#f2f0ea", "#d1a63a"]
    for k, (y, z) in enumerate(((-0.17, 1.2), (-0.12, 1.08), (-0.2, 1.02))):
        box("patch", (0.0, y, z), (0.04, 0.004, 0.04), mat("patch%d" % k, patch_cols[k], rough=0.8), 0.004, rot=(0, 0, 0.0), parent=root) if False else None
    for k in range(3):
        sy_ = -0.215
        box("patch", (0.0, sy_, 1.2 - k * 0.1), (0.045, 0.004, 0.04), mat("patch%d" % k, patch_cols[k], rough=0.8), 0.004, parent=root)
    belt_m = fabric("leather", "#1a1410", "#0e0a08", "#1a1410", 1.0, rough=0.4)
    ring_band(S, 0.915, 0.95, 1.04, belt_m, root, "belt")
    finish(root, "villager_m3")

def build_grandpa():
    clear()
    cardi = fabric("knit", "#7a5a38", "#4a341e", "#4a341e", 1.2, params=(1, 0, 0, 0))
    cardi_arm = fabric("knit", "#7a5a38", "#4a341e", "#4a341e", 0.33)
    shirt = fabric("plain", "#cfd6c8", "#b0b8a8", "#cfd6c8", 0.5)
    trou = fabric("cord", "#5a5448", "#403a30", "#5a5448", 0.5)
    boots = fabric("leather", "#3a2c20", "#241a10", "#3a2c20", 0.3, rough=0.5)
    sole = mat("bootsole3", "#1c1410", rough=0.8)
    hair_w = fabric("hair", "#e6e6ea", "#ffffff", "#c2c2c8", 0.5)
    def legs(S, piv, side):
        return leg_loft("leg", piv, S, [trou], bands=[(1.0, 0)], th=1.02)
    def torso(S, skin):
        return [trou, cardi], [(0.2, 0), (1.0, 1)], (lambda f, th, p: 1.0 + 0.04 * gauss(f, 0.235, 0.03))
    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, cardi_arm, skin, S, thick=1.0, side=side, cuff=cardi_arm)
    spec = dict(hs=0.97, belly=0.13, chest=1.08, shoulder=0.92, hip=1.1, stoop=0.06, skin="#e6b690", eye="#6b7f90", hair_col="#e6e6ea", hair2="#ffffff",
                head=spec_head(sx=0.108, sy=0.093, sz=0.136, nose=1.5, chin=0.9, jaw=1.1, cheek=1.3, brow=1.2, double_chin=0.55),
                face=dict(bags=1.2, brow_thick=1.5, brow_len=1.2, brow_tilt=-0.3, smile=0.3, mouth_w=0.27),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=cardi_arm, cuff=cardi_arm, shoe="boot", shoe_col=boots, sole_col=sole, yaw=-0.6)
    def head_fn(S, ho, hh):
        hair_cap(ho, hair_w, standard_hairline(front=1.6, back=-0.5, side=0.08, soft=0.12), thick=0.016, seed=3)
        moustache(ho, hh, hair_w, size=1.2, droop=0.6, z=-0.31)
        glasses(ho, hh, mat("rim_gold", "#b8a060", rough=0.3, metal=1.0), eye_z=0.15, r=0.034)
        # pipe: stem from the mouth corner with a bowl
        hit = hh["hit"]
        pts = [(hit(-0.03, -0.43 * hh["sz"]) + 0.004, -0.03, -0.43 * hh["sz"]), (hit(-0.05, -0.43 * hh["sz"]) + 0.04, -0.07, -0.47 * hh["sz"]), (hit(-0.05, -0.43 * hh["sz"]) + 0.075, -0.09, -0.5 * hh["sz"])]
        strand("pipestem", pts, 0.004, 0.006, mat("pipe_b", "#2a1a10", rough=0.4), parent=ho, segs=6, rings=8)
        blob("pipebowl", (pts[2][0] + 0.008, pts[2][1], pts[2][2] + 0.012), (0.014, 0.014, 0.022), mat("pipe_b", "#2a1a10", rough=0.4), 10, parent=ho)
    spec["head_fn"] = head_fn
    root, S = build_person("villager_old", spec, armed=False)
    # cardigan: open V front with the shirt and buttons, shawl collar
    ring_band(S, 1.46, 1.505, 1.0, shirt, root, "shirtring", grow=0.014)
    for sgn in (-1, 1):
        strand("cardilapel", [(0.07, sgn * 0.06, 1.46), (0.15, sgn * 0.09, 1.3), (0.2, sgn * 0.1, 1.15)], 0.01, 0.014, cardi, parent=root, segs=6, rings=10, flat=2.5, ref=(1, 0, 0))
    bm_ = mat("cardibutton", "#2a1a10", rough=0.5)
    for z in (1.12, 1.02, 0.92):
        fx, s_ = front_x(S, z)
        blob("button", (fx + 0.004, 0, z), (0.007, 0.012, 0.012), bm_, 8, parent=root)
    belt_m = fabric("leather", "#2a1a12", "#1a0e0a", "#2a1a12", 1.0, rough=0.5)
    ring_band(S, 0.915, 0.945, 1.04, belt_m, root, "belt")
    # walking stick in the front hand (ArmL pivot)
    armL = next((c for c in root.children if c.name == "ArmL"), None)
    if armL:
        strand("cane", [(0.055, 0.0, 0.05), (0.06, 0.0, -0.45), (0.06, 0.0, -0.84)], 0.014, 0.012, mat("cane_w", "#6a4a2a", rough=0.4), parent=armL, segs=7, rings=10)
        strand("cane_crook", [(0.055, 0.0, 0.05), (0.07, 0.0, 0.1), (0.115, 0.0, 0.12), (0.14, 0.0, 0.07)], 0.014, 0.014, mat("cane_w", "#6a4a2a", rough=0.4), parent=armL, segs=7, rings=10)
    finish(root, "villager_old")


# ================================================================== neighbour women

def skirt_loft(S, root, m, z_top, z_hem, flare, name="skirt", extra_r=0.0, arc=None, perim=1.5):
    t = section_at(S["tctrl"], z_top)
    b = S.get("belly", 0.0)
    ctrl = [(t[0], 0, z_top, t[3] + extra_r + 0.012, t[4] + extra_r + 0.012, 2.3, t[6], 0.0),
            (t[0] + 0.0, 0, (z_top + z_hem) / 2, t[3] + extra_r + 0.03 + flare * 0.3, t[4] + extra_r + 0.05 + flare * 0.5, 2.2, t[6] * 0.7, 0.0),
            (0.005, 0, z_hem, t[3] + extra_r + 0.04 + flare * 0.8, t[4] + extra_r + 0.07 + flare * 1.0, 2.1, t[6] * 0.4, 0.0)]
    return loft(name, ctrl, [m], rings=18, segs=28 if not arc else 14, parent=root, perim=perim, cap_start=False, cap_end=False, arc=arc, jitter=0.002, seed=6)

def build_babicka():
    clear()
    floral = fabric("floral", "#d98f9a", "#f4ece0", "#6a9a5a", 1.3, params=(0.06, 0, 0, 0))
    floral_arm = fabric("floral", "#d98f9a", "#f4ece0", "#6a9a5a", 0.33, params=(0.06, 0, 0, 0))
    apron_m = fabric("apron", "#efe6d2", "#d8c9a8", "#efe6d2", 1.0)
    stock = fabric("plain", "#b99878", "#b99878", "#b99878", 0.5)
    clog = fabric("leather", "#7a4a2a", "#5a3218", "#7a4a2a", 0.3, rough=0.5)
    sole = mat("clogsole", "#d9cdb0", rough=0.8)
    dots = fabric("dots", "#1f2f6a", "#f4efe4", "#f4efe4", 0.6, params=(0.042, 0.19, 0, 0))
    dots_t = fabric("dots", "#1f2f6a", "#f4efe4", "#f4efe4", 0.1, params=(0.042, 0.19, 0, 0))
    cuff = fabric("plain", "#efe6d2", "#efe6d2", "#efe6d2", 0.33)
    hair_g = fabric("hair", "#a8a8b0", "#e0e0e6", "#8a8a92", 0.5)
    def legs(S, piv, side):
        return leg_loft("leg", piv, S, [stock], bands=[(1.0, 0)], th=1.0)
    def torso(S, skin):
        return [floral], [(1.0, 0)], None
    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, floral_arm, skin, S, thick=0.95, side=side, cuff=cuff)
    spec = dict(hs=0.93, belly=0.1, chest=1.0, shoulder=0.88, hip=1.15, bust=0.035, stoop=0.03, skin="#efc3a3", eye="#5a4a30", hair_col="#a8a8b0", hair2="#e0e0e6", brow_col="#8a8a92",
                head=spec_head(sx=0.1, sy=0.092, sz=0.13, nose=0.9, chin=0.9, jaw=1.1, cheek=1.7, brow=0.7, double_chin=0.4, lip=1.3),
                face=dict(smile=0.7, teeth=False, eye_size=1.05, brow_thick=0.8, brow_tilt=0.3, mouth_w=0.27, rosy=mat("blushpink", "#f0907e", rough=0.8), lip_full=1.15),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=floral_arm, cuff=cuff, shoe="clog", shoe_col=clog, sole_col=sole, yaw=-0.6, lip="#c06a62")
    def head_fn(S, ho, hh):
        headscarf(ho, hh, dots, fabric("dots", "#1f2f6a", "#f4efe4", "#f4efe4", 0.3, params=(0.042, 0.19, 0, 0)))
        for sgn in (-1, 1):
            blob("earring", (-0.04 * hh["sx"], sgn * hh["sy"] * 1.0, -0.2 * hh["sz"]), (0.005, 0.004, 0.007), mat("pearl", "#f4efe4", rough=0.2), 8, parent=ho)
    spec["head_fn"] = head_fn
    root, S = build_person("villager_scarf", spec, armed=True, gun="shotgun")
    skirt_loft(S, root, floral, 0.96, 0.54, 0.06)
    # apron over the skirt: bib, body, pocket, strap and tie
    ap = []
    t = section_at(S["tctrl"], 1.2)
    apron_ctrl = [(t[0], 0, 1.22, t[3] + 0.016, t[4] * 0.55, 2.4, t[6], 0.0), (t[0], 0, 1.05, t[3] + 0.03, t[4] * 0.9, 2.4, t[6] + 0.012, 0.0),
                  (0.0, 0, 0.8, 0.33, 0.27, 2.3, 0.045, 0.0), (0.005, 0, 0.56, 0.37, 0.33, 2.2, 0.03, 0.0)]
    loft("apron", apron_ctrl, [apron_m], rings=20, segs=14, parent=root, arc=(-0.2, 0.2), perim=1.3, cap_start=False, cap_end=False, seed=7)
    fx, _s = front_x(S, 1.0)
    box("apronpocket", (0.31, 0, 0.7), (0.012, 0.09, 0.075), mat("apronpocket", "#d9ccb0", rough=0.9), 0.006, parent=root)
    for sgn in (-1, 1):
        strand("apronstrap", [(front_x(S, 1.2)[0], sgn * 0.07, 1.22), (-0.02, sgn * 0.19, 1.42), (-0.15, sgn * 0.1, 1.44)], 0.009, 0.009, apron_m, parent=root, segs=5, rings=10, flat=2.0, ref=(1, 0, 0))
    belt = fabric("plain", "#efe6d2", "#efe6d2", "#efe6d2", 1.0)
    # buttons on the dress bodice
    for z in (1.34, 1.27):
        fx, _s = front_x(S, z)
        blob("button", (fx + 0.004, 0, z), (0.006, 0.01, 0.01), mat("bodbutton", "#f4efe4", rough=0.5), 8, parent=root)
    finish(root, "villager_scarf")

def build_curlers_lady():
    clear()
    coat = fabric("apron", "#e98ab0", "#c25a88", "#e98ab0", 1.2)
    coat_arm = fabric("apron", "#e98ab0", "#c25a88", "#e98ab0", 0.33)
    cuff = fabric("plain", "#f4cfe0", "#f4cfe0", "#f4cfe0", 0.33)
    slipper = fabric("plain", "#c25a88", "#c25a88", "#c25a88", 0.3, rough=0.9)
    sole = mat("slipsole", "#7a2e50", rough=0.9)
    hair_m = fabric("hair", "#5a3220", "#a8704a", "#5a3220", 0.5)
    roll = mat("roller", "#4ab0e0", rough=0.5)
    def legs(S, piv, side):
        sk = skin_mat(S["skin"])
        return leg_loft("leg", piv, S, [sk], bands=[(1.0, 0)], th=0.9)
    def torso(S, skin):
        return [coat], [(1.0, 0)], None
    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, coat_arm, skin, S, thick=0.92, side=side, cuff=cuff)
    spec = dict(hs=0.97, belly=0.03, chest=1.0, shoulder=0.87, hip=1.1, bust=0.03, skin="#f0c4a4", eye="#3a6a5a", hair_col="#5a3220", hair2="#a8704a",
                head=spec_head(sx=0.1, sy=0.088, sz=0.133, nose=1.0, chin=0.9, jaw=0.95, cheek=1.0, brow=0.9, lip=1.4),
                face=dict(smile=0.35, lash=True, eye_size=1.1, brow_thick=0.7, brow_tilt=0.3, mouth_w=0.28, bags=0.4, lip_full=1.3, brow_z=0.31),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=coat_arm, cuff=cuff, shoe="clog", shoe_col=slipper, sole_col=sole, yaw=-0.6, lip="#c8242e")
    def head_fn(S, ho, hh):
        hair_cap(ho, hair_m, standard_hairline(front=0.3, back=-0.55), thick=0.02, seed=6)
        fringe(ho, hh, hair_m, n=7, z_top=0.5, z_end=0.3, seed=9)
        for sgn in (-1, 1):
            strand("hairside", [(0.0, sgn * hh["sy"] * 0.95, hh["sz"] * 0.3), (-0.02, sgn * hh["sy"] * 1.12, -hh["sz"] * 0.3), (-0.03, sgn * hh["sy"] * 1.0, -hh["sz"] * 0.9)], 0.03, 0.012, hair_m, parent=ho, segs=8, rings=10, flat=0.8, ref=(1, 0, 0))
        curlers(ho, hh, roll, count=9, seed=3)
        for sgn in (-1, 1):
            bpy.ops.mesh.primitive_torus_add(major_radius=0.014, minor_radius=0.0025, major_segments=14, minor_segments=6, location=(-0.04 * hh["sx"], sgn * (hh["sy"] * 1.02), -0.2 * hh["sz"]), rotation=(math.radians(90), 0, 0))
            t = bpy.context.active_object
            t.data.materials.append(mat("hoop2", "#d1a63a", rough=0.25, metal=1.0))
            t.parent = ho
    spec["head_fn"] = head_fn
    root, S = build_person("villager_f2", spec, armed=True, gun="shotgun")
    # quilted housecoat skirt, shawl collar, belt with a bow and a patch pocket
    skirt_loft(S, root, coat, 0.96, 0.5, 0.0, extra_r=0.0)
    ring_band(S, 0.915, 0.96, 1.03, fabric("plain", "#c25a88", "#c25a88", "#c25a88", 1.0), root, "sash")
    bx, _bs = front_x(S, 0.94)
    blob("bow", (bx + 0.03, 0, 0.94), (0.02, 0.05, 0.03), fabric("plain", "#c25a88", "#c25a88", "#c25a88", 0.3), 10, parent=root)
    for sgn in (-1, 1):
        strand("collar", [(front_x(S, 1.46)[0] - 0.02, sgn * 0.05, 1.5), (front_x(S, 1.3)[0] + 0.01, sgn * 0.09, 1.34), (front_x(S, 1.1)[0] + 0.006, sgn * 0.08, 1.12)], 0.012, 0.012, cuff, parent=root, segs=6, rings=10, flat=2.4, ref=(1, 0, 0))
    box("pocket", (front_x(S, 0.8)[0] + 0.01, -0.12, 0.78), (0.004, 0.06, 0.06), coat, 0.005, parent=root)
    finish(root, "villager_f2")

def build_eighties_girl():
    clear()
    jeans = fabric("denim", "#9ab4d4", "#6f8cba", "#f0ead8", 0.5)
    top = fabric("stripes", "#f4f1ea", "#1f3a7a", "#f4f1ea", 1.1, params=(0.045, 0, 0, 0))
    top_arm = fabric("stripes", "#f4f1ea", "#1f3a7a", "#f4f1ea", 0.3, params=(0.045, 0, 0, 0))
    warm = fabric("knit", "#ff6aa8", "#c23a78", "#c23a78", 0.34)
    hi = fabric("leather", "#f4f1ea", "#d6d2c4", "#f4f1ea", 0.3, rough=0.5)
    sole = mat("sole_pink", "#f06aa0", rough=0.7)
    hair_m = fabric("hair", "#a05a2a", "#e8a050", "#a05a2a", 0.5)
    band_m = fabric("plain", "#ff3a8a", "#ff3a8a", "#ff3a8a", 0.5)
    def legs(S, piv, side):
        return leg_loft("leg", piv, S, [jeans, warm], bands=[(0.52, 0), (1.0, 1)], th=0.9)
    def torso(S, skin):
        return [jeans, top], [(0.2, 0), (1.0, 1)], None
    def arm_fn(S, piv, skin, side):
        return arm_loft("arm", piv, top_arm, skin, S, thick=0.88, side=side, cuff=top_arm)
    spec = dict(hs=0.97, belly=0.0, chest=0.9, shoulder=0.86, hip=1.02, bust=0.025, skin="#f3c8a8", eye="#2f7a9a", hair_col="#a05a2a", hair2="#e8a050",
                head=spec_head(sx=0.1, sy=0.085, sz=0.132, nose=0.75, nose_up=1.0, chin=0.8, jaw=0.85, cheek=1.0, brow=0.7, lip=1.4),
                face=dict(smile=0.5, lash=True, eye_size=1.2, brow_thick=0.65, brow_tilt=0.5, mouth_w=0.27, lip_full=1.3, teeth=True, rosy=mat("blushpink2", "#f8a0a0", rough=0.8)),
                legs=legs, torso=torso, arm_fn=arm_fn, sleeve=top_arm, cuff=top_arm, shoe="sneaker", shoe_col=hi, sole_col=sole, shoe_accent=mat("acc_pink", "#ff3a8a", rough=0.5), yaw=-0.6, lip="#d0304a")
    def head_fn(S, ho, hh):
        hair_cap(ho, hair_m, standard_hairline(front=0.3, back=-0.45), thick=0.02, seed=7)
        fringe(ho, hh, hair_m, n=8, z_top=0.55, z_end=0.3, seed=12, sweep=0.02)
        ponytail(ho, hh, hair_m, drop=0.3, side=0.55, high=0.45, ring_m=band_m)
        # a wide headband over the crown, and big hoop earrings
        pts = [(0.012, 1.02 * hh["sy"] * math.sin(a), 1.0 * hh["sz"] * math.cos(a) * 0.9 + 0.12 * hh["sz"] - 0.1 * abs(math.sin(a)) * hh["sz"]) for a in [math.radians(x) for x in range(-90, 91, 15)]]
        strand("headband", pts, 0.012, 0.012, band_m, parent=ho, segs=8, rings=26, flat=0.6, ref=(1, 0, 0))
        for sgn in (-1, 1):
            bpy.ops.mesh.primitive_torus_add(major_radius=0.026, minor_radius=0.0028, major_segments=18, minor_segments=6, location=(-0.04 * hh["sx"], sgn * (hh["sy"] * 1.03), -0.28 * hh["sz"]), rotation=(math.radians(90), 0, 0))
            t = bpy.context.active_object
            t.data.materials.append(mat("hoop3", "#e8c04a", rough=0.25, metal=1.0))
            t.parent = ho
    spec["head_fn"] = head_fn
    root, S = build_person("villager_f3", spec, armed=True, gun="shotgun")
    belt_m = fabric("leather", "#c8322d", "#a02420", "#c8322d", 1.0, rough=0.4)
    ring_band(S, 0.915, 0.95, 1.04, belt_m, root, "belt")
    bx, _bs = front_x(S, 0.93)
    box("buckle", (bx + 0.03, 0, 0.93), (0.006, 0.022, 0.016), mat("buckle_b", "#d1a63a", rough=0.25, metal=1.0), 0.003, parent=root)
    finish(root, "villager_f3")

# ================================================================== alien invaders

def alien_mats(vein, base="#2b1f48", dark="#3e2c66", chitin="#171220", chitin_vein=None):
    skin = fabric("alien", base, vein, dark, 0.8)
    plate = fabric("plate", chitin, vein, "#5a4a7a", 0.8, metal=0.4, rough=0.45)
    bone = fabric("plain", "#cfc6e0", "#cfc6e0", "#cfc6e0", 0.3, rough=0.5)
    glow = mat("alien_glow_" + vein, vein, rough=0.2, em=3.5)
    return skin, plate, bone, glow

def claws(parent, base, d, spread, n=3, length=0.2, r=0.016, m=None, curl=0.4):
    dv = Vector(d).normalized()
    side = Vector((0, 1, 0))
    for k in range(n):
        off = side * (k - (n - 1) / 2) * spread
        b0 = Vector(base) + off
        pts = [tuple(b0), tuple(b0 + dv * length * 0.5 + Vector((0, 0, -0.01))), tuple(b0 + dv * length * 0.9 + Vector((0, 0, -curl * length * 0.4))), tuple(b0 + dv * length + Vector((0, 0, -curl * length * 0.9)))]
        strand("claw", pts, r, r * 0.12, m, parent=parent, segs=6, rings=9, ref=(0, 1, 0))

def build_runner():
    clear()
    skin, plate, bone, glow = alien_mats("#ff3df0")
    root = empty("Runner")
    # digitigrade legs (hip pivot at z = 0.74)
    for pname, y in (("LegL", -0.12), ("LegR", 0.12)):
        piv = empty(pname, (0, y, 0.74), root)
        loft("leg", [(0.0, 0, 0.02, 0.1, 0.09), (0.1, 0, -0.14, 0.095, 0.085), (0.2, 0, -0.3, 0.06, 0.06), (0.1, 0, -0.46, 0.048, 0.05), (-0.02, 0, -0.6, 0.034, 0.036), (-0.04, 0, -0.68, 0.03, 0.032)],
             [skin], rings=22, segs=14, parent=piv, perim=0.4, seed=2)
        loft("foot", [(-0.05, 0, -0.69, 0.03, 0.03), (0.08, 0, -0.71, 0.022, 0.034), (0.2, 0, -0.725, 0.016, 0.03), (0.3, 0, -0.73, 0.01, 0.022)], [skin], rings=10, segs=10, parent=piv, ref=(0, 0, 1), perim=0.2)
        claws(piv, (0.28, 0.0, -0.735), (1, 0, -0.05), 0.026, n=3, length=0.12, r=0.013, m=bone, curl=0.8)
        loft("heel", [(-0.04, 0, -0.62, 0.016, 0.014), (-0.1, 0, -0.66, 0.008, 0.01)], [bone], rings=6, segs=8, parent=piv, perim=0.1)
        blob("kneeplate", (0.2, 0, -0.3), (0.045, 0.05, 0.055), plate, 12, parent=piv) if False else None
    # torso: hunched, ribbed, tapering to the waist
    tctrl = [(-0.14, 0, 0.74, 0.09, 0.1, 2.2), (-0.07, 0, 0.92, 0.1, 0.12, 2.3), (0.02, 0, 1.1, 0.12, 0.155, 2.4), (0.14, 0, 1.28, 0.115, 0.17, 2.6), (0.22, 0, 1.38, 0.08, 0.12, 2.3)]
    loft("torso", tctrl, [skin], rings=26, segs=20, parent=root, perim=0.9, seed=5)
    # ribs as glowing chitin arcs and a dorsal spine ridge
    for k in range(5):
        z = 0.98 + k * 0.075
        t = section_at(tctrl, z)
        loft("rib", [(t[0] + t[6], 0, z - 0.0, t[3] + 0.006, t[4] + 0.004, 2.4, 0, 0), (t[0] + t[6], 0, z + 0.022, t[3] + 0.004, t[4] + 0.003, 2.4, 0, 0)], [plate], rings=3, segs=18, parent=root, arc=(-0.28, 0.28), cap_start=False, cap_end=False, perim=0.7)
    for k in range(7):
        z = 0.8 + k * 0.09
        t = section_at(tctrl, z)
        strand("spine", [(t[0] - t[3] * 0.9, 0, z), (t[0] - t[3] * 1.0 - 0.07, 0, z + 0.02), (t[0] - t[3] * 1.0 - 0.17 + 0.012 * k, 0, z + 0.07)], 0.02, 0.003, plate, parent=root, segs=6, rings=9, ref=(0, 1, 0))
    # tail
    strand("tail", [(-0.16, 0, 0.78), (-0.4, 0, 0.66), (-0.75, 0, 0.58), (-1.1, 0, 0.72), (-1.28, 0, 0.9)], 0.06, 0.006, skin, parent=root, segs=10, rings=26, ref=(0, 0, 1), flat=0.9)
    # neck and the elongated head with a swept-back crest, glowing eyes and a toothy jaw
    loft("neck", [(0.2, 0, 1.3, 0.055, 0.055), (0.3, 0, 1.42, 0.045, 0.045), (0.36, 0, 1.48, 0.05, 0.05)], [skin], rings=8, segs=12, parent=root, perim=0.3)
    loft("skull", [(0.32, 0, 1.5, 0.06, 0.05, 2.3), (0.4, 0, 1.54, 0.1, 0.075, 2.3), (0.52, 0, 1.53, 0.1, 0.082, 2.3), (0.66, 0, 1.48, 0.075, 0.06, 2.3), (0.8, 0, 1.43, 0.045, 0.04, 2.2), (0.88, 0, 1.41, 0.028, 0.026)],
         [skin], rings=22, segs=18, parent=root, ref=(0, 0, 1), perim=0.5, seed=8)
    loft("crest", [(0.38, 0, 1.6, 0.04, 0.05), (0.2, 0, 1.68, 0.035, 0.035), (0.02, 0, 1.66, 0.022, 0.02), (-0.14, 0, 1.58, 0.01, 0.01)], [plate], rings=14, segs=12, parent=root, ref=(0, 1, 0), perim=0.3)
    loft("jaw", [(0.5, 0, 1.4, 0.03, 0.055), (0.66, 0, 1.38, 0.028, 0.045), (0.82, 0, 1.37, 0.018, 0.026)], [skin], rings=10, segs=12, parent=root, ref=(0, 0, 1), perim=0.3)
    for k in range(6):
        for sgn in (-1, 1):
            x = 0.6 + k * 0.045
            cone = cyl("tooth", (x, sgn * (0.026 - k * 0.002), 1.395), 0.006, 0.026, bone, seg=5, parent=root, r2=0.0)
    for sgn in (-1, 1):
        blob("eye", (0.66, sgn * 0.058, 1.5), (0.065, 0.012, 0.016), glow, 12, rot=(0, 0.0, sgn * 0.35), parent=root)
    # arms: long, reaching, three-fingered claws
    for pname, y in (("ArmL", -0.19), ("ArmR", 0.19)):
        piv = empty(pname, (0.15, y, 1.3), root)
        loft("arm", [(0.0, 0, 0.0, 0.05, 0.05), (0.05, 0, -0.18, 0.04, 0.04), (0.2, 0, -0.34, 0.032, 0.032), (0.42, 0, -0.34, 0.03, 0.03), (0.54, 0, -0.32, 0.026, 0.028)], [skin], rings=20, segs=12, parent=piv, perim=0.25, seed=3)
        blob("shoulder", (0.0, 0, 0.0), (0.075, 0.07, 0.07), plate, 12, parent=piv)
        claws(piv, (0.54, 0.0, -0.32), (1, 0, -0.1), 0.034, n=3, length=0.2, r=0.02, m=bone, curl=0.6)
    # antennae-like sensor whips (the old runner had one)
    strand("whip", [(0.28, 0.05, 1.55), (0.12, 0.1, 1.8), (-0.02, 0.1, 1.95)], 0.008, 0.002, glow, parent=root, segs=5, rings=10)
    root.scale = (1.05, 1.05, 1.05)
    finish(root, "runner")

def build_heavy():
    clear()
    skin, plate, bone, glow = alien_mats("#35f2ff", base="#2a2144", dark="#403068", chitin="#14101c")
    root = empty("Heavy")
    for pname, y in (("LegL", -0.3), ("LegR", 0.3)):
        piv = empty(pname, (0, y, 0.95), root)
        loft("leg", [(0.0, 0, 0.05, 0.22, 0.2), (0.06, 0, -0.2, 0.2, 0.18), (0.1, 0, -0.45, 0.13, 0.13), (0.0, 0, -0.7, 0.11, 0.12), (0.02, 0, -0.88, 0.1, 0.11)], [skin], rings=20, segs=16, parent=piv, perim=0.8, seed=2)
        loft("shin", [(0.12, 0, -0.5, 0.09, 0.18, 3.0), (0.14, 0, -0.68, 0.06, 0.2, 3.0)], [plate], rings=6, segs=14, parent=piv, perim=0.8, arc=(-0.3, 0.3), cap_start=False, cap_end=False)
        loft("foot", [(-0.08, 0, -0.9, 0.06, 0.1), (0.14, 0, -0.9, 0.05, 0.14), (0.4, 0, -0.93, 0.035, 0.12), (0.52, 0, -0.945, 0.02, 0.07)], [plate], rings=12, segs=12, parent=piv, ref=(0, 0, 1), perim=0.5)
        claws(piv, (0.5, 0.0, -0.94), (1, 0, 0), 0.07, n=3, length=0.12, r=0.025, m=bone, curl=0.5)
        blob("kneeplate", (0.22, 0, -0.42), (0.07, 0.17, 0.16), plate, 12, parent=piv)
    # barrel torso with a hump, chest plates and a glowing core
    tctrl = [(-0.05, 0, 0.95, 0.3, 0.38, 2.4), (-0.02, 0, 1.25, 0.42, 0.5, 2.5), (0.0, 0, 1.6, 0.44, 0.56, 2.7), (-0.02, 0, 1.92, 0.33, 0.5, 2.7), (0.0, 0, 2.06, 0.2, 0.24, 2.4)]
    loft("torso", tctrl, [skin], rings=30, segs=26, parent=root, perim=2.5, seed=4)
    for k in range(4):
        z = 1.1 + k * 0.28
        t = section_at(tctrl, z)
        loft("plate", [(t[0], 0, z, t[3] + 0.03, t[4] + 0.03, 2.7, t[6], 0), (t[0], 0, z + 0.2, t[3] + 0.035, t[4] + 0.035, 2.7, t[6], 0)], [plate], rings=4, segs=18, parent=root, arc=(-0.2, 0.2), cap_start=False, cap_end=False, perim=1.8)
    blob("core", (0.43, -0.05, 1.5), (0.04, 0.12, 0.12), glow, 14, parent=root)
    loft("hump", [(-0.2, 0, 1.7, 0.2, 0.3), (-0.4, 0, 1.95, 0.18, 0.26), (-0.55, 0, 2.05, 0.1, 0.12)], [plate], rings=10, segs=16, parent=root, perim=1.2)
    for k in range(5):
        strand("spike", [(-0.35 - k * 0.05, (k - 2) * 0.08, 1.95 + k * 0.0), (-0.42 - k * 0.05, (k - 2) * 0.1, 2.15), (-0.5 - k * 0.04, (k - 2) * 0.12, 2.38 - abs(k - 2) * 0.05)], 0.035, 0.004, plate, parent=root, segs=6, rings=9, ref=(0, 1, 0))
    # small helmeted head with a visor slit
    loft("neck", [(0.1, 0, 2.0, 0.12, 0.14), (0.2, 0, 2.16, 0.1, 0.12)], [skin], rings=6, segs=14, parent=root, perim=0.7)
    loft("head", [(0.12, 0, 2.2, 0.16, 0.18, 2.6), (0.22, 0, 2.28, 0.22, 0.22, 2.6), (0.38, 0, 2.24, 0.15, 0.17, 2.5), (0.5, 0, 2.16, 0.07, 0.1, 2.4)], [plate], rings=14, segs=18, parent=root, ref=(0, 0, 1), perim=1.0)
    blob("visor", (0.46, 0, 2.22), (0.05, 0.14, 0.035), glow, 14, parent=root)
    # arms: left fist hangs, the near arm is the cannon (pivot 'Cannon' used by enemy.gd)
    armL = empty("ArmR", (0.0, 0.58, 1.78), root)
    loft("arm", [(0.0, 0, 0.0, 0.14, 0.14), (0.06, 0, -0.3, 0.12, 0.12), (0.1, 0, -0.62, 0.1, 0.1), (0.14, 0, -0.85, 0.12, 0.12)], [skin], rings=16, segs=14, parent=armL, perim=0.7)
    blob("shoulder", (0.0, 0, 0.0), (0.2, 0.2, 0.17), plate, 14, parent=armL)
    blob("fist", (0.14, 0, -0.95), (0.16, 0.14, 0.17), plate, 12, parent=armL)
    cn = empty("Cannon", (0.1, -0.55, 1.65), root)
    loft("c_arm", [(-0.05, 0, 0.1, 0.16, 0.16), (0.1, 0, 0.0, 0.2, 0.18), (0.3, 0, 0.0, 0.18, 0.16)], [skin], rings=10, segs=14, parent=cn, ref=(0, 0, 1), perim=0.9)
    blob("c_shoulder", (-0.1, 0, 0.25), (0.22, 0.2, 0.2), plate, 14, parent=cn)
    cyl("c_barrel", (0.7, 0, 0.0), 0.12, 0.8, plate, axis="x", seg=16, parent=cn)
    cyl("c_ring", (0.55, 0, 0.0), 0.15, 0.06, skin, axis="x", seg=16, parent=cn)
    cyl("c_ring", (0.85, 0, 0.0), 0.15, 0.06, skin, axis="x", seg=16, parent=cn)
    cyl("c_tip", (1.12, 0, 0.0), 0.15, 0.1, glow, axis="x", seg=16, parent=cn)
    finish(root, "heavy")

def build_drone():
    clear()
    skin, plate, bone, glow = alien_mats("#ffc93c", base="#2a2144", dark="#403068", chitin="#14101c")
    root = empty("Drone")
    loft("body", [(0, 0, -0.2, 0.05, 0.05), (0.0, 0, -0.12, 0.34, 0.34, 2.2), (0.0, 0, 0.0, 0.5, 0.5, 2.1), (0.0, 0, 0.12, 0.38, 0.38, 2.2), (0, 0, 0.2, 0.18, 0.18)], [skin], rings=22, segs=26, parent=root, ref=(1, 0, 0), perim=2.0, seed=2, cap_start=True, cap_end=True)
    loft("rim", [(0, 0, 0.0, 0.52, 0.52, 2.0), (0, 0, 0.03, 0.52, 0.52, 2.0)], [plate], rings=3, segs=30, parent=root, perim=2.0, cap_start=False, cap_end=False)
    blob("eye", (0.4, 0, 0.0), (0.12, 0.2, 0.2), glow, 16, parent=root)
    blob("pupil", (0.5, 0, 0.0), (0.05, 0.07, 0.12), mat("pupil_d", "#120a0a", rough=0.2), 10, parent=root)
    blob("dome", (0.0, 0, 0.2), (0.22, 0.22, 0.14), plate, 14, parent=root)
    sp = empty("Spin", (0, 0, 0.34), root)
    cyl("hub", (0, 0, 0.0), 0.05, 0.05, plate, seg=10, parent=sp)
    for k in range(3):
        a = k * 2.094
        strand("blade", [(0, 0, 0), (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.0), (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.0)], 0.03, 0.012, plate, parent=sp, segs=6, rings=8, flat=0.25, ref=(0, 0, 1))
    cyl("mast", (0, 0, 0.27), 0.03, 0.14, plate, seg=8, parent=root)
    # dangling feelers and two thrusters
    for k in range(5):
        a = k * 1.2566 + 0.3
        strand("tendril", [(math.cos(a) * 0.2, math.sin(a) * 0.2, -0.16), (math.cos(a) * 0.3, math.sin(a) * 0.3, -0.34), (math.cos(a) * 0.28 + 0.04, math.sin(a) * 0.28, -0.5)], 0.028, 0.006, skin, parent=root, segs=6, rings=10)
    for sgn in (-1, 1):
        cyl("thruster", (-0.1, sgn * 0.32, -0.2), 0.065, 0.12, plate, seg=10, parent=root, r2=0.045)
        blob("thrust", (-0.1, sgn * 0.32, -0.28), (0.04, 0.04, 0.035), glow, 8, parent=root)
    root.scale = (1.0, 1.0, 1.0)
    finish(root, "drone")

BUILDERS = {"hero": build_hero, "milan": build_milan, "villager_cap": build_shellsuit_man, "villager_m3": build_rocker, "villager_old": build_grandpa,
            "villager_scarf": build_babicka, "villager_f2": build_curlers_lady, "villager_f3": build_eighties_girl,
            "runner": build_runner, "heavy": build_heavy, "drone": build_drone}
if __name__ == "__main__":
    for key, fn in BUILDERS.items():
        if not ONLY or key in ONLY:
            fn()
    print("CHARACTERS DONE")
