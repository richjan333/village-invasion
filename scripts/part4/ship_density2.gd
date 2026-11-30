class_name ShipDensity2
extends Node3D
# Round 11 of the part 3/4 density work: what ShipDensity (the corridors, lab and hall walls) left bare, and things that move.
#   - the landing deck: textured tiles, parapet plates, bollards, floodlight towers, parked fighters and a radar behind the parapet, a cargo robot,
#   - the bridge: tiles, ceiling girders and ducts, plates under and over the window, rows of crew workstations with screens, a turning star-map
#     hologram on a table, hanging monitors, a flag,
#   - the laboratory: instruments on the benches (beakers, flasks, microscopes, racks), a centrifuge, a swinging robot arm,
#   - the cow hall: a conveyor belt with crates, feed tubes from the ceiling, a rail with a carrier crossing the hall,
#   - everywhere: a cleaning robot and a hovering camera drone patrolling the corridors.
# This node drives the moving parts (a dozen of them). Decoration only: nothing in the lane (|z| < 2.7), no colliders.

var _movers: Array[Dictionary] = []      # {"node", "mode", "base", "range", "speed", "phase"}; mode 0 ping-pong along x, 1 wrap along x, 2 bob

static func build(k: Part2Kit) -> void:
	var life := ShipDensity2.new()
	life.name = "ShipDensity2"
	k.root.add_child(life)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1111
	life._deck(k, rng)
	life._bridge(k, rng)
	life._lab(k, rng)
	life._hall(k, rng)
	life._patrols(k)

func _process(delta: float) -> void:
	for m in _movers:
		m.phase = float(m.phase) + delta * float(m.speed)
		var n: Node3D = m.node
		var b: Vector3 = m.base
		match int(m.mode):
			0:
				var t := float(m.phase)
				n.position = Vector3(b.x + float(m.range) * sin(t), b.y, b.z)
				n.rotation.y = 0.0 if cos(t) >= 0.0 else PI
			1:
				n.position = Vector3(b.x + fposmod(float(m.phase), float(m.range)), b.y, b.z)
			2:
				n.position = Vector3(b.x + 1.2 * sin(float(m.phase) * 0.7), b.y + 0.35 * sin(float(m.phase) * 1.3), b.z)

func _mover(node: Node3D, mode: int, range_m: float, speed: float, phase := 0.0) -> void:
	_movers.append({"node": node, "mode": mode, "base": node.position, "range": range_m, "speed": speed, "phase": phase})

func _parent(title: String, k: Part2Kit) -> Node3D:
	var n := Node3D.new()
	n.name = title
	add_child(n)
	return n

