# Kaja v2: the hero rebuilt as clean, non-intersecting geometry.
#  - sweater: torso + shoulders + trapezius + neck are UNIONED (voxel remesh) into one smooth surface -> no prstence / prolinani
#  - legs and arms stay separate meshes only where the game rotates them (LegL/LegR/ArmB/GunPivot) and start *inside* the body volume
#  - face = one sculpted head mesh + painted texture (assets/textures/kaja_face.png); hair = one unioned curly mesh
#  - accessories are placed with ray queries against the real surface (they sit on it instead of floating or sinking)
import bpy, bmesh, math, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charlib as L
from charlib import mat, fabric, loft, blob, box, strand, cyl, empty, clear, join, smoothstep, gauss, union_remesh, cyl_uv, Surface
import make_characters as mc
from mathutils import Vector

IRON_ = mat("iron", "#3b3f4a", rough=0.4, metal=0.8)
BRASS_ = mat("brass", "#d1a63a", rough=0.25, metal=1.0)
WOOD_ = mat("gunwood", "#7a4a2a", rough=0.5)

def leg_with_sneaker(piv, side, S, jeans, jeans_hem, leather, accent, sole_m):
    """One leg: jeans down to the ankle UNIONED with a chunky 80s trainer (upper, toe cap, sole) -> one clean surface; laces, tongue, stripes, eyelets on top."""
    # tapered 80s jeans: wide thigh, narrow ankle so the trainer can take over
    leg = loft("leg", [(0.0, 0, 0.07, 0.14, 0.13), (0.004, 0, -0.14, 0.127, 0.119), (0.012, 0, -0.30, 0.108, 0.102), (0.02, 0, -0.44, 0.092, 0.087),
                       (0.0, 0, -0.58, 0.08, 0.075), (-0.004, 0, -0.67, 0.062, 0.059), (-0.002, 0, -0.76, 0.055, 0.053)], [jeans], rings=26, segs=20, parent=piv, perim=0.55, jitter=0.0015, seed=7)
    upper = loft("upper", [(-0.135, 0, -0.745, 0.098, 0.05, 2.4), (-0.075, 0, -0.735, 0.105, 0.068, 2.5), (0.0, 0, -0.75, 0.085, 0.074, 2.6), (0.1, 0, -0.775, 0.058, 0.07, 2.7),
                        (0.2, 0, -0.795, 0.043, 0.066, 2.7), (0.285, 0, -0.806, 0.033, 0.052, 2.5), (0.335, 0, -0.812, 0.021, 0.032, 2.3)], [leather], rings=28, segs=24, ref=(0, 0, 1), perim=0.4, parent=piv)
    sole_p = loft("sole", [(-0.15, 0, -0.826, 0.017, 0.058, 2.6), (-0.02, 0, -0.826, 0.017, 0.08, 3.2), (0.13, 0, -0.826, 0.017, 0.082, 3.2), (0.25, 0, -0.826, 0.017, 0.072, 3.0), (0.352, 0, -0.826, 0.017, 0.04, 2.4)],
                  [sole_m], rings=22, segs=22, ref=(0, 0, 1), perim=0.4, parent=piv)
    toe = blob("toe", (0.24, 0, -0.797), (0.115, 0.066, 0.042), leather, 16, parent=piv)
    def mfn(c, n):
        if c.z > -0.69:
            return 0
        if c.z < -0.8:
            return 1
        if c.x > 0.22 and c.z < -0.765:
            return 3
        return 2
    shoe = union_remesh([leg, upper, sole_p, toe], "Leg", voxel=0.0042, smooth_iter=4, parent=piv, mats=[jeans, sole_m, leather, accent], mat_fn=mfn, decimate=0.2,
                        uv_fn=cyl_uv(lambda z: (0.0, 0.0), 0.55), cuts_z=(-0.8, -0.69))
    ss = Surface(shoe)
    white = mat("lace_w", "#f4f1ea", rough=0.8)
    # laces: crossing bars over the instep + tongue + eyelets (x from the ankle forward to the toe cap)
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
            for q in (pts[0], pts[-1]):
                blob("eyelet", q, (0.006, 0.006, 0.004), mat("eyelet_m", "#9aa3b2", rough=0.3, metal=1.0), 6, parent=piv)
    tp, tn = ss.hit((0.06, 0.0, -0.55), (0, 0, -1))
    if tp is not None:
        box("tongue", tuple(tp + tn * 0.01 + Vector((-0.012, 0, 0.012))), (0.03, 0.032, 0.007), leather, 0.004, rot=(0, -0.6, 0), parent=piv)
    box("heeltab", (-0.15, 0, -0.69), (0.007, 0.024, 0.03), accent, 0.003, parent=piv)
    # two flowing side stripes (accent colour) on each flank
    for yy in (-1, 1):
        for off in (0.0, 0.016):
            pts = []
            for x, zz in ((-0.08, -0.735), (0.0, -0.76), (0.09, -0.783), (0.17, -0.797)):
                h, n_ = ss.hit((x, yy * 0.2, zz - off * 0.5), (0, -yy, 0))
                if h is None:
                    break
                pts.append(tuple(h + n_ * 0.003))
            if len(pts) == 4:
                strand("stripe", pts, 0.006, 0.006, accent, parent=piv, segs=5, rings=14, flat=0.35, ref=(0, 0, 1))
    return shoe

