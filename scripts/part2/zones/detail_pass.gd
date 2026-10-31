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
	var glow := _amp >= 1.0      # forest: the caps glow faintly, like everything else at night around here
	var c := d.cyl(p + Vector3(0, 0.16 * s, 0), 0.09 * s, 0.06 * s, cap, false, Color("6be7d1") if glow else Color.BLACK, 0.35 if glow else 0.0)
	(c.mesh as CylinderMesh).top_radius = 0.045 * s

static func milk_can(d: Part2Kit, p: Vector3, color := Color("a9aeab")) -> void:
	d.cyl(p + Vector3(0, 0.27, 0), 0.17, 0.54, color, false)
	d.cyl(p + Vector3(0, 0.56, 0), 0.1, 0.08, color.darkened(0.15), false)
	d.cyl(p + Vector3(0, 0.62, 0), 0.13, 0.04, color.darkened(0.25), false)

static func hen(d: Part2Kit, p: Vector3, rng: RandomNumberGenerator, color := Color("b58a4a")) -> void:
	var g := Node3D.new()
	d.root.add_child(g)
	g.position = p
	g.rotation_degrees.y = 0.0 if rng.randf() < 0.5 else 180.0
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
			match rng.randi() % 9:
				0:
					bench(d, Vector3(x, 0, fg), Color("a07a4a"))
					litter(d, rng, x + 1.5, fg + 0.3, 3)
				1:
					prop(d, "trash_bin", Vector3(x, 0, fg), 0.9, _rx(rng, -20, 20))
					litter(d, rng, x, fg + 0.3, 4, 1.1)
				2:
					# planter with flowers and a clipped shrub
					d.box(Vector3(x, 0.2, fg), Vector3(2.0, 0.4, 0.8), STONE)
					d.box(Vector3(x, 0.41, fg), Vector3(1.8, 0.04, 0.6), Color("4d4a37"))
					for f in 7:
						d.cyl(Vector3(x - 0.8 + f * 0.27, 0.58, fg), 0.025, 0.3, LEAF, false)
						d.box(Vector3(x - 0.8 + f * 0.27, 0.76, fg), Vector3(0.14, 0.12, 0.14), [RED, PAPER, Color("d4a53c")][f % 3])
				3:
					prop(d, "bush_round", Vector3(x, 0, fg + 0.9), _rx(rng, 0.4, 0.55), _rx(rng, 0, 360))
					prop(d, "bush_round", Vector3(x + 0.8, 0, fg + 1.1), _rx(rng, 0.3, 0.45), _rx(rng, 0, 360))
				4:
					# bike chained to a post, a kid's bucket and spade
					prop(d, "junk_bike", Vector3(x, 0, fg), 0.9, _rx(rng, -25, 25))
					prop(d, "junk_bucket", Vector3(x + 1.4, 0, fg + 0.2), 0.8, _rx(rng, 0, 360))
				5:
					# carpet-beating frame (trepák) and a rolled carpet
					for dx in [-1.2, 1.2]:
						d.cyl(Vector3(x + dx, 1.2, fg - 0.2), 0.05, 2.4, IRON, false)
					d.cyl(Vector3(x, 2.35, fg - 0.2), 0.04, 2.4, IRON)
					d.box(Vector3(x, 1.55, fg - 0.2), Vector3(1.5, 1.5, 0.05), Color("8c4a44"))
					d.box(Vector3(x, 1.55, fg - 0.17), Vector3(1.2, 1.2, 0.03), Color("c9a64a"))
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
			match rng.randi() % 6:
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
					sign_post(d, Vector3(x, 0, bz), "PSÍ VÝKALY\nSEBERTE", 1.4, 0.5, Color("e4e0d0"), Color("a8483f"))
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
			match rng.randi() % 6:
				0:
					prop(d, "oak2", Vector3(x, 0, mz), _rx(rng, 0.9, 1.25), _rx(rng, 0, 360))
				1:
					prop(d, "fruit_tree", Vector3(x, 0, mz), _rx(rng, 0.9, 1.2), _rx(rng, 0, 360))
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

