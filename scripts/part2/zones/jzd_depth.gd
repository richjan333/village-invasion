extends RefCounted
# The farm behind and in front of the yard: a machine shed with a combine, a wooden barn,
# a lit cowshed row, a water tower, bale stacks, hay racks, a muck heap, paddock fences,
# a poplar line and lamp posts at the back; wet puddles on the apron and a grassy verge in
# front (the finale camera pulls back to 21 m and used to see the end of the world there).
# Per 44 m stretch: one solid batch, one glow batch, one wet-sheen batch. No lights or colliders.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const Depth = preload("res://scripts/part2/zones/forest_depth.gd")
const Fields = preload("res://scripts/part2/zones/fields_depth.gd")
const CONCRETE := Color("7e867f")
const WOOD := Color("6b4f3c")
const DARK_WOOD := Color("4b3a30")
const TIN := Color("56606a")
const RED := Color("8a3f37")
const LAMP := Color("ffc879")
const STRAW := [Color("c3a45c"), Color("ad9150"), Color("b89a55")]

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	var a := x0
	var i := 0
	while a < x1:
		var b := minf(a + 44.0, x1)
		var root := Node3D.new()
		root.name = "JzdDepth%d" % i
		k.root.add_child(root)
		var d := Batch.new(3300 + i)
		var g := Batch.new(3400 + i)
		var w := Batch.new(3500 + i)
		_back(d, g, a, b)
		_front(d, w, a, b)
		d.commit(root, "Farm")
		g.commit(root, "Lamps", "glow")
		w.commit(root, "Puddles", "haze")
		a = b
		i += 1
	# Pieces placed by hand (each in the stretch it belongs to, for culling).
	_landmarks(k)

static func _back(d: Batch, g: Batch, a: float, b: float) -> void:
	# Ground beyond the yard slab, poplars and lamp posts on the back road.
	d.quad(Vector3(a, -0.03, -40), Vector3(b, -0.03, -40), Vector3(b, -0.03, -95), Vector3(a, -0.03, -95), Color("3c4640"), Vector3((a + b) * 0.5, -1, -60))
	d.box(Vector3((a + b) * 0.5, 0.0, -51.5), Vector3(b - a, 0.04, 4.5), Color("6c6a5d"))
	var x := a + d.rng.randf_range(0, 3)
	while x < b:
		if d.rng.randf() < 0.85:
			Fields.poplar(d, Vector3(x, 0, -58 + d.rng.randf_range(-1.5, 1.5)), d.rng.randf_range(11, 16), Color("26392b"))
		x += d.rng.randf_range(4.5, 7)
	var lx := ceilf(a / 22.0) * 22.0
	while lx < b:
		d.frustum(Vector3(lx, 0, -49), 0.12, 0.09, 6.5, Color("3a3f45"), 5, Vector3.UP, false)
		d.box(Vector3(lx, 6.5, -49.5), Vector3(0.12, 0.12, 1.2), Color("3a3f45"))
		g.box(Vector3(lx, 6.35, -50.0), Vector3(0.3, 0.18, 0.5), LAMP)
		lx += 22.0

