class_name ShipDetails
extends Node3D
# Detail pass for the inside of the mother ship (2026-11-05, round 3 of the part-3/4 density work). Part4Build only had walls, lights and the
# props the story needs; this adds the clutter of a ship that has been working for a while: conduits and cables on the walls, steam from the
# floor vents, blinking indicator lamps, wall screens with the collection plan, stacked crates of loot from Earth, a janitor's cart, the lab's
# specimens (a garden gnome, a Trabant hubcap), hay, a trough and milk cans in the cow hall with a rack of the cow bells lost on the way, and the
# commander's things on the bridge. Decoration only: nothing in the lane (|z| < 2.7) except low flat things, no colliders.
# This node also blinks the lamps (one material each, a few dozen at most).

const D = preload("res://scripts/part2/zones/detail_pass.gd")
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const PIPE := Color("5d6878")
const PIPE_DARK := Color("3a4250")
const CRATE := Color("5c6778")
const HAY := Color("c9a95a")
const GNOME_RED := Color("c8423a")

var _lamps: Array[Dictionary] = []      # {mat, energy, rate, phase}
var _t := 0.0

static func build(k: Part2Kit) -> void:
	var life := ShipDetails.new()
	life.name = "ShipDetails"
	k.root.add_child(life)
	var lamps := Part2Kit.new(life)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5000
	_deck(k, life, lamps)
	for c in [[Part4Build.DECK_X1 + 1.0, Part4Build.LAB_X0, "A"], [Part4Build.LAB_X1, Part4Build.TOWER_X0, "B"], [Part4Build.HALL_X1, Part4Build.BRIDGE_X0, "C"]]:
		_corridor(k, life, lamps, rng, float(c[0]), float(c[1]), String(c[2]))
	_lab(k, life, lamps, rng)
	_hall(k, life, lamps, rng)
	_bridge(k, life, lamps)

func _process(delta: float) -> void:
	_t += delta
	for l in _lamps:
		var on := sin(_t * float(l.rate) + float(l.phase)) > -0.2
		(l.mat as StandardMaterial3D).emission_energy_multiplier = float(l.energy) * (1.0 if on else 0.12)

# A small lamp that blinks on its own beat.
func lamp(lk: Part2Kit, pos: Vector3, color: Color, rate := 2.0, size := Vector3(0.3, 0.3, 0.08)) -> void:
	var m := StandardMaterial3D.new()      # its own material (a Block would share and rebuild it)
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.4
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lk.root.add_child(mi)
	_lamps.append({"mat": m, "energy": 2.4, "rate": rate, "phase": pos.x * 1.7 + pos.y})

# ------------------------------------------------------------ pieces
static func _conduits(d: Part2Kit, x0: float, x1: float, h: float) -> void:
	var mid := (x0 + x1) * 0.5
	for p in [[h - 0.9, 0.18, PIPE], [h - 1.35, 0.12, PIPE_DARK], [0.6, 0.1, PIPE_DARK]]:
		d.cyl(Vector3(mid, float(p[0]), -5.45), float(p[1]), x1 - x0, p[2])
	var x := x0 + 1.5
	while x < x1:
		d.box(Vector3(x, h - 1.1, -5.55), Vector3(0.12, 0.9, 0.2), PIPE_DARK)      # brackets
		x += 3.0
	# a sagging cable bundle between the ribs
	x = x0 + 3.0
	while x + 6.0 < x1:
		for i in 4:
			var t := (i + 0.5) / 4.0
			var sag := sin(t * PI) * 0.6
			d.box(Vector3(x + t * 6.0, 8.2 - sag, -5.5), Vector3(1.6, 0.07, 0.07), Color("1c2028")).rotation_degrees.z = (0.5 - t) * 30.0
		x += 12.0

