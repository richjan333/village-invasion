extends RefCounted
# The airfield laid out again from a blank sheet (Rich 2026-11-26: "jak by vypadalo kdyby jsi dostal zadání a měl prázdné plátno"). The old one read
# as a road with a tower and a hangar in an empty green: the runway was a thin strip far back, the space between the fence and the runway was bare,
# the farm behind was two plain boxes. A JZD agricultural strip of the eighties has a clear order, and that order is what makes it read:
#   lane / fence (z -6.6)  ->  hardstands and services (z -8..-25)  ->  the grass runway (z -27..-41)  ->  windbreak, fields and the farm (z -44..)
# Left to right along the route: the gate, the loading pad with its shelter (Čmeláks are filled with chemicals here), the tower, the fuel depot,
# the radio mast and the met station, the workshop, the hangar, the taxiway to the runway and the chemical store at the end.
# Everything here is scenery behind the fence: no colliders, nothing on the lane; the gameplay anchors stay in ZoneLetiste.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const CONCRETE := Color("8d8f88")
const JOINT := Color("62655f")
const STEEL := Color("56616f")
const IRON := Color("3f4442")
const WHITE := Color("eeebe0")
const RED := Color("b8382e")
const YELLOW := Color("d6a93c")
const MOWN := Color("7d9a55")
const RUNWAY_A := Color("a6bc70")      # clearly lighter than the field: from the low game camera the runway is a thin band, colour is what shows it
const RUNWAY_B := Color("9bb267")
const ORANGE := Color("e8642a")
const PAD_X0 := 2613.0
const PAD_X1 := 2651.0
const PAD_Z0 := -9.0
const PAD_Z1 := -25.0
const TAXI_X := 2778.0       # the taxiway from the apron road past the hangar's end to the runway
const DEPOT_X := 2688.0
const MAST_X := 2721.0
const STORE_X := 2793.0

static func build(k: Part2Kit) -> void:
	var c := Life.chunk(k, "AirfieldGround")
	_ground(c)
	_pad(c)
	_taxiway(c)
	var x := 2606.0
	while x < 2796.0:      # blue apron edge lights along the near verge: the one airfield thing the lane itself shows
		c.box(Vector3(x, 0.06, 2.35), Vector3(0.3, 0.12, 0.3), CONCRETE)
		c.cyl(Vector3(x, 0.28, 2.35), 0.05, 0.36, Color("c9a23a"), false)
		c.box(Vector3(x, 0.5, 2.35), Vector3(0.16, 0.14, 0.16), Color("4a78c8"), Color("6a9ae8"), 0.8)
		x += 15.0
	Life.finish(c)
	var s := Life.chunk(k, "AirfieldServices")
	_shelter(s)
	_depot(s)
	_mast(s)
	_met_station(s, Vector3(2709.0, 0.0, -15.0))
	_chem_store(s)
	Life.finish(s, [], true)
	_far(k)

# Mown bands across the whole field (an airfield is cut in long passes, it reads at once), the runway in its own lighter stripes with white
# threshold bars at both ends.
static func _ground(c: Part2Kit) -> void:
	var z := -7.2
	var i := 0
	while z > -46.0:
		var runway := z < -26.9 and z > -41.1
		if not runway and i % 2 == 0:
			_band(c, 2530.0, 2850.0, z - 1.25, 2.5, MOWN)
		z -= 2.5
		i += 1
	for j in 6:      # the runway: six stripes along it
		c.box(Vector3(2690.0, 0.06, -27.6 - j * 2.33), Vector3(340.0, 0.02, 2.33), RUNWAY_A if j % 2 == 0 else RUNWAY_B)
	for tx: float in [2574.0, 2806.0]:      # threshold bars (painted on the grass with lime)
		for j in 7:
			c.box(Vector3(tx, 0.08, -28.6 - j * 1.8), Vector3(5.0, 0.02, 0.7), WHITE)
	var bx := 2531.0
	while bx < 2850.0:      # edge boards: white-and-orange boards standing on both edges, what a grass strip is seen by
		for bz: float in [-26.9, -41.1]:
			_edge_board(c, Vector3(bx, 0.0, bz))
		bx += 24.0
	for tx: float in [2586.0, 2794.0]:      # the aiming marks
		for zz: float in [-30.5, -37.5]:
			c.box(Vector3(tx, 0.08, zz), Vector3(7.0, 0.02, 1.0), WHITE)

