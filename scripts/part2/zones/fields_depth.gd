extends RefCounted
# Deep farmland behind the field route, built once per frame (A before the turn, B after it)
# directly under the frame holder, so the frame trim never removes it: crop parcels in
# perspective (furrows run INTO the picture), grass baulks, poplar windbreaks, copses,
# straw stacks and round bales, two power lines, a village with lit windows and a church,
# distant ridges and two slowly working tractors with headlamps. Each 40 m stretch is one
# vertex-coloured batch (+ one small glow batch); no lights, colliders or shadows.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const Depth = preload("res://scripts/part2/zones/forest_depth.gd")
const Z_NEAR := -48.0
const Z_FAR := -152.0
const BANDS := [-48.0, -58.0, -69.0, -81.0, -95.0, -110.0, -127.0, -152.0]
# base colour, row colour, rows run along z (true) or x (false)
const CROPS := [
	[Color("b39a52"), Color("c9ad62"), false],   # wheat
	[Color("6c4a35"), Color("553828"), true],    # ploughed
	[Color("4e6b36"), Color("618040"), true],    # beet
	[Color("c2ac3c"), Color("d4bf52"), false],   # rapeseed
	[Color("6c8946"), Color("7c9850"), false],   # meadow
	[Color("a48f57"), Color("8c7a48"), true],    # stubble
]
const BAULK := Color("5b7a3c")
const POPLAR := [Color("3d5a33"), Color("47663a"), Color("344f2d")]
const CROWN := [Color("4c6d38"), Color("5a7b40"), Color("3f5e33")]
const STRAW := [Color("c3a45c"), Color("ad9150"), Color("b89a55")]
const WALLS := [Color("b8a58e"), Color("a99c8c"), Color("c3b59c"), Color("9d9488")]
const ROOFS := [Color("7a4036"), Color("6b4b41"), Color("824a3b")]
const LAMP := Color("ffc879")

static func build(parent: Node3D, x0: float, x1: float, second: bool) -> void:
	var root := Node3D.new()
	root.name = "FieldsDepthB" if second else "FieldsDepthA"
	parent.add_child(root)
	var start := floorf(x0 / 40.0) * 40.0
	var x := start
	while x < x1:
		_chunk(root, x, x + 40.0, second)
		x += 40.0
	_village(root, 1405.0 if not second else 1500.0, second)
	for i in 2:
		_tractor(root, Vector3((1380.0 if not second else 1470.0) + i * 55.0, 0, -74.0 - i * 14.0), i, second)
	if not second:
		_front(root, 1280.0, 1480.0)
	# Warm evening haze at the horizon, one card per frame.
	var haze := Batch.new(7)
	haze.card(x0 - 60, x1 + 60, -1.0, 9.0, -118.0, Color(0.93, 0.52, 0.42, 0.22), Color(0.93, 0.52, 0.42, 0.0))
	haze.card(x0 - 30, x1 + 30, -1.0, 4.0, -70.0, Color(0.85, 0.55, 0.50, 0.12), Color(0.85, 0.55, 0.50, 0.0))
	haze.commit(root, "HorizonHaze", "haze")