# ------------------------------------------------------------ industry
static func industry(k: Part2Kit) -> void:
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
					sign_post(d, Vector3(x, 0, bz), ["BOZP:\nPŘILBA NEBO LEBKA", "PRACOVNÍ KÁZEŇ\nJE ZÁKLAD", "PLÁN SE PLNÍ\nSAMOVOLNĚ", "ZÁKAZ KOUŘENÍ\nKOUŘTE VENKU"][rng.randi() % 4], 1.7, 0.6, Color("e4e0d0"), RED)
				1:
					# fire extinguisher cabinet
					d.box(Vector3(x, 0.9, bz), Vector3(0.5, 0.9, 0.22), RED)
					d.box(Vector3(x, 0.9, bz + 0.12), Vector3(0.36, 0.7, 0.02), Color("e4e0d0"))
				2:
					# dog kennel with a chain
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
	_amp = 0.85
	_run(k, "FieldsDensity", 1350.0, 1546.0, 6330, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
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
					# two fence posts and a sagging wire
					for dx in [-1.4, 1.4]:
						d.cyl(Vector3(x + dx, _y(x + dx, fg) + 0.55, fg), 0.05, 1.1, Color("65563f"), false)
					for wy in [0.5, 0.85]:
						d.cyl(Vector3(x, _y(x, fg) + wy - 0.04, fg), 0.008, 2.8, Color("5a5f5c"))
				4:
					# wayside rut with a puddle
					puddle(d, Vector3(x, y, fg), _rx(rng, 0.8, 1.6), Color("46483a"))
					litter(d, rng, x, fg, 2, 1.5)
				5:
					# a crow on the ground and another on a stone
					for j in 2:
						var cx := x + j * 0.8
						d.box(Vector3(cx, _y(cx, fg) + 0.14, fg), Vector3(0.28, 0.16, 0.14), Color("1b1d20"))
						d.box(Vector3(cx + 0.15, _y(cx, fg) + 0.24, fg), Vector3(0.1, 0.1, 0.09), Color("1b1d20"))
						d.box(Vector3(cx + 0.21, _y(cx, fg) + 0.24, fg), Vector3(0.05, 0.025, 0.03), Color("b9a14a"))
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
			match rng.randi() % 7:
				0:
					d.cyl(Vector3(x, by + 0.5, bz), 0.06, 1.0, Color("e4e0d0"), false)
					d.cyl(Vector3(x, by + 0.85, bz), 0.065, 0.2, RED, false)
				1:
					# scarecrow
					d.cyl(Vector3(x, by + 0.9, bz), 0.04, 1.8, WOOD, false)
					d.cyl(Vector3(x, by + 1.35, bz), 0.035, 1.5, WOOD)
					d.box(Vector3(x, by + 1.2, bz + 0.03), Vector3(0.4, 0.6, 0.06), Color("5f7ea6"))
					d.box(Vector3(x, by + 1.72, bz), Vector3(0.2, 0.2, 0.2), Color("d9c38a"))
					d.cyl(Vector3(x, by + 1.85, bz), 0.17, 0.05, Color("3a3a32"), false)
					d.cyl(Vector3(x, by + 1.95, bz), 0.1, 0.18, Color("3a3a32"), false)
				2:
					# wayside shrine (boží muka)
					d.box(Vector3(x, by + 0.6, bz), Vector3(0.5, 1.2, 0.5), Color("a9a79e"))
					d.box(Vector3(x, by + 1.45, bz), Vector3(0.7, 0.55, 0.7), Color("a9a79e"))
					d.box(Vector3(x, by + 1.75, bz), Vector3(0.9, 0.12, 0.9), RUST)
					d.box(Vector3(x, by + 1.46, bz + 0.36), Vector3(0.3, 0.3, 0.02), Color("d4a53c"), Color("d4a53c"), 0.3)
				3:
					# beehives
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
			x += _rx(rng, 4.0, 7.5))

# ------------------------------------------------------------ forest
static func forest(k: Part2Kit) -> void:
	_amp = 1.0
	_run(k, "ForestDensity", 1550.0, 1726.0, 7440, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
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
						d.box(Vector3(fx, y + _rx(rng, 0.5, 1.4), fg + _rx(rng, -0.5, 0.5)), Vector3(0.03, 0.03, 0.03), Color("e8f5a0"), Color("d5f070"), 2.0)
				_:
					litter(d, rng, x, fg, 2, 1.4)
			x += _rx(rng, 3.5, 6.0)
		x = xa + 3.0
		while x < xb:
			var bz := -3.6 - _rx(rng, 0.0, 2.8)
			var by := _y(x, bz)
			match rng.randi() % 6:
				0:
					# trail marker: painted band on a tree
					d.cyl(Vector3(x, by + 1.2, bz), 0.15, 2.4, Color("4a4034"), false)
					d.box(Vector3(x, by + 1.5, bz + 0.15), Vector3(0.24, 0.12, 0.03), Color("c9a64a"), Color("c9a64a"), 0.2)
				1:
					# deer feeding rack with hay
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
					d.box(Vector3(x, by + 1.0, bz), Vector3(0.1, 2.0, 0.1), WOOD)
					d.box(Vector3(x, by + 1.5, bz), Vector3(0.7, 0.1, 0.1), WOOD)
					d.box(Vector3(x, by + 0.15, bz), Vector3(0.5, 0.3, 0.4), Color("7d7b72"))
			x += _rx(rng, 4.0, 7.5))

# ------------------------------------------------------------ JZD
static func jzd(k: Part2Kit) -> void:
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
						hen(d, Vector3(x + j * 0.45, 0, fg + (j % 2) * 0.25), rng, [Color("b58a4a"), Color("d8d2bd"), Color("8a4a3a"), Color("c98a4a")][j])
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
					sign_post(d, Vector3(x, 0, bz), ["PLÁN 5 LET\nSPLNÍME ZA 4", "SVOZ MLÉKA\n5:30 RÁNO", "POZOR\nZLÝ PES", "ZÁKAZ VSTUPU\nCIZÍM OSOBÁM"][rng.randi() % 4], 1.6, 0.6, Color("e4e0d0"), RED)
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
					# dog kennel
					d.box(Vector3(x, 0.35, bz), Vector3(0.9, 0.7, 0.8), WOOD)
					d.box(Vector3(x, 0.78, bz), Vector3(1.05, 0.1, 0.95), RUST).rotation_degrees.z = 3
					d.box(Vector3(x, 0.28, bz + 0.41), Vector3(0.38, 0.46, 0.02), Color("1d1b1a"))
				_:
					# water pump with a bucket
					d.cyl(Vector3(x, 0.55, bz), 0.07, 1.1, IRON, false)
					d.box(Vector3(x + 0.18, 1.0, bz), Vector3(0.3, 0.06, 0.06), IRON)
					prop(d, "junk_bucket", Vector3(x + 0.5, 0, bz + 0.1), 0.8, 0.0)
			x += _rx(rng, 4.0, 7.5))