static func _edge_board(c: Part2Kit, p: Vector3) -> void:
	for lx in [-0.8, 0.8]:
		c.box(p + Vector3(lx, 0.35, 0.0), Vector3(0.08, 0.7, 0.08), IRON)
	for i in 4:
		c.box(p + Vector3(-0.75 + i * 0.5, 0.95, 0.0), Vector3(0.5, 0.7, 0.06), WHITE if i % 2 == 0 else ORANGE)

# A mown band across the field, cut around the floors it would cover (the tower's paving, the hangar floor, the depot, the pad).
static func _band(c: Part2Kit, x0: float, x1: float, z: float, d: float, col: Color) -> void:
	var holes: Array = []
	if z > -11.6:
		holes.append(Vector2(2648.0, 2678.0))
	if z > -21.0:
		holes.append(Vector2(2729.5, 2772.5))
	if z < -9.5 and z > -20.0:
		holes.append(Vector2(DEPOT_X - 7.2, DEPOT_X + 7.2))
	if z < PAD_Z0 + 1.3 and z > PAD_Z1 - 1.3:
		holes.append(Vector2(PAD_X0, PAD_X1))
	if z < -2.0 and z > -28.0:
		holes.append(Vector2(TAXI_X - 3.5, TAXI_X + 3.5))
	holes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var a := x0
	for h: Vector2 in holes:
		if h.x > a:
			c.box(Vector3((a + h.x) * 0.5, 0.04, z), Vector3(h.x - a, 0.02, d), col)
		a = maxf(a, h.y)
	if x1 > a:
		c.box(Vector3((a + x1) * 0.5, 0.04, z), Vector3(x1 - a, 0.02, d), col)

# The loading pad: a concrete hardstand in slabs with tie-down rings, yellow parking marks and a drain, joined to the runway by a short taxiway.
static func _pad(c: Part2Kit) -> void:
	var w := PAD_X1 - PAD_X0
	var d := PAD_Z0 - PAD_Z1
	var mid := Vector3((PAD_X0 + PAD_X1) * 0.5, 0.05, (PAD_Z0 + PAD_Z1) * 0.5)
	c.box(mid, Vector3(w, 0.1, d), CONCRETE)
	var x := PAD_X0 + 4.75
	while x < PAD_X1 - 0.5:
		c.box(Vector3(x, 0.105, mid.z), Vector3(0.07, 0.012, d), JOINT)
		x += 4.75
	var zz := PAD_Z0 - 4.0
	while zz > PAD_Z1 + 0.5:
		c.box(Vector3(mid.x, 0.105, zz), Vector3(w, 0.012, 0.07), JOINT)
		zz -= 4.0
	c.box(Vector3(mid.x, 0.07, PAD_Z0 + 0.1), Vector3(w + 0.3, 0.14, 0.25), Color("a0a19a"))      # kerb on the near edge
	for st in [[2622.0, -17.0], [2642.0, -20.0]]:      # two stands: a yellow T and four tie-down rings each
		c.box(Vector3(st[0], 0.108, st[1] + 3.0), Vector3(0.25, 0.01, 5.0), YELLOW)
		c.box(Vector3(st[0], 0.108, st[1] + 0.4), Vector3(4.0, 0.01, 0.25), YELLOW)
		for o in [Vector2(-4.5, 0.6), Vector2(4.5, 0.6), Vector2(-1.2, 4.6), Vector2(1.2, 4.6)]:
			c.cyl(Vector3(st[0] + o.x, 0.12, st[1] + o.y), 0.12, 0.03, IRON, false)
	for i in 3:      # oil and chemical stains where the hoppers are filled
		var p := Vector3(2628.0 + i * 7.0, 0.108, -13.0 - (i % 2) * 6.0)
		var s := c.cyl(p, 1.0 + i * 0.3, 0.008, Color("6e7268"), false)
		s.scale.z = 0.6
	c.box(Vector3(mid.x, 0.108, PAD_Z1 + 2.0), Vector3(w - 4.0, 0.01, 0.4), Color("3a3e3c"))      # the drain channel and its grate
	c.box(Vector3(2632.0, 0.05, -26.0), Vector3(7.0, 0.1, 2.2), CONCRETE)      # to the runway
	c.label("PLNICÍ PLOCHA", Vector3(PAD_X0 + 5.0, 0.12, PAD_Z0 - 1.5), 120, 0.009, Color("f2efe6"), Color(0, 0, 0, 0)).rotation_degrees.x = -90.0