# ------------------------------------------------------------ deck
func _deck(k: Part2Kit, rng: RandomNumberGenerator) -> void:
	var p := _parent("DeckDense", k)
	var x0 := Part4Build.X0
	var x1 := Part4Build.DECK_X1
	ShipDensity._floor_tiles(p, x0, x1, Color(0.82, 0.88, 1.0), rng)
	# plates on the parapet face (z -8.75), bollards and floodlight towers
	var quad := QuadMesh.new()
	quad.size = Vector2(2.7, 1.9)
	var plates := ShipDensity.Batch.new(quad, ShipDensity._plate_mat(0))
	var vents := ShipDensity.Batch.new(quad, ShipDensity._plate_mat(1))
	var haz := ShipDensity.Batch.new(quad, ShipDensity._plate_mat(3))
	var x := x0 + 1.4
	while x < x1 + 4.0:
		var roll := rng.randf()
		var b := plates if roll < 0.6 else (vents if roll < 0.85 else haz)
		b.add(Transform3D(Basis.from_scale(Vector3(1.0, 1.15, 1.0)), Vector3(x, 1.1, -8.74)), Color(0.85, 0.9, 1.0).lightened(rng.randf_range(-0.1, 0.08)))
		x += 2.8
	plates.flush(p, "ParapetPlates")
	vents.flush(p, "ParapetVents")
	haz.flush(p, "ParapetHazard")
	var steel := ShipDensity._solid(Color(0.4, 0.43, 0.5))
	var towers := ShipDensity.Batch.new(BoxMesh.new(), steel)
	var lamps := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(1.0, 0.95, 0.8), 3.0))
	var bollards := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.95, 0.75, 0.2)))
	for tx: float in [x0 + 10.0, x0 + 32.0, x0 + 52.0]:
		towers.add(Transform3D(Basis.from_scale(Vector3(0.35, 12.0, 0.35)), Vector3(tx, 6.0, -11.0)), Color.WHITE)
		towers.add(Transform3D(Basis.from_scale(Vector3(3.2, 0.2, 0.2)), Vector3(tx, 12.2, -11.0)), Color.WHITE)
		for i in 4:
			lamps.add(Transform3D(Basis.from_scale(Vector3(0.6, 0.35, 0.3)), Vector3(tx - 1.2 + i * 0.8, 12.0, -10.8)), Color.WHITE)
	var bx: float = x0 + 3.0
	while bx < x1:
		bollards.add(Transform3D(Basis.from_scale(Vector3(0.3, 0.55, 0.3)), Vector3(bx, 0.28, 4.4)), Color.WHITE)
		bx += 5.0
	towers.flush(p, "Floodlights")
	lamps.flush(p, "FloodLamps")
	bollards.flush(p, "Bollards")
	# fighters parked behind the parapet in two rows
	for i in 6:
		var f := k.prop("saucer_fighter", Vector3(x0 + 8.0 + i * 11.0, 2.4 + (i % 2) * 0.4, -14.0 - (i % 2) * 7.0), 3.4, i * 37.0, false, false)
		if f == null:
			break
	var dish := P3Spin.make(k.root, Vector3(x0 + 20.0, 15.0, -16.0), 0.9)
	var dk := Part2Kit.new(dish)
	dk.cyl(Vector3(1.0, 0, 0), 2.2, 0.25, Color("c9d0da"), false).rotation_degrees.x = 62
	dk.box(Vector3(0, 0, 0), Vector3(0.3, 3.0, 0.3), Color("5d6878"))
	# a cargo robot rolls along the parapet with a crate on its back
	var robot := Node3D.new()
	robot.position = Vector3(x0 + 6.5, 0.0, -8.1)      # behind the crates, short of the Čmelák's wings (it drove through both, audit 2026-11-30)
	k.root.add_child(robot)
	var rk := Part2Kit.new(robot)
	if rk.prop("cargo_robot", Vector3.ZERO, 1.0, 0.0, false, true) == null:
		rk.box(Vector3(0, 0.45, 0), Vector3(1.8, 0.6, 1.1), Color("c8a65a"))
		rk.box(Vector3(0, 0.95, 0), Vector3(1.2, 0.5, 0.9), Color("5c6778"))
		rk.box(Vector3(0.5, 0.95, 0.46), Vector3(0.7, 0.08, 0.02), Part4Build.TEAL, Part4Build.TEAL, 1.5)
		for wx in [-0.6, 0.6]:
			for wz in [-0.5, 0.5]:
				rk.cyl(Vector3(wx, 0.18, wz), 0.18, 0.12, Color("1c1c1e"), false).rotation_degrees.x = 90
	_mover(robot, 0, 5.5, 0.3, 0.3)

