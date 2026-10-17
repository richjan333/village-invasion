# Carbine "Evidence 58", v2: built inside the running Blender session (via tools/bsend.py) in the SAME language as Kaja's flintlock - chunky rounded organic shapes,
# walnut wood, near-black blue steel and brass bands (the very same materials: gun_walnut, gun_blue_steel, gun_brass, gun_foreend_walnut ...). Coordinates are those
# of Kaja's GunPivot, +X is the muzzle, so the parts drop into WeaponSocket with an identity transform (needs WeaponSocket.001 from the split hero in the scene).
import bpy, bmesh, math
from mathutils import Vector, Matrix

def mat(name, rgb, rough, metal=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    return m
WALNUT = mat("gun_walnut", (0.188, 0.056, 0.019), 0.56)
FOREEND = mat("gun_foreend_walnut", (0.188, 0.056, 0.019), 0.56)
DETAIL = mat("gun_wood_detail", (0.122, 0.038, 0.014), 0.56)
STEEL = mat("gun_blue_steel", (0.023, 0.026, 0.042), 0.40, 0.18)
BRASS = mat("gun_brass", (0.694, 0.356, 0.044), 0.38, 0.25)
BORE = mat("muzzle_inside", (0.006, 0.007, 0.012), 0.70)
TAPE = mat("jacket_rib", (0.896, 0.855, 0.723), 0.65)      # the cream inventory tape (same cream as Kaja's jacket rib)

sock = bpy.data.objects["WeaponSocket.001"]
coll = sock.users_collection[0]
for o in [o for o in bpy.data.objects if o.name.startswith("E58_")]:
    bpy.data.objects.remove(o, do_unlink=True)

def link(o, parent):
    coll.objects.link(o); o.parent = parent; return o
root = link(bpy.data.objects.new("E58_Carbine", None), sock)
Y = -0.07      # the bore axis sideways (the near side is -Y); Z = bore height
Z = 0.105

def finish(o, bevel=0.0, subsurf=1):
    bpy.context.view_layer.objects.active = o
    if bevel:
        md = o.modifiers.new("bv", "BEVEL"); md.width = bevel; md.segments = 3; md.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier=md.name)
    if subsurf:
        md = o.modifiers.new("ss", "SUBSURF"); md.levels = subsurf; md.render_levels = subsurf
        bpy.ops.object.modifier_apply(modifier=md.name)
    for p in o.data.polygons: p.use_smooth = True
    return o

def loft(name, sections, m, parent=None, subsurf=1, sides=10):
    """sections: [(u, v_bottom, v_top, half_width, w_centre)] along local +X; rounded cross-sections bridged into one organic piece."""
    me = bpy.data.meshes.new(name); bm = bmesh.new(); rings = []
    for (u, vb, vt, hw, wc) in sections:
        ring = []
        for k in range(sides):
            a = k * math.tau / sides
            c, s = math.cos(a), math.sin(a)
            sg = lambda t: math.copysign(abs(t) ** 0.7, t)      # a squarish rounded profile
            ring.append(bm.verts.new((u, wc + hw * sg(c), (vb + vt) / 2 + (vt - vb) / 2 * sg(s))))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(sides):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % sides], rings[i + 1][(k + 1) % sides], rings[i + 1][k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); me.materials.append(m)
    o = bpy.data.objects.new(name, me); link(o, parent or root)
    return finish(o, 0.0, subsurf)

def cyl(name, x0, x1, y, z, r, m, parent=None, seg=18, r1=None):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r if r1 is None else r1, radius2=r, depth=x1 - x0)
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
    for v in bm.verts: v.co += Vector(((x0 + x1) / 2, y, z))
    bm.to_mesh(me); bm.free(); me.materials.append(m)
    o = bpy.data.objects.new(name, me); link(o, parent or root)
    for p in me.polygons: p.use_smooth = True
    return o

def blob(name, loc, size, m, parent=None, bevel=0.012):
    me = bpy.data.meshes.new(name); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + Vector(loc)
    bm.to_mesh(me); bm.free(); me.materials.append(m)
    o = bpy.data.objects.new(name, me); link(o, parent or root)
    return finish(o, bevel, 1)

# stock: the flintlock's swooping walnut wrist and fat butt, a rounded cheek rise
loft("E58_Stock", [(0.02, -0.095, 0.135, 0.030, Y), (0.07, -0.085, 0.125, 0.032, Y), (0.15, -0.055, 0.108, 0.030, Y), (0.24, -0.035, 0.094, 0.026, Y),
                   (0.32, -0.03, 0.10, 0.026, Y), (0.40, -0.005, 0.118, 0.030, Y)], WALNUT)
