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
		c.prop("lamp", Vector3(a + 12, 0, -3.4), 1, 0, false, false)
		c.light(Vector3(a + 12, 3.7, -2), WARM, 0.8, 7)
		Life.finish(c)
	preload("res://scripts/part2/zones/estate_fill.gd").build(k)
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
	k.label("ZKUŠEBNÍ TERČ\nJEDNA RÁNA = JEDEN STISK", Vector3(1018, 3.0, -1.0), 52, 0.0036, WARM)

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
	var granny := k.prop("villager_old", Vector3(1074, 0, -4.8), 1, 75, false, false)
	if granny:
		Art.merge_static(granny, [])
	var beater := k.box(Vector3(1074.9, 1.5, -4.5), Vector3(1.25, 0.07, 0.12), Color("bb966b"))
	beater.reparent(life)
	life.gag_x = 1074
	life.gag = func():
		var tween := life.create_tween()
		for j in 3:
			tween.tween_property(beater, "rotation:z", -0.7, 0.25)
			tween.tween_property(beater, "rotation:z", 0.2, 0.18)
			if alien:
				tween.parallel().tween_property(alien, "rotation:z", PI + (0.2 if j % 2 == 0 else -0.2), 0.18)
		if alien:
			tween.tween_property(alien, "position:y", 0.3, 0.65).set_trans(Tween.TRANS_BOUNCE)
			tween.tween_property(alien, "rotation:z", PI * 1.5, 0.3)
	k.label("KLEPAČ KOBERCŮ\nA NEZVANÝCH HOSTŮ", Vector3(1076, 3.95, -5), 48, 0.0035, Color("d3c1a0"))

static func _checkpoint(k: Part2Kit) -> void:
	k.box(Vector3(1148, 1.6, -5.3), Vector3(6.8, 3.2, 3.6), CONCRETE)
	k.box(Vector3(1148, 3.27, -5.2), Vector3(7.2, 0.2, 4), STEEL)
	k.box(Vector3(1148, 1.3, -3.45), Vector3(1.9, 2.6, 0.12), Color("3d6265"))
	k.box(Vector3(1150.3, 1.85, -3.43), Vector3(1.3, 0.8, 0.06), WARM, WARM, 0.7)
	k.label("KOČÁRKÁRNA", Vector3(1148, 2.95, -3.3), 64, 0.004, WARM)
	k.label("KLIDOVÉ MÍSTO", Vector3(1148, 3.85, -3.2), 48, 0.004, Color("b5cfb0"))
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
		"text": "D1 – Konev. Plná, dopadla shora. Střecha promáčknutá odshora.",
		"line": "Kája: Plná… takže ji nikdo nepřevrhl. Někdo ji zvedl. A pustil.",
		"next": "Světla šla od továrny. Pokračuj doprava přes průmyslovou zónu."}
