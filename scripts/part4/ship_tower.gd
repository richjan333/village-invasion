class_name ShipTower
extends RefCounted
# Part 4: the reactor tower of the mother ship, a three-storey cut-away block between corridor B and the cow hall (route x 5300..5400).
# The ground floor is sealed in the middle by a bulkhead, so the way on leads over the top: up two flights to the first and the second storey,
# across the catwalk over the reactor core and down two flights on the far side (like the airfield's tower: [E] at the foot of a flight starts
# a scripted climb, Part4Story). No fights are spawned on the floors; runners from the ground follow Kája up the stairs.

const X0 := 5300.0
const X1 := 5400.0
const WALL_H := 15.0
const SEAL_X := 5350.0            # the sealed bulkhead on the ground floor
const FLOOR_Y := [0.0, 6.0, 12.0]
# [x of the foot, y of the foot, x of the top, y of the top]; the foot is the lower end. A, B climb to the right; C, D come down to the right.
const FLIGHTS := [[5306.0, 0.0, 5314.0, 6.0], [5336.0, 6.0, 5344.0, 12.0], [5372.0, 6.0, 5364.0, 12.0], [5388.0, 0.0, 5380.0, 6.0]]
# the walkable floors: [y, x0, x1]
const SLABS := [[6.0, 5308.0, 5342.0], [12.0, 5338.0, 5370.0], [6.0, 5366.0, 5386.0]]
const STAIR_Z := -1.15
const STEPS := 22

const STEEL := Color("56616f")
const PLATE := Color("54546b")
const DARK := Color("2a313d")
const TEAL := Color("3fc7c4")
const MAGENTA := Color("3fc7c4")
const AMBER := Color("e0a040")
const STRIPE := Color("e0a040")

static func build(k: Part2Kit) -> void:
	Part4Build._floor(k, X0, X1, Part4Build.FLOOR)
	Part4Build._wall(k, X0, X1, WALL_H, PLATE, TEAL)
	Enemy.flat_ranges.append(Vector2(Part2.world_x(X0), Part2.world_x(X1)))      # fights around the tower are drawn in the hero plane
	var c := Life.chunk(k, "ReactorTower")
	_core(k, c)
	for s in SLABS:
		_slab(c, float(s[0]), float(s[1]), float(s[2]))
	for f in FLIGHTS:
		_flight(c, f)
	_seal(k, c)
	_dressing(k, c)
	Life.finish(c)

const Life = preload("res://scripts/part2/zones/estate_life.gd")

# The reactor core behind the floors: a tall glowing column with rings, feed pipes and the glow it throws.
static func _core(k: Part2Kit, c: Part2Kit) -> void:
	var cx := 5355.0
	var core := c.cyl(Vector3(cx, 8.0, -4.6), 2.6, 17.0, Color("1a3a46"), false, TEAL, 0.9)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var inner := c.cyl(Vector3(cx, 8.0, -4.6), 1.1, 17.4, Color("9ffcf0"), false, TEAL, 3.4)
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y in [1.0, 4.0, 7.0, 10.0, 13.0, 16.0]:
		c.cyl(Vector3(cx, y, -4.6), 3.1, 0.35, DARK, false)
		c.cyl(Vector3(cx, y + 0.22, -4.6), 3.12, 0.06, TEAL, false, TEAL, 1.6)
	for side in [-1.0, 1.0]:      # feed pipes from the core into the walls
		for y in [3.0, 9.0, 14.0]:
			c.cyl(Vector3(cx + side * 12.0, y, -5.0), 0.4, 18.0, STEEL, true)
			c.cyl(Vector3(cx + side * 21.0, y, -5.0), 0.46, 0.5, DARK, true)
	k.light(Vector3(cx, 8.0, -1.0), TEAL, 2.2, 22.0)
	k.light(Vector3(cx, 14.0, 1.0), Color("bfe9ff"), 1.0, 16.0)
	k.light(Vector3(5318.0, 3.0, 1.0), Color("bfe9ff"), 0.9, 14.0)
	k.light(Vector3(5390.0, 3.0, 1.0), Color("bfe9ff"), 0.9, 14.0)
	Part4Build._sign(k, 5322.0, 13.4, "OO-9 REAKTOR", "NEVSTUPOVAT – ZÁŘÍ")

