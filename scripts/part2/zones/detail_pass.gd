extends RefCounted
# Density pass for part 2 (2026-10-31): the little things that make the first part feel lived in - litter, planters, benches, bins, crates, mushrooms,
# milk cans, hens, signs - scattered with a seeded RNG over the whole of each zone, in 24 m chunks (one merged mesh each, like Life.chunk / Life.finish).
# Everything is decoration: no collider, no light, nothing inside the z = 0 travel lane (|z| < LANE_CLEAR), low in the foreground (z > 0) so it never hides
# the hero. Fields and forest follow the terrain (Nature.height); estate, industry and JZD are flat.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const CHUNK := 24.0
const LANE_CLEAR := 2.7
const IRON := Color("48575a")
const STONE := Color("8c9285")
const RUST := Color("94674e")
const PAPER := Color("dfcfaa")
const RED := Color("8a443c")
const LEAF := Color("62754c")
const WOOD := Color("7b6444")
const STRAW := Color("b59a52")
const LITTER := [Color("d8d2bd"), Color("6f8a58"), Color("a8483f"), Color("3f6f8f"), Color("c9a64a"), Color("7a7a72")]

static var _amp := 0.0      # terrain amplitude of the zone being dressed (0 = flat)
static var dawn := false    # part 3 (morning): mushroom caps do not glow
static var _feeders := 0    # part 2 forest (playtest 2026-11-09): at most three deer feeding racks, each in its own depth lane, and one wayside cross
static var _crosses := 0
# Landmarks behind the field lane (playtest C1: two shrines a few metres apart beside the signpost read as copy-paste):
# the last x each was put at; a closer roll becomes plain field markers instead.
static var _landmark_x := {}
const LANDMARK_GAP := {"shrine": 120.0, "scarecrow": 45.0, "beehives": 70.0, "estate_bike": 30.0, "estate_bench": 14.0, "estate_shrubs": 14.0, "forest_cross": 150.0}

static func _landmark_ok(kind: String, x: float) -> bool:
	# the fills run forward in x; an x behind the last one is a new build of the world (a reload), not a neighbour
	if _landmark_x.has(kind) and x > float(_landmark_x[kind]) and x - float(_landmark_x[kind]) < float(LANDMARK_GAP[kind]):
		return false
	_landmark_x[kind] = x
	return true
const FEEDER_Z := [-3.9, -5.4, -6.9]

static func set_amp(amp: float) -> void:      # part 3 (P3Details) reuses the fills over its own stretches
	_amp = amp

static func _y(x: float, z: float) -> float:
	return Nature.height(x, z, _amp) if _amp > 0.0 else 0.0

static func _run(k: Part2Kit, title: String, x0: float, x1: float, seed_base: int, fill: Callable) -> void:
	var i := 0
	var x := x0
	while x < x1:
		var d := Life.chunk(k, "%s%d" % [title, i])
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_base + i * 7919
		fill.call(d, rng, x, minf(x + CHUNK, x1))
		_lane(d, rng, x, minf(x + CHUNK, x1))
		Life.finish(d)
		x += CHUNK
		i += 1

