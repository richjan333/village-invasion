# Generic human builder (Kaja's method): unioned torso/shoulders/neck, legs unioned with footwear, sculpted head with painted face texture,
# hair/hat hooks, optional bent shouldered gun arm. Characters are plain dicts (see tools/people_cast.py).
import bpy, bmesh, math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charlib as L
from charlib import mat, fabric, loft, blob, box, strand, cyl, empty, clear, join, smoothstep, gauss, union_remesh, cyl_uv, Surface
import make_characters as mc
from mathutils import Vector, Matrix

IRON_ = mat("iron", "#3b3f4a", rough=0.4, metal=0.8)
BRASS_ = mat("brass", "#d1a63a", rough=0.25, metal=1.0)
WOOD_ = mat("gunwood", "#7a4a2a", rough=0.5)

# ------------------------------------------------------------------ footwear
SHOES = {
    # kind: (upper ctrl, sole ctrl, toe blob, material split)
    "sneaker": dict(
        upper=[(-0.135, 0, -0.745, 0.098, 0.05, 2.4), (-0.075, 0, -0.735, 0.105, 0.068, 2.5), (0.0, 0, -0.75, 0.085, 0.074, 2.6), (0.1, 0, -0.775, 0.058, 0.07, 2.7),
               (0.2, 0, -0.795, 0.043, 0.066, 2.7), (0.285, 0, -0.806, 0.033, 0.052, 2.5), (0.335, 0, -0.812, 0.021, 0.032, 2.3)],
        sole=[(-0.15, 0, -0.826, 0.017, 0.058, 2.6), (-0.02, 0, -0.826, 0.017, 0.08, 3.2), (0.13, 0, -0.826, 0.017, 0.082, 3.2), (0.25, 0, -0.826, 0.017, 0.072, 3.0), (0.352, 0, -0.826, 0.017, 0.04, 2.4)],
        toe=((0.24, 0, -0.797), (0.115, 0.066, 0.042)), cut=-0.69, laces=True),
    "boot": dict(   # work boot: tall shaft, chunky sole, rounded toe
        upper=[(-0.135, 0, -0.69, 0.16, 0.058, 2.4), (-0.08, 0, -0.68, 0.16, 0.07, 2.5), (0.0, 0, -0.71, 0.12, 0.076, 2.6), (0.1, 0, -0.77, 0.062, 0.07, 2.7),
               (0.2, 0, -0.795, 0.043, 0.068, 2.7), (0.29, 0, -0.805, 0.034, 0.054, 2.5), (0.34, 0, -0.812, 0.022, 0.034, 2.3)],
        sole=[(-0.15, 0, -0.822, 0.02, 0.054, 2.6), (-0.02, 0, -0.822, 0.02, 0.074, 3.0), (0.13, 0, -0.822, 0.02, 0.077, 3.0), (0.26, 0, -0.822, 0.02, 0.069, 2.8), (0.36, 0, -0.822, 0.02, 0.039, 2.4)],
        toe=((0.25, 0, -0.795), (0.115, 0.066, 0.042)), cut=-0.6, laces=True),
    "clog": dict(   # open wooden-soled clog / house shoe
        upper=[(-0.13, 0, -0.775, 0.045, 0.05, 2.4), (-0.06, 0, -0.77, 0.055, 0.058, 2.5), (0.04, 0, -0.775, 0.05, 0.066, 2.6), (0.14, 0, -0.79, 0.04, 0.066, 2.7),
               (0.24, 0, -0.803, 0.032, 0.056, 2.5), (0.31, 0, -0.81, 0.022, 0.036, 2.3)],
        sole=[(-0.14, 0, -0.822, 0.02, 0.05, 2.6), (0.0, 0, -0.822, 0.02, 0.07, 3.0), (0.16, 0, -0.822, 0.02, 0.074, 3.2), (0.28, 0, -0.822, 0.02, 0.062, 3.0), (0.34, 0, -0.822, 0.02, 0.036, 2.4)],
        toe=((0.23, 0, -0.8), (0.1, 0.06, 0.035)), cut=-0.735, laces=False),
}

