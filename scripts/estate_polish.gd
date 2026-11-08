class_name EstatePolish
extends RefCounted
# Polish of the village stretch x 745..860 after scenes/scenery.tscn is loaded: the tractor, the chapel and the old flat at 767 go; Tuzex, the butcher's
# and the newspaper kiosk are rebuilt from boxes with real shop fronts; the fire station is larger; the playground at 851 moves back from the pavement.
# New things are plain Blocks under one Node3D in the group "level_code"; old things are freed from the loaded scenery (nothing in scenery.tscn is edited).

const FRONT := -5.85            # z of the shop fronts in the row behind the lawn
const CREAM := Color("d9cfb8")
const CONCRETE := Color("a9a79e")
const GLASS := Color("5d7a86")
const WARM := Color("ffd9a0")

# [model, x]: props removed from the loaded scenery
const REMOVE := [["tractor", 745.0], ["kaple", 757.0], ["panelak3", 767.5], ["shop_a", 779.0], ["shop_a", 786.4]]
const REMOVE_SIGNS := ["Sign_TUZEX_6", "Sign_MASO_UZENINY_9", "Sign_TRAFIKA_10"]

static func strip_old(root: Node) -> int:
	var n := 0
	for c in Level.scenery_nodes(root):
		if c is Prop:
			var p := c as Prop
			for r in REMOVE:
				if p.model == r[0] and absf(p.position.x - float(r[1])) < 0.6 and absf(p.position.z + 6.0) < 1.0 or (p.model == "tractor" and absf(p.position.x - 745.0) < 0.6):
					p.queue_free()
					n += 1
					break
			if not p.is_queued_for_deletion():
				if p.model == "hasicarna" and absf(p.position.x - 795.0) < 0.6:
					p.position = Vector3(796.4, 0, -6.1)
					p.scale = Vector3.ONE * 1.35
					n += 1
				elif p.model == "hriste" and absf(p.position.x - 851.0) < 0.6:
					p.position.z = -4.6      # off the pavement edge, onto the lawn behind it
					n += 1
		elif c is StreetSign:
			if REMOVE_SIGNS.has(c.name):
				c.queue_free()
				n += 1
			elif c.name == "Sign_HASIČI_7":
				c.position = Vector3(796.4 - 0.7 * 1.35, 3.7 * 1.35, c.position.z - 0.35)
				c.scale = Vector3.ONE * 1.35
				n += 1
		elif c is Block and c.position.x > 801.2 and c.position.x < 804.2 and c.position.z < -1.9 and c.position.z > -4.5 and c.position.y < 3.1:
			c.queue_free()      # the old kiosk
			n += 1
	return n

static func build(level: Level) -> void:
	var root := Node3D.new()
	root.name = "EstatePolish"
	root.add_to_group("level_code")
	level.add_child(root)
	level._prop("panelak_t7", Vector3(768.0, 0, -6.0), 1.0, true, false)      # the new flat replaces the old one at 767
	_tuzex(level, root, 779.0)
	_butcher(level, root, 786.4)
	_kiosk(level, root, 802.6, -3.4)
	_hydrant(level, root, 790.6)
	_chapel_gap(level, root)
	_courtyards(level, root)
	_square(level, root)

static func _b(level: Level, root: Node3D, pos: Vector3, size: Vector3, color: Color, emission := Color.BLACK, energy := 0.0, outline := false) -> Block:
	var b := level._box(pos, size, color, emission, energy, outline)
	b.reparent(root, false)
	return b

static func _text(level: Level, root: Node3D, text: String, pos: Vector3, px: float, size: int, color: Color, outline: Color) -> void:
	var l := level._label(text, pos, size, px, color, outline)
	l.reparent(root, false)

