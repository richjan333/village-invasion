class_name IndustryClimb
extends RefCounted
# The hero walks UP and then DOWN in the industrial zone: ramp -> low deck -> ramp -> high deck over hall 02 -> long descent.
# Every collider here is a walkable top surface (the spawner's floor ray finds the topmost one, so aliens land on the same walkway).
# The empty space under the walkway is sealed at both low ends, so nothing can be reached from below.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const RUST := Color("5b6466")      # painted steel like the halls (2026-11-23 rework; the name stays for the old call sites)
const TEAL := Color("426b70")
const STEEL := Color("394b54")
const YELLOW := Color("c2a158")
const WARM := Color("e5af68")
const DECK := Color("3f464b")      # dark steel grating
const TRUSS_DARK := Color("4c5558")
const DEPTH := 1.0          # z extent of the walkway (z -0.5 … 0.5), about one metre wide

# [x_start, y_start, x_end, y_end]; flat when y_start == y_end
const SEGMENTS := [
	[1204.0, 0.0, 1218.0, 3.0],
	[1218.0, 3.0, 1232.0, 3.0],
	[1232.0, 3.0, 1244.0, 5.0],
	[1244.0, 5.0, 1262.0, 5.0],
	[1262.0, 5.0, 1282.0, 0.0],
]
const COVER_DECKS := [1224.0, 1252.0]
const X_FROM := 1202.0
const X_TO := 1286.0

static func height_at(x: float) -> float:
	for s in SEGMENTS:
		if x >= s[0] and x <= s[2]:
			return lerpf(s[1], s[3], (x - s[0]) / (s[2] - s[0]))
	return 0.0

static func build(k: Part2Kit, life: Node3D) -> void:
	var c := Life.chunk(k, "IndustryClimb")
	Enemy.flat_ranges.assign([Vector2(X_FROM, X_TO)])
	for s in SEGMENTS:
		_segment(c, s[0], s[1], s[2], s[3])
	# supports, railings, lamps
	for s in SEGMENTS:
		_supports(c, s[0], s[1], s[2], s[3])
		_pipes(c, s[0], s[1], s[2], s[3])
	for x in COVER_DECKS:
		_deck_cover(c, life, x, height_at(x))
	# Signs and a stair-less "climb" hint.
	c.light(Vector3(1225, 5.6, -1.5), WARM, 1.0, 8.0)
	c.light(Vector3(1252, 7.6, -1.5), Color("9dcbd5"), 1.0, 8.0)
	c.light(Vector3(1273, 4.0, -1.5), WARM, 0.9, 8.0)
	c.label("POZOR · VÝŠKA 5 m", Vector3(1253, 7.0, -0.7), 48, 0.004, YELLOW)
	c.label("PÁRA 0,6 MPa  →", Vector3(1250, 4.15, -0.25), 40, 0.0042, Color("e8e2d4"), Color("2a2e30"))
	Life.finish(c)
	_steam_and_sparks(k)

static func _segment(c: Part2Kit, xa: float, ya: float, xb: float, yb: float) -> void:
	var run := xb - xa
	var rise := yb - ya
	var length := sqrt(run * run + rise * rise)
	var ang := atan2(rise, run)
	var mid := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, 0.0)
	var n := Vector3(-sin(ang), cos(ang), 0.0)
	var thick := 0.5
	var center := mid - n * thick * 0.5
	var sol := c.solid(center, Vector3(length, thick, DEPTH + 0.6))
	sol.rotation.z = ang
	var plate := c.box(center, Vector3(length, thick, DEPTH), DECK)
	plate.rotation.z = ang
	# grating strips and yellow edge on the top face
	var edge := c.box(mid + n * 0.01 + Vector3(0, 0, DEPTH * 0.5 - 0.05), Vector3(length, 0.06, 0.1), YELLOW)
	edge.rotation.z = ang
	var count := int(length / 1.1)
	for i in count:
		var t := (i + 0.5) / count
		var p := Vector3(lerpf(xa, xb, t), lerpf(ya, yb, t), 0.0) + n * 0.02
		var slat := c.box(p, Vector3(0.12, 0.03, DEPTH - 0.4), Color("3a444c"))
		slat.rotation.z = ang