# ------------------------------------------------------------ bridge
func _bridge(k: Part2Kit, rng: RandomNumberGenerator) -> void:
	var p := _parent("BridgeDense", k)
	var x0 := Part4Build.BRIDGE_X0
	var x1 := Part4Build.X1
	ShipDensity._floor_tiles(p, x0, x1, Color(0.9, 0.85, 1.0), rng)
	ShipDensity._ceiling(p, x0, x1, 11.0, rng)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.7, 1.7)
	var a := ShipDensity.Batch.new(quad, ShipDensity._plate_mat(0))
	var b := ShipDensity.Batch.new(quad, ShipDensity._plate_mat(2))
	var c := ShipDensity.Batch.new(quad, ShipDensity._plate_mat(1))
	var x := x0 + 1.6
	while x < x1 - 1.0:
		for row in [[0.9, 1.7], [9.7, 2.3]]:      # the sill under the window and the band above it
			var roll := rng.randf()
			var bt := a if roll < 0.55 else (b if roll < 0.8 else c)
			bt.add(Transform3D(Basis.from_scale(Vector3(1.0, float(row[1]) / 1.7, 1.0)), Vector3(x, float(row[0]), -5.79)), Color(0.95, 0.88, 1.0).lightened(rng.randf_range(-0.1, 0.08)))
		x += 2.8
	a.flush(p, "SillPlates")
	b.flush(p, "SillScreens")
	c.flush(p, "SillVents")
	# crew workstations along the back (not where the console banks stand): desks, tilted screens, stools
	var desks := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.22, 0.24, 0.3)))
	var teal := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color("49fff0"), 2.0))
	var amber := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color("ffb347"), 2.0))
	var mag := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color("e8338f"), 2.0))
	var stools := ShipDensity.Batch.new(CylinderMesh.new(), ShipDensity._solid(Color(0.5, 0.3, 0.4)))
	var dx := x0 + 6.0
	var station := 0
	while dx < x1 - 5.0:
		if absf(dx - (x0 + 20.0)) > 6.0 and absf(dx - (x0 + 50.0)) > 6.0 and absf(dx - (x0 + 35.0)) > 4.0:
			station += 1
			if Art.UV_PROPS.has("terminal") and ResourceLoader.exists(Art.UV_PROPS["terminal"]) and station % 2 == 1:      # every other station is the Tripo terminal
				Part2Kit.new(p).prop("terminal", Vector3(dx, 0.0, -4.7), 1.3, -90.0, false, false)
				dx += 4.2
				continue
			desks.add(Transform3D(Basis.from_scale(Vector3(2.0, 0.8, 0.9)), Vector3(dx, 0.4, -4.9)), Color.WHITE)
			var sc: ShipDensity.Batch = [teal, amber, mag][rng.randi() % 3]
			sc.add(Transform3D(Basis.from_scale(Vector3(0.9, 0.55, 0.05)).rotated(Vector3.RIGHT, -0.35), Vector3(dx - 0.4, 1.15, -5.15)), Color.WHITE)
			sc.add(Transform3D(Basis.from_scale(Vector3(0.55, 0.4, 0.05)).rotated(Vector3.RIGHT, -0.35), Vector3(dx + 0.55, 1.1, -5.15)), Color.WHITE)
			stools.add(Transform3D(Basis.from_scale(Vector3(0.7, 0.55, 0.7)), Vector3(dx + 0.1, 0.28, -3.8)), Color.WHITE)
		dx += 4.2
	desks.flush(p, "Desks")
	teal.flush(p, "ScreensTeal")
	amber.flush(p, "ScreensAmber")
	mag.flush(p, "ScreensMagenta")
	stools.flush(p, "Stools")
	# the star map: a table with a turning cloud of points over it
	var tx := x0 + 35.0
	var table := ShipDensity.Batch.new(CylinderMesh.new(), ShipDensity._solid(Color(0.2, 0.22, 0.3)))
	table.add(Transform3D(Basis.from_scale(Vector3(2.6, 0.9, 2.6)), Vector3(tx, 0.45, -3.4)), Color.WHITE)
	table.add(Transform3D(Basis.from_scale(Vector3(2.2, 0.06, 2.2)), Vector3(tx, 0.93, -3.4)), Color(0.3, 1.0, 0.95))
	table.flush(p, "MapTable")
	var holo := P3Spin.make(k.root, Vector3(tx, 2.3, -3.4), 0.5)
	var hb := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color("49fff0"), 2.6))
	for i in 140:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).limit_length(1.0) * 1.0
		hb.add(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.04, 0.1)), d), Color(1, 1, 1).lerp(Color("e8338f"), 0.3 if rng.randf() < 0.2 else 0.0))
	hb.flush(holo, "Stars")
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.05
	tm.outer_radius = 1.12
	ring.mesh = tm
	ring.material_override = ShipDensity._solid(Color("49fff0"), 2.0)
	holo.add_child(ring)
	# monitors hanging from the ceiling and the flag of the Earth section
	var mon := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.12, 0.14, 0.2)))
	var chains := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.2, 0.22, 0.28)))
	for mx: float in [x0 + 12.0, x0 + 44.0, x0 + 72.0]:
		chains.add(Transform3D(Basis.from_scale(Vector3(0.05, 2.5, 0.05)), Vector3(mx, 9.0, -3.0)), Color.WHITE)
		mon.add(Transform3D(Basis.from_scale(Vector3(2.0, 1.2, 0.2)), Vector3(mx, 7.6, -3.0)), Color.WHITE)
		teal.add(Transform3D(Basis.from_scale(Vector3(1.8, 1.0, 0.04)), Vector3(mx, 7.6, -2.88)), Color.WHITE)
	mon.flush(p, "HangMonitors")
	chains.flush(p, "HangChains")
	teal.flush(p, "HangScreens")
	var fk := Part2Kit.new(p)
	var fx := x0 + 84.0
	fk.box(Vector3(fx, 6.0, -5.7), Vector3(2.4, 0.08, 0.08), Color("c8c8c8"))
	fk.box(Vector3(fx, 5.0, -5.72), Vector3(2.2, 0.8, 0.04), Color("f2f2f2"))
	fk.box(Vector3(fx, 4.2, -5.72), Vector3(2.2, 0.8, 0.04), Color("c8352a"))
	fk.box(Vector3(fx - 0.5, 4.6, -5.7), Vector3(1.1, 1.6, 0.05), Color("2a4a9a"))
	AlienScript.apply(fk.label("ZEMĚ – ÚSEK 3", Vector3(fx, 3.5, -5.6), 40, 0.0036, Color("f4efe0")))

