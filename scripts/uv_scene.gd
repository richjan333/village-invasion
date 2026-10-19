class_name UvScene
extends Node
"""The Central Committee cutaway: a compact in-engine briefing with a projected slide show."""

const LINES := [
	["ROZHLAS", "Plán je splněn na sto deset procent. Opakuji: na sto deset procent."],
	["KÁJA", "Soudruzi, venku jsou vetřelci!"],
	["PŘEDSEDA", "Kájo, nemáme čas. Zítra je plenární schůze."],
	["TAJEMNÍK", "Vetřelci jsou vedeni jako zvýšená návštěvnost."],
	["ZAPISOVATELKA", "Do zápisu: kulturní výměna se zahraničím probíhá plánovaně."],
	["PŘEDSEDA", "Soudruhu, krávy zmizely. Všechny. A my nevíme kam."],
	["TAJEMNÍK", "Podle pětiletého plánu jsou krávy strategická surovina."],
	["ZAPISOVATELKA", "A bez nich nesplníme plán na sto deset procent."],
	["KÁJA", "A to mám jako… já?"],
	["PŘEDSEDA", "Máte flintu a oči. My máme jen razítka."],
	["TAJEMNÍK", "Najdete JZD a zjistíte, co se s kravami stalo."],
	["PŘEDSEDA", "Jděte. Za mléko!"],
]
const SLIDES := [
	["PLÁN VÝROBY MLÉKA", "110 % PLÁNU\n\n      ╲\n       ╲\n        ╲____ 0"],
	["MAPA OKRESU", "JZD RUDÝ ŘÍJEN\n       ● LHOTA"],
	["STAV HOSPODÁŘSTVÍ", "KRÁVY: 0 KS\nHLÁŠENÍ KRAV: 100 %"],
	["STRATEGICKÁ SUROVINA", "Bez krav není mléko.\nBez mléka není máslo.\nBez másla není socialismus."],
]

var player: Player
var cam: Camera3D
var hud: Hud
var _skip := false
var _had_gun := true
var _gun_on_table: Node3D
var _old_position := Vector3.ZERO
var _old_arena := false
var _room: Node3D
var _screen: Label3D
var _cam: Camera3D
var _old_cam: Camera3D
var _room_light: OmniLight3D
var _chandelier: Node3D
var _window_fx: Array[Dictionary] = []
var _window_gain := 1.0
var _window_flash := 0.0
var _swing := 0.0
var _clock := 0.0
var _dust: CPUParticles3D
var _committee: UvCommittee
var _stamp_mark: MeshInstance3D
const ROOM_ORIGIN := Vector3(0.0, -200.0, 0.0)      # the briefing room hangs far below the village: no facade can cover it