static func _supports(c: Part2Kit, xa: float, ya: float, xb: float, yb: float) -> void:
	var run := xb - xa
	var length := sqrt(run * run + (yb - ya) * (yb - ya))
	var ang := atan2(yb - ya, run)
	# back railing (behind the hero lane) and a low toe-board in front: the hero is never hidden
	var rail_a := Vector3(xa, ya + 1.1, -0.55)
	var rail_b := Vector3(xb, yb + 1.1, -0.55)
	Life.beam(c, rail_a, rail_b, 0.06, YELLOW)
	Life.beam(c, rail_a - Vector3(0, 0.5, 0), rail_b - Vector3(0, 0.5, 0), 0.04, YELLOW)
	var posts := maxi(2, int(length / 3.0) + 1)
	for i in posts:
		var t := float(i) / (posts - 1)
		var x := lerpf(xa, xb, t)
		var y := lerpf(ya, yb, t)
		c.box(Vector3(x, y + 0.55, -0.55), Vector3(0.09, 1.1, 0.09), YELLOW)
		if y > 1.6 and i % 2 == 0:
			# pipe-rack portal behind the lane: an H-section post, a crossbeam carrying the pipes under the deck, knee braces, a footing
			var top := y - 1.15
			c.box(Vector3(x, top * 0.5, -0.75), Vector3(0.26, top, 0.26), RUST)
			c.box(Vector3(x, top * 0.5, -0.75), Vector3(0.06, top, 0.4), TRUSS_DARK)
			c.box(Vector3(x, top, -0.35), Vector3(0.24, 0.22, 1.3), RUST)
			Life.beam(c, Vector3(x, top - 0.9, -0.75), Vector3(x, top - 0.05, 0.05), 0.08, RUST)
			c.box(Vector3(x, 0.12, -0.75), Vector3(0.8, 0.24, 0.8), Color("7c807a"))
	var front := c.box(Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 + 0.2, DEPTH * 0.5), Vector3(length, 0.28, 0.06), STEEL)
	front.rotation.z = ang

static func _deck_cover(c: Part2Kit, life: Node3D, x: float, y: float) -> void:
	c.prop("crate", Vector3(x, y, -0.3), 0.9, 8, false, false)
	life.cover_ranges.append(Vector2(x - 1.15, x + 1.15))
	c.label("[C]", Vector3(x, y + 1.34, 0.3), 64, 0.006, Color("93c7ba"))

# The pipe bundle the walkway runs on (Rich 2026-11-23: a pipe bridge): a fat insulated steam main in aluminium cladding with bands,
# a rusty return line and a green water pipe, following the slope under the deck, with flanges and red valve wheels now and then.
static func _pipes(c: Part2Kit, xa: float, ya: float, xb: float, yb: float) -> void:
	var run := xb - xa
	var ang := atan2(yb - ya, run)
	var length := sqrt(run * run + (yb - ya) * (yb - ya))
	var n := Vector3(-sin(ang), cos(ang), 0.0)
	var mid := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, 0.0)
	var lines := [[0.3, -0.85, -0.3, Color("b9bcb8")], [0.17, -0.72, -0.85, Color("7a4a36")], [0.13, -1.05, -0.95, Color("4f6a52")]]      # radius, below deck, z, colour
	for ln in lines:
		var r: float = ln[0]
		var p: Vector3 = mid + n * float(ln[1]) + Vector3(0, 0, float(ln[2]))
		if mid.y + float(ln[1]) - r < 0.15:
			continue      # the low ends of the ramps: the pipes dive into the ground there
		c.cyl(p, r, length, ln[3], true).rotation.z = ang + PI * 0.5      # cyl lies along x by a +90 deg z turn: keep it and add the slope
		var bands := int(length / 2.0)
		for i in bands:
			var t := (i + 0.5) / bands - 0.5
			var bp := p + Vector3(cos(ang), sin(ang), 0) * (t * length)
			if r > 0.25:      # cladding bands on the steam main
				c.cyl(bp, r + 0.015, 0.06, Color("8e918d"), true).rotation.z = ang + PI * 0.5      # cyl lies along x by a +90 deg z turn: keep it and add the slope
			elif i % 3 == 1:      # flanges on the bare lines
				c.cyl(bp, r + 0.06, 0.08, Color("3a3d3e"), true).rotation.z = ang + PI * 0.5      # cyl lies along x by a +90 deg z turn: keep it and add the slope
	if yb - ya == 0.0 and ya >= 3.0:      # a valve wheel on each flat deck stretch
		var vx := (xa + xb) * 0.5 + 2.0
		c.cyl(Vector3(vx, ya - 0.72 + 0.35, -0.85), 0.04, 0.35, Color("3a3d3e"), false)
		c.cyl(Vector3(vx, ya - 0.72 + 0.55, -0.85), 0.2, 0.05, Color("b8322a"), false)

# Steam from a leaky pipe on the high deck and welding sparks glow under the first ramp.
static func _steam_and_sparks(k: Part2Kit) -> void:
	var rl := RouteLife.ensure(k.root)
	rl.plume(Vector3(1249, 5.3, -0.6), "steam")
	rl.plume(Vector3(1238, 3.2, -0.6), "steam")
