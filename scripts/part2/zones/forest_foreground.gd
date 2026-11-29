extends RefCounted
# Collision-free forest floor between the route and the camera, one vertex-coloured batch per
# 30 m: ferns, round bushes, mossy stones, stumps with roots, fallen branches and leaf litter
# (flat irregular patches instead of the old tile-like slabs). Below 0.9 m up to z = 8; past
# that, dark DOF-blurred bushes and ferns frame the bottom edge as near silhouettes.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const Depth = preload("res://scripts/part2/zones/forest_depth.gd")
const SOIL := Color("2b382f")
const LITTER := [Color("4a3d2c"), Color("3a5139"), Color("554432"), Color("41604a")]
const MOUND := [Color("2f3f33"), Color("34473a"), Color("3a3a2c"), Color("2a3a30")]
const MOSS := [Color("3f5f3a"), Color("4d6b3d"), Color("5a4a35")]
const GRASS := [Color("3b5a3f"), Color("466a45")]

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	for section in 6:
		var root := Node3D.new()
		root.name = "ForestFloor%d" % section
		k.root.add_child(root)
		var a := x0 + section * 30
		var b := minf(a + 30.0, x1)
		var d := Batch.new(417 + section)
		# Lumpy ground: low overlapping mounds on both sides of the lane, plus mossy and
		# needle-covered patches that vary the soil colour.
		for i in 22:
			var mz: float = d.rng.randf_range(2.9, 12.0) if i % 3 else d.rng.randf_range(-6.0, -3.2)
			d.blob(Vector3(d.rng.randf_range(a - 2, b + 2), -0.04, mz), Vector3(d.rng.randf_range(1.2, 2.8), d.rng.randf_range(0.22, 0.5), d.rng.randf_range(0.9, 1.9)), MOUND[i % 4], 12, 0.1, 5)
		for i in 16:
			d.patch(Vector3(d.rng.randf_range(a, b), 0.03 + i * 0.0004, d.rng.randf_range(2.8, 11)), Vector2(d.rng.randf_range(1.0, 2.4), d.rng.randf_range(0.7, 1.4)), MOSS[i % 3], 8)
		for i in 26:
			d.patch(Vector3(d.rng.randf_range(a, b), 0.025 + i * 0.0004, d.rng.randf_range(2.6, 14)), Vector2(d.rng.randf_range(0.6, 1.6), d.rng.randf_range(0.4, 0.9)), LITTER[i % 4], 7)
		for i in 9:
			Depth.fern(d, Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(3.2, 8.5)), d.rng.randf_range(0.55, 0.85))
		for i in 4:
			Depth.bush(d, Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(4.5, 9)), d.rng.randf_range(0.45, 0.75))
		for i in 5:
			var sp := Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(3, 8.5))
			var sr := d.rng.randf_range(0.25, 0.5)
			if i % 2 == 1:      # C1: still read as dark boxes with a green lid by the start of the JZD: fewer and smaller
				sr *= 0.5
			# 2026-11-15: the Tripo rocks read as big dark boxes up close (rated 6-7/10): smaller, with a ring of round pebbles beside each
			if not _prop(k, root, ["rock_a", "rock_b", "rock_moss"][i % 3], sp, sr * (1.6 if i % 3 < 2 else 0.8) * 0.42, d.rng.randf_range(0, 360)):
				Depth.stone(d, sp, sr)
			for j in 3:
				Depth.stone(d, sp + Vector3(d.rng.randf_range(-1.1, 1.1), 0, d.rng.randf_range(-0.4, 0.7)), sr * d.rng.randf_range(0.2, 0.4))
		for i in 2:
			var tp := Vector3(a + 6 + i * 14 + d.rng.randf_range(-2, 2), 0, d.rng.randf_range(4, 6.5))
			var tr := d.rng.randf_range(0.32, 0.42)
			if not _prop(k, root, "stump", tp, tr * 1.5, d.rng.randf_range(0, 360)):
				Depth.stump(d, tp, tr)
		# A thin fallen branch and grass tufts break the soil line.
		var bx := d.rng.randf_range(a + 3, b - 3)
		d.frustum(Vector3(bx, 0.1, 3.4), 0.08, 0.03, 2.6, Depth.BARK[0], 5, Vector3(1, 0.05, 0.4).normalized(), false)
		for i in 18:
			var p := Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(2.5, 8))
			for blade in 3:
				d.frustum(p + Vector3(blade * 0.08 - 0.08, 0, 0), 0.05, 0.0, d.rng.randf_range(0.2, 0.42), GRASS[blade % 2], 3, Vector3(blade * 0.3 - 0.3, 1, 0).normalized(), false)
		for i in 12:
			Depth.fern(d, Vector3(d.rng.randf_range(a, b), 0, d.rng.randf_range(2.8, 7)), d.rng.randf_range(0.35, 0.6))
		# One low mossy log lying along the lane, well below cover height.
		var lp := Vector3(d.rng.randf_range(a + 4, b - 4), -0.12, d.rng.randf_range(5.5, 7.5))
		var ll := d.rng.randf_range(3, 4.5)
		var lyaw := d.rng.randf_range(-15, 15)
		if section % 2 == 0 or d.rng.randf() < 0.3:      # C1: not in every 30 m section (the same log kept turning up at the same spot of the frame)
			if not _prop(k, root, "log", lp + Vector3(0, 0.12, 0), ll / 4.0, lyaw):
				Depth.fallen_log(d, lp, ll, lyaw)
		# Near silhouettes: dark, DOF-blurred undergrowth right in front of the lens. Only its
		# tops enter the bottom ~15 % of the picture, never the hero or the lane.
		var near := Batch.new(911 + section)
		for i in 4:
			var p := Vector3(a + i * 7.5 + near.rng.randf_range(0, 5), 0, near.rng.randf_range(9.2, 10.4))
			if i % 2:
				Depth.fern(near, p, near.rng.randf_range(1.8, 2.4))
			else:
				Depth.bush(near, p, near.rng.randf_range(1.4, 1.9))
		for i in near.cols.size():
			near.cols[i] = near.cols[i].darkened(0.55)
		d.verts.append_array(near.verts)
		d.norms.append_array(near.norms)
		d.cols.append_array(near.cols)
		d.commit(root, "Merged")
		# Two faint moonlit wisps, both low and wholly in front of the lane.
		k.ground_haze(Vector3(a + 9, 0.13, 4.2), Vector2(12, 3.2), Color(0.40, 0.52, 0.53, 0.075))
		k.ground_haze(Vector3(a + 23, 0.19, 6), Vector2(10, 2.8), Color(0.40, 0.52, 0.53, 0.06))

# A Tripo model of the forest floor (stone, stump, log) at p, `scale` times its authored size; false when the model is not there (the batch version is drawn instead).
static func _prop(k: Part2Kit, root: Node3D, model: String, p: Vector3, scale: float, yaw: float) -> bool:
	var m := Art.model(model, false)
	if m == null:
		return false
	m.position = p
	m.scale = Vector3.ONE * scale
	m.rotation_degrees.y = yaw
	root.add_child(m)
	return true
