extends Node3D
# Step 1 test level: flat ground, a few platforms, shooting dummies and a HUD.
# Run with `-- --selftest` to execute the headless checks and quit.

var player: Player
var cam: Camera3D
var hud: Label

func _ready() -> void:
	_build_environment()
	_build_level()
	player = Player.new()
	player.position = Vector3(0, 0.05, 0)
	add_child(player)
	cam = Camera3D.new()
	cam.set_script(load("res://scripts/camera_rig.gd"))
	add_child(cam)
	cam.target = player
	cam.snap()
	_build_hud()
	for x in [9.0, 15.0, 22.0]:
		var d := StaticBody3D.new()
		d.set_script(load("res://scripts/dummy.gd"))
		d.position = Vector3(x, 0.0, 0.0)
		add_child(d)
	if "--selftest" in OS.get_cmdline_user_args():
		_selftest.call_deferred()

func _build_environment() -> void:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.20, 0.45)
	sky_mat.sky_horizon_color = Color(0.95, 0.52, 0.30)
	sky_mat.ground_horizon_color = Color(0.55, 0.30, 0.30)
	sky_mat.ground_bottom_color = Color(0.15, 0.10, 0.18)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-18, -60, 0)
	sun.light_color = Color(1.0, 0.65, 0.4)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)

func _build_level() -> void:
	_block(Vector3(0, -0.5, 0), Vector3(80, 1, 6), Color(0.35, 0.28, 0.25))
	_block(Vector3(6, 1.2, 0), Vector3(4, 0.4, 3), Color(0.45, 0.35, 0.30))
	_block(Vector3(12, 2.4, 0), Vector3(4, 0.4, 3), Color(0.45, 0.35, 0.30))
	_block(Vector3(18, 1.2, 0), Vector3(3, 2.4, 3), Color(0.40, 0.32, 0.28))

func _block(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(20, 16)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	layer.add_child(hud)
	player.ammo_changed.connect(func(_c, _m, _r): _refresh_hud())
	player.health_changed.connect(func(_c, _m): _refresh_hud())
	_refresh_hud()

func _refresh_hud() -> void:
	var ammo := "PŘEBÍJÍ…" if player.reloading else "%d/%d" % [player.ammo, Player.MAX_AMMO]
	hud.text = "ZDRAVÍ %d   NÁBOJE %s" % [player.health, ammo]

# --- headless checks -------------------------------------------------------

func _wait_physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _selftest() -> void:
	var fails: Array[String] = []
	await _wait_physics(30)
	if not player.is_on_floor():
		fails.append("player not on floor after spawn")

	var x0 := player.global_position.x
	Input.action_press("move_right")
	await _wait_physics(60)
	Input.action_release("move_right")
	if player.global_position.x - x0 < 3.0:
		fails.append("player did not move right (dx=%f)" % (player.global_position.x - x0))
	if absf(player.global_position.z) > 0.001:
		fails.append("player drifted off Z plane")

	await _wait_physics(30)
	var y0 := player.global_position.y
	Input.action_press("jump")
	await _wait_physics(15)
	var peak := player.global_position.y
	Input.action_release("jump")
	if peak - y0 < 0.5:
		fails.append("jump too low (%f)" % (peak - y0))
	await _wait_physics(90)
	if not player.is_on_floor():
		fails.append("player did not land")

	# Shoot the first dummy.
	player.global_position = Vector3(10.0, 0.05, 0.0)
	await _wait_physics(10)
	player.test_aim_enabled = true
	player.test_aim = Vector2.RIGHT
	var res := player.shoot()
	if res.is_empty():
		fails.append("shot hit nothing")
	elif not res.collider.has_method("take_damage"):
		fails.append("shot hit something that is not a target")
	elif res.collider.health != res.collider.max_health - Player.DAMAGE:
		fails.append("target health not reduced (%d)" % res.collider.health)
	if player.ammo != Player.MAX_AMMO - 1:
		fails.append("ammo not consumed")
	await _wait_physics(5)
	if not player.shoot().is_empty():
		fails.append("fire rate limit not enforced")

	if fails.is_empty():
		print("SELFTEST PASS")
	else:
		for f in fails:
			print("SELFTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)
