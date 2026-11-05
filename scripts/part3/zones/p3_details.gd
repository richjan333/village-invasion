class_name P3Details
extends RefCounted
# Density pass for part 3 (2026-11-05, round 1): the road behind the farm, the forest and the fields by the airfield get the same lived-in
# layer as part 2 (detail_pass.gd: its field and forest fills run over the new stretches with their own seeds), plus what belongs to this
# morning: dew mist lying over the fields, the empty pasture the cows were taken from (a broken fence, hoof prints that end in a scorched
# ring, a lost cow bell), cobwebs with dew in the forest, a hunting stand, a timber pile with tourist marks, the gamekeeper's yard with a
# smoking chimney, fertiliser sacks by the shed and the first airfield warning signs. Decoration only: the same rules as detail_pass
# (no colliders, nothing in the lane |z| < 2.7, low things in front, merged 24 m chunks).
const D = preload("res://scripts/part2/zones/detail_pass.gd")
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const WOOD := Color("7b6444")
const IRON := Color("48575a")
const DARK := Color("2b2620")
const WEB := Color("e9eef0")
const BRASS := Color("c9a24a")
const DAWN_MIST := Color(0.96, 0.86, 0.82, 0.15)
const FOREST_MIST := Color(0.9, 0.86, 0.76, 0.17)

static func _rx(rng: RandomNumberGenerator, a: float, b: float) -> float:
	return rng.randf_range(a, b)

static func _y(x: float, z: float) -> float:
	return D._y(x, z)

# ------------------------------------------------------------ the field road behind the farm (dawn)
static func zetor(k: Part2Kit) -> void:
	D.dawn = true
	D.set_amp(Dressing.AMP_F)
	D._run(k, "P3RoadDensity", 1962.0, 2186.0, 21330, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		D.fields_fill(d, rng, xa, xb))
	D._run(k, "P3RoadMid", 1966.0, 2180.0, 21930, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		if not (xa > 1980.0 and xa < 2052.0) and absf(xa + 12.0 - 2072.0) > 14.0:      # leave the pasture and the field shed alone
			D.fields_mid_fill(d, rng, xa, xb))
	var d := Life.chunk(k, "P3Pasture")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5521
	# The empty pasture: the fence is broken through towards the field, hoof prints lead out and stop in a scorched ring.
	_broken_fence(d, rng, 2008.0, -5.2, 9)
	_hoof_prints(d, rng, Vector2(2016.0, -6.2), Vector2(2044.0, -9.5), 3)
	_scorch_ring(d, Vector3(2047.0, _y(2047.0, -10.0), -10.0), 3.2)
	_bathtub(d, Vector3(1996.0, _y(1996.0, -7.6), -7.6))
	_cow_bell(d, Vector3(2030.0, _y(2030.0, 3.4), 3.4))
	D.sign_post(d, Vector3(2001.0, _y(2001.0, -4.4), -4.4), "PASTVINA JZD\nNEOTVÍRAT!", 1.6, 0.6)
	# the milk stand at the road side, empty this morning
	var my := _y(1972.0, -4.3)
	d.box(Vector3(1972.0, my + 0.4, -4.3), Vector3(2.6, 0.8, 1.3), Color("8c8f86"))
	d.box(Vector3(1972.0, my + 0.82, -4.3), Vector3(2.7, 0.06, 1.4), WOOD)
	D.milk_can(d, Vector3(1971.0, my + 0.85, -4.4))
	D.milk_can(d, Vector3(1971.5, my + 0.85, -4.1))
	d.box(Vector3(1973.0, my + 1.25, -3.75), Vector3(0.9, 0.6, 0.05), Color("2b3841"))
	d.label("DNES\nBEZ MLÉKA", Vector3(1973.0, my + 1.25, -3.71), 32, 0.003, Color("e4e0d0"), Color("2b3841"))
	# a lone pear tree with a bench at the cross path, and a field cross
	D.prop(d, "fruit_tree", Vector3(2122.0, _y(2122.0, -6.5), -6.5), 1.6, 40.0)
	D.bench(d, Vector3(2120.5, _y(2120.5, -4.6), -4.6), WOOD)
	_field_cross(d, Vector3(2160.0, _y(2160.0, -4.8), -4.8))
	# the drainage ditch before the mud: reeds, cattails and still water
	for i in 5:
		var cx := 2174.0 + i * 5.0
		_reeds(d, rng, cx, 4.4 + _rx(rng, 0.0, 1.0))
		_reeds(d, rng, cx + 2.0, -4.0 - _rx(rng, 0.0, 1.2))
	D.wet_puddle(d, Vector3(2186.0, _y(2186.0, 4.9) - 0.03, 4.9), 3.2, 0.5)
	Life.finish(d)
	_mud(k, ZoneZetor.MUD_X0, ZoneZetor.MUD_X1)
	_mist(k, 1964.0, 2214.0, 7701, DAWN_MIST)
	D.dawn = false

