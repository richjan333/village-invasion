class_name P3ForestRun
extends RefCounted
# Part 3, the forest behind the farm as a run in the spirit of the woods in Limbo (long layered depth, hills, things to jump): a climb and a descent
# (Nature.hill3), fallen trunks to hop over, rusty gamekeeper's traps lying in the track, a rock ledge, and a pond in the valley that is crossed on
# stones and a trunk (fall in and the hero is fished out on the bank he came from, a little the worse). Existing models only (log, rock_*, stump, fern),
# the traps and the water are plain boxes / discs. Jump: 1.3 m high, ~3 m far at full speed, so hurdles are <= 1.0 m and gaps ~2 m.
# Route x, lane z = 0. Nothing here is solid across the whole lane depth: the aliens' steering goes round it.
const Nature = preload("res://scripts/part2/zones/nature.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const WATER_Y := -0.42
const HURDLES := [[2263.0, 0.45, 4.0], [2317.5, 0.45, -8.0], [2371.0, 0.47, 6.0]]      # x, scale of the `log` model (4 m long at 1.0), yaw
const TRAPS := [2301.0, 2386.0]
# The pond: [model, centre x, scale, base y]; model heights are 1 m (rocks) so the top is base + scale.
const STEPS := [["rock_a", 2331.0, 1.5, -1.35], ["log", 2335.3, 0.72, -1.05], ["rock_b", 2339.7, 1.5, -1.35], ["rock_a", 2343.5, 1.35, -1.2]]
# Where the scripted walk of the tests takes off (route x): before each hurdle and trap, the rock steps, and at the edge of every stone in the pond.
const JUMPS := [2261.6, 2299.5, 2316.1, 2356.9, 2358.3, 2369.7, 2384.5, 2328.2, 2331.6, 2336.4, 2340.3, 2344.0]
static var falls := 0      # times the hero fell into the pond (tests)
const BANK_W := 2325.4
const BANK_E := 2349.0

static func _h(x: float, z := 0.0) -> float:
	return Nature.height(x, z, Dressing.AMP_W)

static func build(k: Part2Kit) -> void:
	for h in HURDLES:
		_hurdle(k, h[0], h[1], h[2])
	for t in TRAPS:
		_trap(k, t)
	_ledge(k, 2358.0)
	_pond(k)

# A fallen trunk across the track, about hip high.
static func _hurdle(k: Part2Kit, x: float, sc: float, yaw: float) -> void:
	var y := _h(x)
	k.prop("log", Vector3(x, y - 0.04, -0.3), sc, yaw, false)
	k.solid(Vector3(x, y + 0.3, -0.3), Vector3(3.2 * sc, 0.6, 1.1))
	for dx in [-1.5, 1.3]:      # a fern and a stone at the ends so it does not stand alone
		var fx: float = x + dx * sc * 2.0
		k.prop("fern", Vector3(fx, _h(fx, -1.6), -1.6), 0.8, x * 17.0, false, false)

# Two steps of stone to climb (the second needs a jump).
static func _ledge(k: Part2Kit, x: float) -> void:
	var y := _h(x)
	k.prop("rock_a", Vector3(x, y - 0.05, -0.2), 0.62, 20.0, false)
	k.solid(Vector3(x, y + 0.3, -0.2), Vector3(0.9, 0.6, 1.0))
	var y2 := _h(x + 1.9)
	k.prop("rock_moss", Vector3(x + 1.9, y2 - 0.05, -0.2), 0.52, -15.0, false)
	k.solid(Vector3(x + 1.9, y2 + 0.5, -0.2), Vector3(1.05, 1.0, 1.1))

# An old steel trap in the track. It is open and a bit hidden between ferns; stepping on it shuts it and costs health. Jump it.
static func _trap(k: Part2Kit, x: float) -> void:
	var y := _h(x)
	var iron := Color("4b4741")
	var rust := Color("7a4a2c")
	var pos := Vector3(x, y, 0.1)
	var root := Node3D.new()
	root.name = "ForestTrap"
	root.position = pos
	k.root.add_child(root)
	var plate := k.box(pos + Vector3(0, 0.03, 0), Vector3(1.0, 0.06, 0.5), iron)
	_reparent(plate, root)
	plate.position = Vector3(0, 0.03, 0)
	var jaws: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.42, 0.07, 0)
		root.add_child(pivot)
		var jaw := k.box(pos, Vector3(0.46, 0.05, 0.4), rust)
		_reparent(jaw, pivot)
		jaw.position = Vector3(-side * 0.23, 0.0, 0)
		for i in 4:      # teeth
			var tooth := k.box(pos, Vector3(0.04, 0.09, 0.04), iron)
			_reparent(tooth, jaw)
			tooth.position = Vector3(-side * -0.2 + 0.0, 0.05, -0.15 + i * 0.1)
		pivot.rotation_degrees.z = -side * 62.0      # open: the jaws stand up on both sides
		jaws.append(pivot)
	var chain := k.cyl(pos + Vector3(0, 0.05, 0.25), 0.02, 0.9, iron, true)
	_reparent(chain, root)
	chain.position = Vector3(0.9, 0.05, 0.25)
	for fx in [-0.8, 0.85]:
		k.prop("fern", Vector3(x + fx, _h(x + fx, -0.9), -0.9), 0.55, fx * 90.0, false, false)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2      # the hero only
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 0.5, 0.9)
	cs.shape = box
	area.add_child(cs)
	area.position = Vector3(0, 0.25, 0)
	root.add_child(area)
	var fired := [false]
	area.body_entered.connect(func(body: Node3D) -> void:
		if fired[0] or not (body is Player):
			return
		fired[0] = true
		var tw := root.create_tween().set_parallel(true)
		for j in jaws.size():
			tw.tween_property(jaws[j], "rotation_degrees:z", (4.0 if j == 0 else -4.0), 0.07)
		Sfx.play("hurt", -4.0, 0.8)
		Fx.burst(area.global_position + Vector3(0, 0.2, 0), Color(0.75, 0.7, 0.6), 10, 3.0, 0.06, 0.4, 9.0)
		(body as Player).take_damage(18, "trap"))

