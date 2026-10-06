extends Node3D
# Level 1 "Soumrak nad vesnicí": wires up level, hero, camera, horde, HUD and the intro.
# Dev flags (after `--`): --skipintro, --autoplay, --selftest, --shot=file.png[,--shot-delay=s]

var level: Level
var player: Player
var cam: Camera3D
var spawner: Spawner
var hud: Hud
var _zone := -1
var _door_block: StaticBody3D
var _picked_up := false
var _args := OS.get_cmdline_user_args()

func _flag(name: String) -> bool:
	return name in _args

func _opt(prefix: String) -> String:
	for a in _args:
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return ""

func _ready() -> void:
	Game.reset()
	Sfx.stop_loop("siren")
	Sfx.stop_loop("music")
	Env.build(self)
	level = Level.new()
	add_child(level)
	level.build()
	player = Player.new()
	player.position = Vector3(-11.6, 1.05, 0)
	add_child(player)
	cam = Camera3D.new()
	cam.set_script(load("res://scripts/camera_rig.gd"))
	add_child(cam)
	cam.target = player
	cam.snap()
	spawner = Spawner.new()
	spawner.player = player
	spawner.level = level
	spawner.camera = cam
	add_child(spawner)
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	_add_crt()
	_add_door_block()
	player.died.connect(func(): spawner.active = false)
	if _flag("--skipintro") or _flag("--autoplay") or _flag("--selftest"):
		_skip_intro()
	else:
		_run_intro()
	if _flag("--autoplay"):
		var bot := Bot.new()
		bot.player = player
		add_child(bot)
		player.bot = true
	if _opt("--shot=") != "":
		_shot.call_deferred()
	if _flag("--selftest"):
		_selftest.call_deferred()
	if _flag("--introtest"):
		_introtest.call_deferred()

func _add_crt() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/crt.gdshader")
	rect.material = m
	layer.add_child(rect)
	add_child(layer)

func _add_door_block() -> void:
	_door_block = StaticBody3D.new()
	_door_block.collision_layer = 1
	_door_block.position = Vector3(-0.6, 2, 0)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.4, 4, 3)
	cs.shape = b
	_door_block.add_child(cs)
	add_child(_door_block)

# ------------------------------------------------------------------ intro

func _skip_intro() -> void:
	player.position = Vector3(2.0, 0.05, 0)
	cam.snap()
	_pickup_gun(true)
	Game.set_state(Game.State.PLAY)
	spawner.active = true
	Sfx.start_loop("music", -15.0)

func _run_intro() -> void:
	player.locked = true
	player.set_gun(false)
	player.set_lying(true)
	hud.show_hint("", 0.1)
	Sfx.start_loop("siren", -9.0)
	await get_tree().create_timer(0.9).timeout
	Game.say("BZZZZ… siréna! Civilní obrana?!", 2.4)
	await get_tree().create_timer(2.8).timeout
	player.stand_up(0.7)
	var tw := create_tween()
	tw.tween_property(player, "position", Vector3(-10.6, 0.05, 0), 0.7)
	await tw.finished
	player.locked = false
	hud.show_hint("A/D – chůze   MEZERNÍK – skok", 7.0)
	Game.say("Rozhlas: Občané, zachovejte klid! Toto není cvičení.", 3.4)
	await get_tree().create_timer(3.6).timeout
	if Game.state == Game.State.INTRO and not _picked_up:
		Game.say("Co se to u všech všudy děje…", 2.6)

func _pickup_gun(silent := false) -> void:
	if _picked_up:
		return
	_picked_up = true
	player.set_gun(true)
	if level.gun_node:
		level.gun_node.visible = false
	if is_instance_valid(_door_block):
		_door_block.queue_free()
	if not silent:
		Sfx.play("pickup")
		Game.say("Dědova stará brokovnice. Pořád střílí.", 3.5)
		hud.show_hint("Myš – mířit a střílet   R – přebít   C – krýt se za barikádou (střelba tě vykloní, C + směr = přeběh ke krytu)", 10.0)

