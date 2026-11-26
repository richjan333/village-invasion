class_name P3Details
extends RefCounted
const PowerLines = preload("res://scripts/part2/zones/power_line.gd")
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

static func _slope_z(x: float, z: float) -> float:
	const EPS := 0.1
	return rad_to_deg(atan((_y(x + EPS, z) - _y(x - EPS, z)) / (2.0 * EPS)))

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
static func les3(k: Part2Kit, hut_x: float, x_end: float) -> void:      # physical coordinates (the forest is longer than its route numbers, see Part2.phys_x)
	D.dawn = true
	D.set_amp(Dressing.AMP_W)
	D._run(k, "P3ForestDensity", 2244.0, x_end - 4.0, 23440, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		D.forest_fill(d, rng, xa, xb)
		_forest_morning(d, rng, xa, xb, hut_x))
	var d := Life.chunk(k, "P3ForestSpots")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6611
	_high_seat(d, Vector3(2318.0, _y(2318.0, -8.5), -8.5))
	_timber_pile(d, Vector3(2280.0, _y(2280.0, -4.6), -4.6), "207")
	_timber_pile(d, Vector3(2404.0, _y(2404.0, -4.8), -4.8), "211")
	_timber_pile(d, Vector3(2548.0, _y(2548.0, -4.7), -4.7), "214")
	_high_seat(d, Vector3(2620.0, _y(2620.0, -8.8), -8.8))
	D.sign_post(d, Vector3(2300.0, _y(2300.0, -3.6), -3.6), "NAUČNÁ STEZKA\nSMRKOVÁ STRÁŇ 2 km", 1.7, 0.6, Color("e9e4d4"), Color("2f5a3a"))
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
	RouteLife.ensure(k.root)._plumes.back().x = Part2.route_of(hut_x + 1.5)      # the plume wakes up by the hero's route x
	_mist(k, 2246.0, x_end - 6.0, 8801, FOREST_MIST, -4.5, 1.2)
	D.dawn = false

static func _forest_morning(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float, hut_x: float) -> void:
	# a wet track: long puddles in the ruts that catch the pink sky
	var x := xa + _rx(rng, 0.5, 4.0)
	while x < xb:
		var pz: float = [-1.85, 0.8][rng.randi() % 2] + _rx(rng, -0.15, 0.15)
		D.wet_puddle(d, Vector3(x, _y(x, pz) - 0.04, pz), _rx(rng, 0.8, 2.2), _rx(rng, 0.18, 0.35))
		x += _rx(rng, 5.0, 9.0)
	# big ferns in front and behind (no birches: their crowns are out of the frame and they read as poles)
	for i in 3:
		var fx := xa + _rx(rng, 1.0, 23.0)
		D.fern(d, rng, Vector3(fx, _y(fx, 3.9), 3.9 + _rx(rng, 0.0, 1.8)), _rx(rng, 1.0, 1.6), Color("86b56e"))
	# tourist marks on a trunk by the track (white - red - white)
	if rng.randf() < 0.6:
		var tx := xa + _rx(rng, 3.0, 20.0)
		if absf(tx - hut_x) > 5.0:
			pass      # (the tourist-marked trunk was a bare pole in the lane's edge: gone)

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

