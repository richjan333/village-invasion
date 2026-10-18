# Kaja refinement pass (2026-10-17): takes the Codex hero.glb (git 58874f0, "Hero split into NearArm + WeaponSocket") and brings it to the
# reference docs/reference/kaja_target_chatgpt.webp: dark curly hair, round glasses, smaller eyes, no backpack, deeper teal jacket with dark ribs,
# orange sleeve patch, blue/white sneakers, lighter skin. Keeps every animated node (GunPivot/NearArm/WeaponSocket/Flintlock/ArmB/LegL/LegR).
# usage: blender -b --python tools/kaja_refine.py -- <in.glb> <out.glb>      (run from the repo root; default in=out=assets/models/hero.glb)
import bpy, bmesh, math, sys, os, random
from mathutils import Vector, Matrix
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["assets/models/hero.glb", "assets/models/hero.glb"]
SRC, OUT = argv[0], argv[1]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import charlib as L
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
root = bpy.data.objects["HeroCodex"]
st = bpy.data.objects["Static_body_head_details"]
na = bpy.data.objects["NearArm"]
gp = bpy.data.objects["GunPivot"]
me = st.data
mi = {m.name: i for i, m in enumerate(me.materials)}

def setcol(name, rgb, rough=None, metal=None):
    m = bpy.data.materials[name]
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    m.diffuse_color = (*rgb, 1.0)
    if rough is not None: b.inputs["Roughness"].default_value = rough
    if metal is not None: b.inputs["Metallic"].default_value = metal
def lin(h):
    return L.lin(h)[:3]

# ---------------------------------------------------------------- 1. colours
setcol("skin_peach", lin("#f0b088"))
setcol("ear_warm", lin("#e89a74"))
setcol("jacket_teal", lin("#1b7570"), rough=0.6)
setcol("jacket_rib", lin("#0f4f4b"), rough=0.7)
setcol("jacket_seam", lin("#0c3f3c"))
setcol("jeans_indigo", lin("#2f4a8c"))
setcol("jeans_cuffs", lin("#4a66a6"))
setcol("denim_seam", lin("#24396f"))
setcol("sneaker_blue", lin("#2e4b9c"), rough=0.5)
setcol("sole_ivory", lin("#f4efe4"))
setcol("gun_brass", lin("#d8a63a"), rough=0.3, metal=0.5)
setcol("walkman_orange", lin("#e8862c"))
setcol("belt_dark_brown", lin("#3a2214"))
hair_m = L.mat("hair_dark_curl", "#2a1812", rough=0.75)
rim_m = L.mat("glasses_rim", "#1a1a1e", rough=0.35, metal=0.3)
orange_m = L.mat("patch_orange", "#ee8a2e", rough=0.5)
orange_d = L.mat("patch_orange_dark", "#c86a1c", rough=0.5)

# ---------------------------------------------------------------- 2. backpack off
bp = bpy.data.objects.get("Backpack")
if bp:
    bpy.data.objects.remove(bp, do_unlink=True)

# ---------------------------------------------------------------- 3. head measurements before touching the mesh
def mat_pts(obj, name, pred=None):
    d = obj.data; idx = {m.name: i for i, m in enumerate(d.materials)}[name]
    vs = set()
    for p in d.polygons:
        if p.material_index == idx and (pred is None or pred(p)):
            vs.update(p.vertices)
    return [d.vertices[v].co.copy() for v in vs]
eye_c = {}
for sgn in (-1, 1):
    pts = mat_pts(st, "eyewhite_cream", lambda p: sgn * me.vertices[p.vertices[0]].co.y > 0)
    eye_c[sgn] = sum(pts, Vector()) / len(pts)
ear_c = {}
for sgn in (-1, 1):
    pts = mat_pts(st, "ear_warm", lambda p: sgn * me.vertices[p.vertices[0]].co.y > 0)
    ear_c[sgn] = sum(pts, Vector()) / len(pts)
head_pts = mat_pts(st, "skin_peach", lambda p: me.vertices[p.vertices[0]].co.z > 1.33)
hair_pts = mat_pts(st, "hair_dark_cocoa")
HC = Vector((0.12, 0.0, 1.46))          # head centre (skin x -0.07..0.31, y -0.22..0.22, z 1.32..1.57)

