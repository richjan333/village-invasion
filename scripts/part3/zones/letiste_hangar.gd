extends RefCounted
# The hangar, dressed like the tower (Rich 2026-11-26: "vylepši hangár stejně jako věž"). It was a flat-topped shed - the stepped roof only
# showed from above - and the big doors were most of what the camera saw. A hangar is read by its barrel vault: the arched gable over the doors
# (front and back), the curved roof in corrugated sheet with a white verge, the name large in the gable. Inside, for the moment the doors slide
# open: arched trusses with tie rods, hanging lamps that light the yellow Čmelák, painted floor lines, the foreman's office on a mezzanine,
# an engine on its stand under a chain hoist and a tool wall. Visual only; colliders and the doors stay in ZoneLetiste._hangar.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const X0 := 2730.0
const X1 := 2772.0
const ZF := -3.4         # front face (the doors)
const ZB := -20.5        # back wall
const EAVES := 9.0
const RISE := 4.6
const SHELL := Color("8f9a96")
const STEEL := Color("4f5a56")
const WHITE := Color("e2ded2")
const YELLOW := Color("d6a93c")
const WOOD := Color("7a5a3a")

static func dress(k: Part2Kit) -> void:
	var c := Life.chunk(k, "HangarDress")
	_vault(c)
	_gable_front(c)
	_inside(c)
	Life.finish(c, [], true)
	for p in [Vector3(-10.0, 7.6, -11.0), Vector3(10.0, 7.6, -11.0)]:      # the lamps light the plane when the doors open
		var l := OmniLight3D.new()
		l.name = "HangarLamp"
		l.position = Vector3((X0 + X1) * 0.5, 0, 0) + p
		l.omni_range = 18.0
		l.light_energy = 1.1
		l.light_color = Color(1.0, 0.92, 0.76)
		k.root.add_child(l)

# The arc of the vault across the hangar: height at x.
static func roof_y(x: float) -> float:
	var half := (X1 - X0) * 0.5
	var r := (half * half + RISE * RISE) / (2.0 * RISE)
	var cy := EAVES + RISE - r
	var dx := x - (X0 + X1) * 0.5
	return cy + sqrt(maxf(r * r - dx * dx, 0.0))

# Arc segments from x0 to x1 in n pieces, each a box of the given section, lying along z from z0 to z1.
static func _arc(c: Part2Kit, n: int, thick: float, z0: float, z1: float, col: Color, drop := 0.0) -> void:
	var step := (X1 - X0) / n
	for i in n:
		var xa := X0 + i * step
		var xb := xa + step
		var ya := roof_y(xa) - drop
		var yb := roof_y(xb) - drop
		var seg := c.box(Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, (z0 + z1) * 0.5), Vector3(Vector2(step, yb - ya).length() + 0.05, thick, absf(z1 - z0)), col)
		seg.rotation.z = atan2(yb - ya, step)

# The roof in sheet with ribs, the white verge on the front and back gables, ridge vents.
static func _vault(c: Part2Kit) -> void:
	_arc(c, 18, 0.22, ZF + 0.6, ZB - 0.6, Color("6d7774"))
	for z in [ZF + 0.45, ZB - 0.45]:
		_arc(c, 18, 0.38, z - 0.15, z + 0.15, WHITE)
	var rz := ZF - 1.0
	while rz > ZB + 0.5:      # standing seams across the vault
		_arc(c, 18, 0.08, rz - 0.06, rz + 0.06, Color("5f6966"), -0.12)
		rz -= 2.4
	for i in 3:      # vents on the ridge
		var vz := ZF - 4.0 - i * 5.5
		c.box(Vector3((X0 + X1) * 0.5, EAVES + RISE + 0.35, vz), Vector3(1.6, 0.6, 1.2), Color("5f6966"))
		c.box(Vector3((X0 + X1) * 0.5, EAVES + RISE + 0.7, vz), Vector3(2.0, 0.1, 1.5), Color("4a5551"))
	# the gables: the arched wall over the eaves line, front and back, in vertical sheet strips
	for z in [ZF, ZB]:
		var x := X0
		while x < X1 - 0.01:
			var top := roof_y(x + 0.5)
			c.box(Vector3(x + 0.5, (EAVES + top) * 0.5, z), Vector3(1.0, top - EAVES + 0.05, 0.3), SHELL)
			x += 1.0