static func _chunk(root: Node3D, a: float, b: float, second: bool) -> void:
	var d := Batch.new(int(a) * 7 + (1 if second else 0))
	var g := Batch.new(int(a) * 13 + 5)
	# Ground under everything (below the route ground, so overlaps keep the old surfaces).
	d.quad(Vector3(a, -0.03, -38.0), Vector3(b, -0.03, -38.0), Vector3(b, -0.03, -185), Vector3(a, -0.03, -185), Color("5a7442"), Vector3((a + b) * 0.5, -1, -100))
	for band in BANDS.size() - 1:
		var z0: float = BANDS[band]
		var z1: float = BANDS[band + 1]
		# Parcels are 60–90 m long and offset per band, so they do not line up into columns.
		var width := 60.0 + (band % 3) * 15.0
		var offset := band * 23.0
		var p := floorf((a - offset) / width)
		while p * width + offset < b:
			var px0 := maxf(a, p * width + offset)
			var px1 := minf(b, (p + 1) * width + offset)
			var crop: Array = CROPS[int(absf(p * 7 + band * 3)) % CROPS.size()]
			_parcel(d, px0 + 0.4, px1 - 0.4, z0 - 0.4, z1 + 0.4, crop)
			p += 1
		# Grass baulk between bands, with a few bushes along it.
		_flat(d, a, b, z1 - 0.5, z1 + 0.5, 0.028, BAULK)
		for i in 2:
			if d.rng.randf() < 0.45:
				Depth.bush(d, Vector3(d.rng.randf_range(a, b), 0, z1), d.rng.randf_range(0.9, 1.6))
	# Poplar windbreak running into the depth at a fixed global spacing.
	for wx in range(int(ceilf((a - 37.0) / 160.0)), int(ceilf((b - 37.0) / 160.0))):
		var x := wx * 160.0 + 37.0
		var z := Z_NEAR - 2.0
		while z > -140.0:
			poplar(d, Vector3(x + d.rng.randf_range(-0.4, 0.4), 0, z), d.rng.randf_range(10, 14))
			z -= d.rng.randf_range(5.0, 7.0)
	# A cross windbreak along the route at the far back, with gaps.
	var x := a + d.rng.randf_range(0, 4)
	while x < b:
		if d.rng.randf() < 0.8:
			poplar(d, Vector3(x, 0, -104.0 + d.rng.randf_range(-1, 1)), d.rng.randf_range(11, 15))
		x += d.rng.randf_range(5, 8)
	# Copse (remízek) of round trees and shrubs on most stretches.
	if d.rng.randf() < 0.75:
		var c := Vector3(d.rng.randf_range(a + 6, b - 6), 0, d.rng.randf_range(-60, -95))
		for i in d.rng.randi_range(6, 10):
			tree(d, c + Vector3(d.rng.randf_range(-8, 8), 0, d.rng.randf_range(-5, 5)), d.rng.randf_range(5, 8.5))
		for i in 5:
			Depth.bush(d, c + Vector3(d.rng.randf_range(-10, 10), 0, d.rng.randf_range(-6, 6)), d.rng.randf_range(1, 1.8))
	# Straw stacks and a row of round bales.
	var s := Vector3(d.rng.randf_range(a + 5, b - 5), 0, d.rng.randf_range(-52, -88))
	stack(d, s, d.rng.randf_range(5, 8))
	if d.rng.randf() < 0.6:
		var bz := d.rng.randf_range(-50, -66)
		var bx := d.rng.randf_range(a + 4, b - 12)
		for i in d.rng.randi_range(3, 6):
			bale(d, Vector3(bx + i * d.rng.randf_range(2.4, 3.4), 0, bz + d.rng.randf_range(-1.5, 1.5)))
	# Low ridges at the horizon (the old horizon hills were dropped by the frame trim).
	for i in 2:
		var rx := d.rng.randf_range(a, b)
		var rh := d.rng.randf_range(7, 13)
		d.blob(Vector3(rx, -rh * 0.35, -178.0 - i * 9), Vector3(d.rng.randf_range(30, 45), rh, 14), Color("5c5070").lerp(Color("4a4560"), i), 9, 0.08)
	_powerlines(d, g, a, b, second)
	d.commit(root, "Stretch%d" % int(a))
	g.commit(root, "Lamps%d" % int(a), "glow")