static func _tuzex(level: Level, root: Node3D, x: float) -> void:
	var z0 := FRONT
	var w := 7.2
	var h := 4.6
	_b(level, root, Vector3(x, h / 2.0, z0 - 2.1), Vector3(w, h, 4.2), CREAM, Color.BLACK, 0.0, true)      # body
	_b(level, root, Vector3(x, h + 0.12, z0 - 2.1), Vector3(w + 0.3, 0.24, 4.5), Color("6e6a64"))      # roof edge
	_b(level, root, Vector3(x, 0.12, z0 + 0.15), Vector3(w + 0.4, 0.24, 0.9), Color("8a8780"))      # plinth step
	# the shop window band: dark glass, a warm display inside, mullions
	_b(level, root, Vector3(x - 1.5, 1.75, z0 + 0.04), Vector3(3.6, 2.2, 0.06), GLASS, Color("3a2b1c"), 0.5)
	_b(level, root, Vector3(x + 2.4, 1.75, z0 + 0.04), Vector3(1.6, 2.2, 0.06), GLASS, Color("3a2b1c"), 0.5)
	for mx in [-3.3, -1.5, 0.3, 1.6, 3.2]:
		_b(level, root, Vector3(x + mx, 1.75, z0 + 0.08), Vector3(0.07, 2.3, 0.05), Color("2b2f33"))
	_b(level, root, Vector3(x - 1.5, 2.9, z0 + 0.05), Vector3(3.6, 0.07, 0.05), Color("2b2f33"))
	_b(level, root, Vector3(x - 1.5, 0.62, z0 + 0.05), Vector3(3.7, 0.07, 0.05), Color("2b2f33"))
	# goods in the window: stacked boxes, a radio, a doll, bottles - lit warm from inside
	var goods := [Color("e06a4f"), Color("4f8fe0"), Color("f2c14e"), Color("7bc47f"), Color("c97be0"), Color("f2f2ee")]
	for i in 6:
		var gx := x - 3.0 + i * 0.58
		_b(level, root, Vector3(gx, 1.15 + (i % 3) * 0.04, z0 - 0.2), Vector3(0.42, 0.5 + (i % 2) * 0.18, 0.32), goods[i], goods[i] * 0.4, 0.5)
	_b(level, root, Vector3(x - 1.5, 0.95, z0 - 0.3), Vector3(3.3, 0.06, 0.8), Color("6b4a2c"))      # display shelf
	_b(level, root, Vector3(x - 1.5, 1.95, z0 - 0.3), Vector3(3.3, 0.05, 0.6), Color("6b4a2c"))
	for i in 5:
		_b(level, root, Vector3(x - 3.0 + i * 0.7, 2.25, z0 - 0.3), Vector3(0.3, 0.5, 0.3), goods[(i + 2) % 6], goods[(i + 2) % 6] * 0.4, 0.5)
	# glass door with long handles, a step and the paper "closed" notice
	_b(level, root, Vector3(x + 0.55, 1.1, z0 + 0.04), Vector3(1.2, 2.2, 0.06), Color("2f4650"))
	_b(level, root, Vector3(x + 0.3, 1.1, z0 + 0.1), Vector3(0.05, 0.8, 0.05), Color("d8d8d8"))
	_b(level, root, Vector3(x + 0.8, 1.1, z0 + 0.1), Vector3(0.05, 0.8, 0.05), Color("d8d8d8"))
	_b(level, root, Vector3(x + 0.55, 1.5, z0 + 0.09), Vector3(0.9, 0.42, 0.02), Color("f2f1e6"))
	_text(level, root, "ZAVŘENO", Vector3(x + 0.55, 1.5, z0 + 0.11), 0.0029, 70, Color("a02020"), Color("f2f1e6"))
	# the big sign board over the window: deep blue, gold rim, the Tuzex "T" disc
	_b(level, root, Vector3(x, 3.75, z0 + 0.22), Vector3(6.2, 1.1, 0.16), Color("c8a232"))
	_b(level, root, Vector3(x, 3.75, z0 + 0.31), Vector3(6.0, 0.92, 0.1), Color("1c3b6b"), Color("1c3b6b"), 0.3)
	_text(level, root, "TUZEX", Vector3(x + 0.35, 3.75, z0 + 0.4), 0.0085, 110, Color("f5f2e6"), Color("0d1d38"))
	var disc := level._cyl(Vector3(x - 2.3, 3.75, z0 + 0.39), 0.38, 0.05, Color("d2312f"), false)
	disc.rotation_degrees.x = 90.0
	disc.reparent(root, false)
	_text(level, root, "T", Vector3(x - 2.3, 3.75, z0 + 0.44), 0.0055, 110, Color("fff4e6"), Color("7a1010"))
	_text(level, root, "DEVIZOVÝ PRODEJ – BONY", Vector3(x, 3.02, z0 + 0.33), 0.0034, 90, Color("f2dca0"), Color("1c2a45"))
	# the lit sign lamps and a rooftop cooling unit
	for sx in [-2.6, 2.6]:
		_b(level, root, Vector3(x + sx, 4.45, z0 + 0.55), Vector3(0.5, 0.14, 0.3), Color("3d3d40"))
	_b(level, root, Vector3(x + 2.2, h + 0.55, z0 - 3.0), Vector3(1.4, 0.8, 1.1), Color("7b8086"))
	level._cyl(Vector3(x + 2.2, h + 1.05, z0 - 3.0), 0.35, 0.18, Color("565a60"), false).reparent(root, false)

