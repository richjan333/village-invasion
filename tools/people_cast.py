# The cast: one function per character returning (root, ctx). Built with tools/people.py (see build_human).
import bpy, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charlib as L
from charlib import mat, fabric, loft, blob, box, strand, cyl, smoothstep, gauss
import make_characters as mc
import people as pp
from people import build_human, leg_union
from mathutils import Vector

def trouser_ctrl(th=1.0, hem=0.058, taper=0.0):
    return [(0.0, 0, 0.07, 0.14 * th, 0.13 * th), (0.004, 0, -0.14, 0.127 * th, 0.119 * th), (0.012, 0, -0.30, 0.108 * th, 0.102 * th), (0.02, 0, -0.44, 0.092 * th, 0.087 * th),
            (0.0, 0, -0.58, (0.082 - taper) * th, (0.077 - taper) * th), (-0.004, 0, -0.67, (0.066 - taper) * th, (0.062 - taper) * th), (-0.002, 0, -0.76, hem, hem - 0.003)]

# ================================================================== MILAN
def milan():
    coat = fabric("tweed", "#6a4a2c", "#8a6a44", "#3a2818", 1.2)
    coat_arm = fabric("tweed", "#6a4a2c", "#8a6a44", "#3a2818", 0.33)
    shirt = fabric("plain", "#d9d2bd", "#b9b29c", "#d9d2bd", 0.5)
    trou = fabric("tweed", "#3d3a34", "#58544a", "#2a2824", 0.55)
    boot = fabric("leather", "#3a2418", "#241408", "#3a2418", 0.3, rough=0.5)
    sole = mat("bootsole", "#1c1410", rough=0.8)
    hair_g = fabric("hair", "#d8d8de", "#ffffff", "#b4b4bc", 0.5)
    beret_m = fabric("tweed", "#2f4036", "#40554a", "#202e26", 0.5)
    brace = mat("braces", "#a8372e", rough=0.7)
    def mat_fn(c, n):
        if c.z < 0.9:
            return 0
        if abs(c.y) < 0.07 and c.x > 0.05 and 0.97 < c.z < 1.43 and n.x > 0.2:
            return 3                       # shirt visible between the open coat fronts
        return 1
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, trouser_ctrl(0.98, 0.06), [trou, sole, boot, boot], None, "boot")
    def extras(ctx):
        ho, hh, root, surf, tctrl = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"], ctx["tctrl"]
        # grey hair at the sides and nape under the beret, bushy moustache, sideburns
        mc.hair_cap(ho, hair_g, mc.standard_hairline(front=0.5, back=-0.55, side=0.0), thick=0.014, seed=8)
        for sgn in (-1, 1):
            strand("sidehair", [(-0.02, sgn * hh["sy"] * 0.98, hh["sz"] * 0.35), (-0.045, sgn * hh["sy"] * 1.08, hh["sz"] * 0.05), (-0.06, sgn * hh["sy"] * 1.1, -hh["sz"] * 0.4)], 0.03, 0.012, hair_g, parent=ho, segs=8, rings=10, flat=0.8, ref=(1, 0, 0))
        mc.moustache(ho, hh, hair_g, size=1.5, droop=1.4, z=-0.3, curl=-1.0)
        mc.beret(ho, hh, beret_m, mat("beret_band", "#171f1a", rough=0.8), tilt=0.1)
        # open coat skirt (shell around the thighs, open at the front), lapels, collar
        a = mc.section_at(tctrl, 0.9)
        ctrl = [(a[0], 0, 0.93, a[3] + 0.012, a[4] + 0.012, 2.3, a[6], 0), (a[0], 0, 0.78, a[3] + 0.05, a[4] + 0.06, 2.2, a[6] * 0.6, 0), (0.01, 0, 0.58, a[3] + 0.08, a[4] + 0.09, 2.1, a[6] * 0.2, 0)]
        loft("coatskirt", ctrl, [coat], rings=14, segs=30, parent=root, arc=(0.1, 0.9), perim=1.5, cap_start=False, cap_end=False, jitter=0.002, seed=4)
        for sgn in (-1, 1):
            p1, n1 = surf.hit((0.5, sgn * 0.08, 1.4), (-1, 0, 0))
            p2, n2 = surf.hit((0.5, sgn * 0.075, 1.15), (-1, 0, 0))
            p3, n3 = surf.hit((0.5, sgn * 0.07, 0.95), (-1, 0, 0))
            if p1 is not None and p2 is not None and p3 is not None:
                strand("lapel", [tuple(p1 + n1 * 0.006), tuple(p2 + n2 * 0.007), tuple(p3 + n3 * 0.006)], 0.014, 0.011, coat, parent=root, segs=6, rings=12, flat=2.6, ref=(1, 0, 0))
                strand("brace", [tuple(p1 + n1 * 0.004 + Vector((0, -sgn * 0.045, 0))), tuple(p2 + n2 * 0.004 + Vector((0, -sgn * 0.05, 0))), tuple(p3 + n3 * 0.004 + Vector((0, -sgn * 0.05, 0)))], 0.012, 0.012, brace, parent=root, segs=6, rings=12, flat=0.35, ref=(1, 0, 0))
        belt = fabric("leather", "#2a1a12", "#1a0e0a", "#2a1a12", 1.0, rough=0.5)
        b0, b1 = mc.section_at(tctrl, 0.92), mc.section_at(tctrl, 0.95)
        loft("belt", [(b0[0], 0, 0.92, b0[3] + 0.011, b0[4] + 0.011, b0[5], b0[6], 0), (b1[0], 0, 0.95, b1[3] + 0.011, b1[4] + 0.011, b1[5], b1[6], 0)], [belt], rings=4, segs=44, parent=root, perim=1.2)
        mc.ring_band if False else None
        ph, nh = surf.hit((0.5, 0.0, 0.935), (-1, 0, 0))
        if ph is not None:
            box("buckle", tuple(ph + nh * 0.014), (0.006, 0.02, 0.016), pp.BRASS_, 0.003, parent=root)
    P = dict(belly=0.07, chest=0.95, shoulder=0.92, hip=1.0, stoop=0.05, skin="#e3b48f", eye="#5f7586", mats=[trou, coat, coat_arm, shirt],
             hem=(0.9, 0.905), hem_rib=False, neck_rib=False, mat_fn=mat_fn, sleeve=coat_arm, cuff=shirt, armed=False, leg_fn=legs, extras=extras,
             arm={"thick": 0.95}, lip="#b87468", brow="#d6d6dc",
             tex=dict(bags=1.0, brow_thick=2.0, brow_w=1.3, brow_arch=-0.2, blush_amt=0.2, stubble=0.35, smile=0.1, mouth_w=0.26),
             head=dict(sx=0.108, sy=0.088, sz=0.136, nose=1.7, nose_hook=0.8, chin=1.25, jaw=0.85, cheek=0.55, brow=1.6, forehead=1.1, bags=1.0, mouth_w=0.26, smile=0.1))
    return build_human("milan", P)