# ------------------------------------------------------------ the forest behind the farm (first light)
static func les3(k: Part2Kit, hut_x: float) -> void:
	D.dawn = true
	D.set_amp(Dressing.AMP_W)
	D._run(k, "P3ForestDensity", 2244.0, 2416.0, 23440, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		D.forest_fill(d, rng, xa, xb)
		_forest_morning(d, rng, xa, xb, hut_x))
	var d := Life.chunk(k, "P3ForestSpots")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6611
	_high_seat(d, Vector3(2318.0, _y(2318.0, -8.5), -8.5))
	_timber_pile(d, Vector3(2280.0, _y(2280.0, -4.6), -4.6), "207")
	_timber_pile(d, Vector3(2352.0, _y(2352.0, -4.8), -4.8), "211")
	D.sign_post(d, Vector3(2300.0, _y(2300.0, -3.6), -3.6), "NAUČNÁ STEZKA\nDUBOVÁ STRÁŇ 2 km", 1.7, 0.6, Color("e9e4d4"), Color("2f5a3a"))
	# the gamekeeper's yard: firewood under the eaves, a chopping block with an axe, a kennel, antlers over the door
	for j in 5:
		for i in 6:
			d.cyl(Vector3(hut_x + 2.55 + i * 0.22, 0.12 + j * 0.21, -4.6), 0.1, 0.8, Color("8a6a44") if (i + j) % 2 else Color("6d5638"), false).rotation_degrees.x = 90
	d.box(Vector3(hut_x + 3.1, 1.2, -4.6), Vector3(1.6, 0.06, 1.1), P3Build.ROOF).rotation_degrees.z = -10
	d.cyl(Vector3(hut_x + 4.8, 0.3, -3.5), 0.3, 0.6, Color("6d5638"), false)
	d.cyl(Vector3(hut_x + 4.8, 0.605, -3.5), 0.27, 0.012, Color("c9a870"), false)
	var axe := d.box(Vector3(hut_x + 4.75, 0.85, -3.5), Vector3(0.05, 0.6, 0.05), WOOD)
	axe.rotation_degrees.z = -20
	d.box(Vector3(hut_x + 4.65, 0.62, -3.5), Vector3(0.18, 0.12, 0.03), IRON)
	d.box(Vector3(hut_x - 3.6, 0.45, -4.0), Vector3(1.0, 0.9, 1.0), Color("6b5d45"))
	d.box(Vector3(hut_x - 3.6, 0.98, -4.0), Vector3(1.2, 0.1, 1.2), P3Build.ROOF).rotation_degrees.z = 8
	d.box(Vector3(hut_x - 3.6, 0.35, -3.49), Vector3(0.4, 0.5, 0.02), Color("141a1a"))
	for s in [-1, 1]:
		var ant := d.box(Vector3(hut_x + 1.4 + s * 0.3, 2.1, -3.1), Vector3(0.05, 0.4, 0.05), Color("d9c9a4"))
		ant.rotation_degrees.z = -s * 30
	d.box(Vector3(hut_x + 1.4, 1.95, -3.12), Vector3(0.24, 0.18, 0.04), Color("5a4a35"))
	d.box(Vector3(hut_x + 1.5, 3.45, -4.9), Vector3(0.5, 1.2, 0.5), Color("7d6b5a"))      # chimney on the roof
	Life.finish(d)
	RouteLife.ensure(k.root).plume(Vector3(hut_x + 1.5, 4.2, -4.9), "chimney", 0.4)
	_mist(k, 2246.0, 2414.0, 8801, FOREST_MIST, -4.5, 1.2)
	D.dawn = false