# From the apron road past the end of the hangar, through a gate in the fence, back to the runway: the way the Čmelák will leave.
static func _taxiway(c: Part2Kit) -> void:
	c.box(Vector3(TAXI_X, 0.05, -15.2), Vector3(7.0, 0.1, 24.0), CONCRETE)
	var z := -5.0
	while z > -27.0:
		c.box(Vector3(TAXI_X, 0.105, z), Vector3(7.0, 0.012, 0.07), JOINT)
		c.box(Vector3(TAXI_X, 0.108, z - 1.5), Vector3(0.2, 0.01, 1.6), YELLOW)      # the centre line
		z -= 4.0
	for side in [-1.0, 1.0]:      # blue edge lights
		var ez := -6.0
		while ez > -27.0:
			c.box(Vector3(TAXI_X + side * 3.8, 0.22, ez), Vector3(0.18, 0.3, 0.18), Color("4a78c8"), Color("6a9ae8"), 0.8)
			ez -= 6.0

# A steel shelter over the stand where the grounded Čmelák waits for parts: four lattice posts, a single-pitch roof of corrugated sheet.
static func _shelter(s: Part2Kit) -> void:
	var cx := 2622.0
	var cz := -17.5
	for px in [cx - 8.0, cx + 8.0]:
		for pz in [cz + 5.0, cz - 5.0]:
			var h := 5.6 if pz > cz else 6.4
			s.box(Vector3(px, h * 0.5, pz), Vector3(0.3, h, 0.3), STEEL)
			s.box(Vector3(px, 0.1, pz), Vector3(0.6, 0.2, 0.6), CONCRETE)
	for pz in [cz + 5.0, cz - 5.0]:      # eaves beams
		s.box(Vector3(cx, (5.6 if pz > cz else 6.4) - 0.2, pz), Vector3(16.4, 0.4, 0.25), STEEL)
	var roof := s.box(Vector3(cx, 6.1, cz), Vector3(17.4, 0.14, 11.2), Color("6d7774"))
	roof.rotation_degrees.x = -4.1
	for i in 9:      # the ribs of the sheet, seen from below and on the near edge
		s.box(Vector3(cx - 8.0 + i * 2.0, 5.95, cz), Vector3(0.12, 0.12, 10.6), Color("4f5a56")).rotation_degrees.x = -4.1
	s.box(Vector3(cx - 8.0, 2.2, cz - 5.0), Vector3(0.05, 4.0, 0.05), IRON).rotation_degrees.z = 58.0      # wind bracing at the back
	s.box(Vector3(cx + 8.0, 2.2, cz - 5.0), Vector3(0.05, 4.0, 0.05), IRON).rotation_degrees.z = -58.0
	# racks of spare parts and a work lamp under it
	s.box(Vector3(cx + 5.5, 0.9, cz - 4.3), Vector3(3.0, 1.8, 0.7), Color("4f5a56"))
	for r in 3:
		s.box(Vector3(cx + 5.5, 0.4 + r * 0.6, cz - 4.0), Vector3(2.9, 0.05, 0.6), Color("8a8c86"))
	s.box(Vector3(cx + 4.8, 1.25, cz - 3.95), Vector3(0.9, 0.35, 0.4), Color("c9a23a"))
	s.box(Vector3(cx + 6.2, 0.65, cz - 3.95), Vector3(0.6, 0.4, 0.5), Color("3f6a4f"))
	s.box(Vector3(cx, 5.4, cz), Vector3(1.2, 0.12, 0.3), Color("f2f0e6"), Color("f2f0e6"), 1.0)

