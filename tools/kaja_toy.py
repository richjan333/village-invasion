# Kaja v4 "toy": the hero rebuilt to the ChatGPT vinyl-figurine reference (docs/reference/kaja_target.png).
# Stylized shape language (blender-stylized-style): head ~30 % of height, round chunky limbs, puffy jacket, matte flat colours,
# detail in shapes not micro-geometry. Same game contract as kaja.py: LegL/LegR/ArmB/GunPivot empties under Hero, muzzle 1.05 m from the pivot.
import bpy, math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charlib as L
from charlib import mat, loft, blob, box, strand, cyl, empty, clear, union_remesh, cyl_uv, Surface
import make_characters as mc
import kaja as K
from mathutils import Vector

SKIN = "#f5b48f"
HIP_Z = 0.66            # leg pivot height (ground to hip)
KZ = 0.80               # leg length factor vs. the old tall leg
SOLE_Z = -(HIP_Z - 0.0) # ground in leg-pivot space

def matte(name, hexcol, rough=0.62):
    return mat(name, hexcol, rough=rough)

def toy_leg(piv, jeans, hem, leather, accent, sole_m):
    def lz(z):
        return z * KZ
    leg = loft("leg", [(0.0, 0, 0.06, 0.2, 0.19), (0.004, 0, lz(-0.14), 0.175, 0.17), (0.012, 0, lz(-0.30), 0.155, 0.15), (0.015, 0, lz(-0.46), 0.14, 0.135),
                       (0.0, 0, lz(-0.58), 0.128, 0.124), (0.0, 0, lz(-0.64), 0.138, 0.134), (0.0, 0, lz(-0.70), 0.13, 0.126), (0.0, 0, lz(-0.76), 0.1, 0.098)],
               [jeans], rings=26, segs=22, parent=piv, perim=0.7, seed=7)
    def sz(z):
        return SOLE_Z + 0.05 + (z + 0.826) * 1.2
    upper = loft("upper", [(-0.16, 0, sz(-0.745), 0.125, 0.075, 2.4), (-0.085, 0, sz(-0.735), 0.135, 0.092, 2.5), (0.0, 0, sz(-0.75), 0.11, 0.102, 2.6), (0.12, 0, sz(-0.775), 0.078, 0.1, 2.7),
                        (0.24, 0, sz(-0.795), 0.06, 0.098, 2.7), (0.34, 0, sz(-0.806), 0.048, 0.08, 2.5), (0.40, 0, sz(-0.812), 0.032, 0.05, 2.3)], [leather], rings=28, segs=24, ref=(0, 0, 1), perim=0.5, parent=piv)
    sole_p = loft("sole", [(-0.16, 0, SOLE_Z + 0.045, 0.045, 0.09, 2.4), (-0.02, 0, SOLE_Z + 0.045, 0.045, 0.12, 2.8), (0.15, 0, SOLE_Z + 0.045, 0.045, 0.124, 2.8), (0.3, 0, SOLE_Z + 0.045, 0.045, 0.11, 2.6),
                                (0.4, 0, SOLE_Z + 0.045, 0.045, 0.07, 2.3)], [sole_m], rings=22, segs=24, ref=(0, 0, 1), perim=0.5, parent=piv)
    toe = blob("toe", (0.27, 0, SOLE_Z + 0.115), (0.15, 0.105, 0.075), leather, 16, parent=piv)
    top = SOLE_Z + 0.09
    def mfn(c, n):
        if c.z > top + 0.17:
            return 4 if c.z < top + 0.25 else 0
        if c.z < top:
            return 1
        if c.x > 0.25 and c.z < top + 0.08:
            return 3
        return 2
    shoe = union_remesh([leg, upper, sole_p, toe], "Leg", voxel=0.0055, smooth_iter=4, parent=piv, mats=[jeans, sole_m, leather, accent, hem], mat_fn=mfn, decimate=0.2,
                        uv_fn=cyl_uv(lambda z: (0.0, 0.0), 0.7), cuts_z=(top, top + 0.17, top + 0.25))
    ss = Surface(shoe)
    white = matte("lace_w", "#f4f1ea", 0.8)
    for k in range(4):
        x = 0.2 + k * 0.045
        pts = []
        for yy in (-0.07, -0.035, 0.0, 0.035, 0.07):
            h, n_ = ss.hit((x, yy, -0.35), (0, 0, -1))
            if h is None:
                break
            pts.append(tuple(h + n_ * 0.006))
        if len(pts) == 5:
            strand("lace", pts, 0.0065, 0.0065, white, parent=piv, segs=5, rings=14)
    for yy in (-1, 1):                                    # blue flank stripe
        pts = []
        for x in (-0.1, 0.0, 0.12, 0.24):
            h, n_ = ss.hit((x, yy * 0.3, top + 0.1), (0, -yy, 0))
            if h is None:
                break
            pts.append(tuple(h + n_ * 0.004))
        if len(pts) == 4:
            strand("stripe", pts, 0.012, 0.012, accent, parent=piv, segs=5, rings=14, flat=0.35, ref=(0, 0, 1))
    return shoe

