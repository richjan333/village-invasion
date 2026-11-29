class_name ZoneLetiste
extends RefCounted
# Part 3: the farm's crop-dusting airfield. Gate → office container → the control tower (a cut-away building: three floors inside with steel
# flights between them like the stairs in Kája's house, the glass cab on top with the operator; the way out is the way in) → the
# workshop (rest) → the hangar with the Čmelák. Part3Story runs the operator, the drawer
# with the hangar key, the hangar doors and boarding; this file only builds them and keeps the nodes it needs in static vars.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const LetisteSite = preload("res://scripts/part3/zones/letiste_site.gd")
const LetisteTower = preload("res://scripts/part3/zones/letiste_tower.gd")
const LetisteHangar = preload("res://scripts/part3/zones/letiste_hangar.gd")
const CONCRETE := Color("8d8f88")
const STEEL := Color("56616f")
const YELLOW := Color("c2a158")
const GLASS := Color("6f9fb3")

# The tower is cut open towards the camera. Inside: floors at FLOOR_Y, one steel flight per storey in the back of the room (z = STAIR_Z), each
# [x of the foot, y of the foot, x of the top, y of the top]. They are walked by a scripted climb (Part3Story), not by physics, because in the
# hero's single plane two flights above each other cannot be walked. The hall has a doorway on each side: in on the left, out on the right.
const XL := 2653.0
const XR := 2673.0
const FLOOR_Y := [0.0, 4.0, 8.0, 12.0]
const FLIGHTS := [[2657.0, 0.0, 2664.0, 4.0], [2668.0, 4.0, 2661.0, 8.0], [2657.0, 8.0, 2664.0, 12.0]]
const STAIR_Z := -1.15
const STEPS := 22
const TOWER := []      # (the outside walkway down the far side is gone: Kája leaves the way he came, through the hall)
const TOWER_X0 := 2653.0
const TOWER_X1 := 2674.0
const CAB_X0 := 2662.0
const CAB_X1 := 2673.0
const CAB_Y := 12.0
const OPERATOR_X := 2669.6
const DRAWER_X := 2656.8
const CAB_DOOR_X := 2673.25
const LANDINGS := []
const WORKSHOP_X := 2718.0
const HANGAR_X0 := 2730.0
const HANGAR_X1 := 2772.0
const HANGAR_Z := -3.4          # front face (the big doors)
const HANGAR_DOOR_X := 2738.0   # where the hero unlocks the doors
const PLANE_X := 2751.0
const PLANE_Z := -12.0
const END_X := 2798.0

static var cab_door: Node3D          # the steel door out of the cab: closed until the operator lets Kája through
static var cab_door_solid: Solid
static var drawer: Node3D
static var hangar_doors: Array[Node3D] = []
static var hangar_solid: Solid       # blocks nothing on the lane; only keeps the hero from walking into the closed doors' plane
static var plane: Node3D
static var lock_label: Label3D

static func height_at(x: float) -> float:
	for s in TOWER:
		if x >= s[0] and x <= s[2]:
			return lerpf(s[1], s[3], (x - s[0]) / (s[2] - s[0]))
	return 0.0

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color("6c7a55"), -60.0, 12.0).visible = false
	k.box(Vector3((x0 + x1) * 0.5, 0.0, -24.0), Vector3(x1 - x0 + 40.0, 0.06, 74.0), Color("6f8a4c"))     # mown grass of the airfield
	k.box(Vector3((x0 + x1) * 0.5, 0.025, -0.6), Vector3(x1 - x0, 0.05, 5.4), CONCRETE)                  # the apron road
	_runway(k, x0, x1)
	LetisteSite.build(k)
	_apron_polish(k, x0, x1)
	_gate(k)
	_office(k)
	_tower(k)
	LetisteTower.dress(k)
	P3Build.hut(k, WORKSHOP_X, "DÍLNA")
	_hangar(k)
	_windsock(k, Vector3(2708, 0, -9.5))
	for i in 6:
		k.prop("barrel", Vector3(2612 + i * 1.1, 0, -4.2 - (i % 2) * 0.9), 1.0, i * 40, false, false)
	for i in 4:
		k.prop("barrel", Vector3(2724 + (i % 2) * 1.1, 0, -4.6 - (i / 2) * 0.9), 1.0, i * 25, false, false)
	P3Build.covers(k, [2604.0, 2616.0, 2704.0, 2722.0], "sandbags")
	# the end of the airfield
	for z in range(-8, 4, 2):
		k.box(Vector3(END_X, 1.0, z), Vector3(0.12, 2.0, 0.12), Color("6e7470"))
	k.box(Vector3(END_X, 1.6, -2.0), Vector3(0.05, 0.05, 12.0), Color("8c8c8c"))
	k.solid(Vector3(END_X + 0.5, 4.0, 0.0), Vector3(1.0, 8.0, 6.0))
	_apron_wear(k, x0, x1)
	_foreground(k, x0, x1)
	P3Details.letiste(k)
	P3Details.neighbours(k, x0, x1)
	Art.matte_all(k.root)

# The apron road was one flat slab: expansion joints, a painted centre line, patches, oil stains, drain grates and skid marks (one merged chunk).
static func _apron_wear(k: Part2Kit, x0: float, x1: float) -> void:
	var c := Life.chunk(k, "ApronWear")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301
	var x := x0 + 3.0
	while x < x1:
		c.box(Vector3(x, 0.056, -0.6), Vector3(0.06, 0.012, 5.4), Color("4f544f"))      # a cross joint
		x += rng.randf_range(5.0, 7.0)
	c.box(Vector3((x0 + x1) * 0.5, 0.056, -0.6), Vector3(x1 - x0, 0.012, 0.05), Color("4f544f"))      # the long joint
	x = x0 + 2.0
	while x < x1:
		c.box(Vector3(x, 0.058, -2.2), Vector3(1.4, 0.012, 0.12), Color("d6c36a"))      # painted edge dashes
		x += 3.2
	for i in 24:      # patches, oil and rubber
		var px := rng.randf_range(x0 + 2.0, x1 - 2.0)
		var pz := rng.randf_range(-3.0, 1.8)
		match i % 4:
			0: c.box(Vector3(px, 0.057, pz), Vector3(rng.randf_range(1.2, 3.0), 0.012, rng.randf_range(0.6, 1.4)), Color("8d928b"))
			1: c.box(Vector3(px, 0.057, pz), Vector3(rng.randf_range(0.8, 1.8), 0.012, rng.randf_range(0.5, 1.1)), Color("3f4642"))
			2: c.box(Vector3(px, 0.058, pz), Vector3(rng.randf_range(3.0, 6.0), 0.012, 0.16), Color("353a37"))      # skid mark
			3: c.box(Vector3(px, 0.057, pz), Vector3(0.7, 0.012, 0.3), Color("2a2f2c"))
	for i in 5:      # drain grates
		var gx := x0 + 14.0 + i * 38.0
		c.box(Vector3(gx, 0.058, 1.6), Vector3(0.9, 0.012, 0.35), Color("2b3033"))
		for j in 4:
			c.box(Vector3(gx - 0.33 + j * 0.22, 0.066, 1.6), Vector3(0.05, 0.01, 0.31), Color("6d6f6c"))
	Life.finish(c)