static func _screen(d: Part2Kit, x: float, y: float, title: String, w := 2.6, h := 1.6, ink := Part4Build.TEAL, z := -5.5) -> void:
	d.box(Vector3(x, y, z), Vector3(w + 0.2, h + 0.2, 0.1), Part4Build.DARK)
	d.box(Vector3(x, y, z + 0.06), Vector3(w, h, 0.04), Color("0c1a22"), ink, 0.25)
	for i in 4:      # bar chart lines
		d.box(Vector3(x - w * 0.3 + i * w * 0.2, y - h * 0.25 + i * 0.08, z + 0.09), Vector3(w * 0.12, h * 0.2 + i * 0.16, 0.02), ink, ink, 1.0)
	AlienScript.apply(d.label(title, Vector3(x, y + h * 0.32, z + 0.1), 32, 0.003, ink, Color("0c1a22")))

static func _crates(d: Part2Kit, x: float, z: float, n: int, text: String) -> void:
	for i in n:
		var cx := x + (i % 3) * 1.15
		var cy := 0.5 + (i / 3) * 1.0
		if d.prop("alien_crate", Vector3(cx, cy - 0.5, z), 1.0, 90.0 * (i % 4), false, false) == null:      # the Tripo crate; boxes as the fallback
			d.box(Vector3(cx, cy, z), Vector3(1.1, 1.0, 1.1), CRATE.lightened(0.05 * (i % 2)))
			d.box(Vector3(cx, cy, z + 0.56), Vector3(0.9, 0.08, 0.02), Part4Build.TEAL, Part4Build.TEAL, 0.8)
	AlienScript.apply(d.label(text, Vector3(x + 1.15, 0.75, z + 0.58), 30, 0.0028, Color("f4efe0"), Color("1a1220")))

static func _vent(k: Part2Kit, d: Part2Kit, x: float, z: float) -> void:
	d.box(Vector3(x, 0.02, z), Vector3(1.4, 0.04, 0.9), Part4Build.DARK)
	for i in 5:
		d.box(Vector3(x - 0.56 + i * 0.28, 0.045, z), Vector3(0.08, 0.02, 0.8), PIPE)
	RouteLife.ensure(k.root).plume(Vector3(x, 0.1, z), "steam", 0.8)

# ------------------------------------------------------------ rooms
static func _deck(k: Part2Kit, life: ShipDetails, lk: Part2Kit) -> void:
	var d := Life.chunk(k, "ShipDeckDetails")
	var x0 := Part4Build.X0
	# tie-down rings, a fuel hose for visiting craft, aerials with turning dishes on the dome base
	for i in 8:
		d.cyl(Vector3(x0 + 6.0 + i * 6.5, 0.03, 3.2), 0.25, 0.04, PIPE, false)
	for i in 14:
		var a := i * 0.45
		d.box(Vector3(x0 + 44.0 + cos(a) * 0.9 + i * 0.25, 0.06, 3.8 + sin(a) * 0.4), Vector3(0.4, 0.1, 0.1), Color("2a2f36")).rotation.y = -a
	Life.finish(d)
	for i in 2:
		var at := Vector3(Part4Build.DECK_X1 - 7.0 + i * 9.0, 10.0, -6.5)
		k.cyl(at + Vector3(0, 0.8, 0), 0.08, 1.6, PIPE, false)
		var dish := P3Spin.make(k.root, at + Vector3(0, 1.7, 0), 0.6 + i * 0.3)
		var dk := Part2Kit.new(dish)
		dk.cyl(Vector3(0, 0, 0.4), 0.7, 0.12, Color("c9d0da"), false).rotation_degrees.x = 70
		dk.box(Vector3(0, 0.2, 0.8), Vector3(0.06, 0.06, 0.5), PIPE_DARK)
	for i in 6:
		life.lamp(lk, Vector3(x0 + 6.0 + i * 9.0, 1.6, -8.7), Part4Build.AMBER if i % 2 else Part4Build.TEAL, 3.0)
	# aerial masts on the parapet with red warning lamps, crates of loot waiting to be stowed, a parked scout saucer
	for i in 3:
		var mx := x0 + 8.0 + i * 18.0
		k.cyl(Vector3(mx, 5.2, -9.0), 0.1, 6.0, PIPE, false)
		k.box(Vector3(mx, 7.0, -9.0), Vector3(1.2, 0.08, 0.08), PIPE)
		life.lamp(lk, Vector3(mx, 8.3, -9.0), Color("ff3a2a"), 1.3, Vector3(0.35, 0.35, 0.35))
	var dc := Life.chunk(k, "ShipDeckCrates")
	_crates(dc, x0 + 3.0, -6.4, 6, "ZEMĚ – KRÁVY\nNEKLOPIT")
	Life.finish(dc)
	var scout := Art.model("drone", false)
	if scout:
		scout.position = Vector3(x0 + 33.0, 1.2, -6.8)
		scout.scale = Vector3.ONE * 2.2
		k.root.add_child(scout)

