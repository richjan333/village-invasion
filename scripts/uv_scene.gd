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
	await get_tree().create_timer(0.8).timeout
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
		Game.say("%s: %s" % [line[0], line[1]], 3.5)
		await _pause(3.45)
	if not _skip:
		Game.say("ZAPISOVATELKA: A za máslo.", 2.0)
		await _pause(2.0)
	if is_instance_valid(hud):
		await hud.card_in("1. část – KONEC", "2. část: Kam zmizely krávy?", "", 0.5, 1.6)
		await hud.card_out(0.6)
	_cam.current = false
	_old_cam.current = true
	player.set_arena(_old_arena)
	player.locked = false
	player.global_position = Vector3(Square.DOOR.x + 5.0, 0.05, Square.DOOR.z - 8.0)
	cam.snap()
	_room.queue_free()
	if is_instance_valid(hud):
		hud.set_objective("Najdi JZD Rudý Říjen a zjisti, co se stalo s krávami")
		Game.say("Kája: Tak tedy za mléko. Směr JZD Rudý Říjen!", 4.0)
	queue_free()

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
	# officials face the hero, behind the long green conference table
	_box(_room, Vector3(7.8, 0.28, 1.7), Vector3(0, 1.0, -0.6), Color("174b3b"))
	for x in [-2.6, 0.0, 2.6]:
		_official(x, -1.65, Color("565d5b") if x != 0 else Color("293d48"))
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
	_build_chandelier()
	_build_dust()
	# pinstripe flags and the obligatory anonymous leader portrait
	for x in [-6.5, 6.5]:
		_box(_room, Vector3(0.12, 2.5, 0.12), Vector3(x, 1.4, -3.9), Color("9b8d6a"))
		_box(_room, Vector3(1.0, 0.65, 0.06), Vector3(x + 0.35, 2.0, -3.85), Color("9b2929"))
	_box(_room, Vector3(1.5, 1.8, 0.12), Vector3(-5.5, 3.3, -4.25), Color("4a4034"))
	_box(_room, Vector3(0.75, 1.05, 0.06), Vector3(-5.5, 3.25, -4.16), Color("b8a882"))

func _official(x: float, z: float, suit: Color) -> void:
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.2
	body.mesh = capsule
	body.material_override = _mat(suit)
	body.position = Vector3(x, 1.8, z)
	_room.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6
	head.mesh = sphere
	head.material_override = _mat(Color("d6ad88"))
	head.position = Vector3(x, 2.6, z)
	_room.add_child(head)
	_box(_room, Vector3(0.12, 0.6, 0.08), Vector3(x, 2.0, z + 0.37), Color("9c3431"))
	if x == 0.0:
		for gx in [-0.18, 0.18]:
			var glass := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.055
			torus.outer_radius = 0.105
			glass.mesh = torus
			glass.position = Vector3(x + gx, 2.66, z + 0.27)
			glass.material_override = _mat(Color("5f5b49"))
			_room.add_child(glass)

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

func _build_chandelier() -> void:
	_chandelier = Node3D.new()
	_chandelier.position = Vector3(-3.7, 5.0, 0.8)
	_room.add_child(_chandelier)
	_box(_chandelier, Vector3(0.06, 0.9, 0.06), Vector3(0, -0.45, 0), Color("2a2822"))
	_box(_chandelier, Vector3(0.9, 0.22, 0.9), Vector3(0, -1.0, 0), Color("d9c68a"))
	_box(_chandelier, Vector3(0.7, 0.05, 0.7), Vector3(0, -1.13, 0), Color("fff0c0")).material_override = _glow(Color("fff0c0"))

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

func _process(delta: float) -> void:
	if _room == null:
		return
	_clock += delta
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