static func _butcher(level: Level, root: Node3D, x: float) -> void:
	var z0 := FRONT
	var w := 6.4
	var h := 4.0
	_b(level, root, Vector3(x, h / 2.0, z0 - 2.1), Vector3(w, h, 4.2), Color("e7dfce"), Color.BLACK, 0.0, true)
	_b(level, root, Vector3(x, h + 0.1, z0 - 2.1), Vector3(w + 0.3, 0.2, 4.5), Color("7a5a48"))
	# white tiles up to the window sill (a grid of thin dark lines over a pale base)
	var tiles := _b(level, root, Vector3(x, 0.55, z0 + 0.03), Vector3(w, 1.1, 0.05), Color("f3f1ea"))
	tiles.set_pattern(Color("f3f1ea"), Color("d9d6cc"), 1, 0.25, false)
	# shop window with the hanging sausage chain and a hook rail
	_b(level, root, Vector3(x - 1.2, 1.9, z0 + 0.04), Vector3(3.3, 1.7, 0.06), GLASS, Color("3a2418"), 0.55)
	_b(level, root, Vector3(x - 1.2, 2.72, z0 + 0.06), Vector3(3.4, 0.08, 0.06), Color("2b2f33"))
	_b(level, root, Vector3(x - 1.2, 1.04, z0 + 0.06), Vector3(3.4, 0.08, 0.06), Color("2b2f33"))
	_b(level, root, Vector3(x - 1.2, 2.55, z0 - 0.35), Vector3(3.0, 0.04, 0.04), Color("c9c9c9"))
	for i in 9:
		var sx := x - 2.55 + i * 0.37
		var len := 0.45 + (i % 3) * 0.12
		_b(level, root, Vector3(sx, 2.5 - len / 2.0, z0 - 0.35), Vector3(0.1, len, 0.1), Color("a8452f") if i % 2 == 0 else Color("c5694a"), Color("3a1208"), 0.4)
	_b(level, root, Vector3(x - 1.2, 1.15, z0 - 0.3), Vector3(3.2, 0.2, 0.7), Color("f3f1ea"))      # the cold counter inside
	for i in 6:
		_b(level, root, Vector3(x - 2.5 + i * 0.5, 1.37, z0 - 0.3), Vector3(0.36, 0.2, 0.36), [Color("d98b86"), Color("e8b0a8"), Color("b4533e")][i % 3])
	# door with a small bell box, striped awning (red and cream)
	_b(level, root, Vector3(x + 2.3, 1.1, z0 + 0.04), Vector3(1.1, 2.2, 0.06), Color("6e4a2d"))
	_b(level, root, Vector3(x + 2.3, 1.7, z0 + 0.08), Vector3(0.55, 0.7, 0.02), Color("a8c4cf"), Color("2a3b42"), 0.2)
	_b(level, root, Vector3(x + 2.05, 1.05, z0 + 0.1), Vector3(0.05, 0.3, 0.06), Color("d8d8d8"))
	for i in 8:
		var ax := x - 3.0 + i * 0.75
		var aw := _b(level, root, Vector3(ax, 3.2, z0 + 0.45), Vector3(0.75, 0.08, 1.0), Color("b4322a") if i % 2 == 0 else Color("efe6d2"))
		aw.rotation_degrees.x = -14.0
		_b(level, root, Vector3(ax, 3.0, z0 + 0.93), Vector3(0.75, 0.2, 0.05), Color("b4322a") if i % 2 == 0 else Color("efe6d2"))
	# the sign: red board, the pig emblem, the name
	_b(level, root, Vector3(x, 3.75, z0 + 0.18), Vector3(5.2, 0.62, 0.1), Color("8a1f22"), Color("8a1f22"), 0.25)
	_text(level, root, "MASO – UZENINY", Vector3(x + 0.4, 3.75, z0 + 0.25), 0.0046, 110, Color("fff1e0"), Color("4a0c0e"))
	var pig := level._cyl(Vector3(x - 2.2, 3.75, z0 + 0.26), 0.3, 0.05, Color("efa8a0"), false)
	pig.rotation_degrees.x = 90.0
	pig.reparent(root, false)
	for ex in [-0.2, 0.2]:
		_b(level, root, Vector3(x - 2.2 + ex, 4.02, z0 + 0.26), Vector3(0.12, 0.14, 0.04), Color("e2837d"))
	_b(level, root, Vector3(x - 2.2, 3.72, z0 + 0.3), Vector3(0.2, 0.14, 0.04), Color("d46d68"))
	# a blackboard menu and a crate of pickled cabbage by the door
	_b(level, root, Vector3(x + 1.2, 0.55, z0 + 0.55), Vector3(0.95, 0.9, 0.06), Color("23292b"))
	_text(level, root, "DNES:\nŽEBRA", Vector3(x + 1.2, 0.7, z0 + 0.6), 0.0034, 70, Color("f2f0e6"), Color("23292b"))
	_b(level, root, Vector3(x + 3.0, 0.25, z0 + 0.6), Vector3(0.7, 0.5, 0.5), Color("a47b4a"))