# The mown strip in front of the apron: fieldstones, marker stakes with ribbons, cones, a few crates and tyres, flower tufts (low, outside the lane).
static func _foreground(k: Part2Kit, x0: float, x1: float) -> void:
	var c := Life.chunk(k, "AirfieldFront")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7302
	# (2026-11-24: the strip read as a junk yard - 55 loose stones, cones, crates and tyres; now a mown verge with a few stakes, cones
	# and flowers, the clutter is grouped in ApronProps)
	for i in 24:
		var x := x0 + 3.0 + i * ((x1 - x0 - 6.0) / 23.0) + rng.randf_range(-1.5, 1.5)
		var z := rng.randf_range(3.6, 5.8)
		match [1, 3, 1, 3, 2, 3][i % 6]:
			0:
				c.box(Vector3(x, 0.12, z), Vector3(rng.randf_range(0.4, 0.9), 0.24, rng.randf_range(0.3, 0.6)), Color("8a8c82")).rotation_degrees.y = rng.randf_range(0, 90)      # a fieldstone
			1:
				c.box(Vector3(x, 0.35, z), Vector3(0.07, 0.7, 0.07), Color("7a5a3a"))      # a marker stake with a ribbon
				c.box(Vector3(x + 0.12, 0.62, z), Vector3(0.22, 0.12, 0.02), Color("d8463c") if i % 2 else Color("e8c43a"))
			2:
				_cone(c, Vector3(x, 0.0, z))      # a traffic cone
			3:
				for j in 4:      # flower tuft
					c.box(Vector3(x + rng.randf_range(-0.3, 0.3), 0.18, z + rng.randf_range(-0.2, 0.2)), Vector3(0.09, 0.09, 0.09), [Color("f2efe6"), Color("e8c43a"), Color("c0527a"), Color("7a8ed8")][j])
					c.box(Vector3(x, 0.08, z), Vector3(0.04, 0.16, 0.04), Color("4a6a3a"))
			4:
				c.prop("junk_tire" if i % 2 else "crate_small", Vector3(x, 0, z), 0.8, rng.randf_range(0, 360), false, false)
	Life.finish(c)

# A traffic cone: orange, tapering, a white reflective band and a square foot (it was an orange cylinder that read as a log stub).
static func _cone(k: Part2Kit, at: Vector3) -> void:
	k.box(at + Vector3(0, 0.025, 0), Vector3(0.42, 0.05, 0.42), Color("d8642a"))
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.16
	cm.height = 0.5
	cm.radial_segments = 10
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e8742a")
	m.roughness = 0.8
	mi.material_override = m
	mi.position = at + Vector3(0, 0.3, 0)
	k.root.add_child(mi)
	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.085
	bm.bottom_radius = 0.105
	bm.height = 0.08
	bm.radial_segments = 10
	band.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("f2efe6")
	band.material_override = wm
	band.position = at + Vector3(0, 0.36, 0)
	k.root.add_child(band)

static func _runway(k: Part2Kit, x0: float, x1: float) -> void:
	k.box(Vector3((x0 + x1) * 0.5, 0.03, -34.0), Vector3(x1 - x0 + 60.0, 0.03, 14.0), Color("8aa45e"))
	# (the small white edge blocks are LetisteSite's standing boards now)