# The fuel depot: two horizontal tanks on concrete saddles inside a low bund wall, a walkway with a ladder on top, the pump hut and the filling arm.
static func _depot(s: Part2Kit) -> void:
	var x0 := DEPOT_X - 7.0
	var x1 := DEPOT_X + 7.0
	var z0 := -10.5
	var z1 := -19.5
	for z in [z0, z1]:      # the bund wall
		s.box(Vector3(DEPOT_X, 0.45, z), Vector3(x1 - x0, 0.9, 0.3), CONCRETE)
	for x in [x0, x1]:
		s.box(Vector3(x, 0.45, (z0 + z1) * 0.5), Vector3(0.3, 0.9, absf(z1 - z0)), CONCRETE)
	s.box(Vector3(DEPOT_X, 0.03, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.04, absf(z1 - z0)), Color("777a74"))
	for i in 2:
		var tz := -13.0 - i * 4.0
		var tank := s.cyl(Vector3(DEPOT_X, 2.0, tz), 1.45, 10.0, Color("c8cac2"))
		tank.name = "FuelTank%d" % i
		for e in [-5.0, 5.0]:      # dished ends and two red bands
			s.cyl(Vector3(DEPOT_X + e, 2.0, tz), 1.3, 0.25, Color("b0b2aa"))
		for b in [-2.5, 2.5]:
			s.cyl(Vector3(DEPOT_X + b, 2.0, tz), 1.47, 0.35, RED)
		for sx in [-3.2, 0.0, 3.2]:
			s.box(Vector3(DEPOT_X + sx, 0.55, tz), Vector3(0.6, 1.1, 2.4), CONCRETE)
		s.label("NAFTA" if i == 0 else "BENZIN B 91", Vector3(DEPOT_X, 2.1, tz + 1.47), 64, 0.006, Color("2a2a2a"), Color(0, 0, 0, 0))
	s.box(Vector3(DEPOT_X, 3.6, -15.0), Vector3(9.0, 0.08, 1.0), Color("7c7f7a"))      # the walkway between the tanks' tops
	for sx in [-4.4, 4.4]:
		for sz in [-14.55, -15.45]:
			s.box(Vector3(DEPOT_X + sx, 4.1, sz), Vector3(0.05, 1.0, 0.05), YELLOW)
	for sz in [-14.55, -15.45]:
		s.box(Vector3(DEPOT_X, 4.6, sz), Vector3(9.0, 0.05, 0.05), YELLOW)
	for i in 10:      # the ladder up at the near end
		s.box(Vector3(x1 - 0.6, 0.35 + i * 0.35, -10.9), Vector3(0.5, 0.05, 0.05), Color("7c7f7a"))
	for lx in [-0.25, 0.25]:
		s.box(Vector3(x1 - 0.6 + lx, 1.9, -10.9), Vector3(0.05, 3.8, 0.05), Color("7c7f7a"))
	# the pump hut and the hazard board
	var hx := x0 - 3.2
	s.box(Vector3(hx, 1.2, -12.5), Vector3(3.0, 2.4, 2.6), Color("b9b39b"))
	s.box(Vector3(hx, 2.5, -12.5), Vector3(3.4, 0.16, 3.0), Color("5f655f"))
	s.box(Vector3(hx + 0.5, 1.0, -11.18), Vector3(0.9, 2.0, 0.05), Color("4a5a56"))
	s.label("ČS PHM", Vector3(hx - 0.6, 1.9, -11.16), 48, 0.0035, Color("2a2a2a"), Color("d8d2b8"))
	s.box(Vector3(x1 + 0.6, 1.3, -10.3), Vector3(0.08, 2.6, 0.08), IRON)
	s.box(Vector3(x1 + 0.6, 2.2, -10.25), Vector3(1.0, 1.0, 0.04), Color("e8742a"))
	s.label("HOŘLAVINA\nI. TŘÍDY", Vector3(x1 + 0.6, 2.2, -10.21), 36, 0.0028, Color("1e1e1e"), Color(0, 0, 0, 0))
	for i in 3:      # the pipe from the tanks to the pump hut
		s.box(Vector3(x0 - 0.8, 0.6, -13.0 - i * 2.0), Vector3(1.6, 0.14, 0.14), IRON)
	s.box(Vector3(x0 - 1.6, 0.6, -15.0), Vector3(0.14, 0.14, 4.2), IRON)