static func _kiosk(level: Level, root: Node3D, x: float, z: float) -> void:
	# the newspaper kiosk: plinth, green body, a deep service window under a striped awning, shelves of papers, a hanging sign, a paper rack outside
	_b(level, root, Vector3(x, 0.1, z), Vector3(2.8, 0.2, 2.1), Color("7a7872"))
	_b(level, root, Vector3(x, 1.3, z), Vector3(2.5, 2.2, 1.8), Color("3f6f58"), Color.BLACK, 0.0, true)
	_b(level, root, Vector3(x, 2.5, z), Vector3(2.8, 0.2, 2.1), Color("5a2b22"))
	_b(level, root, Vector3(x, 2.65, z), Vector3(2.2, 0.12, 1.6), Color("6e3a2c"))
	var fz := z + 0.9
	_b(level, root, Vector3(x - 0.2, 1.55, fz + 0.01), Vector3(1.7, 1.0, 0.05), Color("1f3138"), Color("3a2b1c"), 0.5)      # service window
	_b(level, root, Vector3(x - 0.2, 1.0, fz + 0.2), Vector3(1.9, 0.07, 0.5), Color("a47b4a"))      # counter shelf
	var mags := [Color("d94a3a"), Color("3a6fd9"), Color("f2c14e"), Color("7bc47f"), Color("e0e0dc"), Color("c97be0")]
	for i in 6:
		_b(level, root, Vector3(x - 0.95 + i * 0.3, 1.32, fz + 0.04), Vector3(0.24, 0.34, 0.02), mags[i], mags[i] * 0.3, 0.5)
		_b(level, root, Vector3(x - 0.95 + i * 0.3, 1.82, fz + 0.04), Vector3(0.24, 0.3, 0.02), mags[(i + 3) % 6], mags[(i + 3) % 6] * 0.3, 0.5)
	for i in 4:
		var aw := _b(level, root, Vector3(x - 0.2 - 0.74 + i * 0.5, 1.98, fz + 0.28), Vector3(0.5, 0.06, 0.6), Color("c4382c") if i % 2 == 0 else Color("efe6d2"))
		aw.rotation_degrees.x = -16.0
	_b(level, root, Vector3(x + 0.95, 1.5, fz + 0.02), Vector3(0.38, 0.9, 0.03), Color("e8d8a0"), Color("e8d8a0") * 0.3, 0.4)      # a cigarette ad on the side of the window
	_b(level, root, Vector3(x + 0.95, 1.2, fz + 0.04), Vector3(0.2, 0.2, 0.02), Color("c43a30"))
	# lettered header and the hanging projecting sign
	_b(level, root, Vector3(x, 2.25, fz + 0.03), Vector3(2.4, 0.44, 0.06), Color("f2c230"))
	_text(level, root, "TRAFIKA", Vector3(x, 2.25, fz + 0.08), 0.0038, 100, Color("3a1d10"), Color("f2c230"))
	_b(level, root, Vector3(x + 1.5, 2.1, fz - 0.4), Vector3(0.05, 0.05, 0.7), Color("2b2f33"))
	_b(level, root, Vector3(x + 1.5, 1.8, fz - 0.65), Vector3(0.04, 0.55, 0.45), Color("f2c230"))
	# a paper rack, a bin and a phone-card machine beside the kiosk
	for i in 3:
		_b(level, root, Vector3(x - 1.8, 0.75 + i * 0.35, fz + 0.15), Vector3(0.55, 0.28, 0.05), mags[i + 1], mags[i + 1] * 0.3, 0.3)
	_b(level, root, Vector3(x - 1.8, 0.55, fz + 0.1), Vector3(0.62, 1.1, 0.06), Color("55585c"))
	level._cyl(Vector3(x + 1.65, 0.35, fz + 0.1), 0.2, 0.7, Color("55616a"), false).reparent(root, false)

