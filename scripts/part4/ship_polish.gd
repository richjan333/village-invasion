class_name ShipPolish
extends RefCounted
# Visual polish of the mother ship after the 2026-11-15 rating (talíř 5.8-7.0 of 10): the bare boxes of the airlock dome (a 17 m x 10 m flat face that filled
# 40 % of the corridor-A shot) get plating, pipes, gauges, a hatch and hazard bands; the landing deck gets bollards, markings and drum clusters along its edges.
# Decoration only: nothing in the lane (|z| < 2.7), no colliders. Everything goes into merged chunks (a handful of draw calls).

const D = preload("res://scripts/part2/zones/detail_pass.gd")
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const FACE_Z := -2.97      # the front face of the two dome-base boxes of Part4Build._deck (centre z -6, depth 6)
const X_A := 5051.0
const X_B := 5068.0
const SEAM := Color("3a4352")
const RIVET := Color("8d97a6")
const PIPE := Color("5d6878")
const PIPE_DARK := Color("3a4250")
const BRASS := Color("b89c58")

static func build(k: Part2Kit) -> void:
	if OS.get_cmdline_user_args().has("--no-ship-polish"):      # dev: before/after pictures from the same build
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 11150
	var d := Life.chunk(k, "ShipPolishDome")
	_dome_face(d, rng)
	Life.finish(d)
	var e := Life.chunk(k, "ShipPolishDeck")
	_deck_edges(e, rng)
	Life.finish(e)
	var f := Life.chunk(k, "ShipPolishEdge")
	_ship_edge(f, rng)
	Life.finish(f)
	var h := Life.chunk(k, "ShipPolishCows")
	_hall_cows(h, rng)
	Life.finish(h)