def kaja_gun(gp, sleeve, cuff, skin, t=1.0, hs=None):
    """Short side-by-side double-barrelled flintlock, shouldered like a rifle: butt in the shoulder pocket, right arm bent with the hand on the
    wrist of the stock. The support hand is the ArmB mesh, which player.gd swings forward onto the fore-end while aiming.
    Muzzle is ~1.05 m from the pivot (Player.MUZZLE_LEN)."""
    ctrl = [(0.0, 0, 0.0, 0.075, 0.075), (0.045, 0, -0.14, 0.066, 0.066), (0.12, 0, -0.245, 0.055, 0.053), (0.235, 0, -0.205, 0.045, 0.043), (0.33, 0, -0.12, 0.036, 0.036)]
    ctrl = [c[:3] + (c[3] * t, c[4] * t) for c in ctrl]
    mc.arm_loft("arm", gp, sleeve, skin, {}, path=ctrl, ref=(0, 1, 0), cuff=cuff, hand_dir=(0.45, 0.0, 0.35), side=1, thick=1.0, hand_scale=hs)
    loft("stock", [(-0.11, 0, -0.045, 0.062, 0.022), (0.0, 0, -0.05, 0.05, 0.021), (0.17, 0, -0.045, 0.036, 0.02), (0.34, 0, -0.035, 0.03, 0.021),
                   (0.46, 0, -0.03, 0.027, 0.03)], [WOOD_], rings=22, segs=14, parent=gp, ref=(0, 0, 1), perim=0.3)
    box("buttplate", (-0.115, 0, -0.045), (0.006, 0.024, 0.066), BRASS_, 0.003, parent=gp)
    # fore-end under the barrels
    loft("forend", [(0.42, 0, 0.0, 0.026, 0.033), (0.58, 0, -0.004, 0.024, 0.032), (0.74, 0, -0.006, 0.022, 0.03)], [WOOD_], rings=10, segs=14, parent=gp, ref=(0, 0, 1), perim=0.3)
    for sy in (-1, 1):
        cyl("barrel", (0.71, sy * 0.0215, 0.037), 0.0215, 0.66, IRON_, axis="x", seg=14, parent=gp)
        cyl("muzzle", (1.03, sy * 0.0215, 0.037), 0.026, 0.035, BRASS_, axis="x", seg=14, parent=gp, r2=0.0225)
        box("lock", (0.33, sy * 0.036, 0.012), (0.055, 0.005, 0.026), BRASS_, 0.004, parent=gp)
        box("hammer", (0.29, sy * 0.036, 0.074), (0.011, 0.009, 0.036), BRASS_, 0.003, rot=(0, -0.5, 0), parent=gp)
        box("pan", (0.375, sy * 0.036, 0.04), (0.024, 0.01, 0.007), BRASS_, 0.002, parent=gp)
    box("rib", (0.71, 0, 0.06), (0.33, 0.004, 0.006), BRASS_, 0.002, parent=gp)
    box("tang", (0.4, 0, 0.065), (0.04, 0.012, 0.004), BRASS_, 0.002, parent=gp)
    for x in (0.45, 0.62, 0.8):
        box("band", (x, 0, 0.037), (0.011, 0.047, 0.027), BRASS_, 0.004, parent=gp)
    box("hinge", (0.45, 0, -0.03), (0.012, 0.03, 0.012), BRASS_, 0.003, parent=gp)
    box("guard", (0.3, 0, -0.088), (0.055, 0.008, 0.012), BRASS_, 0.003, parent=gp)
    for x in (0.29, 0.325):
        box("trigger", (x, 0, -0.07), (0.006, 0.005, 0.02), IRON_, 0.002, parent=gp)
    box("sight", (1.0, 0, 0.081), (0.008, 0.005, 0.01), BRASS_, 0.002, parent=gp)

