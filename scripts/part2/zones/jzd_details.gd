extends RefCounted
const CONCRETE := Color("89928a")
const EDGE := Color("b7b8a0")
const RUST := Color("715048")
const DARK := Color("2b3841")

# Nodes that must stay animatable are kept out of the static batch (ZoneJzd merges each section with `live` as the keep list).
static var live: Array = []
static var tractors: Array[Node3D] = []
static var bozenka: Node3D
static var ship: Node3D

static func tractor(k: Part2Kit, pos: Vector3, yaw: float, scale_f := 1.0) -> void:
	var t := k.prop("tractor", pos, scale_f, yaw, false, false)
	if t:
		live.append(t)
		tractors.append(t)

static func entrance(k: Part2Kit) -> void:
	# Open gate: neither the arm nor either pier crosses the walking lane.
	for x in [1733, 1754]:
		k.box(Vector3(x, 1.8, -4), Vector3(0.7, 3.6, 0.7), CONCRETE)
	k.box(Vector3(1743.5, 4.0, -4), Vector3(22, 0.85, 0.3), Color("793e3d"))
	k.label("JZD RUDÝ ŘÍJEN", Vector3(1743.5, 4.0, -3.8), 96, 0.006, EDGE)
	k.box(Vector3(1744, 1.25, -7), Vector3(5.8, 2.5, 4), CONCRETE)
	k.box(Vector3(1744, 2.65, -7), Vector3(6.3, 0.3, 4.5), DARK)
	k.box(Vector3(1743.2, 1.55, -4.97), Vector3(2.6, 1, 0.08), Color("bdac75"), Color("f8bd72"), 0.35)
	k.box(Vector3(1746, 1, -4.95), Vector3(0.95, 2, 0.1), DARK)
	k.box(Vector3(1746, 1.6, -4.8), Vector3(0.5, 0.5, 0.12), EDGE)
	k.label("+", Vector3(1746, 1.6, -4.7), 64, 0.006, Color("a34841"))
	k.light(Vector3(1744, 2.4, -3.8), Color("f8bd72"), 1.5, 7)
	# gatehouse dressing: board battens, a plinth, a fascia and gutter, a chimney, shutters, a bench, a bin and a bike (the walls were bare concrete)
	for i in 11:
		k.box(Vector3(1741.4 + i * 0.52, 1.25, -4.985), Vector3(0.05, 2.4, 0.02), Color("6a746c"))
	k.box(Vector3(1744, 0.14, -4.93), Vector3(6.0, 0.28, 0.14), Color("6a6a60"))
	k.box(Vector3(1744, 2.45, -4.88), Vector3(6.4, 0.16, 0.22), Color("3a4a46"))
	for sx in [1741.9, 1744.5]:
		k.box(Vector3(sx, 1.55, -4.95), Vector3(0.34, 1.0, 0.04), Color("5a4630"))
	k.box(Vector3(1742.0, 3.5, -7.6), Vector3(0.55, 1.1, 0.55), Color("6a4a3c"))
	k.box(Vector3(1741.2, 1.3, -4.9), Vector3(0.1, 2.5, 0.1), Color("3a4a46"))
	k.box(Vector3(1747.6, 0.45, -4.5), Vector3(1.5, 0.07, 0.4), Color("7a5a3a"))
	for lx in [1747.0, 1748.2]:
		k.box(Vector3(lx, 0.22, -4.5), Vector3(0.08, 0.44, 0.3), Color("5a4630"))
	var marker := Node3D.new()
	marker.name = "JzdCheckpoint"
	marker.position = Vector3(1744, 0, 0)
	k.root.add_child(marker)
	tractor(k, Vector3(1764, 0, -5.6), -15)
	for x in [1758, 1778, 1784]:
		k.prop("hay", Vector3(x, 0, -4.8), 1.1, 20, false, false)
	_entrance_dressing(k)

