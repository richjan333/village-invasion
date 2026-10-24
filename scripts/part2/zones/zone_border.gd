extends RefCounted
# The seam between the industrial zone (grey slab, x < 1348) and the fields: asphalt breaks up into gravel, dirt and weeds over ~50 m instead of
# ending on a straight line. Flat decals sit just above both floors (y <= 0.05) and keep the z=0 lane free; the grass tufts reuse the Nature kit.
const Nature = preload("res://scripts/part2/zones/nature.gd")
const X0 := 1316.0
const X1 := 1380.0
const SEAM := 1348.0

static func build(k: Part2Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	# asphalt -> gravel -> dirt -> meadow patches, irregular and overlapping across the seam
	var tones := [Color("4b4e4d"), Color("5c5a50"), Color("6a6048"), Color("6e5a3c"), Color("647a40")]
	for i in 34:
		var t := float(i) / 33.0
		var x := lerpf(X0 + 4.0, X1 - 4.0, t) + rng.randf_range(-3.0, 3.0)
		# the further past the seam, the more the patches look like meadow
		var tone: Color = tones[clampi(int(t * tones.size() + rng.randf_range(-0.7, 0.7)), 0, tones.size() - 1)]
		var z := rng.randf_range(-10.0, 9.0)
		var size := Vector3(rng.randf_range(2.5, 6.0), 0.012, rng.randf_range(1.5, 4.0))
		k.box(Vector3(x, 0.03 + (i % 5) * 0.004, z), size, tone.lightened(rng.randf_range(-0.05, 0.05))).rotation_degrees.y = rng.randf_range(-25, 25)
	# cracked slab edge: broken concrete plates tilted into the soil
	for i in 7:
		var x := SEAM - 8.0 + i * 2.6 + rng.randf_range(-0.8, 0.8)
		var z := rng.randf_range(-9.0, 8.0)
		var b := k.box(Vector3(x, 0.06, z), Vector3(rng.randf_range(1.4, 2.6), 0.14, rng.randf_range(1.0, 2.0)), Color("77766b"))
		b.rotation_degrees = Vector3(rng.randf_range(-6, 6), rng.randf_range(0, 90), rng.randf_range(-6, 6))
	# a fence with a gap runs along the back, the industrial side of the hedge
	for x in range(int(X0), int(X1), 4):
		if absf(x - SEAM) < 5.0:
			continue
		var fence := k.prop("fence_wire", Vector3(float(x) + 2.0, 0, -9.5), 1.0, 0, false, false)
		if fence:
			Art.merge_static(fence, [])
	k.prop("barrel", Vector3(SEAM - 6.5, 0, -8.0), 0.9, 20, false, false)
	k.prop("crate_small", Vector3(SEAM + 7.0, 0, -8.4), 0.9, 35, false, false)
	# weeds and bushes thicken toward the fields, gone from the lane
	var g: Array[Transform3D] = []
	var gt := PackedColorArray()
	var b: Array[Transform3D] = []
	var bt := PackedColorArray()
	for i in 150:
		var t := pow(rng.randf(), 0.8)
		var x := lerpf(X0, X1, t)
		var z := rng.randf_range(3.6, 10.0) if rng.randf() < 0.5 else -rng.randf_range(3.6, 12.0)
		var dense := smoothstep(X0, X1, x)
		if rng.randf() > 0.25 + dense * 0.75:
			continue
		var h := rng.randf_range(0.4, 0.95)
		g.append(Nature.xform(Vector3(x, 0.0, z), rng.randf() * TAU, h * rng.randf_range(0.9, 1.4), h))
		gt.append(Color("ffffe0") * rng.randf_range(1.3, 1.6))
	for i in 7:
		var x := rng.randf_range(SEAM - 6.0, X1)
		var z := rng.randf_range(4.5, 9.5) if i % 2 == 0 else -rng.randf_range(5.0, 11.0)
		var s := rng.randf_range(0.9, 1.5)
		b.append(Nature.xform(Vector3(x, -0.02, z), rng.randf() * TAU, s * 1.3, s))
		bt.append(Color("e8f2cf"))
	Nature.scatter(k.root, "grass", g, gt, "BorderGrass", 0.07)
	Nature.scatter(k.root, "bush", b, bt, "BorderBush", 0.02)