static func _gate(k: Part2Kit) -> void:
	var gx := 2596.0
	var wall := Color("a9a69a")
	var cap := Color("7d7b72")
	# two masonry pillars with caps and lamps, a steel sign beam between them
	for side in [-1.0, 1.0]:
		var px: float = gx + side * 3.6
		k.box(Vector3(px, 1.7, -6.3), Vector3(0.9, 3.4, 0.9), wall)
		k.box(Vector3(px, 3.5, -6.3), Vector3(1.15, 0.22, 1.15), cap)
		k.box(Vector3(px, 3.9, -6.3), Vector3(0.5, 0.6, 0.5), Color("ffe0a0"), Color("ffd48a"), 1.2)
		k.box(Vector3(px, 4.25, -6.3), Vector3(0.7, 0.1, 0.7), cap)
		k.box(Vector3(px, 0.15, -5.7), Vector3(1.1, 0.3, 0.3), cap)
	k.box(Vector3(gx, 4.5, -6.3), Vector3(7.6, 0.4, 0.25), STEEL)
	k.box(Vector3(gx, 5.6, -6.3), Vector3(7.0, 1.6, 0.14), Color("2f4a3a"))
	k.box(Vector3(gx, 5.6, -6.2), Vector3(7.2, 1.8, 0.06), Color("d8d2b8"))
	k.box(Vector3(gx, 5.6, -6.18), Vector3(6.9, 1.5, 0.05), Color("2f4a3a"))
	for tx in [gx - 3.0, gx + 3.0]:
		k.box(Vector3(tx, 5.0, -6.3), Vector3(0.1, 1.0, 0.1), STEEL)
	k.label("AGROLETIŠTĚ JZD\nRUDÝ ŘÍJEN", Vector3(gx, 5.6, -6.12), 64, 0.0058, Color("f1ecd2"), Color("1d2c22"))
	k.box(Vector3(gx - 2.7, 5.6, -6.12), Vector3(0.9, 0.9, 0.04), Color("c0392b"))      # the cooperative's star
	k.box(Vector3(gx - 2.7, 5.6, -6.1), Vector3(0.55, 0.55, 0.04), Color("f2c94c")).rotation_degrees.z = 45.0
	k.box(Vector3(gx + 2.7, 5.6, -6.12), Vector3(0.9, 0.9, 0.04), Color("d8d2b8"))
	k.box(Vector3(gx + 2.7, 5.6, -6.1), Vector3(0.12, 0.7, 0.04), Color("c9a23a"))      # an ear of wheat
	for dy in [-0.28, 0.0, 0.28]:
		k.box(Vector3(gx + 2.7, 5.6 + dy, -6.1), Vector3(0.5, 0.05, 0.04), Color("c9a23a")).rotation_degrees.z = 25.0 * signf(dy + 0.001)
	# the barrier: a red-and-white pole on a post with a counterweight, raised
	var post_x := gx - 2.4
	k.box(Vector3(post_x, 0.6, -4.5), Vector3(0.5, 1.2, 0.5), Color("6e7470"))
	k.box(Vector3(post_x, 1.25, -4.5), Vector3(0.62, 0.1, 0.62), STEEL)
	var arm := Node3D.new()
	arm.position = Vector3(post_x, 1.4, -4.5)
	arm.rotation.z = 1.0      # C1: shorter and lower than before (4.2 m at 69°): its tip reached up across the gate's sign
	k.root.add_child(arm)
	var ak := Part2Kit.new(arm)
	for i in 7:
		ak.box(Vector3(0.45 + i * 0.48, 0.0, 0.0), Vector3(0.48, 0.16, 0.16), Color("d8463a") if i % 2 == 0 else Color("f1eee4"))
	ak.box(Vector3(-0.35, 0.0, 0.0), Vector3(0.7, 0.28, 0.24), Color("3a3d40"))      # the counterweight
	k.box(Vector3(post_x + 3.8, 0.45, -4.5), Vector3(0.14, 0.9, 0.14), Color("6e7470"))      # the rest on the far side
	k.box(Vector3(post_x + 3.8, 0.95, -4.5), Vector3(0.24, 0.14, 0.24), Color("d8463a"))
	# the sliding gate leaf, standing open, and the fence it runs on
	var leaf_x := gx + 6.4
	for i in 6:
		k.box(Vector3(leaf_x + i * 0.75, 1.0, -6.0), Vector3(0.08, 2.0, 0.08), Color("7c7f7a"))
	for yy in [0.1, 1.0, 1.95]:
		k.box(Vector3(leaf_x + 1.9, yy, -6.0), Vector3(4.0, 0.08, 0.08), Color("7c7f7a"))
	var mesh := k.box(Vector3(leaf_x + 1.9, 1.0, -6.02), Vector3(3.9, 1.8, 0.015), Color("aeb2ac"))
	mesh.material_override = _wire_mat()
	# the guard booth with a window, a door, a lamp and a roof that overhangs
	var bx := gx - 7.6
	k.box(Vector3(bx, 1.3, -5.4), Vector3(2.4, 2.6, 2.2), Color("b8b19a"))
	k.box(Vector3(bx, 2.72, -5.4), Vector3(2.9, 0.16, 2.7), Color("4b5258"))
	k.box(Vector3(bx - 0.3, 1.55, -4.28), Vector3(1.3, 1.0, 0.05), Color("2f3e46"), Color("ffd99a"), 0.6)
	k.box(Vector3(bx - 0.3, 1.05, -4.2), Vector3(1.5, 0.08, 0.2), Color("7c7f7a"))
	k.box(Vector3(bx + 0.9, 1.0, -4.28), Vector3(0.65, 2.0, 0.05), Color("5f4b36"))
	k.label("VRÁTNICE", Vector3(bx, 2.35, -4.26), 40, 0.0036, Color("2a2a2a"), Color("d8d2b8"))
	k.box(Vector3(bx - 1.0, 2.1, -4.1), Vector3(0.14, 0.2, 0.14), Color("ffd99a"), Color("ffc46a"), 1.6)
	# a flag on its pole, a stop line and bollards on the road, a notice board
	k.cyl(Vector3(gx + 4.9, 3.6, -4.0), 0.06, 7.2, Color("9a9d98"), false)
	k.box(Vector3(gx + 5.9, 6.93, -4.0), Vector3(2.0, 0.34, 0.03), Color("f1eee4"))      # the Czechoslovak flag: white over red, a blue wedge at the pole
	k.box(Vector3(gx + 5.9, 6.6, -4.0), Vector3(2.0, 0.33, 0.04), Color("c0392b"))
	k.box(Vector3(gx + 5.45, 6.77, -3.98), Vector3(0.9, 0.67, 0.04), Color("2c4f9a")).rotation_degrees.z = 0.0
	k.box(Vector3(gx, 0.035, -1.1), Vector3(0.4, 0.02, 3.0), Color("f1eee4"))
	for bz in [-2.6, 0.9]:
		for bxx in [gx - 1.6, gx + 1.6]:
			k.cyl(Vector3(bxx, 0.45, bz), 0.13, 0.9, Color("c0392b"), false)
			k.cyl(Vector3(bxx, 0.62, bz), 0.135, 0.18, Color("f1eee4"), false)
	P3Build.signpost(k, gx - 12.0, -4.6, "STOP – KONTROLA\nPRŮKAZ NA POŽÁDÁNÍ", Color("e0c050"), Color("2a2210"))
	# the fence: concrete posts with slanted arms, three strands of barbed wire
	# (it ran straight through the tower's shaft and the hangar: now it runs into their walls, and leaves a gate for the taxiway)
	var runs := [Vector2(2560.0, gx - 8.5), Vector2(gx + 8.5, 2647.5), Vector2(2678.5, HANGAR_X0 - 0.3), Vector2(HANGAR_X1 + 0.3, LetisteSite.TAXI_X - 4.0), Vector2(LetisteSite.TAXI_X + 4.0, END_X)]
	for r: Vector2 in runs:
		var n := maxi(1, ceili((r.y - r.x) / 4.0))
		for i in n + 1:
			var fx := r.x + i * (r.y - r.x) / n
			k.box(Vector3(fx, 1.0, -6.6), Vector3(0.12, 2.0, 0.12), Color("8a8d86"))
			k.box(Vector3(fx + 0.14, 2.05, -6.6), Vector3(0.4, 0.06, 0.06), Color("8a8d86")).rotation_degrees.z = 35.0
		for wy in [0.5, 1.2, 1.95]:
			k.box(Vector3((r.x + r.y) * 0.5, wy, -6.6), Vector3(r.y - r.x, 0.025, 0.025), Color("9a9d98"))
	for side in [-1.0, 1.0]:      # the taxiway gate: two mesh leaves swung open
		var hx: float = LetisteSite.TAXI_X + side * 4.0
		k.box(Vector3(hx, 1.2, -6.6), Vector3(0.22, 2.4, 0.22), Color("6e7470"))
		var leaf := k.box(Vector3(hx - side * 0.2, 1.0, -8.5), Vector3(0.05, 1.8, 3.8), Color("aeb2ac"))
		leaf.material_override = _wire_mat()
		k.box(Vector3(hx - side * 0.2, 1.9, -8.5), Vector3(0.06, 0.06, 3.8), Color("7c7f7a"))
		k.box(Vector3(hx - side * 0.2, 0.1, -8.5), Vector3(0.06, 0.06, 3.8), Color("7c7f7a"))

static func _wire_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.72, 0.7, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _office(k: Part2Kit) -> void:
	k.box(Vector3(2609, 1.35, -9.0), Vector3(6.0, 2.7, 2.6), Color("b9b39b"))
	k.box(Vector3(2609, 2.75, -9.0), Vector3(6.2, 0.12, 2.8), Color("5f655f"))
	k.box(Vector3(2607.6, 1.5, -7.68), Vector3(1.6, 0.9, 0.04), Color("2f3e46"), Color("ffd99a"), 0.6)
	k.label("PROVOZNÍ BUŇKA", Vector3(2609, 2.3, -7.66), 40, 0.0035, Color("2a2a2a"), Color("d8d2b8"))
	FacadeDamage.add(2606.0, 2612.0, 0.0, 2.7, -7.7)

