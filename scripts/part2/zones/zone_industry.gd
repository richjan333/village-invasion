class_name ZoneIndustry
extends RefCounted
# Cutaway halls are ON the route: back wall z=-8, missing front wall, overhead
# trusses and full-depth gantry bridges. Alternating open yards show the sky.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const Welding = preload("res://scripts/part2/zones/industry_life.gd")
const Climb = preload("res://scripts/part2/zones/industry_climb.gd")
const Civil = preload("res://scripts/part2/zones/civil_defense.gd")
const RUST := Color("925e45")
const TEAL := Color("426b70")
const STEEL := Color("394b54")
const YELLOW := Color("c2a158")
# the 2026-11-23 rework: grey-green painted steel instead of the orange frames, sooty brick plinth, corrugated upper wall, steel windows
const PAINTED := Color("5b6466")      # columns, trusses, racks (TileClassify -> painted_steel)
const TRUSS := Color("4c5558")
const SHEET := Color("6d7a74")        # upper wall (corrugated_metal)
const BRICK := Color("7e4638")        # plinth (sooty_brick)
const GLASS := Color("3a4a50")        # window bands (factory_window)
const WARM := Color("e5af68")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	MechLife.hook_sites.clear()
	preload("res://scripts/part2/zones/route_details.gd").industry(k)
	k.ground(x0, x1, Color("4b4e4d"), -40, 12)
	preload("res://scripts/part2/zones/route_foreground.gd").industry(k, x0, x1)
	var life := Life.new()
	life.name = "IndustryLife"
	life.remarks = [
		{"x": 1174.0, "text": "Rozhlas: Prostoj: nula minut. Výroba plní plán."},
		{"x": 1176.0, "text": "Vrátný: Stát! Bez propustky nikdo nejde dál, a tomu světlu jsem ji taky nevydal."},
		{"x": 1214.0, "text": "Elektrikář Kuba: Hej, Kájo! Jestli ti nahoře zhasne, nevolej mě. Já tu nejsem."},
		{"x": 1232.0, "text": "Elektrikář Kuba: Tady! Pod lávkou! Pojistky mi hoří od čtvrtka a oni to zvou výroba."},
		{"x": 1242.0, "text": "Elektrikář Kuba: Za jízdy ho přeskoč! Až zabrzdí, ber ho z boku."},
		{"x": 1272.0, "text": "Vrátný Novotný: Kdo je? Aha, Kája. Tak to je jiné, vás znám, tak projděte. Jenom to nikomu neříkejte."},
		{"x": 1282.0, "text": "Novotný: Všimli jsme si světla. Ale nikdo neměl propustku, tak jsme neřešili."},
		{"x": 1285.0, "text": "Kája: Světlo mělo mít propustku?"},
		{"x": 1289.0, "text": "Novotný: Já je nepustil. Já jen nechal."},
		{"x": 1278.0, "range": 10.0, "text": "Novotný: Bez razítka ani krok! Vetřelci taky ne."},
		{"x": 1283.0, "range": 10.0, "text": "Novotný: Propustku ukaž, pak můžeš utíkat."},
		{"x": 1288.0, "range": 10.0, "text": "Novotný: Kuba říká, že proud mizí. Socialistický proud přece nemizí!"},
		{"x": 1292.0, "range": 10.0, "text": "Novotný: Střelba u haly? Dobře, aspoň se pracuje."},
		{"x": 1293.0, "text": "Elektrikář Kuba: V listopadu po půlnoci dvacetkrát větší odběr. Vedení přes pole k JZD drží dvě stě kilowatt ve tmě."},
		{"x": 1298.0, "text": "Elektrikář Kuba: Ty odběry sedí přesně na časy, kdy zmizely krávy."},
	]
	k.root.add_child(life)
	var welding := Welding.new()
	welding.name = "IndustryWelding"
	k.root.add_child(welding)
	# Three readable indoor silhouettes with distinct lengths and loading doors.
	for hall in [[1172.0, 1204.0], [1230.0, 1266.0], [1302.0, 1324.0]]:
		_hall(k, float(hall[0]), float(hall[1]))
	for yard in [[1204.0, 1230.0], [1266.0, 1302.0], [1324.0, 1348.0]]:
		_yard(k, float(yard[0]), float(yard[1]))
	# Foreground cover never intersects the side-scrolling navigation plane.
	for section in 5:
		var c := Life.chunk(k, "IndustryEquipment%d" % section)
		var a := x0 + section * 36
		for j in 3:
			var x := a + 4 + j * 12
			if x > x1 - 4:
				continue
			var on_climb: bool = x > Climb.X_FROM and x < Climb.X_TO
			if on_climb:
				continue      # the climb has its own decks and covers
			Life.cover(c, life, x, "panels" if j % 2 else "sandbags")
			c.prop("crate", Vector3(x + 3.5, 0, -4.1), 0.75, 12 * j, false, false)
			c.prop("barrel", Vector3(x + 5, 0, -5.1), 0.9, 0, false, false)
			c.box(Vector3(x + 3.5, 0.04, -3.4), Vector3(3.2, 0.08, 2.2), Color("777263"))
			c.prop("junk_wire", Vector3(x + 7, 0, -6), 0.7, 0, false, false)
		Life.finish(c)
	Climb.build(k, life)
	_civil_defense(k)
	_gate(k)
	_meter(k)
	_kuba(k)
	_checkpoint(k)
	_skyline(k)
	MechLife.industry(k)
	for x in [1215.0, 1297.0]:
		var c := Life.chunk(k, "WeldingBay%d" % int(x))
		c.box(Vector3(x, 1.8, -16), Vector3(4.8, 3.6, 2), STEEL)
		c.box(Vector3(x, 1.6, -14.9), Vector3(2.4, 0.12, 0.05), Color("93b5bc"), Color("a3cad6"), 0.8)
		# Solid screen behind the corridor: the welding bay cannot be shot through.
		c.solid(Vector3(x, 1.8, -15), Vector3(4.8, 3.6, 1))
		welding.welds.append(c.light(Vector3(x, 1.7, -13.8), Color("9dcbd5"), 0.5, 4.5))
		Life.finish(c)