def leg_union(piv, side, S, P, leg_ctrl, mats, mat_fn, shoe_kind, uv_perim=0.55, decimate=0.2):
    cfg = SHOES[shoe_kind]
    k = P.get("shoe_k", 1.0)
    big = lambda ct: [(c[0], c[1], c[2], c[3] * k, c[4] * k) + tuple(c[5:]) for c in ct]
    leg = loft("leg", leg_ctrl, [mats[0]], rings=26, segs=20, parent=piv, perim=uv_perim, jitter=0.0015, seed=7)
    upper = loft("upper", big(cfg["upper"]), [mats[2]], rings=28, segs=24, ref=(0, 0, 1), perim=0.4, parent=piv)
    sole = loft("sole", big(cfg["sole"]), [mats[1]], rings=22, segs=22, ref=(0, 0, 1), perim=0.4, parent=piv)
    tb = cfg["toe"][1]
    toe = blob("toe", cfg["toe"][0], (tb[0] * k, tb[1] * k, tb[2] * k), mats[2], 16, parent=piv)
    cut = cfg["cut"]
    parts = [leg, upper, sole, toe]
    cr = P.get("cuff_ring")           # rolled jeans cuff: (z_bottom, z_top, extra_radius, thickness_multiplier)
    if cr:
        th = P.get("leg_th", 1.0)
        for_r = lambda z: (0.062 * th + cr[2], 0.059 * th + cr[2])
        parts.append(loft("cuffring", [(-0.004, 0, cr[0], *for_r(cr[0])), (-0.004, 0, (cr[0] + cr[1]) / 2, for_r(0)[0] + 0.006, for_r(0)[1] + 0.006), (-0.004, 0, cr[1], *for_r(cr[1]))],
                          [mats[0]], rings=8, segs=24, parent=piv, perim=0.55))
    def mfn(c, n):
        if cr and cr[0] - 0.012 <= c.z <= cr[1] + 0.012 and len(mats) > 4:
            return 4
        if c.z > cut:
            return 0
        if c.z < -0.8:
            return 1
        if c.x > 0.22 and c.z < -0.765:
            return 3 if len(mats) > 3 else 2
        return 2
    shoe = union_remesh(parts, "Leg", voxel=0.0042, smooth_iter=4, parent=piv, mats=mats, mat_fn=mfn, decimate=decimate,
                        uv_fn=cyl_uv(lambda z: (0.0, 0.0), uv_perim), cuts_z=(-0.8, cut) + ((cr[0] - 0.012, cr[1] + 0.012) if cr else ()))
    ss = Surface(shoe)
    if cfg.get("laces") and P.get("laces", True):
        white = mat("lace_w", "#f4f1ea", rough=0.8)
        for k in range(5):
            x = 0.085 + k * 0.03
            pts = []
            for yy in (-0.055, -0.028, 0.0, 0.028, 0.055):
                h, n_ = ss.hit((x, yy, -0.55), (0, 0, -1))
                if h is None:
                    break
                pts.append(tuple(h + n_ * 0.004))
            if len(pts) == 5:
                strand("lace", pts, 0.0032, 0.0032, white, parent=piv, segs=5, rings=14)
        tp, tn = ss.hit((0.06, 0.0, -0.55), (0, 0, -1))
        if tp is not None:
            box("tongue", tuple(tp + tn * 0.01 + Vector((-0.012, 0, 0.012))), (0.03, 0.032, 0.007), mats[2], 0.004, rot=(0, -0.6, 0), parent=piv)
    return shoe

# ------------------------------------------------------------------ guns
def shotgun_arm(gp, sleeve, cuff, skin, thick=1.0):
    """Neighbour's break-action gun with a bent shouldering arm. Meshes named 'stock' and 'barrel' are re-scaled / hinged by npc.gd."""
    ctrl = [(0.0, 0, 0.0, 0.075, 0.075), (0.05, 0, -0.14, 0.066, 0.066), (0.14, 0, -0.245, 0.055, 0.053), (0.3, 0, -0.2, 0.045, 0.043), (0.44, 0, -0.1, 0.036, 0.036)]
    mc.arm_loft("arm", gp, sleeve, skin, {}, path=ctrl, ref=(0, 1, 0), cuff=cuff, hand_dir=(0.45, 0.0, 0.35), side=1, thick=thick)
    shotgun_gun(gp)

