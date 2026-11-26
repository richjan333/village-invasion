extends RefCounted
# The tower, dressed as a control tower (Rich 2026-11-26: "celou věž"): it was a grey cut-open box with a flat lid, only the label said what it
# was. A tower is read by its cab: glass leaning outward on the sides, a wide white roof overhanging it, a gallery round it. Below, the storeys
# get white floor bands on a plaster body, a canopy over the entrance; inside, the eighties office: green oil-paint dado, linoleum, fluorescent
# tubes, blinds, a clock, chairs and a rubber plant. Visual only - every collider stays in ZoneLetiste._tower.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const XL := 2653.0
const XR := 2673.0
const FLOOR_Y := [0.0, 4.0, 8.0, 12.0]
const STEEL := Color("56616f")
const WHITE := Color("e2ded2")
const GLASS := Color("6f9fb3")
const DADO := Color("5f7d6a")
const BAND := Color("dcd8cc")

static func dress(k: Part2Kit) -> void:
	var c := Life.chunk(k, "AirfieldTowerDress")
	_cab(c)
	_facade(c)
	for lvl in 3:
		_room(c, lvl)
	Life.finish(c, [], true)

# The cab: side glass leaning out in steel frames (the door on the right side keeps its gap), a deep white roof with a dark soffit, galleries.
static func _cab(c: Part2Kit) -> void:
	var y0: float = FLOOR_Y[3]
	var mid := (XL + XR) * 0.5
	for side in [-1.0, 1.0]:
		var x: float = (XL - 0.35) if side < 0.0 else (XR + 0.45)
		var spans: Array = [[-2.4, 1.6]] if side < 0.0 else [[-2.4, -0.8], [0.8, 1.6]]
		for sp in spans:
			var zc: float = (sp[0] + sp[1]) * 0.5
			var zw: float = sp[1] - sp[0]
			var g := c.box(Vector3(x + side * 0.12, y0 + 2.0, zc), Vector3(0.05, 2.6, zw), GLASS, Color("9fd0e0"), 0.25)
			g.rotation_degrees.z = -side * 7.0      # leaning outward at the top
			var sill := c.box(Vector3(x, y0 + 0.62, zc), Vector3(0.22, 0.12, zw), STEEL)
			sill.name = "CabSill"
			c.box(Vector3(x + side * 0.28, y0 + 3.32, zc), Vector3(0.22, 0.12, zw), STEEL)
			var n := maxi(1, int(zw / 1.0))
			for i in n + 1:      # mullions
				var m := c.box(Vector3(x + side * 0.14, y0 + 2.0, sp[0] + i * zw / n), Vector3(0.08, 2.75, 0.08), STEEL)
				m.rotation_degrees.z = -side * 7.0
		if side > 0.0:      # a transom pane over the door
			c.box(Vector3(x + 0.2, y0 + 2.95, 0.0), Vector3(0.05, 0.6, 1.6), GLASS, Color("9fd0e0"), 0.25)
		# the gallery outside: a grating on brackets and a rail
		var gx: float = x + side * 1.05
		c.box(Vector3(gx, y0 - 0.1, -0.4), Vector3(1.5, 0.12, 4.6), Color("7c7f7a"))
		for bz in [-2.2, -0.4, 1.4]:
			var br := c.box(Vector3(gx - side * 0.2, y0 - 0.7, bz), Vector3(0.1, 1.2, 0.1), STEEL)
			br.rotation_degrees.z = side * 35.0
		for pz in [-2.6, -1.3, 0.0, 1.3, 1.75]:
			c.box(Vector3(gx + side * 0.7, y0 + 0.5, pz), Vector3(0.05, 1.0, 0.05), STEEL)
		for ry in [0.5, 1.0]:
			c.box(Vector3(gx + side * 0.7, y0 + ry, -0.4), Vector3(0.05, 0.05, 4.6), Color("c9a23a") if ry > 0.9 else STEEL)
	# the roof: deep white fascia all round, a dark soffit under the overhang, a coping
	c.box(Vector3(mid, 15.42, -0.45), Vector3(XR - XL + 4.4, 0.16, 5.6), Color("3a4046"))
	c.box(Vector3(mid, 15.66, 2.3), Vector3(XR - XL + 4.4, 0.5, 0.12), WHITE)
	c.box(Vector3(mid, 15.66, -3.2), Vector3(XR - XL + 4.4, 0.5, 0.12), WHITE)
	for x in [XL - 2.2, XR + 2.2]:
		c.box(Vector3(x, 15.66, -0.45), Vector3(0.12, 0.5, 5.6), WHITE)
	c.box(Vector3(mid, 15.94, 2.3), Vector3(XR - XL + 4.6, 0.07, 0.2), Color("8a8c86"))
	# a row of lamps under the soffit, lit, as from the cab at dawn
	for i in 5:
		c.box(Vector3(XL + 1.5 + i * 4.25, 15.3, 1.6), Vector3(0.6, 0.06, 0.2), Color("fff0cc"), Color("fff0cc"), 1.2)