# Flat scraps lying on the travel lane itself: paper, cans, leaves. No height, nothing to trip on or to hide behind.
static func _lane(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
	var x := xa + 0.5
	while x < xb:
		litter(d, rng, x, _rx(rng, -2.2, 2.0), 2, 1.2)
		x += _rx(rng, 2.0, 3.6)

static func _rx(rng: RandomNumberGenerator, a: float, b: float) -> float:
	return rng.randf_range(a, b)

static func _tilt(b: Node3D, rng: RandomNumberGenerator, yaw := 180.0) -> void:
	b.rotation_degrees.y = rng.randf_range(-yaw, yaw)

# ------------------------------------------------------------ small things
# A scrap of paper, a bottle, a can, a cigarette pack on the ground.
static func litter(d: Part2Kit, rng: RandomNumberGenerator, x: float, z: float, n := 4, spread := 1.6) -> void:
	for i in n:
		var p := Vector3(x + _rx(rng, -spread, spread), 0, z + _rx(rng, -0.7, 0.7))
		p.y = _y(p.x, p.z)
		var c: Color = LITTER[rng.randi() % LITTER.size()]
		match rng.randi() % 4:
			0:
				var s := d.box(p + Vector3(0, 0.02, 0), Vector3(_rx(rng, 0.12, 0.3), 0.012, _rx(rng, 0.1, 0.22)), c)
				_tilt(s, rng)
			1:
				var b := d.cyl(p + Vector3(0, 0.05, 0), 0.032, 0.2, Color("4e7a52") if i % 2 else Color("8a6a3a"))
				_tilt(b, rng)
			2:
				var t := d.cyl(p + Vector3(0, 0.05, 0), 0.04, 0.12, Color("b7b9b4"), false)
				t.rotation_degrees.z = rng.randf_range(0, 90)
			_:
				d.box(p + Vector3(0, 0.025, 0), Vector3(0.09, 0.05, 0.04), c).rotation_degrees.y = rng.randf_range(-90, 90)

static func puddle(d: Part2Kit, p: Vector3, r: float, color := Color("2c3a44")) -> void:
	var c := d.cyl(p + Vector3(0, 0.014, 0), r, 0.014, color, false)
	c.scale.z = 0.55

static func barrel(d: Part2Kit, p: Vector3, color := RUST, h := 0.9) -> void:
	d.cyl(p + Vector3(0, h * 0.5, 0), 0.3, h, color, false)
	for fy in [0.22, 0.7]:
		d.cyl(p + Vector3(0, h * fy, 0), 0.315, 0.05, color.darkened(0.3), false)
	d.cyl(p + Vector3(0, h + 0.01, 0), 0.26, 0.02, color.darkened(0.45), false)

static func bale(d: Part2Kit, p: Vector3, r := 0.62, color := STRAW) -> void:
	var b := d.cyl(p + Vector3(0, r, 0), r, 0.95, color, false)
	b.rotation_degrees.x = 90
	var face := d.cyl(p + Vector3(0, r, 0.49), r * 0.62, 0.02, color.darkened(0.12), false)
	face.rotation_degrees.x = 90
	d.cyl(p + Vector3(0, r, 0.505), r * 0.28, 0.02, color.lightened(0.1), false).rotation_degrees.x = 90

static func bench(d: Part2Kit, p: Vector3, wood := WOOD, yaw := 0.0) -> void:
	if d.prop("bench", p, 1.0, yaw, false, false) != null:      # assets/tripo/story/bench.glb
		return
	var g := Node3D.new()
	d.root.add_child(g)
	g.position = p
	g.rotation_degrees.y = yaw
	var k := Part2Kit.new(g)
	for dx in [-0.8, 0.8]:
		k.box(Vector3(dx, 0.22, 0), Vector3(0.1, 0.44, 0.5), IRON)
	for z in [-0.18, 0.0, 0.18]:
		k.box(Vector3(0, 0.46, z), Vector3(1.9, 0.05, 0.13), wood)
	for y in [0.68, 0.84]:
		k.box(Vector3(0, y, -0.26), Vector3(1.9, 0.1, 0.04), wood)

static func mushroom(d: Part2Kit, p: Vector3, s := 1.0, cap := Color("8a443c")) -> void:
	d.cyl(p + Vector3(0, 0.07 * s, 0), 0.03 * s, 0.14 * s, PAPER, false)
	var glow := _amp >= 1.0 and not dawn      # forest: the caps glow faintly, like everything else at night around here
	var c := d.cyl(p + Vector3(0, 0.16 * s, 0), 0.09 * s, 0.06 * s, cap, false, Color("6be7d1") if glow else Color.BLACK, 0.1 if glow else 0.0)
	(c.mesh as CylinderMesh).top_radius = 0.045 * s

static func milk_can(d: Part2Kit, p: Vector3, color := Color("a9aeab")) -> void:
	if d.prop("milk_churn", p, 1.0, fmod(p.x * 97.0, 360.0), false, false) != null:      # the Tripo churn; the cylinders are the fallback
		return
	d.cyl(p + Vector3(0, 0.27, 0), 0.17, 0.54, color, false)
	d.cyl(p + Vector3(0, 0.56, 0), 0.1, 0.08, color.darkened(0.15), false)
	d.cyl(p + Vector3(0, 0.62, 0), 0.13, 0.04, color.darkened(0.25), false)

static func hen(d: Part2Kit, p: Vector3, rng: RandomNumberGenerator, color := Color("b58a4a"), rooster := false) -> void:
	var yaw := 0.0 if rng.randf() < 0.5 else 180.0
	if d.prop("rooster" if rooster else "hen", p, 1.0, yaw, false, false) != null:
		return
	var g := Node3D.new()
	d.root.add_child(g)
	g.position = p
	g.rotation_degrees.y = yaw
	var k := Part2Kit.new(g)
	k.box(Vector3(0, 0.17, 0), Vector3(0.3, 0.2, 0.18), color)
	k.box(Vector3(0.17, 0.3, 0), Vector3(0.1, 0.17, 0.09), color)
	k.box(Vector3(0.23, 0.3, 0), Vector3(0.05, 0.03, 0.03), Color("d9a13a"))
	k.box(Vector3(0.17, 0.4, 0), Vector3(0.05, 0.05, 0.03), Color("b2342f"))
	k.box(Vector3(-0.17, 0.25, 0), Vector3(0.1, 0.13, 0.1), color.darkened(0.25)).rotation_degrees.z = 25
	for z in [-0.04, 0.04]:
		k.box(Vector3(0, 0.04, z), Vector3(0.02, 0.08, 0.02), Color("d9a13a"))

static func sign_post(d: Part2Kit, p: Vector3, text: String, w := 1.5, h := 0.55, board := Color("d1bd82"), ink := Color("343e32")) -> void:
	d.cyl(p + Vector3(0, 0.9, 0), 0.04, 1.8, IRON, false)
	d.box(p + Vector3(0, 1.55, 0.03), Vector3(w, h, 0.05), board)
	d.label(text, p + Vector3(0, 1.55, 0.07), 40, 0.0028, ink, board)

static func prop(d: Part2Kit, model: String, p: Vector3, s: float, yaw := 0.0) -> void:
	d.prop(model, p, s, yaw, false, false)

# ------------------------------------------------------------ estate
static func estate(k: Part2Kit) -> void:
	_amp = 0.0
	_run(k, "EstateDensity", 1010.0, 1168.0, 4110, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		var x := xa + 1.5
		while x < xb:
			var fg := 3.4 + _rx(rng, 0.0, 1.3)
			var roll := rng.randi() % 9
			if (roll == 0 and not _landmark_ok("estate_bench", x)) or (roll == 3 and not _landmark_ok("estate_shrubs", x)) or (roll == 4 and not _landmark_ok("estate_bike", x)):
				roll = 1      # C1: the same set twice in one view (a red bike with a bucket) read as copy-paste
			match roll:
				0:
					d.box(Vector3(x, 0.02, fg), Vector3(2.6, 0.05, 1.3), Color("a29d92"))      # a paved pad: the bench stood on the bare asphalt
					bench(d, Vector3(x, 0.04, fg), Color("a07a4a"))
					litter(d, rng, x + 1.5, fg + 0.3, 3)
				1:
					d.box(Vector3(x, 0.02, fg), Vector3(1.1, 0.05, 1.1), Color("a29d92"))
					prop(d, "trash_bin", Vector3(x, 0.04, fg), 0.9, _rx(rng, -20, 20))
					litter(d, rng, x, fg + 0.3, 4, 1.1)
				2:
					# planter with flowers and a clipped shrub
					d.box(Vector3(x, 0.2, fg), Vector3(2.0, 0.4, 0.8), STONE)
					d.box(Vector3(x, 0.41, fg), Vector3(1.8, 0.04, 0.6), Color("4d4a37"))
					for f in 7:
						d.cyl(Vector3(x - 0.8 + f * 0.27, 0.58, fg), 0.025, 0.3, LEAF, false)
						d.box(Vector3(x - 0.8 + f * 0.27, 0.76, fg), Vector3(0.14, 0.12, 0.14), [RED, PAPER, Color("d4a53c")][f % 3])
				3:
					# two shrubs in a kerbed bed (C1: they stood straight on the asphalt)
					d.box(Vector3(x + 0.4, 0.07, fg + 1.0), Vector3(2.1, 0.14, 1.2), STONE)
					d.box(Vector3(x + 0.4, 0.1, fg + 1.0), Vector3(1.85, 0.12, 0.95), Color("4d4a37"))
					prop(d, "bush_round", Vector3(x, 0.14, fg + 0.9), _rx(rng, 0.4, 0.55), _rx(rng, 0, 360))
					prop(d, "bush_round", Vector3(x + 0.8, 0.14, fg + 1.1), _rx(rng, 0.3, 0.45), _rx(rng, 0, 360))
				4:
					# bike chained to a post, a kid's bucket and spade
					prop(d, "junk_bike", Vector3(x, 0, fg), 0.9, _rx(rng, -25, 25))
					prop(d, "junk_bucket", Vector3(x + 1.4, 0, fg + 0.2), 0.8, _rx(rng, 0, 360))
				5:
					pass      # the colourful carpet rack read as a towel stand in the estate courtyard
				6:
					# puddle with a few leaves and cigarette ends
					puddle(d, Vector3(x, 0, fg), _rx(rng, 0.7, 1.3))
					litter(d, rng, x, fg, 5, 1.8)
				7:
					# sandbox with a plastic pail
					d.box(Vector3(x, 0.1, fg), Vector3(2.0, 0.2, 1.4), WOOD)
					d.box(Vector3(x, 0.17, fg), Vector3(1.8, 0.05, 1.2), Color("c7b27a"))
					d.cyl(Vector3(x + 0.5, 0.3, fg + 0.1), 0.1, 0.2, Color("3f6f8f"), false)
				_:
					litter(d, rng, x, fg, 8, 2.2)
			x += _rx(rng, 4.5, 8.0)
		# the rear row: wall clutter, mailboxes, gnomes, laundry
		x = xa + 3.0
		while x < xb:
			var bz := -3.0 - _rx(rng, 0.0, 1.5)
			var roll := rng.randi() % 6
			if absf(x - 1076.0) < 4.5:
				roll = 4      # the old man's carpet rack (Part2Cast._granny_gag): nothing in front of it (a washing line hid the alien)
			match roll:
				0:
					prop(d, "mailbox_post", Vector3(x, 0, bz), 1.0, 0.0)
				1:
					prop(d, "junk_gnome", Vector3(x, 0, bz), 0.9, _rx(rng, -30, 30))
				2:
					# washing line between two poles
					for dx in [-1.6, 1.6]:
						d.cyl(Vector3(x + dx, 1.3, bz), 0.04, 2.6, IRON, false)
					for s in 5:
						var c: Color = [PAPER, RED, Color("5f7ea6"), Color("c9a64a"), Color("8aa07a")][s]
						d.box(Vector3(x - 1.2 + s * 0.6, 2.0, bz), Vector3(0.4, 0.55, 0.03), c)
					d.cyl(Vector3(x, 2.3, bz), 0.012, 3.2, Color("cfcfc8"))
				3:
					prop(d, "crate", Vector3(x, 0, bz), 0.6, _rx(rng, 0, 360))
					prop(d, "crate_small", Vector3(x + 0.6, 0, bz + 0.2), 0.6, _rx(rng, 0, 360))
				4:
					pass # keep the original density branch; omit its decorative sign
				_:
					# a cat on a bin lid
					d.box(Vector3(x, 0.55, bz), Vector3(0.5, 0.06, 0.5), IRON)
					d.box(Vector3(x, 0.72, bz), Vector3(0.34, 0.26, 0.2), Color("c98a4a"))
					d.box(Vector3(x + 0.2, 0.86, bz), Vector3(0.14, 0.14, 0.14), Color("c98a4a"))
					d.box(Vector3(x - 0.26, 0.76, bz), Vector3(0.22, 0.05, 0.05), Color("a86a30")).rotation_degrees.z = 30
					d.cyl(Vector3(x, 0.27, bz), 0.22, 0.54, Color("5d6d70"), false)
			x += _rx(rng, 3.2, 6.0)
		# second back row: lawn, trees, hedges
		x = xa + 2.0
		while x < xb:
			var mz := -6.0 - _rx(rng, 0.0, 3.5)
			var kind := rng.randi() % 6
			if kind <= 1 and x > 1000.0 and x < 1170.0:      # no trunk or crown behind the people of the estate's gap scenes (the pensioners stood "in the middle of a tree")
				for sx in [1047.0, 1087.0, 1127.0]:
					if absf(x - sx) < 6.0:
						x = sx + 6.0
			match kind:
				0:
					prop(d, "oak2", Vector3(x, 0, mz), _rx(rng, 0.9, 1.25), _rx(rng, 0, 360))
				1:
					var tree_scale := _rx(rng, 0.9, 1.2)
					var tree_yaw := _rx(rng, 0, 360)
					# This courtyard tree is merged before the playground is built, so it cannot be pushed out later.
					if not (x > 1062.0 and x < 1066.0 and mz > -10.0 and mz < -7.0):
						prop(d, "fruit_tree", Vector3(x, 0, mz), tree_scale, tree_yaw)
				2:
					prop(d, "hedge", Vector3(x, 0, mz), 1.0, 0.0)
					prop(d, "flower_box", Vector3(x + 2.0, 0, mz + 0.8), 1.0, 0.0)
				3:
					bench(d, Vector3(x, 0, mz + 1.0), Color("a07a4a"), 0.0)
					prop(d, "bush_round", Vector3(x + 1.6, 0, mz + 0.4), 0.9, 0.0)
				4:
					prop(d, "flowerbed", Vector3(x, 0, mz + 0.6), 1.0, 0.0)
				_:
					prop(d, "bush_round", Vector3(x, 0, mz), _rx(rng, 0.9, 1.3), _rx(rng, 0, 360))
					prop(d, "bush_round", Vector3(x + 1.0, 0, mz - 0.5), _rx(rng, 0.7, 1.0), _rx(rng, 0, 360))
			x += _rx(rng, 4.0, 7.0))

# Kennel quota of a zone (the density passes pick kennels at random; Rich wants one in the factory and one at each end of the JZD). `slot` 0 = anywhere, 1 = JZD start, 2 = JZD end.
static var _kennels := {}
const JZD_START_END := 1800.0
const JZD_END_FROM := 1848.0

static func _kennel_ok(zone: String, x: float) -> bool:
	var slot := 0
	if zone == "jzd":
		if x < JZD_START_END:
			slot = 1
		elif x > JZD_END_FROM:
			slot = 2
		else:
			return false
	var key := "%s%d" % [zone, slot]
	if _kennels.get(key, false):
		return false
	_kennels[key] = true
	return true

# ------------------------------------------------------------ industry
static func industry(k: Part2Kit) -> void:
	_kennels.erase("industry0")
	_amp = 0.0
	_run(k, "IndustryDensity", 1168.0, 1348.0, 5220, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		var x := xa + 1.5
		while x < xb:
			var fg := 3.3 + _rx(rng, 0.0, 1.4)
			match rng.randi() % 9:
				0:
					for j in 3:
						barrel(d, Vector3(x + j * 0.7, 0, fg - (j % 2) * 0.3), [RUST, Color("3f6f8f"), Color("a8483f")][j])
				1:
					# pallet with sacks
					d.box(Vector3(x, 0.08, fg), Vector3(1.3, 0.16, 0.9), WOOD)
					for j in 4:
						d.box(Vector3(x - 0.45 + (j % 2) * 0.9, 0.3 + (j / 2) * 0.22, fg), Vector3(0.7, 0.22, 0.6), Color("c9b27a"))
				2:
					# yellow-black bollards joined by a chain
					for dx in [-1.0, 1.0]:
						d.cyl(Vector3(x + dx, 0.45, fg), 0.07, 0.9, Color("d4a53c"), false)
						d.cyl(Vector3(x + dx, 0.62, fg), 0.075, 0.14, Color("2b3841"), false)
					d.cyl(Vector3(x, 0.78, fg), 0.012, 2.0, IRON)
				3:
					puddle(d, Vector3(x, 0, fg), _rx(rng, 0.7, 1.4), Color("232c33"))
					puddle(d, Vector3(x + 0.4, 0.002, fg + 0.1), 0.4, Color("5a4a6a"))
				4:
					# bundle of steel pipes on sleepers
					for sx in [-1.2, 1.2]:
						d.box(Vector3(x + sx, 0.07, fg), Vector3(0.12, 0.14, 0.6), WOOD)
					for j in 6:
						d.cyl(Vector3(x, 0.2 + (j / 3) * 0.2, fg - 0.15 + (j % 3) * 0.17), 0.09, 3.0, Color("6f7a7e") if j % 2 else Color("8a7a66"))
				5:
					prop(d, "junk_barrow", Vector3(x, 0, fg), 0.9, _rx(rng, -20, 20))
					litter(d, rng, x + 1.2, fg, 3)
				6:
					prop(d, "junk_tire", Vector3(x, 0, fg), 0.9, _rx(rng, 0, 360))
					prop(d, "junk_planks", Vector3(x + 1.2, 0, fg + 0.2), 0.9, _rx(rng, -20, 20))
				7:
					# lunch-break bench with a thermos and a newspaper
					bench(d, Vector3(x, 0, fg), Color("4f6c73"))
					d.cyl(Vector3(x + 0.35, 0.58, fg), 0.05, 0.22, Color("b7b9b4"), false)
					d.box(Vector3(x - 0.3, 0.5, fg), Vector3(0.36, 0.015, 0.26), Color("e4e0d0"))
				_:
					litter(d, rng, x, fg, 6, 2.0)
			x += _rx(rng, 4.0, 7.5)
		x = xa + 2.5
		while x < xb:
			var bz := -3.0 - _rx(rng, 0.0, 1.2)
			match rng.randi() % 6:
				0:
					var discarded_sign_variant := rng.randi() % 4
					pass # consume the same random choice but omit the decorative sign
				1:
					# fire extinguisher cabinet
					d.box(Vector3(x, 0.9, bz), Vector3(0.5, 0.9, 0.22), RED)
					d.box(Vector3(x, 0.9, bz + 0.12), Vector3(0.36, 0.7, 0.02), Color("e4e0d0"))
				2:
					# dog kennel with a chain (Tripo model; the boxes are the fallback); playtest 2026-11-15: at most one in the whole factory
					if _kennel_ok("industry", x) and d.prop("doghouse", Vector3(x, 0, bz), 1.0, 0.0, false, false) == null:
						d.box(Vector3(x, 0.35, bz), Vector3(0.9, 0.7, 0.8), WOOD)
						d.box(Vector3(x, 0.78, bz), Vector3(1.05, 0.1, 0.95), RUST).rotation_degrees.z = 3
						d.box(Vector3(x, 0.28, bz + 0.41), Vector3(0.38, 0.46, 0.02), Color("1d1b1a"))
						d.cyl(Vector3(x + 0.8, 0.15, bz + 0.5), 0.14, 0.05, Color("b7b9b4"), false)
				3:
					prop(d, "crate", Vector3(x, 0, bz), 0.65, _rx(rng, 0, 360))
					prop(d, "crate", Vector3(x + 0.7, 0, bz), 0.65, _rx(rng, 0, 360))
					prop(d, "crate_small", Vector3(x + 0.3, 0.65, bz), 0.6, _rx(rng, 0, 360))
				4:
					# cable drum on its side
					var drum := d.cyl(Vector3(x, 0.55, bz), 0.55, 0.25, WOOD, false)
					drum.rotation_degrees.x = 90
					d.cyl(Vector3(x, 0.55, bz), 0.42, 0.3, Color("2b3841"), false).rotation_degrees.x = 90
				_:
					# overalls on a hook, a hard hat on a nail
					d.box(Vector3(x, 1.3, bz), Vector3(0.05, 0.05, 0.05), IRON)
					d.box(Vector3(x, 1.0, bz + 0.03), Vector3(0.5, 0.6, 0.04), Color("3f5f8f"))
					d.cyl(Vector3(x + 0.55, 1.4, bz + 0.03), 0.12, 0.08, Color("d4a53c"), false)
			x += _rx(rng, 3.5, 6.5))

# ------------------------------------------------------------ fields
static func fields(k: Part2Kit) -> void:
	round2_fields(k)
	_amp = 0.85
	_run(k, "FieldsDensity", 1350.0, 1546.0, 6330, fields_fill)

static func fields_fill(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
	var x := xa + 1.0
	while x < xb:
		var fg := 3.7 + _rx(rng, 0.0, 1.8)
		var y := _y(x, fg)
		match rng.randi() % 9:
			0:
				bale(d, Vector3(x, y, fg), _rx(rng, 0.5, 0.7))
			1:
				for j in 3:
					var s := _rx(rng, 0.2, 0.45)
					var rock := d.box(Vector3(x + j * 0.6, y + s * 0.4, fg + (j % 2) * 0.3), Vector3(s * 1.6, s * 0.8, s * 1.2), Color("7d7b72").darkened(_rx(rng, 0.0, 0.2)))
					rock.rotation_degrees.y = _rx(rng, 0, 90)
			2:
				# wildflowers: a little meadow patch
				for j in 12:
					var px := x + _rx(rng, -1.2, 1.2)
					var pz := fg + _rx(rng, -0.6, 0.6)
					var c: Color = [Color("e4d24a"), Color("f0efe8"), Color("c9507a"), Color("7a7acb")][rng.randi() % 4]
					d.cyl(Vector3(px, _y(px, pz) + 0.2, pz), 0.012, 0.4, LEAF, false)
					d.box(Vector3(px, _y(px, pz) + 0.42, pz), Vector3(0.07, 0.05, 0.07), c)
			3:
				# a run of fence posts with two wires (two lone posts read as a goal, so it is a proper stretch of fence)
				for dx in [-4.5, -3.0, -1.5, 0.0, 1.5, 3.0, 4.5]:
					d.cyl(Vector3(x + dx, _y(x + dx, fg) + 0.55, fg), 0.05, 1.1, Color("65563f"), false)
				for wy in [0.5, 0.85]:
					d.cyl(Vector3(x, _y(x, fg) + wy - 0.04, fg), 0.008, 9.0, Color("5a5f5c"))
			4:
				# wayside rut with a puddle
				puddle(d, Vector3(x, y, fg), _rx(rng, 0.8, 1.6), Color("46483a"))
				litter(d, rng, x, fg, 2, 1.5)
			5:
				# two crows on the ground (tools/make_crow.py; the boxes read as black cubes), one pecking
				for j in 2:
					var cx := x + j * 0.8
					var crow := d.prop("crow", Vector3(cx, _y(cx, fg), fg), _rx(rng, 0.95, 1.15), [20.0, 160.0, -40.0, 200.0][rng.randi() % 4], true, false)
					if crow and j == 1:
						crow.rotation_degrees.z = -28.0      # head down to the stubble
			6:
				# tall thistles and nettles along the verge
				for j in 6:
					var px := x + _rx(rng, -1.0, 1.0)
					var pz := fg + _rx(rng, -0.4, 0.5)
					d.cyl(Vector3(px, _y(px, pz) + 0.45, pz), 0.02, 0.9, Color("5c7a45"), false)
					d.box(Vector3(px, _y(px, pz) + 0.92, pz), Vector3(0.1, 0.1, 0.1), Color("8a5aa8"))
			7:
				# stacked wooden crates of apples by a beehive
				d.box(Vector3(x, y + 0.15, fg), Vector3(0.7, 0.3, 0.5), WOOD)
				d.box(Vector3(x + 0.1, y + 0.45, fg), Vector3(0.7, 0.3, 0.5), WOOD.lightened(0.1))
				for j in 4:
					d.cyl(Vector3(x - 0.2 + j * 0.15, y + 0.63, fg), 0.07, 0.1, Color("c9533f") if j % 2 else Color("d4c24a"), false)
			_:
				litter(d, rng, x, fg, 3, 1.6)
		x += _rx(rng, 4.0, 7.0)
	# behind the lane: field markers, scarecrow, wayside cross, hives, pipes
	x = xa + 4.0
	while x < xb:
		var bz := -3.6 - _rx(rng, 0.0, 2.8)
		var by := _y(x, bz)
		var roll := rng.randi() % 7
		if (roll == 1 and not _landmark_ok("scarecrow", x)) or (roll == 2 and not _landmark_ok("shrine", x)) or (roll == 3 and not _landmark_ok("beehives", x)):
			roll = 0
		match roll:
			0:
				d.cyl(Vector3(x, by + 0.5, bz), 0.06, 1.0, Color("e4e0d0"), false)
				d.cyl(Vector3(x, by + 0.85, bz), 0.065, 0.2, RED, false)
			1:
				# scarecrow (Tripo model; the boxes are the fallback)
				if d.prop("scarecrow", Vector3(x, by, bz), 1.0, -90.0, false, false) == null:
					d.cyl(Vector3(x, by + 0.9, bz), 0.04, 1.8, WOOD, false)
					d.cyl(Vector3(x, by + 1.35, bz), 0.035, 1.5, WOOD)
					d.box(Vector3(x, by + 1.2, bz + 0.03), Vector3(0.4, 0.6, 0.06), Color("5f7ea6"))
					d.box(Vector3(x, by + 1.72, bz), Vector3(0.2, 0.2, 0.2), Color("d9c38a"))
					d.cyl(Vector3(x, by + 1.85, bz), 0.17, 0.05, Color("3a3a32"), false)
					d.cyl(Vector3(x, by + 1.95, bz), 0.1, 0.18, Color("3a3a32"), false)
			2:
				# wayside shrine (boží muka) (Tripo model; the boxes are the fallback)
				if d.prop("shrine", Vector3(x, by, bz), 1.0, 0.0, false, false) == null:
					d.box(Vector3(x, by + 0.6, bz), Vector3(0.5, 1.2, 0.5), Color("a9a79e"))
					d.box(Vector3(x, by + 1.45, bz), Vector3(0.7, 0.55, 0.7), Color("a9a79e"))
					d.box(Vector3(x, by + 1.75, bz), Vector3(0.9, 0.12, 0.9), RUST)
					d.box(Vector3(x, by + 1.46, bz + 0.36), Vector3(0.3, 0.3, 0.02), Color("d4a53c"), Color("d4a53c"), 0.3)
			3:
				# beehives (Tripo model; the boxes are the fallback)
				if d.prop("beehives", Vector3(x + 0.75, by, bz), 1.0, 0.0, false, false) == null:
					for j in 3:
						d.box(Vector3(x + j * 0.75, by + 0.3, bz), Vector3(0.6, 0.45, 0.5), [Color("d9d4bf"), Color("a8c0cf"), Color("e4c46a")][j])
						d.box(Vector3(x + j * 0.75, by + 0.56, bz), Vector3(0.68, 0.08, 0.58), Color("6f7a7e"))
			4:
				bale(d, Vector3(x, by, bz), 0.7)
				bale(d, Vector3(x + 1.5, by, bz + 0.3), 0.65)
			5:
				# irrigation pipe sections
				for j in 3:
					d.cyl(Vector3(x, by + 0.14 + (j / 2) * 0.1, bz - 0.15 + (j % 2) * 0.28), 0.1, 3.0, Color("7a8a90"))
			_:
				prop(d, "fruit_tree", Vector3(x, by, bz - 1.0), _rx(rng, 0.9, 1.15), _rx(rng, 0, 360))
		x += _rx(rng, 4.0, 7.5)

# ------------------------------------------------------------ forest
static func forest(k: Part2Kit) -> void:
	round2_forest(k)
	round3_forest(k)
	_amp = 1.0
	_feeders = 0
	_crosses = 0
	_run(k, "ForestDensity", 1550.0, 1726.0, 7440, forest_fill)

static func forest_fill(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
	var x := xa + 0.8
	while x < xb:
		var fg := 3.6 + _rx(rng, 0.0, 1.8)
		var y := _y(x, fg)
		match rng.randi() % 8:
			0:
				# mushroom ring
				for j in 7:
					var a := j * TAU / 7.0
					var px := x + cos(a) * 0.5
					var pz := fg + sin(a) * 0.35
					mushroom(d, Vector3(px, _y(px, pz), pz), _rx(rng, 0.8, 1.6), [RED, Color("c9a64a"), Color("8a6a4a")][j % 3])
			1:
				# moss-covered boulder
				var s := _rx(rng, 0.4, 0.7)
				var b := d.box(Vector3(x, y + s * 0.4, fg), Vector3(s * 2.0, s * 0.9, s * 1.4), Color("5e6b57"))
				b.rotation_degrees.y = _rx(rng, 0, 90)
				d.box(Vector3(x, y + s * 0.88, fg), Vector3(s * 1.6, s * 0.1, s * 1.1), Color("4d6b3f")).rotation_degrees.y = b.rotation_degrees.y
			2:
				# fallen branches
				for j in 3:
					var br := d.cyl(Vector3(x + j * 0.5, y + 0.06, fg + j * 0.2), 0.04, _rx(rng, 0.8, 1.8), Color("5b4a38"))
					_tilt(br, rng)
			3:
				# fern clump
				for j in 9:
					var a := j * TAU / 9.0
					var f := d.box(Vector3(x + cos(a) * 0.25, y + 0.22, fg + sin(a) * 0.2), Vector3(0.7, 0.025, 0.12), Color("4a7a3f").darkened(_rx(rng, 0, 0.2)))
					f.rotation_degrees.y = -rad_to_deg(a)
					f.rotation_degrees.z = 18
			4:
				# firewood: a neat row with a tarp
				for j in 6:
					for l in 2 if j > 1 else 3:
						d.cyl(Vector3(x - 0.5 + j * 0.2, y + 0.1 + l * 0.2, fg), 0.09, 0.9, Color("8a6a44") if (j + l) % 2 else Color("6d5638"), false).rotation_degrees.x = 90
				d.box(Vector3(x, y + 0.5, fg), Vector3(1.4, 0.04, 1.0), Color("3f6f8f")).rotation_degrees.z = 4
			5:
				# stump with fresh cut ring
				d.cyl(Vector3(x, y + 0.2, fg), 0.28, 0.4, Color("51483d"), false)
				d.cyl(Vector3(x, y + 0.405, fg), 0.25, 0.012, Color("c9a870"), false)
			6:
				# fireflies: a few tiny glowing dots floating over the ferns
				for j in 4:
					var fx := x + _rx(rng, -1.0, 1.0)
					var fly_pos := Vector3(fx, y + _rx(rng, 0.5, 1.4), fg + _rx(rng, -0.5, 0.5))
					if "--no-fx-static-fireflies" not in OS.get_cmdline_user_args():
						d.box(fly_pos, Vector3(0.03, 0.03, 0.03), Color("e8f5a0"), Color("d5f070"), 2.0)
			_:
				litter(d, rng, x, fg, 2, 1.4)
		x += _rx(rng, 3.5, 6.0)
	x = xa + 3.0
	while x < xb:
		var bz := -3.6 - _rx(rng, 0.0, 2.8)
		var by := _y(x, bz)
		var pick := rng.randi() % 6
		if not dawn:
			if pick == 1 and _feeders >= FEEDER_Z.size():
				pick = 3
			elif pick == 5 and _crosses >= 1:
				pick = 3
		elif pick == 5 and not _landmark_ok("forest_cross", x):      # C1: the morning forest (part 3) had a wayside cross every ~35 m, like a graveyard
			pick = 3
		if pick == 0 or pick == 2:
			pick = 4      # no bare marker posts and bird-house poles in any forest: they read as stray pillars under the trees (the crowns are out of the frame)
		match pick:
			0:
				# trail marker: painted band on a tree
				d.cyl(Vector3(x, by + 1.2, bz), 0.15, 2.4, Color("4a4034"), false)
				d.box(Vector3(x, by + 1.5, bz + 0.15), Vector3(0.24, 0.12, 0.03), Color("c9a64a"), Color("c9a64a"), 0.2)
			1:
				# deer feeding rack with hay (the Tripo krmelec; the boxes are the fallback)
				if not dawn:
					bz = FEEDER_Z[_feeders]
					by = _y(x, bz)
					_feeders += 1
				if d.prop("feeding_rack", Vector3(x, by, bz), 1.0, 90.0, false, false) == null:
					for dx in [-0.9, 0.9]:
						d.cyl(Vector3(x + dx, by + 0.65, bz), 0.05, 1.3, WOOD, false)
					d.box(Vector3(x, by + 1.2, bz), Vector3(2.0, 0.1, 0.4), WOOD)
					d.box(Vector3(x, by + 0.95, bz), Vector3(1.7, 0.35, 0.3), STRAW)
			2:
				# birdhouse on a pole
				d.cyl(Vector3(x, by + 1.0, bz), 0.04, 2.0, WOOD, false)
				d.box(Vector3(x, by + 2.1, bz), Vector3(0.3, 0.3, 0.26), Color("8a6a44"))
				d.box(Vector3(x, by + 2.3, bz), Vector3(0.4, 0.05, 0.32), RUST).rotation_degrees.z = 8
				d.box(Vector3(x, by + 2.1, bz + 0.135), Vector3(0.08, 0.08, 0.01), Color("1d1b1a"))
			3:
				# anthill
				var m := d.cyl(Vector3(x, by + 0.3, bz), 0.45, 0.6, Color("6f5a3a"), false)
				(m.mesh as CylinderMesh).top_radius = 0.06
			4:
				for j in 5:
					mushroom(d, Vector3(x + _rx(rng, -0.5, 0.5), by, bz + _rx(rng, -0.3, 0.3)), _rx(rng, 1.0, 2.0), [RED, Color("c9a64a")][j % 2])
			_:
				# wooden wayside cross
				if not dawn:
					_crosses += 1
					bz = -3.6
					by = _y(x, bz)
				d.box(Vector3(x, by + 1.0, bz), Vector3(0.1, 2.0, 0.1), WOOD)
				d.box(Vector3(x, by + 1.5, bz), Vector3(0.7, 0.1, 0.1), WOOD)
				d.box(Vector3(x, by + 0.15, bz), Vector3(0.5, 0.3, 0.4), Color("7d7b72"))
		x += _rx(rng, 4.0, 7.5)

# ------------------------------------------------------------ JZD
static func jzd(k: Part2Kit) -> void:
	_kennels.erase("jzd1")
	_kennels.erase("jzd2")
	round2_jzd(k)
	_amp = 0.0
	_run(k, "JzdDensity", 1730.0, 1946.0, 8550, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		var x := xa + 1.2
		while x < xb:
			var fg := 3.4 + _rx(rng, 0.0, 1.6)
			match rng.randi() % 9:
				0:
					for j in 4:
						milk_can(d, Vector3(x + (j % 2) * 0.4, 0, fg + (j / 2) * 0.4))
				1:
					bale(d, Vector3(x, 0, fg), _rx(rng, 0.55, 0.7))
					litter(d, rng, x + 1.2, fg, 2, 0.8)
				2:
					# a hen family: three hens and a rooster scratching
					for j in 4:
						hen(d, Vector3(x + j * 0.45, 0, fg + (j % 2) * 0.25), rng, [Color("b58a4a"), Color("d8d2bd"), Color("8a4a3a"), Color("c98a4a")][j], j == 3)
				3:
					puddle(d, Vector3(x, 0, fg), _rx(rng, 0.9, 1.6), Color("3e3a32"))
					litter(d, rng, x, fg, 3, 1.4)
				4:
					# stacked tractor tyres
					for j in 3:
						var t := d.cyl(Vector3(x, 0.18 + j * 0.36, fg), 0.55, 0.34, Color("26282a"), false)
						(t.mesh as CylinderMesh).top_radius = 0.55
						d.cyl(Vector3(x, 0.18 + j * 0.36, fg), 0.26, 0.36, Color("3a3a38"), false)
				5:
					# wooden feeding trough with water
					d.box(Vector3(x, 0.3, fg), Vector3(2.0, 0.6, 0.55), WOOD)
					d.box(Vector3(x, 0.56, fg), Vector3(1.8, 0.04, 0.38), Color("3f5f6f"))
				6:
					prop(d, "junk_barrow", Vector3(x, 0, fg), 0.9, _rx(rng, -20, 20))
					d.cyl(Vector3(x + 1.4, 0.45, fg), 0.02, 0.9, WOOD, false)
					d.box(Vector3(x + 1.4, 0.04, fg), Vector3(0.3, 0.03, 0.04), IRON)
				7:
					barrel(d, Vector3(x, 0, fg), Color("3f6f8f"))
					barrel(d, Vector3(x + 0.75, 0, fg + 0.2), RUST)
				_:
					litter(d, rng, x, fg, 5, 2.0)
			x += _rx(rng, 4.0, 7.0)
		x = xa + 2.5
		while x < xb:
			var bz := -2.9 - _rx(rng, 0.0, 1.3)
			match rng.randi() % 6:
				0:
					var discarded_sign_variant := rng.randi() % 4
					pass # consume the same random choice but omit the decorative sign
				1:
					# pallet of feed sacks
					d.box(Vector3(x, 0.08, bz), Vector3(1.3, 0.16, 0.9), WOOD)
					for j in 4:
						d.box(Vector3(x - 0.45 + (j % 2) * 0.9, 0.3 + (j / 2) * 0.22, bz), Vector3(0.7, 0.22, 0.6), Color("c9b27a") if j != 2 else Color("a8483f"))
				2:
					# leaning tools: pitchfork, rake, shovel
					for j in 3:
						var t := d.cyl(Vector3(x + j * 0.2, 0.85, bz), 0.02, 1.7, WOOD, false)
						t.rotation_degrees.z = -8 - j * 3
						d.box(Vector3(x + j * 0.2 - 0.13 - j * 0.02, 1.62, bz), Vector3(0.22, 0.12, 0.02), IRON)
				3:
					bale(d, Vector3(x, 0, bz), 0.65)
					bale(d, Vector3(x + 1.4, 0, bz), 0.65)
					bale(d, Vector3(x + 0.7, 0.9, bz), 0.6)
				4:
					# dog kennel (Tripo model; the boxes are the fallback); playtest 2026-11-15: one at the start and one at the end of the JZD
					if _kennel_ok("jzd", x) and d.prop("doghouse", Vector3(x, 0, bz), 1.0, 0.0, false, false) == null:
						d.box(Vector3(x, 0.35, bz), Vector3(0.9, 0.7, 0.8), WOOD)
						d.box(Vector3(x, 0.78, bz), Vector3(1.05, 0.1, 0.95), RUST).rotation_degrees.z = 3
						d.box(Vector3(x, 0.28, bz + 0.41), Vector3(0.38, 0.46, 0.02), Color("1d1b1a"))
				_:
					# water pump with a bucket
					d.cyl(Vector3(x, 0.55, bz), 0.07, 1.1, IRON, false)
					d.box(Vector3(x + 0.18, 1.0, bz), Vector3(0.3, 0.06, 0.06), IRON)
					prop(d, "junk_bucket", Vector3(x + 0.5, 0, bz + 0.1), 0.8, 0.0)
			x += _rx(rng, 4.0, 7.5))

# ============================================================ round 2 (2026-11-01): bigger things in the mid-ground
# Round 1 was too fine to read at game scale in the dark zones. These are vignettes: a haystack with a wagon, a sunflower patch, a bus stop, a loading
# bay of churns, festoon lights, glowing moss. They sit 3.5-9 m behind the lane (z -3.5 .. -9) and stay clear of the evidence spots.

static func haystack(d: Part2Kit, p: Vector3, r := 1.5, h := 3.2, color := STRAW) -> void:
	var c := d.cyl(p + Vector3(0, h * 0.5, 0), r, h, color, false)
	(c.mesh as CylinderMesh).top_radius = r * 0.08
	d.cyl(p + Vector3(0, h * 0.18, 0), r * 1.04, 0.1, color.darkened(0.25), false)
	d.cyl(p + Vector3(0, h * 0.5, 0), r * 0.62, 0.08, color.darkened(0.25), false)
	d.cyl(p + Vector3(0, h + 0.35, 0), 0.03, 0.9, WOOD, false)

static func hay_wagon(d: Part2Kit, p: Vector3, loaded := true) -> void:
	d.box(p + Vector3(0, 0.75, 0), Vector3(3.6, 0.14, 1.6), WOOD.darkened(0.2))
	for dz in [-0.78, 0.78]:
		d.box(p + Vector3(0, 1.05, dz), Vector3(3.6, 0.45, 0.07), WOOD)
	for dx in [-1.1, 1.1]:
		for dz in [-0.9, 0.9]:
			var w := d.cyl(p + Vector3(dx, 0.5, dz), 0.5, 0.14, Color("3a3a38"), false)
			w.rotation_degrees.x = 90
			d.cyl(p + Vector3(dx, 0.5, dz + (0.08 if dz > 0 else -0.08)), 0.14, 0.04, RUST, false).rotation_degrees.x = 90
	d.box(p + Vector3(2.3, 0.45, 0), Vector3(1.6, 0.08, 0.08), WOOD.darkened(0.3))      # drawbar
	if loaded:
		var load_box := d.box(p + Vector3(0, 1.55, 0), Vector3(3.2, 1.1, 1.4), STRAW)
		load_box.rotation_degrees.z = 1.5
		d.box(p + Vector3(0, 2.2, 0), Vector3(2.4, 0.4, 1.0), STRAW.lightened(0.08))

static func sunflowers(d: Part2Kit, rng: RandomNumberGenerator, x: float, z: float, n := 18) -> void:
	for i in n:
		var px := x + _rx(rng, -2.2, 2.2)
		var pz := z + _rx(rng, -1.2, 1.2)
		var h := _rx(rng, 1.5, 2.3)
		var y := _y(px, pz)
		d.cyl(Vector3(px, y + h * 0.5, pz), 0.03, h, Color("4f7a3a"), false)
		d.cyl(Vector3(px, y + h * 0.6, pz), 0.002, 0.01, Color("4f7a3a"), false)
		var head := d.cyl(Vector3(px, y + h, pz + 0.08), 0.2, 0.05, Color("e8b830"), false)
		head.rotation_degrees.x = 80
		var core := d.cyl(Vector3(px, y + h, pz + 0.1), 0.1, 0.06, Color("4a3520"), false)
		core.rotation_degrees.x = 80
		d.box(Vector3(px + 0.1, y + h * 0.55, pz), Vector3(0.22, 0.02, 0.1), Color("5a8a42")).rotation_degrees.z = 20

static func bus_stop(d: Part2Kit, x: float, z: float, text := "ČSAD\nZASTÁVKA POLE") -> void:
	for dx in [-1.3, 1.3]:
		d.cyl(Vector3(x + dx, 1.2, z), 0.05, 2.4, IRON, false)
	d.box(Vector3(x, 2.45, z), Vector3(3.2, 0.12, 1.4), Color("5d6d70"))
	d.box(Vector3(x, 1.4, z - 0.6), Vector3(3.0, 1.9, 0.06), Color("8aa3a8"))
	d.box(Vector3(x, 0.5, z - 0.25), Vector3(2.4, 0.06, 0.4), WOOD)
	d.cyl(Vector3(x + 1.9, 1.3, z + 0.3), 0.04, 2.6, IRON, false)
	d.cyl(Vector3(x + 1.9, 2.6, z + 0.3), 0.3, 0.04, Color("2f5f9a"), false).rotation_degrees.x = 90
	d.label(text, Vector3(x, 2.0, z - 0.55), 36, 0.0035, Color("2b3841"), Color("c9d6d0"))

static func festoon(d: Part2Kit, a: Vector3, b: Vector3, n: int, rng: RandomNumberGenerator, color := Color("ffd9a0")) -> void:
	# A sagging wire with warm bulbs (emissive only, no light node).
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		p.y -= sin(t * PI) * 0.55
		d.box(p, Vector3(0.05, 0.05, 0.05), Color("2b3841"))
		if i < n:
			d.box(p + Vector3(0.0, -0.08, 0.0), Vector3(0.09, 0.11, 0.09), color if rng.randf() > 0.12 else color.darkened(0.6), color, 0.9)

static func glow_moss(d: Part2Kit, rng: RandomNumberGenerator, p: Vector3, n := 6) -> void:
	for i in n:
		var q := p + Vector3(_rx(rng, -0.6, 0.6), 0, _rx(rng, -0.3, 0.3))
		d.box(Vector3(q.x, _y(q.x, q.z) + 0.03, q.z), Vector3(_rx(rng, 0.12, 0.3), 0.02, _rx(rng, 0.1, 0.22)), Color("3f9a86"), Color("5fd9c0"), 0.3).rotation_degrees.y = _rx(rng, 0, 90)

static func churn_bay(d: Part2Kit, x: float, z: float, rng: RandomNumberGenerator) -> void:
	# loading platform with a row of crates of churns and a chalk tally board
	d.box(Vector3(x, 0.4, z), Vector3(4.2, 0.8, 1.6), Color("8c8f86"))
	d.box(Vector3(x, 0.82, z), Vector3(4.3, 0.06, 1.7), WOOD)
	for i in 8:
		milk_can(d, Vector3(x - 1.8 + i * 0.5, 0.85, z + (0.2 if i % 2 else -0.2)))
	d.box(Vector3(x + 2.6, 1.2, z), Vector3(0.9, 0.7, 0.06), Color("2b3841"))

static func round2_fields(k: Part2Kit) -> void:
	_amp = 0.85
	_run(k, "FieldsMid", 1352.0, 1544.0, 6930, fields_mid_fill)

static func fields_mid_fill(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
	var cx := xa + _rx(rng, 4.0, 16.0)
	var bz := -4.4 - _rx(rng, 0.0, 2.0)
	var by := _y(cx, bz)
	match int(floor(xa / CHUNK)) % 5:
		0:
			haystack(d, Vector3(cx, by, bz - 1.0), 1.5, 3.4)
			haystack(d, Vector3(cx + 3.4, _y(cx + 3.4, bz - 1.4), bz - 1.4), 1.1, 2.5)
			hay_wagon(d, Vector3(cx - 4.5, _y(cx - 4.5, bz), bz))
		1:
			sunflowers(d, rng, cx, bz - 0.5)
			sunflowers(d, rng, cx + 5.5, bz - 1.2, 12)
		2:
			bus_stop(d, cx, bz)
			churn_bay(d, cx + 8.0, bz - 0.6, rng)
		3:
			for i in 4:
				var tx := cx + i * 3.6
				prop(d, "fruit_tree", Vector3(tx, _y(tx, bz), bz), _rx(rng, 1.3, 1.7), _rx(rng, 0, 360))
				d.cyl(Vector3(tx, _y(tx, bz) + 0.5, bz + 0.5), 0.04, 1.0, Color("e4e0d0"), false)      # whitewashed trunk marker
			for i in 5:
				bale(d, Vector3(cx + 14.0 + i * 1.3, _y(cx + 14.0, bz), bz - 0.4 - (i % 2) * 0.6), 0.62)
		_:
			# a field fence with crows on it, and a crooked tractor tyre swing tree
			for i in 6:
				var fx := cx + i * 2.2
				d.cyl(Vector3(fx, _y(fx, bz) + 0.55, bz), 0.05, 1.1, Color("65563f"), false)
				if i < 5:
					d.box(Vector3(fx + 1.1, _y(fx, bz) + 0.75, bz), Vector3(2.2, 0.08, 0.04), Color("8a7a58"))
					d.box(Vector3(fx + 1.1, _y(fx, bz) + 0.45, bz), Vector3(2.2, 0.08, 0.04), Color("8a7a58"))
				if rng.randf() < 0.6:
					d.prop("crow", Vector3(fx, _y(fx, bz) + 1.1, bz), 1.0, 160.0 if rng.randf() < 0.5 else 20.0, true, false)      # a crow on the post top

static func round2_forest(k: Part2Kit) -> void:
	_amp = 1.0
	_run(k, "ForestMid", 1552.0, 1724.0, 7940, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		# luminous moss on logs and ground, more fireflies, stronger mushroom clusters, reflective trail markers
		for i in 4:
			glow_moss(d, rng, Vector3(xa + _rx(rng, 1.0, 23.0), 0, 3.6 + _rx(rng, 0.0, 2.2)), 7)
		for i in 5:
			glow_moss(d, rng, Vector3(xa + _rx(rng, 1.0, 23.0), 0, -3.4 - _rx(rng, 0.0, 2.8)), 6)
		for i in 6:
			var fx := xa + _rx(rng, 0.0, 24.0)
			var fz := _rx(rng, -6.0, 5.0)
			var fly_pos := Vector3(fx, _y(fx, fz) + _rx(rng, 0.4, 2.6), fz)
			if "--no-fx-static-fireflies" not in OS.get_cmdline_user_args():
				d.box(fly_pos, Vector3(0.035, 0.035, 0.035), Color("e8f5a0"), Color("d5f070"), 2.2)
		for i in 1:      # playtest 2026-11-09: fewer luminous mushrooms (one small cluster per chunk)
			var mx := xa + _rx(rng, 2.0, 22.0)
			var mz := -3.5 - _rx(rng, 0.0, 2.5)
			for j in 5:
				mushroom(d, Vector3(mx + _rx(rng, -0.6, 0.6), _y(mx, mz), mz + _rx(rng, -0.3, 0.3)), _rx(rng, 1.8, 3.4), [Color("c85a4a"), Color("d9a64a"), Color("e4e0d0")][j % 3])
		# a big fallen trunk with a root plate, and a stacked log pile
		var tx := xa + _rx(rng, 4.0, 18.0)
		var tz := -3.8 - _rx(rng, 0.0, 1.5)
		var pitch := rad_to_deg(atan2(_y(tx + 2.5, tz) - _y(tx - 2.5, tz), 5.0))      # lies along the slope (it stood upright before: z = ±6° replaced the lying 90°)
		_rx(rng, -6, 6)      # keeps the random sequence of the rest of the chunk
		var trunk := d.cyl(Vector3(tx, (_y(tx - 2.5, tz) + _y(tx + 2.5, tz)) * 0.5 + 0.45, tz), 0.5, 5.0, Color("5b4a38"))
		trunk.rotation_degrees.z = 90.0 + pitch
		d.cyl(Vector3(tx - 2.5 * cos(deg_to_rad(pitch)), _y(tx - 2.5, tz) + 0.45, tz), 0.48, 0.03, Color("c9a870")).rotation_degrees.z = 90.0 + pitch
		d.box(Vector3(tx + 2.6, _y(tx, tz) + 0.9, tz), Vector3(0.12, 1.4, 1.5), Color("4a3e30")).rotation_degrees.z = 12
		glow_moss(d, rng, Vector3(tx, 0, tz + 0.5), 5))

static func round2_jzd(k: Part2Kit) -> void:
	_amp = 0.0
	_run(k, "JzdMid", 1732.0, 1944.0, 8910, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		var cx := xa + _rx(rng, 4.0, 14.0)
		var bz := -3.6 - _rx(rng, 0.0, 1.5)
		# festoon lights between two posts, every chunk
		for dx in [0.0, 14.0]:
			d.cyl(Vector3(cx + dx, 2.1, bz - 0.8), 0.07, 4.2, WOOD, false)
		festoon(d, Vector3(cx, 4.0, bz - 0.8), Vector3(cx + 14.0, 4.0, bz - 0.8), 14, rng)
		match int(floor(xa / CHUNK)) % 4:
			0:
				haystack(d, Vector3(cx + 3.0, 0, bz - 2.5), 1.6, 3.5)
				hay_wagon(d, Vector3(cx + 8.0, 0, bz - 0.4))
			1:
				# The entrance tractor is built after this chunk has already been merged.
				churn_bay(d, cx + 4.0, bz - (6.6 if xa == 1756.0 else 0.6), rng)
				for i in 3:
					barrel(d, Vector3(cx + 9.5 + i * 0.7, 0, bz + (i % 2) * 0.3), [RUST, Color("3f6f8f"), RED][i])
			2:
				# tractor tyres by the shed, a rusty plough, a stack of fence posts
				for i in 4:
					var t := d.cyl(Vector3(cx + 2.0 + (i % 2) * 1.2, 0.2 + (i / 2) * 0.38, bz - 0.2), 0.58, 0.36, Color("26282a"), false)
					d.cyl(t.position, 0.27, 0.38, Color("3a3a38"), false)
				for i in 8:
					d.cyl(Vector3(cx + 8.0, 0.1 + (i / 4) * 0.2, bz - 0.2 + (i % 4) * 0.2), 0.08, 2.2, WOOD)
			_:
				# propaganda banner on poles and a noticeboard with the milk yield
				for dx in [-2.4, 2.4]:
					d.cyl(Vector3(cx + 4.0 + dx, 1.8, bz - 0.4), 0.06, 3.6, IRON, false)
				d.box(Vector3(cx + 4.0, 3.0, bz - 0.4), Vector3(5.0, 1.0, 0.06), RED)
		# hens and dog near the farmhouse side
		for i in 3:
			hen(d, Vector3(cx + 11.0 + i * 0.5, 0, 3.5 + (i % 2) * 0.3), rng, [Color("b58a4a"), Color("d8d2bd"), Color("8a4a3a")][i]))

# ============================================================ round 3 (2026-11-01): the forest after the concept picture
# The concept shows what the forest still lacked: wet reflective track with puddles, mist standing between the trunks, pale birches among the spruces,
# bigger lighter ferns and mossy boulders in front, a hanging lantern and a trail map in the shelter. (The ground bumps, shadows and ruts are other work.)

static func fern(d: Part2Kit, rng: RandomNumberGenerator, p: Vector3, s := 1.0, green := Color("7fae6e")) -> void:
	var n := 9
	for i in n:
		var a := float(i) / n * TAU + _rx(rng, -0.2, 0.2)
		var length := 0.95 * s * _rx(rng, 0.8, 1.2)
		var pitch := _rx(rng, 28.0, 55.0)
		var at := p + Vector3(cos(a) * length * 0.38, 0.1 * s + sin(deg_to_rad(pitch)) * length * 0.32, sin(a) * length * 0.38 * 0.6)
		var f := d.box(at, Vector3(length, 0.02, 0.22 * s), green.darkened(_rx(rng, 0.0, 0.25)))
		f.rotation_degrees = Vector3(0.0, -rad_to_deg(a), pitch)

static func wet_puddle(d: Part2Kit, p: Vector3, rx: float, rz: float) -> void:
	var c := d.cyl(p + Vector3(0, 0.06, 0), 1.0, 0.012, Color("22313c"), false, Color("3d5a70"), 0.12, true)
	c.scale = Vector3(rx, 1.0, rz)

static func fog_sheet(k: Part2Kit, p: Vector3, size: Vector2, tint: Color) -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([tint, Color(tint, tint.a * 0.5), Color(tint, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = texture
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	mi.visibility_range_end_margin = 10.0
	k.root.add_child(mi)

static func birch(d: Part2Kit, rng: RandomNumberGenerator, x: float, z: float) -> void:
	var y := _y(x, z)
	var r := _rx(rng, 0.11, 0.17)
	d.cyl(Vector3(x, y + 5.0, z), r, 10.0, Color("b9b6a6"), false)
	for j in 7:
		var by := _rx(rng, 0.4, 8.5)
		d.box(Vector3(x + _rx(rng, -0.04, 0.04), y + by, z + r * 0.8), Vector3(r * 1.9, _rx(rng, 0.05, 0.14), 0.05), Color("2f2d28"))

# A rounded stone: a coarse sphere (9 sides, 6 rings: faceted like the low-poly scenery; 4 rings read as a prism from the front) squashed to `size`, merged with the chunk.
static var _boulder_mesh: SphereMesh
static func boulder(d: Part2Kit, pos: Vector3, size: Vector3, yaw: float, col: Color) -> MeshInstance3D:
	if _boulder_mesh == null:
		_boulder_mesh = SphereMesh.new()
		_boulder_mesh.radius = 0.5
		_boulder_mesh.height = 1.0
		_boulder_mesh.radial_segments = 9
		_boulder_mesh.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = _boulder_mesh
	mi.material_override = Art.visual.material(col, 0.95, 0.0, 4 if col.g > col.r * 1.2 else 0)
	mi.set_surface_override_material(0, mi.material_override)
	mi.position = pos
	mi.rotation.y = yaw
	mi.scale = size
	d.root.add_child(mi)
	return mi

static func round3_forest(k: Part2Kit) -> void:
	_amp = 1.0
	_run(k, "ForestWet", 1552.0, 1724.0, 9770, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		# wet track: long reflective puddles in the ruts and between them, a few darker wet patches
		var x := xa + _rx(rng, 0.5, 4.0)
		while x < xb:
			var pz: float = [-1.85, 0.8, -0.5][rng.randi() % 3] + _rx(rng, -0.2, 0.2)
			wet_puddle(d, Vector3(x, _y(x, pz) - 0.04, pz), _rx(rng, 0.9, 2.6), _rx(rng, 0.18, 0.4))      # the track is bumpy: the puddle lies on it
			x += _rx(rng, 3.0, 7.0)
		# big lighter ferns in front (no birches: a 10 m pale trunk with its crown out of the frame reads as a pole)
		for i in 4:
			var fx := xa + _rx(rng, 1.0, 23.0)
			fern(d, rng, Vector3(fx, _y(fx, 3.8), 3.8 + _rx(rng, 0.0, 2.0)), _rx(rng, 1.1, 1.8))
		for i in 2:
			var fx := xa + _rx(rng, 1.0, 23.0)
			fern(d, rng, Vector3(fx, _y(fx, -3.5), -3.5 - _rx(rng, 0.0, 1.5)), _rx(rng, 0.9, 1.4))
		# big mossy boulders with a pale rim of moonlight
		var bx := xa + _rx(rng, 3.0, 20.0)
		var bs := _rx(rng, 0.7, 1.2)
		var bz := 4.6 + _rx(rng, 0.0, 1.5)
		# 2026-11-30: were three boxes (a dark crate with a green lid at the start of the JZD): now faceted lumps with a mossy cap
		var gy := _y(bx, bz)
		var yaw := _rx(rng, 0, PI)
		var lump := boulder(d, Vector3(bx, gy + bs * 0.18, bz), Vector3(bs * 2.0, bs * 1.0, bs * 1.4), yaw, Color("5a675e"))      # half sunk in the soil
		lump.rotation.z = _rx(rng, -0.15, 0.15)
		boulder(d, Vector3(bx + bs * 0.95, gy + bs * 0.08, bz + bs * 0.5), Vector3(bs * 0.95, bs * 0.7, bs * 0.85), yaw + 0.8, Color("4d5a52"))
		boulder(d, Vector3(bx - bs * 0.15, gy + bs * 0.6, bz - bs * 0.05), Vector3(bs * 1.5, bs * 0.3, bs * 1.05), yaw, Color("5f8a5a"))
		pass)
	# mist standing between the trunks (transparent sheets, not merged)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	var x := 1558.0
	while x < 1722.0:
		fog_sheet(k, Vector3(x, 1.3 + rng.randf_range(-0.2, 0.5), -5.0 - rng.randf_range(0.0, 4.0)), Vector2(rng.randf_range(12.0, 18.0), rng.randf_range(2.6, 4.0)), Color(0.46, 0.58, 0.64, 0.17))
		x += rng.randf_range(10.0, 15.0)
	# the shelter: a hanging lantern with a warm pool, a trail map on the back wall, a hat on a nail
	var d := Life.chunk(k, "ForestShelterExtras")
	var sx := 1708.0
	d.cyl(Vector3(sx + 0.5, 2.95, -4.8), 0.012, 0.35, IRON, false)
	d.box(Vector3(sx + 0.5, 2.62, -4.8), Vector3(0.22, 0.3, 0.22), Color("ffd9a0"), Color("ffcf8a"), 1.4)
	d.box(Vector3(sx + 0.5, 2.82, -4.8), Vector3(0.28, 0.05, 0.28), IRON)
	d.box(Vector3(sx - 1.3, 1.55, -6.36), Vector3(1.5, 1.05, 0.04), Color("d6cfb5"))
	d.box(Vector3(sx - 1.3, 1.55, -6.33), Vector3(1.38, 0.93, 0.02), Color("a9b894"))
	d.box(Vector3(sx - 1.55, 1.5, -6.31), Vector3(0.5, 0.35, 0.02), Color("5f7a52"))
	d.box(Vector3(sx - 1.0, 1.7, -6.31), Vector3(0.6, 0.04, 0.02), Color("4f86a8")).rotation_degrees.z = 25
	for i in 4:
		d.box(Vector3(sx - 1.7 + i * 0.35, 1.3 + (i % 2) * 0.2, -6.3), Vector3(0.06, 0.06, 0.02), RED)
	d.label("REVÍR 7 / POZOR NA VLKY", Vector3(sx - 1.3, 2.18, -6.3), 36, 0.003, Color("3a3226"), Color("d6cfb5"))
	d.cyl(Vector3(sx + 1.4, 1.9, -6.34), 0.2, 0.06, Color("5a4a35"), false)
	Life.finish(d)
	k.ground_haze(Vector3(sx + 0.5, 0.09, -4.4), Vector2(7.5, 4.0), Color(1.0, 0.78, 0.5, 0.16))