# A walkable floor: a solid front strip the hero walks on (its cut face looks at the camera), a lighter strip behind it where the stairs are not,
# a short guard wall at each end so nobody walks off the edge.
static func _slab(c: Part2Kit, y: float, x0: float, x1: float) -> void:
	var mid := (x0 + x1) * 0.5
	var w := x1 - x0
	c.box(Vector3(mid, y - 0.2, 0.5), Vector3(w, 0.4, 2.2), Color("5b6677"))
	c.solid(Vector3(mid, y - 0.2, 0.5), Vector3(w, 0.4, 2.2))
	c.box(Vector3(mid, y + 0.015, 0.5), Vector3(w, 0.03, 2.1), Color("3a4352"))
	c.box(Vector3(mid, y + 0.04, 1.58), Vector3(w, 0.03, 0.12), STRIPE)      # the hazard edge
	c.box(Vector3(mid, y - 0.55, 0.5), Vector3(w, 0.5, 2.0), DARK)      # the underside bracket
	for seg in _back_segments(y, x0, x1):
		c.box(Vector3((seg.x + seg.y) * 0.5, y - 0.2, -1.55), Vector3(seg.y - seg.x, 0.4, 1.9), Color("6a7486"))
	for x in [x0, x1]:
		c.box(Vector3(x, y + 0.8, 0.5), Vector3(0.25, 1.6, 2.4), STEEL)
		c.solid(Vector3(x, y + 0.8, 0.5), Vector3(0.3, 1.6, 2.4))
		c.box(Vector3(x, y + 1.7, 1.2), Vector3(0.28, 0.1, 0.1), AMBER, AMBER, 1.6)
	for x in range(int(x0) + 3, int(x1) - 1, 6):      # rail posts and a rail along the open front
		c.box(Vector3(float(x), y + 0.5, 1.58), Vector3(0.06, 1.0, 0.06), STRIPE)
	Life.beam(c, Vector3(x0, y + 1.0, 1.58), Vector3(x1, y + 1.0, 1.58), 0.05, STRIPE)

# The back strip of a floor stops where a flight passes through it.
static func _back_segments(y: float, x0: float, x1: float) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	for f in FLIGHTS:
		var top_y: float = maxf(float(f[1]), float(f[3]))
		if absf(top_y - y) < 0.1:      # a flight whose upper end is this floor comes up through it
			var a := minf(float(f[0]), float(f[2]))
			var b := maxf(float(f[0]), float(f[2]))
			var reach := (b - a) * 2.4 / absf(float(f[3]) - float(f[1]))
			var upper_x: float = float(f[2]) if float(f[3]) > float(f[1]) else float(f[0])
			var lower_x: float = float(f[0]) if float(f[3]) > float(f[1]) else float(f[2])
			var from_x: float = upper_x - signf(upper_x - lower_x) * reach
			cuts.append(Vector2(minf(from_x, upper_x), maxf(from_x, upper_x)))
	var segs: Array[Vector2] = [Vector2(x0, x1)]
	for cut in cuts:
		var next: Array[Vector2] = []
		for s in segs:
			if cut.y <= s.x or cut.x >= s.y:
				next.append(s)
				continue
			if cut.x > s.x:
				next.append(Vector2(s.x, cut.x))
			if cut.y < s.y:
				next.append(Vector2(cut.y, s.y))
		segs = next
	return segs

# One steel flight in the back: treads, risers, stringers, a yellow rail on the open side.
static func _flight(c: Part2Kit, f: Array) -> void:
	var xa: float = f[0]
	var xb: float = f[2]
	var ya: float = f[1]
	var yb: float = f[3]
	var dir := signf(xb - xa)
	var tread := absf(xb - xa) / STEPS
	var rise := (yb - ya) / STEPS
	for i in STEPS:
		var x := xa + dir * (i + 0.5) * tread
		var y := ya + (i + 1) * rise
		c.box(Vector3(x, y - 0.03, STAIR_Z), Vector3(tread + 0.03, 0.06, 1.1), Color("8a949a"))
		c.box(Vector3(x - dir * tread * 0.5, y - rise * 0.5, STAIR_Z), Vector3(0.03, rise, 1.04), Color("3a444b"))
	var ang := atan2(yb - ya, xb - xa)
	var length := Vector2(xb - xa, yb - ya).length()
	for zo in [-0.55, 0.55]:
		var stringer := c.box(Vector3((xa + xb) * 0.5, (ya + yb) * 0.5 - 0.17, STAIR_Z + zo), Vector3(length, 0.3, 0.07), STEEL)
		stringer.rotation.z = ang
	Life.beam(c, Vector3(xa, ya + 1.0, STAIR_Z + 0.58), Vector3(xb, yb + 1.0, STAIR_Z + 0.58), 0.06, STRIPE)
	for i in range(0, STEPS, 4):
		var t := (i + 0.5) / STEPS
		c.box(Vector3(lerpf(xa, xb, t), lerpf(ya, yb, t) + 0.5, STAIR_Z + 0.58), Vector3(0.05, 1.0, 0.05), STRIPE)