static func _forest_morning(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float, hut_x: float) -> void:
	# a wet track: long puddles in the ruts that catch the pink sky
	var x := xa + _rx(rng, 0.5, 4.0)
	while x < xb:
		var pz: float = [-1.85, 0.8][rng.randi() % 2] + _rx(rng, -0.15, 0.15)
		D.wet_puddle(d, Vector3(x, _y(x, pz) - 0.04, pz), _rx(rng, 0.8, 2.2), _rx(rng, 0.18, 0.35))
		x += _rx(rng, 5.0, 9.0)
	# birches among the trunks, big ferns in front and behind
	for i in 2:
		var bx := xa + _rx(rng, 1.0, 23.0)
		if absf(bx - hut_x) > 5.0 and bx < hut_x - 8.0:      # not at the forest's open end, where a crownless birch reads as a pipe
			D.birch(d, rng, bx, -4.2 - _rx(rng, 0.0, 2.4))
	for i in 3:
		var fx := xa + _rx(rng, 1.0, 23.0)
		D.fern(d, rng, Vector3(fx, _y(fx, 3.9), 3.9 + _rx(rng, 0.0, 1.8)), _rx(rng, 1.0, 1.6), Color("86b56e"))
	# cobwebs with dew between the ferns, low in front
	for i in 2:
		var wx := xa + _rx(rng, 2.0, 22.0)
		var wz := 3.4 + _rx(rng, 0.0, 1.0)
		_web(d, Vector3(wx, _y(wx, wz) + _rx(rng, 0.45, 0.7), wz), _rx(rng, 0.22, 0.34))
	# tourist marks on a trunk by the track (white - red - white)
	if rng.randf() < 0.6:
		var tx := xa + _rx(rng, 3.0, 20.0)
		if absf(tx - hut_x) > 5.0:
			var tz := -3.3
			d.cyl(Vector3(tx, _y(tx, tz) + 1.6, tz), 0.2, 3.2, Color("5a4a3a"), false)
			for j in 3:
				d.box(Vector3(tx, _y(tx, tz) + 1.42 + j * 0.07, tz + 0.2), Vector3(0.2, 0.07, 0.02), Color("c8423a") if j == 1 else Color("f0eee6"))

# ------------------------------------------------------------ the fields by the airfield (morning sun)
static func pole3(k: Part2Kit, shed_x: float) -> void:
	D.set_amp(Dressing.AMP_F)
	D._run(k, "P3FieldsDensity", 2424.0, 2586.0, 24330, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		D.fields_fill(d, rng, xa, xb))
	D._run(k, "P3FieldsMid", 2428.0, 2560.0, 24930, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		if absf(xa + 12.0 - 2486.0) > 12.0:      # the abandoned tractor has its own space
			D.fields_mid_fill(d, rng, xa, xb))
	var d := Life.chunk(k, "P3FieldSpots")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	# fertiliser sacks and a canister by the shed (the rest spot talks about them)
	for i in 6:
		var sx := shed_x + 2.9 + (i % 3) * 0.55
		var sack := d.box(Vector3(sx, 0.16 + (i / 3) * 0.3, -3.5 - (i % 2) * 0.1), Vector3(0.5, 0.3, 0.75), Color("e6e2d6"))
		sack.rotation_degrees.y = _rx(rng, -8, 8)
		d.box(Vector3(sx, 0.16 + (i / 3) * 0.3, -3.11), Vector3(0.3, 0.12, 0.02), Color("3f6f8f"))
	d.label("NPK", Vector3(shed_x + 3.45, 0.75, -3.08), 40, 0.003, Color("2a3a5a"), Color("e6e2d6"))
	D.barrel(d, Vector3(shed_x - 3.0, 0, -3.8), Color("3f6f8f"))
	d.box(Vector3(shed_x - 3.0, 0.2, -3.0), Vector3(0.3, 0.4, 0.16), Color("c8423a"))      # a red canister
	# a fertiliser spreader parked at the field edge
	_spreader(d, Vector3(2465.0, _y(2465.0, -5.4), -5.4))
	# poppies and cornflowers along the verge
	for i in 4:
		_flower_strip(d, rng, 2448.0 + i * 33.0, 4.6)
	# a cow bell lost by the road and the second scorched ring, farther out
	_cow_bell(d, Vector3(2519.0, _y(2519.0, 3.6), 3.6))
	_scorch_ring(d, Vector3(2532.0, _y(2532.0, -16.0), -16.0), 3.8)
	_hoof_prints(d, rng, Vector2(2520.0, -9.0), Vector2(2530.0, -14.0), 2)
	# the airfield announces itself
	P3Build.signpost(k, 2548, -4.4, "POZOR!\nNÍZKÝ PRŮLET LETADEL", Color("e0c050"), Color("2a2210"))
	D.sign_post(d, Vector3(2470.0, _y(2470.0, -3.4), -3.4), "PŘI POSTŘIKU\nVSTUP ZAKÁZÁN", 1.6, 0.6, Color("e8e4d8"), Color("8a2a24"))
	Life.finish(d)
	_mist(k, 2426.0, 2580.0, 9901, Color(0.95, 0.94, 0.9, 0.1), -8.0, 0.7)