# ------------------------------------------------------------------ per frame

func _process(_delta: float) -> void:
	if Input.is_key_pressed(KEY_ESCAPE):
		get_tree().quit()
	if Game.state == Game.State.WIN or Game.state == Game.State.LOSE:
		if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER):
			get_tree().reload_current_scene()
		return
	if not _picked_up and level.gun_node and not player.locked and player.global_position.x > level.gun_pos.x - 1.1:
		_pickup_gun()
	if not _picked_up and not player.locked and player.global_position.x > -3.8 and _door_block and Game.state == Game.State.INTRO:
		if not _nag:
			_nag = true
			Game.say("Bez brokovnice ven nejdu.", 2.0)
			get_tree().create_timer(4.0).timeout.connect(func(): _nag = false)
	if Game.state == Game.State.INTRO and _picked_up and player.global_position.x > 1.5:
		Game.set_state(Game.State.PLAY)
		spawner.active = true
		Game.say("Vetřelci! Musím se probít až ke konci obce!", 4.0)
		Sfx.start_loop("music", -15.0)
		Sfx.set_loop_volume("siren", -22.0)
	var z := level.zone_at(player.global_position.x)
	if z != _zone:
		_zone = z
		Game.zone_changed.emit(Level.ZONES[z].name)
		if z > 1:
			Game.say(Level.ZONES[z].name, 2.0)
	if Game.state == Game.State.PLAY and player.global_position.x >= Level.END_X:
		_win()

var _nag := false

func _win() -> void:
	Game.set_state(Game.State.WIN)
	spawner.active = false
	player.set_invulnerable()
	Sfx.play("win")
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e:
			e.take_damage(9999)

# ------------------------------------------------------------------ dev helpers

func _shot() -> void:
	var delay := float(_opt("--shot-delay=")) if _opt("--shot-delay=") != "" else 1.5
	var px := _opt("--shot-x=")
	if _opt("--shot-dist=") != "":
		cam.distance = float(_opt("--shot-dist="))
	if _opt("--shot-height=") != "":
		cam.height = float(_opt("--shot-height="))
	if px != "":
		player.global_position.x = float(px)
		cam.snap()
	if _flag("--shot-win"):
		player.global_position.x = Level.END_X + 0.5
	var spawn := _opt("--shot-spawn=")
	if spawn != "":
		var i := 0
		for k in spawn.split(","):
			var e := Enemy.new()
			e.setup(k)
			e.position = Vector3(player.global_position.x + 3.0 + i * 2.5, 2.0 if k == "drone" else 0.05, 0)
			add_child(e)
			i += 1
	if _flag("--shot-fire"):
		player.test_aim_enabled = true
		player.test_aim = Vector2(1, 0.35)
	if _flag("--shot-cover"):
		await get_tree().create_timer(0.3).timeout
		Input.action_press("cover")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("cover")
	await get_tree().create_timer(delay).timeout
	if _flag("--shot-fire"):
		player.shoot()
		await get_tree().create_timer(0.07).timeout
	get_viewport().get_texture().get_image().save_png(_opt("--shot="))
	get_tree().quit()

