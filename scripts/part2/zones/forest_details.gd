extends RefCounted
# Hand-built landmarks, batched separately from the treeline.
const Nature = preload("res://scripts/part2/zones/nature.gd")
const WOOD := Color("51483d")
const CUT := Color("a89570")
const CYAN := Color("6be7d1")

static func build(k: Part2Kit) -> void:
	var root := Node3D.new()
	root.name = "ForestLandmarks"
	k.root.add_child(root)
	var d := Part2Kit.new(root)
	for x in [1558, 1594, 1622, 1640, 1698, 1720]:
		stump(d, x, -3.4)
		# Felled trunks flank the lane without trapping runners or the heavy.
		var ty := 0.42 + Nature.height(x + 2.0, -3.6, 1.0)      # the track is bumpy: logs follow it
		d.cyl(Vector3(x + 2, ty, -3.6), 0.4, 3.4, WOOD)
		d.cyl(Vector3(x + 3.72, ty, -3.6), 0.33, 0.035, CUT)
	# Low log cover at roughly twelve-metre intervals, clear of the heavy lane.
	# The range metadata is for the integrator; Part2Kit has no active-cover API.
	for x in [1564, 1576, 1588, 1600, 1612, 1624, 1636, 1648, 1680, 1694]:
		var cy := 0.48 + Nature.height(float(x), -2.3, 1.0)
		d.cyl(Vector3(x, cy, -2.3), 0.48, 3.4, WOOD)
		d.cyl(Vector3(x + 1.72, cy, -2.3), 0.4, 0.025, CUT)
		var cover := d.solid(Vector3(x, cy, -2.3), Vector3(3.4, 0.96, 0.96))
		cover.name = "ForestLogCover%d" % x
		cover.set_meta("cover_range", Vector2(x - 1.7, x + 1.7))
	for i in range(13):
		var x := 1556.0 + i * 13.0
		d.cyl(Vector3(x, 2.6, -5.0), 0.2 + (i % 3) * 0.09, 5.2, Color("807661"), false)
		d.box(Vector3(x, 1.35, -4.74), Vector3(0.14, 0.25, 0.05), CYAN, CYAN, 0.7)
	van(d, 1600.0)
	# Recognisable spruce, with the yellow cattle tag visibly snagged on a branch.
	d.prop("pine2", Vector3(1672, 0, -4.6), 1.25, 25, false, false)
	d.box(Vector3(1670.4, 4.25, -2.9), Vector3(0.36, 0.5, 0.08), Color("e4bb54"))
	d.label("7", Vector3(1670.4, 4.25, -2.84), 48, 0.005, Color("302e29"))
	# Hunting high seat: slanted legs with cross braces, plank floor, back and side walls, a low front rail (camera side), mossy roof, lamp and a real ladder.
	var sx := 1665.8
	var plank := Color("7b6444")
	for dx in [-1.2, 1.2]:
		for z in [-5.8, -3.2]:
			var leg := d.box(Vector3(sx + dx * 1.08, 1.4, z), Vector3(.17, 2.9, .17), WOOD)
			leg.rotation_degrees.z = -dx * 2.5
	for z in [-5.8, -3.2]:
		for y in [0.8, 1.7]:
			d.box(Vector3(sx, y, z), Vector3(2.7, .08, .08), CUT)
			var br := d.box(Vector3(sx, y + 0.45, z), Vector3(3.0, .07, .07), WOOD)
			br.rotation_degrees.z = 17 if y < 1.0 else -17
	d.box(Vector3(sx, 2.72, -4.5), Vector3(3.0, .16, 3.0), plank)
	d.box(Vector3(sx, 3.55, -6.0), Vector3(3.0, 1.7, .1), plank)                            # back wall
	for dx in [-1.5, 1.5]:
		d.box(Vector3(sx + dx, 3.55, -4.5), Vector3(.1, 1.7, 3.0), plank)                   # side walls
	d.box(Vector3(sx, 3.35, -3.0), Vector3(3.0, .08, .09), WOOD)                            # front rail, the ranger stays visible above it
	d.box(Vector3(sx, 3.05, -3.0), Vector3(3.0, .06, .09), WOOD)
	for dx in [-1.4, 1.4]:
		d.box(Vector3(sx + dx, 3.2, -3.0), Vector3(.1, .95, .1), WOOD)
	var roof := d.box(Vector3(sx, 4.75, -4.5), Vector3(3.8, .12, 3.7), Color("4d5a4a"))
	roof.rotation_degrees.x = -5
	d.box(Vector3(sx, 4.87, -4.9), Vector3(3.5, .08, 3.0), Color("5a6b4c"))
	d.box(Vector3(sx + 0.9, 4.2, -3.2), Vector3(.12, .2, .12), Color("ffd89a"), Color("ffc57d"), 1.0)
	d.light(Vector3(sx + 0.9, 4.0, -2.9), Color("ffc57d"), 1.3, 6.0)
	for dx in [-.36, .36]:
		var rail := d.box(Vector3(1664.2 + dx, 1.45, -3.1), Vector3(.07, 3.0, .09), WOOD)
		rail.rotation_degrees.z = -dx * 0 + 3
	for i in 9:
		d.box(Vector3(1664.2 + i * 0.02, .25 + i * .32, -3.1), Vector3(.7, .06, .08), CUT)
	var hajny := d.prop("villager_old", Vector3(1665.8, 2.8, -4.5), 1.0, 0, false, false)
	if hajny:
		hajny.name = "HajnyOnStand"
		hajny.set_meta("support_actor", "hunter")
		for limb in ["LegL", "LegR"]:
			var leg := hajny.find_child(limb, true, false) as Node3D
			if leg:
				leg.rotation_degrees.z = 0
	d.label("HAJNÝ / LESNÍ HLÍDKA", Vector3(1665.5, 2.3, -3.2), 48, 0.0035, Color("e3d7bb"))
	# Camera on a stump, a loose film strip and the actual print.
	stump(d, 1668, -1.5)
	d.box(Vector3(1668, 0.93, -1.45), Vector3(0.55, 0.32, 0.24), Color("242b32"))
	var lens := d.cyl(Vector3(1668, 0.94, -1.23), 0.13, 0.19, Color("98a6ad"), false)
	lens.rotation_degrees.x = 90
	d.box(Vector3(1668.5, 0.78, -1.3), Vector3(0.23, 0.025, 0.7), Color("473627"))
	d.box(Vector3(1668, 1.34, -1.3), Vector3(1.15, 0.88, 0.045), Color("d6cfb5"))
	d.box(Vector3(1668, 1.4, -1.265), Vector3(1.0, 0.64, 0.02), Color("34484e"))
	d.box(Vector3(1668, 1.58, -1.24), Vector3(0.65, 0.09, 0.02), Color("141f2b"))
	for i in range(4):
		d.box(Vector3(1668, 1.18 + i * 0.08, -1.24), Vector3(0.6 - i * 0.12, 0.075, 0.02), Color("82b6ac"))
	for x in [1667.85, 1668.12]:
		d.box(Vector3(x, 1.3, -1.21), Vector3(0.17, 0.08, 0.02), Color("eee3cc"))
		d.box(Vector3(x + 0.1, 1.33, -1.21), Vector3(0.06, 0.07, 0.02), Color("eee3cc"))
		d.box(Vector3(x - 0.02, 1.31, -1.19), Vector3(0.05, 0.05, 0.02), Color("273036"))
		for dx in [-0.055, 0.055]:
			d.box(Vector3(x + dx, 1.24, -1.21), Vector3(0.025, 0.07, 0.02), Color("eee3cc"))
	d.label("stádo č. 7 / nad pasekou / výška dva smrky", Vector3(1668, 0.38, -1.0), 40, 0.0028, CUT)
	shelter(d, 1708)
	d.label("JZD RUDÝ ŘÍJEN →", Vector3(1720, 2.3, -2), 64, 0.004, CUT)
	Art.merge_static(root, [hajny] if hajny != null else [])