# ------------------------------------------------------------ pieces
# The meliorated stretch where the Zetor sinks: overlapping wet blobs that lie on the bumpy road, deep ruts and glossy puddles.
static func _mud(k: Part2Kit, x0: float, x1: float) -> void:
	var d := Life.chunk(k, "P3Mud")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2192
	var x := x0 - 4.0
	while x < x1 + 4.0:
		var z := rng.randf_range(-3.0, 2.2)
		var edge := minf(x - (x0 - 4.0), x1 + 4.0 - x)
		var r := rng.randf_range(1.4, 2.8) * clampf(edge / 5.0, 0.45, 1.0)
		var blob := d.cyl(Vector3(x, _y(x, z) - 0.02, z), r, 0.08, ZoneZetor.MUD.darkened(rng.randf_range(0.25, 0.4)), false)
		blob.scale.z = rng.randf_range(0.5, 0.75)
		blob.rotation_degrees.y = rng.randf_range(-25, 25)
		x += rng.randf_range(0.9, 1.8)
	for rz: float in [-1.85, 0.8]:      # the ruts, in short pieces so they follow the bumps
		var rx := x0
		while rx < x1:
			var seg := d.box(Vector3(rx + 1.0, _y(rx + 1.0, rz) + 0.02, rz), Vector3(2.1, 0.06, 0.42), Color("2a2118"))
			seg.rotation_degrees.y = rng.randf_range(-3, 3)
			rx += 2.0
	for i in 10:
		var px := x0 + 1.0 + i * 3.9 + rng.randf_range(-0.8, 0.8)
		var pz: float = [-1.85, 0.8, -0.5][i % 3]
		D.wet_puddle(d, Vector3(px, _y(px, pz) - 0.02, pz), rng.randf_range(0.9, 2.0), rng.randf_range(0.25, 0.45))
	for i in 7:      # clods thrown up by the wheels
		var cx := x0 + rng.randf_range(0.0, x1 - x0)
		var cz := rng.randf_range(-3.2, 2.4)
		d.box(Vector3(cx, _y(cx, cz) + 0.05, cz), Vector3(0.3, 0.12, 0.25), Color("3a2c1e")).rotation_degrees.y = rng.randf_range(0, 90)
	Life.finish(d)

static func _mist(k: Part2Kit, x0: float, x1: float, seed_v: int, tint: Color, z_near := -6.0, y := 0.8) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var x := x0
	while x < x1:
		var z := z_near - rng.randf_range(0.0, 8.0)
		D.fog_sheet(k, Vector3(x, D._y(x, z) + y + rng.randf_range(-0.2, 0.4), z), Vector2(rng.randf_range(14.0, 22.0), rng.randf_range(1.8, 3.0)), tint)
		x += rng.randf_range(9.0, 14.0)

static func _web(d: Part2Kit, c: Vector3, r: float) -> void:
	for i in 6:
		var a := i * PI / 6.0
		d.box(c, Vector3(r * 2.0, 0.006, 0.006), WEB, WEB, 0.4).rotation_degrees.z = rad_to_deg(a)
	for ring: float in [0.45, 0.85]:
		for i in 12:
			var a := (i + 0.5) * TAU / 12.0
			var p := c + Vector3(cos(a), sin(a), 0.0) * r * ring
			d.box(p, Vector3(r * ring * 0.53, 0.005, 0.005), WEB, WEB, 0.4).rotation_degrees.z = rad_to_deg(a) + 90.0