def section(ctx, z):
    return mc.section_at(ctx["tctrl"], z)

def shell(ctx, name, z0, z1, off0, off1, m, arc=(0.08, 0.92), perim=1.4, mid=None, n=7):
    """Open shell hugging the torso between two heights (sampled at n heights so it follows the real silhouette), offset outwards."""
    ctrl = []
    for k in range(n):
        t = k / (n - 1)
        z = z0 + (z1 - z0) * t
        c = section(ctx, z)
        off = off0 + (off1 - off0) * t + (mid * math.sin(t * math.pi) if mid else 0.0)
        ctrl.append((c[0], 0, z, c[3] + off, c[4] + off, c[5], c[6], 0))
    return loft(name, ctrl, [m], rings=24, segs=36, parent=ctx["root"], arc=arc, perim=perim, cap_start=False, cap_end=False, jitter=0.0012, seed=5)

# ================================================================== neighbour: shell suit + cap
def villager_cap():
    jacket = fabric("chevron", "#2a4fa8", "#1c9aa0", "#f2f0ea", 1.2, params=(0.3, 0.1, 0, 0))
    jacket_arm = fabric("shell", "#2a4fa8", "#f2f0ea", "#2a4fa8", 0.33, params=(0.022, 0, 0, 0))
    pants = fabric("shell", "#27479b", "#f2f0ea", "#27479b", 0.5, params=(0.024, 0, 0, 0))
    cuff = fabric("knit", "#1a3a82", "#10265a", "#10265a", 0.33)
    cap_m = fabric("plain", "#2f56a8", "#2f56a8", "#2f56a8", 0.5)
    cap2 = mat("capvisor", "#f2f0ea", rough=0.6)
    trainer = fabric("leather", "#f2f0ea", "#d6d2c4", "#f2f0ea", 0.3, rough=0.5)
    sole = mat("sole_gray", "#bdb8aa", rough=0.8)
    acc = mat("acc_b", "#2a4fa8", rough=0.5)
    hair_b = fabric("hair", "#4a3322", "#8a6a48", "#4a3322", 0.5)
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, trouser_ctrl(1.0, 0.055), [pants, sole, trainer, acc], None, "sneaker")
    def extras(ctx):
        ho, hh, root, surf = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"]
        mc.simple_hair(ho, hh, hair_b, front=0.3, back=-0.3)
        mc.baseball_cap(ho, hh, cap_m, cap2, mat("caplogo", "#c8322d", rough=0.6))
        mc.moustache(ho, hh, hair_b, size=1.25, droop=0.8, z=-0.3)
        p, n = surf.hit((0.5, 0.0, 1.2), (-1, 0, 0))
        if p is not None:
            box("zip", tuple(p + n * 0.004), (0.003, 0.004, 0.2), mat("zipper", "#c9ccd2", rough=0.3, metal=1.0), 0.001, parent=root)
    P = dict(belly=0.09, chest=1.05, shoulder=1.02, hip=1.0, skin="#e2a982", eye="#3a3020", mats=[pants, jacket, cuff], hem=(0.955, 0.995), sleeve=jacket_arm, cuff=cuff,
             armed=True, leg_fn=legs, extras=extras, arm={"thick": 1.03}, lip="#b8645a", brow="#4a3322", perim=1.2,
             head=dict(sx=0.108, sy=0.093, sz=0.136, nose=1.2, chin=1.1, jaw=1.2, cheek=1.1, brow=1.1, double_chin=0.2, mouth_w=0.28, smile=0.05),
             tex=dict(brow_thick=1.4, stubble=0.25))
    return build_human("villager_cap", P)

