class_name Arena
extends Node
# The square (milestone 6): the finale of the first part. Kája steps onto the paved square, the camera climbs and tilts down, and waves of aliens
# arrive from every street and alley (they run, shoot and circle in X and Z). After the last wave the door of the Central Committee building opens;
# reaching it ends the first part.

signal finished

enum State { OFF, WARMUP, FIGHT, BREAK, OPEN, DONE }

# per wave: runners, heavies, drones
const WAVES := [      # three waves (four before): the square was too long a fight
	[3, 0, 0],
	[3, 1, 0],
	[3, 1, 1],
]
const BREAK_TIME := 5.0
const SPAWN_GAP := 0.55
const STRIKE_PERIOD := 8.0
const STRIKE_WARNING := 1.2
const STRIKE_RADIUS := 3.1

var player: Player
var level: Level
var hud: Hud
var spawner: Spawner
var state := State.OFF
var wave := 0
var _queue: Array = []        # kinds still to spawn in this wave
var _spawn_cd := 0.0
var _timer := 0.0
var _entered := false
var door_light: OmniLight3D
var _next_entry := -1
var _door_hint: Label
var _strike_timers := [3.0, 6.5]
var _strike_warning := [-1.0, -1.0]

func _physics_process(delta: float) -> void:
	if player == null or Game.state != Game.State.PLAY or Game.part2:      # part 2 walks east of the square in the side view
		return
	var x := player.global_position.x
	# entering and leaving the arena controls (the camera blends on its own)
	if not player.arena and x > Level.SQ_X0 + 1.0:
		player.set_arena(true)
	elif player.arena and x < Level.SQ_X0 - 3.0 and state == State.OFF and not player.street_mode:
		player.set_arena(false)
	if state == State.OFF:
		if x > Level.SQ_X0 + 9.0 and not player.street_mode:
			_begin()
		return
	if state == State.DONE:
		return
	if player.dead:
		return
	_update_strikes(delta)
	match state:
		State.WARMUP:
			_timer -= delta
			if _timer <= 0.0:
				_start_wave()
		State.FIGHT:
			_spawn_cd -= delta
			if not _queue.is_empty() and _next_entry < 0 and _spawn_cd <= 0.35:
				_next_entry = randi() % Square.SPAWNS.size()
				Square.warn_entry(level, _next_entry)
			if not _queue.is_empty() and _spawn_cd <= 0.0:
				_spawn_cd = SPAWN_GAP
				_spawn_one(_queue.pop_back())
				_next_entry = -1
			if _queue.is_empty() and get_tree().get_nodes_in_group("enemy").is_empty():
				_wave_cleared()
		State.BREAK:
			_timer -= delta
			if _timer <= 0.0:
				_start_wave()
		State.OPEN:
			var d := Vector2(player.global_position.x - Square.DOOR.x, player.global_position.z - Square.DOOR.z)
			if d.length() < 3.2 and player.global_position.y > 0.5:
				state = State.DONE
				finished.emit()

func _begin() -> void:
	state = State.WARMUP
	_timer = 3.0
	if spawner:
		spawner.active = false
	for n in get_tree().get_nodes_in_group("enemy"):      # whatever followed the hero from the street
		(n as Node).queue_free()
	player.arena_min = Vector2(Level.SQ_X0 + 3.0, Level.SQ_ZB + 3.0)
	player.arena_max = Vector2(Level.SQ_X1 - 2.0, Level.SQ_ZF - 2.0)
	CrowdPerson.spawn_group(self, 6)      # townspeople fleeing the invasion pour onto the square
	Game.say("NÁMĚSTÍ MÍRU – ÚV je přímo před tebou! WASD – pohyb, myš – míření. Udrž náměstí!", 5.0)
	if hud:
		hud.set_objective("Udrž náměstí, než se otevřou dveře ÚV")

func _start_wave() -> void:
	if wave >= WAVES.size():
		return
	var w: Array = WAVES[wave]
	wave += 1
	_queue.clear()
	for k in Settings.enemy_group("runner", int(w[0])):      # difficulty: one runner fewer / more
		_queue.append("runner")
	for k in w[1]:
		_queue.append("heavy")
	for k in w[2]:
		_queue.append("drone")
	_queue.shuffle()
	_split_heavies()
	state = State.FIGHT
	_spawn_cd = 0.35
	_next_entry = -1
	if get_tree().get_nodes_in_group("crowd").size() < 16:
		CrowdPerson.spawn_group(self, 3)
	_start_gags()
	Game.say("Vlna %d/%d" % [wave, WAVES.size()], 2.2)
	Sfx.play("siren", -14.0, 1.4)
	if hud:
		hud.set_objective("Vlna %d/%d – udrž náměstí" % [wave, WAVES.size()])

# The shuffled queue never sends three heavy aliens in a row (they would arrive side by side): the third is swapped for the next non-heavy.
func _split_heavies() -> void:
	for i in range(2, _queue.size()):
		if _queue[i] == "heavy" and _queue[i - 1] == "heavy" and _queue[i - 2] == "heavy":
			for j in range(i + 1, _queue.size()):
				if _queue[j] != "heavy":
					var t = _queue[i]
					_queue[i] = _queue[j]
					_queue[j] = t
					break

