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

def kaja_gun(gp, sleeve, cuff, skin):
    """Flintlock shouldered like a rifle: butt in the shoulder pocket, right arm bent with the hand on the grip under the lock.
    (The left/support hand is the ArmB mesh, which player.gd swings forward onto the fore-end while aiming.)"""
    # right arm: shoulder -> elbow (down) -> forearm up to the grip
    ctrl = [(0.0, 0, 0.0, 0.075, 0.075), (0.045, 0, -0.14, 0.066, 0.066), (0.12, 0, -0.245, 0.055, 0.053), (0.235, 0, -0.205, 0.045, 0.043), (0.33, 0, -0.12, 0.036, 0.036)]
    mc.arm_loft("arm", gp, sleeve, skin, {}, path=ctrl, ref=(0, 1, 0), cuff=cuff, hand_dir=(0.45, 0.0, 0.35), side=1, thick=1.0)
    # stock: butt plate -> wrist -> fore-end, with a swept comb
    loft("stock", [(-0.11, 0, -0.045, 0.062, 0.022), (0.0, 0, -0.05, 0.05, 0.021), (0.17, 0, -0.045, 0.036, 0.02), (0.36, 0, -0.035, 0.03, 0.02),
                   (0.55, 0, -0.012, 0.03, 0.02), (0.82, 0, 0.0, 0.026, 0.02)], [WOOD_], rings=26, segs=14, parent=gp, ref=(0, 0, 1), perim=0.3)
    box("buttplate", (-0.115, 0, -0.045), (0.006, 0.024, 0.066), BRASS_, 0.003, parent=gp)
    box("lock", (0.42, -0.021, 0.0), (0.06, 0.005, 0.026), BRASS_, 0.004, parent=gp)
    box("hammer", (0.38, -0.012, 0.062), (0.012, 0.01, 0.04), BRASS_, 0.003, rot=(0, -0.5, 0), parent=gp)
    box("pan", (0.47, -0.01, 0.028), (0.026, 0.012, 0.007), BRASS_, 0.002, parent=gp)
    box("guard", (0.33, 0, -0.085), (0.05, 0.007, 0.012), BRASS_, 0.003, parent=gp)
    box("trigger", (0.34, 0, -0.07), (0.007, 0.005, 0.02), IRON_, 0.002, parent=gp)
    cyl("barrel", (1.0, 0, 0.03), 0.03, 1.0, IRON_, axis="x", seg=14, parent=gp)
    cyl("bell", (1.5, 0, 0.03), 0.05, 0.07, BRASS_, axis="x", seg=14, parent=gp, r2=0.032)
    for x in (0.6, 0.85, 1.1, 1.35):
        cyl("band", (x, 0, 0.03), 0.037, 0.024, BRASS_, axis="x", seg=12, parent=gp)
    box("ramrod", (0.9, 0, -0.008), (0.4, 0.006, 0.006), mat("ramrod", "#c9b27a", rough=0.5), 0.002, parent=gp)
    box("sight", (1.4, 0, 0.066), (0.01, 0.006, 0.012), BRASS_, 0.002, parent=gp)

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
        if c.z < 0.895:
            return 0
        if c.z < 0.93:
            return 2
        if c.z > 1.455:
            return 2
        return 1
    body = union_remesh(parts, "Body", voxel=0.0065, smooth_iter=5, parent=root, mats=[jeans, knit, rib], uv_fn=cyl_uv(lambda z: (0.0, 0.0), 1.25), mat_fn=mat_fn, decimate=0.1, cuts_z=(0.895, 0.93, 1.455))
    surf = Surface(body)
    # ---------------------------------------------------------------- legs (hip pivots), starting inside the pelvis
    for pname, y in (("LegL", -0.105 * S["hip"]), ("LegR", 0.105 * S["hip"])):
        piv = empty(pname, (0, y, 0.84), root)
        mc.leg_loft("leg", piv, S, [jeans, jeans_hem], bands=[(0.93, 0), (1.0, 1)], th=1.12)
        mc.shoe(piv, 1 if y > 0 else -1, "sneaker", shoe_w, sole, accent)
    # ---------------------------------------------------------------- arms
    armb = empty("ArmB", (0.0, sh_y, 1.375), root)
    skin_img = L.face_texture("kaja_face", "#f0c4a0", "#b4605a", "#2b1a12", brow_arch=0.5, smile=0.3, brow_thick=1.1, bags=0.0)
    skin_face = L.textured_skin_material("kaja_face_m", skin_img)
    skin = mc.skin_mat("#f0c4a0")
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
