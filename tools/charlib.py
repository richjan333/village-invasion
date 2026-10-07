# Organic modelling helpers for the character models (Blender, run through tools/make_characters.py).
#
# Everything here builds smooth meshes directly with bmesh instead of stacking primitives:
#   loft()      - a tube / limb / torso swept along a spline with elliptical (super-ellipse) sections
#   head()      - a sculpted head: brow, nose, cheeks, lips area, chin, jaw (all gaussian displacements)
#   blob(), box(), strand(), ...  - small helpers for eyes, buttons, hair clumps and so on
#
# Fabric patterns are NOT baked into image files. A fabric material is a normal Principled material whose
# *name* encodes the pattern ("pat|kind|#A|#B|#C|perimeter|p1|p2|p3|p4"); scripts/art.gd turns that name into
# the procedural shader shaders/fabric.gdshader. UV0 of every loft is (u metres around, v metres along).
import bpy, bmesh, math, random
from mathutils import Vector, noise

# ------------------------------------------------------------------ materials

def lin(h, a=1.0):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x ** 2.2 for x in c) + (a,)

def mat(name, hexcol, rough=0.8, metal=0.0, em=0.0, ehex=None):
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

KINDS = {"plain": 0, "knit": 1, "denim": 2, "shell": 3, "chevron": 4, "plaid": 5, "floral": 6, "dots": 7,
         "tweed": 8, "alien": 9, "cord": 10, "leather": 11, "stripes": 12, "apron": 13, "hair": 14, "skin": 15, "plate": 16}

def fabric(kind, a, b=None, c=None, perim=1.0, params=(0, 0, 0, 0), rough=0.9, metal=0.0):
    """A material that the game renders with the procedural fabric shader."""
    b = b or a
    c = c or a
    name = "pat|%s|%s|%s|%s|%.2f|%s" % (kind, a, b, c, perim, ",".join("%.3f" % p for p in params))
    return mat(name, a, rough=rough, metal=metal)

# ------------------------------------------------------------------ plumbing

_scene_root = None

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

def _finish(name, bm, mats, parent=None, loc=(0, 0, 0), smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location = loc
    if parent:
        o.parent = parent
    return o

def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

def gauss(x, c, s):
    return math.exp(-((x - c) / s) ** 2)

# ------------------------------------------------------------------ spline sampling

def _cr(p0, p1, p2, p3, t):
    t2, t3 = t * t, t * t * t
    return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)

def sample_ctrl(ctrl, n):
    """ctrl: list of equal-length float tuples at uniform knots; returns n Catmull-Rom samples."""
    k = len(ctrl)
    if k == 1:
        return [list(ctrl[0])] * n
    out = []
    for i in range(n):
        u = i / (n - 1) * (k - 1)
        j = min(int(u), k - 2)
        t = u - j
        p0 = ctrl[max(j - 1, 0)]
        p1 = ctrl[j]
        p2 = ctrl[j + 1]
        p3 = ctrl[min(j + 2, k - 1)]
        out.append([_cr(p0[d], p1[d], p2[d], p3[d], t) for d in range(len(p1))])
    return out

# ------------------------------------------------------------------ loft