# ------------------------------------------------------------ the airfield (round 2)
# A working crop-dusting strip the morning after: the second Čmelák on blocks, the fuel bowser, chemical tanks and sacks on pallets,
# runway edge lights and a landing T, a turning radar and anemometer on the tower, crows on the fence, a workbench in the hangar,
# and the small things in front of the apron (chocks, a hand pump on a drum, a hose, a wheelbarrow, an extinguisher).
static func letiste(k: Part2Kit) -> void:
	D.set_amp(0.0)
	_tower_rooms(k)
	_airfield_backdrop(k)
	D._run(k, "P3AirfieldFront", 2600.0, 2796.0, 26330, func(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
		_apron_front(d, rng, xa, xb))
	var d := Life.chunk(k, "P3AirfieldSpots")
	var rng := RandomNumberGenerator.new()
	rng.seed = 8841
	# the second Čmelák, on blocks, out of service
	var wreck := k.prop("cmelak", Vector3(2622.0, 0.0, -17.0), 1.3, 200.0, false, false)
	if wreck:
		Art.cmelak_blade(wreck)
	if wreck:
		wreck.position.y = 0.3 - _lowest(wreck)      # its wheels on the blocks
	else:
		d.box(Vector3(2622.0, 1.2, -17.0), Vector3(5.5, 1.1, 1.1), Color("e2b23a"))
	for dx in [-1.0, 1.2]:
		d.box(Vector3(2622.0 + dx, 0.18, -17.0), Vector3(0.6, 0.36, 2.6), WOOD)
	D.sign_post(d, Vector3(2632.0, 0.1, -10.6), "MIMO PROVOZ\nČEKÁ NA DÍLY", 1.5, 0.6, Color("e8e4d8"), Color("8a2a24"))
	# the fuel bowser
	var bx := 2640.0      # between the gate and the tower (the new tower stairs hid it at 2688)
	if d.prop("fuel_bowser", Vector3(bx, 0.1, -13.0), 1.0, 0.0, false, false) == null:      # the Tripo bowser; the cylinder below is the fallback
		d.cyl(Vector3(bx, 1.5, -13.0), 1.0, 4.8, Color("c8423a"))
		for e in [-2.4, 2.4]:
			d.cyl(Vector3(bx + e, 1.5, -13.0), 1.02, 0.08, Color("8a2a24"))
		d.box(Vector3(bx, 0.5, -13.0), Vector3(5.2, 0.25, 1.4), IRON)
		for wx in [-1.6, 1.6]:
			for wz in [-0.9, 0.9]:
				d.cyl(Vector3(bx + wx, 0.45, -13.0 + wz), 0.45, 0.25, Color("26282a"), false).rotation_degrees.x = 90
		d.box(Vector3(bx + 3.2, 0.5, -13.0), Vector3(1.6, 0.08, 0.08), IRON)
		d.label("PHM  HOŘLAVÉ", Vector3(bx, 1.5, -11.96), 44, 0.0035, Color("f2efe6"), Color("8a2a24"))
	# chemical tanks in their cages and sacks on pallets by the hangar
	for i in 3:
		var tx := 2700.0 + i * 1.4
		d.box(Vector3(tx, 0.62, -8.2), Vector3(1.1, 1.0, 1.1), Color("e8e8e0"))
		d.box(Vector3(tx, 0.1, -8.2), Vector3(1.2, 0.2, 1.2), WOOD)
		for c in [-0.56, 0.56]:
			d.box(Vector3(tx + c, 0.65, -7.64), Vector3(0.04, 1.05, 0.04), IRON)
		d.box(Vector3(tx, 0.4, -7.64), Vector3(0.45, 0.25, 0.02), Color("3f6f8f"))
	for p in 2:      # in front: the opened hangar doors slide over everything just behind the apron
		var px := 2782.0 + p * 1.6
		d.box(Vector3(px, 0.08, 4.0), Vector3(1.2, 0.16, 1.0), WOOD)
		for j in 6:
			d.box(Vector3(px + (j % 2) * 0.5 - 0.25, 0.3 + (j / 2) * 0.24, 4.0), Vector3(0.48, 0.22, 0.85), Color("e6e2d6"))
	# the loading conveyor on the pad, up to the hopper of the Čmelák on the second stand (it stood across the chemical store's front)
	var conv := d.box(Vector3(2648.6, 1.6, -18.5), Vector3(6.0, 0.3, 0.8), Color("c2a158"))
	conv.rotation_degrees.z = -22
	for cx in [-2.0, 2.0]:
		d.box(Vector3(2648.6 + cx, 0.1 + 0.4 + (2.0 - cx) * 0.55, -18.5), Vector3(0.12, 0.8 + (2.0 - cx) * 1.1, 0.12), IRON)
	d.box(Vector3(2651.3, 0.55, -18.5), Vector3(1.2, 0.9, 1.2), Color("c2a158"))      # the feed hopper at its foot
	# runway edge lights and the landing T
	var x := 2580.0
	while x < 2830.0:
		for z: float in [-26.4, -41.6]:
			d.box(Vector3(x + 9.0, 0.25, z), Vector3(0.25, 0.3, 0.25), Color("ffd060"), Color("ffc040"), 1.4)
		x += 18.0
	d.box(Vector3(2645.0, 0.09, -33.0), Vector3(8.0, 0.02, 1.2), Color("f2efe6"))
	d.box(Vector3(2648.5, 0.09, -33.0), Vector3(1.2, 0.02, 6.0), Color("f2efe6"))
	# crows on the fence
	for i in 5:
		var cx := 2602.0 + i * 37.0 + rng.randf_range(-3.0, 3.0)
		d.box(Vector3(cx, 1.6, -6.6), Vector3(0.28, 0.16, 0.14), Color("1b1d20"))
		d.box(Vector3(cx + 0.15, 1.7, -6.6), Vector3(0.1, 0.1, 0.09), Color("1b1d20"))
	# inside the hangar: a workbench with tools on the back wall, a spare propeller, drums
	d.box(Vector3(2735.0, 0.5, -19.6), Vector3(3.0, 1.0, 0.8), WOOD)
	d.box(Vector3(2735.0, 1.8, -20.25), Vector3(3.0, 1.4, 0.05), Color("8a8d84"))
	for i in 7:
		d.box(Vector3(2733.8 + i * 0.4, 1.8 + (i % 3) * 0.2, -20.2), Vector3(0.06, 0.4, 0.04), Color("3a3f44"))
	var prop_spare := d.box(Vector3(2768.0, 1.4, -19.9), Vector3(0.18, 2.6, 0.08), Color("3a2c22"))
	prop_spare.rotation_degrees.z = 12
	for i in 3:
		D.barrel(d, Vector3(2766.0 + i * 0.7, 0, -18.4), [Color("3f6f8f"), D.RUST, Color("c8423a")][i])
	for i in 4:      # a stack of tyres, crates, a ladder against the wall
		d.cyl(Vector3(2741.0, 0.17 + i * 0.32, -18.8), 0.45, 0.3, Color("26282a"), false)
	for i in 3:
		d.box(Vector3(2769.5 + (i % 2) * 0.9, 0.35 + (i / 2) * 0.7, -15.0), Vector3(0.85, 0.7, 0.85), WOOD.lightened(0.1 * i))
	for dx in [-0.25, 0.25]:
		d.box(Vector3(2760.0 + dx, 2.0, -19.9), Vector3(0.07, 4.0, 0.07), Color("b8bcb6")).rotation_degrees.x = -8
	for i in 9:
		d.box(Vector3(2760.0, 0.3 + i * 0.42, -19.75 + i * 0.058), Vector3(0.5, 0.05, 0.05), Color("b8bcb6"))
	# on the back wall: strip lights, no-smoking sign, a safety poster, a hose reel; oil stains on the floor
	for i in 4:
		d.box(Vector3(2736.0 + i * 10.0, 5.6, -20.2), Vector3(2.0, 0.12, 0.12), Color("f2f0e6"), Color("f2f0e6"), 1.2)
	d.box(Vector3(2746.0, 3.0, -20.22), Vector3(2.4, 0.7, 0.04), Color("f2efe6"))
	d.label("KOUŘENÍ ZAKÁZÁNO", Vector3(2746.0, 3.0, -20.18), 44, 0.0035, Color("b0322a"), Color("f2efe6"))
	d.box(Vector3(2756.0, 2.4, -20.22), Vector3(1.4, 1.9, 0.04), Color("e0c050"))
	d.label("LETECKÁ CHEMIE\nNEVDECHUJ!\nPOUŽIJ MASKU", Vector3(2756.0, 2.45, -20.18), 36, 0.003, Color("2a2210"), Color("e0c050"))
	d.cyl(Vector3(2751.0, 1.6, -20.1), 0.4, 0.2, Color("c8423a"), false).rotation_degrees.x = 90
	for i in 3:
		D.puddle(d, Vector3(2744.0 + i * 9.0, 0.03, -10.0 - (i % 2) * 4.0), 0.9, Color("4f524c"))
	Life.finish(d)
	# a radar dish and an anemometer that turn on the tower roof
	var radar := P3Spin.make(k.root, Vector3(2667.5, 15.7, -4.0), 0.9)
	var rk := Part2Kit.new(radar)
	rk.box(Vector3(0, 0.2, 0), Vector3(0.2, 0.4, 0.2), IRON)
	rk.box(Vector3(0, 0.55, 0), Vector3(0.12, 0.5, 2.6), Color("d9dcd6"))
	k.cyl(Vector3(2667.5, 13.85, -4.0), 0.1, 3.7, IRON, false)
	var ane := P3Spin.make(k.root, Vector3(2658.5, 17.0, -2.0), 6.0)
	var ak := Part2Kit.new(ane)
	for i in 3:
		var a := i * TAU / 3.0
		ak.box(Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), Vector3(0.6, 0.03, 0.03), IRON).rotation.y = -a
		ak.cyl(Vector3(cos(a) * 0.6, 0, sin(a) * 0.6), 0.09, 0.12, Color("d9dcd6"), false)
	k.cyl(Vector3(2658.5, 16.2, -2.0), 0.04, 1.6, IRON, false)
	for i in 3:      # radio aerials
		k.cyl(Vector3(2661.0 + i * 1.6, 17.0, -1.4), 0.03, 2.6 - i * 0.5, IRON, false)

