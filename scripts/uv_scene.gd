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
	cam.focus_active = true
	cam.focus_pos = Vector2(Square.DOOR.x, 2.8)
	cam.focus_dist = 19.0
	await get_tree().create_timer(0.8).timeout
	for i in LINES.size():
		if _skip:
			break
		if i == 5: _set_slide(0)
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
	cam.focus_active = false
	player.set_arena(_old_arena)
	player.locked = false
	player.global_position = Vector3(Square.DOOR.x + 5.0, 0.05, Square.DOOR.z - 8.0)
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
	_screen.add_theme_color_override("font_color", Color(0.83, 0.94, 0.72) if index < 3 else Color(1.0, 0.86, 0.48))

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
	_room.position = Vector3(Square.DOOR.x - 5.8, 0, Square.DOOR.z - 3.0)
	add_child(_room)
	_box(_room, Vector3(15, 0.25, 9), Vector3(0, 0.0, 0), Color("675d46"))
	_box(_room, Vector3(15, 5, 0.22), Vector3(0, 2.5, -4.5), Color("a99b75"))
	_box(_room, Vector3(0.22, 5, 9), Vector3(-7.5, 2.5, 0), Color("837b62"))
	_box(_room, Vector3(0.22, 5, 9), Vector3(7.5, 2.5, 0), Color("837b62"))
	_box(_room, Vector3(15, 0.22, 9), Vector3(0, 5, 0), Color("554c3d"))
	# officials face the hero, behind the long green conference table
	_box(_room, Vector3(7.8, 0.28, 1.7), Vector3(0, 1.0, -0.6), Color("174b3b"))
	for x in [-2.6, 0.0, 2.6]:
		_official(x, -1.65, Color("565d5b") if x != 0 else Color("293d48"))
	# projected slide screen, framed like a ministry presentation board
	_box(_room, Vector3(5.1, 2.9, 0.18), Vector3(0, 3.15, -4.25), Color("302d25"))
	_screen = Label3D.new()
	_screen.position = Vector3(0, 3.15, -4.13)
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
	var light := OmniLight3D.new()
	light.position = Vector3(0, 3.4, 1.4)
	light.light_color = Color("ffe8ae")
	light.light_energy = 1.2
	light.omni_range = 12
	_room.add_child(light)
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
