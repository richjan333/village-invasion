extends RefCounted
# Concrete aprons, gravel verges and warm reflections replace the empty blue
# foreground. All scenery is below 0.45 m, with no decorative colliders.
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
		d.cyl(Vector3(x, 2.8, -5), 0.09, 5.6, JOINT, false)
		d.box(Vector3(x, 5.6, -4.4), Vector3(0.16, 0.15, 1.4), JOINT)
		d.box(Vector3(x, 5.5, -3.7), Vector3(0.7, 0.12, 0.45), WARM, WARM, 0.65)
		Art.merge_static(root, [])
		d.down_lamp(Vector3(x, 5.4, -3.7), WARM, 2.2, 3.3)
