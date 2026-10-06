extends Camera3D
# Side-view camera: follows the player and drifts ahead in the aim direction.

var target: Player
var distance := 11.0
var height := 2.4
var look_ahead := 2.2
var smooth := 5.0
var _x := 0.0
var _y := 0.0

func _ready() -> void:
	fov = 42.0
	current = true

func snap() -> void:
	if target:
		_x = target.global_position.x
		_y = target.global_position.y + height
		_apply()

func _physics_process(delta: float) -> void:
	if target == null:
		return
	var goal_x := target.global_position.x + target.aim_dir.x * look_ahead * 0.5 + target.velocity.x * 0.25
	var goal_y := target.global_position.y + height
	var t := 1.0 - exp(-smooth * delta)
	_x = lerpf(_x, goal_x, t)
	_y = lerpf(_y, goal_y, t * 0.7)
	_apply()

func _apply() -> void:
	global_position = Vector3(_x, _y, distance)
	rotation = Vector3.ZERO