# The body: plaster faces with white floor bands where they show, a plinth, a canopy over the hall entrance with its lamp, the core's lettering.
static func _facade(c: Part2Kit) -> void:
	var mid := (XL + XR) * 0.5
	for side in [-1.0, 1.0]:
		var ox: float = (XL - 0.56) if side < 0.0 else (XR + 0.56)
		for lvl in range(1, 4):
			c.box(Vector3(ox, FLOOR_Y[lvl] - 0.2, -0.45), Vector3(0.08, 0.42, 4.2), BAND)      # floor band on the outer face
	for y in [4.0, 8.0]:      # the cut floor edges toward the camera: white bands instead of grey
		c.box(Vector3(mid, y - 0.12, 1.69), Vector3(XR - XL + 1.4, 0.28, 0.27), BAND)
	# the canopy over the doorway on the left, on two thin posts, with a lamp under it
	c.box(Vector3(XL - 1.5, 3.05, -0.45), Vector3(2.4, 0.16, 3.6), WHITE)
	c.box(Vector3(XL - 1.5, 2.94, -0.45), Vector3(2.3, 0.06, 3.5), Color("3a4046"))
	for pz in [-2.0, 1.1]:
		c.box(Vector3(XL - 2.55, 1.5, pz), Vector3(0.08, 3.0, 0.08), STEEL)
	c.box(Vector3(XL - 1.5, 2.86, -0.45), Vector3(0.4, 0.08, 0.4), Color("fff0cc"), Color("fff0cc"), 1.4)
	# the core behind: tall white letters down its left end, read from the gate
	var letters := "ŘLP"
	for i in letters.length():
		c.label(letters[i], Vector3(XL - 0.52, 10.0 - i * 1.7, -5.2), 150, 0.01, Color("8a2a24"), Color(0, 0, 0, 0)).rotation_degrees.y = -90.0