static func _front(d: Batch, w: Batch, a: float, b: float) -> void:
	# Grass verge with a ditch beyond the concrete apron, all below 0.5 m.
	d.quad(Vector3(a, 0.006, 8.0), Vector3(b, 0.006, 8.0), Vector3(b, 0.006, 32.0), Vector3(a, 0.006, 32.0), Color("4b5a45"), Vector3((a + b) * 0.5, -1, 15))
	d.quad(Vector3(a, 0.016, 11.2), Vector3(b, 0.016, 11.2), Vector3(b, 0.016, 12.6), Vector3(a, 0.016, 12.6), Color("3f4b42"), Vector3((a + b) * 0.5, -1, 12))
	for i in 26:
		var p := Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(8.3, 20))
		for blade in 3:
			d.frustum(p + Vector3(blade * 0.1 - 0.1, 0, 0), 0.06, 0.0, d.rng.randf_range(0.2, 0.45), Color("4f6343").lerp(Color("66724c"), d.rng.randf()), 3, Vector3(blade * 0.35 - 0.35, 1, 0).normalized(), false)
	for i in 3:
		Depth.bush(d, Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(14, 19)), d.rng.randf_range(0.5, 0.8))
	# Puddles on the apron and in the yard ruts: they mirror the lamps and the dusk sky.
	for i in 5:
		w.patch(Vector3(d.rng.randf_range(a + 1, b - 1), 0.07 + i * 0.001, d.rng.randf_range(2.3, 6.8)), Vector2(d.rng.randf_range(0.8, 2.0), d.rng.randf_range(0.35, 0.8)), Color(0.55, 0.64, 0.82, 0.17), 9)
	for i in 2:
		w.patch(Vector3(d.rng.randf_range(a + 1, b - 1), 0.05, d.rng.randf_range(-3.2, -6)), Vector2(d.rng.randf_range(1.0, 2.2), d.rng.randf_range(0.4, 0.7)), Color(0.55, 0.64, 0.82, 0.15), 9)
	# A low stack of spare fence planks in the grass.
	var t := Vector3(d.rng.randf_range(a + 3, b - 3), 0, d.rng.randf_range(9, 11))
	for i in 3:
		d.box(t + Vector3(d.rng.randf_range(-0.2, 0.2), 0.06 + i * 0.1, 0), Vector3(3.2, 0.09, 0.3), WOOD.lightened(i * 0.05), d.rng.randf_range(-8, 8))

static func rails(d: Batch, a: float, b: float, z: float) -> void:
	var x := ceilf(a / 3.0) * 3.0
	while x < b:
		d.box(Vector3(x, 0.65, z), Vector3(0.16, 1.3, 0.16), DARK_WOOD)
		x += 3.0
	for y in [0.55, 1.05]:
		d.box(Vector3((a + b) * 0.5, y, z), Vector3(b - a, 0.1, 0.07), WOOD)

static func _landmarks(k: Part2Kit) -> void:
	var tripo_combine := k.prop("combine", Vector3(1746.0, 0.0, -34.0), 1.0, 0.0, false, false) != null      # assets/tripo/story/combine.glb
	_piece(k, "JzdMachineShed", func(d: Batch, g: Batch): _machine_shed(d, g, 1752.0, -34.0, not tripo_combine))
	_piece(k, "JzdCowshedRow", func(d: Batch, g: Batch): _cowshed(d, g, 1800.0, -42.0))
	_piece(k, "JzdBarn", func(d: Batch, g: Batch): _barn(d, g, 1905.0, -34.0))
	if k.prop("water_tower", Vector3(1940.0, 0.0, -40.0), 1.05, 0.0, false, true) == null:
		_piece(k, "JzdWaterTower", func(d: Batch, g: Batch): _water_tower(d, g, 1940.0, -40.0))
	var tripo_trailer := k.prop("trailer", Vector3(1862.0, 0.0, -19.5), 1.0, 0.0, false, true) != null      # assets/tripo/story/trailer.glb
	_piece(k, "JzdYardStacks", func(d: Batch, g: Batch): _stacks(d, g, not tripo_trailer))
	_piece(k, "JzdPaddocks", func(d: Batch, _g: Batch): _paddocks(d))

static func _paddocks(d: Batch) -> void:
	rails(d, 1774.0, 1798.0, -25.0)
	rails(d, 1916.0, 1946.0, -27.0)
	rails(d, 1728.0, 1736.0, -26.0)

static func _piece(k: Part2Kit, title: String, fill: Callable) -> void:
	var root := Node3D.new()
	root.name = title
	k.root.add_child(root)
	var d := Batch.new(title.hash())
	var g := Batch.new(title.hash() + 1)
	fill.call(d, g)
	d.commit(root, "Solid")
	g.commit(root, "Lamps", "glow")