static func _broken_fence(d: Part2Kit, rng: RandomNumberGenerator, x0: float, z: float, posts: int) -> void:
	for i in posts:
		var px := x0 + i * 2.3
		var lean := 0.0 if i < 3 or i > 6 else _rx(rng, 25.0, 70.0) * (1.0 if i % 2 else -1.0)
		var post := d.cyl(Vector3(px, _y(px, z) + 0.55, z), 0.055, 1.1, Color("65563f"), false)
		post.rotation_degrees.z = lean
		if i < posts - 1:
			var broken := i >= 3 and i <= 5
			for wy: float in [0.45, 0.85]:
				var rail := d.box(Vector3(px + 1.15, _y(px, z) + (0.08 if broken else wy), z + (0.4 if broken else 0.0)), Vector3(2.3, 0.07, 0.05), Color("8a7a58"))
				if broken:
					rail.rotation_degrees.y = _rx(rng, -30, 30)

static func _hoof_prints(d: Part2Kit, rng: RandomNumberGenerator, a: Vector2, b: Vector2, cows: int) -> void:
	var length := a.distance_to(b)
	var n := int(length / 0.7)
	for c in cows:
		var off := (c - (cows - 1) * 0.5) * 0.9
		for i in n:
			var t := float(i) / n
			var p := a.lerp(b, t) + Vector2(0.0, off + (0.13 if i % 2 else -0.13))
			var mark := d.cyl(Vector3(p.x, _y(p.x, p.y) + 0.012, p.y), 0.07, 0.01, Color("3d3426"), false)
			mark.scale.z = 1.3

static func _scorch_ring(d: Part2Kit, p: Vector3, r: float) -> void:
	d.cyl(p + Vector3(0, 0.015, 0), r, 0.012, Color("2a241c"), false)
	d.cyl(p + Vector3(0, 0.022, 0), r * 0.82, 0.012, Color("a59a5c"), false)      # the grass inside lies flat and pale
	d.cyl(p + Vector3(0, 0.028, 0), r * 0.18, 0.012, Color("3a332a"), false)
	for i in 8:
		var a := i * TAU / 8.0
		d.box(p + Vector3(cos(a) * r * 0.5, 0.03, sin(a) * r * 0.5), Vector3(r * 0.6, 0.008, 0.08), Color("8f8550")).rotation_degrees.y = -rad_to_deg(a)

static func _cow_bell(d: Part2Kit, p: Vector3) -> void:
	var bell := d.cyl(p + Vector3(0, 0.1, 0), 0.08, 0.16, BRASS, false, Color.BLACK, 0.0, true)
	(bell.mesh as CylinderMesh).top_radius = 0.05
	bell.rotation_degrees.z = 70
	d.box(p + Vector3(-0.3, 0.015, 0.05), Vector3(0.55, 0.01, 0.05), Color("5a3a24")).rotation_degrees.y = 20

static func _bathtub(d: Part2Kit, p: Vector3) -> void:
	d.box(p + Vector3(0, 0.3, 0), Vector3(1.7, 0.5, 0.75), Color("ecebe4"))
	d.box(p + Vector3(0, 0.53, 0), Vector3(1.5, 0.04, 0.58), Color("4f6670"), Color("6f8a96"), 0.1)
	for dx in [-0.7, 0.7]:
		for dz in [-0.28, 0.28]:
			d.box(p + Vector3(dx, 0.03, dz), Vector3(0.1, 0.08, 0.1), Color("6a6a62"))

static func _field_cross(d: Part2Kit, p: Vector3) -> void:
	d.box(p + Vector3(0, 0.2, 0), Vector3(0.8, 0.4, 0.6), Color("9a978c"))
	d.box(p + Vector3(0, 1.5, 0), Vector3(0.12, 2.3, 0.12), IRON)
	d.box(p + Vector3(0, 2.15, 0), Vector3(0.8, 0.1, 0.1), IRON)
	d.box(p + Vector3(0, 1.95, 0.08), Vector3(0.08, 0.3, 0.04), Color("d8cfa8"))
	for i in 5:      # flowers at its foot
		d.box(p + Vector3(-0.3 + i * 0.15, 0.45, 0.25), Vector3(0.08, 0.08, 0.08), [Color("c8423a"), Color("e4d24a"), Color("f0efe8")][i % 3])