# Playtest: during the camera turn at the crossroads the view swings over the hero's shoulder towards the near side of the road (+z), where the
# world used to end 12 m from the lane in a flat teal void. Frame A only (frame B is turned and never shows this side): the same farmland,
# mirrored to the near side - ground, parcels, baulks, poplars, copses and a ridge - out to the horizon.
static func _front(root: Node3D, x0: float, x1: float) -> void:
	var x := x0
	while x < x1:
		var a := x
		var b := x + 40.0
		var d := Batch.new(int(a) * 11 + 3)
		d.quad(Vector3(a, -0.06, 10.0), Vector3(b, -0.06, 10.0), Vector3(b, -0.06, 190.0), Vector3(a, -0.06, 190.0), Color("5a7442"), Vector3((a + b) * 0.5, -1, 100))
		for band in BANDS.size() - 1:
			var z_near: float = -BANDS[band] - 22.0
			var z_far: float = -BANDS[band + 1] - 22.0
			var width := 55.0 + (band % 3) * 17.0
			var offset := band * 31.0 + 9.0
			var p := floorf((a - offset) / width)
			while p * width + offset < b:
				var px0 := maxf(a, p * width + offset)
				var px1 := minf(b, (p + 1) * width + offset)
				var crop: Array = CROPS[int(absf(p * 5 + band * 7)) % CROPS.size()]
				_parcel(d, px0 + 0.4, px1 - 0.4, z_far - 0.4, z_near + 0.4, crop)
				p += 1
			_flat(d, a, b, z_far - 0.5, z_far + 0.5, 0.028, BAULK)
			if d.rng.randf() < 0.5:
				Depth.bush(d, Vector3(d.rng.randf_range(a, b), 0, z_far), d.rng.randf_range(0.9, 1.6))
		# a windbreak across the view and a copse closer in
		var wx := a + d.rng.randf_range(0, 4)
		while wx < b:
			if d.rng.randf() < 0.8:
				poplar(d, Vector3(wx, 0, 96.0 + d.rng.randf_range(-1, 1)), d.rng.randf_range(11, 15))
			wx += d.rng.randf_range(5, 8)
		var c := Vector3(d.rng.randf_range(a + 6, b - 6), 0, d.rng.randf_range(40, 70))
		for i in d.rng.randi_range(5, 8):
			tree(d, c + Vector3(d.rng.randf_range(-8, 8), 0, d.rng.randf_range(-5, 5)), d.rng.randf_range(5, 8.5))
		for i in 4:
			Depth.bush(d, Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(16, 30)), d.rng.randf_range(1.0, 1.9))
		if d.rng.randf() < 0.6:
			stack(d, Vector3(d.rng.randf_range(a + 5, b - 5), 0, d.rng.randf_range(32, 60)), d.rng.randf_range(5, 8))
		for i in 2:
			var rh := d.rng.randf_range(8, 14)
			d.blob(Vector3(d.rng.randf_range(a, b), -rh * 0.35, 176.0 + i * 9), Vector3(d.rng.randf_range(30, 45), rh, 14), Color("5c5070").lerp(Color("4a4560"), i), 9, 0.08)
		d.commit(root, "FrontStretch%d" % int(a))
		x = b

static func _flat(d: Batch, x0: float, x1: float, z0: float, z1: float, y: float, col: Color) -> void:
	d.quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), col, Vector3((x0 + x1) * 0.5, y - 1, (z0 + z1) * 0.5))

static func _parcel(d: Batch, x0: float, x1: float, z0: float, z1: float, crop: Array) -> void:
	_flat(d, x0, x1, z0, z1, 0.008, crop[0])
	var row: Color = crop[1]
	if crop[2]:
		# Rows along z converge towards the horizon: the strongest depth cue we have.
		var x := x0 + 0.6
		while x < x1:
			_flat(d, x, minf(x + 0.45, x1), z0, z1, 0.018, row)
			x += 1.5
	else:
		var z := z0 - 0.8
		while z > z1:
			_flat(d, x0, x1, z, z - 0.5, 0.018, row)
			z -= 2.2

static func poplar(d: Batch, p: Vector3, h: float, tint := Color(0, 0, 0, 0)) -> void:
	d.frustum(p, 0.22, 0.14, h * 0.3, Color("4a3f35"), 5, Vector3.UP, false)
	var col: Color = POPLAR[d.rng.randi() % 3] if tint.a == 0.0 else tint.lightened(d.rng.randf_range(0, 0.08))
	d.blob(p + Vector3(0, h * 0.58, 0), Vector3(h * 0.12, h * 0.42, h * 0.12), col, 7, 0.22)

static func tree(d: Batch, p: Vector3, h: float) -> void:
	d.frustum(p, 0.28, 0.18, h * 0.5, Color("4d4036"), 5, Vector3.UP, false)
	var r := h * d.rng.randf_range(0.3, 0.4)
	d.blob(p + Vector3(0, h * 0.62, 0), Vector3(r, r * 0.85, r), CROWN[d.rng.randi() % 3], 7, 0.22)
	d.blob(p + Vector3(r * 0.4, h * 0.8, d.rng.randf_range(-0.5, 0.5)), Vector3(r * 0.6, r * 0.55, r * 0.6), CROWN[d.rng.randi() % 3].lightened(0.06), 6, 0.2)