def shotgun_gun(gp):
    loft("stock", [(-0.2, 0, 0.0, 0.052, 0.03), (-0.05, 0, -0.016, 0.056, 0.032), (0.1, 0, -0.01, 0.044, 0.028), (0.22, 0, 0.012, 0.032, 0.024)], [WOOD_],
         rings=14, segs=12, parent=gp, loc=(0.45, 0, -0.05), ref=(0, 0, 1), perim=0.3)
    box("lock", (0.62, 0, 0.01), (0.06, 0.045, 0.034), BRASS_, 0.005, parent=gp)
    box("guard", (0.52, 0, -0.08), (0.05, 0.034, 0.008), IRON_, 0.003, parent=gp)
    cyl("barrel", (0.95, 0, 0.03), 0.032, 0.7, IRON_, axis="x", seg=12, parent=gp)
    box("sight", (1.28, 0, 0.07), (0.012, 0.01, 0.014), BRASS_, 0.002, parent=gp)
    cyl("band", (0.92, 0, 0.03), 0.04, 0.025, BRASS_, axis="x", seg=10, parent=gp)

# ------------------------------------------------------------------ arms: sleeve + shoulder ball in ONE mesh
DEFAULT_ARM = [(0.0, 0, 0.0), (0.0, 0, -0.14), (0.02, 0, -0.30), (0.04, 0, -0.43), (0.055, 0, -0.54), (0.06, 0, -0.575)]

def arm_union(piv, P, skin, sd=1, path=None, hand_dir=None, short=False, thick=1.0, name="arm", hand_scale=None, curl=0.5):
    t = thick
    sleeve = P["sleeve"]
    cuff = P.get("cuff")
    if path is None:
        rad = [(0.075 * t, 0.075 * t), (0.07 * t, 0.07 * t), (0.058 * t, 0.056 * t), (0.05 * t, 0.048 * t), (0.04 * t, 0.038 * t), (0.036 * t, 0.034 * t)]
        path = [(p[0], p[1], p[2], r[0], r[1]) for p, r in zip(DEFAULT_ARM, rad)]
        hand_dir = (0.05, 0.0, -1.0)
    n = len(path)
    objs = mc.arm_loft(name, piv, sleeve, skin, {}, path=path, ref=(1, 0, 0) if path is None or abs(path[-1][2]) > abs(path[-1][0]) else (0, 1, 0),
                       cuff=cuff, hand_dir=hand_dir, side=sd, thick=t, hand_scale=hand_scale, curl=curl)
    arm, hand = objs[0], objs[1:]
    # the arm loft built for ref/vertical arms uses default frames; regenerate the sleeve part cleanly below
    bpy.data.objects.remove(arm, do_unlink=True)
    ref = (1, 0, 0) if abs(path[-1][2]) > abs(path[-1][0]) else (0, 1, 0)
    limb = loft(name + "_limb", path, [sleeve], rings=24, segs=18, parent=piv, ref=ref, perim=2 * math.pi * 0.052 * t, jitter=0.001, seed=3)
    r = 0.075 * t * P.get("ball_k", 1.1)
    ball = blob("ball", (0.0, 0.0, 0.0), (r, r * 0.97, r * 0.97), sleeve, 18, parent=piv)
    pts = [Vector(p[:3]) for p in L.sample_ctrl([list(p) for p in path], 60)]
    mats = [sleeve, skin, cuff or sleeve]
    sleeve_to = 0.4 if short else 0.9
    def mfn(c, n_):
        i = min(range(60), key=lambda k: (pts[k] - c).length_squared)
        f = i / 59.0
        if f < sleeve_to:
            return 0
        if not short and f < 0.97 and cuff is not None:
            return 2
        return 1
    def ufn(co, n_):
        return (math.atan2(co.y, co.x) / (2 * math.pi) * 0.33 % 1.0 * 1.0, co.length)
    return union_remesh([limb, ball], name, voxel=0.0045, smooth_iter=4, parent=piv, mats=mats, mat_fn=mfn, decimate=0.25, uv_fn=ufn)