static func _hall(k: Part2Kit, a: float, b: float) -> void:
	var c := Life.chunk(k, "IndustryHall%d" % int(a))
	var mid := (a + b) * 0.5
	var length := b - a
	c.box(Vector3(mid, 0.03, 0), Vector3(length, 0.06, 11), Color("5d5f58"))
	c.box(Vector3(mid, 3.7, -8), Vector3(length, 7.4, 0.38), SHEET)
	c.solid(Vector3(mid, 3.7, -8), Vector3(length, 7.4, 0.38))
	c.box(Vector3(mid, 0.9, -7.74), Vector3(length, 1.8, 0.12), BRICK)      # sooty brick plinth
	c.box(Vector3(mid, 1.84, -7.66), Vector3(length, 0.1, 0.2), Color("6f726c"))      # its concrete coping
	# the wall in 3 m bays: a steel post, a few rust-patched sheets, a window band with some panes lit from inside
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a)
	for n in int(length / 3):
		var x := a + 1.5 + n * 3
		c.box(Vector3(x - 1.5, 3.7, -7.75), Vector3(0.16, 7.3, 0.12), PAINTED)
		if rng.randf() < 0.3:
			c.box(Vector3(x + rng.randf_range(-0.6, 0.6), 2.8, -7.79), Vector3(rng.randf_range(0.8, 1.6), rng.randf_range(0.6, 1.4), 0.03), Color("7a4a36"))
		c.box(Vector3(x, 5.0, -7.77), Vector3(2.6, 2.2, 0.05), GLASS)      # the window band
		c.box(Vector3(x, 3.85, -7.7), Vector3(2.7, 0.1, 0.12), Color("6f726c"))      # sill
		for p in 2:
			if rng.randf() < 0.35:
				c.box(Vector3(x - 0.6 + p * 1.2, 5.0 + rng.randf_range(-0.5, 0.5), -7.74), Vector3(0.38, 0.32, 0.02), Color("c9a56a"), WARM, 0.5)
	# a works sign over the middle of the wall
	c.box(Vector3(mid, 6.75, -7.7), Vector3(9.0, 0.75, 0.08), Color("e0d6bf"))
	c.label(["ZÁVOD 1 · OBROBNA", "ZÁVOD 1 · MONTÁŽ", "ZÁVOD 1 · EXPEDICE"][clampi(int((a - 1168.0) / 58.0), 0, 2)], Vector3(mid, 6.75, -7.64), 72, 0.0055, Color("2e3a3e"), Color("e0d6bf"))
	c.box(Vector3(mid, 4.6, -7.62), Vector3(length, 0.14, 0.14), Color("8a5a40"))      # pipe run along the wall
	c.box(Vector3(mid, 7.35, -7.7), Vector3(length, 0.1, 0.22), STEEL)      # drip edge
	# Only the rear roof strip remains, so camera and airborne enemies stay clear.
	# Leave real openings around the two luminous panes: a solid roof under
	# them would hide the skylights from the lower side-view camera.
	for strip in [Vector2(-6.75, 2.3), Vector2(-3.65, 0.7)]:
		c.box(Vector3(mid, 8.0, strip.x), Vector3(length + 0.5, 0.18, strip.y), STEEL)
	for span in [Vector2(a - 0.25, mid - 6.9), Vector2(mid - 3.1, mid + 3.1), Vector2(mid + 6.9, b + 0.25)]:
		c.box(Vector3((span.x + span.y) * 0.5, 8.0, -4.8), Vector3(span.y - span.x, 0.18, 1.6), STEEL)
	for n in int(length / 6) + 1:
		var x := minf(a + n * 6, b)
		for z in [-7.6, 3.5]:
			c.box(Vector3(x, 3.7, z), Vector3(0.24 if z < 0.0 else 0.18, 7.4, 0.3 if z < 0.0 else 0.2), PAINTED)      # the front column is slimmer: it stands between the camera and the fight
		# Hazard bands remain on the rear columns, away from cover silhouettes.
		c.box(Vector3(x, 0.95, -7.43), Vector3(0.42, 1.5, 0.04), STEEL)
		for y in [0.5, 0.95, 1.4]:
			var stripe := c.box(Vector3(x, y, -7.39), Vector3(0.32, 0.16, 0.035), YELLOW)
			stripe.rotation_degrees.z = -28
		# Open structural triangles crossing above the player's head (no collider).
		# one plain roof truss per frame (the old web of thin orange diagonals read as clutter)
		Life.beam(c, Vector3(x, 7.2, -7.6), Vector3(x, 8.4, -2), 0.15, TRUSS)
		Life.beam(c, Vector3(x, 8.4, -2), Vector3(x, 7.2, 3.5), 0.15, TRUSS)
		Life.beam(c, Vector3(x, 7.2, -7.6), Vector3(x, 7.2, 3.5), 0.11, TRUSS)
	for z in [-4.6, 2.9]:
		c.box(Vector3(mid, 0.07, z), Vector3(length, 0.14, 0.12), STEEL)
		c.box(Vector3(mid, 0.15, z), Vector3(length, 0.06, 0.2), Color("9b9d90"))
		for n in int(length / 2):
			c.box(Vector3(a + 1 + n * 2, 0.03, z), Vector3(0.25, 0.06, 0.8), Color("5e554b"))
	if a != 1230.0:      # hall 02 hosts the high deck of the climb instead of a gantry
		_gantry(c, mid + 2)
	_rack(c, a + 5, -6.7)
	_rack(c, b - 4, -6.7)
	_machines(c, a, b)
	c.box(Vector3(mid, 3.35, -7.64), Vector3(8, 0.55, 0.05), STEEL)
	c.box(Vector3(mid - 4, 6.6, -1.5), Vector3(1.2, 0.12, 0.5), YELLOW, WARM, 0.7)
	# Raised skylight panes sit above the remaining rear roof strip.
	for dx in [-5.0, 5.0]:
		c.box(Vector3(mid + dx, 8.04, -4.8), Vector3(3.8, 0.16, 1.6), Color("a6c6c9"), Color("a6c6c9"), 0.45)
		for rib in [-1.6, 0.0, 1.6]:
			c.box(Vector3(mid + dx + rib, 8.15, -4.8), Vector3(0.07, 0.08, 1.7), STEEL)
	Life.finish(c, [], true)
	# Separate transparent cones from the opaque static batch.
	c.down_lamp(Vector3(mid - 5, 7.91, -4.8), Color("a6c6c9"), 1.8, 3.0)
	c.ground_haze(Vector3(mid - 4, 0.09, -0.8), Vector2(3, 5), Color(WARM, 0.15))