static func _reeds(d: Part2Kit, rng: RandomNumberGenerator, x: float, z: float) -> void:
	for i in 9:
		var px := x + _rx(rng, -0.8, 0.8)
		var pz := z + _rx(rng, -0.3, 0.3)
		var h := _rx(rng, 0.9, 1.6)
		var stalk := d.cyl(Vector3(px, _y(px, pz) + h * 0.5, pz), 0.015, h, Color("6f8a48"), false)
		stalk.rotation_degrees.z = _rx(rng, -8, 8)
		if i % 3 == 0:
			d.cyl(Vector3(px, _y(px, pz) + h - 0.1, pz), 0.035, 0.22, Color("5a3e26"), false)

static func _high_seat(d: Part2Kit, p: Vector3) -> void:
	for dx in [-0.8, 0.8]:
		for dz in [-0.7, 0.7]:
			var leg := d.cyl(p + Vector3(dx * 1.1, 2.1, dz * 1.1), 0.08, 4.3, Color("6d5638"), false)
			leg.rotation_degrees.z = -dx * 6.0
			leg.rotation_degrees.x = dz * 6.0
	d.box(p + Vector3(0, 4.2, 0), Vector3(1.9, 0.12, 1.7), WOOD)
	d.box(p + Vector3(0, 4.7, 0.8), Vector3(1.9, 0.9, 0.08), Color("6b5d45"))
	d.box(p + Vector3(0, 5.35, 0), Vector3(2.2, 0.08, 2.0), P3Build.ROOF).rotation_degrees.x = -8
	for i in 9:      # the ladder
		d.box(p + Vector3(0, 0.4 + i * 0.42, 1.25 + i * 0.07), Vector3(0.6, 0.05, 0.05), WOOD)
	for dx in [-0.3, 0.3]:
		d.box(p + Vector3(dx, 2.1, 1.55), Vector3(0.06, 4.3, 0.06), WOOD).rotation_degrees.x = -10

static func _timber_pile(d: Part2Kit, p: Vector3, number: String) -> void:
	for row in 3:
		var count := 5 - row
		for i in count:
			var log := d.cyl(p + Vector3(-1.0 + i * 0.5 + row * 0.25, 0.25 + row * 0.42, 0.0), 0.24, 4.2, Color("7a5e40"), false)
			log.rotation_degrees.x = 90
			d.cyl(log.position + Vector3(0, 0, 2.11), 0.22, 0.02, Color("c9a870"), false).rotation_degrees.x = 90
	d.label(number, p + Vector3(-0.5, 0.25, 2.14), 44, 0.003, Color("c8423a"), Color("c9a870"))

static func _spreader(d: Part2Kit, p: Vector3) -> void:
	d.box(p + Vector3(0, 1.1, 0), Vector3(2.4, 1.0, 1.5), Color("c8423a"))
	d.box(p + Vector3(0, 0.55, 0), Vector3(2.0, 0.1, 1.2), IRON)
	for dz in [-0.85, 0.85]:
		d.cyl(p + Vector3(0.2, 0.45, dz), 0.45, 0.22, Color("26282a"), false).rotation_degrees.x = 90
	d.box(p + Vector3(1.8, 0.5, 0), Vector3(1.4, 0.08, 0.08), IRON)
	d.cyl(p + Vector3(-1.3, 0.55, 0), 0.25, 0.05, IRON, false)

static func _flower_strip(d: Part2Kit, rng: RandomNumberGenerator, x: float, z: float) -> void:
	for i in 22:
		var px := x + _rx(rng, -3.0, 3.0)
		var pz := z + _rx(rng, -0.5, 0.6)
		var c: Color = [Color("d23a2e"), Color("d23a2e"), Color("4a6fd0"), Color("f0efe8")][rng.randi() % 4]
		d.cyl(Vector3(px, _y(px, pz) + 0.22, pz), 0.012, 0.44, Color("62754c"), false)
		d.box(Vector3(px, _y(px, pz) + 0.46, pz), Vector3(0.08, 0.05, 0.08), c)