# ------------------------------------------------------------ the dome base
static func _dome_face(d: Part2Kit, rng: RandomNumberGenerator) -> void:
	var mid := (X_A + X_B) * 0.5
	var w := X_B - X_A
	var z := FACE_Z + 0.04
	for y in [1.8, 3.6, 5.4, 7.2, 8.8]:      # panel seams
		d.box(Vector3(mid, y, z), Vector3(w, 0.07, 0.05), SEAM)
	var x := X_A + 1.7
	while x < X_B - 0.5:      # staggered vertical seams: every second row is shifted by half a panel
		for row in 5:
			var y0 := 0.9 + row * 1.8
			var off := 0.0 if row % 2 == 0 else 0.85
			if x + off < X_B - 0.3:
				d.box(Vector3(x + off, y0 + 0.9, z), Vector3(0.06, 1.8, 0.05), SEAM)
		x += 2.55
	for row in 5:      # rivets along the seams, a few per panel
		var ry := 1.8 + row * 1.8
		var rx := X_A + 0.6
		while rx < X_B - 0.3:
			d.box(Vector3(rx, ry + 0.16, z + 0.01), Vector3(0.1, 0.1, 0.06), RIVET)
			rx += 1.3 + rng.randf() * 0.4
	# a hazard band along the foot: alternating blocks
	var n := int(w / 0.7)
	for i in n:
		d.box(Vector3(X_A + 0.35 + i * 0.7, 0.35, z + 0.02), Vector3(0.36, 0.5, 0.06), Color("d6a93c") if i % 2 == 0 else Color("2a313d"))
	for y in [9.4, 1.2]:      # glowing strips top and bottom of the plating
		d.box(Vector3(mid, y, z + 0.02), Vector3(w, 0.1, 0.06), Part4Build.TEAL, Part4Build.TEAL, 1.6)
	# vertical pipe pairs at both ends and a horizontal run with brackets
	for px in [X_A + 0.5, X_A + 1.1, X_B - 1.1, X_B - 0.5]:
		d.cyl(Vector3(px, 5.0, z + 0.14), 0.12, 9.6, PIPE, false)
		for py in [1.2, 3.9, 6.6, 9.0]:
			d.box(Vector3(px, py, z + 0.08), Vector3(0.3, 0.12, 0.14), PIPE_DARK)
	d.cyl(Vector3(mid + 2.0, 6.5, z + 0.2), 0.14, w - 6.0, PIPE_DARK, true)
	for bx in range(int(X_A) + 5, int(X_B) - 3, 3):
		d.box(Vector3(float(bx) + 0.5, 6.5, z + 0.1), Vector3(0.18, 0.5, 0.16), PIPE)
	# a big pressure hatch (round) left of the airlock, a rectangular service hatch right of it
	var hatch := d.cyl(Vector3(X_A + 3.6, 3.6, z + 0.1), 1.25, 0.18, Color("4a5463"), false, Color.BLACK, 0.0, true)
	hatch.rotation_degrees.x = 90.0
	var ring := d.cyl(Vector3(X_A + 3.6, 3.6, z + 0.2), 1.0, 0.08, Part4Build.TEAL, false, Part4Build.TEAL, 1.2)
	ring.rotation_degrees.x = 90.0
	var inner := d.cyl(Vector3(X_A + 3.6, 3.6, z + 0.24), 0.86, 0.08, Color("39414f"), false)      # a ring, not a lit disc
	inner.rotation_degrees.x = 90.0
	for a in 8:      # bolts round the hatch
		var ang := a * TAU / 8.0
		d.box(Vector3(X_A + 3.6 + cos(ang) * 1.12, 3.6 + sin(ang) * 1.12, z + 0.2), Vector3(0.14, 0.14, 0.08), RIVET)
	d.box(Vector3(X_A + 3.6, 3.6, z + 0.26), Vector3(1.5, 0.14, 0.1), Part4Build.DARK)      # the wheel
	d.box(Vector3(X_A + 3.6, 3.6, z + 0.26), Vector3(0.14, 1.5, 0.1), Part4Build.DARK)
	d.box(Vector3(X_B - 3.4, 3.3, z + 0.08), Vector3(1.7, 2.4, 0.1), Part4Build.DARK)
	d.box(Vector3(X_B - 3.4, 3.3, z + 0.14), Vector3(1.4, 2.1, 0.04), Color("566175"))
	d.box(Vector3(X_B - 2.8, 3.2, z + 0.2), Vector3(0.08, 0.5, 0.06), BRASS)
	# gauges: white dial, dark rim, a coloured needle at a different angle each
	for g in [[X_A + 7.3, 7.9], [X_A + 8.7, 7.9], [X_A + 10.1, 7.9], [X_B - 6.6, 4.4]]:
		var rim := d.cyl(Vector3(g[0], g[1], z + 0.12), 0.5, 0.1, Part4Build.DARK, false)
		rim.rotation_degrees.x = 90.0
		var face := d.cyl(Vector3(g[0], g[1], z + 0.18), 0.4, 0.05, Color("e8edf2"), false)
		face.rotation_degrees.x = 90.0
		var needle := d.box(Vector3(g[0], g[1] + 0.1, z + 0.22), Vector3(0.05, 0.36, 0.03), Color("d9433a"))
		needle.rotation.z = rng.randf_range(-1.0, 1.0)
	# a louvred vent block and a row of status lights
	d.box(Vector3(X_B - 8.2, 8.0, z + 0.06), Vector3(2.4, 1.5, 0.1), Part4Build.DARK)
	for i in 6:
		d.box(Vector3(X_B - 8.2, 7.45 + i * 0.22, z + 0.12), Vector3(2.2, 0.08, 0.06), PIPE)
	for i in 6:
		var c: Color = [Part4Build.TEAL, Part4Build.AMBER, Part4Build.MAGENTA, Part4Build.TEAL, Color("6bff8a"), Part4Build.AMBER][i]
		d.box(Vector3(X_A + 6.8 + i * 0.5, 6.2, z + 0.1), Vector3(0.2, 0.2, 0.06), c, c, 1.6)
	# stencilled writing and a warning plate
	AlienScript.apply(d.label("ŠLUZA 3\nNEOTEVÍRAT ZA LETU", Vector3(X_B - 3.4, 5.2, z + 0.12), 40, 0.0042, Color("e9efe0"), Color("1a1220")))
	AlienScript.apply(d.label("TLAK ■■■□□", Vector3(X_A + 8.7, 6.9, z + 0.12), 30, 0.0032, Part4Build.TEAL, Color("0c1a22")))
	d.box(Vector3(X_A + 3.6, 5.45, z + 0.06), Vector3(3.2, 0.8, 0.08), Color("d6a93c"))      # a yellow warning plate
	AlienScript.apply(d.label("POZOR\nNÁDOBY", Vector3(X_A + 3.6, 5.45, z + 0.12), 30, 0.0034, Color("2a313d"), Color("d6a93c")))