def build(do_export=False, name="hero_toy"):
    clear()
    root = empty("Hero")
    jeans = matte("denim", "#31509a")
    hem = matte("denim_hem", "#4a68b0")
    jacket = matte("jacket_teal", "#1f8a80", 0.55)
    rib = matte("jacket_rib", "#17706a", 0.7)
    cream = matte("cream", "#f1e8d3", 0.7)
    blue = matte("sneaker_blue", "#34509c", 0.55)
    hair_m = matte("hair_dark", "#2e1a12", 0.75)
    black = matte("rim_black", "#17171c", 0.3)
    belt_m = matte("belt_brown", "#4a2a18", 0.5)
    orange = matte("orange", "#ee8a2e", 0.5)
    brass = mat("brass", "#d9a62e", rough=0.3, metal=0.9)
    skin = mc.skin_mat(SKIN)
    # ------------------------------------------------------------ body: pelvis + puffy jacket + collar, one unioned surface
    tctrl = [(0.0, 0, 0.52, 0.17, 0.2, 2.3), (0.0, 0, 0.62, 0.215, 0.25, 2.2), (0.0, 0, 0.74, 0.225, 0.255, 2.2), (0.0, 0, 0.775, 0.232, 0.262, 2.2),
             (0.005, 0, 0.80, 0.27, 0.30, 2.4), (0.012, 0, 0.90, 0.295, 0.325, 2.5), (0.0, 0, 1.02, 0.275, 0.33, 2.6),
             (-0.01, 0, 1.12, 0.225, 0.31, 2.8), (0.0, 0, 1.19, 0.15, 0.19, 2.3)]
    parts = [loft("torso", tctrl, [jacket], rings=44, segs=48)]
    sh_y = 0.33
    for sg in (-1, 1):
        parts.append(blob("shoulder", (0.0, sg * sh_y, 1.04), (0.13, 0.125, 0.125), jacket, 20))
    for i in range(14):                                          # puffy standing collar: a ring of rounded lumps
        a = i / 14 * math.tau
        parts.append(blob("collar", (-0.01 + math.cos(a) * 0.15, math.sin(a) * 0.17, 1.17), (0.07, 0.07, 0.07), jacket, 12))
    def mat_fn(c, n):
        if c.z < 0.775:
            return 0
        if c.z < 0.835:
            return 2
        return 1
    body = union_remesh(parts, "Body", voxel=0.0075, smooth_iter=5, parent=root, mats=[jeans, jacket, rib], mat_fn=mat_fn, decimate=0.1, cuts_z=(0.775, 0.835),
                        uv_fn=cyl_uv(lambda z: (0.0, 0.0), 1.4))
    surf = Surface(body)
    # legs
    for pname, y in (("LegL", -0.115), ("LegR", 0.115)):
        piv = empty(pname, (0, y, HIP_Z), root)
        toy_leg(piv, jeans, hem, cream, blue, cream)
    # belt under the jacket hem
    belt = loft("belt", [(0.0, 0, 0.705, 0.232, 0.262), (0.0, 0, 0.745, 0.234, 0.264)], [belt_m], rings=4, segs=48, parent=root, perim=1.4)
    ph, nh = surf.hit((0.6, 0.0, 0.725), (-1, 0, 0))
    if ph is not None:
        box("buckle", tuple(ph + nh * 0.014), (0.01, 0.034, 0.024), brass, 0.004, parent=root)
    # orange pouch on the belt, camera side
    p1, n1 = surf.hit((0.05, -0.6, 0.70), (0, 1, 0))
    if p1 is not None:
        w = box("pouch", tuple(p1 + n1 * 0.026), (0.05, 0.026, 0.075), orange, 0.012, parent=root)
        box("pouch_win", (w.location.x, w.location.y - 0.024, w.location.z + 0.02), (0.026, 0.004, 0.022), cream, 0.004, parent=root)
        box("pouch_win2", (w.location.x, w.location.y - 0.024, w.location.z - 0.035), (0.026, 0.004, 0.012), cream, 0.004, parent=root)
    # zip placket (cream strip down the front)
    pts = []
    for z in (0.84, 0.92, 1.0, 1.08, 1.14):
        h, n_ = surf.hit((0.8, 0.0, z), (-1, 0, 0))
        if h is not None:
            pts.append(tuple(h + n_ * 0.004))
    if len(pts) >= 4:
        strand("placket", pts, 0.012, 0.012, cream, parent=root, segs=5, rings=18, flat=0.3, ref=(0, 1, 0))
    # ------------------------------------------------------------ arms (ArmB hangs at the shoulder, GunPivot holds the rifle)
    armb = empty("ArmB", (0.0, sh_y, 1.04), root)
    t = 1.45
    ctrl_hang = [(0.0, 0, 0.06, 0.12, 0.12), (0.0, 0, -0.08, 0.108, 0.108), (0.02, 0, -0.2, 0.092, 0.09), (0.04, 0, -0.31, 0.078, 0.076), (0.05, 0, -0.39, 0.062, 0.06), (0.052, 0, -0.42, 0.06, 0.058)]
    mc.arm_loft("arm", armb, jacket, skin, {}, path=ctrl_hang, ref=(1, 0, 0), cuff=rib, hand_dir=(0.1, 0.0, -1.0), side=1, hand_scale=1.45, curl=0.8)
    gp = empty("GunPivot", (0.05, -sh_y - 0.02, 1.04), root)
    K.kaja_gun(gp, jacket, rib, skin, t=1.55, hs=1.5)
    # ------------------------------------------------------------ head: big and round
    hz = 1.31
    skin_img = L.face_texture("kaja_face", SKIN, "#d27a6c", "#2b1a12", brow_arch=0.4, smile=0.35, brow_thick=1.2, bags=0.0, blush="#f08a80", blush_amt=0.6)
    skin_face = L.textured_skin_material("kaja_face_m", skin_img)
    ho, hh = L.head2("Head", (0.03, 0.0, hz), 0.2, 0.19, 0.205, skin_face, None, None, None, parent=root, nose=0.5, chin=0.45, jaw=1.3, cheek=2.0, skull_back=1.08,
                     brow=0.5, double_chin=0.45, smile=0.35, textured=True, yaw=-0.6, seed=3)
    L.eyes2(ho, hh, mat("iris_k", "#4a3020", rough=0.2))
    cov = mc.standard_hairline(front=0.4, back=-0.5, side=0.2)
    shell = mc.hair_cap(ho, hair_m, cov, thick=0.03, seed=2)
    rnd = random.Random(5)
    curls = [shell]
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    for _ in range(210):
        v = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.5, 1)))
        if v.length < 0.2:
            continue
        v.normalize()
        if cov((v.x, v.y, v.z)) < 0.55:
            continue
        r = rnd.uniform(0.04, 0.058)
        curls.append(blob("curl", (v.x * (sx + 0.03), v.y * (sy + 0.03), v.z * (sz + 0.03)), (r, r, r), hair_m, 12, parent=ho))
    union_remesh(curls, "Hair", voxel=0.006, smooth_iter=4, parent=ho, mats=[hair_m], decimate=0.14, uv_fn=lambda co, n: (math.atan2(co.y, co.x) * 0.05, co.z * 0.6))
    mc.glasses(ho, hh, black, eye_z=0.1, r=0.055, off=0.034)
    return root, ho, hh, body, surf

if __name__ == "__main__":
    build()