static func _machine_shed(d: Batch, g: Batch, x: float, z: float, combine := true) -> void:
	# Open-front shed: concrete pillars, tin roof, back wall, a combine and a seeder inside.
	for i in 6:
		d.box(Vector3(x - 15 + i * 6, 2.6, z + 4), Vector3(0.45, 5.2, 0.45), CONCRETE)
		d.box(Vector3(x - 15 + i * 6, 0.2, z + 4), Vector3(0.7, 0.4, 0.7), Color("7c807a"))      # footing
	d.box(Vector3(x, 2.6, z - 4), Vector3(31, 5.2, 0.3), Color("6d736e"))
	d.box(Vector3(x, 5.05, z + 4.5), Vector3(32.2, 0.18, 0.12), Color("4f5552"))      # the roof's front edge
	for i in 9:      # tools and coils of wire hung on the back wall
		var hx := x - 13.5 + i * 3.3 + d.rng.randf_range(-0.5, 0.5)
		d.box(Vector3(hx, 2.2 + d.rng.randf_range(-0.3, 0.4), z - 3.82), Vector3(d.rng.randf_range(0.15, 0.9), d.rng.randf_range(0.3, 1.1), 0.06), Color("3c3a35") if i % 2 else Color("7a5a3a"))
	d.box(Vector3(x, 5.35, z), Vector3(32, 0.3, 9.4), TIN, 0.0, Basis(Vector3.RIGHT, deg_to_rad(-4)))
	d.box(Vector3(x, 0.02, z), Vector3(30, 0.04, 8), Color("4d524f"))
	if combine:
		_combine(d, g, Vector3(x - 6, 0, z))
	# Seeder: frame, hopper and discs.
	d.box(Vector3(x + 8, 1.2, z), Vector3(5, 0.9, 1.6), Color("4b6b8a"))
	d.box(Vector3(x + 8, 0.4, z), Vector3(5.4, 0.15, 2.2), Color("3a3f45"))
	for i in 7:
		d.frustum(Vector3(x + 5.8 + i * 0.7, 0.35, z - 1.2), 0.32, 0.32, 0.06, Color("8e8a80"), 7, Vector3.BACK, false)
	g.box(Vector3(x, 4.95, z + 1), Vector3(1.6, 0.12, 0.4), LAMP)
	g.box(Vector3(x - 12, 4.95, z + 1), Vector3(1.6, 0.12, 0.4), LAMP)
	g.patch(Vector3(x - 6, 0.06, z + 2), Vector2(5, 3), Color(1.0, 0.82, 0.5).darkened(0.55), 9)

static func _combine(d: Batch, g: Batch, p: Vector3) -> void:
	var paint := Color("b8423a")
	d.box(p + Vector3(0, 2.0, 0), Vector3(6.5, 2.6, 2.8), paint)
	d.box(p + Vector3(2.4, 3.9, 0), Vector3(1.8, 1.5, 2.0), paint.darkened(0.1))
	d.box(p + Vector3(2.4, 3.95, 1.01), Vector3(1.4, 0.9, 0.04), Color("2c3a44"))
	d.box(p + Vector3(5.2, 0.9, 0), Vector3(2.0, 0.8, 5.6), Color("c9a347"))
	d.frustum(p + Vector3(5.6, 1.2, -2.8), 0.55, 0.55, 5.6, Color("8a7a3e"), 6, Vector3.BACK, false)
	d.box(p + Vector3(-2.0, 4.0, 0.4), Vector3(4.0, 0.35, 0.35), paint.darkened(0.2), 0.0, Basis(Vector3.BACK, deg_to_rad(-12)))
	for side in [-1.0, 1.0]:
		d.frustum(p + Vector3(1.4, 0.95, side * 1.55 - (0.25 if side > 0 else 0.0)), 0.95, 0.95, 0.5, Color("232527"), 9, Vector3.BACK, true, Color("8c8670"))
		d.frustum(p + Vector3(-2.4, 0.6, side * 1.5 - (0.2 if side > 0 else 0.0)), 0.6, 0.6, 0.4, Color("232527"), 8, Vector3.BACK, true, Color("8c8670"))
	g.box(p + Vector3(3.35, 4.1, 0.6), Vector3(0.05, 0.25, 0.3), Color("fff0c0"))
	d.box(p + Vector3(0, 2.0, 1.42), Vector3(2.4, 0.5, 0.04), Color("e8dcc0"))