# Tripo machines along the rear wall (assets/tripo/story, batch 8): lathe, drill-mill, workbenches, wheelbarrows and a forklift; no colliders, nothing near the lane.
static func _machines(k: Part2Kit, a: float, b: float) -> void:
	var z := -6.55
	match int(a):
		1172:      # 01 · machining
			k.prop("lathe", Vector3(a + 10.0, 0.0, z), 1.0, 0.0, false, false)
			k.prop("milling_machine", Vector3(a + 13.6, 0.0, z), 1.0, 0.0, false, false)
			k.prop("workbench", Vector3(a + 17.2, 0.0, z), 1.0, 0.0, false, false)
			k.prop("wheelbarrow", Vector3(a + 20.4, 0.0, z + 0.4), 1.0, 20.0, false, false)
		1230:      # 02 · assembly
			k.prop("workbench", Vector3(a + 10.0, 0.0, z), 1.0, 0.0, false, false)
			k.prop("lathe", Vector3(a + 14.0, 0.0, z), 1.0, 0.0, false, false)
			k.prop("wheelbarrow", Vector3(a + 18.0, 0.0, z + 0.3), 1.0, -25.0, false, false)
			k.prop("wheelbarrow", Vector3(a + 19.2, 0.0, z + 0.2), 1.0, 160.0, false, false)
		_:         # 03 · dispatch
			k.prop("forklift", Vector3(a + 11.0, 0.0, z + 0.2), 1.0, 0.0, false, false)