# The tower: a cut-open building (the front towards the camera is missing, like Kája's house) on a concrete shaft. Four levels: the hall, the
# dispatch room, the radio room and the glass cab on top; a steel flight between each two. Out of the cab a walkway leads down the far outside.
static func _tower(k: Part2Kit) -> void:
	var c := Life.chunk(k, "AirfieldTower")
	Enemy.flat_ranges.append(Vector2(Part2.world_x(TOWER_X0), Part2.world_x(TOWER_X1)))      # fights inside and on the far stairs are drawn in the hero plane
	for s in TOWER:
		_segment(c, s[0], s[1], s[2], s[3])
	var mid := (XL + XR) * 0.5
	var w := XR - XL
	# Paved setting around the tower, clear of the doorway and stair route.
	c.box(Vector3(mid, 0.045, -4.0), Vector3(w + 9.0, 0.04, 14.0), Color("777c7b"))
	c.box(Vector3(mid, 0.12, -10.9), Vector3(w + 9.0, 0.18, 0.22), Color("a0a19a"))
	for edge in [XL - 4.5, XR + 4.5]:
		c.box(Vector3(edge, 0.12, -4.0), Vector3(0.22, 0.18, 13.8), Color("a0a19a"))
	for i in 3:
		c.prop("barrel", Vector3(XR + 2.2, 0.07, -7.0 - i * 0.9), 0.8, i * 35, false, false)
	# Front cornices and a low, non-colliding cab parapet keep the cutaway readable.
	for y in [4.0, 8.0, 12.0]:
		c.box(Vector3(mid, y - 0.12, 1.68), Vector3(w + 1.3, 0.24, 0.25), Color("687370"))
	c.box(Vector3(mid, 12.23, 1.67), Vector3(w + 0.5, 0.46, 0.18), CONCRETE)
	c.box(Vector3(mid, 13.05, 1.67), Vector3(w + 0.5, 0.09, 0.09), STEEL)
	for px in [XL, 2658.0, 2663.0, 2668.0, XR]:
		c.box(Vector3(px, 12.75, 1.67), Vector3(0.08, 0.6, 0.08), STEEL)
	c.box(Vector3(mid, 15.68, -0.9), Vector3(w + 1.5, 0.12, 4.5), Color("687370"))
	c.box(Vector3(mid, 6.0, -5.2), Vector3(w + 1.0, 12.0, 5.4), CONCRETE)                       # the shaft behind the rooms
	c.box(Vector3(mid, 6.0, -2.5), Vector3(w, 12.0, 0.2), Color("b7b19d"))                      # the back wall of the rooms
	FacadeDamage.add(XL, XR, 0.0, 12.0, -2.38)
	for lvl in 3:
		var y: float = FLOOR_Y[lvl]
		c.box(Vector3(mid, y + 0.55, -2.38), Vector3(w, 1.1, 0.06), Color("6f7c7a"))
		for wx in [2655.8, 2659.4, 2663.0, 2666.6, 2670.2]:      # daylight windows in the back wall
			c.box(Vector3(wx, y + 2.4, -2.38), Vector3(1.5, 1.3, 0.05), Color("9fcde0"), Color("b9dff0"), 0.35)
			c.box(Vector3(wx, y + 2.4, -2.35), Vector3(0.07, 1.3, 0.05), STEEL)
	# floors: a slab through the whole depth, with the stairwell opening in the back strip where the flight below comes up through it
	c.box(Vector3(mid, 0.04, -0.4), Vector3(w, 0.07, 4.2), Color("5c6468"))
	for lvl in range(1, 4):
		var y: float = FLOOR_Y[lvl]
		var fl: Array = FLIGHTS[lvl - 1]
		var reach: float = absf(fl[2] - fl[0]) * 2.4 / (fl[3] - fl[1])      # the stretch of the flight with less than 2.4 m of headroom
		var hole0: float = fl[2] - reach if fl[2] > fl[0] else fl[2]
		var hole1: float = fl[2] if fl[2] > fl[0] else fl[2] + reach
		c.box(Vector3(mid, y - 0.2, 0.5), Vector3(w + 1.0, 0.4, 2.2), Color("8a8c86"))          # the front strip: the hero walks on it, its cut face looks at the camera
		c.solid(Vector3(mid, y - 0.2, 0.5), Vector3(w + 1.0, 0.4, 2.2))
		for seg in [[XL - 0.5, hole0], [hole1, XR + 0.5]]:
			if seg[1] > seg[0]:
				c.box(Vector3((seg[0] + seg[1]) * 0.5, y - 0.2, -1.55), Vector3(seg[1] - seg[0], 0.4, 1.9), Color("8a8c86"))
		c.box(Vector3(mid, y + 0.015, 0.5), Vector3(w, 0.03, 2.1), Color("4a5256"))      # linoleum
	# side walls of the three storeys: the hall has a doorway on the left, the cab has glass and posts instead
	for lvl in 3:
		for sx in [XL - 0.25, XR + 0.25]:
			var bottom: float = FLOOR_Y[lvl] + (2.7 if lvl == 0 else 0.0)
			var h: float = FLOOR_Y[lvl + 1] - 0.4 - bottom
			c.box(Vector3(sx, bottom + h * 0.5, -0.45), Vector3(0.5, h, 4.1), Color("b9b39b"))      # plaster, like the back wall (concrete grey made it a bunker)
			c.solid(Vector3(sx, bottom + h * 0.5, -0.45), Vector3(0.5, h, 3.0))
	# the outer faces of the side walls were two bare slabs: floor bands, small windows with frames, downpipes and a plinth
	for side in [-1.0, 1.0]:
		var ox: float = (XL - 0.5 if side < 0.0 else XR + 0.5) + side * 0.03
		c.box(Vector3(ox, 0.3, -0.45), Vector3(0.08, 0.6, 4.1), Color("5f6865"))
		c.box(Vector3(ox + side * 0.03, 5.5, 1.45), Vector3(0.12, 11.0, 0.14), Color("4a5551"))
		for lvl in 3:
			var wy: float = FLOOR_Y[lvl + 1] - 0.9
			c.box(Vector3(ox, wy, -0.45), Vector3(0.08, 0.28, 4.1), Color("767f7c"))
			if lvl == 0:
				continue
			for wz in [-1.6, -0.3, 1.0]:
				var gy: float = FLOOR_Y[lvl] + 1.9
				c.box(Vector3(ox, gy, wz), Vector3(0.08, 1.25, 1.0), Color("a8b4b0"))
				c.box(Vector3(ox + side * 0.03, gy, wz), Vector3(0.08, 1.05, 0.8), Color("2f3f46"))
	for f in FLIGHTS:
		_flight(c, f)
	_rooms(k, c)
	# the cab: glass back wall leaning out, posts, flat roof, consoles on both sides of the stairwell and the drawer desk
	c.box(Vector3(mid, 13.7, -2.5), Vector3(w + 0.4, 3.3, 0.08), GLASS, Color("9fd0e0"), 0.25)
	for px in [XL - 0.2, 2658.0, 2668.0, XR + 0.2]:
		c.box(Vector3(px, 13.7, -1.0), Vector3(0.12, 3.4, 0.12), STEEL)
	c.box(Vector3(mid, 15.5, -0.9), Vector3(w + 1.4, 0.3, 4.4), Color("39424a"))
	c.box(Vector3(2668.6, 12.55, -1.95), Vector3(7.4, 1.1, 0.6), Color("4d5a5f"))
	c.box(Vector3(2656.2, 12.55, -1.95), Vector3(5.2, 1.1, 0.6), Color("4d5a5f"))
	for i in 6:
		c.box(Vector3(2665.6 + i * 1.1, 13.15, -1.66), Vector3(0.5, 0.12, 0.05), Color("ffb347") if i % 2 else Color("7cf0a8"), Color("ffb347") if i % 2 else Color("7cf0a8"), 1.6)
	c.box(Vector3(mid, 16.15, 0.9), Vector3(9.4, 1.0, 0.1), Color("2f3b34"))      # a sign board standing on the roof (the lettering used to hang in the air over its edge)
	k.label("ŘÍZENÍ LETOVÉHO PROVOZU", Vector3(mid, 16.15, 0.97), 52, 0.0042, Color("ffe9a8"))
	for px in [XL - 5.8, XL - 2.6]:      # C1: 1.2 m further left: from the game camera the board hid the shift board inside (SMĚNA NOVÁK / DVOŘÁK)
		c.box(Vector3(px, 1.15, 1.2), Vector3(0.1, 2.3, 0.1), STEEL)
	c.box(Vector3(XL - 4.2, 2.3, 1.2), Vector3(3.6, 1.0, 0.1), Color("2f4a3a"))
	k.label("VĚŽ – VSTUP", Vector3(XL - 4.2, 2.3, 1.27), 64, 0.0052, Color("e8e4d8"))
	c.box(Vector3(mid, 16.0, -1.6), Vector3(0.4, 0.5, 0.4), Color("ff5a3a"), Color("ff3a1a"), 2.5)      # a beacon on the roof
	Life.finish(c)
	# The drawer desk (Part3Story makes it interactive) and the cab door on the far side (closed until the operator lets Kája go).
	drawer = Node3D.new()
	drawer.name = "KeyDrawer"
	drawer.position = Vector3(DRAWER_X, CAB_Y, -1.2)
	k.root.add_child(drawer)
	var dk := Part2Kit.new(drawer)
	dk.box(Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.7), Color("6b5a44"))
	dk.box(Vector3(0, 0.55, 0.36), Vector3(0.9, 0.22, 0.04), Color("4a3d2e"))
	dk.box(Vector3(0, 0.55, 0.39), Vector3(0.18, 0.05, 0.03), Color("c8c0a8"))
	cab_door = Node3D.new()
	cab_door.name = "CabDoor"
	cab_door.position = Vector3(CAB_DOOR_X, CAB_Y, 0.0)
	k.root.add_child(cab_door)
	Part2Kit.new(cab_door).box(Vector3(0, 1.15, 0), Vector3(0.18, 2.3, 1.4), Color("6d7a80"))
	Part2Kit.new(cab_door).box(Vector3(-0.1, 1.1, 0.35), Vector3(0.05, 0.08, 0.2), Color("c8c0a8"))
	cab_door_solid = k.solid(Vector3(CAB_DOOR_X, CAB_Y + 2.0, 0.0), Vector3(0.3, 4.0, 3.0))
	# steel parapets to crouch behind: on the far landings, and in the radio room (the operator fires down the stairwell at anyone climbing)
	for x in LANDINGS + [2659.0]:
		var y: float = height_at(x) if x > XR else FLOOR_Y[2]
		k.box(Vector3(x, y + 0.5, 0.75 if x > XR else 1.0), Vector3(2.4, 1.0, 0.2), Color("7f8a8c"))
		var span := Vector2(Part2.world_x(x - 1.2), Part2.world_x(x + 1.2))
		if not Game.covers.has(span):
			Game.covers.append(span)
	for lvl in 3:      # a ceiling lamp in every storey
		var lamp := OmniLight3D.new()
		lamp.name = "TowerLamp%d" % lvl
		lamp.position = Vector3(mid, FLOOR_Y[lvl] + 3.0, 0.8)
		lamp.omni_range = 12.0
		lamp.light_energy = 0.9
		lamp.light_color = Color(1.0, 0.9, 0.72)
		k.root.add_child(lamp)

