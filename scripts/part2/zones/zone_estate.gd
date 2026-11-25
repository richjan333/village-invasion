class_name ZoneEstate
extends RefCounted
# Last inhabited neighbourhood. Four compact, separately merged courtyard sets.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const Target = preload("res://scripts/part2/zones/estate_target.gd")
const WARM := Color("e5af68")
const CONCRETE := Color("8d8c84")
const STEEL := Color("56616f")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	preload("res://scripts/part2/zones/route_details.gd").estate(k)
	preload("res://scripts/part2/zones/estate_backdrop.gd").build(k, x0, x1)
	k.ground(x0, x1, Color("727477"), -40, 12)
	preload("res://scripts/part2/zones/route_foreground.gd").estate(k, x0, x1)
	var life := Life.new()
	life.name = "EstateLife"
	# Cover registration is deferred until the entire zone has been built.
	k.root.add_child(life)
	life.remarks = [
		{"x": 1017.0, "text": "Kája: Nejdřív prkna. Jednotlivé rány, pak přebít. [R] Kryt [C]."},
		{"x": 1098.0, "text": "Hubáček: Krávy emigrovaly. Slyšel jsem, že tam dávají víc mléka."},
		{"x": 1101.0, "text": "Kája: A konev? Konev taky emigrovala?"},
		{"x": 1105.0, "text": "Hubáček: Světla šla od továrny. Támhle doprava!"},
		{"x": 1153.0, "text": "Kája: Kočárkárna. Aspoň tady ještě někdo svítí."},
	]
	var blocks: Array = []
	for i in 4:
		var a := x0 + i * 40.0
		var c := Life.chunk(k, "EstateCourtyard%d" % i)
		_surface(c, a, minf(a + 40, x1), i)
		var block_x := a + 19.0
		var model: String = ["panelak_t5", "panelak_t6", "panelak_t7", "panelak_t5"][i]
		_panel(k, block_x, -13.0 if i != 2 else -16.0, model, i)
		blocks.append({"x": block_x, "z": -13.0 if i != 2 else -16.0, "model": model, "i": i})
		# Distant courtyards / service strips create depth without extra blocks.
		for j in 3:
			var bx := a + 5 + j * 12
			c.box(Vector3(bx, 0.04, -8), Vector3(7, 0.08, 5), Color("687564"))
			c.prop("bush_round", Vector3(bx, 0, -10), 0.8, j * 35, false, false)
		if i == 0:
			_training(c, k)
			_laundry(c, a + 29, -6)
			c.label("SÍDLIŠTĚ ZA ÚV", Vector3(1013, 3.2, -3), 64, 0.005, WARM)
		elif i == 1:
			c.prop("hriste", Vector3(1067, 0, -8), 1.0, 0, false, false)
			_laundry(c, 1081, -5)
			Life.bench(c, 1053, -3.8)
			_granny(c, life)
		elif i == 2:
			_parking(c, 1093, 1123)
			_clue(c)
			_balcony(c)
		else:
			_checkpoint(c)
			Life.bench(c, 1135, -4)
			c.prop("trash_bin", Vector3(1159, 0, -4), 1, 0, false, false)
		for cx in [a + 5, a + 17, a + 29]:
			Life.cover(c, life, cx)
		preload("res://scripts/part2/zones/street_lamp.gd").build(c, Vector3(a + 12, 0.05, -4.05))
		c.light(Vector3(a + 12, 5.5, -2.75), WARM, 0.8, 7)
		Life.finish(c)
	preload("res://scripts/part2/zones/estate_fill.gd").build(k)
	_uv_rear(k, x0)
	# signs of life in the windows and on the loggias of the blocks (block 2, floor 1, left window is hidden behind Hubáček's balcony)
	MechLife.estate(k, blocks, [[2, 1, 0]])