func play(p: Player, camera: Camera3D, overlay: Hud) -> void:
	player = p
	cam = camera
	hud = overlay
	_skip = false
	_old_position = player.global_position
	_old_arena = player.arena
	player.locked = true
	player.velocity = Vector3.ZERO
	player.set_arena(false)
	_build_room()
	_old_cam = cam
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.position = _room.position + Vector3(0, 2.8, 18.0)
	_cam.look_at(_room.position + Vector3(0, 2.6, -0.6))
	_cam.current = true
	player.global_position = _room.position + Vector3(-3.4, 0.15, 3.2)
	player.aim_dir = Vector2.RIGHT
	Sfx.play("door")
	_had_gun = player.has_gun
	player.set_gun(false)          # the committee takes the flintlock at the door and lays it on the table, registered
	_gun_on_table = _model("flintlock", Vector3(-3.0, 1.1, 0.1), 0.2, 0.0, 1.2)
	_box(_room, Vector3(0.42, 0.01, 0.28), Vector3(-3.0, 1.075, 0.1), Color("e7e0c8"))
	_stamp_mark = _box(_room, Vector3(0.3, 0.012, 0.08), Vector3(-3.0, 1.09, 0.3), Color("a42626"))      # the ZAREGISTROVÁNO stamp
	_stamp_mark.visible = false      # it appears when the secretary stamps it
	_committee.hero = player
	_committee.rise_all()      # the officials rise to receive the hero; the chairman does not look up
	_committee.speak("kaja")
	await get_tree().create_timer(0.8).timeout
	if not _skip:
		_committee.speak("secretary")
		Game.say("TAJEMNÍK: Zbraň prosím na stůl, soudruhu. Zaregistrujeme ji.", 3.0)
		await _pause(1.4)
		_committee.slam("secretary")      # the stamp comes down
		await _pause(0.45)
		if is_instance_valid(_stamp_mark):
			_stamp_mark.visible = true
		await _pause(0.8)
		_committee.sit_down()
		await _pause(0.5)
	for i in LINES.size():
		if _skip:
			break
		if i == 4:
			get_tree().create_timer(1.8).timeout.connect(_boom)
		if i == 5:
			_set_projection(true)
			_set_slide(0)
		elif i == 6: _set_slide(1)
		elif i == 7: _set_slide(2)
		elif i == 10: _set_slide(3)
		var line: Array = LINES[i]
		_cue(i, String(line[0]))
		Game.say("%s: %s" % [line[0], line[1]], 3.5)
		await _pause(3.45)
	# the hand-over: the flintlock stays registered on the table, the Committee issues its own carbine "Evidence 58" (8 rounds, statistically)
	if not _skip:
		_committee.speak("kaja")
		_committee.chair_looks_down = false
		var carbine := _model("carbine_e58", Vector3(3.0, 1.095, 0.1), -0.25)
		if carbine:
			_committee.push("writer", carbine, -2.2, 3.2)      # the carbine is pushed across the table to the hero
		for line in [["KÁJA", "A dědovu flintu?"], ["TAJEMNÍK", "Ta už je v evidenci. Nemůžeme s ní teď hýbat."], ["PŘEDSEDA", "Dostanete služební. Osm ran."],
				["ZAPISOVATELKA", "Dvě jsou vyhrazené pro kontrolní orgán."], ["KÁJA", "Takže šest?"], ["PŘEDSEDA", "Osm. Statisticky."]]:
			if _skip:
				break
			_committee.speak(_kind_of(String(line[0])))
			Game.say("%s: %s" % [line[0], line[1]], 3.0)
			await _pause(2.9)
		if carbine:
			carbine.queue_free()
	player.set_gun(true)
	player.equip_weapon("e58")
	if not _skip:
		_committee.speak("writer")
		_committee.raise("writer", 1.2, true)      # a raised pen: "and for the butter"
		Game.say("ZAPISOVATELKA: A za máslo.", 2.0)
		await _pause(2.0)
	if is_instance_valid(hud):
		await hud.card_in("1. část – KONEC", "2. část: Tajemství zmizelých krav", "", 0.5, 1.6)
	_cam.current = false
	_old_cam.current = true
	player.set_gun(true)
	player.equip_weapon("e58")      # also when the briefing is skipped
	player.set_arena(_old_arena)
	player.locked = false
	var main := get_parent()
	if main and main.has_method("begin_part2"):      # under the black card: build the road, put the hero at its start
		main.begin_part2()
	else:
		player.global_position = Vector3(Square.DOOR.x + 5.0, 0.05, Square.DOOR.z - 8.0)
		cam.snap()
	_room.queue_free()
	if is_instance_valid(hud):
		await hud.card_out(0.6)
		hud.set_objective("Najdi JZD Rudý Říjen a zjisti, co se stalo s krávami")
		Game.say("Kája: Osm ran, statisticky. Kam se poděly všechny krávy? Půjdu po stopách, směr JZD Rudý Říjen.", 4.5)
		hud.show_hint("Jdi doprava k JZD · po cestě hledej podezřelé stopy – [E] je prohlédne a zapíše do složky", 9.0)
	queue_free()