# ---------------------------------------------------------------- 4. smaller eyes (scaled about their centre, pushed a hair outwards)
bm = bmesh.new(); bm.from_mesh(me)
surf_before = L.Surface(st)
for sgn in (-1, 1):
    c = eye_c[sgn]
    n = Vector((1, 0, 0))
    h, nn = surf_before.hit(c + Vector((0.3, 0, 0)), (-1, 0, 0))
    if nn is not None: n = nn
    for v in bm.verts:
        if sgn * v.co.y > 0 and (v.co - c).length < 0.075 and v.co.x > 0.18:
            # only eye material verts: check link faces
            if any(me.materials[f.material_index].name in ("eyewhite_cream", "pupilblack_dark") for f in v.link_faces):
                v.co = c + (v.co - c) * 0.68 + n * 0.004
# ---------------------------------------------------------------- 5. remove the old hair shell from the body mesh
hair_idx = mi["hair_dark_cocoa"]
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == hair_idx], context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.to_mesh(me); bm.free()
me.update()
surf = L.Surface(st)

HAIR_AND_GLASSES = r'''
# ---------------------------------------------------------------- 6. new hair: a pile of round curls, union-remeshed into one mass
rnd = random.Random(11)
def coverage(v):
    """1 = hair, 0 = bare. v = unit direction from the head centre."""
    if v.x > 0.45:                                              # forward: hair only high on the forehead, glasses stay free
        return 1.0 if v.z > 0.62 else 0.0
    if v.z > 0.42: return 1.0                                   # crown
    if v.x < -0.15 and v.z > -0.45: return 1.0                  # back of the head down to the nape
    if abs(v.y) > 0.62 and v.z > 0.05 and v.x < 0.35: return 1.0   # sides above the ears
    return 0.0
def curl_at(c, rad):
    # charlib.join() keeps the first object's transform, so bake the position into the vertices and leave the object at the origin
    o = L.blob("curl", (0, 0, 0), (rad, rad, rad), hair_m, 10)
    o.data.transform(Matrix.Translation(c))
    return o
curls = []
N = 420
golden = math.pi * (3 - math.sqrt(5))
for i in range(N):
    z = 1 - 2 * (i + 0.5) / N
    r = math.sqrt(1 - z * z); th = golden * i
    v = Vector((r * math.cos(th), r * math.sin(th), z))
    if coverage(v) < 0.5: continue
    o = HC + v * 0.6
    h, n = surf.hit(o, -v)
    if h is None: continue
    rad = rnd.uniform(0.040, 0.056)
    if v.z > 0.6: rad *= 1.15                                    # bigger curls on the crown for volume
    c = h + n * (rad * (0.4 if v.x > 0.45 else 0.55))
    curls.append(curl_at(c, rad))
# second, outer layer on the crown/back for the "big pile" silhouette
for i in range(140):
    z = 1 - 2 * (i + 0.5) / 140
    r = math.sqrt(1 - z * z); th = golden * i + 1.3
    v = Vector((r * math.cos(th), r * math.sin(th), z))
    if not ((v.z > 0.3 and v.x < 0.4) or v.z > 0.7 or (v.x < -0.3 and v.z > -0.2)): continue
    h, n = surf.hit(HC + v * 0.6, -v)
    if h is None: continue
    rad = rnd.uniform(0.048, 0.064)
    c = h + n * (rad * (1.45 if v.z > 0.55 else 1.1))
    curls.append(curl_at(c, rad))
hair = L.union_remesh(curls, "Hair", voxel=0.0075, smooth_iter=3, parent=root, mats=[hair_m], decimate=0.22,
                      uv_fn=lambda co, n: (math.atan2(co.y, co.x) * 0.05, co.z * 0.6))
print("HAIR tris", sum(len(p.vertices) - 2 for p in hair.data.polygons))

# ---------------------------------------------------------------- 7. round glasses
def torus(name, loc, normal, R, r, m, parent):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=28, minor_segments=8, location=(0, 0, 0))
    o = bpy.context.object; o.name = name
    o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth = True
    q = Vector(normal).to_track_quat("Z", "Y")
    o.rotation_euler = q.to_euler(); o.location = loc; o.parent = parent
    return o
rims = {}
for sgn in (-1, 1):
    c = eye_c[sgn]
    h, n = surf.hit(c + Vector((0.3, 0, 0)), (-1, 0, 0))
    n = (n if n is not None else Vector((1, 0, 0))).normalized()
    loc = c + n * 0.022
    rims[sgn] = (loc, n)
    torus("glass_rim", tuple(loc), n, 0.048, 0.0045, rim_m, root)
# bridge between the rims (over the nose)
a, b = rims[-1][0], rims[1][0]
mid = (a + b) / 2 + Vector((0.012, 0, 0.004))
inner_a = a + (b - a).normalized() * 0.048; inner_b = b + (a - b).normalized() * 0.048
L.strand("glass_bridge", [tuple(inner_a), tuple(mid), tuple(inner_b)], 0.004, 0.004, rim_m, parent=root, segs=6, rings=6)
# temples back to the ears, hugging the head
for sgn in (-1, 1):
    loc, n = rims[sgn]
    side = Vector((0, sgn, 0))
    start = loc + side * 0.05
    ear = ear_c[sgn]
    end = Vector((ear.x - 0.01, ear.y + sgn * 0.012, ear.z + 0.07))
    pts = [start]
    for t in (0.33, 0.66):
        p = start.lerp(end, t)
        hh, nn = surf.hit(Vector((p.x, sgn * 0.6, p.z)), (0, -sgn, 0))
        if hh is not None: p = hh + nn * 0.006
        pts.append(p)
    pts.append(end)
    L.strand("glass_temple", [tuple(p) for p in pts], 0.0042, 0.0036, rim_m, parent=root, segs=6, rings=10)

'''
# ---------------------------------------------------------------- 8b. head onto the stock (cheek weld) + gun lifted to the cheek
HEAD_TILT = 0.07                      # rad, top of the head rolls toward the camera side (-y) onto the stock comb
GUN_LIFT = Vector((-0.04, 0.0, 0.03))      # butt tucked into the shoulder ball, comb up to the cheek
tilt = Matrix.Rotation(HEAD_TILT, 4, "X")
piv = Vector((0.12, 0.0, 1.31))
head_mats = {mi[n] for n in ("skin_peach", "ear_warm", "eyewhite_cream", "pupilblack_dark")}
bm = bmesh.new(); bm.from_mesh(me)
for v in bm.verts:
    if v.co.z > 1.30 and any(f.material_index in head_mats for f in v.link_faces):
        w = 1.0 if v.co.z > 1.36 else (v.co.z - 1.30) / 0.06
        v.co = v.co.lerp(piv + tilt @ (v.co - piv), w)