static func _gantry(k: Part2Kit, x: float) -> void:
	# Two portal legs straddle the battle lane, linked by a crosswise Z bridge.
	for z in [-4.6, 2.9]:
		k.box(Vector3(x, 3.05, z), Vector3(0.42, 6.1, 0.5), YELLOW)
		k.box(Vector3(x, 0.33, z), Vector3(2.6, 0.4, 0.7), RUST)
		k.solid(Vector3(x, 2.7, z), Vector3(0.5, 5.4, 0.6))
		for dx in [-0.9, 0.9]:
			var wheel := k.cyl(Vector3(x + dx, 0.29, z), 0.22, 0.19, STEEL, false)
			wheel.rotation_degrees.x = 90
		Life.beam(k, Vector3(x - 1, 0.65, z), Vector3(x, 2.4, z), 0.12, RUST)
		Life.beam(k, Vector3(x + 1, 0.65, z), Vector3(x, 2.4, z), 0.12, RUST)
	# I-beam flanges and web, trolley over the corridor at 6–7m.
	k.box(Vector3(x, 6.15, -0.85), Vector3(0.65, 0.75, 8.4), YELLOW)
	for y in [5.78, 6.55]:
		k.box(Vector3(x, y, -0.85), Vector3(0.95, 0.12, 8.6), RUST)
	k.box(Vector3(x, 5.56, -1), Vector3(1.25, 0.36, 1.3), TEAL)
	k.cyl(Vector3(x, 5.2, -1), 0.24, 0.6, STEEL, true)
	# Hook hangs behind the fighting plane; nothing blocks a jumping player.
	if MechLife.enabled():
		MechLife.hook_sites.append(Vector3(x, 5.3, -1.8))      # MechLife builds it as a hook that swings in the breeze
	else:
		Life.beam(k, Vector3(x, 5.3, -1.8), Vector3(x, 4.2, -1.8), 0.045, STEEL)
		k.box(Vector3(x, 4.1, -1.8), Vector3(0.4, 0.28, 0.24), YELLOW)
		Life.beam(k, Vector3(x, 4.0, -1.8), Vector3(x + 0.2, 3.7, -1.8), 0.09, STEEL)
		Life.beam(k, Vector3(x + 0.2, 3.7, -1.8), Vector3(x + 0.35, 3.9, -1.8), 0.09, STEEL)
	k.label("2 t", Vector3(x, 6.2, 3.5), 48, 0.0038, STEEL)