static func _surface(k: Part2Kit, a: float, b: float, index: int) -> void:
	var mid := (a + b) * 0.5
	k.box(Vector3(mid, 0.025, -3.25), Vector3(b - a, 0.05, 1.9), Color("a1a097"))
	k.box(Vector3(mid, 0.1, -2.35), Vector3(b - a, 0.2, 0.14), CONCRETE)
	# A pale, unobstructed walking strip remains visible against cool courtyards.
	k.box(Vector3(mid, 0.013, 0), Vector3(b - a, 0.025, 2.0), Color("858583"))
	for j in 10:
		var x := a + 2 + j * 4
		k.box(Vector3(x, 0.056, -3.25), Vector3(0.025, 0.012, 1.7), STEEL)
		if j % 3 == index % 3:
			k.box(Vector3(x, 0.03, 3.4), Vector3(1.3, 0.02, 0.08), Color("b7aa8d"))
	k.prop("manhole", Vector3(a + 9, 0.04, -0.6), 0.7, 0, false, false)

static func _panel(k: Part2Kit, x: float, z: float, model: String, index: int) -> void:
	var c := Life.chunk(k, "EstateBlock%d" % index)
	c.prop(model, Vector3(x, 0, z), 1, 0, false, true)
	# The rebuilt model carries its own recessed glazing, curtains and entrance.
	c.label("%d" % (21+index),Vector3(x+1.12,1.80,z+.20),64,0.0025,WARM)
	Life.finish(c, [], true)

static func _training(k: Part2Kit, parent: Part2Kit) -> void:
	var board := Life.chunk(parent, "EstatePracticeTarget")
	for i in 4:
		board.box(Vector3(1018 + (i - 1.5) * 0.3, 1.35, -0.95), Vector3(0.28, 1.65, 0.15), Color("a48563"))
	board.box(Vector3(1018, 0.48, -1.0), Vector3(0.18, 0.95, 0.22), Color("675448"))
	for radius in [0.43, 0.28, 0.12]:
		var disk := board.cyl(Vector3(1018, 1.55, -0.85 + (0.45 - radius) * 0.08), radius, 0.025,
			Color("d4c8aa") if radius != 0.28 else Color("925e45"), false)
		disk.rotation_degrees.x = 90
	# Geometry was authored in world coordinates; recenter before animating.
	var pivot := Vector3(1018, 0, -0.95)
	for part in board.root.get_children():
		if part is Node3D:
			part.position -= pivot
	board.root.position = pivot
	Life.finish(board, [], true)
	var body := k.solid(Vector3(1018, 1.3, -0.7), Vector3(1.25, 1.9, 1.8))
	body.set_script(Target)
	body.board = board.root
	body.collision_layer = 4

static func _laundry(k: Part2Kit, x: float, z: float) -> void:
	for dx in [-3.0, 3.0]:
		k.cyl(Vector3(x + dx, 1.45, z), 0.055, 2.9, STEEL, false)
		k.box(Vector3(x + dx, 2.8, z), Vector3(0.1, 0.1, 1.6), STEEL)
	for dz in [-0.6, 0.6]:
		Life.beam(k, Vector3(x - 3, 2.75, z + dz), Vector3(x + 3, 2.75, z + dz), 0.025, STEEL)
		# The washing itself flaps in the breeze (RouteLife, part-1 cloth shader); kept out of the chunk's static merge.
		var items := []
		for j in 5:
			items.append([Vector3(x - 2 + j, 2.72, z + dz), Vector2(0.72, 0.95) * (0.8 if j % 2 else 1.0), [3, 1, 0, 10, 8][(j + int(dz > 0) * 2) % 5]])
		RouteLife.washing(k.root.get_parent(), items, "Pradlo_%d" % int(x))

static func _parking(k: Part2Kit, a: float, b: float) -> void:
	k.box(Vector3((a + b) / 2, 0.02, -3.8), Vector3(b - a, 0.04, 4.0), Color("5c656c"))
	for x in [1094, 1104, 1114, 1122]:
		k.box(Vector3(x, 0.05, -3.8), Vector3(0.09, 0.02, 3.5), Color("b6af99"))
	for car in [[1096.0, "car_pink"], [1110.0, "car_teal"], [1118.0, "car_wartburg"]]:
		k.prop(car[1], Vector3(car[0], 0, -4), 1, 0, false, false)