# the officials' body language for line i (spoken by `who`): the slides pull their eyes over the shoulder, the loudspeaker over their heads
func _cue(i: int, who: String) -> void:
	var kind := _kind_of(who)
	_committee.speak(kind, "screen" if i in [6, 7, 10] else "hero")
	if i >= 5:
		_committee.chair_looks_down = false      # "Soudruhu, krávy zmizely": the chairman looks up for the first time
	if i == 3:
		_committee.raise("secretary", 1.0)      # "zvýšená návštěvnost", explained with a hand
	elif i == 5:
		_committee.raise("chair", 1.4, true, -0.8)
	elif i in [6, 7, 10]:
		_committee.raise("secretary", 1.0, true, -1.0)      # he clicks the projector over / points at the slide
	elif i == 9:
		_committee.slam("chair")      # "razítka"
	elif i == 11:
		_committee.stand_up("chair")      # "Jděte. Za mléko!": the chairman rises and points to the door
		_committee.raise("chair", 2.2, false, -0.5)

func _kind_of(who: String) -> String:
	match who:
		"PŘEDSEDA": return "chair"
		"TAJEMNÍK": return "secretary"
		"ZAPISOVATELKA": return "writer"
		"ROZHLAS": return "radio"
	return "kaja"

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_skip = true

func _pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _skip:
		await get_tree().process_frame

func _set_slide(index: int) -> void:
	var data: Array = SLIDES[index]
	_screen.text = "%s\n\n%s" % [data[0], data[1]]
	_screen.modulate = Color(0.83, 0.94, 0.72) if index < 3 else Color(1.0, 0.86, 0.48)

func _mat(color: Color, rough := 0.86) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.position = at
	mesh.material_override = _mat(color)
	parent.add_child(mesh)
	return mesh

func _build_room() -> void:
	_room = Node3D.new()
	_room.name = "UvBriefingRoom"
	_room.position = ROOM_ORIGIN
	add_child(_room)
	_box(_room, Vector3(15, 0.25, 9), Vector3(0, 0.0, 0), Color("675d46"))
	_box(_room, Vector3(15, 5, 0.22), Vector3(0, 2.5, -4.5), Color("a99b75"))
	_build_windows()
	_box(_room, Vector3(80, 40, 0.2), Vector3(0, 2.5, -9.0), Color("0c0a09"))      # the room is a cutaway: dark void behind it, not the village sky
	_box(_room, Vector3(80, 0.2, 40), Vector3(0, -3.0, 10.0), Color("0c0a09"))
	_box(_room, Vector3(15, 0.22, 9), Vector3(0, 5, 0), Color("554c3d"))
	_committee = UvCommittee.new(self, _room)
	_furnish()
	# projected slide screen, framed like a ministry presentation board
	_box(_room, Vector3(5.1, 2.3, 0.18), Vector3(0, 3.8, -4.25), Color("302d25"))
	_screen = Label3D.new()
	_screen.position = Vector3(0, 3.8, -4.13)
	_screen.width = 430
	_screen.pixel_size = 0.01
	_screen.font_size = 32
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen.modulate = Color("dce9c7")
	_screen.outline_size = 8
	_screen.outline_modulate = Color(0.04, 0.05, 0.03, 1)
	_room.add_child(_screen)
	_set_slide(0)
	_box(_room, Vector3(0.3, 0.45, 0.35), Vector3(0, 1.6, 1.6), Color("35332e"))
	_room_light = OmniLight3D.new()
	_room_light.position = Vector3(0, 3.4, 1.4)
	_room_light.light_color = Color("ffe8ae")
	_room_light.light_energy = 0.7
	_room_light.omni_range = 9.0
	_room.add_child(_room_light)
	_build_dust()
	_decorate_wall()
	_details()
	preload("res://scripts/visual/uv_finish.gd").apply(_room)

# ---- windows: one in each side wall, light falls in slanted and lands on the floor and the table