static func _rack(k: Part2Kit, x: float, z: float) -> void:
	for dx in [-1.8, 1.8]:
		k.box(Vector3(x + dx, 1.6, z), Vector3(0.12, 3.2, 0.8), PAINTED)
	for y in [0.15, 1.5, 2.9]:
		k.box(Vector3(x, y, z), Vector3(3.8, 0.12, 1.1), Color("6b6f5e"))
		k.prop("crate_small", Vector3(x - 0.9, y + 0.07, z), 0.65, 0, false, false)
		k.prop("crate_small", Vector3(x + 0.8, y + 0.07, z), 0.8, 0, false, false)

static func _yard(k: Part2Kit, a: float, b: float) -> void:
	var c := Life.chunk(k, "IndustryYard%d" % int(a))
	var mid := (a + b) * 0.5
	c.box(Vector3(mid, 0.025, -5.3), Vector3(b - a, 0.05, 8), Color("565a56"))
	# Loading ramp stays behind z=-4: no step for the ground enemy AI.
	c.box(Vector3(mid - 3, 0.5, -6), Vector3(9, 1, 3.2), Color("7b5f49"))
	c.box(Vector3(mid - 3, 0.65, -4.39), Vector3(9, 0.75, 0.04), STEEL)
	for j in 5:
		c.box(Vector3(mid - 7 + j * 1.8, 0.65, -4.35), Vector3(0.7, 0.55, 0.035), YELLOW).rotation_degrees.z = -30
	for z in [-8.5, -10]:
		c.box(Vector3(mid, 0.05, z), Vector3(b - a, 0.1, 0.12), RUST)
	for j in 8:
		c.box(Vector3(a + j * 3.2, 0.02, -9.2), Vector3(0.3, 0.08, 2.1), STEEL)
	# Cylindrical tanker and pipe rack form the deep industrial silhouette.
	var tank := c.cyl(Vector3(mid, 2.0, -13), 1.45, 8, TEAL, true)
	tank.rotation_degrees.x = 0
	for dx in [-2.5, 2.5]:
		c.box(Vector3(mid + dx, 0.6, -13), Vector3(0.6, 1.2, 2), TEAL)
		c.cyl(Vector3(mid + dx, 2.0, -13), 1.49, 0.12, RUST, true)
	for y in [3.6, 4.3]:
		c.cyl(Vector3(mid, y, -10.8), 0.16, b - a, RUST, true)
	RouteLife.ensure(k.root).plume(Vector3(mid - 4.0, 4.5, -10.8), "steam")      # a leaky valve on the rack
	for dx in [-9, 8]:
		c.box(Vector3(mid + dx, 2.2, -10.8), Vector3(0.18, 4.4, 0.25), TEAL)
	_container(c, mid + 4, -18)
	# Background sheet fencing gives the tank and pipework a contrasting plane.
	for j in 6:
		c.box(Vector3(a + 2 + j * 3, 2.6, -22), Vector3(2.8, 5.2, 0.15), RUST if j % 2 else TEAL)
	c.prop("junk_beam", Vector3(mid - 5, 1.02, -6), 1.1, 0, false, false)
	preload("res://scripts/part2/zones/street_lamp.gd").build(c, Vector3(mid + 6, 0.05, -4.05))
	c.light(Vector3(mid + 6, 5.5, -2.75), WARM, 1, 7)
	Life.finish(c)
	c.ground_haze(Vector3(mid + 6, 0.1, -0.8), Vector2(3.5, 5.8), Color(WARM, 0.16))

static func _container(k: Part2Kit, x: float, z: float) -> void:
	k.box(Vector3(x, 1.3, z), Vector3(7, 2.6, 2.8), TEAL)
	for j in 13:
		k.box(Vector3(x - 3 + j * 0.5, 1.3, z + 1.44), Vector3(0.07, 2.5, 0.08), Color("577b7a"))
	k.box(Vector3(x, 0.14, z + 1.45), Vector3(7, 0.16, 0.12), RUST)