static func _cowshed(d: Batch, g: Batch, x: float, z: float) -> void:
	# Long whitewashed cowshed with a row of lit windows and a red tin roof.
	d.box(Vector3(x, 2.2, z), Vector3(40, 4.4, 10), Color("b9b5a4"))
	d.roof(Vector3(x, 4.4, z), Vector3(41, 2.8, 11), Color("6e3d38"))
	for i in 12:
		var wx := x - 18 + i * 3.3
		if d.rng.randf() < 0.75:
			g.box(Vector3(wx, 3.0, z + 5.03), Vector3(1.6, 0.7, 0.05), LAMP)
		else:
			d.box(Vector3(wx, 3.0, z + 5.03), Vector3(1.6, 0.7, 0.05), Color("2b3138"))
	d.box(Vector3(x + 8, 1.6, z + 5.04), Vector3(3.2, 3.2, 0.06), DARK_WOOD)
	# middle detail (docs/JZD_STREDNI_MODELY.md): a rough grey plinth, pilasters every 6.6 m, a gutter with downpipes, damp streaks under the
	# windows and vent cowls on the ridge - the long white wall stops reading as one slab
	d.box(Vector3(x, 0.4, z + 5.06), Vector3(40.1, 0.8, 0.08), Color("8c8a80"))
	for i in 7:
		var px := x - 19.8 + i * 6.6
		d.box(Vector3(px, 2.2, z + 5.1), Vector3(0.35, 4.4, 0.12), Color("c6c2b2"))
		if i % 2 == 1:
			d.box(Vector3(px + 0.4, 2.2, z + 5.16), Vector3(0.1, 4.3, 0.1), Color("5d6266"))      # downpipe
	d.box(Vector3(x, 4.42, z + 5.35), Vector3(40.6, 0.14, 0.22), Color("5d6266"))      # gutter
	for i in 12:
		if d.rng.randf() < 0.5:
			d.box(Vector3(x - 18 + i * 3.3 + d.rng.randf_range(-0.4, 0.4), 2.0, z + 5.065), Vector3(0.22, d.rng.randf_range(0.6, 1.3), 0.02), Color("9e9a88"))
	for i in 5:
		var vx := x - 16 + i * 8
		d.box(Vector3(vx, 6.0, z), Vector3(0.7, 0.9, 0.7), Color("8e8a80"))
		d.box(Vector3(vx, 6.55, z), Vector3(1.1, 0.12, 1.1), Color("5a3431"))
	# Silage tower pair at its end.
	for i in 2:
		var sx := x + 23 + i * 5.5
		d.frustum(Vector3(sx, 0, z - 1), 2.2, 2.2, 13 + i * 2, Color("8a918a"), 10, Vector3.UP, false)
		d.frustum(Vector3(sx, 13 + i * 2, z - 1), 2.35, 0.4, 1.6, Color("5a5f66"), 10)

static func _barn(d: Batch, g: Batch, x: float, z: float) -> void:
	# Wooden barn (stodola) with planks, a hay loft door and a lamp over the gate.
	d.box(Vector3(x, 3.2, z), Vector3(22, 6.4, 11), WOOD)
	for i in 23:
		d.box(Vector3(x - 11 + i, 3.2, z + 5.52), Vector3(0.08, 6.4, 0.04), DARK_WOOD)
	d.roof(Vector3(x, 6.4, z), Vector3(23, 4.5, 12), Color("4d4448"))
	d.box(Vector3(x, 2.3, z + 5.56), Vector3(6, 4.6, 0.08), DARK_WOOD)
	d.box(Vector3(x, 2.3, z + 5.6), Vector3(0.12, 4.6, 0.06), Color("8c6f55"))
	d.box(Vector3(x, 7.3, z + 5.56), Vector3(2.2, 1.6, 0.08), Color("3a2f28"))
	d.box(Vector3(x, 7.15, z + 5.62), Vector3(1.9, 0.9, 0.06), STRAW[0])
	g.box(Vector3(x, 5.1, z + 5.75), Vector3(0.5, 0.3, 0.3), LAMP)
	g.patch(Vector3(x, 0.05, z + 8), Vector2(4.5, 2.5), Color(1.0, 0.82, 0.5).darkened(0.6), 9)

