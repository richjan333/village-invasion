extends Camera3D
# Side-view camera: follows the hero, drifts ahead in the aim direction and shakes on impacts.

var target: Player
var distance := 15.0      # closer: the hero is ~25 % bigger, the underground strip stays ~12 % of the picture
var height := 4.3        # lower than before so the distance ruler under the road is fully in frame
var look_ahead := 6.0       # the view leans ~3 m toward where the hero aims
var smooth := 5.0
var _x := 0.0
var _y := 0.0
var _shake := 0.0
var _house := 0.0      # 0 on the street .. 1 inside the hero's house (camera pulls back to show every floor)
const HOUSE_X := -8.7
const HOUSE_DIST := 20.5
const HOUSE_Y := 7.2
# cutscene close-up: set focus_active, focus_pos (x, y) and focus_dist
var focus_active := false
var focus_pos := Vector2.ZERO
var focus_dist := 8.0
var _focus := 0.0
# the square (milestone 6): the camera climbs and tilts down; blend 0 = the side view, 1 = looking down at the arena
const ARENA_PITCH := -54.0
const ARENA_DIST := 31.0
var _arena := 0.0
var _ax := 0.0
var _az := 0.0

func _ready() -> void:
	fov = _env_f("CAMFOV", 52.0)
	distance = _env_f("CAMDIST", distance)
	current = true
	rotation_degrees.x = _env_f("CAMPITCH", -3.0)
	if _env_f("DOF", 1.0) > 0.5:
		var at := CameraAttributesPractical.new()
		at.dof_blur_far_enabled = true
		at.dof_blur_far_distance = distance + 60.0
		at.dof_blur_far_transition = 90.0
		at.dof_blur_near_enabled = true
		at.dof_blur_near_distance = maxf(distance - 7.0, 1.0)
		at.dof_blur_near_transition = 5.0
		at.dof_blur_amount = 0.035
		attributes = at
	Game.shake.connect(func(a: float): _shake = minf(_shake + a, 0.6))

static func _env_f(n: String, d: float) -> float:
	var v := OS.get_environment(n)
	return float(v) if v != "" else d

func _house_blend() -> float:
	return smoothstep(4.0, -1.0, target.global_position.x)

func _arena_blend() -> float:
	if focus_active:
		return 0.0      # a scripted close-up (the house, the Committee room) always uses the side view, even on the square
	return smoothstep(Level.SQ_X0 - 10.0, Level.SQ_X0 + 4.0, target.global_position.x)

func _arena_goal() -> Vector3:
	var p := target.global_position
	var pitch := deg_to_rad(ARENA_PITCH)
	return Vector3(p.x, p.y + ARENA_DIST * sin(-pitch) + 0.8, p.z + ARENA_DIST * cos(pitch))

func snap() -> void:
	if target:
		_house = _house_blend()
		_x = lerpf(target.global_position.x, HOUSE_X, _house)
		_y = lerpf(target.global_position.y + height, HOUSE_Y, _house)
		_arena = _arena_blend()
		var g := _arena_goal()
		_ax = g.x
		_az = g.z
		_apply()

func _physics_process(delta: float) -> void:
	if target == null:
		return
	var ahead := target.aim_dir.x * look_ahead * 0.5 if not target.locked else 0.0
	var goal_x := target.global_position.x + ahead + target.velocity.x * 0.25
	var goal_y := target.global_position.y + height
	var t := 1.0 - exp(-smooth * delta)
	_house = lerpf(_house, _house_blend(), 1.0 - exp(-2.5 * delta))
	goal_x = lerpf(goal_x, HOUSE_X, _house)
	goal_y = lerpf(goal_y, HOUSE_Y, _house)
	_focus = lerpf(_focus, 1.0 if focus_active else 0.0, 1.0 - exp(-3.0 * delta))
	goal_x = lerpf(goal_x, focus_pos.x, _focus)
	goal_y = lerpf(goal_y, focus_pos.y, _focus)
	_x = lerpf(_x, goal_x, t)
	_y = lerpf(_y, goal_y, t * 0.7)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var edge := lerpf(distance, focus_dist, _focus) * tan(deg_to_rad(fov * 0.5)) * aspect * (1.0 - _house)   # keep the view inside the level whatever the zoom
	_x = clampf(_x, Game.level_min_x + edge, Game.level_max_x - edge)
	_shake = maxf(_shake - delta * 1.8, 0.0)
	_arena = lerpf(_arena, _arena_blend(), 1.0 - exp(-3.0 * delta))
	var g := _arena_goal()
	var ta := 1.0 - exp(-6.0 * delta)
	_ax = lerpf(_ax, g.x, ta)
	_az = lerpf(_az, g.z, ta)
	_apply()

func _apply() -> void:
	var s := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.35
	var side_pos := Vector3(_x, _y, lerpf(lerpf(distance, HOUSE_DIST, _house), focus_dist, _focus))
	var arena_y := target.global_position.y + ARENA_DIST * sin(deg_to_rad(-ARENA_PITCH)) + 0.8 if target else 20.0
	global_position = side_pos.lerp(Vector3(_ax, arena_y, _az), _arena) + s
	rotation_degrees.x = lerpf(_env_f("CAMPITCH", -3.0), ARENA_PITCH, _arena)
