class_name ShipDensity
extends RefCounted
# Density pass for the inside of the mother ship (2026-11-06, round 10 of the part 3/4 density work). Part 1 has ~2500 objects per 100 m of route,
# the ship had ~100: bare walls with ribs and a few props. This builds the surface detail with instancing (MultiMesh) so it costs few draw calls:
#   - the back wall tiled with textured plates (plain, louvre vents, dark screens, hazard bands, hatches) in tone-varied patches,
#   - a floor of diamond-plate tiles with seams and teal grating, painted lane arrows,
#   - ceiling girders and a duct with joints, hanging lamps on chains,
#   - a catwalk along the wall with railings and legs, a cable tray with rungs,
#   - gas bottles, barrels, extinguishers, first-aid boxes, pressure gauges, rows of LEDs, cables across the floor,
#   - stencilled wall codes.
# The textures are drawn here (no files). Decoration only: nothing in the lane (|z| < 2.7), no colliders.
# Rooms are listed in ROOMS; the bridge, the hall's racks and the deck are dressed by ShipDensity2 (the next round).

const ROOMS := [      # x0, x1, wall height, tag
	[5060.0, 5150.0, 11.0, "A"], [5150.0, 5232.0, 11.0, "LAB"], [5232.0, 5300.0, 11.0, "B"], [5300.0, 5400.0, 15.0, "TOWER"], [5400.0, 5502.0, 16.0, "HALL"], [5502.0, Part4Build.BRIDGE_X0, 11.0, "C"]]

static var _tex := {}

class Batch:
	var mesh: Mesh
	var mat: Material
	var xf: Array[Transform3D] = []
	var col: Array[Color] = []

	func _init(m: Mesh, mt: Material) -> void:
		mesh = m
		mat = mt

	func add(t: Transform3D, c := Color.WHITE) -> void:
		xf.append(t)
		col.append(c)

	func flush(parent: Node3D, title: String) -> void:
		if xf.is_empty():
			return
		var mi := MultiMeshInstance3D.new()
		mi.name = title
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = xf.size()
		for i in xf.size():
			mm.set_instance_transform(i, xf[i])
			mm.set_instance_color(i, col[i])
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

static func build(k: Part2Kit) -> void:
	var root := Node3D.new()
	root.name = "ShipDensity"
	k.root.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7070
	for r in ROOMS:
		var room := Node3D.new()
		room.name = "Dense" + String(r[3])
		root.add_child(room)
		_room(room, float(r[0]), float(r[1]), float(r[2]), String(r[3]), rng)

