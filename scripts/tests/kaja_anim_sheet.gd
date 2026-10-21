extends Node3D
# Frame sheet of the hero's animation set (idle, walk, run, aim sweep, both weapons firing, civilian walk) through the real Player,
# Locomotion and physics. One row per action, six frames each; written to --out=<png> (default user://kaja_anim_sheet.png).
# godot --path . --disable-vsync --fixed-fps 30 scenes/tests/kaja_anim_sheet.tscn -- --nohighlight --out=/abs/path/sheet.png
const CELL := Vector2i(300, 380)
const COLS := 6

var player: Player
var camera: Camera3D
var label: Label
var out_path := "user://kaja_anim_sheet.png"
var rows: Array = []        # [title, [Image]]

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	get_window().size = Vector2i(CELL.x * 2, CELL.y * 2)
	Env.build(self)
	var floor_body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 0.2, 12)
	collision.shape = box
	collision.position.y = -0.1
	floor_body.add_child(collision)
	add_child(floor_body)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 12)
	ground.mesh = plane
	ground.material_override = Art.toon(Color("686568"), Color.BLACK, 0.0, false)
	add_child(ground)
	for x in range(-40, 160):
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
	camera.fov = 30
	add_child(camera)
	camera.current = true
	var canvas := CanvasLayer.new()
	label = Label.new()
	label.position = Vector2(14, 10)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color("fff3dc"))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	canvas.add_child(label)
	add_child(canvas)
	_run.call_deferred()

func _process(_delta: float) -> void:
	if camera and player:
		camera.position = Vector3(player.position.x + 0.9, 1.35, 5.6)
		camera.look_at(Vector3(player.position.x + 0.2, 0.9, 0))

func _wait(seconds: float) -> void:
	var frames := maxi(1, roundi(seconds * Engine.physics_ticks_per_second))
	for i in frames:
		await get_tree().physics_frame

func _grab(title: String, images: Array, tag: String) -> void:
	label.text = tag
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	images.append(img)

func _input_idle() -> void:
	player.inp.move = 0.0
	player.inp.shoot = false

# Six frames spread over `span` seconds while the current input runs.
func _row(title: String, span: float) -> void:
	var images: Array = []
	for i in COLS:
		await _grab(title, images, "%s  %.2fs" % [title, i * span / COLS])
		await _wait(span / COLS)
	rows.append([title, images])

func _run() -> void:
	player.inf_ammo = true
	await _wait(0.8)
	# idle: breathing and weight shift over two seconds
	_input_idle()
	await _row("klid", 6.0)
	# walk and run: settle into the cycle first
	player.inp.move = 0.42
	await _wait(1.0)
	await _row("chuze", 0.9)
	player.inp.move = 1.0
	await _wait(1.0)
	await _row("beh", 0.6)
	# braking / stop
	player.inp.move = 0.0
	await _row("zastaveni", 0.6)
	await _wait(0.6)
	# aim sweep: -45 .. +75 degrees
	var images: Array = []
	for deg in [-45, -20, 0, 25, 50, 75]:
		player.test_aim = Vector2.from_angle(deg_to_rad(deg))
		await _wait(0.45)
		await _grab("mireni", images, "mireni %d°" % deg)
	rows.append(["mireni", images])
	player.test_aim = Vector2.RIGHT
	await _wait(0.5)
	await _shot_row("vystrel flinta", [0.0, 0.035, 0.07, 0.13, 0.22, 0.4])
	player.equip_weapon("e58")
	player.inf_ammo = true
	await _wait(0.6)
	await _shot_row("vystrel karabina", [0.0, 0.035, 0.07, 0.13, 0.22, 0.4])
	# running while aiming up with the carbine
	player.test_aim = Vector2.from_angle(deg_to_rad(30))
	player.inp.move = 1.0
	await _wait(1.0)
	await _row("beh + mireni", 0.6)
	player.inp.move = 0.0
	player.test_aim = Vector2.RIGHT
	await _wait(0.8)
	player.set_gun(false)
	player.inp.move = 0.42
	await _wait(1.0)
	await _row("civilni chuze", 0.9)
	_save()

func _shot_row(title: String, at: Array) -> void:
	var images: Array = []
	var start := Time.get_ticks_msec()
	player._fire_cd = 0.0
	player.shoot()
	var t := 0.0
	for when in at:
		if float(when) > t:
			await _wait(float(when) - t)
			t = float(when)
		await _grab(title, images, "%s  +%dms" % [title, roundi(t * 1000.0)])
	rows.append([title, images])
	await _wait(0.5)

func _save() -> void:
	var title_w := 0
	var sheet := Image.create(CELL.x * COLS + title_w, CELL.y * rows.size(), false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for r in rows.size():
		var imgs: Array = rows[r][1]
		for c in imgs.size():
			var img: Image = imgs[c]
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(title_w + c * CELL.x, r * CELL.y))
	var path := ProjectSettings.globalize_path(out_path)
	sheet.save_png(path)
	print("KAJA_ANIM_SHEET ", path, " rows=", rows.size())
	get_tree().quit(0)
