extends RefCounted
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
# Wide, quiet shapes at the horizon; narrow details belong near the road.

static func build(k: Part2Kit, x0: float, x1: float, junction: float) -> void:
	_horizon(k, x0, x1)
	for start in range(int(x0), int(x1), 40):
		var end := minf(start + 40.0, x1)
		var ck := _chunk(k, "Lany_%d" % start)
		var mid := (start + end) * 0.5
		var length := end - start
		var greens := [Color("52763a"), Color("709448"), Color("63873d"), Color("819d51")]
		for row in 4:
			var z := -10.0 - row * 12.0
			ck.box(Vector3(mid, 0.005 + row * 0.01, z), Vector3(length, 0.035, 11.5), greens[(row + start / 40) % 4])
			for strip in 5:
				ck.box(Vector3(mid, 0.04 + row * 0.01, z - 4.4 + strip * 2.2), Vector3(length, 0.025, 0.38), greens[(row + start / 40 + 1) % 4])
		# Light ochre dirt, two wheel ruts and a grassy middle guide the eye.
		ck.box(Vector3(mid, 0.027, 0), Vector3(length, 0.04, 4.8), Color("9a8860"))
		for z in [-1.35, 1.05]:
			ck.box(Vector3(mid, 0.052, z), Vector3(length, 0.018, 0.45), Color("72634a"))
		ck.box(Vector3(mid, 0.06, -0.15), Vector3(length, 0.025, 0.55), Color("7d8c47"))
		ck.box(Vector3(mid, 0.025, 5.5), Vector3(length, 0.04, 5.5), Color("6b8840"))
		_merge(ck)
	# A deliberately open, harvested evidence patch, with short stubble.
	var stubble := _chunk(k, "Strniste_D3")
	stubble.box(Vector3(1409, 0.1, -7.8), Vector3(27, 0.06, 10.4), Color("b49b56"))
	for i in 46:
		var x := 1396.5 + i * 0.55
		for j in 4:
			var z := -3.5 - j * 2.4
			if Vector2(x - 1410, z + 4.4).length() < 4.4:
				continue
			stubble.box(Vector3(x, 0.23, z), Vector3(0.07, 0.25, 0.65), Color("ceb76c"))
	_merge(stubble)
	# Side road reserved for a later camera turn; no cover or tree in its mouth.
	var cross := _chunk(k, "Krizovatka")
	cross.box(Vector3(junction, 0.12, -28), Vector3(5.8, 0.05, 60), Color("9a8860"))
	for x in [junction - 1.5, junction + 1.5]:
		cross.box(Vector3(x, 0.155, -28), Vector3(0.45, 0.02, 60), Color("72634a"))
	_merge(cross)
	_roadside_grass(k, x0, x1, junction)
	_trees_and_fences(k)
	_powerline(k, x0, x1)
	_silo(k)

# Tall grass verges along both edges of the dirt road, never inside the z=0 travel lane.
static func _roadside_grass(k: Part2Kit, x0: float, x1: float, junction: float) -> void:
	var greens := [Color("6f9440"), Color("86a24a"), Color("5c8238"), Color("a1ad5a")]
	for start in range(int(x0), int(x1), 40):
		var root := Node3D.new()
		root.name = "Vysoka_trava_%d" % start
		k.root.add_child(root)
		var d := Batch.new(start)
		for side in [-1, 1]:
			var x := float(start)
			while x < minf(start + 40.0, x1):
				x += d.rng.randf_range(0.45, 1.1)
				if absf(x - junction) < 4.5:
					continue
				var z: float = (2.9 if side > 0 else -2.9) + side * d.rng.randf_range(0.0, 1.3)
				for blade in 5:
					var o := Vector3(d.rng.randf_range(-0.3, 0.3), 0, d.rng.randf_range(-0.3, 0.3))
					d.frustum(Vector3(x, 0, z) + o, 0.07, 0.0, d.rng.randf_range(0.6, 1.25), greens[(blade + int(x)) % 4], 3, Vector3(d.rng.randf_range(-0.3, 0.3), 1, d.rng.randf_range(-0.3, 0.3)).normalized(), false)
		d.commit(root, "Merged")

static func _chunk(k: Part2Kit, title: String) -> Part2Kit:
	var root := Node3D.new()
	root.name = title
	k.root.add_child(root)
	return Part2Kit.new(root)