static func stack(d: Batch, p: Vector3, length: float) -> void:
	var col: Color = STRAW[d.rng.randi() % 3]
	d.box(p + Vector3(0, 1.4, 0), Vector3(length, 2.8, 4.0), col)
	d.roof(p + Vector3(0, 2.8, 0), Vector3(length + 0.2, 1.6, 4.3), col.lightened(0.08))

static func bale(d: Batch, p: Vector3) -> void:
	d.frustum(p + Vector3(0, 0.75, -0.6), 0.75, 0.75, 1.2, STRAW[d.rng.randi() % 3], 8, Vector3.BACK, true, Color("d6bd78"))

static func _pylon(d: Batch, p: Vector3, h: float) -> void:
	var steel := Color("5d5a62")
	d.frustum(p, 1.3, 0.25, h, steel, 4, Vector3.UP, false)
	d.box(p + Vector3(0, h * 0.82, 0), Vector3(7.0, 0.3, 0.3), steel)
	d.box(p + Vector3(0, h * 0.64, 0), Vector3(5.0, 0.25, 0.25), steel)

static func _wire(d: Batch, a: Vector3, b: Vector3) -> void:
	# Two straight pieces with a sag at the middle; thick enough to survive at 100 m.
	var m := (a + b) * 0.5 - Vector3(0, 1.2, 0)
	for seg in [[a, m], [m, b]]:
		var u: Vector3 = seg[0]
		var v: Vector3 = seg[1]
		var dir := v - u
		var basis := Basis(Quaternion(Vector3.UP, dir.normalized()))
		d.box((u + v) * 0.5, Vector3(0.09, dir.length(), 0.09), Color("3d3a45"), 0.0, basis)

static func _powerlines(d: Batch, g: Batch, a: float, b: float, second: bool) -> void:
	# High-voltage line along the route at the back: pylons every 60 m (global grid).
	var x := ceilf(a / 60.0) * 60.0 + 10.0
	while x < b:
		var p := Vector3(x, 0, -120)
		_pylon(d, p, 22)
		for dx in [-3.2, 0.0, 3.2]:
			var y := 22 * (0.82 if dx != 0.0 else 0.64)
			_wire(d, p + Vector3(dx, y, 0), Vector3(x + 60 + dx, y, -120))
		x += 60.0
	# Village line on wooden poles running INTO the picture, one per frame.
	var lx := 1396.0 if not second else 1522.0
	if lx >= a and lx < b:
		var z := Z_NEAR - 6.0
		while z > -128.0:
			d.frustum(Vector3(lx, 0, z), 0.16, 0.12, 8.5, Color("6a5747"), 5, Vector3.UP, false)
			d.box(Vector3(lx, 8.1, z), Vector3(1.8, 0.16, 0.16), Color("51494b"))
			for dx in [-0.8, 0.8]:
				_wire(d, Vector3(lx + dx, 8.2, z), Vector3(lx + dx, 8.2, z - 18.0))
			z -= 18.0

