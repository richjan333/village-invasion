class_name Arena
extends Node
# The square (milestone 6): the finale of the first part. Kája steps onto the paved square, the camera climbs and tilts down, and waves of aliens
# arrive from every street and alley (they run, shoot and circle in X and Z). After the last wave the door of the Central Committee building opens;
# reaching it ends the first part.

signal finished

enum State { OFF, WARMUP, FIGHT, BREAK, OPEN, DONE }

# per wave: runners, heavies, drones
const WAVES := [
	[3, 0, 0],
	[3, 1, 0],
	[3, 0, 1],
	[3, 1, 0],
]
const BREAK_TIME := 7.0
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
var _strike_timers := [3.0, 6.5]
var _strike_warning := [-1.0, -1.0]

func _physics_process(delta: float) -> void:
	if player == null or Game.state != Game.State.PLAY:
		return
	var x := player.global_position.x
	# entering and leaving the arena controls (the camera blends on its own)
	if not player.arena and x > Level.SQ_X0 + 1.0:
		player.set_arena(true)
	elif player.arena and x < Level.SQ_X0 - 3.0 and state == State.OFF:
		player.set_arena(false)
	if state == State.OFF:
		if x > Level.SQ_X0 + 9.0:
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
			if not _queue.is_empty() and _spawn_cd <= 0.0:
				_spawn_cd = SPAWN_GAP
				_spawn_one(_queue.pop_back())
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
	for k in w[0]:
		_queue.append("runner")
	for k in w[1]:
		_queue.append("heavy")
	for k in w[2]:
		_queue.append("drone")
	_queue.shuffle()
	state = State.FIGHT
	_spawn_cd = 0.0
	if get_tree().get_nodes_in_group("crowd").size() < 16:
		CrowdPerson.spawn_group(self, 3)
	Game.say("Vlna %d/%d" % [wave, WAVES.size()], 2.2)
	Sfx.play("siren", -14.0, 1.4)
	if hud:
		hud.set_objective("Vlna %d/%d – udrž náměstí" % [wave, WAVES.size()])

func _spawn_one(kind: String) -> void:
	var points: Array = Square.SPAWNS
	var p: Vector3 = points[randi() % points.size()]
	var e := Enemy.new()
	e.arena = true
	e.setup(kind)
	e.position = Vector3(p.x + randf_range(-1.0, 1.0), 1.4 if kind == "drone" else 0.1, p.z + randf_range(-1.0, 1.0))
	get_tree().current_scene.add_child(e)

func _wave_cleared() -> void:
	if wave >= WAVES.size():
		_open_door()
		return
	state = State.BREAK
	_timer = BREAK_TIME
	player.heal(25)
	player.ammo = Player.MAX_AMMO
	player.reloading = false
	player.ammo_changed.emit(player.ammo, Player.MAX_AMMO, false)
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
	get_tree().call_group("crowd", "leave")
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