def loft(name, ctrl, mats, bands=None, rings=24, segs=20, parent=None, loc=(0, 0, 0), ref=(1, 0, 0), jitter=0.0,
         rfun=None, cap_start=True, cap_end=True, perim=None, smooth=True, seed=0, arc=None):
    """Sweep an elliptical section along a spline.

    ctrl: list of (x, y, z, rx, ry[, exp, ox, oy]) control points - centre line plus section half-axes along the local
          'forward' (rx) and 'side' (ry) frame vectors; exp = super-ellipse exponent (2 round, 4 squarish); ox/oy offset.
    mats: list of Blender materials; bands: list of (end_fraction, material_index) along the path (default: all mats[0]).
    ref:  reference vector for the 'forward' frame axis (use (0,0,1) for limbs that run along X).
    Section angle 0 faces local forward, 0.25 faces +side. UV0 = (angle*perimeter, metres along path)."""
    full = []
    for c in ctrl:
        c = list(c)
        while len(c) < 8:
            c.append([2.0, 0.0, 0.0][len(c) - 5])
        full.append(c)
    S = sample_ctrl(full, rings)
    pts = [Vector(s[:3]) for s in S]
    refv = Vector(ref)
    bm = bmesh.new()
    verts = []
    lengths = [0.0]
    for i in range(1, rings):
        lengths.append(lengths[-1] + (pts[i] - pts[i - 1]).length)
    mean_r = sum((s[3] + s[4]) * 0.5 for s in S) / rings
    P = perim if perim is not None else 2 * math.pi * mean_r
    rng = random.Random(seed)
    for i in range(rings):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, rings - 1)]
        T = (b - a)
        if T.length < 1e-6:
            T = Vector((0, 0, 1))
        T.normalize()
        F = refv - T * refv.dot(T)
        if F.length < 1e-4:
            F = Vector((0, 0, 1)) - T * T.z
        F.normalize()
        Sv = Vector((0, 1, 0)) - T * T.y - F * Vector((0, 1, 0)).dot(F)
        if Sv.length < 1e-4:
            Sv = T.cross(F)
        Sv.normalize()
        rx, ry, ex, ox, oy = S[i][3], S[i][4], S[i][5], S[i][6], S[i][7]
        row = []
        nk = segs + 1 if arc else segs
        for k in range(nk):
            th = 2 * math.pi * ((arc[0] + (arc[1] - arc[0]) * k / segs) if arc else k / segs)
            c, s = math.cos(th), math.sin(th)
            e = 2.0 / max(ex, 0.5)
            cx = math.copysign(abs(c) ** e, c)
            sy = math.copysign(abs(s) ** e, s)
            sc = 1.0
            if rfun:
                sc = rfun(i / (rings - 1), th, pts[i])
            p = pts[i] + F * (ox + rx * cx * sc) + Sv * (oy + ry * sy * sc)
            if jitter:
                p += Vector((noise.noise(p * 9.0 + Vector((seed, 0, 0))), noise.noise(p * 9.0 + Vector((0, seed, 3))), noise.noise(p * 9.0 + Vector((5, 0, seed))))) * jitter
            row.append(bm.verts.new(p))
        verts.append(row)
    idx = {}
    for r, row in enumerate(verts):
        for k, v in enumerate(row):
            idx[v] = (r, k)
    faces = []
    for r in range(rings - 1):
        for k in range(segs):
            k2 = (k + 1) % segs if not arc else k + 1
            f = bm.faces.new((verts[r][k], verts[r][k2], verts[r + 1][k2], verts[r + 1][k]))
            f.smooth = smooth
            frac = (r + 0.5) / (rings - 1)
            mi = 0
            if bands:
                for end, m in bands:
                    if frac <= end:
                        mi = m
                        break
                else:
                    mi = bands[-1][1]
            f.material_index = mi
            faces.append(f)
    if cap_start and not arc:
        f = bm.faces.new(verts[0][::-1])
        f.smooth = smooth
        f.material_index = bands[0][1] if bands else 0
        faces.append(f)
    if cap_end and not arc:
        f = bm.faces.new(verts[-1])
        f.smooth = smooth
        f.material_index = bands[-1][1] if bands else 0
        faces.append(f)
    if not arc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        ks = [idx[v][1] for v in f.verts]
        has_last = (segs - 1) in ks
        for l in f.loops:
            r, k = idx[l.vert]
            if arc:
                u = arc[0] + (arc[1] - arc[0]) * k / segs
            else:
                u = k / segs
                if k == 0 and has_last:
                    u = 1.0
            l[uv].uv = (u * P, lengths[r])
    return _finish(name, bm, mats, parent, loc, smooth)

# ------------------------------------------------------------------ primitives

def blob(name, loc, semi, m, seg=16, rot=(0, 0, 0), parent=None):
    """Ellipsoid with semi-axes `semi`."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg // 2), radius=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * semi[0], v.co.y * semi[1], v.co.z * semi[2]))
    if any(rot):
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=__import__("mathutils").Euler(rot).to_matrix())
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            l[uv].uv = (l.vert.co.x * 4, l.vert.co.z * 4)
    return _finish(name, bm, [m], parent, loc)

def box(name, loc, semi, m, round=0.01, rot=(0, 0, 0), parent=None, seg=2):
    """Rounded box with semi-axes `semi` (bevelled, smooth-shaded)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * semi[0], v.co.y * semi[1], v.co.z * semi[2]))
    if round > 0:
        edges = list(bm.edges)
        bmesh.ops.bevel(bm, geom=edges, offset=round, segments=seg, profile=0.5, affect="EDGES")
    if any(rot):
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=__import__("mathutils").Euler(rot).to_matrix())
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            l[uv].uv = (l.vert.co.x * 2, l.vert.co.z * 2)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _finish(name, bm, [m], parent, loc)