# ------------------------------------------------------------ the landing deck
static func _deck_edges(d: Part2Kit, rng: RandomNumberGenerator) -> void:
	var x0 := Part4Build.X0
	var x1 := Part4Build.DECK_X1
	# mooring bollards with amber bands along the front edge, in front of the lane
	var x := x0 + 5.0
	while x < x1 - 4.0:
		d.cyl(Vector3(x, 0.32, 4.9), 0.22, 0.64, Color("4a5463"), false)
		d.cyl(Vector3(x, 0.55, 4.9), 0.24, 0.1, Part4Build.AMBER, false, Part4Build.AMBER, 0.8)
		x += rng.randf_range(6.5, 9.0)
	# painted deck marks: a dashed line along the lane edge and landing numbers
	x = x0 + 2.0
	while x < x1 - 2.0:
		d.box(Vector3(x, 0.014, 3.9), Vector3(1.4, 0.02, 0.12), Color("d6e6f2"))
		x += 3.0
	for i in 4:
		var lx := x0 + 9.0 + i * 13.0
		var num := d.label("%d" % (i + 1), Vector3(lx, 0.03, 4.4), 140, 0.008, Color("e9efe0"), Color("1a1220"))
		num.rotation_degrees.x = -90.0
		AlienScript.apply(num)
	# drum clusters, tool carts and cable drums along the back parapet
	for cx in [x0 + 14.0, x0 + 27.0, x0 + 44.0, x0 + 52.0]:
		for i in 3:
			var dx := rng.randf_range(-0.9, 0.9)
			var dz := rng.randf_range(-0.4, 0.4)
			d.cyl(Vector3(cx + dx + i * 0.7, 0.45, -7.6 + dz), 0.32, 0.9, [Color("2f6a86"), Color("c8423a"), Color("5c6778")][i], false)
			d.cyl(Vector3(cx + dx + i * 0.7, 0.92, -7.6 + dz), 0.3, 0.05, PIPE_DARK, false)
	for cx in [x0 + 20.0, x0 + 37.0]:      # a tool cart: tray, wheels, a lamp
		d.box(Vector3(cx, 0.55, -7.0), Vector3(1.8, 0.1, 0.9), PIPE)
		d.box(Vector3(cx, 0.9, -7.0), Vector3(1.7, 0.5, 0.8), Color("4a5463"))
		for wx in [-0.8, 0.8]:
			var w := d.cyl(Vector3(cx + wx, 0.18, -6.6), 0.18, 0.1, Color("1c1c1e"), false)
			w.rotation_degrees.x = 90.0
		d.box(Vector3(cx, 1.4, -7.0), Vector3(0.08, 0.5, 0.08), PIPE_DARK)
		d.box(Vector3(cx, 1.7, -7.0), Vector3(0.3, 0.2, 0.3), Part4Build.AMBER, Part4Build.AMBER, 1.6)
	for cx in [x0 + 31.0, x0 + 56.0]:      # cable drums on their sides
		var dr := d.cyl(Vector3(cx, 0.7, -6.2), 0.7, 0.25, Color("6a5a40"), false)
		dr.rotation_degrees.x = 90.0
		var hub := d.cyl(Vector3(cx, 0.7, -6.2), 0.3, 0.3, PIPE_DARK, false)
		hub.rotation_degrees.x = 90.0

	# painted landing pads: a ring of glowing segments with a cross, a floor hatch with amber corner lights, cable runs across the deck
	for pad in [x0 + 31.0, x0 + 50.0]:
		for a in 32:
			var ang := a * TAU / 32.0
			var seg := d.box(Vector3(pad + cos(ang) * 3.5, 0.016, 0.4 + sin(ang) * 3.5), Vector3(0.9, 0.02, 0.16), Part4Build.TEAL, Part4Build.TEAL, 0.9)
			seg.rotation.y = -ang + PI * 0.5
		d.box(Vector3(pad, 0.016, 0.4), Vector3(2.2, 0.02, 0.14), Color("d6e6f2"))
		d.box(Vector3(pad, 0.016, 0.4), Vector3(0.14, 0.02, 2.2), Color("d6e6f2"))
	for hx in [x0 + 8.0, x0 + 22.0, x0 + 42.0]:
		d.box(Vector3(hx, 0.02, 2.0), Vector3(2.2, 0.03, 1.4), Part4Build.DARK)
		for c in [Vector3(-1.0, 0, -0.6), Vector3(1.0, 0, -0.6), Vector3(-1.0, 0, 0.6), Vector3(1.0, 0, 0.6)]:
			d.box(Vector3(hx + c.x, 0.04, 2.0 + c.z), Vector3(0.12, 0.05, 0.12), Part4Build.AMBER, Part4Build.AMBER, 1.5)
	for cx in [x0 + 4.0, x0 + 17.0, x0 + 36.0, x0 + 55.0]:
		d.box(Vector3(cx, 0.04, -1.5 + rng.randf_range(-0.4, 0.4)), Vector3(0.14, 0.07, 12.0), Color("1c1f26"))

