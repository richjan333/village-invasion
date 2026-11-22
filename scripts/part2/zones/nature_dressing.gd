extends RefCounted
# Organic ground + instanced Tripo vegetation for the fields, the forest and the farm verges.
# Keeps the z=0 travel lane (|z| < Nature.LANE) free of everything; positions follow Nature.height().
const Nature = preload("res://scripts/part2/zones/nature.gd")
const JUNCTION_X := 1450.0
const AMP_F := 0.85   # field undulation (m)
const AMP_W := 1.0    # forest undulation (m)
# The dirt tracks, painted into the terrain shader (Nature.ground_material) so they follow the bumps.
const FIELD_PATH := {"color": Color("9a8860"), "z": 0.0, "half": 2.4, "ruts": [-1.35, 1.05], "rut_color": Color("72634a"), "mid_color": Color("7d8c47"), "mid_z": -0.15}
const FOREST_PATH := {"color": Color("6f5a44"), "z": -0.6, "half": 2.7, "ruts": [-1.85, 0.8], "rut_color": Color("3e3226"), "forest": 1.0}      # earth brown with needles, moss and roots (was a grey gravel colour)

# Part 3's field and forest roads: the same track in the road's own colour.
static func road_path(color: Color, forest := 0.0) -> Dictionary:
	return {"color": color, "z": -0.6, "half": 2.7, "ruts": [-1.85, 0.8], "rut_color": Color("5f5142") if forest == 0.0 else Color("45372a"), "forest": forest}

static func _holder(k: Part2Kit, title: String) -> Node3D:
	var n := Node3D.new()
	n.name = title
	k.root.add_child(n)
	return n

static func _tint(rng: RandomNumberGenerator, base: Color, spread := 0.12) -> Color:
	var v := 1.0 + rng.randf_range(-spread, spread)
	return Color(base.r * v * (1.0 + rng.randf_range(-0.05, 0.05)), base.g * v, base.b * v * (1.0 + rng.randf_range(-0.05, 0.05)))

# ---------------------------------------------------------------- fields
static func field_colorer() -> Callable:
	var greens := [Color("5f8040"), Color("78954a"), Color("6b8a3d"), Color("86a051")]
	var golds := [Color("a79a52"), Color("b8a55a")]
	var earth := Color("6e5a3c")
	return func(x: float, z: float, h: float) -> Color:
		var big := Nature._n().get_noise_2d(x * 1.7 + 50.0, z * 2.4)
		var warp := Nature._n().get_noise_2d(x * 0.5, z * 0.5) * 3.0
		var stripe := 0.5 + 0.5 * sin((z + warp) * 1.5)
		var c: Color = greens[0].lerp(greens[1], stripe)
		c = c.lerp(greens[3], clampf(big * 1.6, 0.0, 1.0))
		c = c.lerp(golds[0], clampf(-big * 1.9 - 0.15, 0.0, 0.8))
		if h < -0.16:
			c = c.lerp(earth, 0.45)
		if z > Nature.LANE:
			c = c.lerp(Color("769244"), 0.5)
		return c

# The 100 x 100 m junction patch (frame-local coordinates, centred on x = 1450): same terrain as the fields on both sides.
static func junction(k: Part2Kit) -> void:
	Nature.ridge = 2.2
	Nature.ridge_far = 47.0
	Nature.cross_x = JUNCTION_X
	Nature.terrain(k.root, -50.0, 50.0, -48.5, 12.0, field_colorer(), AMP_F, 1.0, -0.04, "JunctionTerrain", 25.0, JUNCTION_X)
	Nature.cross_x = -1.0