static func stump(k: Part2Kit, x: float, z: float) -> void:
	k.cyl(Vector3(x, 0.36, z), 0.65, 0.72, WOOD, false)
	k.cyl(Vector3(x, 0.73, z), 0.59, 0.035, CUT, false)
	k.cyl(Vector3(x, 0.75, z), 0.28, 0.015, WOOD, false)

static func shelter(k: Part2Kit, x: float) -> void:
	for dx in [-2.6, 2.6]:
		for z in [-6.5, -3.3]:
			k.box(Vector3(x + dx, 1.5, z), Vector3(0.23, 3, 0.23), WOOD)
	for i in range(8):
		k.box(Vector3(x, 0.32 + i * 0.31, -6.5), Vector3(5.6, 0.25, 0.17), WOOD)
	var roof := k.box(Vector3(x, 3.15, -4.8), Vector3(6.3, 0.22, 4.5), Color("303b3b"))
	roof.rotation_degrees.x = -8
	k.box(Vector3(x, 0.55, -5.1), Vector3(4.2, 0.22, 0.65), CUT)
	k.box(Vector3(x + 1.7, 1.5, -3.2), Vector3(0.75, 0.7, 0.18), Color("d0d7bd"))
	k.label("+", Vector3(x + 1.7, 1.5, -3.08), 96, 0.005, Color("a95246"))
	k.label("LESNICKÝ PŘÍSTŘEŠEK", Vector3(x, 2.7, -3.1), 56, 0.0035, CUT)
	k.box(Vector3(x - 1.8, 2.2, -3.3), Vector3(0.23, 0.4, 0.23), Color("e4ba73"), Color("ffc57d"), 1.2)
	k.light(Vector3(x - 1.8, 2.1, -2.9), Color("ffc57d"), 2.0, 7)
	var marker := Node3D.new()
	marker.name = "ForestCheckpoint"
	marker.position = Vector3(x, 0, 0)
	k.root.add_child(marker)