bm.to_mesh(me); bm.free(); me.update()
# rebuild things that were placed on the untilted head: hair, glasses
for o in list(root.children_recursive):
    if o.name.startswith(("glass_", "Hair")):
        bpy.data.objects.remove(o, do_unlink=True)
surf = L.Surface(st)
for sgn in (-1, 1):
    c = eye_c[sgn]; eye_c[sgn] = piv + tilt @ (c - piv)
    c = ear_c[sgn]; ear_c[sgn] = piv + tilt @ (c - piv)
HC = piv + tilt @ (HC - piv)
exec(HAIR_AND_GLASSES)

fl = bpy.data.objects["Flintlock"]
fl.data.transform(Matrix.Translation(GUN_LIFT))
ws = bpy.data.objects["WeaponSocket"]
ab = bpy.data.objects["ArmB"]

# ---------------------------------------------------------------- 8c. arms and fists rebuilt (all in GunPivot-local coordinates = world - gp.location)
skin_m = bpy.data.materials["skin_peach"]
teal_m = bpy.data.materials["jacket_teal"]
rib_m = bpy.data.materials["jacket_rib"]
for nm in ("NearArm", "Left_support_arm"):
    o = bpy.data.objects.get(nm)
    if o: bpy.data.objects.remove(o, do_unlink=True)

def placed_blob(semi, M, m):
    o = L.blob("fpart", (0, 0, 0), semi, m, 12)
    o.data.transform(M)
    return o
def frame(A, U, V, c):
    """4x4 matrix with columns A (grip axis), U, V and translation c."""
    M = Matrix.Identity(4)
    for i, vec in enumerate((A, U, V)):
        for r in range(3): M[r][i] = vec[r]
    for r in range(3): M[r][3] = c[r]
    return M