# Every wave an alien chases a citizen like a train; in the 2nd and 3rd a granny with a rake chases an alien.
func _start_gags() -> void:
	if OS.get_environment("GAGDEBUG") != "":      # dev screenshots show a single hand-placed gag
		return
	get_tree().call_group("chase_gag", "finish")
	ChaseGag.spawn(self, "train")
	if wave == 2 or wave == 3:
		get_tree().create_timer(4.0).timeout.connect(func():
			if state == State.FIGHT:
				ChaseGag.spawn(self, "granny"))

func _spawn_one(kind: String) -> void:
	var entry := _next_entry if _next_entry >= 0 else randi() % Square.SPAWNS.size()
	var p := Square.spawn_point(level, entry)
	if not p.is_finite():
		_queue.append(kind)
		return
	var e := Enemy.new()
	e.arena = true
	e.setup(kind)
	e.position = Vector3(p.x, 1.4 if kind == "drone" else 0.1, p.z)
	get_tree().current_scene.add_child(e)

func _wave_cleared() -> void:
	if wave >= WAVES.size():
		_open_door()
		return
	state = State.BREAK
	_timer = BREAK_TIME
	player.heal(25)
	player.ammo = player.max_ammo
	player.reloading = false
	player.ammo_changed.emit(player.ammo, player.max_ammo, false)
	Game.say("Vlna %d odražena. Krátký oddech — nabij a sleduj červené kruhy!" % wave, 3.2)

func _update_strikes(delta: float) -> void:
	for i in _strike_timers.size():
		_strike_timers[i] -= delta
		if _strike_timers[i] <= 0.0 and _strike_warning[i] < 0.0:
			_strike_warning[i] = STRIKE_WARNING
			Game.say("POZOR! Dopad lodi — opusť označenou zónu!", 1.25)
		if _strike_warning[i] >= 0.0:
			_strike_warning[i] -= delta
			if _strike_warning[i] < 0.0:
				var zone: Vector3 = Square.DANGER_ZONES[i]
				var dx := player.global_position.x - zone.x
				var dz := player.global_position.z - zone.z
				if dx * dx + dz * dz <= STRIKE_RADIUS * STRIKE_RADIUS:
					player.take_damage(24, "ship impact")
				_strike_timers[i] = STRIKE_PERIOD

func _open_door() -> void:
	state = State.OPEN
	for n in get_tree().get_nodes_in_group("square_uv_panel"):
		(n as Block).set_toon(Color("ffda9c"), Color("ffc078"), 2.2)
	_make_door_hint()
	get_tree().call_group("crowd", "leave")
	get_tree().call_group("chase_gag", "finish")
	Game.say("ÚV: Dveře se otevírají! Dovnitř, Kájo!", 4.0)
	Sfx.play("win", -8.0)
	if hud:
		hud.set_objective("Vejdi do Ústředního výboru")
	door_light = OmniLight3D.new()
	door_light.light_color = Color(0.4, 1.0, 0.7)
	door_light.light_energy = 3.0
	door_light.omni_range = 12.0
	door_light.position = Square.DOOR + Vector3(0, 2.0, 2.0)
	level.add_child(door_light)

# Dev: skip straight to the end of the fight (tests and screenshots)
func debug_finish_fight() -> void:
	if state == State.OFF:
		_begin()
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Enemy).take_damage(9999)
	_queue.clear()
	wave = WAVES.size()
	_open_door()

# Screen-edge objective remains legible even when the entrance is outside the camera.
func _make_door_hint() -> void:
	if is_instance_valid(_door_hint):
		return
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_door_hint = Label.new()
	_door_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door_hint.add_theme_font_size_override("font_size", 30)
	_door_hint.add_theme_color_override("font_color", Color("ffda9c"))
	_door_hint.add_theme_color_override("font_outline_color", Color("252c33"))
	_door_hint.add_theme_constant_override("outline_size", 7)
	layer.add_child(_door_hint)

func _process(_delta: float) -> void:
	if not is_instance_valid(_door_hint):
		return
	_door_hint.visible = state == State.OPEN and Game.state == Game.State.PLAY
	if not _door_hint.visible:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var viewport_rect := get_viewport().get_visible_rect()
	if viewport_rect.size.x < 160 or viewport_rect.size.y < 160:
		_door_hint.visible = false
		return
	var rect := viewport_rect.grow(-64.0)
	var point := camera.unproject_position(Square.DOOR + Vector3(0, 2, 0))
	var behind := camera.is_position_behind(Square.DOOR)
	if rect.has_point(point) and not behind:
		_door_hint.visible = false
		return
	var direction := point - rect.get_center()
	if behind:
		direction = -direction
	var half := rect.size * 0.5
	var ratio := maxf(absf(direction.x) / half.x, absf(direction.y) / half.y)
	point = rect.get_center() + direction / maxf(ratio, 0.001)
	_door_hint.text = ("→" if direction.x > 0 else "←") + " ÚV"
	if absf(direction.y) > absf(direction.x):
		_door_hint.text = ("↓" if direction.y > 0 else "↑") + " ÚV"
	_door_hint.position = point - Vector2(45, 24)