static func van(k: Part2Kit, x: float) -> void:
	# An Avia-style milk lorry: chassis, white box body with a blue stripe, round-nosed cab, mudguards, lamps, mirrors and the churns on the load bed.
	var z := -4.3
	var white := Color("d9d6c3")
	var blue := Color("2f5f86")
	k.box(Vector3(x, 0.62, z), Vector3(5.4, 0.3, 1.9), Color("2b3236"))                                  # chassis
	k.box(Vector3(x - 0.8, 1.75, z), Vector3(3.6, 1.85, 2.15), white)                                    # box body
	k.box(Vector3(x - 0.8, 1.45, z), Vector3(3.64, 0.34, 2.19), blue)                                    # stripe
	k.box(Vector3(x - 0.8, 2.72, z), Vector3(3.7, 0.1, 2.25), Color("b9b6a4"))                           # roof rim
	k.box(Vector3(x + 1.85, 1.35, z), Vector3(1.55, 1.25, 2.05), blue.lightened(0.1))                    # cab lower
	var cab := k.box(Vector3(x + 1.75, 2.15, z), Vector3(1.25, 0.8, 1.95), white)                        # cab upper
	cab.rotation_degrees.z = 0
	k.box(Vector3(x + 2.42, 2.14, z), Vector3(0.05, 0.62, 1.7), Color("8fb4c4"), Color("c9a870"), 0.25)   # windscreen
	k.box(Vector3(x + 1.85, 2.16, z + 1.0), Vector3(0.95, 0.52, 0.04), Color("8fb4c4"), Color("e9c48a"), 0.3)   # side window
	k.box(Vector3(x + 2.66, 0.98, z), Vector3(0.14, 0.34, 2.1), Color("c8c5b3"))                         # bumper
	for dz in [-0.7, 0.7]:
		k.box(Vector3(x + 2.58, 1.2, z + dz), Vector3(0.1, 0.24, 0.3), Color("fff3c8"), Color("ffd98a"), 1.2)   # headlamps
	k.box(Vector3(x + 2.62, 1.5, z), Vector3(0.06, 0.18, 0.9), Color("2b3236"))                          # grille
	k.box(Vector3(x + 1.2, 2.55, z + 1.18), Vector3(0.1, 0.4, 0.06), Color("2b3236"))                    # mirror arm
	k.box(Vector3(x + 1.2, 2.62, z + 1.3), Vector3(0.1, 0.3, 0.2), Color("2b3236"))                      # mirror
	for dx in [-1.9, 1.7]:
		for dz in [-1.1, 1.1]:
			var wheel := k.cyl(Vector3(x + dx, 0.5, z + dz), 0.52, 0.3, Color("1f2527"), false)
			wheel.rotation_degrees.x = 90
			var hub := k.cyl(Vector3(x + dx, 0.5, z + dz * 1.14), 0.22, 0.04, Color("a8a58f"), false)
			hub.rotation_degrees.x = 90
		k.box(Vector3(x + dx, 0.98, z + 0.0), Vector3(1.25, 0.1, 2.25), Color("2b3236"))                  # mudguard bridge
	k.label("MLÉKÁRNA\nJZD RUDÝ ŘÍJEN", Vector3(x - 0.8, 1.9, z + 1.1), 52, 0.0038, blue)
	# churns on the step behind the box
	for i in 3:
		k.cyl(Vector3(x - 3.0 - i * 0.5, 0.45, z + 0.3 * (i % 2)), 0.22, 0.7, Color("a9aeb0"), false)
		k.cyl(Vector3(x - 3.0 - i * 0.5, 0.86, z + 0.3 * (i % 2)), 0.25, 0.08, Color("7b8183"), false)
	k.light(Vector3(x + 2.9, 1.3, z + 0.3), Color("ffd98a"), 1.4, 6)