# ------------------------------------------------------------ materials and textures
static func _plate_mat(variant: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _plate_tex(variant)
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.75
	m.metallic = 0.15
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

static func _solid(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	m.metallic = 0.2
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

# A 128 px plate: bevelled border, rivets in the corners, brushed streaks, and per variant a feature in the middle.
static func _plate_tex(variant: int) -> Texture2D:
	var key := "plate%d" % variant
	if _tex.has(key):
		return _tex[key]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + variant
	var base := Color(0.8, 0.82, 0.86)
	img.fill(base)
	for i in 90:      # brushed streaks
		var y := rng.randi_range(0, n - 1)
		var x := rng.randi_range(0, n - 30)
		img.fill_rect(Rect2i(x, y, rng.randi_range(8, 30), 1), base.lightened(rng.randf_range(-0.07, 0.06)))
	img.fill_rect(Rect2i(0, 0, n, 3), Color(0.32, 0.34, 0.4))      # the groove between plates
	img.fill_rect(Rect2i(0, n - 3, n, 3), Color(0.32, 0.34, 0.4))
	img.fill_rect(Rect2i(0, 0, 3, n), Color(0.32, 0.34, 0.4))
	img.fill_rect(Rect2i(n - 3, 0, 3, n), Color(0.32, 0.34, 0.4))
	img.fill_rect(Rect2i(3, 3, n - 6, 1), Color(0.97, 0.98, 1.0))      # lit upper edge
	img.fill_rect(Rect2i(3, 3, 1, n - 6), Color(0.95, 0.96, 1.0))
	img.fill_rect(Rect2i(3, n - 5, n - 6, 2), Color(0.5, 0.52, 0.58))      # shaded lower edge
	for c in [Vector2i(10, 10), Vector2i(n - 11, 10), Vector2i(10, n - 11), Vector2i(n - 11, n - 11)]:
		img.fill_rect(Rect2i(c.x - 3, c.y - 3, 7, 7), Color(0.38, 0.4, 0.46))      # rivet seat
		img.fill_rect(Rect2i(c.x - 2, c.y - 2, 4, 4), Color(0.9, 0.92, 0.96))
	match variant:
		1:      # louvre vent
			img.fill_rect(Rect2i(26, 30, 76, 68), Color(0.22, 0.24, 0.3))
			for i in 8:
				img.fill_rect(Rect2i(30, 34 + i * 8, 68, 4), Color(0.7, 0.72, 0.78))
				img.fill_rect(Rect2i(30, 38 + i * 8, 68, 2), Color(0.1, 0.11, 0.14))
		2:      # dark screen with faint lines
			img.fill_rect(Rect2i(20, 26, 88, 76), Color(0.2, 0.22, 0.28))
			img.fill_rect(Rect2i(24, 30, 80, 68), Color(0.05, 0.12, 0.14))
			for i in 14:
				img.fill_rect(Rect2i(28, 34 + i * 4, rng.randi_range(20, 70), 1), Color(0.2, 0.55, 0.55))
		3:      # hazard band and a stencil bar
			for i in 12:
				img.fill_rect(Rect2i(8 + i * 10, 84, 5, 16), Color(0.9, 0.7, 0.15))
				img.fill_rect(Rect2i(13 + i * 10, 84, 5, 16), Color(0.15, 0.15, 0.17))
			img.fill_rect(Rect2i(24, 36, 80, 14), Color(0.22, 0.24, 0.3))
			img.fill_rect(Rect2i(30, 41, 40, 4), Color(0.85, 0.85, 0.8))
		4:      # round hatch with a handle
			for y in range(24, 104):
				for x in range(24, 104):
					var d := Vector2(x - 64, y - 64).length()
					if d < 36.0:
						img.set_pixel(x, y, Color(0.34, 0.36, 0.42) if d > 31.0 else Color(0.68, 0.7, 0.76))
			img.fill_rect(Rect2i(54, 60, 20, 8), Color(0.2, 0.2, 0.24))
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t

static func _floor_mat() -> StandardMaterial3D:
	if _tex.has("floor"):
		return _tex["floor"]
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.72, 0.74, 0.8))
	for y in n:
		for x in n:
			var a := (x + y) % 16
			var b := (x - y + 256) % 16
			if a < 3 or b < 3:
				img.set_pixel(x, y, Color(0.95, 0.97, 1.0) if (a < 2 or b < 2) else Color(0.5, 0.52, 0.58))
	img.fill_rect(Rect2i(0, 0, n, 2), Color(0.25, 0.27, 0.33))
	img.fill_rect(Rect2i(0, 0, 2, n), Color(0.25, 0.27, 0.33))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.metallic = 0.3
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_tex["floor"] = m
	return m

# ------------------------------------------------------------ one room
# Each room has its own tone of plates and floor (2026-11-22: all rooms read as one long lavender corridor), matched by the light wash
# of ShipRooms: A steel blue, the lab sea green, B the old violet, the reactor tower rust red, the cow hall warm straw, C (engine room) bronze.
const ROOM_TONE := {"A": "3e5f8c", "LAB": "3c7a66", "B": "54546b", "TOWER": "7c4846", "HALL": "806644", "C": "7c5a3c"}

static func _room(parent: Node3D, x0: float, x1: float, h: float, tag: String, rng: RandomNumberGenerator) -> void:
	var tone := Color(String(ROOM_TONE.get(tag, "54546b")))
	_wall_plates(parent, x0, x1, h, tone, rng, tag in ["A", "B", "C"])
	_floor_tiles(parent, x0, x1, tone, rng)
	if tag != "TOWER":      # the reactor tower has its own core, floors and stairs: no girders or catwalk through them (2026-11-15: its back wall was a bare slab)
		_ceiling(parent, x0, x1, h, rng)
	if tag != "HALL" and tag != "TOWER":
		_catwalk(parent, x0, x1, rng)
	_wall_fittings(parent, x0, x1, h, tag, rng)
	_floor_clutter(parent, x0, x1, rng)