# One steel flight in the back of a storey: treads, risers, two stringers and a rail on the open side.
static func _flight(c: Part2Kit, f: Array) -> void:
	var xa: float = f[0]
	var xb: float = f[2]
	var ya: float = f[1]
	var yb: float = f[3]
	var dir := signf(xb - xa)
	var tread := absf(xb - xa) / STEPS
	var rise := (yb - ya) / STEPS
	for i in STEPS:
		var x := xa + dir * (i + 0.5) * tread
		var y := ya + (i + 1) * rise
		c.box(Vector3(x, y - 0.03, STAIR_Z), Vector3(tread + 0.03, 0.06, 1.1), Color("8a949a"))
		c.box(Vector3(x - dir * tread * 0.5, y - rise * 0.5, STAIR_Z), Vector3(0.03, rise, 1.04), Color("3a444b"))
	var ang := atan2(yb - ya, xb - xa)
	var length := Vector2(xb - xa, yb - ya).length()
	for zo in [-0.55, 0.55]:
		var stringer := c.box(Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 - 0.17, STAIR_Z + zo), Vector3(length, 0.3, 0.07), STEEL)
		stringer.rotation.z = ang
	Life.beam(c, Vector3(xa, ya + 1.0, STAIR_Z + 0.58), Vector3(xb, yb + 1.0, STAIR_Z + 0.58), 0.06, YELLOW)
	for i in range(0, STEPS, 4):
		var t := (i + 0.5) / STEPS
		c.box(Vector3(lerpf(xa, xb, t), lerpf(ya, yb, t) + 0.5, STAIR_Z + 0.58), Vector3(0.05, 1.0, 0.05), YELLOW)

# Furniture and signs of the three storeys.
static func _rooms(k: Part2Kit, c: Part2Kit) -> void:
	var desk := Color("6b5a44")
	k.label("PŘÍZEMÍ", Vector3(2656.2, 3.3, -2.27), 64, 0.0065, Color("2a2a2a"), Color("d8d2b8"))
	k.label("DISPEČINK", Vector3(2656.2, 7.3, -2.27), 64, 0.0065, Color("2a2a2a"), Color("d8d2b8"))
	k.label("RADIOVÁ MÍSTNOST", Vector3(2657.4, 11.3, -2.27), 64, 0.0065, Color("2a2a2a"), Color("d8d2b8"))
	for i in 4:      # hall: lockers, a bench, an extinguisher, a notice board
		c.box(Vector3(2669.5 + i * 0.5, 1.0, -2.0), Vector3(0.46, 2.0, 0.5), Color("56707a") if i % 2 else Color("4a6670"))
	c.box(Vector3(2655.4, 0.3, -1.9), Vector3(0.12, 0.6, 0.6), STEEL)
	c.box(Vector3(2655.4, 0.62, -1.9), Vector3(2.0, 0.1, 0.6), Color("976b52"))
	c.box(Vector3(2667.6, 1.2, -2.2), Vector3(0.22, 0.5, 0.2), Color("c2372b"))
	c.box(Vector3(2661.0, 1.8, -2.33), Vector3(1.5, 1.0, 0.04), Color("a58a5f"))
	for dx in [2655.6, 2671.0]:      # dispatch room: desks with radio sets, a wall map
		c.box(Vector3(dx, 4.45, -1.5), Vector3(2.0, 0.9, 0.8), desk)
		c.box(Vector3(dx, 5.05, -1.5), Vector3(0.6, 0.3, 0.4), STEEL)
		c.box(Vector3(dx + 0.12, 5.12, -1.3), Vector3(0.1, 0.1, 0.04), Color("7cf0a8"), Color("7cf0a8"), 1.6)
	c.box(Vector3(2663.0, 6.1, -2.33), Vector3(2.8, 1.5, 0.04), Color("d8d2b8"))
	c.box(Vector3(2662.4, 6.0, -2.3), Vector3(0.9, 0.6, 0.02), Color("6f9f6a"))
	for i in 3:      # radio room: racks of blinking sets and a desk
		c.box(Vector3(2668.4 + i * 1.3, 9.0, -2.0), Vector3(1.1, 2.0, 0.6), STEEL)
		for j in 4:
			var lit := Color("ffb347") if (i + j) % 2 else Color("7cf0a8")
			c.box(Vector3(2668.4 + i * 1.3, 8.4 + j * 0.45, -1.69), Vector3(0.85, 0.05, 0.03), lit, lit, 1.2)
	c.box(Vector3(2654.8, 8.45, -1.5), Vector3(1.6, 0.9, 0.8), desk)
	c.box(Vector3(2654.8, 9.05, -1.5), Vector3(0.7, 0.35, 0.45), STEEL)