static func _apron_front(d: Part2Kit, rng: RandomNumberGenerator, xa: float, xb: float) -> void:
	var x := xa + 1.0
	while x < xb:
		var fg := 3.4 + _rx(rng, 0.0, 1.8)
		if x > 2622.0 and x < 2700.0 and fg < 4.2:      # the tower's stair foot stands here: keep it clear
			fg = 4.4
		match [0, 5, 5, 6, 5, 2][rng.randi() % 6]:      # (2026-11-26: only tufts, stains, a hose and tyres; drums, barrows and litter made it a junk yard)
			0:
				for j in 3:      # a stack of old tyres (the loose yellow blocks that stood here had no context)
					d.cyl(Vector3(x, 0.13 + j * 0.24, fg), 0.38, 0.22, Color("232527"), false)
					d.cyl(Vector3(x, 0.13 + j * 0.24, fg), 0.15, 0.24, Color("3a3d3f"), false)
			1:
				D.barrel(d, Vector3(x, 0, fg), Color("3f6f8f"))
				d.cyl(Vector3(x, 1.05, fg), 0.05, 0.4, IRON, false)
				d.box(Vector3(x + 0.15, 1.25, fg), Vector3(0.35, 0.05, 0.05), IRON)
			2:
				for j in 10:      # a coiled hose
					var a := j * TAU / 10.0
					d.box(Vector3(x + cos(a) * 0.4, 0.05, fg + sin(a) * 0.3), Vector3(0.26, 0.06, 0.06), Color("2f6a3a")).rotation.y = -a + PI * 0.5
			3:
				# a wheelbarrow
				d.box(Vector3(x, 0.5, fg), Vector3(0.9, 0.3, 0.6), Color("4f7a8a"))
				d.cyl(Vector3(x + 0.55, 0.2, fg), 0.2, 0.08, Color("26282a"), false).rotation_degrees.x = 90
				for z in [-0.25, 0.25]:
					d.box(Vector3(x - 0.6, 0.45, fg + z), Vector3(0.8, 0.05, 0.05), WOOD).rotation_degrees.z = 15
			4:
				# a fire extinguisher on a stand with a sand bucket
				d.box(Vector3(x, 0.6, fg), Vector3(0.5, 1.2, 0.08), Color("c8423a"))
				d.box(Vector3(x, 0.05, fg), Vector3(0.7, 0.1, 0.4), Color("7a7a72"))      # a concrete foot, so the red board does not stand loose in the grass
				d.cyl(Vector3(x, 0.45, fg + 0.15), 0.1, 0.55, Color("c8423a"), false)
				d.cyl(Vector3(x + 0.5, 0.15, fg + 0.1), 0.16, 0.3, Color("c8423a"), false)
			5:
				# dandelions and tufts in the cracks
				for j in 8:
					var px := x + _rx(rng, -1.0, 1.0)
					var pz := fg + _rx(rng, -0.5, 0.5)
					d.cyl(Vector3(px, 0.1, pz), 0.01, 0.2, Color("62754c"), false)
					d.box(Vector3(px, 0.21, pz), Vector3(0.06, 0.04, 0.06), Color("e4d24a") if j % 3 else Color("f0efe8"))
			6:
				# an oil stain and a dropped spanner
				D.puddle(d, Vector3(x, 0.0, fg), _rx(rng, 0.5, 0.9), Color("23272a"))
				d.box(Vector3(x + 0.3, 0.02, fg + 0.2), Vector3(0.3, 0.02, 0.05), IRON).rotation_degrees.y = _rx(rng, 0, 180)
			_:
				D.litter(d, rng, x, fg, 3, 1.4)
		x += _rx(rng, 6.5, 10.0)