static func _village(root: Node3D, cx: float, second: bool) -> void:
	var d := Batch.new(77 if second else 33)
	var g := Batch.new(78)
	var z := -142.0
	for i in 14:
		var x := cx + (i - 7) * 7.5 + d.rng.randf_range(-1.5, 1.5)
		var hz := z + d.rng.randf_range(-6, 4)
		var w := d.rng.randf_range(6, 9)
		var h := d.rng.randf_range(3.2, 5)
		d.box(Vector3(x, h * 0.5, hz), Vector3(w, h, 6), WALLS[i % 4])
		d.roof(Vector3(x, h, hz), Vector3(w + 0.6, d.rng.randf_range(2.4, 3.4), 6.6), ROOFS[i % 3])
		if d.rng.randf() < 0.7:
			g.box(Vector3(x + d.rng.randf_range(-w * 0.3, w * 0.3), h * 0.55, hz + 3.02), Vector3(1.0, 0.9, 0.06), LAMP)
		if i % 3 == 0:
			tree(d, Vector3(x + w * 0.6, 0, hz + 5), d.rng.randf_range(6, 8))
	# Church with a tower and an onion-less spire; the panel block of the JZD flats next to it.
	var c := Vector3(cx + 4, 0, -150)
	d.box(c + Vector3(0, 4, 0), Vector3(12, 8, 7), Color("d4c8ae"))
	d.roof(c + Vector3(0, 8, 0), Vector3(12.6, 4, 7.6), Color("5e4a46"))
	d.box(c + Vector3(-7.5, 8, 0), Vector3(3.6, 16, 3.6), Color("dccfb4"))
	d.frustum(c + Vector3(-7.5, 16, 0), 2.6, 0.0, 9, Color("4f5d5b"), 4)
	g.box(c + Vector3(-7.5, 13.5, 1.83), Vector3(1.1, 1.1, 0.05), Color("f2dfa8"))
	var pb := Vector3(cx - 40, 0, -146)
	d.box(pb + Vector3(0, 7, 0), Vector3(26, 14, 8), Color("b0aa9a"))
	d.box(pb + Vector3(0, 14.2, 0), Vector3(26.4, 0.4, 8.4), Color("6c6863"))
	for fl in 4:
		for wi in 8:
			if d.rng.randf() < 0.45:
				g.box(pb + Vector3(-11 + wi * 3.1, 2.2 + fl * 3.2, 4.03), Vector3(1.3, 1.0, 0.05), LAMP)
	d.commit(root, "Village")
	g.commit(root, "VillageWindows", "glow")

# A small box-built tractor ploughing back and forth; its two lamps light the furrows.
static func _tractor(root: Node3D, p: Vector3, i: int, second: bool) -> void:
	var node := Node3D.new()
	node.name = "DistantTractor%d" % i
	node.position = p
	root.add_child(node)
	var d := Batch.new(900 + i)
	var paint := Color("a8443a") if i == 0 else Color("3f6f8f")
	d.box(Vector3(0, 1.1, 0), Vector3(2.8, 0.9, 1.3), paint)
	d.box(Vector3(-0.6, 2.0, 0), Vector3(1.4, 1.3, 1.3), paint.darkened(0.15))
	d.box(Vector3(-0.6, 2.75, 0), Vector3(1.6, 0.12, 1.5), Color("2e2e33"))
	for side in [-0.75, 0.75]:
		d.frustum(Vector3(-0.8, 0.85, side - 0.2), 0.85, 0.85, 0.4, Color("26272b"), 8, Vector3.BACK, true, Color("8c8670"))
		d.frustum(Vector3(1.0, 0.5, side - 0.15), 0.5, 0.5, 0.3, Color("26272b"), 7, Vector3.BACK, true, Color("8c8670"))
	d.box(Vector3(-2.6, 0.5, 0), Vector3(1.6, 0.4, 2.6), Color("5a5550"))
	d.frustum(Vector3(0.6, 1.5, 0), 0.08, 0.06, 1.2, Color("2e2e33"), 4)
	d.commit(node, "Body")
	var g := Batch.new(4)
	for side in [-0.4, 0.4]:
		g.box(Vector3(1.42, 1.25, side), Vector3(0.06, 0.22, 0.28), Color("fff0c0"))
	g.commit(node, "Lamps", "glow")
	var beam := Batch.new(5)
	beam.patch(Vector3(4.8, 0.06, 0), Vector2(3.6, 1.6), Color(1.0, 0.86, 0.55, 0.22), 9)
	beam.commit(node, "LampPool", "shaft")
	# Out and back along x; turns by flipping (from 100 m nobody sees the U-turn).
	if node.is_inside_tree():
		_drive(node, p, i)
	else:
		node.ready.connect(func(): _drive(node, p, i))

static func _drive(node: Node3D, p: Vector3, i: int) -> void:
	var tw := node.create_tween().set_loops()
	var span := 22.0 + i * 6.0
	tw.tween_property(node, "position:x", p.x + span, 26.0 + i * 5.0)
	tw.tween_callback(func(): node.rotation.y = PI)
	tw.tween_property(node, "position:x", p.x, 26.0 + i * 5.0)
	tw.tween_callback(func(): node.rotation.y = 0.0)
