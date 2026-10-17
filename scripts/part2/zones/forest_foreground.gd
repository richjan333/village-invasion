extends RefCounted
# Low, collision-free forest floor, in 30 m batches. Nothing exceeds 0.8 m;
# the route and all evidence stay in the clear z=0 strip.
const SOIL := Color("29342c")
const MOSS := Color("3b5140")
const BARK := Color("63584b")
const STONE := Color("596564")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	for section in 6:
		var root := Node3D.new()
		root.name = "ForestFloor%d" % section
		k.root.add_child(root)
		var d := Part2Kit.new(root)
		var a := x0 + section * 30
		var rng := RandomNumberGenerator.new()
		rng.seed = 417 + section
		d.box(Vector3(a + 15, -0.005, 5.2), Vector3(30, 0.07, 6.4), SOIL)
		for i in 24:
			var x := rng.randf_range(a + 0.5, minf(a + 29.5, x1 - 0.5))
			var z := rng.randf_range(2.4, 7.7)
			var height := rng.randf_range(0.18, 0.46)
			# Flat moss islands, tufts and angular stones share a small palette.
			d.box(Vector3(x, 0.045, z), Vector3(1.1, 0.06, 0.8), MOSS)
			if i % 4 == 0:
				var rock := d.box(Vector3(x, height * 0.5, z), Vector3(0.65, height, 0.5), STONE)
				rock.rotation_degrees.y = rng.randf_range(0, 180)
			else:
				for blade in [-1, 0, 1]:
					var leaf := d.box(Vector3(x + blade * 0.13, height * 0.5, z), Vector3(0.1, height, 0.14), MOSS)
					leaf.rotation_degrees.z = blade * 28
			if i % 6 == 0:
				# Fern fronds radiate low across the ground, below ankle/knee height.
				for frond in 5:
					var leaf := d.box(Vector3(x, 0.19, z + 0.4), Vector3(0.16, 0.09, 1.15), MOSS)
					leaf.rotation_degrees = Vector3(-12, frond * 72, 0)
		for i in 3:
			var x := a + 4 + i * 10
			var z := 4.1 + i * 1.2
			d.cyl(Vector3(x, 0.26, z), 0.4, 0.52, BARK, false)
			d.cyl(Vector3(x, 0.53, z), 0.34, 0.025, Color("91846a"), false)
			for side in [-1, 1]:
				var root_piece := d.box(Vector3(x + side * 0.55, 0.12, z), Vector3(1.1, 0.18, 0.23), BARK)
				root_piece.rotation_degrees.y = side * 24
		Art.merge_static(root, [])
		(root.get_node("Merged") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Two faint moonlit wisps, both low and wholly in front of the lane.
		k.ground_haze(Vector3(a + 9, 0.13, 4.2), Vector2(12, 3.2), Color(0.40, 0.52, 0.53, 0.075))
		k.ground_haze(Vector3(a + 23, 0.19, 6), Vector2(10, 2.8), Color(0.40, 0.52, 0.53, 0.06))