# ------------------------------------------------------------ the near edge of the whole ship
# The strip between the lane and the camera (z 4..6) was bare floor in every corridor and hall; low props fill it.
# 2026-11-30: one set of seven kinds every 5-9 m along the whole ship put the same four groups into every picture (the bench with the red
# box, the three gas bottles, the floor lamp...). Now every room has its own set, groups stand 7-13 m apart and now and then a stretch stays bare.
const EDGE_SETS := [      # [from route x, kinds]
	[5060.0, [0, 1, 5, 7, 4]],          # corridor A, the crew: crates, cable, the janitor's sign, a suitcase, a hatch
	[5150.0, [12, 1, 6, 4, 0]],         # the lab: a sample cooler, cable, the tool bench, a hatch, crates
	[5232.0, [8, 7, 9, 13, 0]],         # corridor B, the loot store: a gnome with a flowerpot, a suitcase, churns, a bicycle wheel, crates
	[5300.0, [2, 3, 1, 4]],             # the reactor tower: gas bottles, a floor lamp, cable, a hatch
	[5400.0, [10, 9, 11, 5]],           # the cow hall: a bale, churns, a bucket with a pitchfork, the janitor's sign
	[5502.0, [2, 6, 1, 3, 4, 0]],       # the engine room and the way to the bridge
]

static func _edge_kinds(x: float) -> Array:
	var kinds: Array = EDGE_SETS[0][1]
	for e in EDGE_SETS:
		if x >= float(e[0]):
			kinds = e[1]
	return kinds