def fist(name, center, A, U, V, R, palm_deg, finger_degs, thumb_degs, thumb_x, parent, x_sign=1.0, size=1.0, wrist=None):
    """Chunky mitten fist wrapped round a grip. A = grip axis (unit), U/V = ring plane basis; angle t -> U cos t + V sin t.
    R = ring radius of the finger chain; palm sits at palm_deg; four finger chains along A, thumb chain offset thumb_x along A."""
    A, U, V = Vector(A).normalized(), Vector(U).normalized(), Vector(V).normalized()
    c = Vector(center)
    d = lambda deg: U * math.cos(math.radians(deg)) + V * math.sin(math.radians(deg))
    parts = []
    # palm: a thick rounded slab on the ring at palm_deg; axes (along A, radial, tangential)
    pr = d(palm_deg); pt = A.cross(pr)
    parts.append(placed_blob((0.062 * size, 0.034 * size, 0.056 * size), frame(A, pr, pt, c + pr * (R - 0.002)), skin_m))
    # four fingers: chains of balls round the grip
    fr = 0.021 * size
    for k in range(4):
        xo = (k - 1.5) * 0.026 * size * x_sign
        for j, deg in enumerate(finger_degs):
            r = fr * (1.2 if j == 0 else 1.0)
            parts.append(L.blob("f", tuple(c + A * xo + d(deg) * (R + 0.002)), (r, r, r), skin_m, 10))
            # connective segment between consecutive balls
            if j > 0:
                mid = c + A * xo + (d(deg) + d(finger_degs[j - 1])).normalized() * (R + 0.002)
                parts.append(L.blob("f", tuple(mid), (fr * 0.95, fr * 0.95, fr * 0.95), skin_m, 8))
    # thumb: chain over the other side
    tr = 0.019 * size
    for j, deg in enumerate(thumb_degs):
        parts.append(L.blob("t", tuple(c + A * thumb_x + d(deg) * (R + 0.001)), (tr, tr, tr), skin_m, 10))
        if j > 0:
            mid = c + A * thumb_x + (d(deg) + d(thumb_degs[j - 1])).normalized() * (R + 0.001)
            parts.append(L.blob("t", tuple(mid), (tr * 0.95, tr * 0.95, tr * 0.95), skin_m, 8))
    # wrist: a short chain from the back of the palm to the sleeve cuff centre, so the cuff sinks into the mitten
    stub = c + pr * (R + 0.022)
    parts.append(L.blob("w", tuple(stub), (0.04 * size, 0.034 * size, 0.04 * size), skin_m, 10))
    if wrist is not None:
        wv = Vector(wrist)
        for t in (0.5, 1.0):
            q = stub.lerp(wv, t)
            parts.append(L.blob("w", tuple(q), (0.036, 0.033, 0.036), skin_m, 10))
    o = L.union_remesh(parts, name, voxel=0.005, smooth_iter=4, parent=parent, mats=[skin_m], decimate=0.2,
                       uv_fn=lambda co, n: (co.x * 2, co.z * 2))
    return o

def sleeve(name, path_pts, radii, parent, M_local=None, ball=True):
    """Jacket sleeve along a polyline (list of Vector, parent-local) with rib cuff at the end; one union-remeshed mesh."""
    ctrl = [(p.x, p.y, p.z, r, r) for p, r in zip(path_pts, radii)]
    parts = [L.loft(name + "_l", ctrl, [teal_m], rings=28, segs=20, ref=(0, 1, 0), perim=0.4)]
    if ball:
        r0 = radii[0] * 1.08
        parts.append(L.blob(name + "_ball", tuple(path_pts[0]), (r0, r0 * 0.95, r0 * 0.95), teal_m, 16))
    # cuff ring: last 12 % of the path, slightly wider
    samples = [Vector(sp[:3]) for sp in L.sample_ctrl([list(c) + [2.0, 0.0, 0.0] for c in ctrl], 50)]
    cuff_ctrl = [(p.x, p.y, p.z, radii[-1] * 1.07, radii[-1] * 1.07) for p in samples[43:50]]
    parts.append(L.loft(name + "_cuff", cuff_ctrl, [rib_m], rings=8, segs=20, ref=(0, 1, 0), perim=0.4))
    def mfn(c, n):
        i = min(range(50), key=lambda k: (samples[k] - c).length_squared)
        return 1 if i >= 43 else 0
    o = L.union_remesh(parts, name, voxel=0.006, smooth_iter=3, parent=parent, mats=[teal_m, rib_m], mat_fn=mfn, decimate=0.16,
                       uv_fn=lambda co, n: (math.atan2(co.y, co.z) * 0.06, co.x * 0.5))
    if M_local is not None:
        o.data.transform(M_local)
    return o

G = gp.location
# grip geometry (GunPivot-local, after GUN_LIFT): flintlock wrist and fore-end
FL_WRIST = Vector((0.205, -0.012, 0.062)) + GUN_LIFT
FL_FORE = Vector((0.54, -0.075, 0.042)) + GUN_LIFT
# carbine (tools/make_carbine_e58.py coordinates) after the socket offset CARB_SHIFT baked into carbine_e58.glb
CARB_SHIFT = Vector((-0.02, 0.0, 0.0))      # keep in sync with tools/carbine_e58_offset.py and the e58 muzzle length in player.gd
CB_GRIP = Vector((0.338, -0.07, -0.04)) + CARB_SHIFT
CB_FORE = Vector((0.57, -0.07, 0.068)) + CARB_SHIFT
W1 = Vector((0.20, -0.085, -0.045))     # below and slightly to the camera side of the fist, so the cuff never covers the knuckles       # near sleeve cuff centre: on the camera side of both grips, inside both near fists
W2 = Vector((0.52, -0.078, -0.025))      # support sleeve cuff centre: below both fore-ends, inside both support fists
print("W1", tuple(round(v, 3) for v in W1), "W2", tuple(round(v, 3) for v in W2))