# ================================================================== neighbour: rocker with mullet
def villager_m3():
    tee = fabric("plain", "#1a1a1e", "#1a1a1e", "#1a1a1e", 1.2)
    tee_arm = fabric("plain", "#1a1a1e", "#1a1a1e", "#1a1a1e", 0.33)
    jeans = fabric("denim", "#8aa0c4", "#5d7aa8", "#e8e0c8", 0.5)
    vest = fabric("denim", "#4a6aa0", "#34507f", "#c8b070", 1.2)
    boots = fabric("leather", "#1a1410", "#0e0a08", "#1a1410", 0.3, rough=0.4)
    sole = mat("bootsole2", "#0f0c0a", rough=0.8)
    hair_m = fabric("hair", "#3a2418", "#7a5434", "#3a2418", 0.5)
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, trouser_ctrl(0.95, 0.06), [jeans, sole, boots, boots], None, "boot")
    def extras(ctx):
        ho, hh, root, surf = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"]
        mc.simple_hair(ho, hh, hair_m, front=0.34, back=-0.2, thick=0.02)
        mc.mullet(ho, hh, hair_m)
        mc.fringe(ho, hh, hair_m, n=7, z_top=0.5, z_end=0.3, seed=2, sweep=0.04)
        mc.moustache(ho, hh, hair_m, size=1.1, z=-0.3)
        blob("earring", (-0.045 * hh["sx"], -hh["sy"] * 1.02, -0.17 * hh["sz"]), (0.006, 0.004, 0.009), mat("hoop", "#d1a63a", rough=0.25, metal=1.0), 8, parent=ho)
        v = shell(ctx, "vest", 0.93, 1.40, 0.012, 0.012, vest, arc=(0.09, 0.91), perim=1.3)
        pc = ["#c8322d", "#f2f0ea", "#d1a63a"]
        for k in range(3):
            p, n = surf.hit((0.5, -0.17, 1.22 - k * 0.1), (-0.3, 0.9, 0)) if False else surf.hit((0.1, -0.5, 1.22 - k * 0.1), (0, 1, 0))
            if p is not None:
                box("patch", tuple(p + n * 0.017), (0.04, 0.004, 0.04), mat("patch%d" % k, pc[k], rough=0.8), 0.004, parent=root)
    P = dict(belly=0.0, chest=1.0, shoulder=1.0, hip=0.95, skin="#ecc19c", eye="#3b5a7a", mats=[jeans, tee, tee_arm], hem=(0.9, 0.905), hem_rib=False, neck_rib=False,
             sleeve=tee_arm, armed=True, leg_fn=legs, extras=extras, arm={"thick": 0.98, "short": True}, lip="#b8645a", brow="#3a2418",
             head=dict(sx=0.106, sy=0.088, sz=0.136, nose=1.1, chin=1.0, jaw=1.0, cheek=0.7, brow=1.0, mouth_w=0.27, smile=0.15, brow_arch=0.3),
             tex=dict(brow_thick=1.1))
    return build_human("villager_m3", P)

# ================================================================== neighbour: grandpa with cane and pipe
def villager_old():
    cardi = fabric("knit", "#7a5a38", "#4a341e", "#4a341e", 1.2, params=(1, 0, 0, 0))
    cardi_arm = fabric("knit", "#7a5a38", "#4a341e", "#4a341e", 0.33)
    shirt = fabric("plain", "#cfd6c8", "#b0b8a8", "#cfd6c8", 0.5)
    trou = fabric("cord", "#5a5448", "#403a30", "#5a5448", 0.5)
    boots = fabric("leather", "#3a2c20", "#241a10", "#3a2c20", 0.3, rough=0.5)
    sole = mat("bootsole3", "#1c1410", rough=0.8)
    hair_w = fabric("hair", "#e6e6ea", "#ffffff", "#c2c2c8", 0.5)
    def mat_fn(c, n):
        if c.z < 0.92:
            return 0
        if abs(c.y) < 0.06 and c.x > 0.05 and 1.0 < c.z < 1.44 and n.x > 0.2:
            return 3
        return 1
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, trouser_ctrl(1.02, 0.06), [trou, sole, boots, boots], None, "boot")
    def extras(ctx):
        ho, hh, root, surf = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"]
        mc.hair_cap(ho, hair_w, mc.standard_hairline(front=1.6, back=-0.5, side=0.08, soft=0.12), thick=0.016, seed=3)
        mc.moustache(ho, hh, hair_w, size=1.2, droop=0.6, z=-0.31)
        mc.glasses(ho, hh, mat("rim_gold", "#b8a060", rough=0.3, metal=1.0), eye_z=0.12, r=0.028)
        hit = hh["hit"]
        pts = [(hit(-0.03, -0.43 * hh["sz"]) + 0.004, -0.03, -0.43 * hh["sz"]), (hit(-0.05, -0.43 * hh["sz"]) + 0.04, -0.07, -0.47 * hh["sz"]), (hit(-0.05, -0.43 * hh["sz"]) + 0.075, -0.09, -0.5 * hh["sz"])]
        strand("pipestem", pts, 0.004, 0.006, mat("pipe_b", "#2a1a10", rough=0.4), parent=ho, segs=6, rings=8)
        blob("pipebowl", (pts[2][0] + 0.008, pts[2][1], pts[2][2] + 0.012), (0.014, 0.014, 0.022), mat("pipe_b", "#2a1a10", rough=0.4), 10, parent=ho)
        for z in (1.12, 1.02, 0.94):
            p, n = surf.hit((0.5, 0.0, z), (-1, 0, 0))
            if p is not None:
                blob("button", tuple(p + n * 0.006), (0.007, 0.012, 0.012), mat("cardibutton", "#2a1a10", rough=0.5), 8, parent=root)
        for sgn in (-1, 1):
            p1, n1 = surf.hit((0.5, sgn * 0.06, 1.42), (-1, 0, 0))
            p2, n2 = surf.hit((0.5, sgn * 0.065, 1.1), (-1, 0, 0))
            if p1 is not None and p2 is not None:
                strand("cardilapel", [tuple(p1 + n1 * 0.006), tuple(p2 + n2 * 0.006)], 0.012, 0.012, cardi, parent=root, segs=6, rings=10, flat=2.4, ref=(1, 0, 0))
        armL = next((c for c in root.children if c.name == "ArmL"), None)
        if armL:
            wood = mat("cane_w", "#6a4a2a", rough=0.4)
            strand("cane", [(0.075, 0.0, -0.5), (0.08, 0.0, -0.9), (0.08, 0.0, -1.38)], 0.014, 0.012, wood, parent=armL, segs=7, rings=10)
            strand("cane_crook", [(0.075, 0.0, -0.5), (0.09, 0.0, -0.44), (0.13, 0.0, -0.42), (0.16, 0.0, -0.47)], 0.014, 0.014, wood, parent=armL, segs=7, rings=10)
    P = dict(belly=0.13, chest=1.08, shoulder=0.92, hip=1.1, stoop=0.06, skin="#e6b690", eye="#6b7f90", mats=[trou, cardi, cardi_arm, shirt], hem=(0.92, 0.925), hem_rib=False, neck_rib=False,
             mat_fn=mat_fn, sleeve=cardi_arm, cuff=cardi_arm, armed=False, leg_fn=legs, extras=extras, arm={"thick": 1.0}, lip="#b87468", brow="#e0e0e6",
             head=dict(sx=0.108, sy=0.093, sz=0.136, nose=1.5, chin=0.9, jaw=1.2, cheek=1.3, brow=1.2, double_chin=0.55, bags=1.2, mouth_w=0.27, smile=0.3, brow_arch=-0.1),
             tex=dict(brow_thick=1.6, brow_w=1.2, blush_amt=0.3))
    return build_human("villager_old", P)

