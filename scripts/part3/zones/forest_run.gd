class_name P3ForestRun
extends RefCounted
# Part 3, the forest behind the farm as a run in the spirit of the woods in Limbo (long layered depth, hills, things to jump): four climbs and descents
# (Nature.hill3, up to 6.4 m), fallen trunks to hop over, rusty gamekeeper's traps lying in the track, rock ledges, a pond in the first valley and a brook
# after the second hill, both crossed on stones (fall in and the hero is fished out on the bank he came from, a little the worse).
# Existing models only (log, rock_*, fern); the traps and the water are plain boxes / discs.
# Jump: 1.3 m high, ~3 m far at full speed, so hurdles are <= 0.7 m and gaps ~2 m.
# Everything is in the forest's physical coordinates (Part2.phys_x), lane z = 0. Nothing here is solid across the whole lane depth: the aliens' steering goes round it.
const Nature = preload("res://scripts/part2/zones/nature.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const WATER_Y := -0.42
const HURDLES := [[2263.0, 0.45, 4.0], [2317.0, 0.45, -8.0], [2392.0, 0.47, 6.0], [2428.0, 0.45, -5.0], [2460.0, 0.47, 9.0], [2522.0, 0.45, 3.0],
	[2572.0, 0.47, -7.0], [2616.0, 0.45, 5.0], [2662.0, 0.45, -4.0], [2694.0, 0.47, 8.0]]      # x, scale of the `log` model (4 m long at 1.0), yaw
const TRAPS := [2301.0, 2412.0, 2446.0, 2566.0, 2604.0, 2702.0]
const LEDGES := [2322.0, 2586.0]      # two steps of stone (the second needs a jump); the first one used to stand on the rim of the pond (2344), the hero had to jump over it onto the bank before the first stone
const KIT := {"rock_a": [1.11, 1.0], "rock_b": [1.02, 1.0], "rock_moss": [1.93, 2.0]}
static var falls := 0      # times the hero fell into the water (tests)

static func _h(x: float, z := 0.0) -> float:
	return Nature.height(x, z, Dressing.AMP_W)

static func _slope_z(x: float, z := 0.0) -> float:
	const EPS := 0.1
	return atan((_h(x + EPS, z) - _h(x - EPS, z)) / (2.0 * EPS))

# Stone dimensions at the bowl floor; keep the top at a fixed height above water.
static func _stone(model: String, pd: Array, variation := 1.0) -> Dictionary:
	var floor_y := -float(pd[4]) - 0.15
	var top := WATER_Y + 0.55
	var sc := (top - floor_y) / float(KIT[model][1]) * variation
	return {"w": minf(float(KIT[model][0]) * sc, 2.6) * 0.92, "sc": sc,
		"by": top - float(KIT[model][1]) * sc, "top": top, "floor": floor_y}

# [model, centre x, left edge, right edge, scale variation]; equal gaps from bank to bank.
static func steps(pd: Array) -> Array:
	var models: Array = ["rock_a", "rock_b", "rock_moss", "rock_a", "rock_b", "rock_moss", "rock_a", "rock_b"] if pd[1] - pd[0] > 12.0 else ["rock_a", "rock_b"]
	var variations := [0.90, 0.92, 1.08, 0.96, 1.04, 0.94, 1.10, 1.02]
	var widths := 0.0
	for i in models.size():
		widths += _stone(models[i], pd, variations[i % variations.size()]).w
	var gap: float = (pd[1] - pd[0] - widths) / (models.size() + 1)
	var out := []
	var x: float = pd[0] + gap
	for i in models.size():
		var variation: float = variations[i % variations.size()]
		var w: float = _stone(models[i], pd, variation).w
		out.append([models[i], x + w * 0.5, x, x + w, variation])
		x += w + gap
	return out

# Where the scripted walk of the tests takes off (physical x): before each hurdle and trap, the rock steps, and at the edge of every stone in the water.
static func jump_points() -> Array:
	var out := []
	for h in HURDLES:
		out.append(h[0] - 1.4)
	for t in TRAPS:
		out.append(t - 1.5)
	for l in LEDGES:
		out.append(l - 1.1)
		out.append(l + 0.35)
	# the ford: the walk only knows the full held jump (~3.1 m: the stone tops are only ~0.13 m above the bank), so every take-off is placed
	# so the first take-off is that far before the middle of the first stone and every next one just past the middle of the stone it stands on. (The old take-offs at the bank's
	# edge and at each stone's far edge were set for the logs and carried the walk over the first stone into the water.)
	for pd in Nature.PONDS3:
		var st := steps(pd)
		if st.is_empty():
			continue
		out.append(float(st[0][1]) - 3.35)      # from the bank, a full jump: lands a little before the middle of the first stone (its top is only ~0.13 m up)
		for i in st.size():
			out.append(float(st[i][3]) - 0.3)      # stone to stone a SHORT hop (~2.1 m, the walk lets go of jump over the water): from near the far edge onto the next one
	return out

static func build(k: Part2Kit) -> void:
	for h in HURDLES:
		_hurdle(k, h[0], h[1], h[2])
	for t in TRAPS:
		_trap(k, t)
	for l in LEDGES:
		_ledge(k, l)
	for pd in Nature.PONDS3:
		_water(k, pd)

# A fallen trunk across the track, hip high at most.
static func _hurdle(k: Part2Kit, x: float, sc: float, yaw: float) -> void:
	var y := _h(x)
	var trunk := k.prop("log", Vector3(x, y - 0.04, -0.3), sc, yaw, false)
	var slope := _slope_z(x)
	if trunk:
		trunk.rotation.z = slope      # the model lies along x: pitch it with the track (rotation.x tilted it sideways)
	var blocker := k.solid(Vector3(x, y + 0.3, -0.3), Vector3(3.2 * sc, 0.6, 1.1))
	blocker.rotation.z = slope
	for dx in [-1.5, 1.3]:      # a fern at the ends so it does not stand alone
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

# A pond or a brook: the water, the stones (solid on top), lily pads and reeds, a veil of mist, and the hazard below the waterline.
static func _water(k: Part2Kit, pd: Array) -> void:
	var x0: float = pd[0]
	var x1: float = pd[1]
	var cx := (x0 + x1) * 0.5
	var cz: float = pd[2]
	var zh: float = pd[3]
	var water := k.cyl(Vector3(cx, WATER_Y, cz), 1.0, 0.012, Color("1f3a40"), false, Color("5b8a96"), 0.22, true)
	water.scale = Vector3((x1 - x0) * 0.5 + 1.4, 1.0, zh + 0.6)
	water.name = "ForestWater"
	WaterReflect.attach(k.root, water, Vector2((x1 - x0) * 0.5 + 1.4, zh + 0.6), WATER_Y)
	for s in steps(pd):
		var model: String = s[0]
		var st := _stone(model, pd, s[4])
		k.prop(model, Vector3(s[1], st.by, -0.2), st.sc, fmod(s[1] * 13.0, 40.0) - 20.0, false)
		var fl: float = st.floor
		k.solid(Vector3(s[1], (st.top + fl) * 0.5, -0.2), Vector3(st.w, st.top - fl, 1.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4412 + int(x0)
	for i in int((x1 - x0) * 0.5):
		var px := rng.randf_range(x0 + 1.5, x1 - 1.0)
		var pz := rng.randf_range(cz - zh * 0.8, cz + zh * 0.8)
		if absf(pz + 0.2) < 1.2:
			pz += 2.4
		var pad := k.cyl(Vector3(px, WATER_Y + 0.02, pz), 0.3, 0.01, Color("3e6a3a").lerp(Color("5a7f3c"), rng.randf()), false)
		pad.scale = Vector3(rng.randf_range(0.7, 1.4), 1.0, rng.randf_range(0.7, 1.2))
	for i in int(maxf(5.0, (x1 - x0) * 0.4)):
		var rx := x0 + rng.randf_range(-1.5, x1 - x0 + 1.5)
		var rz := rng.randf_range(cz - zh * 0.9, -4.0) if i % 2 == 0 else rng.randf_range(2.0, minf(cz + zh, 5.0))
		k.prop("fern", Vector3(rx, maxf(_h(rx, rz), WATER_Y - 0.1), rz), rng.randf_range(0.9, 1.5), rng.randf() * 360.0, false, false)
	P3Details._mist(k, x0 - 2.0, x1 + 2.0, 8815 + int(x0), Color(0.9, 0.86, 0.78, 0.2), -2.5, 0.2)
	var area: Area3D = preload("res://scripts/part3/zones/water_hazard.gd").new()
	area.name = "WaterHazard"
	area.collision_layer = 0
	area.collision_mask = 2
	area.set("water_y", WATER_Y)
	area.set("half", Vector2((x1 - x0) * 0.5, zh))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(x1 - x0 - 0.4, 1.0, zh * 2.0)
	cs.shape = box
	area.add_child(cs)
	area.position = Vector3(cx, -0.95, cz)
	k.root.add_child(area)
	var bank_w := x0 - 2.2
	var bank_e := x1 + 2.2
	var fish := func(body: Node3D) -> void:
		if not (body is Player):
			return
		var p := body as Player
		falls += 1
		var from_west: bool = area.to_local(p.global_position).x < 0.0
		var bx := bank_w if from_west else bank_e
		p.velocity = Vector3.ZERO
		p.global_position = k.root.to_global(Vector3(bx, _h(bx) + 0.1, 0.0))
		Fx.burst(area.global_position + Vector3(0, 0.9, 0), Color(0.6, 0.8, 0.9), 16, 3.5, 0.08, 0.6, 9.0)
		Sfx.play("hurt", -6.0, 0.7)
		p.take_damage(6, "water")
	area.set("on_fish", fish)
	area.body_entered.connect(fish)