# ------------------------------------------------------------------ squash: make a character chunkier by baking a height factor
def squash_z(root, f):
    """Scale the whole character's height by f *in the vertex data* (not via a node scale, which would shear rotating limbs).
    Arm and gun pivots keep their own geometry unscaled (they rotate while aiming); only their pivot positions move."""
    skip_children = {"ArmB", "ArmL", "ArmR", "GunPivot"}
    def walk(o, frozen):
        o.location.z *= f if not frozen else 1.0
        if o.type == "MESH" and not frozen and not any(abs(a) > 1e-6 for a in o.rotation_euler) and o.rotation_mode != "QUATERNION":
            o.data.transform(Matrix.Diagonal((1.0, 1.0, f, 1.0)))
        for c in o.children:
            walk(c, frozen or o.name in skip_children)
    for c in root.children:
        walk(c, False)

# ------------------------------------------------------------------ the builder
def build_human(name, P, export=False):
    clear()
    root = empty(name)
    S = dict(belly=P.get("belly", 0.0), hip=P.get("hip", 1.0), chest=P.get("chest", 1.0), shoulder=P.get("shoulder", 1.0))
    b, tw, sw, hp = S["belly"], S["chest"], S["shoulder"], S["hip"]
    st = P.get("stoop", 0.0)
    bu = P.get("bust", 0.0)
    R0 = 0.214 + b * 0.4
    Y0 = 0.222 * hp
    tctrl = [[0.0, 0, 0.74, 0.15, 0.17 * hp, 2.3, 0, 0], [0.0, 0, 0.80, R0 - 0.02, Y0 - 0.02, 2.2, b * 0.5, 0], [0.0, 0, 0.88, R0, Y0, 2.15, b * 0.5, 0],
             [0.0, 0, 0.94, R0 + 0.004, Y0 + 0.002, 2.2, b * 0.52, 0], [0.005, 0, 1.08, 0.2 + b * 0.5, 0.215 * tw, 2.4, b * 0.55 + bu * 0.5, 0],
             [0.0, 0, 1.22, 0.185 + b * 0.25 + bu * 0.5, 0.235 * tw, 2.5, b * 0.28 + bu, 0], [-0.006, 0, 1.36, 0.145, 0.235 * sw, 3.0, 0, 0], [0.0, 0, 1.44, 0.08, 0.1, 2.2, 0, 0]]
    for c in tctrl:
        c[0] += st * ((c[2] - 0.74) / 0.7) ** 2
    tctrl = [tuple(c) for c in tctrl]
    skin_hex = P["skin"]
    mats = P["mats"]            # [lower, upper, rib/hem, (extra)]
    shr = 0.075 * P.get("arm", {}).get("thick", 1.0) * 1.2
    parts = [loft("torso", tctrl, [mats[1]], rings=40, segs=44)]
    if "union_parts" in P:
        parts += P["union_parts"](tctrl, mats)
    sh_y = 0.245 * sw
    parts.append(blob("trap", (-0.01 + st * 0.9, 0, 1.43), (0.1, 0.17 * sw, 0.06), mats[1], 20))
    parts.append(loft("neck", [(st * 0.9, 0, 1.40, 0.075 + b * 0.08, 0.073 + b * 0.07), (0.006 + st * 0.9, 0, 1.49, 0.07 + b * 0.04, 0.066 + b * 0.04), (0.02 + st, 0, 1.55, 0.06, 0.057)], [mats[1]], rings=10, segs=22))
    h0, h1 = P.get("hem", (0.985, 1.025))
    nk = P.get("neck_z", 1.455)
    def mat_fn(c, n):
        if "mat_fn" in P:
            r = P["mat_fn"](c, n)
            if r is not None:
                return r
        if c.z < h0:
            return 0
        if c.z < h1:
            return 2 if P.get("hem_rib", True) else 1
        if c.z > nk and P.get("neck_rib", True):
            return 2
        return 1
    body = union_remesh(parts, "Body", voxel=0.0065, smooth_iter=5, parent=root, mats=mats, uv_fn=cyl_uv(lambda z: (0.0, 0.0), P.get("perim", 1.25)),
                        mat_fn=mat_fn, decimate=0.1, cuts_z=(h0, h1, nk), cuts=P.get("cuts", ()))
    surf = Surface(body)
    # legs
    for pname, y in (("LegL", -0.105 * hp), ("LegR", 0.105 * hp)):
        piv = empty(pname, (0, y, 0.84), root)
        P["leg_fn"](piv, 1 if y > 0 else -1, S, P)
    # skin + face
    texkw = {k: P["head"][k] for k in ("eye_gap", "eye_z", "mouth_z", "mouth_w", "smile", "brow_arch", "brow_w", "bags") if k in P["head"]}
    texkw.update(P.get("tex", {}))
    skin_img = L.face_texture(P.get("face_name", name + "_face"), skin_hex, P.get("lip", "#b8505a"), P.get("brow", "#2b1a12"), **texkw)
    skin_face = L.textured_skin_material(name + "_face_m", skin_img)
    skin = mc.skin_mat(skin_hex)
    ctx = dict(root=root, body=body, surf=surf, S=S, P=P, skin=skin, tctrl=tctrl, sh_y=sh_y)
    # arms
    arm_kw = P.get("arm", {})
    t_ = arm_kw.get("thick", 1.0)
    sh_ = arm_kw.get("short", False)
    armb = empty("ArmB", (st * 0.9, sh_y, 1.375), root)
    hsc = arm_kw.get("hand_scale")
    arm_union(armb, P, skin, 1, thick=t_, short=sh_, hand_scale=hsc, curl=arm_kw.get("curl", 0.5))
    if P.get("armed"):
        gp = empty("GunPivot", (0.05 + st * 0.9, -sh_y - 0.03, 1.375), root)
        gun_ctrl = P.get("gun_path") or [(0.0, 0, 0.0, 0.075 * t_, 0.075 * t_), (0.05, 0, -0.14, 0.066 * t_, 0.066 * t_), (0.14, 0, -0.245, 0.055 * t_, 0.053 * t_), (0.3, 0, -0.2, 0.045 * t_, 0.043 * t_), (0.44, 0, -0.1, 0.036 * t_, 0.036 * t_)]
        arm_union(gp, P, skin, 1, path=gun_ctrl, hand_dir=(0.45, 0.0, 0.35), short=sh_, thick=t_, name="garm", hand_scale=hsc, curl=arm_kw.get("curl", 0.5))
        (P.get("gun_fn") or (lambda g: shotgun_gun(g)))(gp)
    else:
        for pname, yy, sd in (("ArmL", -sh_y, -1), ("ArmR", sh_y, 1)):
            a_ = empty(pname, (st * 0.9, yy, 1.375), root)
            arm_union(a_, P, skin, sd, thick=t_, short=sh_, hand_scale=hsc, curl=arm_kw.get("curl", 0.5))
    # head
    hs = P["head"]
    hz = 1.43 + hs["sz"] + 0.02 + P.get("head_lift", 0.0)
    hx = 0.035 + b * 0.05 + st * 1.1
    hkw = dict(hs)
    sx_, sy_, sz_ = hkw.pop("sx"), hkw.pop("sy"), hkw.pop("sz")
    ho, hh = L.head2("Head", (hx, 0.0, hz), sx_, sy_, sz_, skin_face, None, None, None, parent=root, textured=True, yaw=P.get("yaw", -0.6), seed=sum(map(ord, name)), **hkw)
    L.eyes2(ho, hh, mat("iris_" + P.get("eye", "#4a3020"), P.get("eye", "#4a3020"), rough=0.2), size=P.get("eye_size", 1.0))
    ctx.update(ho=ho, hh=hh)
    if "extras" in P:
        P["extras"](ctx)
    if P.get("squash"):
        squash_z(root, P["squash"])
    return root, ctx

