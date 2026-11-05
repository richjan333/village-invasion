class_name ZoneLetiste
extends RefCounted
# Part 3: the farm's crop-dusting airfield. Gate → office container → the control tower (steel stairs up the front, the glass cab on top with
# the operator, stairs down the other side) → the workshop (rest) → the hangar with the Čmelák. Part3Story runs the operator, the drawer
# with the hangar key, the hangar doors and boarding; this file only builds them and keeps the nodes it needs in static vars.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const CONCRETE := Color("8d8f88")
const STEEL := Color("56616f")
const YELLOW := Color("c2a158")
const GLASS := Color("6f9fb3")

# Walkway of the tower: [x_start, y_start, x_end, y_end] (route x). Up the front, across the cab, down the far side.
const TOWER := [
	[2626.0, 0.0, 2634.0, 4.0], [2634.0, 4.0, 2638.0, 4.0], [2638.0, 4.0, 2646.0, 8.0], [2646.0, 8.0, 2650.0, 8.0],
	[2650.0, 8.0, 2658.0, 12.0], [2658.0, 12.0, 2668.0, 12.0],
	[2668.0, 12.0, 2676.0, 8.0], [2676.0, 8.0, 2678.0, 8.0], [2678.0, 8.0, 2686.0, 4.0], [2686.0, 4.0, 2688.0, 4.0], [2688.0, 4.0, 2696.0, 0.0],
]
const TOWER_X0 := 2626.0
const TOWER_X1 := 2696.0
const CAB_X0 := 2658.0
const CAB_X1 := 2668.0
const CAB_Y := 12.0
const OPERATOR_X := 2666.0
const DRAWER_X := 2660.6
const CAB_DOOR_X := 2668.4
const LANDINGS := [2636.0, 2648.0]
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
	_gate(k)
	_office(k)
	_tower(k)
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
	P3Details.letiste(k)

static func _runway(k: Part2Kit, x0: float, x1: float) -> void:
	k.box(Vector3((x0 + x1) * 0.5, 0.03, -34.0), Vector3(x1 - x0 + 60.0, 0.03, 14.0), Color("8aa45e"))
	var x := x0 - 20.0
	while x < x1 + 30.0:
		for z in [-27.3, -40.7]:
			k.box(Vector3(x, 0.15, z), Vector3(1.2, 0.3, 0.5), Color("e8e4d8"))
		x += 18.0

static func _gate(k: Part2Kit) -> void:
	for z in [-3.8, 3.0]:
		k.box(Vector3(2596, 1.3, z), Vector3(0.35, 2.6, 0.35), Color("6e7470"))
	var bar := k.box(Vector3(2597.6, 2.6, -4.4), Vector3(3.6, 0.14, 0.14), Color("d8463a"))
	bar.rotation.z = 1.1      # the barrier arm sticks up, broken
	P3Build.signpost(k, 2600, -5.6, "AGROLETIŠTĚ JZD RUDÝ ŘÍJEN\nNEPOVOLANÝM VSTUP ZAKÁZÁN")
	var fx := 2560.0
	while fx < 2800.0:
		if absf(fx - 2596.0) > 4.0:
			k.box(Vector3(fx, 0.9, -6.6), Vector3(0.1, 1.8, 0.1), Color("7c7f7a"))
		fx += 6.0
	k.box(Vector3(2680.0, 1.5, -6.6), Vector3(240.0, 0.04, 0.04), Color("9a9d98"))

static func _office(k: Part2Kit) -> void:
	k.box(Vector3(2609, 1.35, -9.0), Vector3(6.0, 2.7, 2.6), Color("b9b39b"))
	k.box(Vector3(2609, 2.75, -9.0), Vector3(6.2, 0.12, 2.8), Color("5f655f"))
	k.box(Vector3(2607.6, 1.5, -7.68), Vector3(1.6, 0.9, 0.04), Color("2f3e46"), Color("ffd99a"), 0.6)
	k.label("PROVOZNÍ BUŇKA", Vector3(2609, 2.3, -7.66), 40, 0.0035, Color("2a2a2a"), Color("d8d2b8"))