static func fields(k: Part2Kit, x0: float, x1: float, clue_x: float, path := FIELD_PATH, continuation := false) -> void:      # continuation: the stretch carries on fields that already stand (no new meadow growing in)
	var root := _holder(k, "NatureFields")
	Nature.ridge = 2.2
	Nature.ridge_far = 47.0
	var greens := [Color("5f8040"), Color("78954a"), Color("6b8a3d"), Color("86a051")]
	var golds := [Color("a79a52"), Color("b8a55a")]
	var earth := Color("6e5a3c")
	var colorer := field_colorer()
	var _unused := func(x: float, z: float, h: float) -> Color:
		var big := Nature._n().get_noise_2d(x * 1.7 + 50.0, z * 2.4)
		var warp := Nature._n().get_noise_2d(x * 0.5, z * 0.5) * 3.0
		# soft furrows running along x, bending with the terrain
		var stripe := 0.5 + 0.5 * sin((z + warp) * 1.5)
		var c: Color = greens[0].lerp(greens[1], stripe)
		c = c.lerp(greens[3], clampf(big * 1.6, 0.0, 1.0))
		c = c.lerp(golds[0], clampf(-big * 1.9 - 0.15, 0.0, 0.8))
		if h < -0.16:
			c = c.lerp(earth, 0.45)
		# verge in front of the lane stays a bit lighter and meadow-like
		if z > Nature.LANE:
			c = c.lerp(Color("769244"), 0.5)
		return c
	Nature.terrain(root, x0, x1, -48.5, 12.0, colorer, AMP_F, 1.0, -0.04, "FieldsTerrain", 20.0, 0.0, path)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301
	var grass_tint := Color("ffffe0") * 1.5
	for start in range(int(x0), int(x1), 20):
		var end := minf(start + 20.0, x1)
		var g: Array[Transform3D] = []
		var gt := PackedColorArray()
		var b: Array[Transform3D] = []
		var bt := PackedColorArray()
		var t: Array[Transform3D] = []
		var tt := PackedColorArray()
		var dead: Array[Transform3D] = []
		# --- grass tufts: dense on the verges, scattered over the field
		for i in 130:
			var x := rng.randf_range(start, end)
			var z: float
			var r := rng.randf()
			if r < 0.45:
				z = rng.randf_range(3.3, 9.5)
			elif r < 0.75:
				z = -rng.randf_range(3.3, 9.0)
			else:
				z = -rng.randf_range(9.0, 44.0)
			if absf(x - JUNCTION_X) < 4.2 and z < 0.0:
				continue
			if z < 0.0 and z > -14.0 and absf(x - clue_x) < 15.0:
				continue
			var h := rng.randf_range(0.5, 1.05) * (0.75 if z > 0.0 else 1.0)
			# the meadow grows in over the first 30 m after the factory slab instead of starting at full height
			var grow := 1.0 if continuation else smoothstep(x0 - 2.0, x0 + 30.0, x)
			if z > -10.0 and fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0) > 0.2 + grow * 0.8:
				continue
			h *= lerpf(0.55, 1.0, grow)
			var grass_transform := Nature.xform(Vector3(x, Nature.height(x, z, AMP_F) - 0.02, z), rng.randf() * TAU, h * rng.randf_range(0.9, 1.4), h)
			var grass_color := _tint(rng, grass_tint if rng.randf() > 0.25 else Color("fff0b0") * 1.5)
			if "--no-meadow" in OS.get_cmdline_user_args() or x < 1368.0 or x >= 1748.0 or absf(z) > 9.0:
				g.append(grass_transform)
				gt.append(grass_color)
		# --- shrubs along the baulks
		for i in 5:
			var x := rng.randf_range(start, end)
			var z := -rng.randf_range(14.0, 15.0) if i % 2 == 0 else -rng.randf_range(21.0, 26.0)
			if absf(x - JUNCTION_X) < 6.0:
				continue
			var s := rng.randf_range(0.9, 1.7)
			b.append(Nature.xform(Vector3(x, Nature.height(x, z, AMP_F) - 0.03, z), rng.randf() * TAU, s * 1.3, s))
			bt.append(_tint(rng, Color("e8f2cf")))
		# --- little copses behind the baulks: oaks with a dead tree among them
		for c in 1:
			var cx := rng.randf_range(start + 6, end - 6)
			if absf(cx - JUNCTION_X) < 12.0:
				continue
			var cz := -rng.randf_range(28.0, 42.0)
			for i in rng.randi_range(3, 5):
				var x := cx + rng.randf_range(-7, 7)
				var z := cz + rng.randf_range(-4, 4)
				var s := rng.randf_range(5.5, 8.5)
				var tr := Nature.xform(Vector3(x, Nature.height(x, z, AMP_F) - 0.05, z), rng.randf() * TAU, s * rng.randf_range(0.9, 1.15), s)
				if i == 0 and rng.randf() < 0.5:
					dead.append(tr)
				else:
					t.append(tr)
					tt.append(_tint(rng, [Color("ffffff"), Color("f3e6a8"), Color("d9efb0")][rng.randi() % 3], 0.1))
			# bushes around the copse
			for i in 4:
				var x := cx + rng.randf_range(-9, 9)
				var z := cz + rng.randf_range(-3, 5)
				var s := rng.randf_range(1.0, 1.9)
				b.append(Nature.xform(Vector3(x, Nature.height(x, z, AMP_F) - 0.03, z), rng.randf() * TAU, s * 1.4, s))
				bt.append(_tint(rng, Color("e8f2cf")))
		Nature.scatter(root, "grass", g, gt, "Trava_%d" % start, 0.09)
		Nature.scatter(root, "bush", b, bt, "Kere_%d" % start, 0.02)
		Nature.scatter(root, "tree_oak", t, tt, "Stromy_%d" % start, 0.02)
		Nature.scatter(root, "tree_dead", dead, PackedColorArray(), "Suche_%d" % start, 0.0)

