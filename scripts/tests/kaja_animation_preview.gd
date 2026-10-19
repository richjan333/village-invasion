extends Node3D
# Deterministic showcase using real Player movement, Locomotion and weapon logic.
var player: Player
var camera: Camera3D
var label: Label
var clock := 0.0
var jumped := false
var flint_reload := false
var carbine_reload := false
var civilian := false
var seen_air := false
var landed := false
var max_height := 0.0
var start_x := 0.0

func _ready() -> void:
	process_physics_priority = -100
	Env.build(self)
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 0.2, 12)
	collision.shape = box
	collision.position.y = -0.1
	floor_body.add_child(collision)
	add_child(floor_body)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 12)
	ground.mesh = plane
	ground.material_override = Art.toon(Color("686568"), Color.BLACK, 0.0, false)
	add_child(ground)
	for x in range(-20, 25):
		var stripe := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.025, 0.002, 6)
		stripe.mesh = mesh
		stripe.position = Vector3(x, 0.002, 0)
		stripe.material_override = Art.toon(Color("8c8885"), Color.BLACK, 0.0, false)
		add_child(stripe)
	player = Player.new()
	player.bot = true
	player.god = true
	player.test_aim_enabled = true
	player.test_aim = Vector2.RIGHT
	player.position.y = 0.03
	add_child(player)
	camera = Camera3D.new()
	camera.fov = 38
	add_child(camera)
	camera.current = true
	var canvas := CanvasLayer.new()
	label = Label.new()
	label.position = Vector2(28, 24)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("fff3dc"))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	canvas.add_child(label)
	add_child(canvas)

func _physics_process(delta: float) -> void:
	if player == null:
		return
	clock += delta
	player.inp.move = 0.0
	player.inp.jump_pressed = false
	player.inp.jump_held = false
	if clock < 1.0:
		label.text = "Kája • klidový postoj"
	elif clock < 3.2:
		label.text = "Chůze / běh • současná herní animace"
		player.inp.move = 1.0
	elif clock < 4.2:
		label.text = "Otočka • současné přepnutí směru"
		player.test_aim = Vector2.LEFT
		player.inp.move = -1.0
	elif clock < 5.6:
		label.text = "Skok • odraz, skrčení nohou a dopad"
		player.inp.move = -0.35
		if not jumped:
			player.inp.jump_pressed = true
			player.inp.jump_held = true
			jumped = true
	elif clock < 7.4:
		label.text = "Přebíjení flinty • současná základní animace"
		player.test_aim = Vector2.RIGHT
		if not flint_reload:
			player.ammo = 0
			player._start_reload()
			flint_reload = true
	elif clock < 9.6:
		label.text = "Přebíjení karabiny • sklopení + zásobník"
		if not carbine_reload:
			player.equip_weapon("e58")
			player.ammo = 0
			player._start_reload()
			carbine_reload = true
	elif clock < 12.0:
		label.text = "Civilní chůze • volné paže"
		if not civilian:
			player.set_gun(false)
			civilian = true
		player.inp.move = 0.45
	else:
		print("KAJA_ANIMATION_PREVIEW ", "PASS" if seen_air and landed and max_height > 0.3 and player.facing == 1 and not player.reloading else "FAIL", " jump_height=", max_height, " landed=", landed)
		get_tree().quit(0 if seen_air and landed and max_height > 0.3 else 1)
	if jumped and clock < 5.6:
		max_height = maxf(max_height, player.position.y)
		if not player.is_on_floor():
			seen_air = true
		elif seen_air:
			landed = true

func _process(_delta: float) -> void:
	if camera and player:
		camera.position = player.position + Vector3(2.7, 1.7, 4.3)
		camera.look_at(player.position + Vector3(0.15, 0.95, 0))
