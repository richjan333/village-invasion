# Rider ("Jezdec") and Burrower ("Vrták") alien models, built inside the running Blender session (tools/bsend.py). Blender +X = model front, -Y = toward the street camera (Godot +Z),
# Z up; origin on the floor. Same material names/colours as runner/drone/heavy (alien_purple, alien_chitin, ...). Exports /tmp/rider.glb and /tmp/burrower.glb.
import bpy, bmesh, math
from mathutils import Vector, Matrix

def mat(name, rgb, rough=0.55, metal=0.15, emit=None, emit_strength=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = emit_strength
    return m
PURPLE = mat("alien_purple", (0.31, 0.02, 0.04))
CHITIN = mat("alien_chitin", (0.23, 0.02, 0.04))
PLATE = mat("alien_plate_edge", (0.10, 0.10, 0.12), 0.45, 0.5)
HIGH = mat("dorsal_highlight", (0.54, 0.11, 0.14))
GLOW = mat("alien_cyan_emission", (1.0, 0.6, 0.02), 0.4, 0.0, (1.0, 0.6, 0.02), 3.0)
DARK = mat("mouthdark_alien", (0.01, 0.0, 0.01))

scn = bpy.data.scenes["KajaWork"]
coll = scn.collection
for o in [o for o in bpy.data.objects if o.name.startswith(("RDR_", "BRW_"))]:
    bpy.data.objects.remove(o, do_unlink=True)

def obj(name, bm, m, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), parent=None, smooth=True, bevel=0.0):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    o.location = loc; o.rotation_euler = rot; o.scale = scale
    if parent: o.parent = parent
    for p in me.polygons: p.use_smooth = smooth
    if bevel:
        bpy.context.view_layer.objects.active = o
        md = o.modifiers.new("bv", "BEVEL"); md.width = bevel; md.segments = 2; md.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier=md.name)
    return o

def sphere(name, m, loc, scale, parent=None, seg=24, rings=14):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    return obj(name, bm, m, loc, (0, 0, 0), scale, parent)

def cyl(name, m, loc, r1, r2, depth, rot=(0, 0, 0), parent=None, seg=16, caps=True):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=caps, segments=seg, radius1=r1, radius2=r2, depth=depth)
    return obj(name, bm, m, loc, rot, (1, 1, 1), parent)

def box(name, m, loc, size, rot=(0, 0, 0), parent=None, bevel=0.01):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    return obj(name, bm, m, loc, rot, size, parent, smooth=False, bevel=bevel)

def empty(name, loc, parent=None):
    e = bpy.data.objects.new(name, None); coll.objects.link(e); e.location = loc
    if parent: e.parent = parent
    return e

# ------------------------------------------------------------------ RIDER: low chitin hull over one big wheel, armoured front shield, glowing eye, 0.9 m tall
root = empty("RDR_Rider", (0, 0, 0))
wheel = empty("RDR_Wheel", (0, 0, 0.34), root)
cyl("RDR_Tire", DARK, (0, 0, 0), 0.34, 0.34, 0.36, (math.pi / 2, 0, 0), wheel, 20)
for i in range(12):      # chunky tread blocks around the tyre
    a = i * math.tau / 12
    box("RDR_Tread%d" % i, CHITIN, (math.cos(a) * 0.345, 0, math.sin(a) * 0.345), (0.08, 0.37, 0.07), (0, -a, 0), wheel, 0.008)
cyl("RDR_Hub", PLATE, (0, -0.185, 0), 0.19, 0.19, 0.03, (math.pi / 2, 0, 0), wheel, 16)
cyl("RDR_HubCap", GLOW, (0, -0.2, 0), 0.07, 0.07, 0.02, (math.pi / 2, 0, 0), wheel, 12)
for i in range(5):
    a = i * math.tau / 5
    box("RDR_Spoke%d" % i, HIGH, (math.cos(a) * 0.1, -0.19, math.sin(a) * 0.1), (0.2, 0.02, 0.04), (0, -a, 0), wheel, 0.004)
sphere("RDR_Hull", PURPLE, (0.04, 0, 0.60), (0.62, 0.20, 0.17), root)                      # organic shell
sphere("RDR_Ridge", HIGH, (0.0, 0, 0.72), (0.50, 0.06, 0.07), root, 16, 10)               # dorsal highlight stripe
sphere("RDR_Belly", CHITIN, (0.02, 0, 0.5), (0.55, 0.17, 0.1), root, 16, 10)
for sy in (-1, 1):                                                                         # side pods with claws
    sphere("RDR_Pod%d" % sy, CHITIN, (0.18, sy * 0.25, 0.6), (0.2, 0.07, 0.1), root, 14, 8)
    cyl("RDR_Claw%d" % sy, PLATE, (0.38, sy * 0.26, 0.56), 0.035, 0.005, 0.2, (0, math.pi / 2, 0), root, 8)