# The radio mast behind the tower: a tapering four-legged lattice in red and white bands, guy wires, a warning light on top.
static func _mast(s: Part2Kit) -> void:
	var base := Vector3(MAST_X, 0.0, -16.0)
	var h := 24.0
	var seg := 12
	for j in seg:
		var y0 := j * h / seg
		var y1 := (j + 1) * h / seg
		var r0 := lerpf(1.1, 0.35, y0 / h)
		var r1 := lerpf(1.1, 0.35, y1 / h)
		var col := RED if (j / 2) % 2 == 0 else WHITE
		for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var a := base + Vector3(corner.x * r0, y0, corner.y * r0)
			var b := base + Vector3(corner.x * r1, y1, corner.y * r1)
			_strut(s, a, b, 0.09, col)
		for side in 4:      # a diagonal and a ring in each bay, on each face
			var c0: Vector2 = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][side]
			var c1: Vector2 = [Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1)][side]
			_strut(s, base + Vector3(c0.x * r0, y0, c0.y * r0), base + Vector3(c1.x * r1, y1, c1.y * r1), 0.04, col)
			_strut(s, base + Vector3(c0.x * r1, y1, c0.y * r1), base + Vector3(c1.x * r1, y1, c1.y * r1), 0.04, col)
	s.box(base + Vector3(0, h + 0.2, 0), Vector3(0.3, 0.3, 0.3), Color("ff3020"), Color("ff3020"), 2.0)
	for d in [Vector3(-1, 0, 0.2), Vector3(0.4, 0, 1), Vector3(0.3, 0, -1)]:      # three guy wires to concrete blocks
		var anchor: Vector3 = base + d.normalized() * 9.0
		_strut(s, base + Vector3(0, h * 0.7, 0), anchor + Vector3(0, 0.3, 0), 0.02, Color("4a4d4a"))
		s.box(anchor + Vector3(0, 0.2, 0), Vector3(0.8, 0.4, 0.8), CONCRETE)
	for j in 2:      # two dish antennas on the mast
		var dish := s.cyl(base + Vector3(0.8, 14.0 + j * 5.0, 0.6), 0.6, 0.18, WHITE)
		dish.rotation_degrees.y = -50.0 + j * 70.0
	s.box(base + Vector3(0, 0.15, 0), Vector3(2.8, 0.3, 2.8), CONCRETE)

# A thin box from a to b (a lattice member, a guy wire).
static func _strut(s: Part2Kit, a: Vector3, b: Vector3, t: float, col: Color) -> void:
	var m := s.box((a + b) * 0.5, Vector3(t, a.distance_to(b), t), col)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(side, up, side.cross(up)).orthonormalized() * Basis.from_scale(m.basis.get_scale())