# ------------------------------------------------------------ round 4: the neighbours who stayed, and the tower's rooms
# Neighbours who did not leave: the gamekeeper at his hut, a forest worker, a farmer and his old father by the field shed, a tractor
# driver, the airfield watchman and the mechanic. The aliens of the zone's fights go for them as for anyone (Enemy._pick_target), they
# shoot back from behind a log, a bale or a crate (Npc "cover") and they can be hit. Called by Part3 zones' build.
# (No neighbours in the forest and the fields any more: Rich, 2026-11-06, "v lese na louce jsou lidé, ty tam nemají být".)
const NEIGHBOURS := [
	[2602.5, "villager_cap", true, "crate"], [2713.0, "villager_m3", true, "crate"],
]

static func neighbours(k: Part2Kit, x0: float, x1: float) -> void:
	var d := Life.chunk(k, "P3NeighbourCovers%d" % int(x0))
	for n in NEIGHBOURS:
		var x: float = n[0]
		if x < x0 or x >= x1:
			continue
		match String(n[3]):
			"log":
				for i in 2:
					d.cyl(Vector3(x, _y(x, -1.75) + 0.24 + i * 0.4, -1.75), 0.24, 1.8, Color("6d5338"))
			"bale":
				D.bale(d, Vector3(x - 0.5, _y(x, -1.6), -1.6), 0.55)
			_:
				d.box(Vector3(x, 0.35, -1.75), Vector3(1.4, 0.7, 0.6), WOOD)
				d.box(Vector3(x, 0.72, -1.75), Vector3(1.5, 0.05, 0.65), WOOD.darkened(0.2))
		var npc := Npc.new()
		npc.setup(String(n[1]), bool(n[2]), "cover", 1)
		npc.position = Vector3(x, _y(x, -2.4), -2.4)
		k.root.add_child(npc)
	Life.finish(d)