func _build_windows() -> void:
	for side in [-1.0, 1.0]:
		var wx: float = side * 7.5
		var wall := Color("837b62")
		_box(_room, Vector3(0.22, 5.0, 2.7), Vector3(wx, 2.5, -3.15), wall)      # opening: z -1.8..0.6, y 1.45..3.85
		_box(_room, Vector3(0.22, 5.0, 3.9), Vector3(wx, 2.5, 2.55), wall)
		_box(_room, Vector3(0.22, 1.45, 2.4), Vector3(wx, 0.725, -0.6), wall)
		_box(_room, Vector3(0.22, 1.15, 2.4), Vector3(wx, 4.425, -0.6), wall)
		var win := Node3D.new()
		win.position = Vector3(wx, 0.0, -0.6)
		win.rotation.y = -side * PI * 0.5          # local +Z points into the room
		_room.add_child(win)
		var frame := Color("c0b69d")
		for x in [-1.2, 1.2]:
			_box(win, Vector3(0.12, 2.52, 0.18), Vector3(x, 2.65, 0.0), frame)
		for y in [1.45, 3.85]:
			_box(win, Vector3(2.52, 0.12, 0.18), Vector3(0, y, 0.0), frame)
		_box(win, Vector3(0.08, 2.4, 0.1), Vector3(0, 2.65, 0.02), frame)
		_box(win, Vector3(2.4, 0.08, 0.1), Vector3(0, 2.65, 0.02), frame)
		_box(win, Vector3(2.7, 0.1, 0.45), Vector3(0, 1.43, 0.22), frame)        # sill
		for x in [-1.45, 1.45]:                                                   # curtains
			_box(win, Vector3(0.4, 2.7, 0.1), Vector3(x, 2.65, 0.28), Color("6b2b2b") if side < 0 else Color("56603a"))
		var col := Color("f0ae78") if side < 0 else Color("7f9cc4")
		var pane := _box(win, Vector3(2.28, 2.28, 0.03), Vector3(0, 2.65, -0.06), col)
		var pane_mat := pane.material_override as StandardMaterial3D
		pane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spot := SpotLight3D.new()
		spot.position = Vector3(0, 3.0, 0.2)
		spot.basis = Basis.looking_at(Vector3(0, -0.55, 1).normalized(), Vector3.UP)
		spot.spot_range = 8.0
		spot.spot_angle = 32.0
		spot.light_color = col
		win.add_child(spot)
		var beam := _shaft(win)
		_window_fx.append({"light": spot, "beam": beam, "pane": pane_mat, "color": col, "energy": 2.4 if side < 0 else 0.9})

func _shaft(parent: Node3D) -> StandardMaterial3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1.1, 3.75, 0.1), Vector3(1.1, 3.75, 0.1), Vector3(1.6, 0.15, 5.4), Vector3(-1.6, 0.15, 5.4),
		Vector3(-1.1, 1.55, 0.1), Vector3(1.1, 1.55, 0.1)])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0),
		Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 2, 4, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mat

func _glow(c: Color) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	return m

func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 36
	_dust.lifetime = 7.0
	_dust.preprocess = 7.0
	_dust.position = Vector3(0, 2.4, 1.5)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(6.0, 1.6, 2.5)
	_dust.gravity = Vector3(0.0, -0.03, 0.0)
	_dust.initial_velocity_min = 0.02
	_dust.initial_velocity_max = 0.08
	_dust.direction = Vector3(1, 0.2, 0)
	_dust.spread = 180.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.0
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.92, 0.75, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	_dust.mesh = q
	_room.add_child(_dust)

# the projector is on: the daylight is pulled down so the screen reads
func _set_projection(on: bool) -> void:
	create_tween().tween_property(self, "_window_gain", 0.3 if on else 1.0, 0.7)

# an explosion in the square: a blue flash through both windows, a bang and the chandelier swings
func _boom() -> void:
	if _skip or not is_instance_valid(_room):
		return
	_window_flash = 1.0
	_swing = 1.0
	Sfx.play("explode", -8.0, 0.8)
	_committee.flinch_all()