# ---------------------------------------------------------------- forest
static func forest(k: Part2Kit, x0: float, x1: float, path := FOREST_PATH, blend_end := false, z_back := -36.0) -> void:
	var root := _holder(k, "NatureForest")
	Nature.ridge = 1.6
	Nature.ridge_far = 34.0
	var field_c := field_colorer()
	var colorer := func(x: float, z: float, h: float) -> Color:
		var big := Nature._n().get_noise_2d(x * 2.2 + 11.0, z * 2.2)
		var c := Color("30443a").lerp(Color("435c4a"), clampf(big * 1.5 + 0.4, 0.0, 1.0))
		c = c.lerp(Color("5a4a34"), clampf(-big * 2.0 - 0.1, 0.0, 0.7))        # needle / earth patches
		c = c.lerp(Color("557a48"), clampf(Nature._n().get_noise_2d(x * 3.1, z * 3.1 + 40.0) * 2.0 - 0.3, 0.0, 0.6))   # moss
		if h < -0.12:
			c = c.darkened(0.2)
		var pond := Nature.pond_mask(x, z)      # (only the part-3 forest has one) wet dark mud around and under the water
		if pond > 0.0:
			c = c.lerp(Color("26332c"), clampf(pond * 1.6, 0.0, 0.85))
		# the floor fades into the field colour over the first (and, in part 3, the last) 16 m: no hard colour step across the lane where the zones meet
		var t := 1.0 - (x - x0) / 16.0
		if blend_end:
			t = maxf(t, 1.0 - (x1 - x) / 16.0)
		if t > 0.0:
			c = c.lerp(field_c.call(x, z, h), smoothstep(0.0, 1.0, t))
		return c
	Nature.terrain(root, x0, x1, z_back, 12.0, colorer, AMP_W, 1.0, -0.05, "ForestTerrain", 40.0, 0.0, path)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7402
	var dark := Color("c8f0d8") * 1.6
	for start in range(int(x0), int(x1), 40):
		var end := minf(start + 40.0, x1)
		var g: Array[Transform3D] = []
		var gt := PackedColorArray()
		var b: Array[Transform3D] = []
		var bt := PackedColorArray()
		var t: Array[Transform3D] = []
		var tt := PackedColorArray()
		var dead: Array[Transform3D] = []
		var dt := PackedColorArray()
		for i in 300:
			var x := rng.randf_range(start, end)
			var z := rng.randf_range(3.3, 9.0) if rng.randf() < 0.55 else -rng.randf_range(3.3, 16.0)
			var h := rng.randf_range(0.4, 0.9) * (0.7 if z > 0.0 else 1.1)
			g.append(Nature.xform(Vector3(x, Nature.height(x, z, AMP_W) - 0.02, z), rng.randf() * TAU, h * rng.randf_range(0.9, 1.4), h))
			gt.append(_tint(rng, Color("d8f0c0") * 1.7 if rng.randf() > 0.2 else Color("e8d8a0") * 1.5))
		for i in 11:
			var x := rng.randf_range(start, end)
			var z := rng.randf_range(4.5, 8.5) if i % 3 == 0 else -rng.randf_range(4.0, 14.0)
			var s := rng.randf_range(0.7, 1.2) if z > 0.0 else rng.randf_range(1.0, 1.8)
			if z > 1.5 and z <= 12.0:
				z = -z
			b.append(Nature.xform(Vector3(x, Nature.height(x, z, AMP_W) - 0.03, z), rng.randf() * TAU, s * 1.3, s))
			bt.append(_tint(rng, dark))
		# no oaks in the forest: the tall conifers are the pine rows (zone_forest.gd) and the spruce depth layers
		Nature.scatter(root, "grass", g, gt, "Trava_%d" % start, 0.05)
		Nature.scatter(root, "bush", b, bt, "Kere_%d" % start, 0.015)

