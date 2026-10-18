extends RefCounted
# The strip between the lane and the lower picture edge (z ≈ +2.5 … +7.5) in the estate and
# the factory used to be bare asphalt/concrete. Flat or knee-high detail only (everything here
# draws below the hero's feet on screen), one vertex-coloured batch + one wet-sheen batch per
# 40 m. No colliders, no lights.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const Depth = preload("res://scripts/part2/zones/forest_depth.gd")
const PAINT := Color("d9d2b8")
const YELLOW := Color("c9a347")
const KERB := Color("a3a199")
const PAVING := Color("8c8a83")
const SHEEN := Color(0.78, 0.66, 0.70, 0.22)

static func estate(k: Part2Kit, x0: float, x1: float) -> void:
	var a := x0
	while a < x1:
		var b := minf(a + 40.0, x1)
		var d := Batch.new(int(a) * 3)
		var w := Batch.new(int(a) * 3 + 1)
		# Kerb and a paved footpath along the bottom edge, with joints.
		d.box(Vector3((a + b) * 0.5, 0.07, 5.95), Vector3(b - a, 0.14, 0.25), KERB)
		d.box(Vector3((a + b) * 0.5, 0.05, 7.9), Vector3(b - a, 0.1, 3.6), PAVING)
		var x := a
		while x < b:
			d.box(Vector3(x, 0.105, 7.9), Vector3(0.04, 0.012, 3.6), PAVING.darkened(0.25))
			x += 1.2
		# Lane markings: a dashed edge line and, once per stretch, a zebra crossing.
		x = a + 1.0
		while x < b - 1.0:
			d.box(Vector3(x + 1.0, 0.012, 5.4), Vector3(2.0, 0.012, 0.14), PAINT)
			x += 4.0
		var zx := a + d.rng.randf_range(10, 30)
		for i in 6:
			d.box(Vector3(zx + i * 0.9, 0.012, 3.9), Vector3(0.5, 0.012, 2.6), PAINT.darkened(0.08))
		# Manholes, a patched pothole, leaves and litter.
		for i in 2:
			var m := Vector3(d.rng.randf_range(a + 2, b - 2), 0.02, d.rng.randf_range(2.8, 4.8))
			d.frustum(m - Vector3(0, 0.02, 0), 0.42, 0.42, 0.025, Color("4d4f52"), 10, Vector3.UP, true, Color("55585b"))
		d.patch(Vector3(d.rng.randf_range(a, b), 0.008, d.rng.randf_range(2.6, 5)), Vector2(1.4, 0.8), Color("5b5d61"), 7)
		for i in 10:
			d.patch(Vector3(d.rng.randf_range(a, b), 0.11, d.rng.randf_range(6.3, 9.5)), Vector2(0.18, 0.12), [Color("c68a3e"), Color("a6582f"), Color("d8b25a")][i % 3], 5)
		d.box(Vector3(d.rng.randf_range(a, b), 0.115, d.rng.randf_range(6.5, 8)), Vector3(0.42, 0.01, 0.3), Color("d8d0bd"), d.rng.randf_range(0, 180))
		# Bollards and a litter bin on the footpath, plus weeds in the kerb line.
		for i in 3:
			var bx := a + 6 + i * 13 + d.rng.randf_range(-1, 1)
			d.frustum(Vector3(bx, 0.1, 6.6), 0.11, 0.09, 0.75, Color("4a5560"), 6, Vector3.UP, true, Color("c9c0a8"))
		var bin := Vector3(a + d.rng.randf_range(15, 25), 0.1, 7.2)
		d.frustum(bin, 0.26, 0.3, 0.85, Color("4c6a5a"), 8, Vector3.UP, true, Color("2a2f2c"))
		for i in 8:
			Depth.fern(d, Vector3(d.rng.randf_range(a, b), 0.05, 6.05), d.rng.randf_range(0.12, 0.2))
		# Two shallow puddles in the gutter, catching the dusk sky.
		for i in 2:
			w.patch(Vector3(d.rng.randf_range(a + 1, b - 1), 0.012, d.rng.randf_range(5.0, 5.7)), Vector2(d.rng.randf_range(0.7, 1.5), 0.3), SHEEN, 8)
		_commit(k, "EstateKerb%d" % int(a), d, w)
		a = b