# `calm`: the corridors leave about every third bay bare (2026-11-22: the endless grid of the same plates fought the enemies and the doors for
# attention). The skip has its own seeded generator, so the other rooms and the rest of the dressing keep their old random layout.
static func _wall_plates(parent: Node3D, x0: float, x1: float, h: float, tone: Color, rng: RandomNumberGenerator, calm := false) -> void:
	var skip := RandomNumberGenerator.new()
	skip.seed = int(x0) * 31 + 7
	var quad := QuadMesh.new()
	quad.size = Vector2(2.7, 1.9)
	var batches: Array[Batch] = []
	for v in 5:
		batches.append(Batch.new(quad, _plate_mat(v)))
	var rows := int(floor((h - 2.4) / 2.0))
	var patch_tone := tone
	var x := x0 + 3.0
	while x < x1 - 3.0:
		patch_tone = tone.lightened(rng.randf_range(-0.12, 0.1)) if rng.randf() < 0.45 else patch_tone      # patches of tone, as if panels were swapped one by one
		var bare := calm and skip.randf() < 0.34
		for side in 2:
			var cx := x + 1.55 + side * 2.9
			if cx > x1 - 1.5:
				continue
			for r in rows:
				var y := 2.9 + r * 2.0
				var roll := rng.randf()
				var v := 0
				if roll > 0.55 and roll <= 0.7:
					v = 1
				elif roll > 0.7 and roll <= 0.82:
					v = 2
				elif roll > 0.82 and roll <= 0.9:
					v = 3
				elif roll > 0.9:
					v = 4
				var t := patch_tone.lightened(rng.randf_range(-0.08, 0.08))
				if bare:
					continue
				batches[v].add(Transform3D(Basis.IDENTITY, Vector3(cx, y, -5.79)), t)
		x += 6.0
	for i in batches.size():
		batches[i].flush(parent, "Plates%d" % i)

static func _floor_tiles(parent: Node3D, x0: float, x1: float, tone: Color, rng: RandomNumberGenerator) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.9, 1.9)
	var b := Batch.new(quad, _floor_mat())
	var seams := Batch.new(BoxMesh.new(), _solid(Color(0.1, 0.12, 0.16)))
	var teal := Batch.new(BoxMesh.new(), _solid(Color("3fc7c4"), 1.4))
	var x := x0 + 1.0
	while x < x1 - 0.5:
		for zi in 5:
			var z := -4.2 + zi * 2.0
			var rot := Basis(Vector3.RIGHT, -PI * 0.5)
			b.add(Transform3D(rot, Vector3(x, 0.012, z)), tone.darkened(rng.randf_range(0.18, 0.34)).lightened(rng.randf_range(0.0, 0.08)))
		if rng.randf() < 0.22:      # a grating with the light of the machinery below
			teal.add(Transform3D(Basis.from_scale(Vector3(1.4, 0.02, 0.35)), Vector3(x, 0.02, -3.4)), Color.WHITE)
		x += 2.0
	var s := x0 + 2.0
	while s < x1:
		seams.add(Transform3D(Basis.from_scale(Vector3(0.05, 0.02, 12.0)), Vector3(s, 0.011, -0.2)), Color.WHITE)
		s += 2.0
	b.flush(parent, "FloorPlates")
	seams.flush(parent, "FloorSeams")
	teal.flush(parent, "FloorGrates")