static func _corridor(k: Part2Kit, life: ShipDetails, lk: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, tag: String) -> void:
	var d := Life.chunk(k, "ShipCorridor%s" % tag)
	_conduits(d, x0, x1, Part4Build.WALL_H)
	var x := x0 + 5.0
	var i := 0
	var kind := -1      # C1: what stands at the wall's foot, picked at random without repeats (was i % 4: the same crate stack every 28 m)
	while x < x1 - 4.0:
		var next := rng.randi() % 4
		if next == kind:
			next = (next + 1 + rng.randi() % 3) % 4
		kind = next
		# lamps by the ribs, a vent in the floor every other bay, clutter at the wall's foot
		life.lamp(lk, Vector3(x + 0.6, 2.0, -5.55), [Part4Build.TEAL, Part4Build.AMBER, Part4Build.MAGENTA][i % 3], 1.5 + (i % 3) * 0.9)
		if i % 2 == 0:
			_vent(k, d, x + 3.0, -3.4)
		# a coolant column between the ribs: a fat pipe with a glowing collar and a valve wheel
		d.cyl(Vector3(x + 3.4, Part4Build.WALL_H * 0.5, -5.0), 0.32, Part4Build.WALL_H, PIPE, false)
		d.cyl(Vector3(x + 3.4, 3.4, -5.0), 0.42, 0.25, Part4Build.TEAL, false, Part4Build.TEAL, 1.6)
		d.cyl(Vector3(x + 3.4, 1.6, -4.62), 0.28, 0.06, Part4Build.MAGENTA if i % 2 else Part4Build.AMBER, false).rotation_degrees.x = 90
		match kind:
			0:
				_crates(d, x + 5.0 + rng.randf_range(-0.6, 0.6), -4.6, 3 + rng.randi() % 4, ["ZEMĚ – KRÁVY\nNEKLOPIT", "ZEMĚ – SENO\nSUCHÉ", "VZORKY Č. %d\nKŘEHKÉ" % rng.randi_range(2, 40)][rng.randi() % 3])
			1:
				# the janitor's cart: a bucket, a mop and a bin bag
				d.box(Vector3(x + 5.5, 0.45, -4.4), Vector3(1.2, 0.7, 0.7), Color("6a8a9a"))
				d.cyl(Vector3(x + 5.2, 0.95, -4.4), 0.25, 0.4, Color("e0c050"), false)
				d.cyl(Vector3(x + 6.0, 1.3, -4.4), 0.03, 2.0, Color("c9d0da"), false).rotation_degrees.z = 12
				d.box(Vector3(x + 6.2, 0.3, -4.3), Vector3(0.6, 0.6, 0.5), Color("1c2028"))
			2:
				if rng.randf() < 0.5:
					_screen(d, x + 5.0, 2.9, "PLÁN SBĚRU\n112 %" if tag != "C" else "KURZ: DOMŮ", 3.2, 1.7)
			_:
				# a stolen tractor tyre and a stack of milk churns from the farm
				var t := d.cyl(Vector3(x + 5.0, 0.6, -4.6), 0.6, 0.35, Color("26282a"), false)
				t.rotation_degrees.x = 90
				for j in 3:
					D.milk_can(d, Vector3(x + 6.4 + j * 0.42, 0.0, -4.5 + (j % 2) * 0.3))
		# low flat things in front: floor plates, a dropped tool, coolant puddles
		var fz := 3.2 + rng.randf_range(0.0, 1.2)
		d.box(Vector3(x + 2.0, 0.015, fz), Vector3(1.6, 0.03, 1.0), Color("2e3542"))
		if rng.randf() < 0.5:
			D.puddle(d, Vector3(x + 7.0, 0.0, fz), rng.randf_range(0.5, 0.9), Color("1d4a52"))
		x += rng.randf_range(6.0, 9.0)
		i += 1
	if tag == "B":      # hay strewn along the corridor towards the hall
		for j in 30:
			var hx := x0 + rng.randf_range(2.0, x1 - x0 - 2.0)
			d.box(Vector3(hx, 0.02, rng.randf_range(-3.0, 3.8)), Vector3(0.5, 0.02, 0.05), HAY).rotation.y = rng.randf_range(0, PI)
		_screen(d, x0 + 34.0, 7.0, "OBSAZENOST HALY\nŽ-1: 80 KS", 3.0, 1.4, Part4Build.AMBER)
	if tag == "A":
		# the notice board of the crew
		d.box(Vector3(x0 + 44.0, 2.6, -5.5), Vector3(3.2, 2.0, 0.08), Color("8a6a46"))
		AlienScript.apply(d.label("NÁSTĚNKA POSÁDKY\nJÍDELNA: DNES SENO\nZTRÁTY A NÁLEZY:\n1× ZVONEC KRAVSKÝ", Vector3(x0 + 44.0, 2.6, -5.44), 32, 0.003, Color("2a2a2a"), Color("e8dfc0")))
	Life.finish(d)

