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
var _projector: Node3D
var _typewriter: Node3D
var _phone: Node3D
var _clock_hand: Node3D
var _badge: Node3D
var _gesture_tweens: Array[Tween] = []
var _test_fast := false
var _hidden_world_meshes: Array[Dictionary] = []

signal completed

func play(p: Player, camera: Camera3D, overlay: Hud) -> void:
	player = p
	cam = camera
	hud = overlay
	_skip = false
	_test_fast = OS.get_cmdline_user_args().has("--uvtest")
	_old_position = player.global_position
	_old_arena = player.arena
	player.locked = true
	player.velocity = Vector3.ZERO
	player.set_arena(false)
	_build_room()
	cam.focus_active = true
	var room_center := Vector3(_room.global_position.x, 2.5, _room.global_position.z)
	cam.focus_pos = Vector2(room_center.x, room_center.y)
	cam.focus_dist = 3.4
	_log_room_view(room_center)
	await _camera_to(Vector2(room_center.x, 2.7), 3.4, 0.45)
	if _test_fast:
		_skip = true
		_skip = false
	await _pause(0.8)
	for i in LINES.size():
		if _skip:
			break
		if i == 5:
			_set_slide(0)
			await _camera_to(Vector2(room_center.x, 2.7), 3.4, 0.35)
		elif i == 6:
			_set_slide(1)
		elif i == 7:
			_set_slide(2)
		elif i == 10:
			_set_slide(3)
			await _camera_to(Vector2(room_center.x, 2.7), 3.4, 0.3)
		if i == 4:
			Sfx.play("door", -5.0, 0.7)
		if i == 5 or i == 6 or i == 7:
			Sfx.play("reload", -11.0, 1.4)
		if i == 9:
			Sfx.play("pickup", -3.0, 0.75)
			var handoff := create_tween()
			handoff.tween_property(_badge, "position", Vector3(-5.8, 1.6, 1.3), 0.45)
			await _camera_to(Vector2(room_center.x - 1.0, 2.7), 3.4, 0.35)
			Sfx.play("hit", -2.0, 0.55)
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
	_restore_world_meshes()
	player.set_arena(_old_arena)
	player.locked = false
	player.global_position = Vector3(Square.DOOR.x + 5.0, 0.05, Square.DOOR.z - 8.0)
	completed.emit()
	if is_instance_valid(hud):
		hud.set_objective("Najdi JZD Rudý Říjen a zjisti, co se stalo s krávami")
		Game.say("Kája: Tak tedy za mléko. Směr JZD Rudý Říjen!", 4.0)
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_skip = true

func _pause(seconds: float) -> void:
	if _test_fast:
		await get_tree().process_frame
		return
	var waited := 0.0      # game time, not wall-clock time: the scene must not race when frames are slow (video recording)
	while waited < seconds and not _skip:
		await get_tree().process_frame
		waited += get_process_delta_time()