static func _segment(c: Part2Kit, xa: float, ya: float, xb: float, yb: float) -> void:
	var run := xb - xa
	var rise := yb - ya
	var length := sqrt(run * run + rise * rise)
	var ang := atan2(rise, run)
	var mid := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, 0.0)
	var n := Vector3(-sin(ang), cos(ang), 0.0)
	var center := mid - n * 0.25
	var sol := c.solid(center, Vector3(length, 0.5, 2.6))
	sol.rotation.z = ang
	var plate := c.box(center, Vector3(length, 0.5, 1.6), STEEL)
	plate.rotation.z = ang
	if rise != 0.0:      # treads: the ramp reads as a staircase
		var steps := int(length / 0.42)
		for i in steps:
			var t := (i + 0.5) / steps
			var p := Vector3(lerpf(xa, xb, t), lerpf(ya, yb, t), 0.0) + n * 0.03
			c.box(p, Vector3(0.08, 0.05, 1.5), Color("2c353b"))
	# railing in front and behind, posts down to the ground
	for z in [-0.85, 0.85]:
		Life.beam(c, Vector3(xa, ya + 1.05, z), Vector3(xb, yb + 1.05, z), 0.06, YELLOW)
	var posts := maxi(2, int(length / 3.0) + 1)
	for i in posts:
		var t := float(i) / (posts - 1)
		var x := lerpf(xa, xb, t)
		var y := lerpf(ya, yb, t)
		c.box(Vector3(x, y + 0.52, -0.85), Vector3(0.07, 1.05, 0.07), YELLOW)
		if y > 0.8:
			c.box(Vector3(x, (y - 0.3) * 0.5, -0.9), Vector3(0.22, y - 0.3, 0.22), STEEL)

static func _windsock(k: Part2Kit, at: Vector3) -> void:
	k.cyl(at + Vector3(0, 3.5, 0), 0.08, 7.0, Color("9a9d98"), false)
	var sock := P3Spin.make(k.root, at + Vector3(0, 6.85, 0), 0.9, 0.22)      # swings on its pole in the gusts
	var sk := Part2Kit.new(sock)
	sk.cyl(Vector3(0.05, 0, 0), 0.46, 0.06, Color("9a9d98"))
	for i in 4:
		sk.cyl(Vector3(0.7 + i * 0.75, -0.05 - i * 0.1, 0), 0.42 - i * 0.07, 0.72, Color("f07a2a") if i % 2 == 0 else Color("f2efe6"))

# The hangar stands behind the apron with its big doors facing the camera; Part3Story slides them apart.
static func _hangar(k: Part2Kit) -> void:
	var w := HANGAR_X1 - HANGAR_X0
	var mid := (HANGAR_X0 + HANGAR_X1) * 0.5
	var c := Life.chunk(k, "Hangar")
	var shell := Color("8f9a96")
	c.box(Vector3(mid, 4.5, -20.5), Vector3(w, 9.0, 0.4), shell)                         # back wall
	for x in [HANGAR_X0, HANGAR_X1]:
		c.box(Vector3(x, 4.5, -12.0), Vector3(0.4, 9.0, 17.2), shell)                      # gable walls
	# (the stepped roof is LetisteHangar's barrel vault now)
	c.box(Vector3(mid, 8.2, HANGAR_Z), Vector3(w, 1.6, 0.3), shell)                         # lintel over the doors
	c.box(Vector3(mid, 0.02, -12.0), Vector3(w, 0.04, 17.0), Color("777a74"))               # concrete floor inside
	FacadeDamage.add(HANGAR_X0, HANGAR_X1, 0.0, 9.0, HANGAR_Z + 0.14)
	for i in 3:
		c.box(Vector3(HANGAR_X0 + 6 + i * 14, 7.2, -12.0), Vector3(0.4, 0.2, 0.4), Color("ffe6b0"), Color("ffe6b0"), 1.2)
	# the front used to be a bare slab: corner pilasters, a plinth, caged lamps over the doors, a hose cabinet and a side door
	for x in [HANGAR_X0, HANGAR_X1]:
		c.box(Vector3(x, 4.5, HANGAR_Z + 0.12), Vector3(0.9, 9.0, 0.3), Color("6d7774"))
	c.box(Vector3(mid, 0.25, HANGAR_Z + 0.12), Vector3(w, 0.5, 0.3), Color("62695f"))
	for side in [-1, 1]:
		var lx: float = mid + side * w * 0.25
		c.box(Vector3(lx, 7.1, HANGAR_Z + 0.35), Vector3(0.5, 0.3, 0.4), Color("3d4543"))
		c.box(Vector3(lx, 6.9, HANGAR_Z + 0.4), Vector3(0.3, 0.12, 0.3), Color("ffe6b0"), Color("ffe6b0"), 1.4)
	c.box(Vector3(HANGAR_X0 + 2.2, 1.3, HANGAR_Z + 0.2), Vector3(0.8, 1.1, 0.14), Color("c8423a"))
	c.box(Vector3(HANGAR_X0 + 2.2, 1.35, HANGAR_Z + 0.28), Vector3(0.55, 0.7, 0.02), Color("e8e4d8"))
	c.box(Vector3(HANGAR_X1 - 2.6, 1.15, HANGAR_Z + 0.2), Vector3(1.0, 2.3, 0.14), Color("4a5a56"))      # a side door
	c.box(Vector3(HANGAR_X1 - 2.6, 2.45, HANGAR_Z + 0.22), Vector3(1.2, 0.15, 0.2), Color("6d7774"))
	_hangar_front_detail(c, w, mid)
	Life.finish(c)
	hangar_doors.clear()
	for side in [-1, 1]:
		var door := Node3D.new()
		door.name = "HangarDoor%s" % ("L" if side < 0 else "R")
		door.position = Vector3(mid + side * w * 0.25, 0.0, HANGAR_Z)
		k.root.add_child(door)
		var dk := Part2Kit.new(door)
		dk.box(Vector3(0, 3.7, 0), Vector3(w * 0.5, 7.4, 0.25), Color("5f6b67"))      # the leaf's frame shows between the panels
		for ry: float in [0.9, 6.95]:
			dk.box(Vector3(0, ry, 0.14), Vector3(w * 0.5 - 0.4, 0.12, 0.04), Color("4f5a56"))
		_hangar_door_detail(dk, side, w)
		Art.merge_static(door, [])      # the leaf's boxes become a few draw calls; it still slides as one node
		hangar_doors.append(door)
	lock_label = k.label("ZAMČENO", Vector3(HANGAR_DOOR_X, 2.6, HANGAR_Z + 0.36), 110, 0.0062, Color("1e1e1e"), Color("f2d24a"))
	var plate := Part2Kit.new(lock_label)      # a painted board on the doors, a chain across the meeting edge and a padlock
	plate.box(Vector3(0, 0, -0.03), Vector3(3.0, 0.8, 0.04), Color("f2d24a"))
	plate.box(Vector3(0, 0, -0.05), Vector3(3.15, 0.95, 0.03), Color("1e1e1e"))
	for i in 9:
		plate.box(Vector3(-0.9 + i * 0.225, -0.75, 0.0), Vector3(0.16, 0.08, 0.05), Color("8a8c86"))
	plate.box(Vector3(0, -0.95, 0.03), Vector3(0.22, 0.26, 0.1), Color("b8902a"))
	# The Čmelák inside: the flight's grey-box plane, at a believable size.
	plane = FlightPlane.new()
	plane.name = "Cmelak"
	plane.position = Vector3(PLANE_X, 1.45, PLANE_Z)
	plane.scale = Vector3.ONE * 1.4      # wing tips stay behind the doors
	k.root.add_child(plane)
	plane.set_physics_process(false)
	LetisteHangar.dress(k)
	if "--hangar-open" in OS.get_cmdline_user_args():      # dev: shots of the inside with the doors slid apart (as Part3Story._open_hangar leaves them)
		for door in hangar_doors:
			var side := signf(door.position.x - mid)
			door.position.x = mid + side * w * 0.75 - side * 1.0
		lock_label.visible = false