static func _gate(k: Part2Kit) -> void:
	var c := Life.chunk(k, "IndustryGate")
	# Hollow gatehouse: the guard stands inside and is seen through the window. Pale plaster on a brick plinth (was one brown colour).
	var wall := Color("c9bfa5")
	c.box(Vector3(1170, 0.08, -6), Vector3(3.8, 0.16, 3.2), Color("5c564b"))
	c.box(Vector3(1170, 1.6, -7.5), Vector3(3.8, 3.2, 0.2), wall)
	c.box(Vector3(1168.1, 1.6, -6), Vector3(0.2, 3.2, 3.2), wall)
	c.box(Vector3(1171.9, 1.6, -6), Vector3(0.2, 3.2, 3.2), wall)
	c.box(Vector3(1170, 3.3, -6), Vector3(4.5, 0.2, 3.9), Color("4f5552"))      # flat roof with an overhang
	c.box(Vector3(1170, 3.43, -4.1), Vector3(4.5, 0.08, 0.12), Color("6b6f6a"))      # its fascia
	c.box(Vector3(1170, 0.35, -4.42), Vector3(3.9, 0.7, 0.06), BRICK)      # plinth
	for wx in [1168.75, 1171.25]:      # window jambs and lintel in grey
		c.box(Vector3(wx, 1.95, -4.4), Vector3(0.1, 1.5, 0.06), Color("6b6f6a"))
	c.box(Vector3(1170, 2.72, -4.4), Vector3(2.6, 0.1, 0.06), Color("6b6f6a"))
	c.box(Vector3(1170, 3.05, -4.37), Vector3(1.9, 0.32, 0.04), Color("e0d6bf"))
	c.label("VRÁTNICE", Vector3(1170, 3.05, -4.33), 48, 0.0045, Color("2e3a3e"), Color("e0d6bf"))
	c.box(Vector3(1170, 0.6, -4.5), Vector3(3.8, 1.2, 0.2), wall)
	c.box(Vector3(1170, 2.95, -4.5), Vector3(3.8, 0.5, 0.2), wall)
	c.box(Vector3(1168.4, 1.95, -4.5), Vector3(0.6, 1.5, 0.2), wall)
	c.box(Vector3(1171.6, 1.95, -4.5), Vector3(0.6, 1.5, 0.2), wall)
	c.box(Vector3(1170, 1.25, -4.35), Vector3(2.9, 0.08, 0.35), Color("3b5559"))
	c.light(Vector3(1170, 2.8, -5.4), WARM, 1.2, 4.0)
	c.box(Vector3(1174, 1.0, -6), Vector3(0.4, 2, 0.5), PAINTED)
	c.box(Vector3(1177.0, 1.7, -6), Vector3(6, 0.18, 0.2), Color("e8e2d4"))
	for j in 6:      # red and white barrier
		c.box(Vector3(1174.6 + j, 1.7, -5.88), Vector3(0.42, 0.2, 0.03), Color("b8322a"))
	var alien := c.prop("runner", Vector3(1178.5, 0, -5.3), 0.9, -90, false, false)
	if alien:
		Art.merge_static(alien, [])
	# Pure scenery gag has no enemy group and cannot alter encounter completion.
	var life := Life.new()
	life.name = "NoPassGag"
	life.gag_x = 1177
	k.root.add_child(life)
	if alien:
		alien.reparent(life)
		alien.name = "runner_gate"      # Part2Cast swaps it for a live StageActor by this name
		life.gag = func():
			var tw := life.create_tween()
			tw.tween_property(alien, "position:x", 1182.5, 2.8)
			tw.tween_property(alien, "rotation:y", 0.4, 0.4)
			tw.tween_property(alien, "position:y", 0.18, 0.35)
			tw.tween_property(alien, "position:y", 0.0, 0.35)
	c.prop("villager_cap", Vector3(1170.2, 0.16, -5.6), 1, 90, false, false)
	Life.finish(c)