func _set_slide(index: int) -> void:
	var data: Array = SLIDES[index]
	_screen.text = "%s\n\n%s" % [data[0], data[1]]
	_screen.modulate = Color(0.83, 0.94, 0.72) if index < 3 else Color(1.0, 0.86, 0.48)
	if index == 2:
		Sfx.play("explode", -16.0, 0.65)
		_screen.rotation.z = deg_to_rad(2.0)
		var stuck := create_tween()
		stuck.tween_interval(0.08)
		stuck.tween_property(_screen, "rotation:z", 0.0, 0.05)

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
	# Pull the room from inside the 12 m deep UV building into the square as a cutaway.
	_room.position = Vector3(Square.DOOR.x - 5.8, 0, Square.DOOR.z + 34.0)
	add_child(_room)
	_hide_world_corridor()
	_box(_room, Vector3(15, 0.25, 9), Vector3(0, 0.0, 0), Color("675d46"))
	_box(_room, Vector3(15, 5, 0.22), Vector3(0, 2.5, -4.5), Color("a99b75"))
	_box(_room, Vector3(0.22, 5, 9), Vector3(-7.5, 2.5, 0), Color("837b62"))
	_box(_room, Vector3(0.22, 5, 9), Vector3(7.5, 2.5, 0), Color("837b62"))
	_box(_room, Vector3(15, 0.22, 9), Vector3(0, 5, 0), Color("554c3d"))
	# officials face the hero, behind the long green conference table
	_box(_room, Vector3(7.8, 0.28, 1.7), Vector3(0, 1.0, -0.6), Color("174b3b"))
	_official(-2.6, -1.65, "villager_m3", "secretary")
	_official(0.0, -1.65, "villager_old", "chair")
	_official(2.6, -1.65, "villager_f2", "scribe")
	var hero := Art.model("hero")
	if hero:
		hero.name = "KajaInDoorway"
		hero.position = Vector3(6.25, 0, 1.35)
		hero.rotation.y = 0.0
		hero.scale = Vector3.ONE * 0.92
		hero.visible = true
		_room.add_child(hero)
	# projected slide screen, framed like a ministry presentation board
	_box(_room, Vector3(8.5, 3.2, 0.18), Vector3(0, 3.15, -4.25), Color("302d25"))
	_screen = Label3D.new()
	_screen.position = Vector3(0, 3.15, -4.13)
	_screen.width = 780
	_screen.pixel_size = 0.01
	_screen.font_size = 38
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen.modulate = Color("dce9c7")
	_screen.outline_size = 10
	_screen.outline_modulate = Color(0.04, 0.05, 0.03, 1)
	_room.add_child(_screen)
	_set_slide(0)
	_projector = Node3D.new()
	_projector.position = Vector3(0, 2.0, 1.6)
	_room.add_child(_projector)
	_box(_projector, Vector3(0.55, 0.24, 0.42), Vector3.ZERO, Color("35332e"))
	var beam := MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.12
	beam_mesh.bottom_radius = 2.2
	beam_mesh.height = 6.5
	beam.mesh = beam_mesh
	beam.position = Vector3(0, 0.0, -3.25)
	beam.rotation.x = deg_to_rad(90.0)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.91, 0.63, 0.12)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.material_override = beam_mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_projector.add_child(beam)
	_typewriter = _prop(Vector3(2.6, 1.28, -1.2), Vector3(0.8, 0.28, 0.5), Color("34383a"))
	_phone = _prop(Vector3(0.2, 1.28, -1.2), Vector3(0.34, 0.22, 0.38), Color("252a2e"))
	var clock := _box(_room, Vector3(0.9, 0.9, 0.12), Vector3(6.25, 4.1, -4.22), Color("564934"))
	_clock_hand = Node3D.new()
	_clock_hand.position = clock.position + Vector3(0, 0, 0.1)
	_room.add_child(_clock_hand)
	_box(_clock_hand, Vector3(0.035, 0.35, 0.035), Vector3(0, 0.15, 0), Color("eee0b7"))
	_badge = _box(_room, Vector3(0.65, 0.38, 0.025), Vector3(0, 1.35, -0.45), Color("eee5c5"))
	var card_label := Label3D.new()
	card_label.text = "SPECIÁLNÍ\nVYŠETŘOVATEL KRAV"
	card_label.font_size = 24
	card_label.pixel_size = 0.003
	card_label.modulate = Color("4d2924")
	card_label.position = _badge.position + Vector3(0, 0, 0.025)
	_room.add_child(card_label)
	for prop in [_typewriter, _phone, _clock_hand]:
		var tw := create_tween().set_loops()
		if prop == _typewriter:
			tw.tween_property(prop, "rotation:z", deg_to_rad(-3), 0.12)
			tw.tween_property(prop, "rotation:z", deg_to_rad(3), 0.12)
		elif prop == _phone:
			tw.tween_interval(4.5)
			tw.tween_property(prop, "position:x", prop.position.x + 0.05, 0.12)
			tw.tween_property(prop, "position:x", prop.position.x, 0.12)
		else:
			tw.tween_property(prop, "rotation:y", TAU, 60.0)
		_gesture_tweens.append(tw)
	# pinstripe flags and the obligatory anonymous leader portrait
	for x in [-6.5, 6.5]:
		_box(_room, Vector3(0.12, 2.5, 0.12), Vector3(x, 1.4, -3.9), Color("9b8d6a"))
		_box(_room, Vector3(1.0, 0.65, 0.06), Vector3(x + 0.35, 2.0, -3.85), Color("9b2929"))
	_box(_room, Vector3(1.5, 1.8, 0.12), Vector3(-5.5, 3.3, -4.25), Color("4a4034"))
	_box(_room, Vector3(0.75, 1.05, 0.06), Vector3(-5.5, 3.25, -4.16), Color("b8a882"))

