extends RefCounted
# Concrete aprons, gravel verges and warm reflections replace the empty blue
# foreground. All scenery is below 0.45 m, with no decorative colliders.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const CONCRETE := Color("58615b")
const JOINT := Color("303e41")
const GRAVEL := Color("7c7d6a")
const WARM := Color("f4bd72")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	for section in 8:
		var root := Node3D.new()
		root.name = "JzdApron%d" % section
		k.root.add_child(root)
		var d := Part2Kit.new(root)
		var a := x0 + section * 28
		var b := minf(a + 28, x1)
		var rng := RandomNumberGenerator.new()
		rng.seed = 711 + section
		d.box(Vector3((a + b) * 0.5, 0.01, 4.8), Vector3(b - a, 0.1, 5.8), CONCRETE)
		for x in range(int(a + 2), int(b), 4):
			d.box(Vector3(x, 0.066, 4.8), Vector3(0.045, 0.012, 5.8), JOINT)
		for z in [3.0, 6.4]:
			d.box(Vector3((a + b) * 0.5, 0.066, z), Vector3(b - a, 0.012, 0.05), JOINT)
		for i in 20:
			var x := rng.randf_range(a + 0.2, b - 0.2)
			var z := rng.randf_range(6.7, 8)
			var stone := d.box(Vector3(x, 0.12, z), Vector3(0.22, 0.15, 0.3), GRAVEL)
			stone.rotation_degrees.y = rng.randf_range(0, 180)
		# Low curb fragments leave the playable route visually open.
		for dx in [3, 12, 22]:
			if a + dx < b - 1:
				d.box(Vector3(a + dx, 0.16, 7.9), Vector3(2.5, 0.26, 0.3), GRAVEL)
		Art.merge_static(root, [])
		(root.get_node("Merged") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.ground_haze(Vector3((a + b) * 0.5, 0.14, 6), Vector2(b - a, 3), Color(0.50, 0.54, 0.61, 0.055))
	# Short, irregular strips read as wet concrete catching sodium lights.
	for x in [1744, 1780, 1816, 1852, 1888, 1924]:
		k.ground_haze(Vector3(x, 0.082, 3.7), Vector2(3, 4.5), Color(WARM, 0.12))
		k.ground_haze(Vector3(x + 0.4, 0.084, 5.3), Vector2(1.3, 1.1), Color(WARM, 0.15))

static func lamps(k: Part2Kit) -> void:
	# Existing environment pools sit between these fixtures. At any x only one
	# of these short-range spots adds to the environment / evidence lights.
	for x in [1780, 1852, 1888, 1924]:
		var root := Node3D.new()
		root.name = "JzdLamp%d" % x
		k.root.add_child(root)
		var d := Part2Kit.new(root)
		preload("res://scripts/part2/zones/street_lamp.gd").build(d, Vector3(x, 0, -4.1))
		Art.merge_static(root, [])
		d.down_lamp(Vector3(x, 5.5, -2.8), WARM, 2.2, 3.3)
		var moths := Node3D.new()      # moths round the lamp head (lamp_moths.gd)
		moths.set_script(preload("res://scripts/part2/zones/lamp_moths.gd"))
		moths.position = Vector3(x, 5.3, -2.8)      # just under the lamp head (street_lamp.gd: head at y 5.62, 1.3 m out)
		root.add_child(moths)

# Overgrown verges: tall weeds and grass along the road and beyond the apron, low earthy
# mounds with gravel/grass patches in front, and a few poplars and oaks behind the yard.
# Everything stays out of the z=0 lane; the foreground is below 1.3 m.
static func verge(k: Part2Kit, x0: float, x1: float) -> void:
	var greens := [Color("6a8a3e"), Color("839c4a"), Color("587a36"), Color("9aa557")]
	var earth := [Color("5b5a44"), Color("4f5a3d"), Color("6a6249"), Color("48553a")]
	for section in 8:
		var root := Node3D.new()
		root.name = "JzdVerge%d" % section
		k.root.add_child(root)
		var a := x0 + section * 28
		var b := minf(a + 28.0, x1)
		var d := Batch.new(5100 + section)
		for i in 14:
			# C1: flatter and rounder (7 segments and 0.45 m tall right in front of the lens read as dark boxes with a green lid)
			d.blob(Vector3(d.rng.randf_range(a - 2, b + 2), -0.06, d.rng.randf_range(9.0, 14.0)), Vector3(d.rng.randf_range(1.3, 3.0), d.rng.randf_range(0.08, 0.18), d.rng.randf_range(0.9, 1.8)), earth[i % 4], 14, 0.12)
		for i in 14:
			d.patch(Vector3(d.rng.randf_range(a, b), 0.05, d.rng.randf_range(8.4, 13)), Vector2(d.rng.randf_range(0.9, 2.2), d.rng.randf_range(0.6, 1.3)), greens[i % 4].darkened(0.15), 8)
		for side in [-1, 1]:
			var x := a
			while x < b:
				x += d.rng.randf_range(0.5, 1.2)
				var z: float = 3.4 + d.rng.randf_range(4.6, 6.0) if side > 0 else -3.4 - d.rng.randf_range(0.0, 1.4)
				if side > 0 and d.rng.randf() < 0.5:
					continue
				for blade in 5:
					var o := Vector3(d.rng.randf_range(-0.3, 0.3), 0, d.rng.randf_range(-0.3, 0.3))
					d.frustum(Vector3(x, 0, z) + o, 0.07, 0.0, d.rng.randf_range(0.5, 1.2), greens[(blade + int(x)) % 4], 3, Vector3(d.rng.randf_range(-0.3, 0.3), 1, d.rng.randf_range(-0.3, 0.3)).normalized(), false)
		d.commit(root, "Merged")
	var t := Node3D.new()
	t.name = "JzdTrees"
	k.root.add_child(t)
	var tk := Part2Kit.new(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8800
	var x := x0 + 4.0
	while x < x1:
		x += rng.randf_range(9.0, 15.0)
		var model: String = ["oak", "oak2", "pine", "oak3"][rng.randi() % 4]
		tk.prop(model, Vector3(x, 0, rng.randf_range(-33.0, -26.0)), rng.randf_range(1.2, 1.7), rng.randf_range(0, 360), false, false)
	Art.merge_static(t, [])