# Door leaf: panel seams, a dark kick plate, rivet rows, porthole windows and hazard stripes on the meeting edges (local coordinates of the door node).
static func _hangar_door_detail(dk: Part2Kit, side: int, w: float) -> void:
	var half := w * 0.25
	# (2026-11-26: twelve alternating bands, seams and a waist stripe made the doors a striped wall; now six framed panels in one calm paint)
	var pw := (w * 0.5 - 0.4) / 6.0
	for i in 6:
		dk.box(Vector3(-half + 0.2 + pw * (i + 0.5), 3.92, 0.14), Vector3(pw - 0.16, 5.9, 0.02), Color("8a9893") if i % 2 == 0 else Color("84928d"))
		dk.box(Vector3(-half + 0.2 + pw * (i + 0.5), 3.92, 0.155), Vector3(0.05, 5.9, 0.02), Color("76847f"))      # a stiffener down the panel
	dk.box(Vector3(0, 0.45, 0.15), Vector3(w * 0.5 - 0.3, 0.9, 0.04), Color("4f5a56"))      # kick plate
	for i in 18:      # rivets along the top rail
		dk.box(Vector3(-half + 0.6 + i * ((w * 0.5 - 1.2) / 17.0), 7.05, 0.16), Vector3(0.1, 0.1, 0.03), Color("9aa49f"))
	for i in 4:      # a row of portholes at head height
		var px := -half + 2.6 + i * ((w * 0.5 - 5.2) / 3.0)
		dk.box(Vector3(px, 5.5, 0.17), Vector3(1.5, 0.9, 0.02), Color("aab4af"))
		dk.box(Vector3(px, 5.5, 0.19), Vector3(1.3, 0.7, 0.03), Color("3a4a52"))
	for i in 10:      # hazard stripes on the meeting edge
		dk.box(Vector3(-side * (half - 0.15), 0.4 + i * 0.7, 0.16), Vector3(0.28, 0.35, 0.03), Color("d6a93c") if i % 2 == 0 else Color("2a2a2a"))

# Hangar front above and beside the doors: clerestory windows, pilasters, a gutter with down pipes, wall lamps, and the clutter at the foot of the wall.
static func _hangar_front_detail(c: Part2Kit, w: float, mid: float) -> void:
	var z := HANGAR_Z + 0.2
	for i in 6:      # clerestory windows in the lintel (the HANGÁR 1 sign moved up into the arched gable)
		var wx := HANGAR_X0 + 4.0 + i * ((w - 8.0) / 5.0)
		c.box(Vector3(wx, 8.2, z), Vector3(2.6, 0.7, 0.05), Color("3a4a52"))
		c.box(Vector3(wx, 8.2, z - 0.02), Vector3(2.9, 0.95, 0.04), Color("6d7774"))
		c.box(Vector3(wx, 8.2, z + 0.03), Vector3(0.06, 0.7, 0.02), Color("6d7774"))
	for i in 7:      # pilasters between them
		c.box(Vector3(HANGAR_X0 + 2.0 + i * ((w - 4.0) / 6.0), 8.2, z - 0.02), Vector3(0.35, 1.6, 0.14), Color("6d7774"))
	c.box(Vector3(mid, 9.1, z + 0.1), Vector3(w + 0.4, 0.2, 0.35), Color("4f5a56"))      # gutter
	for x in [HANGAR_X0 + 1.0, HANGAR_X1 - 1.0]:
		c.box(Vector3(x, 4.5, z + 0.12), Vector3(0.16, 9.0, 0.16), Color("4f5a56"))      # down pipes
		c.box(Vector3(x, 0.35, z + 0.18), Vector3(0.3, 0.5, 0.3), Color("4f5a56"))
	for x in [mid - 9.0, mid + 9.0]:      # wall lamps either side of the middle
		c.box(Vector3(x, 6.6, z + 0.2), Vector3(0.7, 0.18, 0.4), Color("3d4543"))
		c.box(Vector3(x, 6.4, z + 0.3), Vector3(0.45, 0.12, 0.3), Color("ffe6b0"), Color("ffe6b0"), 1.2)
	# big structure on the front: steel columns with base plates, a rust-red pipe run on brackets, X-bracing in the lintel, a cabinet with conduit, a caged ladder
	for i in 7:
		var cx := HANGAR_X0 + 0.5 + i * ((w - 1.0) / 6.0)
		if absf(cx - HANGAR_DOOR_X) < 2.6 or (cx > HANGAR_X0 + 2.0 and cx < HANGAR_X1 - 2.0):
			continue      # only the corner columns: the ones in front of the doors hid them behind dark bars
		c.box(Vector3(cx, 4.5, z + 0.32), Vector3(0.38, 9.0, 0.3), Color("55615d"))
		c.box(Vector3(cx, 0.12, z + 0.34), Vector3(0.6, 0.24, 0.5), Color("3f4845"))
	# (the rust-red pipe run over the doors crossed the HANGÁR 1 sign from the game camera: removed)
	for i in 3:      # X-bracing in the lintel bays
		var bx := mid + (i - 1) * 11.0
		for sgn in [-1.0, 1.0]:
			c.box(Vector3(bx, 8.2, z + 0.05), Vector3(6.4, 0.1, 0.06), Color("4a5551")).rotation_degrees.z = sgn * 12.0
	c.box(Vector3(HANGAR_X1 - 4.4, 1.5, z + 0.3), Vector3(0.9, 1.2, 0.4), Color("c8c2b0"))      # cabinet
	c.box(Vector3(HANGAR_X1 - 4.4, 3.4, z + 0.2), Vector3(0.06, 3.2, 0.06), Color("3f4845"))      # conduit
	c.box(Vector3(HANGAR_X1 - 3.0, 4.2, z + 0.3), Vector3(0.08, 8.4, 0.08), Color("4a5551"))
	c.box(Vector3(HANGAR_X1 - 2.6, 4.2, z + 0.3), Vector3(0.08, 8.4, 0.08), Color("4a5551"))
	for i in 20:
		c.box(Vector3(HANGAR_X1 - 2.8, 0.6 + i * 0.4, z + 0.3), Vector3(0.4, 0.05, 0.05), Color("6a7671"))
	# the left gable wall seen at a slant from the lane: ribs, a window band, roof vents, a pipe and a service door
	var gx := HANGAR_X0 - 0.22
	for i in 5:
		c.box(Vector3(gx, 4.5, -4.5 - i * 3.6), Vector3(0.14, 9.0, 0.3), Color("6d7774"))      # ribs
	for i in 4:
		var gz := -6.2 - i * 3.6
		c.box(Vector3(gx - 0.02, 6.4, gz), Vector3(0.05, 0.9, 2.0), Color("aab4af"))
		c.box(Vector3(gx - 0.04, 6.4, gz), Vector3(0.05, 0.7, 1.8), Color("3a4a52"))
	c.box(Vector3(gx - 0.03, 2.6, -5.0), Vector3(0.06, 2.4, 1.1), Color("4a5a56"))      # service door
	c.box(Vector3(gx - 0.08, 3.9, -5.0), Vector3(0.14, 0.18, 1.4), Color("6d7774"))
	c.box(Vector3(gx - 0.1, 4.5, -17.0), Vector3(0.16, 9.0, 0.16), Color("4f5a56"))      # pipe
	for i in 3:
		c.box(Vector3(gx - 0.04, 8.0, -7.0 - i * 4.0), Vector3(0.08, 0.5, 1.2), Color("56615d"))      # roof vents
	# clutter at the foot: tyre stack, drums, a pallet with crates, a ladder, a hydrant, an oil stain (z stays behind the lane)
	for i in 3:
		c.prop("junk_tire", Vector3(HANGAR_X0 + 5.0, 0.18 + i * 0.3, HANGAR_Z + 0.9), 1.0, i * 40, false, false)
	for i in 3:
		c.prop("barrel", Vector3(HANGAR_X0 + 7.2 + (i % 2) * 0.9, 0, HANGAR_Z + 0.9 + (i / 2) * 0.9), 1.0, i * 55, false, false)
	c.box(Vector3(HANGAR_X1 - 6.0, 0.08, HANGAR_Z + 1.0), Vector3(1.4, 0.16, 1.0), Color("806044"))
	c.prop("crate", Vector3(HANGAR_X1 - 6.2, 0.16, HANGAR_Z + 1.0), 0.8, 12, false, false)
	c.prop("crate_small", Vector3(HANGAR_X1 - 5.5, 0.16, HANGAR_Z + 0.9), 0.9, -20, false, false)
	c.prop("junk_ladder", Vector3(HANGAR_X1 - 9.0, 0, HANGAR_Z + 0.5), 1.0, 0, false, false)
	c.box(Vector3(mid + 5.0, 0.4, HANGAR_Z + 0.8), Vector3(0.3, 0.8, 0.3), Color("c8423a"))      # hydrant
	c.box(Vector3(mid + 5.0, 0.85, HANGAR_Z + 0.8), Vector3(0.45, 0.14, 0.35), Color("c8423a"))
	c.box(Vector3(mid - 3.0, 0.015, HANGAR_Z + 1.6), Vector3(3.2, 0.02, 1.4), Color("5a5d58"))      # oil stain on the apron

