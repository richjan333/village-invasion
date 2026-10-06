extends Camera3D
# Side-view camera: follows the hero, drifts ahead in the aim direction and shakes on impacts.

var target: Player
var distance := 11.5
var height := 2.35
var look_ahead := 2.2
var smooth := 5.0
var _x := 0.0
var _y := 0.0
var _shake := 0.0

func _ready() -> void:
	fov = 42.0
	current = true
	rotation_degrees.x = -4.5
	Game.shake.connect(func(a: float): _shake = minf(_shake + a, 0.6))

func snap() -> void:
	if target:
		_x = target.global_position.x
		_y = target.global_position.y + height
		_apply()

func _physics_process(delta: float) -> void:
	if target == null:
		return
	var ahead := target.aim_dir.x * look_ahead * 0.5 if not target.locked else 0.0
	var goal_x := target.global_position.x + ahead + target.velocity.x * 0.25
	var goal_y := target.global_position.y + height
	var t := 1.0 - exp(-smooth * delta)
	_x = lerpf(_x, goal_x, t)
	_y = lerpf(_y, goal_y, t * 0.7)
	_x = clampf(_x, Game.level_min_x + 6.5, Game.level_max_x - 6.5)
	_shake = maxf(_shake - delta * 1.8, 0.0)
	_apply()

func _apply() -> void:
	var s := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.35
	global_position = Vector3(_x, _y, distance) + s