func _process(delta: float) -> void:
	if _room == null or not is_instance_valid(_room) or _room.is_queued_for_deletion():
		return
	_clock += delta
	if _committee:
		_committee.process(delta)
	_window_flash = move_toward(_window_flash, 0.0, delta * 3.0)
	_swing = move_toward(_swing, 0.0, delta * 0.35)
	var blue := Color("9ecaff")
	for fx in _window_fx:
		var base: Color = fx["color"]
		var c := base.lerp(blue, _window_flash)
		var l := fx["light"] as SpotLight3D
		l.light_color = c
		l.light_energy = float(fx["energy"]) * _window_gain + 3.0 * _window_flash
		(fx["beam"] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, _window_gain * 0.8 + _window_flash * 0.4)
		(fx["pane"] as StandardMaterial3D).albedo_color = c
	if is_instance_valid(_room_light):
		_room_light.light_energy = lerpf(0.15, 0.7, _window_gain) + 0.6 * _window_flash
	if is_instance_valid(_chandelier):
		_chandelier.rotation.z = sin(_clock * 3.0) * deg_to_rad(4.0) * _swing

# ---- furniture and people: the project's own models, grounded on the floor by their bounding box

const FLOOR_Y := 0.125

func _aabb(n: Node3D, inv: Transform3D, out: Array) -> void:
	if n is MeshInstance3D:
		var box := (n as MeshInstance3D).get_aabb()
		var t: Transform3D = inv * (n as MeshInstance3D).global_transform
		for i in 8:
			var p: Vector3 = t * box.get_endpoint(i)
			out[0] = out[0].min(p)
			out[1] = out[1].max(p)
	for c in n.get_children():
		if c is Node3D:
			_aabb(c, inv, out)

# model standing on the floor (or `y` above it); `height` > 0 rescales it to that height
func _model(name: String, at: Vector3, ry := 0.0, height := 0.0, scale_f := 1.0, parent: Node3D = null) -> Node3D:
	var m := Art.model(name, false)
	if m == null:
		return null
	var holder := Node3D.new()
	holder.add_child(m)
	(parent if parent else _room).add_child(holder)
	var out := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_aabb(m, m.global_transform.affine_inverse(), out)
	var size: Vector3 = out[1] - out[0]
	var k := (height / size.y) if height > 0.0 else scale_f
	m.scale = Vector3.ONE * k
	m.position = Vector3(-(out[0].x + out[1].x) * 0.5 * k, -out[0].y * k, -(out[0].z + out[1].z) * 0.5 * k)
	holder.position = at
	holder.rotation.y = ry
	return holder