# ------------------------------------------------------------ lab
func _lab(k: Part2Kit, rng: RandomNumberGenerator) -> void:
	var p := _parent("LabDense", k)
	var x0 := Part4Build.LAB_X0
	var glass := ShipDensity.Batch.new(CylinderMesh.new(), ShipDensity._solid(Color(0.6, 0.95, 1.0), 0.8))
	var pink := ShipDensity.Batch.new(CylinderMesh.new(), ShipDensity._solid(Color(0.9, 0.3, 0.7), 0.8))
	var flasks := ShipDensity.Batch.new(SphereMesh.new(), ShipDensity._solid(Color(0.8, 0.95, 0.5), 0.8))
	var gear := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.7, 0.72, 0.78)))
	var racks := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.25, 0.28, 0.34)))
	for tx: float in [x0 + 32.0, x0 + 74.0, x0 + 52.0]:
		var top := 0.82
		if tx == x0 + 52.0:
			racks.add(Transform3D(Basis.from_scale(Vector3(3.0, 0.14, 1.2)), Vector3(tx, 0.75, -3.4)), Color.WHITE)
			racks.add(Transform3D(Basis.from_scale(Vector3(2.6, 0.74, 0.9)), Vector3(tx, 0.37, -3.4)), Color.WHITE)
		for i in 7:      # beakers, flasks and a rack of tubes
			var bx: float = tx - 1.2 + i * 0.4
			match i % 3:
				0: glass.add(Transform3D(Basis.from_scale(Vector3(0.22, 0.34, 0.22)), Vector3(bx, top + 0.17, -3.2 + (i % 2) * 0.3)), Color.WHITE)
				1: flasks.add(Transform3D(Basis.from_scale(Vector3(0.3, 0.3, 0.3)), Vector3(bx, top + 0.18, -3.5)), Color.WHITE)
				_: pink.add(Transform3D(Basis.from_scale(Vector3(0.18, 0.4, 0.18)), Vector3(bx, top + 0.2, -3.3)), Color.WHITE)
		gear.add(Transform3D(Basis.from_scale(Vector3(0.45, 0.5, 0.3)), Vector3(tx + 0.9, top + 0.25, -3.6)), Color.WHITE)      # a microscope: body
		gear.add(Transform3D(Basis.from_scale(Vector3(0.12, 0.3, 0.12)).rotated(Vector3.BACK, 0.4), Vector3(tx + 0.9, top + 0.7, -3.5)), Color.WHITE)
	glass.flush(p, "Beakers")
	pink.flush(p, "PinkTubes")
	flasks.flush(p, "Flasks")
	gear.flush(p, "Instruments")
	racks.flush(p, "ExtraBench")
	# the centrifuge: a plate with tubes that turns
	var cf := P3Spin.make(k.root, Vector3(x0 + 74.0, 1.1, -3.4), 6.0)
	var ck := Part2Kit.new(cf)
	ck.cyl(Vector3(0, 0, 0), 0.5, 0.1, Color("c9d0da"), false)
	for i in 6:
		var a := i * TAU / 6.0
		ck.cyl(Vector3(cos(a) * 0.38, 0.12, sin(a) * 0.38), 0.05, 0.22, Color("e04a8a"), false, Color("e04a8a"), 0.8)
	# a robot arm on the floor: base, upper arm swinging over a crate, forearm swinging against it
	var arm_base := Vector3(x0 + 56.0, 0.0, -4.4)
	var bk := Part2Kit.new(self)
	bk.cyl(arm_base + Vector3(0, 0.4, 0), 0.5, 0.8, Color("3a4252"), false)
	var shoulder := P3Spin.make(k.root, arm_base + Vector3(0, 0.9, 0), 0.9, 0.7, Vector3.BACK)
	var sk := Part2Kit.new(shoulder)
	sk.box(Vector3(0, 0.9, 0), Vector3(0.28, 1.8, 0.28), Color("c8a65a"))
	var elbow := P3Spin.make(shoulder, Vector3(0, 1.8, 0), 1.3, 0.9, Vector3.BACK)
	var ek := Part2Kit.new(elbow)
	ek.box(Vector3(0.7, 0, 0), Vector3(1.4, 0.22, 0.22), Color("c8a65a"))
	ek.box(Vector3(1.5, -0.1, 0), Vector3(0.3, 0.45, 0.3), Part4Build.TEAL, Part4Build.TEAL, 1.2)

