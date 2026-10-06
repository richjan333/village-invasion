extends Node
# Autoload "Game": shared run state and small cross-system helpers.

signal caption(text: String, seconds: float)
signal zone_changed(zone_name: String)
signal state_changed(new_state: int)
signal shake(amount: float)

enum State { INTRO, PLAY, WIN, LOSE }

var state: int = State.INTRO
var kills := 0
var npcs_total := 0
var npcs_alive := 0
var time := 0.0
var covers: Array[Vector2] = []   # x ranges where a crouching hero is behind cover
var player: Node3D = null
var level_min_x := -17.0
var level_max_x := 232.0

func reset() -> void:
	state = State.INTRO
	kills = 0
	npcs_total = 0
	npcs_alive = 0
	time = 0.0
	covers.clear()
	player = null
	Engine.time_scale = 1.0

func _process(delta: float) -> void:
	if state == State.PLAY:
		time += delta

func set_state(s: int) -> void:
	if state == s:
		return
	state = s
	state_changed.emit(s)

func is_covered(x: float) -> bool:
	for c in covers:
		if x >= c.x and x <= c.y:
			return true
	return false

func say(text: String, seconds := 3.0) -> void:
	caption.emit(text, seconds)

func add_shake(amount: float) -> void:
	shake.emit(amount)

func level_min_x_value() -> float:
	return level_min_x

func level_max_x_value() -> float:
	return level_max_x