# Little things around the gate so the first screens of the farm are not bare: churns, pallets, a flower bed, a wire fence, a notice board, puddles.
static func _entrance_dressing(k: Part2Kit) -> void:
	for i in 4:
		k.cyl(Vector3(1738.5 + i * 0.55, 0.42, -3.0 - (i % 2) * 0.4), 0.22, 0.84, Color("a9aeb0"), false)
		k.cyl(Vector3(1738.5 + i * 0.55, 0.86, -3.0 - (i % 2) * 0.4), 0.25, 0.07, Color("7b8183"), false)
	for i in 3:
		k.box(Vector3(1770.5, 0.07 + i * 0.14, -3.4), Vector3(1.2, 0.12, 0.9), Color("8a6a45")).rotation_degrees.y = i * 12
	k.prop("flowerbed", Vector3(1750.5, 0, -2.8), 1.0, 0, false, false)
	k.prop("barrel", Vector3(1760.5, 0, -3.3), 0.9, 0, false, false)
	k.prop("crate", Vector3(1761.8, 0, -3.6), 0.8, 25, false, false)
	for x in [1726, 1730, 1766, 1770, 1774, 1790, 1794]:
		k.prop("fence_wire", Vector3(x, 0, -9.0), 1.0, 0, false, false)
	for x in [1741.0, 1768.0, 1781.0]:
		var p := k.cyl(Vector3(x, 0.012, 1.4 + (int(x) % 3) * 0.6), 0.9, 0.012, Color("3b4d52"), false)
		p.scale = Vector3(1.0, 1.0, 0.55)
	k.box(Vector3(1757.0, 1.2, -4.6), Vector3(1.6, 1.0, 0.07), Color("a9926a"))
	k.box(Vector3(1757.0, 0.55, -4.6), Vector3(0.1, 1.1, 0.1), Color("51483d"))
	for x in [1759, 1773, 1786]:
		trough(k, x)
	for x in [1730, 1761, 1780]:
		drain(k, x)

static func barn(k: Part2Kit) -> void:
	k.prop("kravin", Vector3(1808, 0, -10), 1.3, 0, false, true)
	k.prop("kravin", Vector3(1850, 0, -29), 1.5, 0, false, false)
	# Lit openings identify the long barn even where its roof is in shadow.
	for x in [1800, 1805, 1810, 1815]:
		k.box(Vector3(x, 2.6, -9.88), Vector3(2.8, 1.1, 0.09), Color("ab9470"), Color("f5c388"), 0.65)
		for dx in [-0.95, 0, 0.95]:
			k.box(Vector3(x + dx, 2.6, -9.8), Vector3(0.08, 1.15, 0.08), DARK)
	k.light(Vector3(1802, 3.4, -5.8), Color("f5c388"), 2.0, 8)
	# Open hatch: separate walls leave a real opening facing the player (+Z).
	k.box(Vector3(1816, 0.65, -3.15), Vector3(4.1, 1.3, 0.15), CONCRETE)
	k.box(Vector3(1816, 2.85, -3.15), Vector3(4.1, 0.7, 0.15), CONCRETE)
	for x in [1814.25, 1817.75]:
		k.box(Vector3(x, 1.9, -3.15), Vector3(0.6, 1.2, 0.15), CONCRETE)
	k.box(Vector3(1816, 1.6, -4.8), Vector3(4.1, 3.2, 0.1), DARK)
	for x in [1814.0, 1818.0]:
		k.box(Vector3(x, 1.6, -4.0), Vector3(0.1, 3.2, 1.7), CONCRETE)
	k.box(Vector3(1816, 1.2, -2.8), Vector3(3.5, 0.15, 0.8), EDGE)
	k.box(Vector3(1816, 3.3, -3.5), Vector3(4.8, 0.18, 3), RUST)
	k.label("VÝDEJ MLÉKA / POSLEDNÍ SVOZ", Vector3(1816, 2.85, -2.9), 56, 0.0045, EDGE)
	# Bozenka is supplied by Part2Cast as a live witness and support shooter.
	# Leave a marker instead of baking a second body/apron into the building mesh.
	var witness := Node3D.new()
	witness.name = "BozenkaLiveMarker"
	witness.position = Vector3(1816.0, 0, -3.65)
	k.root.add_child(witness)
	# Her spare apron hangs beside the milk collection book.
	k.box(Vector3(1817, 1.75, -2.96), Vector3(0.62, 0.8, 0.06), Color("ded6b8"))
	k.box(Vector3(1816, 1.31, -2.65), Vector3(0.65, 0.06, 0.45), Color("a3afa4"))
	k.light(Vector3(1816, 2.7, -2.5), Color("f5c388"), 1.6, 6)
	# Empty enclosure, with an open foreground so emptiness reads from the game camera.
	for x in range(1790, 1808, 3):
		k.prop("fence", Vector3(x, 0, -6.8), 1, 0, false, false)
	for x in [1789, 1809]:
		k.prop("fence", Vector3(x, 0, -4.7), 1, 90, false, false)
	k.box(Vector3(1798, 1.9, -3.5), Vector3(6.8, 0.95, 0.12), Color("d3c5a2"))
	k.box(Vector3(1798, 0.03, -5.3), Vector3(18, 0.04, 3), Color("504d42"))
	for x in [1798, 1828]:
		trough(k, x)
	for x in [1804, 1823]:
		drain(k, x)