# ------------------------------------------------------------ hall
func _hall(k: Part2Kit, rng: RandomNumberGenerator) -> void:
	var p := _parent("HallDense", k)
	var x0 := Part4Build.HALL_X0
	# a conveyor belt behind the lane with crates that ride it
	var belt := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.15, 0.16, 0.2)))
	var rollers := ShipDensity.Batch.new(CylinderMesh.new(), ShipDensity._solid(Color(0.55, 0.58, 0.64)))
	belt.add(Transform3D(Basis.from_scale(Vector3(24.0, 0.28, 1.2)), Vector3(x0 + 33.0, 0.5, -3.3)), Color.WHITE)
	belt.add(Transform3D(Basis.from_scale(Vector3(24.0, 0.5, 0.12)), Vector3(x0 + 33.0, 0.25, -3.9)), Color.WHITE)
	var legs := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.3, 0.33, 0.4)))
	for i in 25:
		rollers.add(Transform3D(Basis.from_scale(Vector3(0.18, 1.1, 0.18)).rotated(Vector3.RIGHT, PI * 0.5), Vector3(x0 + 21.5 + i * 0.96, 0.66, -3.3)), Color.WHITE)
		if i % 6 == 0:
			legs.add(Transform3D(Basis.from_scale(Vector3(0.2, 0.4, 1.2)), Vector3(x0 + 21.5 + i * 0.96, 0.2, -3.3)), Color.WHITE)
	belt.flush(p, "Belt")
	rollers.flush(p, "Rollers")
	legs.flush(p, "BeltLegs")
	for i in 6:
		var crate := Node3D.new()
		crate.position = Vector3(x0 + 21.5, 1.3, -3.3)
		k.root.add_child(crate)
		var cc := Part2Kit.new(crate)
		cc.box(Vector3(0, 0, 0), Vector3(1.0, 0.9, 0.9), Color("5c6778").lightened(0.04 * (i % 3)))
		cc.box(Vector3(0, 0.0, 0.46), Vector3(0.8, 0.08, 0.02), Part4Build.TEAL, Part4Build.TEAL, 1.0)
		_mover(crate, 1, 23.0, 1.0, i * 4.0)
	# feed tubes from the ceiling to the troughs, with collars, and hooks on chains
	var tubes := ShipDensity.Batch.new(CylinderMesh.new(), ShipDensity._solid(Color(0.4, 0.44, 0.5)))
	var collars := ShipDensity.Batch.new(CylinderMesh.new(), ShipDensity._solid(Color("ffb347"), 1.0))
	var hooks := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.25, 0.27, 0.32)))
	var tx := x0 + 8.0
	while tx < Part4Build.HALL_X1 - 4.0:
		tubes.add(Transform3D(Basis.from_scale(Vector3(0.3, 11.0, 0.3)), Vector3(tx, 10.5, -2.0)), Color.WHITE)
		for cy in [3.0, 6.0, 9.0]:
			collars.add(Transform3D(Basis.from_scale(Vector3(0.42, 0.12, 0.42)), Vector3(tx, cy, -2.0)), Color.WHITE)
		hooks.add(Transform3D(Basis.from_scale(Vector3(0.05, 3.0, 0.05)), Vector3(tx + 3.5, 13.5, -1.0)), Color.WHITE)
		hooks.add(Transform3D(Basis.from_scale(Vector3(0.4, 0.1, 0.1)), Vector3(tx + 3.5, 11.9, -1.0)), Color.WHITE)
		tx += rng.randf_range(11.0, 15.0)
	tubes.flush(p, "FeedTubes")
	collars.flush(p, "FeedCollars")
	hooks.flush(p, "Hooks")
	# an overhead rail with a carrier that crosses the hall
	var rail := ShipDensity.Batch.new(BoxMesh.new(), ShipDensity._solid(Color(0.35, 0.38, 0.44)))
	rail.add(Transform3D(Basis.from_scale(Vector3(Part4Build.HALL_X1 - x0 - 6.0, 0.3, 0.4)), Vector3((x0 + Part4Build.HALL_X1) * 0.5, 14.6, -1.0)), Color.WHITE)
	rail.flush(p, "Rail")
	var carrier := Node3D.new()
	carrier.position = Vector3(x0 + 50.0, 14.0, -1.0)
	k.root.add_child(carrier)
	var rk := Part2Kit.new(carrier)
	rk.box(Vector3(0, 0, 0), Vector3(1.2, 0.5, 0.7), Color("c8a65a"))
	rk.box(Vector3(0, -2.0, 0), Vector3(0.06, 3.0, 0.06), Color("3a4252"))
	rk.box(Vector3(0, -3.8, 0), Vector3(1.6, 0.9, 1.0), Color("a89a6a"))      # a bale on the hook
	_mover(carrier, 0, 40.0, 0.06, 1.0)