static func _meter(k: Part2Kit) -> void:
	var c := Life.chunk(k, "IndustryEvidenceD2")
	c.prop("trafo", Vector3(1284, 0, -5.6), 0.8, 0, false, true)
	# Control cabinet and Kuba's chart; the existing solid remains in place.
	c.box(Vector3(1284, 1.25, -1.15), Vector3(1.65, 2.5, 0.7), TEAL)
	c.solid(Vector3(1284, 1.25, -1.15), Vector3(1.65, 2.5, 0.7))
	c.box(Vector3(1284, 1.82, -0.76), Vector3(1.1, 0.75, 0.12), STEEL)
	c.cyl(Vector3(1284, 1.82, -0.68), 0.29, 0.035, Color("e0d7b9"), false).rotation_degrees.x = 90
	Life.beam(c, Vector3(1284.12, 2.0, -0.64), Vector3(1284.22, 1.92, -0.64), 0.055, Color("c23b32"))
	Life.beam(c, Vector3(1284, 1.82, -0.62), Vector3(1284.18, 1.96, -0.62), 0.025, Color("283e45"))
	c.box(Vector3(1284, 0.98, -0.75), Vector3(1.15, 0.62, 0.04), Color("e0d7b9"))
	var points := [Vector3(1283.5, 0.85, -0.71), Vector3(1283.75, 0.85, -0.71), Vector3(1283.85, 1.15, -0.71), Vector3(1284.05, 1.15, -0.71), Vector3(1284.15, 0.85, -0.71), Vector3(1284.25, 0.85, -0.71), Vector3(1284.35, 1.15, -0.71), Vector3(1284.5, 1.15, -0.71)]
	for i in points.size() - 1:
		Life.beam(c, points[i], points[i + 1], 0.018, RUST)
	c.box(Vector3(1291, 1.6, -5), Vector3(4, 3.2, 3), Color("7d5a45"))
	c.box(Vector3(1290.7, 1.2, -3.4), Vector3(1.1, 2.4, 0.09), Color("283b41"))
	var door := c.box(Vector3(1291.4, 1.2, -3.05), Vector3(0.9, 2.4, 0.12), TEAL)
	door.rotation.y = -0.7
	c.prop("villager_cap", Vector3(1288, 0, -3), 1, -35, false, false)
	c.label("VRÁTNÝ NOVOTNÝ", Vector3(1288.8, 2.8, -3.0), 48, 0.0035, WARM)
	Life.finish(c)

static func _kuba(k: Part2Kit) -> void:
	var c := Life.chunk(k, "IndustryElectrician")
	# Kuba stands in front of the walkway's supports (z +1.3, between the lane and the camera; the walkway deck and its pillars hid him behind it at z -2) in a warm
	# work-lamp light. His x stays 1238: Part2Cast finds the actor by model and place (estate_life ROLES).
	c.prop("villager_m3", Vector3(1238, 0, 1.3), 1.1, 25, false, false)
	c.prop("crate_small", Vector3(1239.8, 0, 1.1), 0.8, 0, false, false)
	c.prop("junk_wire", Vector3(1240.6, 0, 0.9), 0.7, 0, false, false)
	c.box(Vector3(1236.4, 0.9, 1.0), Vector3(0.12, 1.8, 0.12), STEEL)
	c.box(Vector3(1236.4, 1.85, 1.0), Vector3(0.5, 0.3, 0.3), YELLOW, WARM, 1.2)
	c.light(Vector3(1237.4, 2.4, 2.0), WARM, 2.2, 7.0)
	c.label("ELEKTRIKÁŘ KUBA", Vector3(1238, 2.55, 1.3), 56, 0.004, WARM)
	Life.finish(c)

static func _checkpoint(k: Part2Kit) -> void:
	var c := Life.chunk(k, "IndustryInfirmary")
	c.box(Vector3(1329, 1.6, -5), Vector3(7, 3.2, 3.8), Color("3f6a70"))
	c.box(Vector3(1329, 3.3, -5), Vector3(7.4, 0.22, 4.1), TEAL)
	c.box(Vector3(1328, 1.25, -3.04), Vector3(1.4, 2.5, 0.1), TEAL)
	c.box(Vector3(1331, 1.8, -3.03), Vector3(1.8, 1.05, 0.06), WARM, WARM, 0.6)
	c.box(Vector3(1325.9, 2.4, -2.98), Vector3(0.24, 0.9, 0.06), Color("b7c5a4"))
	c.box(Vector3(1325.9, 2.4, -2.94), Vector3(0.8, 0.24, 0.06), Color("b7c5a4"))
	c.label("ZÁVODNÍ OŠETŘOVNA", Vector3(1329, 3.95, -3), 56, 0.004, WARM)
	Life.bench(c, 1331, -2.5)
	c.box(Vector3(1328, 0.03, -0.8), Vector3(8, 0.06, 2.5), Color("6a6350"))
	c.light(Vector3(1328, 2.8, -2.3), WARM, 1, 6)
	c.label("JZD RUDÝ ŘÍJEN →\n4 km · přes pole", Vector3(1340, 3.1, -2.8), 64, 0.0045, YELLOW)
	c.box(Vector3(1340, 1.5, -3), Vector3(0.12, 3, 0.12), STEEL)
	Life.finish(c)