# ---------------------------------------------------------------- farm verges (the yard floor stays concrete)
static func jzd(k: Part2Kit, x0: float, x1: float) -> void:
	var root := _holder(k, "NatureJzd")
	Nature.ridge = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7503
	for start in range(int(x0), int(x1), 40):
		var end := minf(start + 40.0, x1)
		var g: Array[Transform3D] = []
		var gt := PackedColorArray()
		var b: Array[Transform3D] = []
		var bt := PackedColorArray()
		var t: Array[Transform3D] = []
		var tt := PackedColorArray()
		var entrance_boost := 2.6 if start < 1850 else 1.0      # the first screens of the farm are the greenest
		for i in int(110 * entrance_boost):
			var x := rng.randf_range(start, end)
			var z := rng.randf_range(3.6, 10.5) if rng.randf() < 0.65 or start >= 1850 else -rng.randf_range(3.6, 6.5)
			var h := rng.randf_range(0.45, 0.95)
			g.append(Nature.xform(Vector3(x, 0.0, z), rng.randf() * TAU, h * rng.randf_range(0.9, 1.4), h))
			gt.append(_tint(rng, Color("e0f0c0") * 1.6 if rng.randf() > 0.3 else Color("f0dc9c") * 1.5))
		for i in int(5 * entrance_boost):
			var x := rng.randf_range(start, end)
			var s := rng.randf_range(0.8, 1.4)
			b.append(Nature.xform(Vector3(x, -0.02, rng.randf_range(6.5, 10.0)), rng.randf() * TAU, s * 1.3, s))
			bt.append(_tint(rng, Color("dfeac4") * 1.5))
		for i in 2:
			var x := rng.randf_range(start, end)
			var z := -rng.randf_range(46.0, 62.0)
			var s := rng.randf_range(7.0, 11.0)
			t.append(Nature.xform(Vector3(x, -0.05, z), rng.randf() * TAU, s, s))
			tt.append(_tint(rng, Color("e8e0b0") * 1.4, 0.12))
		Nature.scatter(root, "grass", g, gt, "Trava_%d" % start, 0.07)
		Nature.scatter(root, "bush", b, bt, "Kere_%d" % start, 0.02)
		Nature.scatter(root, "tree_oak", t, tt, "Stromy_%d" % start, 0.02)