# ------------------------------------------------------------ patrols
func _patrols(k: Part2Kit) -> void:
	for c in [[Part4Build.DECK_X1 + 6.0, 5140.0, "A", 5.0], [Part4Build.LAB_X1 + 4.0, 5296.0, "B", 4.0], [Part4Build.HALL_X1 + 2.0, Part4Build.BRIDGE_X0 - 2.0, "C", 5.0]]:
		var x0: float = c[0]
		var x1: float = c[1]
		# a cleaning robot: a low disc with a brush and a blinking lamp, behind the lane
		var bot := Node3D.new()
		bot.position = Vector3((x0 + x1) * 0.5, 0.0, -3.1)
		k.root.add_child(bot)
		var bk := Part2Kit.new(bot)
		if bk.prop("cleaning_robot", Vector3.ZERO, 1.6, 0.0, false, false) == null:
			bk.cyl(Vector3(0, 0.22, 0), 0.5, 0.36, Color("7da0b8"), false)
			bk.box(Vector3(0.55, 0.12, 0), Vector3(0.18, 0.06, 0.8), Color("2a2f36"))
			bk.cyl(Vector3(0, 0.46, 0), 0.12, 0.12, Color("ffb347"), false, Color("ffb347"), 2.0)
		_mover(bot, 0, (x1 - x0) * 0.45, float(c[3]) * 0.012)
		# a camera drone hovering under the ceiling
		var drone := Node3D.new()
		drone.position = Vector3((x0 + x1) * 0.5, 8.4, -2.4)
		k.root.add_child(drone)
		var dk := Part2Kit.new(drone)
		if dk.prop("camera_drone", Vector3(0, -0.4, 0), 1.0, 0.0, false, false) == null:
			dk.cyl(Vector3(0, 0, 0), 0.4, 0.28, Color("3a4252"), false)
			dk.box(Vector3(0, -0.2, 0.3), Vector3(0.2, 0.2, 0.3), Color("e83a3a"), Color("e83a3a"), 3.0)
			var rotor := P3Spin.make(drone, Vector3(0, 0.25, 0), 14.0)
			Part2Kit.new(rotor).box(Vector3(0, 0, 0), Vector3(1.0, 0.03, 0.1), Color("1c1c1e"))
		_mover(drone, 2, 0.0, 1.0, x0 * 0.1)