blob("E58_ButtPlate", (0.016, Y, 0.02), (0.012, 0.066, 0.235), BRASS, bevel=0.003)              # brass butt plate (the flintlock's pale strip)
loft("E58_Grip", [(0.0, -0.01, 0.04, 0.028, Y), (0.06, -0.01, 0.04, 0.026, Y), (0.11, -0.012, 0.04, 0.024, Y)], WALNUT)
grip = bpy.data.objects["E58_Grip"]; grip.rotation_euler = (0, math.radians(75), 0); grip.location = (0.31, 0, 0.012)
bpy.ops.mesh.primitive_torus_add(major_radius=0.042, minor_radius=0.007, major_segments=20, minor_segments=8, location=(0.405, Y, 0.0), rotation=(math.pi / 2, 0, 0))
tgo = bpy.context.active_object; tgo.name = "E58_TriggerGuard"
for c in list(tgo.users_collection): c.objects.unlink(tgo)
link(tgo, root); tgo.data.materials.append(STEEL)
for p in tgo.data.polygons: p.use_smooth = True
# receiver: a chunky blue-steel block with a brass side plate and a brass flip sight like the flintlock's cock
loft("E58_Receiver", [(0.36, 0.035, 0.145, 0.036, Y), (0.40, 0.03, 0.15, 0.04, Y), (0.54, 0.03, 0.15, 0.04, Y), (0.60, 0.04, 0.14, 0.034, Y)], STEEL)
blob("E58_ReceiverPlate", (0.48, Y - 0.0415, 0.092), (0.12, 0.006, 0.05), BRASS, bevel=0.004)
blob("E58_RearSight", (0.55, Y, 0.158), (0.04, 0.024, 0.026), BRASS, bevel=0.005)
# barrel: fat, glossy, with brass bands and a brass muzzle crown; the gas tube above it
cyl("E58_Barrel", 0.58, 0.95, Y, Z, 0.034, STEEL, seg=20)
cyl("E58_GasTube", 0.60, 0.80, Y, Z + 0.044, 0.016, STEEL, seg=10)
for i, x in enumerate((0.66, 0.78, 0.89)):
    cyl("E58_Band%d" % i, x - 0.014, x + 0.014, Y, Z, 0.040, BRASS, seg=20)
cyl("E58_MuzzleCrown", 0.93, 0.975, Y, Z, 0.043, BRASS, seg=20)
cyl("E58_Bore", 0.972, 0.976, Y, Z, 0.026, BORE, seg=16)
blob("E58_FrontSight", (0.9, Y, Z + 0.056), (0.014, 0.01, 0.036), BRASS, bevel=0.002)
# handguard: the flintlock's rounded walnut foreend, with a few dark grooves
loft("E58_Handguard", [(0.50, 0.03, 0.10, 0.036, Y), (0.54, 0.025, 0.11, 0.04, Y), (0.74, 0.03, 0.105, 0.039, Y), (0.82, 0.04, 0.095, 0.033, Y)], FOREEND)
for i in range(4):
    for sd in (-1, 1):
        blob("E58_Groove%d%s" % (i, "n" if sd < 0 else "f"), (0.60 + i * 0.045, Y + sd * 0.0395, 0.07), (0.022, 0.004, 0.034), DETAIL, bevel=0.003)
# the inventory tape on the near side of the stock
blob("E58_Tape", (0.15, Y - 0.0315, 0.04), (0.17, 0.004, 0.048), TAPE, bevel=0.002)
# moving parts: banana magazine with a brass band, and the bolt handle with a brass knob (pivots at their attachments)
mag = link(bpy.data.objects.new("E58_Magazine", None), root); mag.location = (0.415, Y, 0.035)
body = loft("E58_MagazineBody", [(0.0, -0.04, 0.04, 0.03, 0.0), (0.08, -0.045, 0.036, 0.031, 0.0), (0.17, -0.05, 0.032, 0.031, 0.0)], STEEL, parent=mag, subsurf=1)
body.rotation_euler = (0, math.radians(90), 0)
for v in body.data.vertices:      # the banana curve toward the muzzle (local z = world x after the rotation)
    t = v.co.x / 0.17
    v.co.z += 0.06 * t * t
cyl("E58_MagBand", -0.016, 0.016, 0, 0, 0.0345, BRASS, parent=mag, seg=12).rotation_euler = (0, math.radians(90), 0)
bpy.data.objects["E58_MagBand"].location = (0.012, 0, -0.09)
bolt = link(bpy.data.objects.new("E58_Bolt", None), root); bolt.location = (0.46, Y + 0.04, 0.095)
blob("E58_BoltArm", (0, 0.03, 0), (0.026, 0.06, 0.016), STEEL, parent=bolt, bevel=0.004)
me = bpy.data.meshes.new("E58_BoltBall"); bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=0.022)
for v in bm.verts: v.co += Vector((0, 0.07, 0))
bm.to_mesh(me); bm.free(); me.materials.append(BRASS)
o = bpy.data.objects.new("E58_BoltBall", me); link(o, bolt)
for p in me.polygons: p.use_smooth = True
mz = bpy.data.objects.new("E58_Muzzle", None); link(mz, root); mz.location = (0.98, Y, Z); mz.empty_display_type = "ARROWS"
print("parts", len([o for o in bpy.data.objects if o.name.startswith("E58_")]))