static func _hydrant(level: Level, root: Node3D, x: float) -> void:
	level._cyl(Vector3(x, 0.4, -2.6), 0.14, 0.8, Color("c8302a"), false).reparent(root, false)
	_b(level, root, Vector3(x, 0.78, -2.6), Vector3(0.4, 0.12, 0.2), Color("c8302a"))

# Where the chapel stood: a lime tree, a bench and a small flag-pole so the end of the village green does not stop dead against the flat.
static func _chapel_gap(level: Level, root: Node3D) -> void:
	for t in [["oak2", 756.5, -3.6, 1.25], ["fruit_tree", 761.0, -3.3, 1.1], ["bush_round", 758.8, -2.9, 1.0], ["bush_round", 753.4, -2.9, 1.0]]:
		var p := level._prop(t[0], Vector3(t[1], 0, t[2]), t[3], false)
		if p:
			p.reparent(root, false)

# ------------------------------------------------------------------ prefab-estate courtyards (x 385, 520, 605): everyday details on the lawns and round the pitches

static func _courtyards(level: Level, root: Node3D) -> void:
	# x 385: the courtyard behind the playground
	_trepak(level, root, 389.6, -5.4)
	_laundry(level, root, 379.0, 384.4, -6.8)
	_pingpong(level, root, 392.8, -5.6)
	_bins(level, root, 398.0, -4.4)
	_hopscotch(level, root, 386.6, -3.6)
	# x 520: far at the back, round the football pitch
	_pitch_fence(level, root, 520.7, -20.9)
	_laundry(level, root, 507.0, 512.6, -8.0)
	_trepak(level, root, 523.6, -7.2)
	_bikes(level, root, 541.0, -4.4)
	# x 605
	_trepak(level, root, 609.6, -5.6)
	_laundry(level, root, 596.0, 601.2, -6.6)
	_pingpong(level, root, 612.8, -5.2)
	_bins(level, root, 590.0, -4.4)
	_pitch_fence(level, root, 620.0, -20.9)
	_bikes(level, root, 627.5, -4.3)

static func _trepak(level: Level, root: Node3D, x: float, z: float) -> void:
	# a carpet-beating frame with a rug thrown over the bar
	for dx in [-1.0, 1.0]:
		level._cyl(Vector3(x + dx, 1.1, z), 0.05, 2.2, Color("6d4c34"), false).reparent(root, false)
	_b(level, root, Vector3(x, 2.1, z), Vector3(2.1, 0.08, 0.08), Color("6d4c34"))
	_b(level, root, Vector3(x - 0.2, 1.55, z), Vector3(1.0, 1.0, 0.07), Color("a8402f"))
	_b(level, root, Vector3(x - 0.2, 1.55, z + 0.04), Vector3(0.75, 0.75, 0.03), Color("d8b25a"))
	_b(level, root, Vector3(x + 0.55, 1.35, z), Vector3(0.12, 0.7, 0.04), Color("a8402f"))      # the beater

static func _laundry(level: Level, root: Node3D, x0: float, x1: float, z: float) -> void:
	for px in [x0, x1]:
		level._cyl(Vector3(px, 1.2, z), 0.04, 2.4, Color("55585c"), false).reparent(root, false)
	for dz in [0.0, 0.25]:
		_b(level, root, Vector3((x0 + x1) / 2.0, 2.3 - dz * 0.3, z + dz), Vector3(x1 - x0, 0.02, 0.02), Color("d8d8d0"))
	var cols := [Color("d9d4c6"), Color("4f7fb3"), Color("b9473a"), Color("e8cf6a"), Color("f0eee8"), Color("6aa57a"), Color("c9ccd0")]
	var n := int((x1 - x0) / 0.62)
	for i in n:
		var cx := x0 + 0.5 + i * 0.62
		var big := i % 3 == 0
		_b(level, root, Vector3(cx, 2.3 - (0.5 if big else 0.3), z), Vector3(0.5 if big else 0.34, 0.9 if big else 0.55, 0.03), cols[i % cols.size()])