def strand(name, pts, r0, r1, m, parent=None, segs=8, rings=None, loc=(0, 0, 0), flat=1.0, ref=(0, 1, 0)):
    """A tapered tube through the given points (hair locks, moustache, cords, tails)."""
    rings = rings or max(6, len(pts) * 3)
    ctrl = []
    n = len(pts)
    for i, p in enumerate(pts):
        t = i / max(n - 1, 1)
        r = r0 + (r1 - r0) * t
        ctrl.append((p[0], p[1], p[2], r, r * flat))
    return loft(name, ctrl, [m], rings=rings, segs=segs, parent=parent, loc=loc, ref=ref)

def cyl(name, loc, r, length, m, axis="z", seg=12, parent=None, r2=None):
    """Capped cylinder / cone frustum along an axis, centred on loc."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=(r if r2 is None else r2), depth=length)
    if axis == "x":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=__import__("mathutils").Matrix.Rotation(math.pi / 2, 3, "Y"))
    elif axis == "y":
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=__import__("mathutils").Matrix.Rotation(math.pi / 2, 3, "X"))
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            l[uv].uv = (l.vert.co.x * 3, l.vert.co.z * 3)
    return _finish(name, bm, [m], parent, loc)

def join(objs, name, parent=None):
    """Join mesh objects that share nothing but a parent into one mesh (multiple material slots)."""
    objs = [o for o in objs if o is not None]
    if not objs:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    j = bpy.context.view_layer.objects.active
    j.name = name
    if parent:
        j.parent = parent
    return j

# ------------------------------------------------------------------ head

def head(name, center, sx, sy, sz, skin, parent=None, nose=1.0, nose_hook=0.0, nose_up=0.0, chin=1.0, jaw=1.0, cheek=1.0, brow=1.0,
         forehead=1.0, lip=1.0, double_chin=0.0, ear=1.0, eye_gap=0.4, seg=44, noise_amp=0.0, yaw=0.0, seed=1):
    """Sculpted head. Unit sphere (x forward, y left, z up) displaced by features, then scaled to semi-axes sx, sy, sz.
    Returns (object, helpers) where helpers holds attachment points in the head's local space."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg * 2 // 3, radius=1.0)
    rnd = random.Random(seed)
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        n = Vector((x, y, z))
        d = Vector((0, 0, 0))
        front = smoothstep(0.15, 0.75, x)
        # skull: egg shape, fuller at the back/top, tapering to the chin
        if z < -0.1:
            tpr = smoothstep(-0.1, -1.0, z)
            y *= 1 - 0.30 * tpr / max(jaw, 0.4)
            x *= 1 - 0.10 * tpr
        # brow ridge and forehead
        d += n * (0.095 * brow * gauss(z, 0.26, 0.11) * gauss(y, 0, 0.7) * front)
        d += n * (0.03 * forehead * gauss(z, 0.55, 0.2) * gauss(y, 0, 0.6) * front)
        # eye sockets
        for sgn in (-1, 1):
            d += n * (-0.05 * gauss(y, sgn * eye_gap, 0.14) * gauss(z, 0.14, 0.10) * front)
        # nose: bridge, tip, wings (tip dropped / hooked by nose_hook; lifted by nose_up)
        d += Vector((1, 0, 0)) * (0.075 * nose * gauss(y, 0, 0.085) * gauss(z, 0.06, 0.2) * front)
        tipz = -0.10 - 0.05 * nose_hook + 0.06 * nose_up
        d += Vector((1, 0, -0.25 * nose_hook)) * (0.33 * nose * gauss(y, 0, 0.13) * gauss(z, tipz, 0.13) * front)
        for sgn in (-1, 1):
            d += Vector((0.8, sgn * 0.4, 0)) * (0.085 * nose * gauss(y, sgn * 0.17, 0.08) * gauss(z, tipz - 0.02, 0.08) * front)
        # cheeks
        for sgn in (-1, 1):
            d += n * (0.085 * cheek * gauss(y, sgn * 0.5, 0.26) * gauss(z, -0.22, 0.22) * front)
        # mouth region: lip bulge, groove under it, chin and jaw line
        d += n * (0.05 * lip * gauss(y, 0, 0.32) * gauss(z, -0.42, 0.085) * front)
        d += n * (-0.04 * gauss(y, 0, 0.3) * gauss(z, -0.58, 0.05) * front)
        d += n * (0.11 * chin * gauss(y, 0, 0.27) * gauss(z, -0.8, 0.15) * front)
        d += n * (0.09 * double_chin * gauss(y, 0, 0.42) * gauss(z, -0.92, 0.12) * smoothstep(-0.2, 0.5, x))
        # temple hollows
        for sgn in (-1, 1):
            d += n * (-0.025 * gauss(y, sgn * 0.82, 0.14) * gauss(z, 0.3, 0.18))
        if noise_amp:
            d += n * (noise_amp * noise.noise(Vector((x, y, z)) * 2.6 + Vector((seed, 0, 0))))
        v.co = Vector(((x + d.x) * sx, (y + d.y) * sy, (z + d.z) * sz))
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        f.smooth = True
        for l in f.loops:
            l[uv].uv = (l.vert.co.y * 3, l.vert.co.z * 3)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromBMesh(bm)
    def hit(y, z):
        loc = tree.ray_cast(Vector((sx * 3.0, y, z)), Vector((-1, 0, 0)))[0]
        return loc.x if loc is not None else _surface_x(sx, sy, sz, y / sy, z / sz)
    o = _finish(name, bm, [skin], parent, center)
    o.rotation_euler = (0, 0, yaw)
    helpers = dict(sx=sx, sy=sy, sz=sz, eye_gap=eye_gap, hit=hit)
    return o, helpers