# The tower's three storeys were bare rooms: coats and boots in the hall, a fan, filing cabinets, a chalk weather board and a kettle in the
# dispatch room, a cot, headphones and a portrait in the radio room, a thermos and binoculars in the cab.
static func _tower_rooms(k: Part2Kit) -> void:
	var d := Life.chunk(k, "P3TowerRooms")
	var bz := -2.05
	# hall (floor 0): coat hooks with jackets, rubber boots, a crate of soda bottles, a calendar and a wall clock, a plant
	d.box(Vector3(2666.0, 2.05, -2.33), Vector3(2.2, 0.08, 0.06), D.IRON)
	for i in 4:
		d.box(Vector3(2665.2 + i * 0.55, 1.6, -2.25), Vector3(0.42, 0.8, 0.12), [Color("3f6f8f"), Color("6a7a3a"), Color("8a443c"), Color("c9a64a")][i])
	for i in 2:
		d.box(Vector3(2665.4 + i * 0.3, 0.2, bz), Vector3(0.14, 0.4, 0.28), Color("2f4a2a"))
	d.box(Vector3(2667.6, 0.25, -1.8), Vector3(0.6, 0.5, 0.4), Color("c9a64a"))
	for i in 6:
		d.cyl(Vector3(2667.4 + (i % 3) * 0.18, 0.62, -1.9 + (i / 3) * 0.2), 0.04, 0.25, Color("4e7a52") if i % 2 else Color("8a6a3a"), false)
	d.box(Vector3(2672.2, 1.8, -2.33), Vector3(0.7, 0.9, 0.03), Color("e8e4d8"))
	d.label("JZD\n1987", Vector3(2672.2, 1.9, -2.3), 28, 0.003, Color("8a2a24"), Color("e8e4d8"))
	d.cyl(Vector3(2664.5, 3.25, -2.33), 0.22, 0.05, Color("f2efe6"), false).rotation_degrees.x = 90
	d.cyl(Vector3(2672.6, 0.25, -1.9), 0.22, 0.5, Color("8a5a3a"), false)
	for j in 5:
		var leaf := d.box(Vector3(2672.6, 0.75, -1.9), Vector3(0.08, 0.6, 0.3), Color("4f7a4a"))
		leaf.rotation_degrees = Vector3(0, j * 36.0, 18.0)
	# dispatch (floor 1): filing cabinets, a chalk weather board, a kettle and mugs, papers, a fan that turns
	var y1: float = ZoneLetiste.FLOOR_Y[1]
	for i in 2:
		d.box(Vector3(2653.8 + i * 0.6, y1 + 0.65, bz), Vector3(0.55, 1.3, 0.55), Color("7d8a86"))
		for j in 3:
			d.box(Vector3(2653.8 + i * 0.6, y1 + 0.3 + j * 0.42, -1.76), Vector3(0.3, 0.04, 0.02), Color("c8c0a8"))
	d.box(Vector3(2670.4, y1 + 2.3, -2.33), Vector3(1.6, 1.0, 0.04), Color("2f3a32"))
	d.label("POČASÍ\nVÍTR 3 m/s Z\nDOHLEDNOST 10 km", Vector3(2670.4, y1 + 2.3, -2.3), 26, 0.003, Color("e8e4d8"), Color("2f3a32"))
	d.box(Vector3(2671.5, y1 + 0.95, -1.5), Vector3(0.18, 0.22, 0.18), Color("c8423a"))      # kettle on the desk
	for i in 3:
		d.cyl(Vector3(2670.4 + i * 0.25, y1 + 0.95, -1.35), 0.05, 0.12, Color("f2efe6"), false)
	for i in 4:
		d.box(Vector3(2655.2 + i * 0.2, y1 + 0.91, -1.4), Vector3(0.21, 0.01, 0.3), Color("e4e8ee")).rotation.y = i * 0.3
	Life.finish(d)
	var fan := P3Spin.make(k.root, Vector3(2672.4, y1 + 2.9, -1.0), 5.0, 0.0, Vector3.UP)
	var fk := Part2Kit.new(fan)
	for i in 3:
		fk.box(Vector3(0, 0, 0), Vector3(0.9, 0.02, 0.18), Color("c8c0a8")).rotation.y = i * TAU / 3.0
	k.cyl(Vector3(2672.4, y1 + 3.3, -1.0), 0.03, 0.7, D.IRON, false)
	# radio room (floor 2): a cot with a blanket, headphones on a hook, a portrait, a tea glass and a jar
	var d2 := Life.chunk(k, "P3TowerRadio")
	var y2: float = ZoneLetiste.FLOOR_Y[2]
	d2.box(Vector3(2666.0, y2 + 0.3, -1.95), Vector3(1.9, 0.12, 0.7), Color("5a6a5a"))
	d2.box(Vector3(2666.0, y2 + 0.4, -1.95), Vector3(1.6, 0.1, 0.62), Color("8a443c"))
	d2.box(Vector3(2665.2, y2 + 0.46, -1.95), Vector3(0.4, 0.12, 0.4), Color("e8e4d8"))
	for dx in [-0.9, 0.9]:
		d2.box(Vector3(2666.0 + dx, y2 + 0.15, -1.95), Vector3(0.05, 0.3, 0.6), D.IRON)
	d2.box(Vector3(2672.4, y2 + 1.8, -2.3), Vector3(0.36, 0.3, 0.1), Color("2a2a2a"))      # headphones
	d2.box(Vector3(2667.0, y2 + 2.5, -2.33), Vector3(0.7, 0.85, 0.04), Color("c8a65a"))
	d2.box(Vector3(2667.0, y2 + 2.5, -2.3), Vector3(0.58, 0.72, 0.02), Color("6f7a8a"))
	d2.cyl(Vector3(2654.4, y2 + 0.98, -1.4), 0.05, 0.14, Color("c9a24a"), false)
	d2.cyl(Vector3(2655.2, y2 + 1.0, -1.4), 0.08, 0.18, Color("7a9a5a"), false)
	# the cab: a thermos and binoculars on the console, the logbook
	var yc: float = ZoneLetiste.FLOOR_Y[3]
	d2.cyl(Vector3(2667.0, yc + 1.25, -1.9), 0.07, 0.32, Color("3f6f8f"), false)
	for dz in [-0.06, 0.06]:
		d2.cyl(Vector3(2669.2, yc + 1.16, -1.85 + dz), 0.05, 0.16, Color("2a2a2a"))
	d2.box(Vector3(2670.6, yc + 1.12, -1.9), Vector3(0.4, 0.04, 0.3), Color("2f4a7a"))
	Life.finish(d2)