static func _pingpong(level: Level, root: Node3D, x: float, z: float) -> void:
	_b(level, root, Vector3(x, 0.78, z), Vector3(2.0, 0.1, 1.1), Color("6f7f8a"))
	_b(level, root, Vector3(x, 0.4, z), Vector3(1.9, 0.78, 0.1), Color("8d8c84"))      # the concrete slab it stands on
	_b(level, root, Vector3(x, 0.9, z), Vector3(0.03, 0.16, 1.1), Color("e8e8e8"))      # net
	_b(level, root, Vector3(x, 0.83, z), Vector3(0.02, 0.02, 1.1), Color("e8e8e8"))
	_b(level, root, Vector3(x, 0.835, z), Vector3(2.0, 0.015, 0.03), Color("e8e8e8"))

static func _bins(level: Level, root: Node3D, x: float, z: float) -> void:
	# a three-sided brick enclosure with three wheelie bins and a sign
	_b(level, root, Vector3(x, 0.55, z - 0.9), Vector3(3.0, 1.1, 0.2), Color("a05a45"))
	_b(level, root, Vector3(x - 1.4, 0.55, z), Vector3(0.2, 1.1, 1.8), Color("a05a45"))
	_b(level, root, Vector3(x + 1.4, 0.55, z), Vector3(0.2, 1.1, 1.8), Color("a05a45"))
	for i in 3:
		_b(level, root, Vector3(x - 0.8 + i * 0.8, 0.5, z - 0.1), Vector3(0.6, 0.9, 0.6), [Color("3f6a8a"), Color("3f7a54"), Color("6b6f73")][i], Color.BLACK, 0.0, true)
		_b(level, root, Vector3(x - 0.8 + i * 0.8, 0.98, z - 0.1), Vector3(0.66, 0.1, 0.66), Color("2b2f33"))

static func _hopscotch(level: Level, root: Node3D, x: float, z: float) -> void:
	# squares painted on a pale path slab
	_b(level, root, Vector3(x, 0.03, z), Vector3(1.0, 0.02, 3.6), Color("b8b3a6"))
	for i in 6:
		var col := Color("e8d45a") if i % 2 == 0 else Color("e06a8a")
		_b(level, root, Vector3(x, 0.045, z + 1.4 - i * 0.55), Vector3(0.6, 0.012, 0.5), col)

static func _bikes(level: Level, root: Node3D, x: float, z: float) -> void:
	_b(level, root, Vector3(x, 0.45, z), Vector3(2.4, 0.06, 0.06), Color("55585c"))
	for dx in [-1.1, 1.1]:
		_b(level, root, Vector3(x + dx, 0.22, z), Vector3(0.06, 0.45, 0.06), Color("55585c"))
	var cols := [Color("c43a30"), Color("3a6fd9"), Color("3d3d40"), Color("6aa57a")]
	for i in 4:
		var bx := x - 0.85 + i * 0.56
		for wz in [-0.28, 0.28]:
			var w := level._cyl(Vector3(bx, 0.3, z + 0.1 + wz * 0.0), 0.28, 0.03, Color("2b2f33"), false)
			w.rotation_degrees.x = 90.0
			w.position.x = bx
			w.position.z = z + wz * 0.0 + (0.12 if wz > 0 else -0.12)
			w.rotation_degrees.x = 0.0
			w.rotation_degrees.z = 90.0
			w.reparent(root, false)
		_b(level, root, Vector3(bx, 0.55, z), Vector3(0.05, 0.05, 0.7), cols[i])
		_b(level, root, Vector3(bx, 0.78, z - 0.25), Vector3(0.28, 0.05, 0.05), Color("2b2f33"))