static func industry(k: Part2Kit, x0: float, x1: float) -> void:
	var a := x0
	while a < x1:
		var b := minf(a + 40.0, x1)
		var d := Batch.new(int(a) * 5)
		var w := Batch.new(int(a) * 5 + 1)
		# A works siding set into the concrete: two rails, sleepers between them.
		for rz in [4.0, 5.44]:
			d.box(Vector3((a + b) * 0.5, 0.075, rz), Vector3(b - a, 0.05, 0.1), Color("8d8f8f"))
		var x := a + 0.3
		while x < b:
			d.box(Vector3(x, 0.062, 4.72), Vector3(0.26, 0.012, 2.1), Color("4a3f37"))
			x += 0.9
		# Painted walkway edge and hazard chevrons at the hall entrances.
		d.box(Vector3((a + b) * 0.5, 0.066, 2.9), Vector3(b - a, 0.012, 0.16), YELLOW)
		for i in 4:
			var cx := a + d.rng.randf_range(4, 36)
			for j in 3:
				d.box(Vector3(cx + j * 0.5, 0.068, 2.4), Vector3(0.22, 0.012, 0.45), YELLOW if j % 2 else Color("2a2c2e"), 35)
		# Drainage channel with a grate, oil stains, weeds in the cracks.
		d.box(Vector3((a + b) * 0.5, 0.066, 6.6), Vector3(b - a, 0.012, 0.5), Color("2f3436"))
		x = a + 0.2
		while x < b:
			d.box(Vector3(x, 0.074, 6.6), Vector3(0.06, 0.012, 0.5), Color("6a6e70"))
			x += 0.3
		for i in 5:
			d.patch(Vector3(d.rng.randf_range(a, b), 0.064 + i * 0.001, d.rng.randf_range(2.4, 7.4)), Vector2(d.rng.randf_range(0.5, 1.2), d.rng.randf_range(0.3, 0.6)), Color("2c2e2f"), 8)
		for i in 9:
			Depth.fern(d, Vector3(d.rng.randf_range(a, b), 0.04, d.rng.randf_range(3.0, 7.4)), d.rng.randf_range(0.12, 0.22))
		# A pallet, a coil of cable and a dropped glove at the edge of the picture.
		var p := Vector3(a + d.rng.randf_range(5, 35), 0, 7.6)
		for i in 3:
			d.box(p + Vector3(0, 0.07 + i * 0.001, -0.45 + i * 0.45), Vector3(1.2, 0.03, 0.14), Color("9a7a55"))
			d.box(p + Vector3(-0.5 + i * 0.5, 0.03, 0), Vector3(0.1, 0.06, 1.0), Color("7a5f42"))
		var c := Vector3(a + d.rng.randf_range(5, 35), 0.0, 7.4)
		d.frustum(c, 0.45, 0.45, 0.22, Color("3b4752"), 10, Vector3.UP, true, Color("1d2226"))
		d.box(c + Vector3(1.4, 0.03, 0.4), Vector3(0.22, 0.03, 0.12), Color("c66b3e"), 30)
		w.patch(Vector3(d.rng.randf_range(a + 1, b - 1), 0.072, d.rng.randf_range(3.2, 6.2)), Vector2(d.rng.randf_range(0.8, 1.6), 0.4), SHEEN, 8)
		_commit(k, "IndustryApron%d" % int(a), d, w)
		a = b

static func _commit(k: Part2Kit, title: String, d: Batch, w: Batch) -> void:
	var root := Node3D.new()
	root.name = title
	k.root.add_child(root)
	d.commit(root, "Merged")
	w.commit(root, "Wet", "haze")