# ================================================================== women
def skirt_part(S, tctrl, z0, z1, flare, m, pivot_root, ex=0.0):
    a = mc.section_at(tctrl, z0)
    ctrl = [(a[0], 0, z0 + 0.02, a[3] + 0.004 + ex, a[4] + 0.004 + ex, 2.2, a[6], 0), (a[0], 0, (z0 + z1) / 2, a[3] + 0.03 + flare * 0.3 + ex, a[4] + 0.05 + flare * 0.5 + ex, 2.2, a[6] * 0.7, 0),
            (0.005, 0, z1, a[3] + 0.04 + flare * 0.8 + ex, a[4] + 0.07 + flare, 2.1, a[6] * 0.4, 0)]
    return loft("skirt", ctrl, [m], rings=18, segs=36, parent=None, perim=1.5, jitter=0.0015, seed=6)

def stocking_ctrl(th=0.9, hem=0.05):
    return trouser_ctrl(th, hem, taper=0.012)

def villager_scarf():
    floral = fabric("floral", "#d98f9a", "#f4ece0", "#6a9a5a", 1.3, params=(0.06, 0, 0, 0))
    floral_arm = fabric("floral", "#d98f9a", "#f4ece0", "#6a9a5a", 0.33, params=(0.06, 0, 0, 0))
    apron_m = fabric("apron", "#efe6d2", "#d8c9a8", "#efe6d2", 1.0)
    stock = fabric("plain", "#b99878", "#b99878", "#b99878", 0.5)
    clog = fabric("leather", "#7a4a2a", "#5a3218", "#7a4a2a", 0.3, rough=0.5)
    sole = mat("clogsole", "#d9cdb0", rough=0.8)
    dots = fabric("dots", "#1f2f6a", "#f4efe4", "#f4efe4", 0.6, params=(0.042, 0.19, 0, 0))
    cuff = fabric("plain", "#efe6d2", "#efe6d2", "#efe6d2", 0.33)
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, stocking_ctrl(0.85, 0.05), [stock, sole, clog, clog], None, "clog")
    def extras(ctx):
        ho, hh, root, surf, tctrl = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"], ctx["tctrl"]
        mc.headscarf(ho, hh, dots, dots)
        for sgn in (-1, 1):
            blob("earring", (-0.04 * hh["sx"], sgn * hh["sy"] * 1.0, -0.2 * hh["sz"]), (0.005, 0.004, 0.007), mat("pearl", "#f4efe4", rough=0.2), 8, parent=ho)
        sk = skirt_part(ctx["S"], tctrl, 0.96, 0.56, 0.07, floral, root)
        sk.parent = root
        ap = shell(ctx, "apron", 0.62, 1.2, 0.018, 0.016, apron_m, arc=(-0.2, 0.2), perim=1.1, mid=0.05)
        p, n = surf.hit((0.6, 0.0, 0.8), (-1, 0, 0))
        if p is not None:
            box("apronpocket", tuple(p + n * 0.06), (0.012, 0.085, 0.07), mat("apronpocket", "#d9ccb0", rough=0.9), 0.006, parent=root)
        for sgn in (-1, 1):
            p1, n1 = surf.hit((0.5, sgn * 0.075, 1.2), (-1, 0, 0))
            if p1 is not None:
                strand("apronstrap", [tuple(p1 + n1 * 0.018), (-0.02, sgn * 0.19, 1.45), (-0.14, sgn * 0.1, 1.46)], 0.009, 0.009, apron_m, parent=root, segs=5, rings=10, flat=2.0, ref=(1, 0, 0))
        for z in (1.34, 1.27):
            p, n = surf.hit((0.5, 0.0, z), (-1, 0, 0))
            if p is not None:
                blob("button", tuple(p + n * 0.005), (0.006, 0.01, 0.01), mat("bodbutton", "#f4efe4", rough=0.5), 8, parent=root)
    P = dict(belly=0.1, chest=1.0, shoulder=0.88, hip=1.15, bust=0.035, stoop=0.03, skin="#efc3a3", eye="#5a4a30", mats=[floral, floral, floral], hem=(0.97, 0.975), hem_rib=False, neck_rib=False,
             sleeve=floral_arm, cuff=cuff, armed=True, leg_fn=legs, extras=extras, arm={"thick": 0.95}, lip="#c06a62", brow="#8a8a92", perim=1.3,
             head=dict(sx=0.1, sy=0.092, sz=0.13, nose=0.9, chin=0.9, jaw=1.3, cheek=1.7, brow=0.7, double_chin=0.4, lip=1.3, mouth_w=0.28, smile=0.7, eye_size=1.0),
             tex=dict(blush_amt=0.55, brow_thick=0.8))
    return build_human("villager_scarf", P)