static func _lab(k: Part2Kit, life: ShipDetails, lk: Part2Kit, rng: RandomNumberGenerator) -> void:
	var x0 := Part4Build.LAB_X0
	var x1 := Part4Build.LAB_X1
	var d := Life.chunk(k, "ShipLabDetails")
	_conduits(d, x0, x1, Part4Build.WALL_H)
	# a shelf of specimen jars
	for s in 2:
		var sx := x0 + 4.0 + s * 46.0
		for row in 3:
			d.box(Vector3(sx + 2.0, 2.5 + row * 1.0, -5.4), Vector3(4.4, 0.08, 0.6), Part4Build.DARK)
			for j in 6:
				var c: Color = [Color("6ad1c0"), Color("c46aa8"), Color("d6c86a")][(j + row) % 3]
				d.cyl(Vector3(sx + 0.2 + j * 0.72, 2.8 + row * 1.0, -5.4), 0.16, 0.5, c.darkened(0.3), false, c, 0.35)
	# the Earth specimens: a garden gnome in a tube and a Trabant hubcap on a stand
	var gx := x0 + 62.0
	d.cyl(Vector3(gx, 1.6, -4.5), 0.75, 3.2, Color("25303f"), false)
	d.box(Vector3(gx, 0.95, -4.5), Vector3(0.45, 0.6, 0.4), Color("3f6f8f"))
	d.box(Vector3(gx, 1.4, -4.5), Vector3(0.36, 0.3, 0.36), Color("e8c8a8"))
	d.box(Vector3(gx, 1.38, -4.28), Vector3(0.3, 0.22, 0.04), Color("f2efe6"))      # beard
	var hat := d.cyl(Vector3(gx, 1.75, -4.5), 0.22, 0.45, GNOME_RED, false)
	(hat.mesh as CylinderMesh).top_radius = 0.0
	AlienScript.apply(d.label("VZOREK Č. 4\nTRPASLÍK ZAHRADNÍ", Vector3(gx, 3.5, -4.1), 30, 0.003, Part4Build.TEAL, Color("0c1a22")))
	d.box(Vector3(x0 + 74.6, 1.07, -3.4), Vector3(0.1, 0.5, 0.1), Part4Build.DARK)      # on the work table
	d.cyl(Vector3(x0 + 74.6, 1.5, -3.4), 0.32, 0.06, Color("c9d0da"), false, Color.BLACK, 0.0, true).rotation_degrees.x = 80
	AlienScript.apply(d.label("VZOREK Č. 9: TRABANT (ČÁST)", Vector3(x0 + 74.6, 2.05, -3.3), 28, 0.0028, Part4Build.TEAL, Color("0c1a22")))
	_screen(d, x0 + 20.0, 6.0, "ROZBOR: KRÁVA\nDOJIVOST VYSOKÁ", 3.0, 1.8, Part4Build.MAGENTA)
	_screen(d, x0 + 44.0, 6.0, "ZEMĚ – OBEC\nCÍL: JZD", 3.0, 1.8)
	for i in 3:
		_vent(k, d, x0 + 18.0 + i * 25.0, -3.0)
	for i in 8:
		life.lamp(lk, Vector3(x0 + 6.0 + i * 9.5, 1.6, -5.55), Part4Build.MAGENTA if i % 2 else Part4Build.TEAL, 1.2 + (i % 4) * 0.7)
	for j in 6:      # papers on the floor in front
		var px := x0 + rng.randf_range(4.0, x1 - x0 - 4.0)
		d.box(Vector3(px, 0.015, rng.randf_range(3.0, 4.2)), Vector3(0.3, 0.012, 0.22), Color("e4e8ee")).rotation.y = rng.randf_range(0, PI)
	Life.finish(d)

