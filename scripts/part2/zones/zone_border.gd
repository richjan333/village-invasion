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
		# smaller, thinner and nearly flat: big tilted plates over the bumpy ground floated above it and over the rails
		var b := k.box(Vector3(x, 0.0, z), Vector3(rng.randf_range(0.9, 1.6), 0.1, rng.randf_range(0.7, 1.3)), Color("77766b"))
		b.rotation_degrees = Vector3(rng.randf_range(-2, 2), rng.randf_range(0, 90), rng.randf_range(-2, 2))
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
	_town_edge(k, rng)

# Playtest: the halls ended in a wall and the next metre was open meadow. The belt between them is the edge of town that still belongs to people:
# a brick JZD supply store, two grain silos, a scrap heap, allotment sheds and a line of wooden poles that walks out of the factory into the fields.
# Everything stays behind z = -7 or in front of z = 3.5, so the lane and the cover sandbags are untouched.
static func _town_edge(k: Part2Kit, rng: RandomNumberGenerator) -> void:
	var holder := Node3D.new()
	holder.name = "OkrajMesta"
	k.root.add_child(holder)
	var e := Part2Kit.new(holder)
	var brick := Color("8b5e49")
	var tin := Color("6d6f6c")
	# supply store straddling the seam: still a brick building, but already agricultural
	e.box(Vector3(1352, 2.3, -23), Vector3(15, 4.6, 8), brick)
	for side in [-1, 1]:
		var roof := e.box(Vector3(1352, 5.25, -23 + side * 2.1), Vector3(15.6, 0.2, 4.6), tin)
		roof.rotation_degrees.x = side * 22.0
	e.box(Vector3(1352, 1.6, -18.95), Vector3(4.2, 3.2, 0.1), Color("5e4a3a"))
	e.box(Vector3(1352, 0.25, -17.8), Vector3(5.5, 0.5, 2.2), Color("77766b"))
	e.box(Vector3(1352, 3.9, -18.9), Vector3(9.5, 0.75, 0.08), Color("d9cfa8"))
	e.label("ZEMĚDĚLSKÉ ZÁSOBOVÁNÍ", Vector3(1352, 3.9, -18.82), 64, 0.0045, Color("3b3a33"), Color("d9cfa8"))
	for i in 4:
		e.box(Vector3(1346 + i * 4.0, 2.9, -18.95), Vector3(1.2, 0.9, 0.06), Color("394049"))
	# two grain silos behind it, the first tall thing that is not a chimney
	for i in 2:
		var sx := 1364.0 + i * 5.2
		e.cyl(Vector3(sx, 5.5, -30), 2.2, 11.0, Color("b2ad9f"), false)
		e.cyl(Vector3(sx, 11.3, -30), 1.6, 0.6, Color("8e8a80"), false)
		e.cyl(Vector3(sx, 11.8, -30), 0.7, 0.5, Color("8e8a80"), false)
	e.box(Vector3(1366.6, 9.0, -30), Vector3(5.2, 0.5, 1.0), tin)
	e.cyl(Vector3(1361.2, 4.0, -28.4), 0.25, 8.0, Color("5b5d5c"), false)
	# scrap heap right where the slab breaks: a gutted car, tyres, sheets of tin
	e.box(Vector3(1341.5, 0.55, -10.5), Vector3(3.6, 1.1, 1.7), Color("6b4f3b"))
	e.box(Vector3(1341.8, 1.35, -10.5), Vector3(2.0, 0.6, 1.5), Color("5a4434"))
	for i in 4:
		e.cyl(Vector3(1338.5 + (i % 2) * 0.6, 0.15 + i * 0.28, -9.6), 0.42, 0.26, Color("2c2a29"), false)
	for i in 5:
		var sheet := e.box(Vector3(1344.0 + rng.randf_range(-1.0, 1.5), 0.25 + i * 0.12, -11.5 + rng.randf_range(-0.6, 0.6)), Vector3(2.2, 0.05, 1.3), tin.lerp(Color("8a5a36"), rng.randf()))
		sheet.rotation_degrees = Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), rng.randf_range(-15, 15))
	# allotments: three sheds, beds and a picket fence; the town gives way to gardens, the gardens to fields
	var shed_cols := [Color("5f7a5a"), Color("5a6f8a"), Color("7a6248")]
	for i in 3:
		var sx := 1373.0 + i * 6.5
		var sz := -14.5 - (i % 2) * 1.5
		e.box(Vector3(sx, 1.05, sz), Vector3(2.6, 2.1, 2.2), shed_cols[i])
		var roof := e.box(Vector3(sx, 2.28, sz), Vector3(3.0, 0.12, 2.7), Color("4a4545"))
		roof.rotation_degrees.x = 10.0
		e.box(Vector3(sx + 0.4, 0.85, sz + 1.12), Vector3(0.75, 1.7, 0.05), shed_cols[i].darkened(0.3))
		e.box(Vector3(sx - 2.6, 0.08, sz + 1.0), Vector3(2.2, 0.16, 1.4), Color("5a4630"))
		for p in 3:
			e.cyl(Vector3(sx - 3.3 + p * 0.7, 0.8, sz + 1.0), 0.03, 1.6, Color("7d6a4c"), false)
	for x in range(1369, 1392, 2):
		e.box(Vector3(x, 0.45, -11.6), Vector3(0.08, 0.9, 0.06), Color("9c8a6a"))
	e.box(Vector3(1380.0, 0.7, -11.6), Vector3(22.0, 0.07, 0.05), Color("9c8a6a"))
	e.box(Vector3(1380.0, 0.3, -11.6), Vector3(22.0, 0.07, 0.05), Color("9c8a6a"))
	# wooden poles out of the factory into the fields; the wire sags between them
	for i in 7:
		var px := 1330.0 + i * 12.0
		e.cyl(Vector3(px, 3.4, -8.6), 0.12, 6.8, Color("5e4c3b"), false)
		e.box(Vector3(px, 6.4, -8.6), Vector3(0.14, 0.12, 1.6), Color("4a3d31"))
		if i < 6:
			for zz in [-9.2, -8.0]:
				for seg in 4:
					var a := Vector3(px + seg * 3.0, 6.5 - sin(seg * PI / 4.0) * 0.45, zz)
					var b := Vector3(px + (seg + 1) * 3.0, 6.5 - sin((seg + 1) * PI / 4.0) * 0.45, zz)
					var rod := e.box((a + b) * 0.5, Vector3(0.03, a.distance_to(b), 0.03), Color("34303a"))
					rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	# broken slab plates in the near verge too, so the front edge is not a ruler line
	for i in 6:
		var b := e.box(Vector3(1343.0 + i * 2.4 + rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(4.2, 9.5)), Vector3(rng.randf_range(0.8, 1.4), 0.1, rng.randf_range(0.6, 1.1)), Color("6f6e66"))
		b.rotation_degrees = Vector3(rng.randf_range(-2, 2), rng.randf_range(0, 90), rng.randf_range(-2, 2))
	ZoneFields.Scenery._merge(e)