# near (firing) arm: shoulder -> elbow hanging below the gun -> wrist at W1
near_path = [Vector((0, 0, 0)), Vector((0.05, -0.02, -0.11)), Vector((0.10, -0.035, -0.20)), Vector((0.15, -0.04, -0.15)), W1 + Vector((-0.04, 0.0, -0.05)), W1]
sleeve("NearArm", near_path, [0.098, 0.09, 0.082, 0.076, 0.071, 0.068], gp)
# support arm (built in the aim pose in GunPivot-local coords, then moved into ArmB-local: ArmB.rotation.y = -pi/2 when aiming)
S = ab.location - G
sup_path = [S, S + Vector((0.07, -0.02, -0.18)), S + Vector((0.20, -0.10, -0.29)), S + Vector((0.36, -0.33, -0.22)), W2 + Vector((-0.04, 0.05, -0.05)), W2]
M_ab = Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation(-S)
sleeve("Left_support_arm", sup_path, [0.098, 0.09, 0.082, 0.076, 0.071, 0.068], ab, M_local=M_ab)

# fists for the flintlock: children of the Flintlock mesh so they show/hide with it
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# right hand on the stock wrist from the camera side: palm at the near side, fingers wrap under to the far side, thumb over the top
fist("HandNear", FL_WRIST, X, Y, Z, 0.066, 195, [235, 275, 315, 350], [150, 105, 65], 0.04, fl, wrist=W1, size=1.3)
# left hand under the fore-end: palm below, fingers wrap up the far side, thumb up the near side
fist("HandSupport", FL_FORE, X, Y, Z, 0.062, 268, [305, 345, 25, 60], [225, 185, 150], 0.035, fl, wrist=W2, size=1.3)
# fists for the carbine: under WeaponSocket/CarbineHands (player.gd shows them only with the carbine)
ch = L.empty("CarbineHands", (0, 0, 0), ws)
# pistol grip: vertical axis; U = +y (far side), V = +x (front); fingers wrap from the near side (180) round the front (90) to the far side
fist("CarbineHandNear", CB_GRIP, Z, Y, X, 0.040, 190, [140, 95, 50, 10], [230, 275, 320], 0.035, ch, x_sign=-1.0, size=1.3, wrist=W1)
fist("CarbineHandSupport", CB_FORE, X, Y, Z, 0.052, 268, [305, 345, 25, 60], [225, 185, 150], 0.035, ch, wrist=W2, size=1.3)

# ---------------------------------------------------------------- 8d. orange patch on the near (camera-side) upper sleeve
na = bpy.data.objects["NearArm"]
nsurf = L.Surface(na)
# BVHTree.FromObject works in the mesh's local space; NearArm sits at identity under GunPivot, so cast in GunPivot-local coords
for x_try, z_try in ((0.04, -0.06), (0.03, -0.04), (0.05, -0.08), (0.06, -0.1)):
    h, n = nsurf.hit(Vector((x_try, -0.9, z_try)), (0, 1, 0))
    if h is not None: break
if h is not None:
    n = n.normalized()
    loc_local = h + n * 0.004
    rot = n.to_track_quat("Y", "Z").to_euler()
    # box semi (x, y, z): y is thickness (along the normal)
    p1 = L.box("patch", tuple(loc_local), (0.034, 0.006, 0.026), orange_d, 0.004, parent=gp)
    p1.rotation_euler = rot
    p2 = L.box("patch_in", tuple(loc_local + n * 0.004), (0.026, 0.005, 0.018), orange_m, 0.003, parent=gp)
    p2.rotation_euler = rot
    print("PATCH at", tuple(round(v, 3) for v in (h + gp.location)))
else:
    print("PATCH: no hit")



# ---------------------------------------------------------------- 9. export
bpy.ops.object.select_all(action="DESELECT")
root.select_set(True)
for o in root.children_recursive: o.select_set(True)
bpy.context.view_layer.objects.active = root
tri = sum(sum(len(f.vertices) - 2 for f in o.data.polygons) for o in root.children_recursive if o.type == "MESH")
print("TOTAL tris", tri)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
print("EXPORT DONE", OUT)