static func _clue(k: Part2Kit) -> void:
	# Local deformation of the instantiated roof only; source GLB stays untouched.
	var car := k.prop("car_teal", Vector3(1100, 0, -1.65), 1, 0, false, true)
	if car:
		_dent_roof(car)
	# Dark depression with a bright creased rim and a FULL, upright milk can.
	k.cyl(Vector3(1100, 1.31, -1.65), 0.48, 0.035, Color("334b50"), false)
	for i in 8:
		var angle := TAU * i / 8
		var p := Vector3(1100 + cos(angle) * 0.46, 1.36, -1.65 + sin(angle) * 0.46)
		var crease := k.box(p, Vector3(0.27, 0.035, 0.07), Color("90b3aa"))
		crease.rotation.y = -angle
	k.cyl(Vector3(1100, 1.61, -1.65), 0.24, 0.6, Color("bac2be"), false)
	k.cyl(Vector3(1100, 1.95, -1.65), 0.18, 0.14, Color("aeb8b5"), false)
	k.cyl(Vector3(1100, 2.025, -1.65), 0.16, 0.015, Color("fff0cb"), false)
	for dx in [-0.3, 0.3]:
		k.box(Vector3(1100 + dx, 1.87, -1.65), Vector3(0.08, 0.16, 0.07), STEEL)
	k.box(Vector3(1100, 1.62, -1.398), Vector3(0.36, 0.27, 0.025), Color("e4d8b4"))
	k.label("JZD RUDÝ ŘÍJEN\nLHOTA · ČÍS. 41", Vector3(1100, 2.66, -1.5), 48, 0.0038, WARM)

static func _dent_roof(node: Node3D, xf := Transform3D.IDENTITY) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var tx: Transform3D = xf * child.transform
		if child is MeshInstance3D and child.mesh:
			var src: Mesh = child.mesh
			var mesh := ArrayMesh.new()
			for surface in src.get_surface_count():
				var arrays := src.surface_get_arrays(surface)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				for i in vertices.size():
					var p := tx * vertices[i]
					var radius := Vector2(p.x, p.z).length()
					if p.y > 1.2 and radius < 0.6:
						p.y -= 0.22 * (1.0 - radius / 0.6)
						vertices[i] = tx.affine_inverse() * p
				arrays[Mesh.ARRAY_VERTEX] = vertices
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				mesh.surface_set_material(surface, src.surface_get_material(surface))
			child.mesh = mesh
		_dent_roof(child, tx)

static func _balcony(k: Part2Kit) -> void:
	# Attach to block 23's facade (z=-16), rather than floating in the yard.
	k.box(Vector3(1102, 3.1, -14.9), Vector3(3.2, 0.2, 2.1), CONCRETE)
	k.box(Vector3(1102, 3.6, -13.95), Vector3(3.2, 0.9, 0.12), Color("ae7864"))
	k.prop("villager_m3", Vector3(1102, 3.2, -14.5), 1, 0, false, false)
	k.label("HUBÁČEK", Vector3(1102, 5.35, -13.7), 48, 0.004, WARM)