static func _ship_edge(d: Part2Kit, rng: RandomNumberGenerator) -> void:
	var x := Part4Build.DECK_X1 + 4.0
	var end := Part4Build.X1 - 8.0
	var prev := -1
	while x < end:
		var kinds := _edge_kinds(x)
		var kind: int = kinds[rng.randi() % kinds.size()]
		if kind == prev:
			kind = kinds[(kinds.find(kind) + 1) % kinds.size()]
		prev = kind
		if rng.randf() < 0.18:      # a bare stretch now and then
			kind = -1
		var z := 4.3 + rng.randf() * 1.4
		match kind:
			0:      # stacked crates with a teal strip
				for i in 2:
					var w := 0.9 + rng.randf() * 0.3
					d.box(Vector3(x + i * 1.05, 0.38, z), Vector3(w, 0.76, 0.9), Color("5c6778").lightened(rng.randf_range(-0.06, 0.08)))
					d.box(Vector3(x + i * 1.05, 0.5, z + 0.46), Vector3(w * 0.8, 0.07, 0.02), Part4Build.TEAL, Part4Build.TEAL, 0.9)
				d.box(Vector3(x + 0.5, 1.0, z), Vector3(0.8, 0.5, 0.8), Color("6b7688"))
			1:      # a coil of cable
				var coil := d.cyl(Vector3(x, 0.12, z), 0.5, 0.22, Color("1c1f26"), false)
				d.cyl(Vector3(x, 0.24, z), 0.22, 0.1, Color("39414f"), false)
				d.box(Vector3(x + 0.9, 0.03, z + 0.2), Vector3(1.6, 0.05, 0.08), Color("1c1f26")).rotation.y = 0.3
				coil.rotation.z = 0.0
			2:      # gas cylinders chained together
				for i in 3:
					var c: Color = [Color("2f6a86"), Color("c8423a"), Color("c9a95a")][(i + rng.randi()) % 3]
					d.cyl(Vector3(x + i * 0.42, 0.5, z), 0.18, 1.0, c, false)
					d.cyl(Vector3(x + i * 0.42, 1.05, z), 0.1, 0.12, PIPE_DARK, false)
				d.box(Vector3(x + 0.42, 0.75, z + 0.2), Vector3(1.3, 0.06, 0.04), PIPE_DARK)
			3:      # a floor lamp with a glowing head
				d.cyl(Vector3(x, 0.05, z), 0.3, 0.1, PIPE_DARK, false)
				d.cyl(Vector3(x, 0.8, z), 0.05, 1.5, PIPE, false)
				d.box(Vector3(x, 1.65, z), Vector3(0.5, 0.22, 0.22), Color("e9f5ff"), Color("bfe9ff"), 2.0)
			4:      # a grating hatch with a glowing seam
				d.box(Vector3(x, 0.03, z), Vector3(1.8, 0.05, 1.2), Part4Build.DARK)
				for i in 4:
					d.box(Vector3(x - 0.6 + i * 0.4, 0.06, z), Vector3(0.06, 0.02, 1.0), Part4Build.TEAL, Part4Build.TEAL, 0.8)
				d.box(Vector3(x + 1.2, 0.18, z), Vector3(0.5, 0.36, 0.5), Part4Build.AMBER, Part4Build.AMBER, 0.5)
			5:      # a wet-floor sign and a bucket (a janitor of the ship)
				var sign_a := d.box(Vector3(x - 0.15, 0.4, z), Vector3(0.5, 0.8, 0.05), Part4Build.AMBER)
				sign_a.rotation.z = 0.2
				var sign_b := d.box(Vector3(x + 0.15, 0.4, z), Vector3(0.5, 0.8, 0.05), Part4Build.AMBER)
				sign_b.rotation.z = -0.2
				d.cyl(Vector3(x + 0.9, 0.3, z + 0.2), 0.22, 0.6, Color("2f6a86"), false)
				d.box(Vector3(x + 0.9, 0.55, z + 0.2), Vector3(0.5, 0.04, 0.04), PIPE)
			6:      # a bench with a tray of tools
				d.box(Vector3(x, 0.45, z), Vector3(1.6, 0.1, 0.55), Color("6a5a40"))
				for lx in [-0.7, 0.7]:
					d.box(Vector3(x + lx, 0.22, z), Vector3(0.08, 0.44, 0.45), PIPE_DARK)
				d.box(Vector3(x - 0.3, 0.55, z), Vector3(0.5, 0.1, 0.3), Color("c8423a"))
				d.box(Vector3(x + 0.3, 0.52, z), Vector3(0.3, 0.05, 0.4), RIVET)
			7:      # a battered suitcase from Earth with a strap, a second one on its side
				d.box(Vector3(x, 0.3, z), Vector3(0.9, 0.6, 0.32), Color("7a4a2a"))
				d.box(Vector3(x, 0.62, z), Vector3(0.3, 0.05, 0.06), Color("3a2418"))
				d.box(Vector3(x, 0.3, z + 0.17), Vector3(0.06, 0.6, 0.02), Color("c9a95a"))
				d.box(Vector3(x + 0.85, 0.13, z + 0.1), Vector3(0.7, 0.26, 0.5), Color("4a5a3a")).rotation.y = 0.5
			8:      # a garden gnome and a flowerpot with a dead geranium
				d.box(Vector3(x, 0.22, z), Vector3(0.28, 0.36, 0.24), Color("3f6f8f"))
				d.box(Vector3(x, 0.47, z), Vector3(0.22, 0.18, 0.22), Color("e8c8a8"))
				d.box(Vector3(x, 0.45, z + 0.12), Vector3(0.2, 0.14, 0.03), Color("f2efe6"))
				var hat := d.cyl(Vector3(x, 0.68, z), 0.14, 0.3, Color("c8423a"), false)
				(hat.mesh as CylinderMesh).top_radius = 0.0
				var pot := d.cyl(Vector3(x + 0.8, 0.17, z + 0.15), 0.2, 0.34, Color("a8583a"), false)
				(pot.mesh as CylinderMesh).bottom_radius = 0.14
				d.box(Vector3(x + 0.8, 0.42, z + 0.15), Vector3(0.05, 0.2, 0.05), Color("6a5a30")).rotation.z = 0.4
			9:      # milk churns from the farms
				for i in 2 + rng.randi() % 2:
					D.milk_can(d, Vector3(x + i * 0.45, 0.0, z + (i % 2) * 0.25))
			10:      # a bale of the confiscated hay, straw strewn round it
				D.bale(d, Vector3(x, 0.0, z), 0.5)
				for i in 5:
					d.box(Vector3(x + rng.randf_range(-1.0, 1.4), 0.02, z + rng.randf_range(-0.4, 0.5)), Vector3(0.45, 0.02, 0.05), Color("c9a95a")).rotation.y = rng.randf_range(0, PI)
			11:      # a bucket and a pitchfork leaning on it
				d.cyl(Vector3(x, 0.2, z), 0.2, 0.4, Color("8a94a4"), false)
				d.cyl(Vector3(x + 0.25, 0.75, z), 0.025, 1.5, Color("8a6a46"), false).rotation.z = -0.35
				d.box(Vector3(x + 0.52, 1.45, z), Vector3(0.24, 0.04, 0.04), Color("5d6878")).rotation.z = -0.35
			12:      # a sample cooler with a rack of glowing tubes on its lid
				d.box(Vector3(x, 0.3, z), Vector3(0.9, 0.6, 0.55), Color("dfe6ee"))
				d.box(Vector3(x, 0.61, z), Vector3(0.92, 0.04, 0.57), Part4Build.TEAL)
				for i in 4:
					d.cyl(Vector3(x - 0.27 + i * 0.18, 0.75, z), 0.04, 0.24, Color("6ad1c0"), false, Color("6ad1c0"), 1.2)
			13:      # a bicycle wheel and a bent frame from someone's garden
				var wheel := d.cyl(Vector3(x, 0.36, z), 0.36, 0.04, Color("26282a"), false)
				wheel.rotation.x = PI * 0.5
				wheel.rotation.y = 0.4
				d.box(Vector3(x + 0.7, 0.2, z + 0.1), Vector3(0.9, 0.05, 0.05), Color("2f6a86")).rotation.z = 0.3
		x += rng.randf_range(7.0, 13.0)