static func _reparent(n: Node3D, to: Node3D) -> void:
	var from := n.get_parent()
	if from:
		from.remove_child(n)
	to.add_child(n)
	n.position = Vector3.ZERO

static func _pond(k: Part2Kit) -> void:
	var cx := (Nature.POND_X0 + Nature.POND_X1) * 0.5 + 0.1
	var cz := (Nature.POND_Z.x + Nature.POND_Z.y) * 0.5
	# the water: a dark mirror disc that catches the pink sky; the terrain bowl hides its edge
	var water := k.cyl(Vector3(cx, WATER_Y, cz), 1.0, 0.012, Color("1f3a40"), false, Color("5b8a96"), 0.22, true)
	water.scale = Vector3(10.6, 1.0, 7.6)
	water.name = "ForestPond"
	# stepping stones and the trunk, solid on top
	for s in STEPS:
		var model: String = s[0]
		var sc: float = s[2]
		var by: float = s[3]
		var sx: float = s[1]
		k.prop(model, Vector3(sx, by, -0.2), sc, sx * 13.0 if model != "log" else 0.0, false)
		var w := 1.1 * sc if model != "log" else 2.6
		var top := by + sc * (1.0 if model != "log" else 1.5)
		if model == "log":      # a floating trunk: its flat top is lower than its branches
			top = by + 1.1
		k.solid(Vector3(sx, (top + by) * 0.5, -0.2), Vector3(w, top - by, 1.8))
	# lily pads and reeds, a few of them, out of the jumping line
	var rng := RandomNumberGenerator.new()
	rng.seed = 4412
	for i in 12:
		var px := rng.randf_range(Nature.POND_X0 + 1.5, Nature.POND_X1 - 1.0)
		var pz := rng.randf_range(Nature.POND_Z.x + 1.5, Nature.POND_Z.y - 1.0)
		if absf(pz + 0.2) < 1.2:
			pz += 2.4
		var pad := k.cyl(Vector3(px, WATER_Y + 0.02, pz), 0.3, 0.01, Color("3e6a3a").lerp(Color("5a7f3c"), rng.randf()), false)
		pad.scale = Vector3(rng.randf_range(0.7, 1.4), 1.0, rng.randf_range(0.7, 1.2))
	for i in 9:
		var rx := Nature.POND_X0 + rng.randf_range(-1.5, 20.5)
		var rz := rng.randf_range(Nature.POND_Z.x + 1.0, -4.0) if i % 2 == 0 else rng.randf_range(2.0, Nature.POND_Z.y)
		k.prop("fern", Vector3(rx, maxf(_h(rx, rz), WATER_Y - 0.1), rz), rng.randf_range(0.9, 1.5), rng.randf() * 360.0, false, false)
	P3Details._mist(k, Nature.POND_X0 - 2.0, Nature.POND_X1 + 2.0, 8815, Color(0.9, 0.86, 0.78, 0.2), -2.5, 0.2)
	# the hazard: below the waterline inside the bowl
	var area := Area3D.new()
	area.name = "PondHazard"
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(Nature.POND_X1 - Nature.POND_X0 - 0.4, 1.0, 14.0)
	cs.shape = box
	area.add_child(cs)
	area.position = Vector3(cx - 0.1, -0.95, cz)
	k.root.add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if not (body is Player):
			return
		var p := body as Player
		falls += 1
		var from_west: bool = area.to_local(p.global_position).x < 0.0
		var bx := BANK_W if from_west else BANK_E
		p.velocity = Vector3.ZERO
		p.global_position = k.root.to_global(Vector3(bx, _h(bx) + 0.1, 0.0))
		Fx.burst(area.global_position + Vector3(0, 0.9, 0), Color(0.6, 0.8, 0.9), 16, 3.5, 0.08, 0.6, 9.0)
		Sfx.play("hurt", -6.0, 0.7)
		p.take_damage(6, "water"))