static func _pitch_fence(level: Level, root: Node3D, cx: float, z: float) -> void:
	# a tall wire-mesh ball stop behind the goal end, floodlight poles at the corners, a bench for the subs and a scoreboard
	var half := 10.4
	for i in range(-5, 6):
		level._cyl(Vector3(cx + i * (half / 5.0), 2.3, z - 5.6), 0.04, 4.6, Color("4a6a52"), false).reparent(root, false)
	var net := _b(level, root, Vector3(cx, 2.3, z - 5.6), Vector3(half * 2.0, 4.0, 0.02), Color("5c7d63"))
	net.set_pattern(Color("5c7d63"), Color("3f5a46"), 1, 0.3, false)
	for sx in [-1.0, 1.0]:
		level._cyl(Vector3(cx + sx * (half + 0.5), 4.2, z - 5.3), 0.09, 8.4, Color("6a6d72"), false).reparent(root, false)
		_b(level, root, Vector3(cx + sx * (half + 0.5), 8.45, z - 5.1), Vector3(1.0, 0.3, 0.6), Color("d8d8c8"), Color("fff2c2"), 1.2)
	_b(level, root, Vector3(cx, 0.45, z + 6.4), Vector3(3.0, 0.1, 0.45), Color("8a5a35"))
	_b(level, root, Vector3(cx, 0.8, z + 6.62), Vector3(3.0, 0.5, 0.06), Color("8a5a35"))
	for dx in [-1.2, 1.2]:
		_b(level, root, Vector3(cx + dx, 0.22, z + 6.4), Vector3(0.08, 0.44, 0.4), Color("55585c"))
	_b(level, root, Vector3(cx - 3.0, 2.6, z - 5.4), Vector3(2.0, 1.0, 0.12), Color("2d3a32"))
	_text(level, root, "0 : 0", Vector3(cx - 3.0, 2.6, z - 5.32), 0.006, 90, Color("f2f0c0"), Color("0d1410"))

# ------------------------------------------------------------------ the square: a zebra crossing at the entrance, a tree line and planters that break up the empty paving (visual only)

static func _square(level: Level, root: Node3D) -> void:
	# the zebra: bars along the road, white, with kerb ramps and the blue pedestrian-crossing signs on both pavements
	var zx := Level.SQ_X0 - 7.5
	for i in 7:
		_b(level, root, Vector3(zx, 0.032, 1.95 + i * 0.52), Vector3(3.4, 0.012, 0.32), Color("f1efe6"))
	for sz in [1.3, 5.6]:
		for dx in [-2.2, 2.2]:
			_b(level, root, Vector3(zx + dx, 0.05, sz), Vector3(0.5, 0.02, 0.3), Color("e6e0b0"))
	for dx in [-2.4, 2.4]:
		level._cyl(Vector3(zx + dx, 1.2, 1.1), 0.04, 2.4, Color("55585c"), false).reparent(root, false)
		_b(level, root, Vector3(zx + dx, 2.3, 1.1), Vector3(0.6, 0.6, 0.04), Color("1f5fae"))
		_b(level, root, Vector3(zx + dx, 2.3, 1.13), Vector3(0.4, 0.4, 0.02), Color("f4f4ee"))
		_b(level, root, Vector3(zx + dx, 2.28, 1.15), Vector3(0.08, 0.28, 0.02), Color("1f5fae"))
	# young limes in square planters along the front edge, evenly spaced
	var x := Level.SQ_X0 + 6.0
	var i := 0
	while x < Level.SQ_X1 - 3.0:
		var z := Level.SQ_ZF - 2.6
		_b(level, root, Vector3(x, 0.3, z), Vector3(1.3, 0.6, 1.3), Color("b9b4a6"), Color.BLACK, 0.0, true)
		_b(level, root, Vector3(x, 0.62, z), Vector3(1.1, 0.05, 1.1), Color("4d3a2a"))
		var t := level._prop("oak2" if i % 2 == 0 else "fruit_tree", Vector3(x, 0.6, z), 0.75, false)
		if t:
			t.reparent(root, false)
		x += 8.0
		i += 1
	# flower beds with low borders flanking the middle of the paving, mirrored
	var cx := (Level.SQ_X0 + Level.SQ_X1) / 2.0
	for side in [-1.0, 1.0]:
		var bx: float = cx + side * 17.0
		_b(level, root, Vector3(bx, 0.15, -2.6), Vector3(7.0, 0.3, 2.2), Color("b9b4a6"), Color.BLACK, 0.0, true)
		_b(level, root, Vector3(bx, 0.32, -2.6), Vector3(6.6, 0.08, 1.8), Color("5a8a47"))
		for k in 7:
			_b(level, root, Vector3(bx - 2.7 + k * 0.9, 0.42, -2.6 + (0.3 if k % 2 == 0 else -0.3)), Vector3(0.4, 0.2, 0.4), [Color("d94a3a"), Color("f2c14e"), Color("f0eee8")][k % 3])