shield = sphere("RDR_Shield", PLATE, (0.5, 0, 0.55), (0.07, 0.3, 0.24), root, 20, 12)     # armoured front
box("RDR_ShieldRim", HIGH, (0.54, 0, 0.55), (0.02, 0.26, 0.05), (0, 0, 0), root, 0.004)
eye = sphere("RDR_Eye", GLOW, (0.34, 0, 0.77), (0.12, 0.16, 0.05), root, 16, 8)           # weak point
eye.name = "RDR_Eye"
sphere("RDR_Brow", CHITIN, (0.32, 0, 0.82), (0.17, 0.19, 0.035), root, 14, 6)
cyl("RDR_Exhaust", PLATE, (-0.5, 0, 0.58), 0.05, 0.065, 0.22, (0, math.pi / 2, 0), root, 10)
cyl("RDR_ExhaustGlow", GLOW, (-0.62, 0, 0.58), 0.04, 0.04, 0.02, (0, math.pi / 2, 0), root, 10)
cyl("RDR_Antenna", PLATE, (-0.22, 0, 0.82), 0.012, 0.006, 0.2, (0, 0, 0), root, 6)
sphere("RDR_AntennaTip", GLOW, (-0.22, 0, 0.92), (0.025, 0.025, 0.025), root, 8, 6)
for sy in (-1, 1):                                                                         # rear stabiliser skids
    cyl("RDR_Skid%d" % sy, PLATE, (-0.42, sy * 0.24, 0.2), 0.02, 0.012, 0.36, (sy * 0.5, 0.3, 0), root, 6)

# ------------------------------------------------------------------ BURROWER: armoured segmented worm with a spiral drill head, comes up out of the ground (pivot on the floor, 1.3 m tall)
broot = empty("BRW_Burrower", (0, 0, 0))
for i, (z, r) in enumerate([(0.18, 0.46), (0.42, 0.42), (0.64, 0.37)]):                    # stacked carapace segments
    cyl("BRW_Seg%d" % i, PURPLE if i % 2 == 0 else CHITIN, (0, 0, z), r, r * 0.92, 0.26, (0, 0, 0), broot, 20)
    cyl("BRW_Ring%d" % i, HIGH, (0, 0, z + 0.115), r * 0.97, r * 0.97, 0.03, (0, 0, 0), broot, 20)
cyl("BRW_Collar", PLATE, (0, 0, 0.82), 0.4, 0.3, 0.1, (0, 0, 0), broot, 16)
drill = empty("BRW_Drill", (0, 0, 0.87), broot)
cyl("BRW_DrillCone", PLATE, (0, 0, 0.25), 0.3, 0.02, 0.5, (0, 0, 0), drill, 16)           # the cone (tip up)
for i in range(3):                                                                         # spiral ridges wound round the cone
    for k in range(14):
        t = (k + i * 0.33) / 14.0
        a2 = k * 0.9 + i * math.tau / 3
        zz = 0.02 + t * 0.42
        rr = 0.3 * (1.0 - zz / 0.5) - 0.005
        box("BRW_Thread%d_%d" % (i, k), HIGH, (math.cos(a2) * rr, math.sin(a2) * rr, zz), (0.07, 0.05, 0.05), (0, 0.5, a2), drill, 0.004)
eyeb = sphere("BRW_Eye", GLOW, (0.0, -0.4, 0.5), (0.2, 0.05, 0.1), broot, 16, 8)
for sx in (-1, 1):                                                                         # side digging claws
    sphere("BRW_ClawBase%d" % sx, CHITIN, (sx * 0.46, 0, 0.25), (0.14, 0.2, 0.12), broot, 12, 8)
    cyl("BRW_Claw%d" % sx, PLATE, (sx * 0.62, 0, 0.18), 0.07, 0.01, 0.3, (0, sx * 1.2, 0), broot, 8)
    cyl("BRW_ClawB%d" % sx, PLATE, (sx * 0.58, 0.12, 0.2), 0.05, 0.01, 0.22, (-0.5, sx * 1.1, 0), broot, 8)
for i in range(6):                                                                         # dirt-spitting vents at the base
    a = i * math.tau / 6
    sphere("BRW_Vent%d" % i, GLOW if i % 2 == 0 else DARK, (math.cos(a) * 0.43, math.sin(a) * 0.43, 0.12), (0.05, 0.05, 0.04), broot, 8, 6)
print("built", len([o for o in bpy.data.objects if o.name.startswith(("RDR_", "BRW_"))]))