# The met station: a white louvred screen on legs, a rain gauge, a wind vane mast and a low white picket around it.
static func _met_station(s: Part2Kit, p: Vector3) -> void:
	for lx in [-0.35, 0.35]:
		for lz in [-0.3, 0.3]:
			s.box(p + Vector3(lx, 0.6, lz), Vector3(0.07, 1.2, 0.07), WHITE)
	s.box(p + Vector3(0, 1.6, 0), Vector3(0.9, 0.8, 0.75), WHITE)
	for i in 5:
		s.box(p + Vector3(0, 1.3 + i * 0.14, 0.39), Vector3(0.86, 0.05, 0.03), Color("cfccc2"))
	s.box(p + Vector3(0, 2.06, 0), Vector3(1.05, 0.08, 0.9), WHITE)
	s.cyl(p + Vector3(1.6, 0.5, 0.4), 0.12, 1.0, Color("c9cbc4"), false)
	s.cyl(p + Vector3(-1.5, 2.5, -0.8), 0.05, 5.0, Color("9a9d98"), false)
	s.box(p + Vector3(-1.5, 5.0, -0.8), Vector3(0.9, 0.06, 0.06), IRON)
	for i in 16:      # the picket fence, 4 x 4 m
		var a := float(i) / 16.0 * TAU
		var q := p + Vector3(clampf(cos(a) * 2.9, -2.0, 2.0), 0.4, clampf(sin(a) * 2.9, -2.0, 2.0))
		s.box(q, Vector3(0.06, 0.8, 0.06), WHITE)
	for e in [Vector3(0, 0.6, 2.0), Vector3(0, 0.6, -2.0)]:
		s.box(p + e, Vector3(4.0, 0.05, 0.04), WHITE)
	for e in [Vector3(2.0, 0.6, 0), Vector3(-2.0, 0.6, 0)]:
		s.box(p + e, Vector3(0.04, 0.05, 4.0), WHITE)

# The chemical store at the end, by the hopper conveyor: a long low brick shed with a gabled roof, roller doors and the yellow-black warning.
static func _chem_store(s: Part2Kit) -> void:
	var z := -17.0
	s.box(Vector3(STORE_X, 2.3, z), Vector3(16.0, 4.6, 8.0), Color("8a4c3c"))      # brick (976b52 would be classified as boards)
	for side in [-1.0, 1.0]:
		var r := s.box(Vector3(STORE_X, 5.25, z + side * 2.1), Vector3(16.8, 0.16, 4.6), Color("5f655f"))
		r.rotation_degrees.x = side * 22.0
	s.box(Vector3(STORE_X, 0.3, z + 4.02), Vector3(16.0, 0.6, 0.05), Color("6a5a48"))      # tarred plinth
	for dx in [-4.0, 3.0]:
		s.box(Vector3(STORE_X + dx, 1.7, z + 4.03), Vector3(3.2, 3.4, 0.06), Color("6a7771"))
		for r in 8:
			s.box(Vector3(STORE_X + dx, 0.2 + r * 0.42, z + 4.07), Vector3(3.2, 0.04, 0.03), Color("4f5a56"))
	s.box(Vector3(STORE_X - 0.5, 4.0, z + 4.05), Vector3(6.0, 0.7, 0.04), Color("f2d24a"))
	s.label("SKLAD AGROCHEMIKÁLIÍ", Vector3(STORE_X - 0.5, 4.0, z + 4.09), 44, 0.0042, Color("1e1e1e"), Color(0, 0, 0, 0))
	for i in 6:
		s.box(Vector3(STORE_X - 6.5 + i * 0.6, 0.6, z + 4.06), Vector3(0.3, 0.3, 0.02), YELLOW if i % 2 == 0 else Color("2a2a2a"))
	for i in 4:      # pallets of sacks waiting by the door
		var px := STORE_X + 6.0 + (i % 2) * 1.4
		var pz := z + 5.0 + (i / 2) * 1.3
		s.box(Vector3(px, 0.08, pz), Vector3(1.2, 0.16, 1.0), Color("806044"))
		for j in 4:
			s.box(Vector3(px + (j % 2) * 0.5 - 0.25, 0.3 + (j / 2) * 0.22, pz), Vector3(0.48, 0.2, 0.85), Color("e6e2d6"))