# ------------------------------------------------------------ the cow hall
# The bubbles hang on bare shelves (same geometry as Part4Build._hall: 3 tiers x 12, x0 + 5 + i * step): each gets a stall - a hay bed, a glowing cradle ring,
# a feeding trough with feed on the shelf's lip and a number plate - with posts and rails between neighbours; the floor below gets bales, buckets and stools.
static func _hall_cows(d: Part2Kit, rng: RandomNumberGenerator) -> void:
	var x0 := Part4Build.HALL_X0
	var x1 := Part4Build.HALL_X1
	var n := 12
	var step := (x1 - x0 - 10.0) / float(n - 1)
	for tier in 3:
		var y := 2.2 + tier * 3.6
		var shelf_top := y - 1.38
		for i in n:
			var bx := x0 + 5.0 + i * step
			var bz := -4.7 + ((i + tier) % 2) * 0.4
			d.box(Vector3(bx, shelf_top + 0.07, bz), Vector3(1.9, 0.14, 1.3), Color("c9a95a").darkened(rng.randf_range(0.0, 0.25)))      # the hay bed
			d.box(Vector3(bx + 0.3, shelf_top + 0.16, bz + 0.2), Vector3(0.8, 0.1, 0.6), Color("d8bd6a"))
			var ring := d.cyl(Vector3(bx, shelf_top + 0.02, bz), 1.15, 0.05, Part4Build.TEAL, false, Part4Build.TEAL, 1.0)
			ring.scale = Vector3(1.0, 1.0, 0.8)
			d.box(Vector3(bx, shelf_top + 0.22, -3.35), Vector3(1.1, 0.34, 0.4), Part4Build.DARK)      # the trough
			d.box(Vector3(bx, shelf_top + 0.4, -3.35), Vector3(0.95, 0.06, 0.28), Color("7a9a4a") if (i + tier) % 2 else Color("c9a95a"))
			if tier == 0 and i % 4 == 0:
				d.box(Vector3(bx, y + 1.55, -5.25), Vector3(0.9, 0.34, 0.06), Part4Build.DARK)
				AlienScript.apply(d.label("Ž-%d%02d" % [tier + 1, i + 1], Vector3(bx, y + 1.55, -5.21), 36, 0.0036, Part4Build.AMBER, Color("1a1220")))
			if i < n - 1:      # post and rail between this stall and the next
				var px := bx + step * 0.5
				d.box(Vector3(px, y + 0.2, -4.6), Vector3(0.1, 3.0, 0.1), Color("6a7486"))
				d.box(Vector3(px, y - 0.4, -4.1), Vector3(0.06, 0.06, 1.2), Color("6a7486"))
		d.box(Vector3((x0 + x1) * 0.5, y + 2.0, -5.5), Vector3(x1 - x0 - 6.0, 0.08, 0.12), Part4Build.TEAL, Part4Build.TEAL, 0.9)      # a feed rail along the tier
	# the floor under the racks: bales, buckets, stools, a hose
	var x := x0 + 4.0
	while x < x1 - 4.0:
		match rng.randi() % 4:
			0:
				d.prop("hay", Vector3(x, 0.0, -3.8), 0.8, rng.randf_range(0, 360), false, false)
			1:
				d.cyl(Vector3(x, 0.28, -3.7), 0.26, 0.56, Color("c8423a") if rng.randf() < 0.5 else Color("2f6a86"), false)
				d.cyl(Vector3(x + 0.7, 0.28, -3.5), 0.26, 0.56, Color("5c6778"), false)
			2:
				for leg in [-0.15, 0.15]:
					d.cyl(Vector3(x + leg, 0.2, -3.6), 0.04, 0.4, Color("6a5a40"), false)
				d.cyl(Vector3(x, 0.42, -3.6), 0.25, 0.06, Color("8a6a44"), false)
				d.cyl(Vector3(x + 0.9, 0.3, -3.4), 0.2, 0.5, Color("e8e0c6"), false)      # a milk churn
			3:
				d.box(Vector3(x, 0.06, -3.7), Vector3(2.4, 0.1, 0.12), Color("1c1f26"))
				d.box(Vector3(x + 1.2, 0.18, -3.7), Vector3(0.3, 0.3, 0.3), Part4Build.AMBER)
		x += rng.randf_range(4.5, 7.5)