func _selftest() -> void:
	var fails: Array[String] = []
	for n in ["hero", "runner", "heavy", "drone", "villager_cap", "house_a", "sandbags", "car_teal", "gate"]:
		if Art.model(n) == null:
			fails.append("missing model " + n)
	await get_tree().create_timer(0.5).timeout
	if not player.is_on_floor():
		fails.append("player not on floor")
	var x0 := player.global_position.x
	player.inp = {"move": 1.0, "jump_pressed": false, "jump_held": false, "crouch": false, "shoot": false, "reload": false, "cover_pressed": false}
	player.bot = true
	await get_tree().create_timer(1.0).timeout
	if player.global_position.x - x0 < 3.0:
		fails.append("player did not move right")
	player.inp.move = 0.0
	await get_tree().create_timer(0.4).timeout
	var y0 := player.global_position.y
	player.inp.jump_pressed = true
	player.inp.jump_held = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.inp.jump_pressed = false
	await get_tree().create_timer(0.35).timeout
	if player.global_position.y - y0 < 0.5:
		fails.append("jump too low (dy=%.2f floor=%s vy=%.2f)" % [player.global_position.y - y0, player.is_on_floor(), player.velocity.y])
	player.inp.jump_held = false
	await get_tree().create_timer(1.2).timeout
	# shoot a runner placed in front of the hero
	player.global_position.x = 1.0
	var e := Enemy.new()
	e.setup("runner")
	e.position = Vector3(7.0, 0.05, 0)
	add_child(e)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.test_aim_enabled = true
	player.test_aim = Vector2(1, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var res := player.shoot()
	if res.is_empty() or not res.collider is Enemy:
		fails.append("shot did not hit the runner (res=%s player=%s enemy=%s)" % [res, player.global_position, e.global_position])
	elif (res.collider as Enemy).hp != 24 - Player.DAMAGE:
		fails.append("runner hp wrong: %d" % (res.collider as Enemy).hp)
	# cover logic
	if not Game.covers.is_empty():
		var c: Vector2 = Game.covers[0]
		if not Game.is_covered((c.x + c.y) / 2.0) or Game.is_covered(c.x - 1.0):
			fails.append("cover ranges broken")
	# active cover: C snaps to a barricade, shooting pops the hero up, C again leaves
	if not Game.covers.is_empty():
		var cr: Vector2 = Game.covers[0]
		for e2 in get_tree().get_nodes_in_group("enemy"):
			e2.queue_free()
		player.global_position = Vector3((cr.x + cr.y) / 2.0, 0.05, 0)
		player.ammo = Player.MAX_AMMO
		await get_tree().create_timer(0.4).timeout
		player.inp.cover_pressed = true
		await get_tree().create_timer(0.3).timeout
		if not player.in_cover or not player.covered:
			fails.append("C did not put the hero in cover (in_cover=%s covered=%s)" % [player.in_cover, player.covered])
		player.inp.shoot = true
		await get_tree().create_timer(0.2).timeout
		if not player.exposed or player.covered:
			fails.append("firing should pop the hero up out of cover")
		player.inp.shoot = false
		await get_tree().create_timer(0.9).timeout
		if not player.covered:
			fails.append("hero should drop back into cover after firing")
		player.inp.cover_pressed = true
		await get_tree().create_timer(0.2).timeout
		if player.in_cover:
			fails.append("C should leave cover")
	if Game.npcs_total < 10:
		fails.append("too few villagers: %d" % Game.npcs_total)
	if fails.is_empty():
		print("SELFTEST PASS")
	else:
		for f in fails:
			print("SELFTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

func _introtest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(5.0).timeout
	if player.locked:
		fails.append("player still locked after the intro")
	if player.has_gun:
		fails.append("gun should not be held yet")
	Input.action_press("move_right")
	await get_tree().create_timer(2.5).timeout
	if player.global_position.x < -6.0:
		fails.append("player not walking toward the gun (x=%.1f)" % player.global_position.x)
	await get_tree().create_timer(6.0).timeout
	Input.action_release("move_right")
	if not player.has_gun:
		fails.append("gun was not picked up (x=%.1f)" % player.global_position.x)
	if Game.state != Game.State.PLAY:
		fails.append("state is not PLAY (x=%.1f state=%d)" % [player.global_position.x, Game.state])
	if player.global_position.x < 2.0:
		fails.append("player did not leave the room (x=%.1f)" % player.global_position.x)
	if fails.is_empty():
		print("INTROTEST PASS")
	else:
		for f in fails:
			print("INTROTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)