# No fights are spawned inside the tower: the aliens of the apron may follow Kája up the stairs (Part3Story, runners only).
static func encounters() -> Array:
	return [
		{"x": 2600.0, "waves": [[["runner", 3, "R"], ["heavy", 1, "R"]]], "label": "Letiště obsadili. Hledají letadla!"},
		{"x": 2640.0, "waves": [[["drone", 3, "both"]]], "label": "Drony kolem věže!"},
		{"x": 2712.0, "waves": [[["runner", 2, "both"], ["heavy", 1, "R"], ["drone", 1, "R"]]], "label": "Hlídají hangár!"},
	]

static func evidence() -> Dictionary:
	return {}

# 2026-11-15 (airfield rated 7-7.5: "empty apron and an empty strip before the hangar"): the apron road gets expansion joints, patches, cracks, oil stains,
# painted taxi marks and puddles; the grass strip in front of it gets low airfield props (tyre stacks, drums, cones, jerrycans, wheel chocks, a cable reel).
static func _apron_polish(k: Part2Kit, x0: float, x1: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2594
	var c := Life.chunk(k, "ApronPolish")
	var x := x0 + 3.0
	while x < x1 - 2.0:      # expansion joints across the apron every 6 m
		c.box(Vector3(x, 0.056, -0.6), Vector3(0.06, 0.012, 5.4), Color("55585a"))
		x += 6.0
	for i in int((x1 - x0) / 5.0):      # patches, oil stains and cracks
		var px := x0 + rng.randf() * (x1 - x0)
		var pz := -0.6 + rng.randf_range(-2.3, 2.3)
		match i % 3:
			0:
				var patch := c.box(Vector3(px, 0.058, pz), Vector3(rng.randf_range(1.0, 2.2), 0.012, rng.randf_range(0.6, 1.2)), Color("7a7d7a"))
				patch.rotation_degrees.y = rng.randf_range(-6, 6)
			1:
				var oil := c.cyl(Vector3(px, 0.06, pz), rng.randf_range(0.3, 0.7), 0.01, Color("3a3d3f"), false)
				oil.scale = Vector3(1.0, 1.0, 0.6)
			2:
				var crack := c.box(Vector3(px, 0.062, pz), Vector3(rng.randf_range(1.0, 2.4), 0.008, 0.04), Color("3d4042"))
				crack.rotation_degrees.y = rng.randf_range(0, 180)
	var tx := x0 + 4.0      # a dashed yellow taxi line along the middle of the apron and chevrons at the gate side
	while tx < x1 - 4.0:
		c.box(Vector3(tx, 0.064, -0.6), Vector3(1.6, 0.01, 0.12), Color("d6a93c"))
		tx += 3.2
	for i in 3:
		var pud := c.cyl(Vector3(x0 + 20.0 + i * 60.0 + rng.randf_range(-6, 6), 0.062, -0.4 + rng.randf_range(-1.2, 1.2)), rng.randf_range(0.7, 1.2), 0.01, Color("4a5560"), false, Color("2a3540"), 0.2, true)
		pud.scale = Vector3(1.0, 1.0, 0.5)
	Life.finish(c)
	var p := Life.chunk(k, "ApronProps")
	var px := x0 + 5.0      # the near grass strip
	var n := 0
	while px < x1 - 6.0:
		var z := 3.8 + rng.randf() * 1.4
		match n % 5:
			0:      # a stack of tyres
				for t in 3:
					var tyre := p.cyl(Vector3(px, 0.13 + t * 0.26, z), 0.42, 0.24, Color("1f2124"), false)
					tyre.rotation_degrees.y = t * 20.0
			1:      # a row of traffic cones
				for t in 4:
					_cone(p, Vector3(px + t * 0.9, 0.0, z))
			2:      # fuel drums and jerrycans
				p.cyl(Vector3(px, 0.45, z), 0.32, 0.9, Color("3f6a4f"), false)
				p.cyl(Vector3(px + 0.7, 0.45, z + 0.2), 0.32, 0.9, Color("a8503a"), false)
				for j in 3:
					p.box(Vector3(px + 1.4 + j * 0.35, 0.22, z), Vector3(0.28, 0.4, 0.14), Color("c8423a") if j % 2 == 0 else Color("d6a93c"))
			3:      # wheel chocks and a cable reel
				for j in 2:
					p.box(Vector3(px + j * 0.7, 0.1, z), Vector3(0.5, 0.2, 0.25), Color("6a5a40"))
				var reel := p.cyl(Vector3(px + 2.0, 0.5, z), 0.5, 0.2, Color("7a6a48"), false)
				reel.rotation_degrees.x = 90.0
				var hub := p.cyl(Vector3(px + 2.0, 0.5, z), 0.15, 0.24, Color("3f4442"), false)
				hub.rotation_degrees.x = 90.0
			4:      # a step ladder and a fire-extinguisher stand
				p.box(Vector3(px, 0.6, z), Vector3(0.7, 0.05, 0.4), Color("c8c2b0"))
				for j in [-0.3, 0.3]:
					p.box(Vector3(px + j, 0.3, z), Vector3(0.05, 0.6, 0.4), Color("8a8c86"))
				p.cyl(Vector3(px + 1.2, 0.3, z), 0.1, 0.6, Color("c8423a"), false)
				p.box(Vector3(px + 1.2, 0.8, z), Vector3(0.5, 0.35, 0.04), Color("f2efe6"))
		n += 1
		px += rng.randf_range(16.0, 24.0)      # (every 7-11 m it was a junk yard)
	Life.finish(p)