static func _skyline(k: Part2Kit) -> void:
	for i in 5:
		var c := Life.chunk(k, "IndustryDistant%d" % i)
		var x := 1181.0 + i * 35
		c.box(Vector3(x, 5, -31), Vector3(26, 10, 8), Color("3c6269"))
		c.box(Vector3(x, 10.1, -31), Vector3(27, 0.35, 9), STEEL)
		for dx in [-8, 0, 8]:
			c.box(Vector3(x + dx, 6.3, -26.9), Vector3(4.8, 1.2, 0.08), Color("828a81"))
		c.cyl(Vector3(x + 7, 10.5, -35), 0.8, 21, RUST, false)
		if i != 2 and i != 4:      # three of the five stacks are working
			RouteLife.ensure(k.root).plume(Vector3(x + 7, 21.3, -35), "smoke", 3.0)
		for y in [12, 15, 18]:
			c.cyl(Vector3(x + 7, y, -35), 0.84, 0.6, Color("a07c4c"), false)
		Life.finish(c)

static func encounters() -> Array:
	return [
		{"x": 1194.0, "waves": [[["drone", 2, "R"], ["runner", 1, "R"]]], "label": "Nad jeřábem! Kryt je před tebou."},
		{"x": 1209.0, "waves": [[["rider", 1, "R"]], [["drone", 2, "R"], ["runner", 2, "both"]]], "label": "Kuba: Jezdec! Počkej na nájezd, pak skoč!"},
		{"x": 1242.0, "waves": [[["runner", 3, "both"], ["drone", 1, "R"]], [["heavy", 1, "R"], ["runner", 2, "both"], ["drone", 1, "R"]]], "label": "Na lávce se to hemží! Drž se u zábradlí."},
		{"x": 1268.0, "waves": [[["drone", 2, "both"], ["heavy", 1, "R"], ["runner", 3, "both"]]], "label": "Vyčisti rampu. U trafa něco zůstalo."},
	]

static func evidence() -> Dictionary:
	return {"id": "d2", "x": 1284.0, "y": 0.0,
		"text": "Kubův list odběru: po půlnoci čerpá vedení k JZD dvacetkrát víc proudu než přes den.",
		"line": "Kája: Po půlnoci vede k JZD dvacetkrát víc proudu než přes den.",
		"next": "Sleduj vedení přes pole k JZD Rudý Říjen. 4 km →"}

# Transition from the estate: a last tape-marked barricade held by neighbours with armbands, and a distant fight in the factory backdrop
# (flashes, tracers, smoke at z <= -24, well behind the halls) that has nothing to do with the hero.
static func _civil_defense(k: Part2Kit) -> void:
	var c := Life.chunk(k, "IndustryCivilDefense")
	Civil.barricade(c, 1163.0, -4.0, 12.0)
	Life.finish(c)
	var defenders := [["villager_f3", 1159.6, 1.0], ["villager_m3", 1161.2, 1.0], ["villager_old", 1166.4, 1.0]]
	for i in defenders.size():
		var d: Array = defenders[i]
		var a := StageActor.create(k.root, String(d[0]), Vector3(float(d[1]), 0, -5.8), 0, "civil%d" % i)
		a.face(float(d[2]))
		Civil.armband(a)
		if i == 1:
			a.point(1.0, 0.3, 3.0)
	var fight := Civil.new()
	fight.name = "IndustryFight"
	k.root.add_child(fight)
	for x in [1186.0, 1213.0, 1241.0, 1258.0, 1290.0]:
		fight.add_spot(x, 11.2, -30.0)
		fight.add_spot(x + 9.0, 8.5, -36.0)
	for x in [1198.0, 1250.0, 1301.0]:
		fight.smoke(x, -38.0, 22.0)