def villager_f2():
    coat = fabric("apron", "#e98ab0", "#c25a88", "#e98ab0", 1.2)
    coat_arm = fabric("apron", "#e98ab0", "#c25a88", "#e98ab0", 0.33)
    cuff = fabric("plain", "#f4cfe0", "#f4cfe0", "#f4cfe0", 0.33)
    slipper = fabric("plain", "#c25a88", "#c25a88", "#c25a88", 0.3, rough=0.9)
    sole = mat("slipsole", "#7a2e50", rough=0.9)
    hair_m = fabric("hair", "#5a3220", "#a8704a", "#5a3220", 0.5)
    roll = mat("roller", "#4ab0e0", rough=0.5)
    skin = mat("skin_f2_leg", "#f0c4a4", rough=0.6)
    legskin = fabric("skin", "#f0c4a4", "#ffcdb8", "#f0c4a4", 0.5, rough=0.6)
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, stocking_ctrl(0.8, 0.045), [legskin, sole, slipper, slipper], None, "clog")
    def extras(ctx):
        ho, hh, root, surf, tctrl = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"], ctx["tctrl"]
        mc.hair_cap(ho, hair_m, mc.standard_hairline(front=0.3, back=-0.55), thick=0.02, seed=6)
        mc.fringe(ho, hh, hair_m, n=7, z_top=0.5, z_end=0.3, seed=9)
        for sgn in (-1, 1):
            strand("hairside", [(0.0, sgn * hh["sy"] * 0.95, hh["sz"] * 0.3), (-0.02, sgn * hh["sy"] * 1.12, -hh["sz"] * 0.3), (-0.03, sgn * hh["sy"] * 1.0, -hh["sz"] * 0.9)], 0.03, 0.012, hair_m, parent=ho, segs=8, rings=10, flat=0.8, ref=(1, 0, 0))
        mc.curlers(ho, hh, roll, count=9, seed=3)
        sk = skirt_part(ctx["S"], tctrl, 0.96, 0.5, 0.0, coat, root)
        sk.parent = root
        sash = fabric("plain", "#c25a88", "#c25a88", "#c25a88", 1.0)
        b0, b1 = mc.section_at(tctrl, 0.93), mc.section_at(tctrl, 0.97)
        loft("sash", [(b0[0], 0, 0.93, b0[3] + 0.012, b0[4] + 0.012, b0[5], b0[6], 0), (b1[0], 0, 0.97, b1[3] + 0.012, b1[4] + 0.012, b1[5], b1[6], 0)], [sash], rings=4, segs=44, parent=root, perim=1.2)
        p, n = surf.hit((0.5, 0.0, 0.95), (-1, 0, 0))
        if p is not None:
            blob("bow", tuple(p + n * 0.03), (0.02, 0.05, 0.03), sash, 10, parent=root)
        for sgn in (-1, 1):
            p1, n1 = surf.hit((0.5, sgn * 0.06, 1.46), (-1, 0, 0))
            p2, n2 = surf.hit((0.5, sgn * 0.09, 1.1), (-1, 0, 0))
            if p1 is not None and p2 is not None:
                strand("collar", [tuple(p1 + n1 * 0.008), tuple(p2 + n2 * 0.008)], 0.012, 0.012, cuff, parent=root, segs=6, rings=10, flat=2.4, ref=(1, 0, 0))
            blob("hoop", (-0.04 * hh["sx"], sgn * hh["sy"] * 1.03, -0.2 * hh["sz"]), (0.006, 0.004, 0.012), mat("hoop2", "#d1a63a", rough=0.25, metal=1.0), 8, parent=ho)
    P = dict(belly=0.03, chest=1.0, shoulder=0.87, hip=1.1, bust=0.03, skin="#f0c4a4", eye="#3a6a5a", mats=[coat, coat, coat_arm], hem=(0.97, 0.975), hem_rib=False, neck_rib=False,
             sleeve=coat_arm, cuff=cuff, armed=True, leg_fn=legs, extras=extras, arm={"thick": 0.92}, lip="#c8242e", brow="#3a2418", perim=1.3,
             head=dict(sx=0.1, sy=0.088, sz=0.133, nose=1.0, chin=0.9, jaw=1.1, cheek=1.0, brow=0.9, lip=1.4, mouth_w=0.28, smile=0.35, bags=0.4),
             tex=dict(lash=True, blush_amt=0.4, brow_thick=0.7, brow_arch=0.4))
    return build_human("villager_f2", P)