static func yard(k: Part2Kit, x0: int, x1: int) -> void:
	# Three open silage bays: long rear walls and short dividers, all behind the lane.
	for x in range(x0 + 5, x1, 13):
		trough(k, x)
		k.box(Vector3(x, 1, -10), Vector3(10, 2, 0.4), CONCRETE)
		k.box(Vector3(x, 2.04, -9.9), Vector3(10.1, 0.12, 0.55), EDGE)
		k.box(Vector3(x - 4.8, 0.85, -7), Vector3(0.4, 1.7, 6), CONCRETE)
		k.box(Vector3(x, 0.25, -7), Vector3(8.7, 0.5, 5.5), Color("555944"))
		k.prop("hay", Vector3(x + 2, 0, -12), 1.2, 0, false, false)
		k.prop("fence_wire", Vector3(x, 0, -16), 1.4, 0, false, false)
		drain(k, x + 3)
		_silage_bay(k, x)
	if x0 == 1832:
		# Tall silo establishes the farm silhouette beside the future arena.
		if k.prop("silo", Vector3(1832, 0, -16), 0.95, 90.0, false, true) == null:
			k.cyl(Vector3(1832, 6, -16), 2.5, 12, Color("647b7a"), false)
			for y in range(1, 13, 2):
				k.cyl(Vector3(1832, y, -16), 2.58, 0.1, DARK, false)
			k.cyl(Vector3(1832, 12.2, -16), 2.7, 0.35, EDGE, false)
			for y in range(1, 12):
				k.box(Vector3(1832, y, -13.38), Vector3(0.85, 0.07, 0.1), EDGE)
			for dx in [-0.48, 0.48]:
				k.box(Vector3(1832 + dx, 6, -13.38), Vector3(0.07, 11, 0.1), EDGE)
		tractor(k, Vector3(1834, 0, -12), 10)
	else:
		tractor(k, Vector3(1933, 0, -6), 160, 1.1)
		for i in range(5):
			var hx := 1927 + i * 3
			var taken := false
			for bx in range(x0 + 5, x1, 13):      # the silage bays put a stack at bx + 2 on the same line (two stacks grew into each other, audit)
				if absf(hx - (bx + 2)) < 2.6:
					taken = true
			if not taken:
				k.prop("hay", Vector3(hx, 0, -12), 1.25, 0, false, false)

# The bay as a farm would have it (docs/JZD_STREDNI_MODELY.md): panel joints with rust and water streaks on the rear wall, a cap on the divider,
# and the silage clamp itself - a low mound under a black plastic sheet held down by old tyres. All behind z -4, no colliders.
static func _silage_bay(k: Part2Kit, x: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x) * 7919
	for i in 5:      # wall panels 2 m wide: a dark joint between them, a streak below some of the joints
		var jx := x - 4.0 + i * 2.0
		k.box(Vector3(jx, 1.0, -9.78), Vector3(0.05, 1.96, 0.02), Color("4c4f45"))
		if rng.randf() < 0.6:
			k.box(Vector3(jx + rng.randf_range(0.2, 0.8), 1.35, -9.785), Vector3(0.12, rng.randf_range(0.6, 1.1), 0.015), Color("6a5a3e") if rng.randf() < 0.5 else Color("4a4d44"))
	k.box(Vector3(x - 4.8, 1.74, -7), Vector3(0.5, 0.1, 6.1), EDGE)      # cap on the divider
	# the clamp: three stepped layers of silage, the sheet laid over them a little wider and sagging at the front
	var silage := Color("6f6a3c")
	for l in 3:
		k.box(Vector3(x + 0.3, 0.6 + l * 0.32, -7.4 + l * 0.35), Vector3(8.2 - l * 1.4, 0.34, 4.4 - l * 1.1), silage)
	var sheet := Color("1c1f22")
	k.box(Vector3(x + 0.3, 1.52, -7.0), Vector3(5.9, 0.04, 2.5), sheet)
	k.box(Vector3(x + 0.3, 1.2, -5.55), Vector3(7.0, 0.04, 0.9), sheet).rotation.x = -0.55
	k.box(Vector3(x + 0.3, 0.82, -4.98), Vector3(8.3, 0.04, 0.6), sheet).rotation.x = -0.9
	# a frayed corner where the silage shows, and the tyres that weigh the sheet down
	k.box(Vector3(x + 3.6, 0.95, -5.3), Vector3(0.9, 0.3, 0.8), Color("8a8046"))
	for t in 7:
		var tx := x + 0.3 + rng.randf_range(-2.6, 2.6)
		var tz := -7.0 + rng.randf_range(-1.0, 1.0)
		k.cyl(Vector3(tx, 1.6, tz), 0.33, 0.16, Color("202020"), false)
		k.cyl(Vector3(tx, 1.69, tz), 0.17, 0.02, Color("3a3a36"), false)      # the hole, a lighter ring of dust