static func _hall(k: Part2Kit, life: ShipDetails, lk: Part2Kit, rng: RandomNumberGenerator) -> void:
	var x0 := Part4Build.HALL_X0
	var x1 := Part4Build.HALL_X1
	var d := Life.chunk(k, "ShipHallDetails")
	_conduits(d, x0, x1, 16.0)
	# hay heaps and bales on the floor in front of the racks, the trough with the confiscated hay
	for i in 5:
		var hx := x0 + 9.0 + i * 19.0
		var heap := d.cyl(Vector3(hx, 0.25, 3.6), 1.1, 0.5, HAY, false)
		heap.scale.z = 0.6
		if absf(hx + 2.2 - (Part4Build.COW_PANEL_X + 8.0)) > 3.0:      # not into the test bubble
			D.bale(d, Vector3(hx + 2.2, 0.0, -2.2), 0.55)
	d.box(Vector3(x0 + 14.0, 0.45, -2.6), Vector3(6.0, 0.6, 0.9), Color("6a5a44"))
	d.box(Vector3(x0 + 14.0, 0.78, -2.6), Vector3(5.6, 0.08, 0.7), HAY)
	AlienScript.apply(d.label("SENO Z JZD (ZABAVENO)", Vector3(x0 + 14.0, 0.5, -2.13), 32, 0.003, Color("f4efe0"), Color("1a1220")))
	# the milk tank fed by pipes from the racks
	var tx := x0 + 48.0
	d.cyl(Vector3(tx, 1.6, -2.4), 0.85, 3.2, Color("c9d0da"), false, Color.BLACK, 0.0, true)
	AlienScript.apply(d.label("MLÉKO – ZÁSOBA", Vector3(tx, 1.9, -1.53), 32, 0.003, Color("2a3a5a"), Color("c9d0da")))
	for j in 3:
		d.cyl(Vector3(tx, 3.4 + j * 3.6, -3.9), 0.07, 1.4, PIPE, false)
		d.cyl(Vector3(tx + 6.0, 3.0 + j * 3.6, -4.0), 0.06, 12.0, PIPE)
	for j in 4:
		D.milk_can(d, Vector3(tx + 2.0 + j * 0.45, 0.0, -2.4 + (j % 2) * 0.3))
	# the rack of cow bells the crew collected (the lost ones from the pasture)
	var bx := x0 + 70.0
	d.box(Vector3(bx, 3.0, -2.2), Vector3(3.0, 0.1, 0.1), PIPE)
	for dx in [-1.4, 1.4]:
		d.box(Vector3(bx + dx, 1.5, -2.2), Vector3(0.1, 3.0, 0.1), PIPE)
	for j in 6:
		var bell := d.cyl(Vector3(bx - 1.1 + j * 0.44, 2.65, -2.2), 0.13, 0.26, Color("c9a24a"), false, Color.BLACK, 0.0, true)
		(bell.mesh as CylinderMesh).top_radius = 0.08
		d.box(Vector3(bx - 1.1 + j * 0.44, 2.88, -2.2), Vector3(0.04, 0.2, 0.04), Color("5a3a24"))
	AlienScript.apply(d.label("NALEZENO NA ZEMI – 6 KS", Vector3(bx, 3.35, -2.1), 30, 0.003, Part4Build.AMBER, Color("1a1220")))
	for i in 10:
		life.lamp(lk, Vector3(x0 + 4.0 + i * 10.0, 0.95 + (i % 3) * 3.6, -3.18), Part4Build.TEAL if i % 3 else Part4Build.AMBER, 0.9 + (i % 4) * 0.6)
	for i in 2:
		_vent(k, d, x0 + 22.0 + i * 40.0, -1.6)
	Life.finish(d)