SKIN = "#f6b9a2"   # rosy-fair complexion (was #f0c4a0); used for face texture, hands and neck

def build_kaja(do_export=True):
    clear()
    root = empty("Hero")
    # ---------------------------------------------------------------- materials
    jeans = fabric("denim", "#3f66a3", "#2c4b82", "#e0b868", 0.53)
    jeans_hem = fabric("denim", "#7a9dd0", "#5478b4", "#e0b868", 0.53)
    knit = fabric("knit", "#1f9a96", "#0e5b5b", "#0e5b5b", 1.25, params=(1, 0, 0, 0))
    knit_arm = fabric("knit", "#1f9a96", "#0e5b5b", "#0e5b5b", 0.33)
    rib = fabric("knit", "#16817e", "#0a4a4a", "#0a4a4a", 0.33)
    white = fabric("plain", "#f4f2ea", "#e0ddd0", "#f4f2ea", 0.5)
    black = mat("rim_black", "#17171c", rough=0.3, metal=0.4)
    sole = mat("sole_white", "#f1eee6", rough=0.7)
    shoe_w = fabric("leather", "#f4f1ea", "#d9d4c6", "#f4f1ea", 0.3, rough=0.5)
    accent = mat("sneaker_blue", "#2a4ea2", rough=0.5)
    hair_m = fabric("hair", "#2b1a12", "#6a4a38", "#2b1a12", 0.5)
    S = dict(belly=0.045, hip=1.1, chest=1.05, shoulder=0.98)
    b, tw, sw = S["belly"], S["chest"], S["shoulder"]
    # ---------------------------------------------------------------- body: one unioned sweater+pelvis+neck surface
    R0 = 0.214 + b * 0.4
    Y0 = 0.222 * S["hip"]
    tctrl = [(0.0, 0, 0.74, 0.15, 0.17 * S["hip"], 2.3, 0, 0), (0.0, 0, 0.80, R0 - 0.02, Y0 - 0.02, 2.2, b * 0.5, 0),
             (0.0, 0, 0.88, R0, Y0, 2.15, b * 0.5, 0), (0.0, 0, 0.94, R0 + 0.004, Y0 + 0.002, 2.2, b * 0.52, 0),      # hem wall is vertical: no overhang to fray
             (0.005, 0, 1.08, 0.2 + b * 0.5, 0.215 * tw, 2.4, b * 0.55, 0), (0.0, 0, 1.22, 0.185 + b * 0.25, 0.235 * tw, 2.5, b * 0.28, 0),
             (-0.006, 0, 1.36, 0.145, 0.235 * sw, 3.0, 0, 0), (0.0, 0, 1.44, 0.08, 0.1, 2.2, 0, 0)]
    parts = [loft("torso", tctrl, [knit], rings=40, segs=44)]
    sh_y = 0.245 * sw
    for sg in (-1, 1):
        parts.append(blob("shoulder", (0.0, sg * sh_y, 1.375), (0.1, 0.095, 0.095), knit, 20))
    parts.append(blob("trap", (-0.01, 0, 1.43), (0.1, 0.17, 0.06), knit, 20))
    parts.append(loft("neck", [(0.0, 0, 1.40, 0.075, 0.073), (0.006, 0, 1.49, 0.07, 0.066), (0.02, 0, 1.55, 0.06, 0.057)], [knit], rings=10, segs=22))
    def mat_fn(c, n):
        if c.z < 0.985:
            return 0
        if c.z < 1.025:
            return 2
        if c.z > 1.455:
            return 2
        return 1
    body = union_remesh(parts, "Body", voxel=0.0065, smooth_iter=5, parent=root, mats=[jeans, knit, rib], uv_fn=cyl_uv(lambda z: (0.0, 0.0), 1.25), mat_fn=mat_fn, decimate=0.1, cuts_z=(0.985, 1.025, 1.455))
    surf = Surface(body)
    # ---------------------------------------------------------------- legs (hip pivots), starting inside the pelvis
    for pname, y in (("LegL", -0.105 * S["hip"]), ("LegR", 0.105 * S["hip"])):
        piv = empty(pname, (0, y, 0.84), root)
        leg_with_sneaker(piv, 1 if y > 0 else -1, S, jeans, jeans_hem, shoe_w, accent, sole)
    # belt on the jeans waist (under the short sweater), radii taken from the real torso section
    belt_m = fabric("leather", "#3a2214", "#24120a", "#3a2214", 1.0, rough=0.45)
    for z0, z1 in ((0.935, 0.97),):
        a0, a1 = mc.section_at(tctrl, z0), mc.section_at(tctrl, z1)
        off = 0.011
        loft("belt", [(a0[0], 0, z0, a0[3] + off, a0[4] + off, a0[5], a0[6], a0[7]), (a1[0], 0, z1, a1[3] + off, a1[4] + off, a1[5], a1[6], a1[7])], [belt_m], rings=4, segs=48, parent=root, perim=1.2)
    ph_, nh_ = surf.hit((0.5, 0.0, 0.952), (-1, 0, 0))
    if ph_ is not None:
        box("buckle", tuple(ph_ + nh_ * 0.014), (0.007, 0.028, 0.02), BRASS_, 0.003, parent=root)
        box("buckle_in", tuple(ph_ + nh_ * 0.0215), (0.004, 0.017, 0.011), belt_m, 0.002, parent=root)
        strand("belt_tail", [tuple(ph_ + nh_ * 0.013 + Vector((0, 0.03, 0))), tuple(ph_ + nh_ * 0.014 + Vector((-0.006, 0.07, -0.02))), tuple(ph_ + nh_ * 0.012 + Vector((-0.01, 0.1, -0.05)))], 0.011, 0.011, belt_m, parent=root, segs=5, rings=8, flat=0.35, ref=(1, 0, 0))
    for yk in (-0.17, -0.1, 0.1, 0.17):                 # belt loops
        pl, nl = surf.hit((0.5, yk, 0.952), (-1, 0, 0))
        if pl is not None:
            box("beltloop", tuple(pl + nl * 0.0165), (0.0035, 0.007, 0.022), belt_m, 0.002, parent=root)
    # ---------------------------------------------------------------- arms
    armb = empty("ArmB", (0.0, sh_y, 1.375), root)
    skin_img = L.face_texture("kaja_face", SKIN, "#b8505a", "#2b1a12", brow_arch=0.5, smile=0.3, brow_thick=1.1, bags=0.0, blush="#f08a80", blush_amt=0.5)
    skin_face = L.textured_skin_material("kaja_face_m", skin_img)
    skin = mc.skin_mat(SKIN)
    mc.arm_loft("arm", armb, knit_arm, skin, S, cuff=rib, thick=1.08, side=1)
    gp = empty("GunPivot", (0.05, -sh_y - 0.03, 1.375), root)
    kaja_gun(gp, knit_arm, rib, skin)
    # ---------------------------------------------------------------- head
    hz = 1.43 + 0.14 + 0.02
    ho, hh = L.head2("Head", (0.035 + b * 0.05, 0.0, hz), 0.11, 0.1, 0.14, skin_face, None, None, None, parent=root, nose=0.75, chin=0.6, jaw=1.7, cheek=1.6, skull_back=1.12,
                     brow=0.85, double_chin=0.5, smile=0.3, textured=True, yaw=-0.6, seed=3)
    L.eyes2(ho, hh, mat("iris_k", "#4a3020", rough=0.2))
    # hair: shell + curls -> one unioned mesh in head space
    cov = mc.standard_hairline(front=0.3, back=-0.5, side=0.1)
    shell = mc.hair_cap(ho, hair_m, cov, thick=0.014, seed=2)
    rnd = random.Random(5)
    curls = [shell]
    sx, sy, sz = hh["sx"], hh["sy"], hh["sz"]
    for _ in range(170):
        v = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.55, 1)))
        if v.length < 0.2:
            continue
        v.normalize()
        if cov((v.x, v.y, v.z)) < 0.6:
            continue
        r = rnd.uniform(0.026, 0.04)
        curls.append(blob("curl", (v.x * (sx + 0.016), v.y * (sy + 0.018), v.z * (sz + 0.016)), (r, r, r), hair_m, 10, parent=ho))
    hair = union_remesh(curls, "Hair", voxel=0.0035, smooth_iter=3, parent=ho, mats=[hair_m], decimate=0.14,
                        uv_fn=lambda co, n: (math.atan2(co.y, co.x) * 0.05, co.z * 0.6))
    mc.glasses(ho, hh, black, eye_z=0.12, r=0.029)
    # headphones round the neck (cups hang at the collarbone), cord down to the Walkman
    ph = mat("hp_orange", "#ff7a1a", rough=0.7)
    for sg in (-1, 1):
        p0, n0 = surf.hit((0.35, sg * 0.085, 1.34), (-1, 0, 0))
        if p0 is not None:
            cyl("hp_cup", tuple(p0 + n0 * 0.022), 0.04, 0.032, ph, axis="x", seg=20, parent=root)
            cyl("hp_pad", tuple(p0 + n0 * 0.004), 0.036, 0.012, mat("hp_pad", "#222226", rough=0.9), axis="x", seg=20, parent=root)
    strand("hp_band", [(0.17, -0.085, 1.36), (0.1, -0.1, 1.45), (-0.02, -0.095, 1.5), (-0.085, 0.0, 1.5), (-0.02, 0.095, 1.5), (0.1, 0.1, 1.45), (0.17, 0.085, 1.36)], 0.009, 0.009, black, parent=root, segs=7, rings=26)
    # Walkman clipped to the hem on the camera side
    orange = mat("walkman_o", "#ff8a2a", rough=0.4)
    p1, n1 = surf.hit((0.1, -0.5, 0.86), (0, 1, 0))
    if p1 is not None:
        w = box("walkman", tuple(p1 + n1 * 0.016), (0.035, 0.014, 0.062), orange, 0.006, parent=root)
        box("wk_window", (w.location.x + 0.0, w.location.y - 0.013, w.location.z + 0.02), (0.016, 0.003, 0.016), mat("wk_win", "#35f2ff", rough=0.2, em=1.2), 0.002, parent=root)
        box("wk_btns", (w.location.x, w.location.y - 0.013, w.location.z - 0.03), (0.022, 0.003, 0.006), mat("wk_btn", "#f1eee6", rough=0.5), 0.002, parent=root)
        strand("wk_cord", [(w.location.x - 0.02, w.location.y - 0.01, w.location.z + 0.055), (0.0, -0.215, 1.1), (0.02, -0.2, 1.35), (0.0, -0.17, 1.43)], 0.004, 0.004, black, parent=root, segs=5, rings=18)
    # shirt collar peeking out of the sweater rib: two points
    for sg in (-1, 1):
        p2, n2 = surf.hit((0.25, sg * 0.05, 1.47), (-1, 0, 0))
        if p2 is not None:
            box("collarpt", tuple(p2 + n2 * 0.006 + Vector((0.0, 0, 0.012))), (0.04, 0.02, 0.005), white, 0.003, rot=(0, 0.5, sg * -0.45), parent=root)
    return root, ho, hh, body, surf

if __name__ == "__main__":
    r, *_ = build_kaja()
    mc.finish(r, "hero")