static func trough(k: Part2Kit, x: float) -> void:
	# Permanent concrete cover in the depth layer; the heavy's x route stays open.
	k.box(Vector3(x, 0.6, -2.3), Vector3(3.8, 1.2, 1), CONCRETE)
	k.box(Vector3(x, 1.23, -2.3), Vector3(4, 0.12, 1.12), EDGE)
	# Feed or rainwater in the trough, and a plank rim so it reads as a trough and not as a slab.
	k.box(Vector3(x, 1.3, -2.3), Vector3(3.5, 0.05, 0.8), Color("3d4a3a") if int(x) % 2 else Color("2e4552"), Color("2e5568") if int(x) % 2 == 0 else Color.BLACK, 0.12)
	for i in 3:
		k.box(Vector3(x - 1.2 + i * 1.1, 1.36, -2.3 + (i - 1) * 0.12), Vector3(0.7, 0.1, 0.45), Color("a58f50"))
	for dx in [-1.7, 1.7]:
		k.box(Vector3(x + dx, 0.3, -1.76), Vector3(0.14, 0.6, 0.06), DARK)
	var cover := k.solid(Vector3(x, 0.6, -2.3), Vector3(3.8, 1.2, 1))
	cover.name = "JzdPermanentCover%d" % int(x)
	cover.set_meta("cover_range", Vector2(x - 1.9, x + 1.9))

static func drain(k: Part2Kit, x: float) -> void:
	k.box(Vector3(x, 0.052, -0.9), Vector3(1.1, 0.025, 0.65), DARK)
	for i in range(5):
		k.box(Vector3(x - 0.4 + i * 0.2, 0.07, -0.9), Vector3(0.07, 0.02, 0.65), CONCRETE)

# Distant meshes have their own bounds, so they do not keep the barn's windows,
# witness and fence batch visible across the entire farm.
static func skyline(k: Part2Kit) -> void:
	for x in [1752, 1818, 1890, 1940]:
		var root := Node3D.new()
		root.name = "JzdHill%d" % x
		k.root.add_child(root)
		var d := Part2Kit.new(root)
		var hill := d.prop("hill", Vector3(x, -1, -53), 1, 0, false, false)
		if hill:
			hill.scale = Vector3(5.8, .32, 1.5)
			for mesh in hill.find_children("*", "MeshInstance3D", true, false):
				for surface in mesh.mesh.get_surface_count():
					mesh.set_surface_override_material(surface, Art.visual.material(Color("334b45"), .96))
		Art.merge_static(root, [])
		for mesh in root.find_children("Merged", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ship_root := Node3D.new()
	ship_root.name = "JzdDistantShip"
	# Mateřská loď se odhalí až při odletu posledního svozu.
	ship_root.visible = false
	k.root.add_child(ship_root)
	var sky := Part2Kit.new(ship_root)
	# A remote silhouette only; no active saucer, beam, cows or finale event.
	ship = sky.prop("mothership", Vector3(1866, 20, -43), 0.9, 0, false, false)
	if ship:
		for mesh: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = Art.visual.material(Color("253f43"), .97, 0, 6)
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The silhouette stays a separate node so JzdLife can let it drift; the rest of the skyline is batched.
	Art.merge_static(ship_root, [ship] if ship else [])
	for mesh in ship_root.find_children("Merged", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