def face_parts(parent, _unused, h, skin, iris, brow_mat, lip_mat, eye_open=1.0, brow_tilt=0.0, brow_thick=1.0, lash=False, smile=0.0,
               eye_size=1.0, eye_z=0.14, mouth_z=-0.43, mouth_w=0.28, teeth=False, brow_len=1.0, bags=0.0, rosy=None, lip_full=1.0, brow_z=None,
               eye_spread=1.0):
    """Eyes (ball, iris, pupil, glint, lids), brows, lips, nostrils, ears; all parented to the head object and placed on the
    real sculpted surface (ray cast along -X in head space). Sizes are absolute metres scaled by k (head width / 0.094)."""
    sx, sy, sz = h["sx"], h["sy"], h["sz"]
    hit = h["hit"]
    k = sy / 0.094
    out = []
    white = mat("eyewhite", "#f3efe8", rough=0.25)
    pupil = mat("pupilblack", "#0c0a0c", rough=0.15)
    glint = mat("glint", "#ffffff", rough=0.0, em=1.0)
    for sgn in (-1, 1):
        ey = sgn * h["eye_gap"] * sy * eye_spread
        ez = eye_z * sz
        er = 0.0185 * k * eye_size
        ex = hit(ey, ez) - er * 0.45
        out.append(blob("eyeball", (ex, ey, ez), (er, er, er * eye_open ** 0.35), white, 16, parent=parent))
        out.append(blob("iris", (ex + er * 0.62, ey, ez), (er * 0.52, er * 0.6, er * 0.6 * min(eye_open, 1) ** 0.35), iris, 12, parent=parent))
        out.append(blob("pupil", (ex + er * 0.92, ey, ez), (er * 0.22, er * 0.3, er * 0.3 * min(eye_open, 1) ** 0.35), pupil, 10, parent=parent))
        out.append(blob("glint", (ex + er * 0.97, ey - sgn * er * 0.18, ez + er * 0.2), (er * 0.1, er * 0.14, er * 0.14), glint, 6, parent=parent))
        # eyelids: skin shells over the top and bottom of the eyeball
        out.append(blob("lidup", (ex + er * 0.04, ey, ez + er * (0.42 + 0.35 * (1 - eye_open))), (er * 1.05, er * 1.08, er * 0.62), skin, 14, parent=parent))
        out.append(blob("liddn", (ex + er * 0.04, ey, ez - er * 0.82), (er * 1.0, er * 1.04, er * 0.42), skin, 12, parent=parent))
        if bags:
            out.append(blob("bag", (hit(ey, ez - er * 1.5) - er * 0.1, ey, ez - er * 1.5), (er * 0.5, er * 1.15, er * 0.32 * bags), skin, 10, parent=parent))
        # eyebrow: a tapered stroke arching over the eye
        bz = (brow_z if brow_z is not None else eye_z + 0.13) * sz
        L_ = 0.05 * k * brow_len
        pts = []
        for i, t in enumerate((-1.0, -0.5, 0.0, 0.5, 1.0)):
            yy = ey + sgn * t * L_ * 0.5 * (1 if True else 0)
            zz = bz + (0.012 * k) * (1 - t * t) - brow_tilt * 0.012 * k * t * sgn
            pts.append((hit(yy, zz) - 0.0015, yy, zz))
        out.append(strand("brow", pts, 0.0062 * k * brow_thick, 0.0045 * k * brow_thick, brow_mat, parent=parent, segs=6, rings=10, flat=0.8, ref=(1, 0, 0)))
        if lash:
            for kk in range(5):
                a = (kk - 2) / 2.0
                out.append(strand("lash", [(ex + er * 0.78, ey + a * er * 0.7, ez + er * 0.75), (ex + er * 1.0, ey + a * er * 1.1, ez + er * 1.3)], er * 0.07, er * 0.03, pupil, parent=parent, segs=4, rings=4))
        # ears
        ez2 = -0.015 * sz
        out.append(blob("ear", (-0.045 * sx, sgn * (sy * 0.97 + 0.004 * k), ez2), (0.018 * k, 0.0085 * k, 0.031 * k), skin, 14, parent=parent))
        out.append(blob("earrim", (-0.052 * sx, sgn * (sy * 0.985 + 0.008 * k), ez2 + 0.004 * k), (0.016 * k, 0.005 * k, 0.027 * k), skin, 12, parent=parent))
    # mouth: dark line between upper and lower lip (both follow the curved surface), optional teeth
    mz = mouth_z * sz
    mw = mouth_w * sy
    ts = (-1, -0.5, 0, 0.5, 1)
    def lipline(dz, push):
        pts = []
        for t in ts:
            yy = t * mw
            zz = mz + dz + smile * 0.035 * k * t * t
            pts.append((hit(yy, zz) + push, yy, zz))
        return pts
    upl = lipline(0.006 * k, 0.0032)
    dnl = lipline(-0.0085 * k, 0.0034)
    mid = lipline(-0.0015 * k, 0.0)
    mouthline = mat("mouthdark", "#4a1a1e", rough=0.4)
    out.append(strand("mouth", mid, 0.0045 * k, 0.0045 * k, mouthline, parent=parent, segs=5, rings=10, flat=0.5))
    if teeth:
        out.append(strand("teeth", [(p[0] - 0.002, p[1] * 0.85, p[2] - 0.002 * k) for p in mid], 0.0052 * k, 0.0052 * k, mat("teeth", "#f2eee2", rough=0.3), parent=parent, segs=5, rings=8, flat=0.4))
    out.append(strand("lipup", upl, 0.0075 * k * lip_full, 0.006 * k * lip_full, lip_mat, parent=parent, segs=8, rings=12, flat=0.6))
    out.append(strand("lipdn", dnl, 0.0095 * k * lip_full, 0.0075 * k * lip_full, lip_mat, parent=parent, segs=8, rings=12, flat=0.65))
    # nostrils
    nostr = mat("nostril", "#6a3a30", rough=0.7)
    for sgn in (-1, 1):
        ny, nz = sgn * 0.12 * sy, (-0.17) * sz
        out.append(blob("nostril", (hit(ny, nz) - 0.002, ny, nz - 0.006), (0.004 * k, 0.006 * k, 0.0045 * k), nostr, 6, parent=parent))
    if rosy:
        for sgn in (-1, 1):
            ny, nz = sgn * 0.5 * sy, -0.2 * sz
            out.append(blob("blush", (hit(ny, nz) - 0.001, ny, nz), (0.004 * k, 0.026 * k, 0.02 * k), rosy, 10, parent=parent))
    return out

def lip_scale(_m):
    return 1.0

def _surface_x(sx, sy, sz, yn, zn):
    """x of the (undisplaced) head surface at normalised y,z in units of the head scale."""
    r2 = yn * yn + zn * zn
    r2 = min(r2, 0.97)
    return math.sqrt(max(1.0 - r2, 0.0)) * sx * 0.97