def villager_f3():
    jeans = fabric("denim", "#9ab4d4", "#6f8cba", "#f0ead8", 0.5)
    top = fabric("stripes", "#f4f1ea", "#1f3a7a", "#f4f1ea", 1.1, params=(0.045, 0, 0, 0))
    top_arm = fabric("stripes", "#f4f1ea", "#1f3a7a", "#f4f1ea", 0.3, params=(0.045, 0, 0, 0))
    rib = fabric("knit", "#ff6aa8", "#c23a78", "#c23a78", 0.34)
    hi = fabric("leather", "#f4f1ea", "#d6d2c4", "#f4f1ea", 0.3, rough=0.5)
    sole = mat("sole_pink", "#f06aa0", rough=0.7)
    acc = mat("acc_pink", "#ff3a8a", rough=0.5)
    hair_m = fabric("hair", "#a05a2a", "#e8a050", "#a05a2a", 0.5)
    band_m = fabric("plain", "#ff3a8a", "#ff3a8a", "#ff3a8a", 0.5)
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, trouser_ctrl(0.9, 0.055, taper=0.004), [jeans, sole, hi, acc], None, "sneaker")
    def extras(ctx):
        ho, hh, root, surf = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"]
        mc.hair_cap(ho, hair_m, mc.standard_hairline(front=0.3, back=-0.45), thick=0.02, seed=7)
        mc.fringe(ho, hh, hair_m, n=8, z_top=0.55, z_end=0.3, seed=12, sweep=0.02)
        mc.ponytail(ho, hh, hair_m, drop=0.3, side=0.55, high=0.45, ring_m=band_m)
        pts = [(0.012, 1.02 * hh["sy"] * math.sin(a), 1.0 * hh["sz"] * math.cos(a) * 0.9 + 0.12 * hh["sz"] - 0.1 * abs(math.sin(a)) * hh["sz"]) for a in [math.radians(x) for x in range(-90, 91, 15)]]
        strand("headband", pts, 0.012, 0.012, band_m, parent=ho, segs=8, rings=26, flat=0.6, ref=(1, 0, 0))
        for sgn in (-1, 1):
            bpy.ops.mesh.primitive_torus_add(major_radius=0.026, minor_radius=0.0028, major_segments=18, minor_segments=6, location=(-0.04 * hh["sx"], sgn * (hh["sy"] * 1.03), -0.28 * hh["sz"]), rotation=(math.radians(90), 0, 0))
            t = bpy.context.active_object
            t.data.materials.append(mat("hoop3", "#e8c04a", rough=0.25, metal=1.0))
            t.parent = ho
        belt_m = fabric("leather", "#c8322d", "#a02420", "#c8322d", 1.0, rough=0.4)
        b0, b1 = mc.section_at(ctx["tctrl"], 0.93), mc.section_at(ctx["tctrl"], 0.965)
        loft("belt", [(b0[0], 0, 0.93, b0[3] + 0.011, b0[4] + 0.011, b0[5], b0[6], 0), (b1[0], 0, 0.965, b1[3] + 0.011, b1[4] + 0.011, b1[5], b1[6], 0)], [belt_m], rings=4, segs=44, parent=root, perim=1.2)
        p, n = surf.hit((0.5, 0.0, 0.948), (-1, 0, 0))
        if p is not None:
            box("buckle", tuple(p + n * 0.014), (0.006, 0.022, 0.016), pp.BRASS_, 0.003, parent=root)
    P = dict(belly=0.0, chest=0.9, shoulder=0.86, hip=1.02, bust=0.025, skin="#f3c8a8", eye="#2f7a9a", mats=[jeans, top, rib], hem=(0.985, 1.025), sleeve=top_arm, cuff=top_arm,
             armed=True, leg_fn=legs, extras=extras, arm={"thick": 0.88}, lip="#d0304a", brow="#8a4a22", perim=1.1,
             head=dict(sx=0.1, sy=0.085, sz=0.132, nose=0.75, nose_up=1.0, chin=0.8, jaw=1.0, cheek=1.0, brow=0.7, lip=1.4, mouth_w=0.27, smile=0.5, brow_arch=0.5),
             tex=dict(lash=True, freckles=0.6, blush_amt=0.4, brow_thick=0.65))
    return build_human("villager_f3", P)

CAST = {"milan": milan, "villager_cap": villager_cap, "villager_m3": villager_m3, "villager_old": villager_old,
        "villager_scarf": villager_scarf, "villager_f2": villager_f2, "villager_f3": villager_f3}