# The sealed bulkhead across the ground floor: the lane is shut here, the stairs are the way on.
static func _seal(k: Part2Kit, c: Part2Kit) -> void:
	c.box(Vector3(SEAL_X, 3.0, 0.0), Vector3(0.9, 6.0, 6.4), Color("5a3a46"))
	for i in 6:
		c.box(Vector3(SEAL_X + 0.46, 0.5 + i * 1.0, 0.0), Vector3(0.04, 0.35, 6.2), STRIPE if i % 2 == 0 else DARK)
	c.box(Vector3(SEAL_X, 6.4, 0.0), Vector3(1.0, 0.8, 6.6), DARK)
	c.solid(Vector3(SEAL_X, 4.0, 0.0), Vector3(0.9, 8.0, 7.0))
	c.box(Vector3(SEAL_X, 4.6, 3.3), Vector3(0.5, 5.2, 0.4), STEEL)
	c.box(Vector3(SEAL_X - 1.2, 2.4, 2.4), Vector3(2.4, 1.0, 0.1), Color("2f2a1a"))
	AlienScript.apply(k.label("ZAPLOMBOVÁNO", Vector3(SEAL_X - 1.2, 2.65, 2.47), 52, 0.0045, Color("ffd060")))
	AlienScript.apply(k.label("OBCHÁZKA PŘES PATRA", Vector3(SEAL_X - 1.2, 2.2, 2.47), 40, 0.0036, Color("f4efe0")))
	k.box(Vector3(SEAL_X, 5.4, 3.55), Vector3(0.5, 0.3, 0.1), Color("ff3a3a"), Color("ff3a3a"), 2.2)

# Consoles, crates and signs on the floors.
static func _dressing(k: Part2Kit, c: Part2Kit) -> void:
	for sx in [5312.0, 5326.0]:      # first floor: control desks
		c.box(Vector3(sx, 6.55, -1.9), Vector3(2.4, 1.1, 0.8), Color("4d5a5f"))
		c.box(Vector3(sx, 7.25, -1.9), Vector3(1.6, 0.4, 0.3), Color("2f3e46"), TEAL, 0.7)
		c.box(Vector3(sx + 0.7, 6.95, -1.45), Vector3(0.12, 0.08, 0.04), AMBER, AMBER, 1.6)
	for sx in [5342.0, 5360.0]:      # second floor: coolant racks
		c.box(Vector3(sx, 13.0, -2.0), Vector3(1.5, 2.0, 0.6), STEEL)
		for j in 4:
			var lit: Color = AMBER if j % 2 else TEAL
			c.box(Vector3(sx, 12.4 + j * 0.45, -1.68), Vector3(1.2, 0.05, 0.03), lit, lit, 1.4)
	for sx in [5370.0, 5380.0]:      # first floor, far side: cargo
		c.box(Vector3(sx, 6.55, -1.7), Vector3(1.4, 1.1, 1.0), Color("5c6778"))
		c.box(Vector3(sx, 7.15, -1.7), Vector3(1.5, 0.1, 1.1), DARK)
	for lamp in [[5324.0, 5.2], [5356.0, 11.2], [5376.0, 5.2]]:
		var y: float = lamp[1]
		c.box(Vector3(float(lamp[0]), y + 0.4, -1.4), Vector3(2.4, 0.12, 0.5), Color("bfe9ff"), Color("bfe9ff"), 2.0)
	# ground floor: the lower wall was a bare blue slab; transformers and a pipe run in front of it, a console and cargo near the foot of the first flight
	for sx in [5320.0, 5332.0, 5366.0]:
		c.box(Vector3(sx, 1.4, -2.2), Vector3(2.2, 2.8, 1.0), Color("3c4756"))
		c.box(Vector3(sx, 2.95, -2.2), Vector3(2.4, 0.15, 1.1), DARK)
		for j in 3:
			var lit: Color = TEAL if j % 2 == 0 else AMBER
			c.box(Vector3(sx, 0.9 + j * 0.6, -1.68), Vector3(1.5, 0.08, 0.03), lit, lit, 1.3)
	c.cyl(Vector3(5340.0, 3.4, -2.6), 0.25, 60.0, STEEL, true)
	c.box(Vector3(5302.5, 0.5, -1.2), Vector3(2.4, 1.0, 0.9), Color("5c6778"))
	c.box(Vector3(5302.5, 1.05, -1.2), Vector3(2.5, 0.1, 1.0), DARK)
	c.box(Vector3(5380.0, 0.4, -1.4), Vector3(1.6, 0.8, 1.0), Color("5c6778"))
	Part4Build._sign(k, 5340.0, 9.4, "KZZRT AD-14", "PATRA 2 A 3 – NEKOUŘIT")
	Part4Build._sign(k, 5390.0, 9.0, "OO-7 VÝTAH", "NEFUNGUJE – POUŽÍT SCHODY")
	AlienScript.apply(k.label("PATRO 1", Vector3(5316.0, 8.8, -2.2), 52, 0.0045, Color("f4efe0"), Color("1a1220")))
	AlienScript.apply(k.label("PATRO 2", Vector3(5352.0, 14.4, -2.2), 52, 0.0045, Color("f4efe0"), Color("1a1220")))