# ------------------------------------------------------------ round 6: the airfield's far side
# The strip ended in an empty mown plain up to the hills. Now a tree line closes it, with the farm's barns and silo, a water tower,
# a power line and two old Čmeláks parked at the far end of the runway.
static func _airfield_backdrop(k: Part2Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2790
	var d := Life.chunk(k, "P3AirfieldBackdrop")
	var x := 2548.0
	while x < 2850.0:
		var z := -58.0 - rng.randf_range(0.0, 9.0)
		d.prop(["oak", "pine", "oak2", "pine2"][rng.randi() % 4], Vector3(x, 0.0, z), rng.randf_range(2.4, 3.3), rng.randf_range(0.0, 360.0), false, false)
		x += rng.randf_range(6.0, 11.0)
	# the farm's barns and silo behind the runway
	# (the two plain boxes of the farm are LetisteSite._farm now: a cowshed and a barn with gabled roofs)
	if k.prop("silo", Vector3(2645.0, 0.0, -52.0), 0.95, 0.0, false, true) == null:
		d.cyl(Vector3(2645.0, 6.0, -52.0), 2.4, 12.0, Color("b8b4a8"), false)
		d.cyl(Vector3(2645.0, 12.4, -52.0), 2.5, 0.8, Color("8a8f96"), false)
	# the water tower
	if k.prop("water_tower", Vector3(2760.0, 0.0, -54.0), 0.8, 0.0, false, true) == null:
		for dx in [-1.6, 1.6]:
			for dz in [-1.6, 1.6]:
				d.box(Vector3(2760.0 + dx, 6.0, -54.0 + dz), Vector3(0.3, 12.0, 0.3), Color("6e7470"))
		d.cyl(Vector3(2760.0, 14.0, -54.0), 3.0, 4.0, Color("c9c4b4"), false)
		d.label("JZD", Vector3(2760.0, 14.2, -50.95), 120, 0.01, Color("8a2a24"), Color("c9c4b4"))
	# the power line along the back fence
	var px := 2560.0
	while px < 2840.0:
		PowerLines.pole(d, px, -46.0, 9.0)
		if px + 36.0 < 2840.0:
			PowerLines.span(d, px, px + 36.0, -46.0, 9.0)
		px += 36.0
	Life.finish(d)
	for i in 2:      # one Čmelák on the loading pad's second stand (LetisteSite), one left out on the runway when they came
		var pl := k.prop("cmelak", [Vector3(2642.0, 0.1, -20.0), Vector3(2716.0, 0.07, -35.0)][i], 1.3, [180.0, 205.0][i], false, false)
		if pl:
			Art.cmelak_blade(pl)
		if pl:
			pl.position.y += -_lowest(pl)

# ------------------------------------------------------------ pieces
# Height of a placed model's lowest point above its own origin (world units, with the model's scale).
static func _lowest(n: Node3D) -> float:
	var low := INF
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)      # a single-mesh model is unwrapped down to the mesh itself
	for mi: MeshInstance3D in meshes:
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != n:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var b: AABB = xf * mi.get_aabb()
		low = minf(low, b.position.y)
	return 0.0 if low == INF else low * n.scale.y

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
		var px := clampf(x0 + 1.0 + i * (x1 - x0 - 2.0) / 9.0 + rng.randf_range(-0.5, 0.5), x0, x1)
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
	if d.prop("high_seat", p, 1.0, -90.0, false, false) != null:      # the Tripo posed; the boxes below are the fallback
		return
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
			var lx := p.x - 1.0 + i * 0.5 + row * 0.25
			var ground_delta := _y(lx, p.z) - _y(p.x, p.z)
			var across := D.Nature.across_slope(lx, p.z, 4.2, D._amp) if D._amp > 0.0 else Vector2.ZERO      # lies along the slope across z
			var log := d.cyl(Vector3(lx, p.y + ground_delta + 0.25 + row * 0.42, p.z), 0.24, 4.2, Color("7a5e40"), false)
			log.rotation_degrees = Vector3(90.0 - across.y, 0, 0)
			var tip := Vector3(0, sin(deg_to_rad(across.y)), cos(deg_to_rad(across.y))) * 2.11
			d.cyl(log.position + tip, 0.22, 0.02, Color("c9a870"), false).rotation_degrees.x = 90.0 - across.y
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