# The front gable: the name large, louvred vents, a band of glazed sheets following the arc, a floodlight.
static func _gable_front(c: Part2Kit) -> void:
	var mid := (X0 + X1) * 0.5
	var z := ZF + 0.18
	c.box(Vector3(mid, 10.85, z), Vector3(15.0, 2.2, 0.05), Color("2f4a3a"))
	c.box(Vector3(mid, 10.85, z - 0.01), Vector3(15.4, 2.6, 0.04), WHITE)
	c.label("HANGÁR 1", Vector3(mid, 11.1, z + 0.04), 180, 0.0075, Color("f1ecd2"), Color(0, 0, 0, 0))
	c.label("JZD RUDÝ ŘÍJEN · LETECKÁ SKUPINA", Vector3(mid, 10.15, z + 0.04), 52, 0.0055, Color("d8d2b8"), Color(0, 0, 0, 0))
	for side in [-1.0, 1.0]:
		var bx: float = mid + side * 12.5      # louvred vents
		c.box(Vector3(bx, 10.2, z), Vector3(2.2, 1.4, 0.05), STEEL)
		for i in 6:
			c.box(Vector3(bx, 9.65 + i * 0.22, z + 0.05), Vector3(2.0, 0.07, 0.06), Color("6a7671"))
	var gx := X0 + 4.8
	while gx < X1 - 4.0:      # a band of glazed sheets following the arc under the verge (skipping the vents)
		if absf(absf(gx - mid) - 12.5) > 1.6:
			var g := c.box(Vector3(gx, roof_y(gx) - 0.75, z), Vector3(1.8, 0.55, 0.05), Color("8fa3a2"), Color("c8d8d0"), 0.15)
			g.rotation.z = atan2(roof_y(gx + 0.9) - roof_y(gx - 0.9), 1.8)
		gx += 2.4
	c.box(Vector3(mid, 9.35, z + 0.35), Vector3(0.6, 0.3, 0.45), Color("3d4543"))      # floodlight over the doors
	c.box(Vector3(mid, 9.2, z + 0.5), Vector3(0.45, 0.06, 0.3), Color("ffe6b0"), Color("ffe6b0"), 1.6)