static func _bridge(k: Part2Kit, life: ShipDetails, lk: Part2Kit) -> void:
	var x0 := Part4Build.BRIDGE_X0
	var d := Life.chunk(k, "ShipBridgeDetails")
	# the commander's things: a framed photo of the JZD, a plant, a mug and a filing cabinet
	var px := x0 + 56.0      # on the window pillar nearest to his desk
	d.box(Vector3(px, 3.6, -5.7), Vector3(0.95, 0.75, 0.06), Color("c8a65a"))
	d.box(Vector3(px, 3.62, -5.65), Vector3(0.82, 0.6, 0.03), Color("a8483a"))
	d.box(Vector3(px, 3.4, -5.63), Vector3(0.82, 0.2, 0.02), Color("6d9a4f"))
	AlienScript.apply(d.label("JZD RUDÝ ŘÍJEN\nCÍL Č. 1", Vector3(px, 3.05, -5.62), 24, 0.0024, Color("f4e0a0"), Color("1a1220")))
	d.box(Vector3(Part4Build.BOSS_X + 3.0, 0.4, -4.6), Vector3(0.6, 0.8, 0.6), Color("8a6a46"))
	for j in 5:
		var leaf := d.box(Vector3(Part4Build.BOSS_X + 3.0, 1.2, -4.6), Vector3(0.12, 1.0, 0.4), Color("4f7a4a"))
		leaf.rotation_degrees = Vector3(0, j * 36.0, 20.0)
	d.cyl(Vector3(Part4Build.BOSS_X - 2.0, 1.6, -0.6), 0.09, 0.18, Color("f2efe6"), false)
	d.box(Vector3(x0 + 4.0, 1.1, -4.8), Vector3(1.2, 2.2, 0.9), PIPE)
	for j in 3:
		d.box(Vector3(x0 + 4.0, 0.5 + j * 0.65, -4.33), Vector3(0.9, 0.04, 0.02), PIPE_DARK)
	# star map screens over the consoles
	_screen(d, x0 + 20.0, 2.5, "MAPA HVĚZD\nTRASA DOMŮ", 3.6, 1.6, Part4Build.MAGENTA, -4.0)      # standing on the consoles
	_screen(d, x0 + 50.0, 2.5, "STAV DOBYTKA\nODPOVÍDÁ EVIDENCI", 3.6, 1.6, Part4Build.TEAL, -4.0)
	Life.finish(d)
	for i in 10:
		life.lamp(lk, Vector3(x0 + 17.5 + (i % 5) * 1.2 + (i / 5) * 30.0, 1.55, -2.7), Part4Build.TEAL if i % 2 else Part4Build.AMBER, 2.4 + (i % 3) * 0.8, Vector3(0.12, 0.08, 0.12))