func _furnish() -> void:
	var wood := Color("5b3d27")
	# the long conference table: a proper body with a green cloth top and a dark front panel
	_box(_room, Vector3(7.8, 0.1, 1.7), Vector3(0, 1.02, -0.6), Color("174b3b"))
	_box(_room, Vector3(7.9, 0.07, 1.8), Vector3(0, 0.96, -0.6), wood)
	_box(_room, Vector3(7.5, 0.84, 0.08), Vector3(0, 0.55, 0.2), wood.darkened(0.2))
	for x in [-3.6, 3.6]:
		_box(_room, Vector3(0.12, 0.84, 1.5), Vector3(x, 0.55, -0.6), wood.darkened(0.2))
	# carpet runner, skirting boards, a dado band on the walls
	_box(_room, Vector3(3.0, 0.02, 7.6), Vector3(0, 0.14, 0.3), Color("7a2a28"))
	_box(_room, Vector3(2.6, 0.022, 7.2), Vector3(0, 0.145, 0.3), Color("9a4a3a"))
	_box(_room, Vector3(14.8, 0.3, 0.05), Vector3(0, 0.3, -4.37), Color("4b3a2a"))
	_box(_room, Vector3(14.8, 1.1, 0.04), Vector3(0, 0.7, -4.38), Color("5f6d5a"))     # green dado
	for side in [-1.0, 1.0]:
		_box(_room, Vector3(0.05, 0.3, 8.8), Vector3(side * 7.36, 0.3, 0), Color("4b3a2a"))
	# officials behind the table, facing the hero
	_official(0.0, "chair")
	_official(-2.6, "secretary")
	_official(2.6, "writer")
	# on the table: a lamp, a CRT, a phone, a teapot with glasses, stamps and papers
	_model("crt", Vector3(-1.4, 1.07, -0.9), 0.3, 0.5)
	_model("phonetable", Vector3(3.3, 1.07, -0.5), 0.0, 0.5)
	_model("radio", Vector3(-3.2, 1.07, -0.5), 0.2, 0.3)
	_box(_room, Vector3(1.6, 0.02, 0.5), Vector3(0.9, 1.08, -0.35), Color("e7e0c8"))
	_box(_room, Vector3(0.18, 0.1, 0.18), Vector3(1.9, 1.12, -0.3), Color("2c2a28"))
	_box(_room, Vector3(0.14, 0.16, 0.14), Vector3(-0.3, 1.14, -0.2), Color("c9c4b0"))
	# room dressing
	_model("bookshelf", Vector3(-6.7, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(-5.5, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(6.0, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(4.8, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("coatrack", Vector3(6.75, FLOOR_Y, -2.4), -PI / 2.0, 1.9)
	_model("plant", Vector3(-6.6, FLOOR_Y, 3.6), 0.0, 1.4)
	_model("floorlamp", Vector3(6.6, FLOOR_Y, 3.4), 0.0, 1.9)
	_model("trash_bin", Vector3(4.6, FLOOR_Y, -3.7), 0.0, 0.6)
	_chandelier = Node3D.new()
	_chandelier.position = Vector3(-3.7, 5.0, 0.8)
	_room.add_child(_chandelier)
	_box(_chandelier, Vector3(0.05, 0.8, 0.05), Vector3(0, -0.4, 0), Color("2a2822"))
	_model("chandelier", Vector3(0, -1.3, 0), 0.0, 0.0, 2.0, _chandelier)

func _sphere(parent: Node3D, r: float, at: Vector3, color: Color, squash := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0 * squash
	mi.mesh = sp
	mi.material_override = _mat(color)
	mi.position = at
	parent.add_child(mi)
	return mi

# a seated official behind the table: suit torso, arms on the cloth, head with hair and glasses, a chair back behind
# a seated official behind the table: suit torso, arms on the cloth, head with hair and glasses, a chair back behind. The pivots are named for the
# animation (UvCommittee): "Body" (hips), "Head" (on the body), "ArmL" / "ArmR" (shoulders, on the root).
func _official(x: float, kind: String) -> void:
	var o := Node3D.new()
	o.name = "Official_" + kind
	o.position = Vector3(x, FLOOR_Y, -1.75)
	_room.add_child(o)
	var suit := {"chair": Color("27333d"), "secretary": Color("5a5f5b"), "writer": Color("6b4a4a")}[kind] as Color
	var skin := Color("d6ad88")
	var hair := {"chair": Color("a7a39a"), "secretary": Color("3a2a22"), "writer": Color("6a3a22")}[kind] as Color
	var bulk := 1.25 if kind == "chair" else 1.0
	var body := Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, 0.75, 0)
	o.add_child(body)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.9, 0)      # the neck: 1.65 above the root
	body.add_child(head)
	var bp := Vector3(0, 0.75, 0)
	var hp := Vector3(0, 1.65, 0)
	_box(o, Vector3(0.62, 1.2, 0.1), Vector3(0, 1.0, -0.45), Color("3a2c22"))                 # chair back
	_box(body, Vector3(0.62 * bulk, 0.78, 0.38), Vector3(0, 1.1, 0) - bp, suit)               # torso
	_box(body, Vector3(0.78 * bulk, 0.18, 0.34), Vector3(0, 1.48, 0) - bp, suit)              # shoulders
	_box(body, Vector3(0.14, 0.22, 0.04), Vector3(0, 1.55, 0.18) - bp, Color("e9e4d4"))       # shirt collar
	if kind == "writer":
		_box(body, Vector3(0.16, 0.3, 0.02), Vector3(0.0, 1.3, 0.2) - bp, Color("e9e4d4"))    # blouse
	else:
		_box(body, Vector3(0.1, 0.55, 0.03), Vector3(0, 1.28, 0.2) - bp, Color("9c3431"))     # tie
	if kind == "chair":
		_box(body, Vector3(0.08, 0.08, 0.03), Vector3(-0.22, 1.35, 0.2) - bp, Color("d9b53a"))      # badge
	for side in [-1.0, 1.0]:
		# the arm pivot sits where the forearm starts, hands on the table; rotation.x < 0 raises the hand
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0.0 else "ArmR"
		arm.position = Vector3(side * 0.42 * bulk, 1.07, 0.03)
		o.add_child(arm)
		_box(arm, Vector3(0.18, 0.2, 0.7), Vector3(0, 0, 0.35), suit)                           # forearm
		_sphere(arm, 0.09, Vector3(0, 0, 0.73), skin)                                          # hand
	_box(body, Vector3(0.16, 0.12, 0.16), hp - bp, skin)                                       # neck
	_sphere(head, 0.27, Vector3(0, 1.92, 0) - hp, skin, 1.12)                                  # head
	_sphere(head, 0.285, Vector3(0, 2.0, -0.04) - hp, hair, 0.8)                               # hair
	for gx in [-0.1, 0.1]:
		var glass := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.045
		torus.outer_radius = 0.075
		glass.mesh = torus
		glass.rotation.x = PI / 2.0
		glass.position = Vector3(gx, 1.94, 0.25) - hp
		glass.material_override = _mat(Color("2b2a24"))
		if kind != "writer":
			head.add_child(glass)
		_sphere(head, 0.03, Vector3(gx, 1.93, 0.26) - hp, Color("1d1b18"))                     # eyes
	if kind == "secretary":
		_box(o, Vector3(0.3, 0.14, 0.34), Vector3(0, 0.2, 0.55), Color("1a1a1a"))              # typewriter is on the table; this is a footrest
	if kind == "writer":
		_sphere(head, 0.13, Vector3(0, 2.2, -0.12) - hp, hair)                                 # bun
	if kind == "secretary":
		_box(o, Vector3(0.5, 0.2, 0.4), Vector3(0.0, 1.17, 0.7), Color("2a2a2c"))              # typewriter body
		_box(o, Vector3(0.44, 0.04, 0.3), Vector3(0.0, 1.3, 0.62), Color("d8d2bd"))            # paper in it
	_committee.register(kind, o)

func _decorate_wall() -> void:
	# two flags on poles flanking the screen, tricolour pennants with the gold star
	for side in [-1.0, 1.0]:
		var fx: float = side * 3.3
		_box(_room, Vector3(0.07, 3.6, 0.07), Vector3(fx, 1.9, -4.0), Color("a8946a"))
		_sphere(_room, 0.09, Vector3(fx, 3.75, -4.0), Color("d9b53a"))
		var cloth := Node3D.new()
		cloth.position = Vector3(fx - side * 0.5, 3.1, -3.98)
		_room.add_child(cloth)
		_box(cloth, Vector3(0.9, 0.9, 0.04), Vector3.ZERO, Color("a42626"))
		_box(cloth, Vector3(0.9, 0.3, 0.045), Vector3(0, -0.3, 0), Color("22408a"))
		_box(cloth, Vector3(0.18, 0.18, 0.05), Vector3(-0.2, 0.2, 0), Color("e6c43a"))
	# the anonymous leader's portrait in a gilded frame (a silhouette, no real person) and a wall clock
	_box(_room, Vector3(1.5, 1.9, 0.1), Vector3(-5.5, 3.2, -4.3), Color("b08a35"))
	_box(_room, Vector3(1.3, 1.7, 0.06), Vector3(-5.5, 3.2, -4.25), Color("3a352c"))
	_sphere(_room, 0.28, Vector3(-5.5, 3.45, -4.2), Color("8d8a80"))
	_box(_room, Vector3(0.9, 0.7, 0.05), Vector3(-5.5, 2.85, -4.2), Color("8d8a80"))
	_box(_room, Vector3(0.18, 0.18, 0.04), Vector3(-5.5, 3.1, -4.15), Color("a42626"))
	var clock := _sphere(_room, 0.38, Vector3(3.9, 4.2, -4.25), Color("e9e4d4"), 0.15)
	clock.rotation.x = PI / 2.0
	_box(_room, Vector3(0.04, 0.28, 0.02), Vector3(3.9, 4.28, -4.1), Color("201e1a"))
	_box(_room, Vector3(0.2, 0.04, 0.02), Vector3(3.98, 4.2, -4.1), Color("201e1a"))
	# a notice board with papers
	_box(_room, Vector3(1.6, 1.0, 0.06), Vector3(5.4, 3.5, -4.3), Color("6b4a2a"))
	for i in 5:
		_box(_room, Vector3(0.28, 0.36, 0.02), Vector3(4.8 + i * 0.3, 3.55 + (i % 2) * 0.12, -4.25), Color("e7e0c8") if i % 2 == 0 else Color("d9cfae"))

func _details() -> void:
	# ceiling beams, radiators under the windows, wall sconces and little things on the table
	for z in [-3.2, -0.4, 2.4]:
		_box(_room, Vector3(14.8, 0.2, 0.3), Vector3(0, 4.88, z), Color("4a3a2c"))
	for side in [-1.0, 1.0]:
		var rad := Node3D.new()
		rad.position = Vector3(side * 7.25, 0.75, -0.6)
		_room.add_child(rad)
		for i in 8:
			_box(rad, Vector3(0.1, 0.55, 0.07), Vector3(0, 0, -0.85 + i * 0.24), Color("d8d4c6"))
		_box(rad, Vector3(0.12, 0.06, 1.95), Vector3(0, 0.3, 0), Color("c4c0b2"))
	for x in [-1.9, 1.9]:
		_box(_room, Vector3(0.22, 0.4, 0.14), Vector3(x, 3.1, -4.3), Color("b9a35a"))
		var g := _box(_room, Vector3(0.18, 0.26, 0.1), Vector3(x, 3.4, -4.28), Color("ffe9a8"))
		g.material_override = _glow(Color("ffe9a8"))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# tea glasses in metal holders, a teapot, a stamp pad and a stack of folders
	for i in 3:
		_box(_room, Vector3(0.1, 0.14, 0.1), Vector3(-0.6 + i * 0.25, 1.14, -0.05), Color("d79a4a"))
		_box(_room, Vector3(0.12, 0.05, 0.12), Vector3(-0.6 + i * 0.25, 1.1, -0.05), Color("9d9a92"))
	_sphere(_room, 0.16, Vector3(-1.2, 1.2, -0.15), Color("c9c4b0"))
	_box(_room, Vector3(0.3, 0.06, 0.22), Vector3(2.35, 1.1, -0.1), Color("7a2a28"))
	_box(_room, Vector3(0.1, 0.12, 0.1), Vector3(2.35, 1.17, -0.1), Color("5a3a22"))
	for i in 4:
		_box(_room, Vector3(0.46, 0.04, 0.34), Vector3(-2.2, 1.09 + i * 0.045, -0.6), Color("b99a5a") if i % 2 == 0 else Color("8a7a5a"))
	# a rug-edge shadow and a worn patch in front of the table
	_box(_room, Vector3(2.2, 0.01, 1.0), Vector3(0, 0.15, 1.1), Color("6a2220"))