static func _water_tower(d: Batch, g: Batch, x: float, z: float) -> void:
	d.frustum(Vector3(x, 0, z), 1.6, 1.1, 16, Color("8c9183"), 8, Vector3.UP, false)
	d.frustum(Vector3(x, 15, z), 2.2, 5.0, 3.2, Color("a1a698"), 10, Vector3.UP, false)
	d.frustum(Vector3(x, 18.2, z), 5.0, 4.6, 2.4, Color("b2b6a6"), 10, Vector3.UP, true, Color("6d6f69"))
	d.box(Vector3(x, 19.4, z + 4.75), Vector3(4.6, 0.5, 0.08), RED)
	g.box(Vector3(x + 1.0, 21.0, z), Vector3(0.3, 0.3, 0.3), Color("ff5a4a"))

static func _stacks(d: Batch, g: Batch, old_trailer := true) -> void:
	# Round bale pyramids, square bale stacks, hay racks, a hay trailer and the muck heap.
	for p in [Vector3(1786, 0, -21), Vector3(1884, 0, -23), Vector3(1924, 0, -24)]:
		for row in 3:
			for i in 3 - row:
				Fields.bale(d, p + Vector3((i - (2 - row) * 0.5) * 1.6, row * 1.3, 0))
	for p in [Vector3(1742, 0, -22), Vector3(1830, 0, -40)]:
		for row in 4:
			for i in 5 - row:
				d.box(p + Vector3((i - (4 - row) * 0.5) * 1.25, 0.45 + row * 0.9, 0), Vector3(1.2, 0.85, 2.2), STRAW[(i + row) % 3])
	for p in [Vector3(1764, 0, -19), Vector3(1906, 0, -19)]:
		_hay_rack(d, p)
	# Hay trailer.
	if old_trailer:
		var t := Vector3(1862, 0, -19.5)
		d.box(t + Vector3(0, 1.1, 0), Vector3(5.5, 0.3, 2.3), RED)
		d.box(t + Vector3(0, 1.9, 0), Vector3(5.3, 1.3, 2.1), STRAW[1])
		d.box(t + Vector3(3.6, 0.9, 0), Vector3(1.8, 0.12, 0.12), Color("3a3f45"))
		for dx in [-1.6, 1.6]:
			for side in [-1.0, 1.0]:
				d.frustum(t + Vector3(dx, 0.5, side * 1.2 - (0.15 if side > 0 else 0.0)), 0.5, 0.5, 0.3, Color("232527"), 8, Vector3.BACK, true, Color("777266"))
	# Muck heap with a pitchfork (the sign is a label in _landmarks).
	d.blob(Vector3(1874, 0.2, -23.5), Vector3(4.5, 1.6, 2.6), Color("3b2f26"), 8, 0.25)
	d.box(Vector3(1875.2, 2.0, -22.6), Vector3(0.06, 2.4, 0.06), WOOD, 0.0, Basis(Vector3.BACK, deg_to_rad(18)))
	for dx in [-0.12, 0.0, 0.12]:
		d.box(Vector3(1874.85 + dx, 3.25, -22.6), Vector3(0.03, 0.4, 0.03), Color("9a9a9a"), 0.0, Basis(Vector3.BACK, deg_to_rad(18)))
	d.box(Vector3(1874, 1.6, -21), Vector3(0.1, 3.2, 0.1), DARK_WOOD)
	d.box(Vector3(1874, 2.4, -20.75), Vector3(2.6, 1.0, 0.08), Color("cdbf98"))

static func _hay_rack(d: Batch, p: Vector3) -> void:
	# Krmelec: a slatted V-rack full of hay under a small gabled roof.
	for dx in [-1.6, 1.6]:
		for dz in [-0.8, 0.8]:
			d.box(p + Vector3(dx, 1.2, dz), Vector3(0.14, 2.4, 0.14), DARK_WOOD)
	d.box(p + Vector3(0, 1.3, 0), Vector3(3.0, 1.0, 1.1), STRAW[2])
	for i in 9:
		d.box(p + Vector3(-1.5 + i * 0.375, 1.3, 0.62), Vector3(0.06, 1.1, 0.05), WOOD)
	d.roof(p + Vector3(0, 2.4, 0), Vector3(3.8, 1.0, 2.4), Color("4d4448"))
	d.box(p + Vector3(0, 0.25, 0), Vector3(3.2, 0.3, 1.4), DARK_WOOD)
