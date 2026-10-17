# Carbine "Evidence 58" built inside the running Blender session (via tools/bsend.py): coordinates are those of Kaja's GunPivot, +X is the muzzle,
# so the parts drop into WeaponSocket with an identity transform. Needs the split hero (objects WeaponSocket.001 / Flintlock.001) in the scene.
import bpy, bmesh, math
from mathutils import Vector

PFX = "e58_"
def mat(name, rgb, rough=0.55, metal=0.0):
    m = bpy.data.materials.get(PFX + name) or bpy.data.materials.new(PFX + name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m
STEEL = mat("steel", (0.16, 0.20, 0.25), 0.45, 0.6)
WOOD = mat("wood", (0.20, 0.10, 0.055), 0.6)
TAPE = mat("tape", (0.86, 0.80, 0.62), 0.8)
BLACK = mat("black", (0.05, 0.055, 0.06), 0.5, 0.3)

coll = bpy.data.objects["WeaponSocket.001"].users_collection[0]
for o in [o for o in bpy.data.objects if o.name.startswith("E58_")]:
    bpy.data.objects.remove(o, do_unlink=True)
sock = bpy.data.objects["WeaponSocket.001"]

def link(o, parent):
    coll.objects.link(o)
    o.parent = parent
    return o

root = link(bpy.data.objects.new("E58_Carbine", None), sock)

def bevel_apply(o, w=0.004):
    bpy.context.view_layer.objects.active = o
    md = o.modifiers.new("bv", "BEVEL"); md.width = w; md.segments = 2; md.limit_method = "ANGLE"
    bpy.ops.object.modifier_apply(modifier=md.name)
    for p in o.data.polygons: p.use_smooth = True

def box(name, mn, mx, m, parent=None, bev=0.004, taper=None):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x = mn[0] + (v.co.x + .5) * (mx[0] - mn[0])
        v.co.y = mn[1] + (v.co.y + .5) * (mx[1] - mn[1])
        v.co.z = mn[2] + (v.co.z + .5) * (mx[2] - mn[2])
        if taper:   # taper = (x0, z_low_at_x0_lift): lift the lower edge at the front for a stock that narrows toward the receiver
            lift = taper * (1.0 - (v.co.x - mn[0]) / (mx[0] - mn[0]))
            if v.co.z < (mn[2] + mx[2]) / 2: v.co.z += (taper - lift) * 0.0
    bm.to_mesh(me); bm.free()
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    link(o, parent or root)
    if bev: bevel_apply(o, bev)
    return o

def cyl(name, x0, x1, y, z, r, m, parent=None, verts=12):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=r, radius2=r, depth=x1 - x0)
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=__import__("mathutils").Matrix.Rotation(math.pi / 2, 3, "Y"))
    for v in bm.verts: v.co += Vector(((x0 + x1) / 2, y, z))
    bm.to_mesh(me); bm.free(); me.materials.append(m)
    o = bpy.data.objects.new(name, me); link(o, parent or root)
    for p in me.polygons: p.use_smooth = True
    return o

Y = -0.07      # bore axis in the gun's lateral direction (the near side is -Y)
Z = 0.105      # bore height
# stock: a wooden wedge from the shoulder (x 0.02) to the receiver, with a rubber butt plate and a cheek rise
stock = box("E58_Stock", (0.02, Y - 0.025, -0.075), (0.40, Y + 0.025, 0.125), WOOD, bev=0.006)
for v in stock.data.vertices:      # the butt is deeper than the wrist
    t = (v.co.x - 0.02) / 0.38
    if v.co.z < 0.0: v.co.z = -0.075 + 0.045 * t
    if v.co.z > 0.0: v.co.z = 0.125 - 0.03 * t
box("E58_ButtPlate", (0.012, Y - 0.027, -0.078), (0.024, Y + 0.027, 0.128), BLACK, bev=0.002)
# pistol grip under the wrist, where the hand holds the weapon
grip = box("E58_Grip", (0.285, Y - 0.022, -0.115), (0.345, Y + 0.022, 0.03), WOOD, bev=0.006)
for v in grip.data.vertices:
    if v.co.z < -0.05: v.co.x += 0.03
box("E58_TriggerGuard", (0.35, Y - 0.006, -0.02), (0.43, Y + 0.006, -0.012), STEEL, bev=0.002)
# receiver and top cover
rec = box("E58_Receiver", (0.36, Y - 0.032, 0.035), (0.58, Y + 0.032, 0.14), STEEL, bev=0.005)
box("E58_RearSight", (0.51, Y - 0.014, 0.14), (0.55, Y + 0.014, 0.162), STEEL, bev=0.002)
# barrel, gas tube above it, handguard, muzzle brake and front sight
cyl("E58_Barrel", 0.57, 0.955, Y, Z, 0.0135, STEEL)
cyl("E58_GasTube", 0.58, 0.80, Y, Z + 0.032, 0.009, STEEL, verts=8)
box("E58_Handguard", (0.50, Y - 0.024, 0.035), (0.80, Y + 0.024, 0.14), WOOD, bev=0.006)
cyl("E58_MuzzleBrake", 0.93, 0.975, Y, Z, 0.02, BLACK, verts=12)
box("E58_FrontSight", (0.9, Y - 0.004, Z + 0.012), (0.915, Y + 0.004, Z + 0.045), STEEL, bev=0.001)
for i in range(5):      # cooling slots in the handguard, both sides
    for sd in (-1, 1):
        box("E58_Slot%d%s" % (i, "n" if sd < 0 else "f"), (0.60 + i * 0.035, Y + sd * 0.0235, 0.08), (0.618 + i * 0.035, Y + sd * 0.0255, 0.125), BLACK, bev=0.0)
# the inventory tape on the near side of the stock: "58 / NEODEPISOVAT"
box("E58_Tape", (0.12, Y - 0.0265, 0.0), (0.30, Y - 0.0245, 0.05), TAPE, bev=0.0)
# moving parts: magazine (curved box under the receiver) and bolt handle, each with its pivot at the attachment
mag = bpy.data.objects.new("E58_Magazine", None); link(mag, root); mag.location = (0.415, Y, 0.035)
m1 = box("E58_MagazineBody", (-0.03, -0.022, -0.115), (0.03, 0.022, 0.0), BLACK, parent=mag, bev=0.004)
for v in m1.data.vertices:         # a slight banana curve toward the muzzle
    v.co.x += 0.035 * (abs(v.co.z) / 0.115) ** 2
bolt = bpy.data.objects.new("E58_Bolt", None); link(bolt, root); bolt.location = (0.46, Y + 0.032, 0.095)
cyl("E58_BoltHandle", 0.0, 0.0, 0.0, 0.0, 0.0, STEEL, parent=bolt, verts=3)
bpy.data.objects.remove(bpy.data.objects["E58_BoltHandle"], do_unlink=True)
bh = box("E58_BoltKnob", (-0.014, 0.0, -0.008), (0.014, 0.05, 0.008), STEEL, parent=bolt, bev=0.002)
box("E58_BoltBall", (-0.014, 0.045, -0.014), (0.014, 0.065, 0.014), BLACK, parent=bolt, bev=0.004)
mz = bpy.data.objects.new("E58_Muzzle", None); link(mz, root); mz.location = (0.98, Y, Z)
mz.empty_display_type = "ARROWS"
print("carbine parts:", len([o for o in bpy.data.objects if o.name.startswith("E58_")]))