static func _granny(k: Part2Kit, life: Node3D) -> void:
	for dx in [-1.4, 1.4]:
		k.cyl(Vector3(1076 + dx, 1.7, -5), 0.06, 3.4, STEEL, false)
	Life.beam(k, Vector3(1074.6, 3.35, -5), Vector3(1077.4, 3.35, -5), 0.12, STEEL)
	var alien := k.prop("runner", Vector3(1076, 2.7, -4.8), 0.8, 0, false, false)
	if alien:
		alien.rotation.z = PI
		Art.merge_static(alien, [])
		# Keep outside chunk bake so the one-shot can swing the whole figure.
		alien.reparent(life)
	k.prop("villager_old", Vector3(1074, 0, -4.8), 1, 75, false, false)
	var granny: Node3D = null      # the live StageActor replaces the old man, so the fallback below does not sway him
	# the old man stays in the chunk: Life.finish() swaps him for a live StageActor (role "granny") that Part2Cast animates
	var beater := k.box(Vector3(1074.9, 1.5, -4.5), Vector3(1.25, 0.07, 0.12), Color("bb966b"))
	beater.reparent(life)
	life.gag_x = 1074
	life.gag = func():
		var tween := life.create_tween()
		var hit_at := Vector3(1076, 2.7, -4.8)
		Game.say("Děda: Tohle je můj dvorek, vy kobercoví škůdci!", 3.0)
		# four blows: wind-up (he leans back, the stick goes up), whack (he leans in, dust and a dull thud, the alien rattles on the rack), a recoil
		for j in 4:
			tween.tween_property(beater, "rotation:z", 0.95, 0.32).set_trans(Tween.TRANS_SINE)
			if granny:
				tween.parallel().tween_property(granny, "rotation:z", -0.12, 0.32)
			tween.tween_property(beater, "rotation:z", -0.85, 0.11).set_trans(Tween.TRANS_EXPO)
			if granny:
				tween.parallel().tween_property(granny, "rotation:z", 0.16, 0.11)
			tween.tween_callback(func():
				Fx.burst(hit_at + Vector3(0, 0.2, 0.8), Color(0.78, 0.72, 0.6), 14, 3.0, 0.16, 0.7, -0.6)      # a cloud of carpet dust
				Sfx.play_at("hit", hit_at.x, -8, 0.7 + 0.12 * j)
				Game.shake.emit(0.3))
			if alien:
				tween.parallel().tween_property(alien, "rotation:z", PI + (0.35 if j % 2 == 0 else -0.35), 0.07)
				tween.parallel().tween_property(alien, "position:x", 1076 + (0.25 if j % 2 == 0 else -0.25), 0.07)
			tween.tween_interval(0.14)
		# the last blow sends the alien flying over the neighbouring yards, spinning; it lands far away in a puff and a spray of dust
		if alien:
			tween.tween_property(alien, "position", Vector3(1090, 5.2, -7.5), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(alien, "rotation:z", PI + 9.0, 0.75)
			tween.tween_property(alien, "position", Vector3(1098, 0.1, -9.5), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_callback(func():
				Fx.burst(Vector3(1098, 0.3, -9.5), Color(0.6, 0.56, 0.5), 18, 4.0, 0.2, 0.9, -0.5)
				alien.hide())
		if granny:
			tween.tween_property(granny, "rotation:z", 0.0, 0.4)
		tween.parallel().tween_property(beater, "rotation:z", 0.5, 0.4)

static func _checkpoint(k: Part2Kit) -> void:
	k.box(Vector3(1148, 1.6, -5.3), Vector3(6.8, 3.2, 3.6), CONCRETE)
	k.box(Vector3(1148, 3.27, -5.2), Vector3(7.2, 0.2, 4), STEEL)
	k.box(Vector3(1148, 1.3, -3.45), Vector3(1.9, 2.6, 0.12), Color("3d6265"))
	k.box(Vector3(1150.3, 1.85, -3.43), Vector3(1.3, 0.8, 0.06), WARM, WARM, 0.7)
	k.prop("junk_bike", Vector3(1145, 0, -3.4), 1, 0, false, false)
	Life.bench(k, 1152, -2.7)
	k.box(Vector3(1148, 0.03, -1.1), Vector3(6, 0.05, 2.2), Color("a59d83"))
	k.light(Vector3(1150, 2.4, -2.5), WARM, 0.9, 6)

static func encounters() -> Array:
	return [
		{"x": 1040.0, "waves": [[["drone", 2, "R"]], [["runner", 1, "R"]]], "label": "Nad dvorem! Miř výš a střílej jednotlivě."},
		{"x": 1080.0, "waves": [[["drone", 2, "both"], ["runner", 1, "R"]]], "label": "Drony nad parkovištěm!"},
		{"x": 1120.0, "waves": [[["drone", 2, "R"]], [["runner", 1, "R"]]], "label": "Poslední dvůr. Za ním je kočárkárna."},
	]

static func evidence() -> Dictionary:
	return {"id": "d1", "x": 1100.0, "y": 0.0,
		"text": "Plná konev dopadla na střechu shora.",
		"line": "Kája: Plná konev dopadla na střechu shora.",
		"next": "Světla šla od továrny. Pokračuj doprava přes průmyslovou zónu."}

# The back of the Central Committee building closes the start of the part (instead of an abrupt cut to the estate): concrete wall, service door with a lamp,
# windows with curtains, a fire stair, downpipes, a skip and a couple of crates in the service yard.
static func _uv_rear(k: Part2Kit, x0: float) -> void:
	var c := Life.chunk(k, "UvRear")
	var xa := x0 - 22.0
	var xb := x0 + 6.0
	var cx := (xa + xb) / 2.0
	var z := -3.6
	c.box(Vector3(cx, 7.5, z - 3.0), Vector3(xb - xa, 15.0, 6.0), Color("aaa698"), Color.BLACK, 0.0, true)
	c.box(Vector3(cx, 0.45, z + 0.05), Vector3(xb - xa, 0.9, 0.2), Color("7d7b73"))      # plinth
	c.box(Vector3(cx, 15.1, z - 2.6), Vector3(xb - xa + 0.6, 0.35, 6.6), Color("6d6a64"))      # cornice
	for i in 3:
		c.box(Vector3(cx, 4.6 + i * 3.6, z + 0.03), Vector3(xb - xa, 0.1, 0.06), Color("8e8b82"))      # slab joints
	for row in 3:
		for col in 7:
			var wx := xa + 3.0 + col * 3.4
			if row == 0 and absf(wx - (x0 - 4.0)) < 2.4:
				continue
			var wy := 3.2 + row * 3.6
			var lit := (row * 7 + col) % 3 == 0
			# a lit window is a warm glow behind a net curtain, not a white slab (the 0.7 emission blew it out against the camera)
			c.box(Vector3(wx, wy, z + 0.05), Vector3(1.5, 1.7, 0.08), Color("c9a46a") if lit else Color("3d4852"), Color("d9a860") if lit else Color.BLACK, 0.22 if lit else 0.0)
			c.box(Vector3(wx, wy + 0.45, z + 0.09), Vector3(1.4, 0.55, 0.02), Color("e6dccb") if lit else Color("5a6670"))      # the net curtain's upper half
			c.box(Vector3(wx, wy, z + 0.1), Vector3(1.7, 0.08, 0.08), Color("5e5c56"))
			c.box(Vector3(wx, wy - 0.85, z + 0.2), Vector3(1.8, 0.1, 0.3), Color("7d7b73"))      # sill
			c.box(Vector3(wx, wy, z + 0.1), Vector3(0.06, 1.7, 0.08), Color("5e5c56"))
	# the end wall facing the estate (seen at a slant from the lane) was a bare slab: slab joints, a window column per floor, a drainpipe
	var ex := xb + 0.03
	for i in 3:
		c.box(Vector3(ex, 4.6 + i * 3.6, z - 3.0), Vector3(0.06, 0.1, 6.0), Color("8e8b82"))
	for fl in 4:
		for wz in [z - 1.6, z - 4.4]:
			var wy := 2.4 + fl * 3.6
			c.box(Vector3(ex + 0.02, wy, wz), Vector3(0.08, 1.7, 1.3), Color("3d4852") if (fl + int(wz)) % 3 else Color("e8c98a"), Color.BLACK if (fl + int(wz)) % 3 else Color("e8c98a"), 0.0 if (fl + int(wz)) % 3 else 0.7)
			c.box(Vector3(ex + 0.06, wy, wz), Vector3(0.06, 1.7, 0.06), Color("5e5c56"))
			c.box(Vector3(ex + 0.12, wy - 0.85, wz), Vector3(0.3, 0.1, 1.45), Color("7d7b73"))
	c.cyl(Vector3(ex + 0.15, 7.5, z - 0.3), 0.09, 15.0, Color("6a6f73"), false)
	# the service door under a canopy, a lamp, a number plate
	var dx := x0 - 4.0
	c.box(Vector3(dx, 1.35, z + 0.08), Vector3(1.9, 2.4, 0.12), Color("46535a"))
	c.box(Vector3(dx - 0.55, 1.3, z + 0.16), Vector3(0.06, 0.8, 0.06), Color("c8c8c8"))
	c.box(Vector3(dx, 2.75, z + 0.7), Vector3(3.0, 0.14, 1.5), Color("6d6a64"))
	for sx in [-1.4, 1.4]:
		c.box(Vector3(dx + sx, 1.4, z + 0.7), Vector3(0.1, 2.8, 0.1), Color("6d6a64"))
	c.box(Vector3(dx + 2.2, 2.4, z + 0.12), Vector3(0.22, 0.3, 0.2), Color("55585c"), WARM, 1.4)      # lamp
	# a fire stair zig-zagging up the right end
	for lv in 3:
		c.box(Vector3(xb - 2.0, 2.4 + lv * 3.6, z + 0.7), Vector3(2.6, 0.1, 1.2), STEEL)
		c.box(Vector3(xb - 2.0, 2.9 + lv * 3.6, z + 1.28), Vector3(2.6, 0.9, 0.05), STEEL)
	for px in [xa + 6.2, xa + 17.4]:
		c.cyl(Vector3(px, 7.0, z + 0.18), 0.09, 14.0, Color("6a6f73"), false)      # downpipes
	# the service yard: a skip, crates and a stack of pallets against the wall
	c.box(Vector3(x0 - 9.5, 0.7, z + 1.2), Vector3(2.8, 1.2, 1.4), Color("3f6a4f"), Color.BLACK, 0.0, true)
	c.box(Vector3(x0 - 9.5, 1.35, z + 1.2), Vector3(3.0, 0.1, 1.6), Color("2f4f3a"))
	c.box(Vector3(x0 - 7.0, 0.3, z + 1.3), Vector3(0.9, 0.6, 0.9), Color("a47b4a"))
	c.box(Vector3(x0 - 7.0, 0.85, z + 1.3), Vector3(0.7, 0.5, 0.7), Color("b98c58"))
	c.box(Vector3(x0 - 1.5, 0.15, z + 1.3), Vector3(1.4, 0.3, 1.0), Color("9a7648"))
	_uv_rear_extras(c, xa, xb, z, x0)
	Life.finish(c)

# 2026-11-15 (rated 6.5-7 of 10: "a bare facade on the left"): the back of the Committee gets what a real socialist office block collects over the years -
# air-conditioners and cable runs under some windows, bars on the ground floor, flower pots and curtains, wall lamps, a painted slogan band, notice boards, a
# red star, roof gear (aerials, a water tank, a chimney) and rain streaks. All flat or small, no colliders.
static func _uv_rear_extras(c: Part2Kit, xa: float, xb: float, z: float, x0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2611
	for row in 3:
		for col in 7:
			var wx := xa + 3.0 + col * 3.4
			if row == 0 and absf(wx - (x0 - 4.0)) < 2.4:
				continue
			var wy := 3.2 + row * 3.6
			var roll := rng.randi() % 6
			if row == 0:      # bars on the ground floor: a grid in front of the pane
				for b in 4:
					c.box(Vector3(wx - 0.6 + b * 0.4, wy, z + 0.16), Vector3(0.04, 1.7, 0.04), Color("3a3d40"))
				c.box(Vector3(wx, wy + 0.3, z + 0.16), Vector3(1.6, 0.04, 0.04), Color("3a3d40"))
			elif roll == 0:      # an air-conditioner on a bracket under the sill, a cable running up to the window
				c.box(Vector3(wx + 0.3, wy - 1.35, z + 0.3), Vector3(0.9, 0.55, 0.45), Color("d8d4c6"))
				c.box(Vector3(wx + 0.3, wy - 1.35, z + 0.54), Vector3(0.7, 0.3, 0.03), Color("5a5e62"))
				c.box(Vector3(wx + 0.3, wy - 0.85, z + 0.12), Vector3(0.05, 0.7, 0.04), Color("1c1f24"))
			elif roll == 1:      # flower pots on the sill
				for f in 3:
					c.cyl(Vector3(wx - 0.5 + f * 0.5, wy - 0.72, z + 0.3), 0.12, 0.2, Color("b0623a"), false)
					c.box(Vector3(wx - 0.5 + f * 0.5, wy - 0.55, z + 0.3), Vector3(0.22, 0.18, 0.2), Color("4f8a4b") if f != 1 else Color("c8402f"))
			elif roll == 2:      # a curtain, drawn halfway
				c.box(Vector3(wx - 0.5, wy, z + 0.13), Vector3(0.5, 1.6, 0.04), [Color("c8402f"), Color("e0b23a"), Color("d98ab0")][rng.randi() % 3])
			elif roll == 3:      # a wall lamp above the window
				c.box(Vector3(wx, wy + 1.1, z + 0.18), Vector3(0.3, 0.14, 0.2), Color("55585c"))
				c.box(Vector3(wx, wy + 1.0, z + 0.2), Vector3(0.22, 0.06, 0.14), Color("ffd890"), Color("ffd890"), 1.0)
	# a painted slogan band between the first and second floors, with a red star beside it
	c.box(Vector3(xa + 13.0, 5.0, z + 0.04), Vector3(11.0, 0.9, 0.04), Color("8a443c"))
	for a in 5:      # the star: five bars
		var bar := c.box(Vector3(xa + 4.0, 5.0, z + 0.06), Vector3(1.8, 0.16, 0.04), Color("c82c2d"))
		bar.rotation.z = a * PI / 5.0
	# notice boards by the door and the corner
	for nx in [x0 - 7.8, xa + 19.0]:
		c.box(Vector3(nx, 1.9, z + 0.1), Vector3(1.3, 1.0, 0.06), Color("6a4a30"))
		for sheet in 4:
			c.box(Vector3(nx - 0.45 + sheet * 0.3, 1.9 + (sheet % 2) * 0.1, z + 0.14), Vector3(0.24, 0.32, 0.02), Color("f0e8cf") if sheet % 2 else Color("e0b23a"))
	# the roof: aerials, a water tank on legs, a chimney, a satellite dish
	for ax in [xa + 4.0, xa + 11.0, xa + 22.0]:
		c.cyl(Vector3(ax, 17.2, z - 2.5), 0.06, 4.0, Color("6a6f73"), false)
		c.box(Vector3(ax, 18.4, z - 2.5), Vector3(1.4, 0.06, 0.06), Color("6a6f73"))
		c.box(Vector3(ax, 17.6, z - 2.5), Vector3(0.9, 0.06, 0.06), Color("6a6f73"))
	c.cyl(Vector3(xb - 7.0, 17.0, z - 2.5), 1.0, 1.8, Color("7d6a50"), false)
	for lx in [-0.7, 0.7]:
		c.cyl(Vector3(xb - 7.0 + lx, 16.3, z - 2.5), 0.06, 1.0, Color("6a6f73"), false)
	c.box(Vector3(xa + 17.0, 17.4, z - 3.2), Vector3(1.0, 2.6, 1.0), Color("8a6a5a"))
	var dish := c.cyl(Vector3(xb - 12.0, 16.4, z - 1.2), 0.6, 0.1, Color("d8dce0"), false)
	dish.rotation_degrees.x = 70.0
	# rain streaks down from the sills and the cornice
	for i in 14:
		var sx := xa + 1.5 + rng.randf() * (xb - xa - 3.0)
		c.box(Vector3(sx, 7.0 + rng.randf_range(-3.0, 3.0), z + 0.035), Vector3(0.12, rng.randf_range(2.0, 6.0), 0.02), Color("807d72"))