# One storey's interior: a green oil-paint dado with a red line, linoleum in squares, fluorescent tubes, blinds half down, and a few things of its own.
static func _room(c: Part2Kit, lvl: int) -> void:
	var y: float = FLOOR_Y[lvl]
	var mid := (XL + XR) * 0.5
	c.box(Vector3(mid, y + 0.72, -2.36), Vector3(XR - XL, 1.44, 0.04), DADO)
	c.box(Vector3(mid, y + 1.45, -2.35), Vector3(XR - XL, 0.04, 0.04), Color("8a3a30"))
	c.box(Vector3(mid, y + 0.06, -2.34), Vector3(XR - XL, 0.12, 0.05), Color("3a3d3a"))      # skirting
	var x := XL + 1.0
	var n := 0
	while x < XR - 0.5:      # linoleum squares in two tones on the front strip
		if n % 2 == 0:
			c.box(Vector3(x, y + (0.08 if lvl == 0 else 0.035), 0.5), Vector3(1.0, 0.01, 2.0), Color("56645a"))
		x += 1.0
		n += 1
	for i in 3:      # fluorescent tubes on the ceiling
		c.box(Vector3(XL + 4.0 + i * 6.0, y + 3.52, -0.2), Vector3(1.4, 0.06, 0.16), Color("f4f2ea"), Color("f4f2ea"), 1.0)
		c.box(Vector3(XL + 4.0 + i * 6.0, y + 3.57, -0.2), Vector3(1.5, 0.04, 0.26), Color("c8c6be"))
	for wi in 5:      # blinds: some half down, some up
		var wx: float = [2655.8, 2659.4, 2663.0, 2666.6, 2670.2][wi]
		var drop: float = [0.7, 0.0, 0.45, 0.0, 0.9][(wi + lvl) % 5]
		if drop > 0.0:
			for s in int(drop / 0.09):
				c.box(Vector3(wx, y + 3.02 - s * 0.09, -2.31), Vector3(1.5, 0.05, 0.02), Color("d8d4c4"))
			c.box(Vector3(wx, y + 3.05 - drop, -2.3), Vector3(1.55, 0.05, 0.04), Color("9a9688"))
		c.box(Vector3(wx, y + 1.72, -2.25), Vector3(1.7, 0.05, 0.16), Color("c8c4b4"))      # sill
	match lvl:
		0:      # the hall: a coat rack, a rubber plant, the shift board
			c.box(Vector3(2664.2, 1.0, -2.1), Vector3(0.06, 2.0, 0.06), Color("4a3d2e"))
			c.box(Vector3(2664.2, 1.95, -2.1), Vector3(0.5, 0.05, 0.05), Color("4a3d2e"))
			c.box(Vector3(2664.35, 1.6, -2.05), Vector3(0.3, 0.7, 0.18), Color("5a5a3a"))
			c.cyl(Vector3(2672.2, 0.22, -1.9), 0.2, 0.44, Color("a0583a"), false)
			for i in 5:
				var lf := c.box(Vector3(2672.2, 0.6 + i * 0.16, -1.9), Vector3(0.36, 0.04, 0.16), Color("3f6a3a"))
				lf.rotation_degrees.y = i * 70.0
			c.box(Vector3(2654.6, 1.95, -2.33), Vector3(1.2, 0.8, 0.03), Color("2a3a30"))      # over the bench (behind the flight it was half hidden)
			c.label("SMĚNA\nNOVÁK / DVOŘÁK", Vector3(2654.6, 1.95, -2.3), 32, 0.0026, Color("e8e4d8"), Color(0, 0, 0, 0))
		1:      # the dispatch room: a wall clock, chairs at the desks, a teleprinter
			c.cyl(Vector3(2668.0, 7.0, -2.32), 0.28, 0.04, Color("f2efe6"), false).rotation_degrees.x = 90.0
			c.cyl(Vector3(2668.0, 7.0, -2.34), 0.31, 0.03, Color("2a2a2a"), false).rotation_degrees.x = 90.0
			c.box(Vector3(2668.0, 7.08, -2.28), Vector3(0.03, 0.18, 0.02), Color("1e1e1e"))
			c.box(Vector3(2668.05, 7.0, -2.28), Vector3(0.14, 0.03, 0.02), Color("1e1e1e"))
			for cx in [2655.0, 2670.4]:
				_chair(c, Vector3(cx, y, -0.8))
			c.box(Vector3(2665.0, 4.45, -1.9), Vector3(0.9, 0.9, 0.6), Color("8a8c80"))
			c.box(Vector3(2665.0, 5.0, -1.9), Vector3(0.8, 0.2, 0.5), Color("d8d4c4"))
		2:      # the radio room: a chair at the desk, headphones, a map of the sectors
			_chair(c, Vector3(2655.4, y, -0.7))
			c.box(Vector3(2662.2, 10.3, -2.33), Vector3(2.2, 1.4, 0.03), Color("e0d8b8"))
			for i in 4:
				c.box(Vector3(2661.4 + i * 0.55, 10.3, -2.31), Vector3(0.04, 1.3, 0.01), Color("8a3a30"))
			c.box(Vector3(2654.5, 9.3, -1.3), Vector3(0.3, 0.12, 0.2), Color("2a2a2a"))

static func _chair(c: Part2Kit, p: Vector3) -> void:
	c.box(p + Vector3(0, 0.45, 0), Vector3(0.5, 0.06, 0.5), Color("6a3a30"))
	c.box(p + Vector3(0, 0.75, -0.24), Vector3(0.5, 0.5, 0.05), Color("6a3a30"))
	c.cyl(p + Vector3(0, 0.22, 0), 0.04, 0.44, STEEL, false)
	c.box(p + Vector3(0, 0.03, 0), Vector3(0.5, 0.04, 0.08), STEEL)
	c.box(p + Vector3(0, 0.03, 0), Vector3(0.08, 0.04, 0.5), STEEL)