# ================================================================== KAJA v3 (target: docs/reference/kaja_target_chatgpt.webp)
def kaja3():
    t = 1.32                                     # arm thickness factor (chunky arms)
    jacket = fabric("shell", "#1d7f7a", "#1d7f7a", "#1d7f7a", 1.4, params=(0.0, 0, 0, 0))
    jacket_arm = fabric("shell", "#1d7f7a", "#1d7f7a", "#1d7f7a", 0.4, params=(0.0, 0, 0, 0))
    rib = fabric("knit", "#12605d", "#0a403e", "#0a403e", 0.4)
    shirt = fabric("plain", "#efe3c8", "#d8c9a8", "#efe3c8", 0.6)
    jeans = fabric("denim", "#2f4a8a", "#233a74", "#d9b560", 0.6)
    jeans_cuff = fabric("denim", "#4a68a8", "#38538f", "#d9b560", 0.6)
    cream = fabric("leather", "#f2e8d2", "#d9cdb0", "#f2e8d2", 0.3, rough=0.5)
    sole = mat("sole_white", "#f6f1e6", rough=0.7)
    blue = mat("sneaker_blue", "#2d4a9a", rough=0.5)
    hair_m = fabric("hair", "#2a1812", "#5a3a28", "#2a1812", 0.5)
    black = mat("rim_black", "#17171c", rough=0.3, metal=0.4)
    belt_m = fabric("leather", "#3a2214", "#24120a", "#3a2214", 1.0, rough=0.45)
    orange = mat("walkman_o", "#f08a2a", rough=0.4)
    navy = mat("gun_navy", "#1f2233", rough=0.4, metal=0.7)
    brass = mat("brass", "#d9a93a", rough=0.25, metal=1.0)
    wood = mat("gunwood", "#7a4020", rough=0.5)

    def collar_parts(tctrl, mats):
        # puffy stand-up collar of the bomber jacket
        return [loft("collar", [(0.01, 0, 1.38, 0.106, 0.112), (0.012, 0, 1.44, 0.108, 0.114), (0.01, 0, 1.5, 0.098, 0.103)], [mats[1]], rings=8, segs=26)]
    def mat_fn(c, n):
        if c.z < 0.985:
            return 0
        if c.z < 1.035:
            return 2
        if abs(c.y) < 0.062 and c.x > 0.02 and c.z < 1.5 and n.x > 0.25:
            return 3                                 # cream shirt between the open jacket fronts
        if c.z > 1.5 and c.x > 0.06 and abs(c.y) < 0.03:
            return 3
        return 1
    def legs(piv, side, S, P):
        return leg_union(piv, side, S, P, trouser_ctrl(1.3, 0.06), [jeans, sole, cream, blue, jeans_cuff], None, "sneaker")
    def gun(gp):
        loft("stock", [(-0.12, 0, -0.05, 0.075, 0.03), (0.0, 0, -0.055, 0.062, 0.03), (0.17, 0, -0.05, 0.045, 0.028), (0.36, 0, -0.04, 0.04, 0.03), (0.48, 0, -0.03, 0.036, 0.04)], [wood], rings=22, segs=14, parent=gp, ref=(0, 0, 1), perim=0.3)
        box("buttplate", (-0.125, 0, -0.05), (0.008, 0.032, 0.078), brass, 0.004, parent=gp)
        loft("forend", [(0.44, 0, 0.0, 0.034, 0.05), (0.6, 0, -0.004, 0.032, 0.05), (0.76, 0, -0.006, 0.03, 0.048)], [wood], rings=10, segs=14, parent=gp, ref=(0, 0, 1), perim=0.3)
        box("receiver", (0.36, 0, 0.012), (0.075, 0.06, 0.04), brass, 0.008, parent=gp)
        for sy in (-1, 1):
            cyl("barrel", (0.72, sy * 0.03, 0.04), 0.032, 0.64, navy, axis="x", seg=16, parent=gp)
            cyl("muzzle", (1.03, sy * 0.03, 0.04), 0.038, 0.04, brass, axis="x", seg=16, parent=gp, r2=0.033)
            box("hammer", (0.29, sy * 0.032, 0.085), (0.014, 0.011, 0.045), brass, 0.004, rot=(0, -0.5, 0), parent=gp)
        for x in (0.5, 0.67, 0.84):
            box("band", (x, 0, 0.04), (0.02, 0.066, 0.038), brass, 0.005, parent=gp)
        box("hinge", (0.46, 0, -0.04), (0.014, 0.04, 0.014), brass, 0.003, parent=gp)
        box("guard", (0.3, 0, -0.095), (0.06, 0.01, 0.014), brass, 0.003, parent=gp)
        box("sight", (1.0, 0, 0.088), (0.01, 0.007, 0.012), brass, 0.002, parent=gp)
        # orange shoulder patch on the camera side of the upper arm
        box("patch", (0.025, -0.1, -0.075), (0.04, 0.005, 0.028), orange, 0.004, rot=(0, 0.35, 0), parent=gp)
    def extras(ctx):
        ho, hh, root, surf, tctrl = ctx["ho"], ctx["hh"], ctx["root"], ctx["surf"], ctx["tctrl"]
        cov = mc.standard_hairline(front=0.25, back=-0.5, side=0.1)
        shell_h = mc.hair_cap(ho, hair_m, cov, thick=0.02, seed=2)
        rnd = random.Random(5)
        curls = [shell_h]
        sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
        for k in range(14):          # a ring of curls round the crown so there is no bald spot
            ang = k / 14 * 2 * math.pi
            for zz, rr in ((0.93, 0.5), (0.7, 0.8)):
                v = Vector((math.cos(ang) * rr, math.sin(ang) * rr, zz)).normalized()
                r = rnd.uniform(0.045, 0.06)
                curls.append(blob("curl", (v.x * (sx + 0.018), v.y * (sy + 0.02), v.z * (sz + 0.018)), (r, r, r), hair_m, 12, parent=ho))
        for _ in range(60):
            v = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.55, 1)))
            if v.length < 0.2:
                continue
            v.normalize()
            if cov((v.x, v.y, v.z)) < 0.6:
                continue
            r = rnd.uniform(0.04, 0.062)
            curls.append(blob("curl", (v.x * (sx + 0.02), v.y * (sy + 0.022), v.z * (sz + 0.02)), (r, r, r), hair_m, 12, parent=ho))
        L.union_remesh(curls, "Hair", voxel=0.0055, smooth_iter=4, parent=ho, mats=[hair_m], decimate=0.14, uv_fn=lambda co, n: (math.atan2(co.y, co.x) * 0.05, co.z * 0.6))
        mc.glasses(ho, hh, black, eye_z=0.1, r=0.042)
        # belt (wide) with a brass buckle, and the big orange Walkman clipped on the camera side
        b0, b1 = mc.section_at(tctrl, 0.925), mc.section_at(tctrl, 0.982)
        loft("belt", [(b0[0], 0, 0.925, b0[3] + 0.012, b0[4] + 0.012, b0[5], b0[6], 0), (b1[0], 0, 0.982, b1[3] + 0.012, b1[4] + 0.012, b1[5], b1[6], 0)], [belt_m], rings=4, segs=48, parent=root, perim=1.2)
        p, n = surf.hit((0.6, 0.0, 0.953), (-1, 0, 0))
        if p is not None:
            box("buckle", tuple(p + n * 0.016), (0.008, 0.034, 0.026), brass, 0.004, parent=root)
            box("buckle_in", tuple(p + n * 0.025), (0.004, 0.022, 0.016), belt_m, 0.002, parent=root)
        p, n = surf.hit((0.15, -0.6, 0.955), (0, 1, 0))
        if p is not None:
            w = box("walkman", tuple(p + n * 0.026), (0.045, 0.026, 0.075), orange, 0.012, parent=root)
            box("wk_btn1", (w.location.x - 0.01, w.location.y - 0.025, w.location.z + 0.02), (0.014, 0.004, 0.014), mat("wk_cream", "#efe3c8", rough=0.5), 0.003, parent=root)
            box("wk_btn2", (w.location.x - 0.01, w.location.y - 0.025, w.location.z - 0.022), (0.02, 0.004, 0.012), mat("wk_cream", "#efe3c8", rough=0.5), 0.003, parent=root)
            box("wk_clip", (w.location.x + 0.03, w.location.y + 0.0, w.location.z + 0.08), (0.012, 0.006, 0.02), mat("steel", "#9aa3b2", rough=0.3, metal=1.0), 0.002, parent=root)
        # jacket front edges: a rolled band of fabric on each side of the open front, plus zipper tape
        zip_m = mat("zipper", "#cfd3d8", rough=0.3, metal=1.0)
        for sg in (-1, 1):
            pts = []
            for z in (1.04, 1.14, 1.24, 1.34, 1.44):
                ph, nh = surf.hit((0.6, sg * 0.066, z), (-1, 0, 0))
                if ph is None:
                    break
                pts.append((ph, nh))
            if len(pts) == 5:
                strand("frontedge", [tuple(a + b * 0.007) for a, b in pts], 0.014, 0.012, jacket, parent=root, segs=7, rings=16, flat=1.2, ref=(1, 0, 0))
                strand("zip", [tuple(a + b * 0.003 + Vector((0, -sg * 0.012, 0))) for a, b in pts], 0.004, 0.004, zip_m, parent=root, segs=4, rings=10)
        # pocket flaps at the hips
        for sg in (-1, 1):
            ph, nh = surf.hit((0.1, sg * 0.5, 1.1), (0, -sg, 0))
            if ph is not None:
                box("flap", tuple(ph + nh * 0.006), (0.055, 0.005, 0.02), jacket, 0.004, rot=(0, 0.0, 0), parent=root)
    P = dict(belly=0.05, chest=1.28, shoulder=1.2, hip=1.22, stoop=0.1, skin="#f2a982", eye="#3a2616", mats=[jeans, jacket, rib, shirt, jeans_cuff],
             hem=(0.985, 1.035), neck_rib=False, mat_fn=mat_fn, cuts=((0, 1, 0, 0.062), (0, 1, 0, -0.062)), union_parts=collar_parts, sleeve=jacket_arm, cuff=rib, armed=True,
             leg_fn=legs, leg_th=1.3, cuff_ring=(-0.68, -0.6, 0.016), shoe_k=1.12, extras=extras, gun_fn=gun, perim=1.4,
             gun_path=[(0.0, 0, 0.0, 0.075 * t, 0.075 * t), (0.05, 0, -0.14, 0.066 * t, 0.066 * t), (0.13, 0, -0.245, 0.055 * t, 0.053 * t), (0.25, 0, -0.205, 0.046 * t, 0.044 * t), (0.33, 0, -0.12, 0.038 * t, 0.038 * t)],
             arm={"thick": t, "hand_scale": 1.55, "curl": 0.95}, lip="#d27a62", brow="#2a1812", head_lift=-0.03, eye_size=0.75,
             head=dict(sx=0.135, sy=0.128, sz=0.178, nose=0.55, nose_width=1.5, nose_len=0.7, chin=0.35, jaw=2.0, cheek=2.0, jowl=1.6, brow=0.5, forehead=0.9, double_chin=0.1, ear=1.0,
                       lip=0.55, mouth_w=0.2, smile=0.15, mouth_z=-0.4, eye_gap=0.38, eye_z=0.1, skull_back=1.12),
             squash=0.88, ball_k=0.92,
             tex=dict(brow_thick=0.9, blush_amt=0.4))
    return build_human("hero", P)

CAST["hero"] = kaja3

SIDE_CAST = ["milan", "villager_cap", "villager_scarf", "villager_old", "villager_m3", "villager_f2", "villager_f3"]

if __name__ == "__main__":
    for key in SIDE_CAST:
        if not mc.ONLY or key in mc.ONLY:
            root, _ = CAST[key]()
            mc.finish(root, key)
    print("CAST DONE")