func _official(x: float, z: float, model_name: String, role: String) -> void:
	var model := Art.model(model_name)
	if model == null:
		return
	model.position = Vector3(x, 1.0, z)
	model.rotation.y = PI
	model.scale = Vector3.ONE * 0.9
	_room.add_child(model)
	var gun := model.find_child("GunPivot", true, false)
	if gun != null:
		gun.visible = false
	var loco := Locomotion.new(model, "villager")
	model.set_meta("uv_loco", loco)
	var gesture := create_tween().set_loops()
	if role == "secretary":
		gesture.tween_property(model, "rotation:z", deg_to_rad(-4.0), 0.8)
		gesture.tween_property(model, "rotation:z", deg_to_rad(4.0), 0.8)
	elif role == "scribe":
		gesture.tween_property(model, "position:y", 0.94, 0.18)
		gesture.tween_property(model, "position:y", 1.0, 0.18)
	else:
		gesture.tween_property(model, "rotation:z", deg_to_rad(2.0), 0.6)
		gesture.tween_property(model, "rotation:z", 0.0, 0.6)
	_gesture_tweens.append(gesture)
	if role == "chair":
		_box(_room, Vector3(0.16, 0.12, 0.05), Vector3(x, 2.65, z + 0.37), Color("655d4a"))

func _hide_world_corridor() -> void:
	var room_z := _room.global_position.z
	var camera_z := room_z + 9.0      # where the side camera will stand; the camera is still in the arena view (far behind the door) when the room is built
	var room_x := _room.global_position.x
	for root in get_parent().get_children():
		if root == self or root == _room or not root is Node3D:
			continue
		_hide_corridor_nodes(root as Node3D, room_x, room_z, camera_z)

func _hide_corridor_nodes(node: Node3D, room_x: float, room_z: float, camera_z: float) -> void:
	var node_name := String(node.name).to_lower()
	var target := node is Prop or node is Block or node_name.contains("lamp") or node_name.contains("barricade") or node_name.contains("sandbag")
	if target:
		var pos := node.global_position
		if absf(pos.x - room_x) <= 7.5 and pos.z > room_z - 4.5 and pos.z < camera_z:
			_hide_visuals(node)
	for child in node.get_children():
		if child is Node3D:
			_hide_corridor_nodes(child as Node3D, room_x, room_z, camera_z)

func _hide_visuals(node: Node) -> void:
	if node is VisualInstance3D:
		var visual := node as VisualInstance3D
		_hidden_world_meshes.append({"node": visual, "visible": visual.visible})
		visual.visible = false
	for child in node.get_children():
		_hide_visuals(child)

func _restore_world_meshes() -> void:
	for entry in _hidden_world_meshes:
		var visual: VisualInstance3D = entry.node
		if is_instance_valid(visual):
			visual.visible = entry.visible
	_hidden_world_meshes.clear()

func _prop(at: Vector3, size: Vector3, color: Color) -> Node3D:
	var n := _box(_room, size, at, color)
	return n

func _camera_to(pos: Vector2, dist: float, duration: float) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cam, "focus_pos", pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "focus_dist", dist, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func _log_room_view(center: Vector3) -> void:
	var camera_position := Vector3(center.x, 2.8, cam.focus_dist)
	var to_room := center - camera_position
	var forward := Vector3(0.0, -sin(deg_to_rad(3.0)), -cos(deg_to_rad(3.0)))
	var angle := rad_to_deg(acos(clampf(forward.dot(to_room.normalized()), -1.0, 1.0)))
	print("UV room view: door=", Square.DOOR, " room_center=", center, " camera≈", camera_position, " axis_angle=", snappedf(angle, 0.1), "°")