# Far layer: a windbreak of oaks along the runway's far side, fields in bands beyond, the farm's cowshed and a poplar row.
static func _far(k: Part2Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2626
	var b := Batch.new(2627)
	var fields := [Color("6a5a3c"), Color("c9b06a"), Color("7f9a4e"), Color("a89a5a"), Color("5e6a3c")]
	var x := 2520.0
	while x < 2880.0:      # field strips beyond the windbreak
		var w := rng.randf_range(24.0, 46.0)
		for row in 3:
			var col: Color = fields[rng.randi() % fields.size()]
			b.box(Vector3(x + w * 0.5, 0.05, -64.0 - row * 22.0), Vector3(w - 0.6, 0.04, 21.4), col)
		x += w
	_farm(b)
	b.commit(k.root, "AirfieldFields")
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	x = 2540.0
	while x < 2860.0:      # the windbreak: oaks in a loose line, with gaps where a field track crosses
		if absf(x - 2660.0) > 5.0 and absf(x - 2770.0) > 5.0:
			var sc := rng.randf_range(5.0, 7.0)
			xf.append(Nature.xform(Vector3(x + rng.randf_range(-1.0, 1.0), -0.05, -47.0 + rng.randf_range(-1.5, 1.5)), rng.randf() * TAU, sc, sc * rng.randf_range(0.95, 1.2)))
			tints.append([Color("ffffff"), Color("f3e6a8"), Color("d9efb0"), Color("e8d890")][rng.randi() % 4])
		x += rng.randf_range(4.5, 7.5)
	Nature.scatter(k.root, "tree_oak", xf, tints, "AirfieldWindbreak", 0.02)

# The cooperative's farm behind the windbreak: a long whitewashed cowshed with a row of small windows and roof vents, a timber barn beside it.
static func _farm(b: Batch) -> void:
	var cx := 2612.0
	var cz := -57.0
	b.box(Vector3(cx, 2.4, cz), Vector3(34.0, 4.8, 10.0), Color("d2cbb6"))
	b.box(Vector3(cx, 0.5, cz + 5.02), Vector3(34.0, 1.0, 0.06), Color("8a8272"))
	b.roof(Vector3(cx, 4.8, cz), Vector3(34.8, 3.2, 11.0), Color("8a4a3a"))
	for i in 14:
		b.box(Vector3(cx - 15.6 + i * 2.4, 3.2, cz + 5.04), Vector3(1.0, 0.7, 0.05), Color("3d4852"))
	for i in 4:
		b.box(Vector3(cx - 12.0 + i * 8.0, 8.4, cz), Vector3(1.0, 0.9, 1.0), Color("6a6a62"))
		b.roof(Vector3(cx - 12.0 + i * 8.0, 8.85, cz), Vector3(1.4, 0.5, 1.4), Color("5a5a54"))
	b.box(Vector3(cx + 9.0, 1.4, cz + 5.04), Vector3(3.0, 2.8, 0.06), Color("6a5440"))
	var bx := 2640.0
	var bz := -62.0
	b.box(Vector3(bx, 3.0, bz), Vector3(14.0, 6.0, 9.0), Color("8a6a48"))
	b.roof(Vector3(bx, 6.0, bz), Vector3(14.6, 3.6, 9.8), Color("5a5f68"))
	b.box(Vector3(bx, 2.2, bz + 4.53), Vector3(4.4, 4.4, 0.06), Color("5e4630"))
	for i in 12:
		b.box(Vector3(bx - 6.6 + i * 1.2, 3.0, bz + 4.52), Vector3(0.08, 6.0, 0.05), Color("6e5238"))