static func _ceiling(parent: Node3D, x0: float, x1: float, h: float, rng: RandomNumberGenerator) -> void:
	var steel := _solid(Color(0.34, 0.37, 0.43))
	var dark := _solid(Color(0.17, 0.19, 0.24))
	var girders := Batch.new(BoxMesh.new(), steel)
	var ducts := Batch.new(BoxMesh.new(), dark)
	var bands := Batch.new(BoxMesh.new(), steel)
	var chains := Batch.new(BoxMesh.new(), dark)
	var lamps := Batch.new(BoxMesh.new(), _solid(Color(0.9, 0.97, 1.0), 2.0))
	var y := h - 0.3
	var x := x0 + 2.0
	while x < x1:
		girders.add(Transform3D(Basis.from_scale(Vector3(0.4, 0.55, 10.0)), Vector3(x, y, -1.0)), Color.WHITE)      # cross girders
		girders.add(Transform3D(Basis.from_scale(Vector3(5.0, 0.2, 0.2)), Vector3(x + 2.5, y - 0.25, 3.5)), Color.WHITE)
		x += 6.0
	x = x0 + 0.5      # the duct runs the length of the room with a joint every 5 m
	while x < x1 - 4.0:
		ducts.add(Transform3D(Basis.from_scale(Vector3(4.6, 1.0, 1.3)), Vector3(x + 2.3, y - 1.2, -4.2)), Color.WHITE.lightened(rng.randf_range(-0.1, 0.1)))
		bands.add(Transform3D(Basis.from_scale(Vector3(0.22, 1.15, 1.45)), Vector3(x + 4.7, y - 1.2, -4.2)), Color.WHITE)
		x += 4.9
	x = x0 + 8.0
	while x < x1 - 4.0:      # lamps hanging on chains, in front of the lane's far side
		var drop := rng.randf_range(1.6, 2.6)
		chains.add(Transform3D(Basis.from_scale(Vector3(0.05, drop, 0.05)), Vector3(x, y - drop * 0.5, -3.3)), Color.WHITE)
		lamps.add(Transform3D(Basis.from_scale(Vector3(1.6, 0.14, 0.5)), Vector3(x, y - drop - 0.05, -3.3)), Color.WHITE)
		x += rng.randf_range(11.0, 17.0)
	girders.flush(parent, "Girders")
	ducts.flush(parent, "Ducts")
	bands.flush(parent, "DuctBands")
	chains.flush(parent, "Chains")
	lamps.flush(parent, "HangLamps")