# The tower: a concrete shaft behind, steel stairs in the hero's plane, a glass cab on top. Under the stairs everything is closed off
# (the walkway's low ends meet the ground), so the hero and the aliens can only go over it.
static func _tower(k: Part2Kit) -> void:
	var c := Life.chunk(k, "AirfieldTower")
	Enemy.flat_ranges.append(Vector2(Part2.world_x(TOWER_X0), Part2.world_x(TOWER_X1)))      # enemies on the stairs walk in the hero plane
	for s in TOWER:
		_segment(c, s[0], s[1], s[2], s[3])
	# the shaft: four storeys, windows on every floor
	c.box(Vector3(2663, 6.0, -4.6), Vector3(12.0, 12.0, 6.0), CONCRETE)
	for floor_i in 3:
		for wx in [2659.5, 2663.0, 2666.5]:
			c.box(Vector3(wx, 2.0 + floor_i * 4.0, -1.58), Vector3(1.4, 1.1, 0.06), Color("23313a"), Color("ffcf8a") if floor_i == 1 else Color.BLACK, 0.5 if floor_i == 1 else 0.0)
	# the cab: glass back wall leaning out, posts, flat roof, a console and the drawer desk
	c.box(Vector3(2663, 13.6, -2.4), Vector3(11.0, 3.0, 0.08), GLASS, Color("9fd0e0"), 0.25)
	for px in [2658.2, 2660.8, 2663.4, 2666.0, 2667.8]:
		c.box(Vector3(px, 13.7, -1.0), Vector3(0.12, 3.4, 0.12), STEEL)
	c.box(Vector3(2663, 15.5, -1.0), Vector3(11.4, 0.3, 3.4), Color("39424a"))
	c.box(Vector3(2663, 12.55, -1.9), Vector3(9.6, 1.1, 0.6), Color("4d5a5f"))      # radio console along the glass
	for i in 6:
		c.box(Vector3(2659.5 + i * 1.4, 13.15, -1.66), Vector3(0.5, 0.12, 0.05), Color("ffb347") if i % 2 else Color("7cf0a8"), Color("ffb347") if i % 2 else Color("7cf0a8"), 1.6)
	k.label("ŘÍZENÍ LETOVÉHO PROVOZU", Vector3(2663, 16.1, -0.9), 52, 0.0042, Color("ffe9a8"))
	k.label("VĚŽ", Vector3(2663, 8.0, -1.55), 96, 0.006, Color("e8e4d8"))      # between the window rows
	# a beacon on the roof
	c.box(Vector3(2663, 16.0, -1.6), Vector3(0.4, 0.5, 0.4), Color("ff5a3a"), Color("ff3a1a"), 2.5)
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
	for x in LANDINGS:
		k.box(Vector3(x, height_at(x) + 0.5, 0.75), Vector3(2.4, 1.0, 0.2), Color("7f8a8c"))      # a steel parapet on the landing: crouch behind it
		var span := Vector2(Part2.world_x(x - 1.2), Part2.world_x(x + 1.2))
		if not Game.covers.has(span):
			Game.covers.append(span)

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
	for i in 5:      # a stepped arch for the roof
		var y := 9.0 + sin(PI * (i + 0.5) / 5.0) * 2.6
		c.box(Vector3(mid, y, -4.0 - i * 3.4), Vector3(w + 0.6, 0.3, 3.5), Color("6d7774"))
	c.box(Vector3(mid, 8.2, HANGAR_Z), Vector3(w, 1.6, 0.3), shell)                         # lintel over the doors
	c.box(Vector3(mid, 0.02, -12.0), Vector3(w, 0.04, 17.0), Color("777a74"))               # concrete floor inside
	c.label("HANGÁR 1", Vector3(mid, 8.2, HANGAR_Z + 0.2), 110, 0.006, Color("f2efe6"))
	for i in 3:
		c.box(Vector3(HANGAR_X0 + 6 + i * 14, 7.2, -12.0), Vector3(0.4, 0.2, 0.4), Color("ffe6b0"), Color("ffe6b0"), 1.2)
	Life.finish(c)
	hangar_doors.clear()
	for side in [-1, 1]:
		var door := Node3D.new()
		door.name = "HangarDoor%s" % ("L" if side < 0 else "R")
		door.position = Vector3(mid + side * w * 0.25, 0.0, HANGAR_Z)
		k.root.add_child(door)
		var dk := Part2Kit.new(door)
		dk.box(Vector3(0, 3.7, 0), Vector3(w * 0.5, 7.4, 0.25), Color("7d8b86"))
		for r in 5:
			dk.box(Vector3(0, 0.8 + r * 1.5, 0.14), Vector3(w * 0.5 - 0.4, 0.08, 0.04), Color("5f6b67"))
		hangar_doors.append(door)
	lock_label = k.label("ZAMČENO", Vector3(HANGAR_DOOR_X, 2.6, HANGAR_Z + 0.3), 96, 0.006, Color("ffd060"))
	# The Čmelák inside: the flight's grey-box plane, at a believable size.
	plane = FlightPlane.new()
	plane.name = "Cmelak"
	plane.position = Vector3(PLANE_X, 1.45, PLANE_Z)
	plane.scale = Vector3.ONE * 1.4      # wing tips stay behind the doors
	k.root.add_child(plane)
	plane.set_physics_process(false)

static func encounters() -> Array:
	return [
		{"x": 2600.0, "waves": [[["runner", 3, "R"], ["heavy", 1, "R"]]], "label": "Letiště obsadili. Hledají letadla!"},
		{"x": 2640.0, "waves": [[["drone", 3, "both"]]], "label": "Drony kolem věže!"},
		{"x": 2700.0, "waves": [[["runner", 2, "both"], ["heavy", 1, "R"], ["drone", 1, "R"]]], "label": "Hlídají hangár!"},
	]

static func evidence() -> Dictionary:
	return {}