static func _merge(k: Part2Kit) -> void:
	# merge_static reads surface overrides, whereas Block uses material_override.
	for c in k.root.get_children():
		if c is Block and c.mesh:
			c.set_surface_override_material(0, c.material_override)
	Art.merge_static(k.root, [])
	for c in k.root.get_children():
		if c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _horizon(k: Part2Kit, x0: float, x1: float) -> void:
	var colors := [Color("65766b"), Color("53665f"), Color("435650")]
	for row in 3:
		var hk := _chunk(k, "Kopce_%d" % row)
		for i in 7:
			var x := x0 + 8 + i * 31.0 + (12 if row == 1 else 0)
			var hill := hk.prop("hill", Vector3(x, -1.5, -136 + row * 35), 1, 0, false, false)
			if hill:
				hill.scale = Vector3(2.5 + (i % 3) * 0.35, 0.45 + (i % 2) * 0.15, 0.6)
				_tint(hill, colors[row])
		_merge(hk)

static func _tint(n: Node, color: Color) -> void:
	if n is MeshInstance3D:
		for s in n.mesh.get_surface_count():
			n.set_surface_override_material(s, Art.visual.material(color, 0.96))
	for child in n.get_children():
		_tint(child, color)

static func _trees_and_fences(k: Part2Kit) -> void:
	for start in [1354.0, 1390.0, 1478.0, 1518.0]:
		var tk := _chunk(k, "Remizek_%d" % int(start))
		for i in 5:
			var model: String = ["oak", "fruit_tree", "oak2", "pine", "fruit_tree"][i]
			tk.prop(model, Vector3(start + i * 4.3, 0, -24 - (i % 2) * 5), 1.1 + (i % 3) * 0.17, i * 39, false, false)
		for i in 6:
			tk.prop("fence", Vector3(start + i * 2.25, 0, -13.5), 1, 0, false, false)
		_merge(tk)
	for x in [1352.0, 1537.0, 1545.0]:
		k.prop("oak" if x < 1400 else "pine", Vector3(x, 0, -6.5), 1.05, x, false, false)

static func _powerline(k: Part2Kit, x0: float, x1: float) -> void:
	var pk := _chunk(k, "Vedeni_k_JZD")
	for i in 7:
		var x := x0 + 8 + i * 30
		pk.cyl(Vector3(x, 4.2, -19), 0.16, 8.4, Color("655347"), false)
		pk.box(Vector3(x, 7.7, -19), Vector3(0.22, 0.2, 3.4), Color("51494b"))
		for z in [-20.4, -17.6]:
			pk.cyl(Vector3(x, 7.95, z), 0.13, 0.35, Color("a6b4a1"), false)
			if i == 6:
				continue
			for segment in 6:
				var a := Vector3(x + segment * 5, 7.95 - sin(segment * PI / 6) * 0.7, z)
				var b := Vector3(x + (segment + 1) * 5, 7.95 - sin((segment + 1) * PI / 6) * 0.7, z)
				line(pk, a, b, 0.035, Color("494451"))
	_merge(pk)

static func line(k: Part2Kit, a: Vector3, b: Vector3, width: float, color: Color) -> Block:
	var rod := k.box((a + b) * 0.5, Vector3(width, a.distance_to(b), width), color)
	rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return rod

static func _silo(k: Part2Kit) -> void:
	var sk := _chunk(k, "Vzdalene_JZD")
	var x := 1508.0
	sk.box(Vector3(x + 11, 2, -52), Vector3(24, 4, 7), Color("76766a"))
	var roof := sk.box(Vector3(x + 11, 4.6, -52), Vector3(25, 1.2, 8), Color("645865"))
	roof.rotation_degrees.z = -2
	sk.cyl(Vector3(x, 7, -50), 2.2, 14, Color("8c9183"), false)
	var cap := sk.cyl(Vector3(x, 14.7, -50), 2.5, 1.4, Color("65576a"), false)
	(cap.mesh as CylinderMesh).top_radius = 0.4
	for y in [3.0, 7.0, 11.0]:
		sk.cyl(Vector3(x, y, -50), 2.24, 0.12, Color("626a65"), false)
	line(sk, Vector3(x - 2.3, 1, -48), Vector3(x - 2.3, 14.5, -48), 0.09, Color("534e5e"))
	_merge(sk)