static func _catwalk(parent: Node3D, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var steel := _solid(Color(0.4, 0.43, 0.5))
	var dark := _solid(Color(0.2, 0.22, 0.28))
	var deck := Batch.new(BoxMesh.new(), steel)
	var posts := Batch.new(BoxMesh.new(), dark)
	var rails := Batch.new(BoxMesh.new(), steel)
	var legs := Batch.new(BoxMesh.new(), dark)
	var rungs := Batch.new(BoxMesh.new(), dark)
	var from := x0 + 14.0
	var to := x1 - 8.0
	if to - from < 12.0:
		return
	var y := 5.9
	deck.add(Transform3D(Basis.from_scale(Vector3(to - from, 0.12, 1.3)), Vector3((from + to) * 0.5, y, -4.55)), Color.WHITE)
	var x := from
	while x <= to:
		posts.add(Transform3D(Basis.from_scale(Vector3(0.08, 1.1, 0.08)), Vector3(x, y + 0.58, -3.92)), Color.WHITE)
		x += 3.0
	x = from
	while x <= to:
		legs.add(Transform3D(Basis.from_scale(Vector3(0.22, y, 0.22)), Vector3(x, y * 0.5, -3.95)), Color.WHITE)
		x += 9.0
	for ry in [y + 0.55, y + 1.1]:
		rails.add(Transform3D(Basis.from_scale(Vector3(to - from, 0.06, 0.06)), Vector3((from + to) * 0.5, ry, -3.92)), Color.WHITE)
	var rx := from
	while rx < to:      # the underside: cross struts
		rungs.add(Transform3D(Basis.from_scale(Vector3(0.1, 0.3, 1.3)), Vector3(rx, y - 0.21, -4.55)), Color.WHITE)
		rx += 0.75
	for i in 2:      # steps up at the ends
		var sx := from - 0.6 - i * 0.55
		deck.add(Transform3D(Basis.from_scale(Vector3(0.6, 0.1, 1.2)), Vector3(sx, y - 1.0 - i * 1.0, -4.55)), Color.WHITE)
	deck.flush(parent, "CatwalkDeck")
	posts.flush(parent, "CatwalkPosts")
	rails.flush(parent, "CatwalkRails")
	legs.flush(parent, "CatwalkLegs")
	rungs.flush(parent, "CatwalkStruts")

static func _wall_fittings(parent: Node3D, x0: float, x1: float, h: float, tag: String, rng: RandomNumberGenerator) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.5
	cyl.height = 1.0
	cyl.radial_segments = 8
	var led_teal := Batch.new(BoxMesh.new(), _solid(Color("3fc7c4"), 2.2))
	var led_amber := Batch.new(BoxMesh.new(), _solid(Color("e0a040"), 2.2))
	var led_mag := Batch.new(BoxMesh.new(), _solid(Color("3fc7c4"), 2.2))
	var led_green := Batch.new(BoxMesh.new(), _solid(Color("3fc7c4"), 2.2))
	var tray := Batch.new(BoxMesh.new(), _solid(Color(0.3, 0.33, 0.4)))
	var rungs := Batch.new(BoxMesh.new(), _solid(Color(0.22, 0.24, 0.3)))
	var bottles := Batch.new(cyl, _solid(Color.WHITE))
	var gauges := Batch.new(cyl, _solid(Color(0.9, 0.92, 0.95)))
	var kits := Batch.new(BoxMesh.new(), _solid(Color(0.95, 0.95, 0.93)))
	var crosses := Batch.new(BoxMesh.new(), _solid(Color(0.85, 0.15, 0.15), 0.4))
	var flange := Batch.new(cyl, _solid(Color(0.36, 0.4, 0.46)))
	# a cable tray with rungs near the top, flanges on the long pipes, rows of status LEDs in the ribs' bays
	var ty := h - 2.4
	tray.add(Transform3D(Basis.from_scale(Vector3(x1 - x0 - 2.0, 0.06, 0.45)), Vector3((x0 + x1) * 0.5, ty, -5.45)), Color.WHITE)
	var rx := x0 + 1.5
	while rx < x1 - 1.0:
		rungs.add(Transform3D(Basis.from_scale(Vector3(0.05, 0.05, 0.45)), Vector3(rx, ty + 0.04, -5.45)), Color.WHITE)
		rx += 0.6
	var fx := x0 + 2.0
	while fx < x1:
		for fy in [h - 0.9, h - 1.35, 0.6]:
			flange.add(Transform3D(Basis.from_scale(Vector3(0.42 if fy > 5.0 else 0.26, 0.2, 0.42 if fy > 5.0 else 0.26)).rotated(Vector3.BACK, PI * 0.5), Vector3(fx, fy, -5.45)), Color.WHITE)
		fx += 4.0
	var bx := x0 + 3.0
	while bx < x1 - 1.0:
		for i in 2:      # a restrained LED strip in the bay: six lamps in a row, three colours chosen at random
			var c := rng.randf()
			var b := led_teal if c < 0.45 else (led_amber if c < 0.7 else (led_green if c < 0.9 else led_mag))
			b.add(Transform3D(Basis.from_scale(Vector3(0.12, 0.12, 0.05)), Vector3(bx + 0.9 + i * 0.28, 2.15, -5.7)), Color.WHITE)
		if rng.randf() < 0.55:      # a gauge
			gauges.add(Transform3D(Basis.from_scale(Vector3(0.34, 0.06, 0.34)).rotated(Vector3.RIGHT, PI * 0.5), Vector3(bx + 4.2, 2.8 + rng.randf_range(-0.3, 0.3), -5.68)), Color.WHITE)
			led_amber.add(Transform3D(Basis.from_scale(Vector3(0.03, 0.14, 0.02)).rotated(Vector3.BACK, rng.randf_range(-1.0, 1.0)), Vector3(bx + 4.2, 2.8, -5.64)), Color.WHITE)
		if rng.randf() < 0.12:      # a first-aid box with a cross (was 0.3: two or three red crosses in every picture of the ship)
			kits.add(Transform3D(Basis.from_scale(Vector3(0.6, 0.5, 0.18)), Vector3(bx + 1.9, 1.7, -5.65)), Color.WHITE)
			crosses.add(Transform3D(Basis.from_scale(Vector3(0.3, 0.08, 0.04)), Vector3(bx + 1.9, 1.7, -5.55)), Color.WHITE)
			crosses.add(Transform3D(Basis.from_scale(Vector3(0.08, 0.3, 0.04)), Vector3(bx + 1.9, 1.7, -5.55)), Color.WHITE)
		if rng.randf() < 0.35:      # an extinguisher
			bottles.add(Transform3D(Basis.from_scale(Vector3(0.3, 0.8, 0.3)), Vector3(bx + 5.3, 1.1, -5.4)), Color(0.85, 0.15, 0.12))
		bx += 6.0
	# gas bottles and barrels along the foot of the wall, in groups
	var gx := x0 + rng.randf_range(4.0, 12.0)
	while gx < x1 - 4.0:
		var n := rng.randi_range(2, 5)
		for i in n:
			var tall := rng.randf() < 0.5
			var c: Color = [Color(0.2, 0.55, 0.7), Color(0.85, 0.8, 0.3), Color(0.9, 0.9, 0.92), Color(0.5, 0.25, 0.2)][rng.randi() % 4]
			bottles.add(Transform3D(Basis.from_scale(Vector3(0.45, 1.5 if tall else 0.9, 0.45)), Vector3(gx + i * 0.6, (1.5 if tall else 0.9) * 0.5, -5.15 + (i % 2) * 0.35)), c)
		gx += rng.randf_range(14.0, 24.0)
	for b in [led_teal, led_amber, led_mag, led_green, tray, rungs, bottles, gauges, kits, crosses, flange]:
		(b as Batch).flush(parent, "Fit")
	# stencilled codes on the plates
	var sx := x0 + 6.0
	var cnt := 0
	while sx < x1 - 4.0:
		var codes := ["Č-%d%s" % [rng.randi_range(1, 9), "ABCDEF"[rng.randi() % 6]], "SEKCE %d" % rng.randi_range(2, 19), "↑ VÝTAH", "RÁMEC %d-%d" % [rng.randi_range(10, 99), rng.randi_range(1, 9)], "!! NAPĚTÍ"]
		var lbl := Label3D.new()
		lbl.text = codes[cnt % codes.size()]
		lbl.font_size = 64
		lbl.pixel_size = 0.0042
		lbl.modulate = Color(0.88, 0.92, 0.6, 0.85) if cnt % 3 else Color(0.5, 1.0, 0.95, 0.85)
		lbl.outline_size = 0
		lbl.position = Vector3(sx, 3.0 + (cnt % 3) * 2.0, -5.74)
		lbl.shaded = false
		AlienScript.apply(lbl)
		parent.add_child(lbl)
		sx += 30.0
		cnt += 1

# Cables snaking across the floor, and arrows painted along the lane.
static func _floor_clutter(parent: Node3D, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var cable := Batch.new(BoxMesh.new(), _solid(Color(0.08, 0.09, 0.11)))
	var paint := Batch.new(BoxMesh.new(), _solid(Color(0.93, 0.75, 0.2)))
	var cx := x0 + rng.randf_range(4.0, 10.0)
	while cx < x1 - 6.0:
		var p := Vector3(cx, 0.05, -4.2)
		for i in 14:
			var q := Vector3(cx + i * 0.5, 0.05, -4.2 + sin(i * 0.7) * 1.2 + i * 0.3)
			var d := q - p
			if i > 0:
				cable.add(Transform3D(Basis.from_scale(Vector3(d.length() + 0.05, 0.06, 0.06)).rotated(Vector3.UP, atan2(-d.z, d.x)), (p + q) * 0.5), Color.WHITE)
			p = q
		cx += rng.randf_range(16.0, 28.0)
	var ax := x0 + 5.0
	while ax < x1 - 8.0:      # an arrow along the safe lane edge
		paint.add(Transform3D(Basis.from_scale(Vector3(2.2, 0.015, 0.14)), Vector3(ax, 0.02, 3.6)), Color.WHITE)
		paint.add(Transform3D(Basis.from_scale(Vector3(0.7, 0.015, 0.12)).rotated(Vector3.UP, 0.7), Vector3(ax + 1.0, 0.02, 3.75)), Color.WHITE)
		paint.add(Transform3D(Basis.from_scale(Vector3(0.7, 0.015, 0.12)).rotated(Vector3.UP, -0.7), Vector3(ax + 1.0, 0.02, 3.45)), Color.WHITE)
		ax += 9.0
	cable.flush(parent, "FloorCables")
	paint.flush(parent, "LanePaint")
