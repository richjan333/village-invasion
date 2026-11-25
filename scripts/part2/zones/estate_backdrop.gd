class_name EstateBackdrop
extends RefCounted
# Behind the first panel blocks of the estate behind the Committee there used to be nothing: the ground ended at z -40 and the sky showed through every gap.
# This is the panelák grove (a prefab-estate forest of blocks): a lawn that runs to the horizon and three rows of cheap window-patterned slabs, each row taller,
# paler and hazier than the one before, with tree clumps and a footpath between them. Plain boxes only (a handful of draw calls); no lights, no colliders.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const LAWN := Color("62705c")
const LAWN_FAR := Color("7d8a82")
const PATH := Color("a1a097")
# z of the row, centre spacing, width, depth, height range, facade colours (lit / shaded), roof
const ROWS := [
	{"z": -44.0, "step": 25.0, "w": 12.4, "d": 7.4, "h": [17.0, 24.0], "a": Color(0.70, 0.71, 0.70), "b": Color(0.44, 0.50, 0.58), "roof": Color(0.40, 0.40, 0.44)},
	{"z": -72.0, "step": 21.0, "w": 14.0, "d": 8.0, "h": [22.0, 31.0], "a": Color(0.68, 0.70, 0.72), "b": Color(0.46, 0.52, 0.62), "roof": Color(0.42, 0.43, 0.49)},
	{"z": -108.0, "step": 19.0, "w": 16.0, "d": 9.0, "h": [28.0, 40.0], "a": Color(0.66, 0.69, 0.74), "b": Color(0.50, 0.56, 0.68), "roof": Color(0.46, 0.48, 0.56)},
]

# z_shift pushes the rows (and the start of the ground) further back; Level uses it to put the same grove behind the family houses of part 1.
static func build(k: Part2Kit, x0: float, x1: float, z_shift := 0.0, margin_a := 40.0, margin_b := 30.0) -> void:
	var a := x0 - margin_a
	var b := x1 + margin_b
	var mid := (a + b) * 0.5
	# the ground all the way back, in two tones: the near lawn and the paler far field
	k.box(Vector3(mid, -0.06, -90.0 + z_shift * 0.5), Vector3(b - a, 0.04, 100.0 - z_shift), LAWN)
	k.box(Vector3(mid, -0.07, -190.0 + z_shift), Vector3(b - a, 0.04, 100.0), LAWN_FAR)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1986
	var ri := 0
	for row in ROWS:
		var x: float = a + rng.randf_range(0.0, row.step * 0.5) + (row.step * 0.5 if ri == 1 else 0.0)
		var root: Node3D = k.root
		var trees := Batch.new(5100 + ri)
		var k_idx := 0
		while x < b:
			var w: float = float(row.w) * rng.randf_range(0.85, 1.25)
			var h: float = rng.randf_range(row.h[0], row.h[1])
			var z: float = row.z + z_shift + rng.randf_range(-3.0, 3.0)
			var slab: Block = k.box(Vector3(x, h * 0.5 - 0.1, z), Vector3(w, h, row.d), row.a)
			slab.set_pattern(row.a, row.b, 8, 1.35, false, Vector2.ZERO, Vector2.ONE, float(k_idx) * 5.0 + ri * 11.0)
			slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var cap: Block = k.box(Vector3(x, h + 0.25, z), Vector3(w + 0.3, 0.5, row.d + 0.3), row.roof)
			cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# stairwell tower and antenna on some roofs
			if rng.randf() < 0.6:
				k.box(Vector3(x + w * 0.3, h + 1.2, z), Vector3(2.4, 2.0, row.d * 0.6), row.roof.lightened(0.08)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				k.cyl(Vector3(x - w * 0.25, h + 2.4, z), 0.05, 4.0, Color(0.35, 0.36, 0.4), false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# a clump of trees in the gap that follows this block
			var gx: float = x + float(row.step) * 0.5
			for t in rng.randi_range(2, 4):
				var tp: Vector3 = Vector3(gx + rng.randf_range(-4.0, 4.0), 0.0, z + rng.randf_range(-1.0, 7.0))
				var r: float = rng.randf_range(1.8, 3.2)
				var th: float = rng.randf_range(4.5, 8.0)
				trees.frustum(tp, 0.2, 0.15, 1.6, Color("4d3b2d"), 5, Vector3.UP, false)
				trees.blob(tp + Vector3(0, 1.6 + th * 0.5, 0), Vector3(r, th * 0.5, r), Color("4f7a3f").lerp(row.b, 0.18 * (ri + 1) / 3.0), 12, 0.15)      # rounder and greener: 7-sided grey crowns read as rocks
			x += row.step * rng.randf_range(0.9, 1.15)
			k_idx += 1
		trees.commit(root, "EstateBackdropTrees%d" % ri)
		# footpath and a darker strip of asphalt between this row and the next
		k.box(Vector3(mid, 0.0, row.z + z_shift + 9.0), Vector3(b - a, 0.02, 2.2), PATH.lerp(LAWN_FAR, 0.2 * ri))
		ri += 1