# Inside: trusses, tie rods and lamps, floor lines, the mezzanine office, the engine stand with a hoist, the tool wall.
static func _inside(c: Part2Kit) -> void:
	var mid := (X0 + X1) * 0.5
	var tz := ZF - 2.6
	while tz > ZB + 1.0:
		_arc(c, 14, 0.4, tz - 0.12, tz + 0.12, STEEL, 0.4)
		c.box(Vector3(mid, EAVES - 0.3, tz), Vector3(X1 - X0, 0.08, 0.08), STEEL)      # the tie rod
		for i in 5:      # hangers from the arch to the rod
			var hx := X0 + 7.0 * (i + 1)
			var top := roof_y(hx) - 0.5
			c.box(Vector3(hx, (EAVES - 0.3 + top) * 0.5, tz), Vector3(0.05, top - EAVES + 0.3, 0.05), STEEL)
		tz -= 4.4
	for lx in [-12.0, 0.0, 12.0]:
		for lz in [-8.0, -15.0]:
			var p := Vector3(mid + lx, 0.0, lz)
			c.box(p + Vector3(0, 9.6, 0), Vector3(0.03, 2.8, 0.03), Color("2a2a2a"))
			c.cyl(p + Vector3(0, 8.1, 0), 0.45, 0.25, Color("3f5a4a"), false)
			c.cyl(p + Vector3(0, 7.95, 0), 0.25, 0.08, Color("fff0cc"), false, Color("fff0cc"), 1.6)
	# floor: the plane's stand outlined in yellow, a walkway along the back wall, a dashed centre line to the doors
	var pz := -12.0
	for e in [[Vector3(mid - 0.6, 0, pz - 6.0), Vector3(22.0, 0, 0.18)], [Vector3(mid - 0.6, 0, pz + 6.0), Vector3(22.0, 0, 0.18)], [Vector3(mid - 11.6, 0, pz), Vector3(0.18, 0, 12.0)], [Vector3(mid + 10.4, 0, pz), Vector3(0.18, 0, 12.0)]]:
		c.box(e[0] + Vector3(0, 0.047, 0), Vector3(e[1].x, 0.01, e[1].z), YELLOW)
	c.box(Vector3(mid, 0.047, ZB + 2.6), Vector3(X1 - X0 - 1.0, 0.01, 0.14), YELLOW)
	var dz := ZF - 0.8
	while dz > pz + 6.5:
		c.box(Vector3(mid, 0.047, dz), Vector3(0.16, 0.01, 0.8), Color("e8e4d8"))
		dz -= 1.6
	# the foreman's office on a mezzanine in the back right corner, a steel stair up to it
	var ox0 := 2759.0
	var ox1 := 2771.6
	var oz := -17.0
	for x in [ox0, ox1 - 0.2]:
		c.box(Vector3(x, 1.5, oz), Vector3(0.2, 3.0, 0.2), STEEL)
	c.box(Vector3((ox0 + ox1) * 0.5, 3.1, (oz + ZB) * 0.5), Vector3(ox1 - ox0, 0.25, oz - ZB), Color("6a6f6c"))
	c.box(Vector3((ox0 + ox1) * 0.5, 3.6, oz + 0.05), Vector3(ox1 - ox0, 0.8, 0.08), Color("b9b39b"))
	c.box(Vector3((ox0 + ox1) * 0.5, 4.5, oz + 0.05), Vector3(ox1 - ox0, 1.0, 0.05), Color("3a4a52"), Color("f2c978"), 0.5)      # the window band, lit
	for i in 6:
		c.box(Vector3(ox0 + 0.2 + i * (ox1 - ox0 - 0.4) / 5.0, 4.5, oz + 0.09), Vector3(0.08, 1.0, 0.05), STEEL)
	c.box(Vector3((ox0 + ox1) * 0.5, 5.15, oz + 0.05), Vector3(ox1 - ox0, 0.3, 0.08), Color("b9b39b"))
	c.box(Vector3((ox0 + ox1) * 0.5, 5.35, (oz + ZB) * 0.5), Vector3(ox1 - ox0 + 0.3, 0.12, oz - ZB + 0.3), Color("5f655f"))
	c.box(Vector3(ox0 + 2.0, 5.65, oz + 0.12), Vector3(1.6, 0.5, 0.04), Color("e8e4d8"))
	c.label("MISTR", Vector3(ox0 + 2.0, 5.65, oz + 0.16), 48, 0.0045, Color("2a2a2a"), Color(0, 0, 0, 0))
	for i in 10:      # the stair, climbing toward the office along the right side wall's foot
		c.box(Vector3(ox0 - 3.4 + i * 0.34, 0.3 + i * 0.3, oz + 0.8), Vector3(0.34, 0.05, 0.9), Color("8a949a"))
	var rail := c.box(Vector3(ox0 - 1.7, 2.6, oz + 1.25), Vector3(4.4, 0.05, 0.05), YELLOW)
	rail.rotation_degrees.z = 41.0
	# under it: tool cabinets
	for i in 4:
		c.box(Vector3(ox0 + 1.4 + i * 1.3, 0.9, ZB + 0.6), Vector3(1.1, 1.8, 0.6), Color("4a6670") if i % 2 else Color("56707a"))
	# the engine on its stand under a chain hoist hanging from the truss
	var e := Vector3(2746.0, 0.0, -17.2)
	for sx in [-0.6, 0.6]:
		for sz in [-0.4, 0.4]:
			c.box(e + Vector3(sx, 0.45, sz), Vector3(0.08, 0.9, 0.08), Color("c8423a"))
	c.box(e + Vector3(0, 0.92, 0), Vector3(1.4, 0.08, 1.0), Color("c8423a"))
	c.cyl(e + Vector3(0, 1.45, 0), 0.5, 0.9, Color("3a3f44"))
	for i in 5:      # cylinder heads round the crankcase
		var a := i * TAU / 5.0
		c.box(e + Vector3(0.2, 1.45 + sin(a) * 0.55, cos(a) * 0.55), Vector3(0.3, 0.22, 0.22), Color("55595c"))
	c.box(e + Vector3(0, 5.6, 0), Vector3(0.04, 7.0, 0.04), Color("6a6f6c"))
	c.box(e + Vector3(0, 2.4, 0), Vector3(0.3, 0.35, 0.2), YELLOW)
	# the tool wall: a pegboard with tool shapes
	c.box(Vector3(2752.0, 2.0, ZB + 0.27), Vector3(5.0, 1.6, 0.04), Color("b8a888"))
	for i in 12:
		var tx := 2749.8 + (i % 6) * 0.85
		var ty := 1.6 + (i / 6) * 0.75
		c.box(Vector3(tx, ty, ZB + 0.31), Vector3(0.08 if i % 3 else 0.3, 0.45 if i % 3 else 0.08, 0.03), Color("3a3f44"))
