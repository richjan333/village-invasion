extends Camera3D
# Side-view camera: follows the hero, drifts ahead in the aim direction and shakes on impacts.

# Orbit is in radians; the rest of the game retains side-view world X/Z=0.
const TURN_SECONDS := 3.0
const TURN_FADE := true # Conservative fallback until rendered A/B matching is reviewed.
const TURN_FADE_SECONDS := 0.3
var view_yaw := 0.0
var street_t := 0.0       # 0..1: the turn into a side street (MilanRescue tweens it): the camera swings round the hero and looks down at ~27 degrees
const STREET_YAW := 1.4      # radians (80 degrees); view_yaw goes with street_t
var street_yaw := STREET_YAW      # (MilanRescue and the mall use it: 0 looks along -z, 1.4 along the street axis of a side street)
const STREET_PITCH := -27.0
const STREET_OFFSET := Vector3(0.0, 7.2, 12.5)      # from the hero, before the yaw
var pitch_bias := 0.0      # degrees added to the camera pitch (the side-street copy of the Milan quest looks down a little)
var turning := false
var turn_elapsed := 0.0
var turn_finished := false
var _turn_from := Vector2.ZERO
var swap_screen_error := 0.0
var swap_scenery_error := 0.0
var _turn_shot := false
var _fade_rect: ColorRect
var _fade_time := -1.0
var target: Player
var dev_override := false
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
const ARENA_DIST := 24.0      # closer on the square (was 31; Rich: closer camera on the square)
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
	if Game.part2:
		return 0.0
	if street_t > 0.0:
		return 0.0      # the street camera (MilanRescue and the mall) wins over the square's
	if focus_active:
		return 0.0      # a scripted close-up (the house, the Committee room) always uses the side view, even on the square
	return smoothstep(Level.SQ_X0 - 10.0, Level.SQ_X0 + 4.0, target.global_position.x)

func _arena_goal() -> Vector3:
	var p := target.global_position
	var pitch := deg_to_rad(ARENA_PITCH)
	return Vector3(p.x, p.y + ARENA_DIST * sin(-pitch) + 0.8, p.z + ARENA_DIST * cos(pitch))

func snap() -> void:
	# Clear interpolation history as well as follow offsets at a frame swap.
	_focus = 0.0
	_shake = 0.0
	if target:
		_house = _house_blend()
		_x = lerpf(target.global_position.x, HOUSE_X, _house)
		_y = lerpf(target.global_position.y + height, HOUSE_Y, _house)
		_arena = _arena_blend()
		var g := _arena_goal()
		_ax = g.x
		_az = g.z
		_apply()
		reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if dev_override:
		return
	if target == null:
		return
	if Game.part2:
		if _fade_time >= 0.0:
			_fade_time += delta
			_set_fade(1.0 - _fade_time / (TURN_FADE_SECONDS * 0.5))
			if _fade_time >= TURN_FADE_SECONDS * 0.5:
				_fade_time = -1.0
		if not turning and not turn_finished and not Part2.frame_b and not target.locked and not target.dead and Game.state == Game.State.PLAY and target.global_position.x >= Part2.JUNCTION_X:
			var director: Part2Director = get_parent().get("director")
			if director != null and not director.is_fighting() and get_tree().get_nodes_in_group("enemy").is_empty():
				start_turn()
			else:
				# Keep the turn quiet, while still allowing retreat to finish a fight.
				target.global_position.x = Part2.JUNCTION_X
				target.velocity.x = minf(target.velocity.x, 0.0)
		if turning:
			if not _turn_shot:
				turn_elapsed = minf(turn_elapsed + delta, TURN_SECONDS)
			var center_t := smoothstep(0.0, 0.35, turn_elapsed / TURN_SECONDS)
			_x = lerpf(_turn_from.x, target.global_position.x, center_t)
			_y = lerpf(_turn_from.y, target.global_position.y + height, center_t)
			view_yaw = PI * 0.5 * smoothstep(0.0, 1.0, turn_elapsed / TURN_SECONDS)
			if TURN_FADE and not _turn_shot:
				_set_fade((turn_elapsed - TURN_SECONDS + TURN_FADE_SECONDS * 0.5) / (TURN_FADE_SECONDS * 0.5))
			_apply()
			if turn_elapsed >= TURN_SECONDS and not _turn_shot:
				_finish_turn()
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
	rotation_degrees = Vector3(lerpf(_env_f("CAMPITCH", -3.0) + pitch_bias, ARENA_PITCH, _arena), 0, 0)
	if street_t > 0.0 and target:
		global_position = global_position.lerp(target.global_position + STREET_OFFSET + s, street_t)
		rotation_degrees.x = lerpf(rotation_degrees.x, STREET_PITCH, street_t)
		view_yaw = street_yaw * street_t
	if view_yaw != 0.0 and target:
		var pivot := target.global_position
		global_position = pivot + (global_position - pivot).rotated(Vector3.UP, view_yaw)
		quaternion = Quaternion(Vector3.UP, view_yaw) * quaternion

func start_turn() -> void:
	turning = true
	turn_elapsed = 0.0
	target.locked = true
	target.velocity = Vector3.ZERO
	target.global_position = Vector3(Part2.JUNCTION_X, target.global_position.y, 0)
	focus_active = false
	_focus = 0.0
	_shake = 0.0
	_turn_from = Vector2(_x, _y)

func preview_turn(fraction: float) -> void:
	start_turn()
	_turn_shot = true
	_turn_from = Vector2(target.global_position.x, target.global_position.y + height)
	_x = _turn_from.x
	_y = _turn_from.y
	turn_elapsed = clampf(fraction, 0.0, 1.0) * TURN_SECONDS
	view_yaw = PI * 0.5 * smoothstep(0.0, 1.0, fraction)
	_apply()

func _finish_turn() -> void:
	var before := unproject_position(target.global_position + Vector3.UP)
	var junction_a := Part2.root.find_child("JunctionA", true, false) as Node3D
	var junction_b := Part2.root.find_child("JunctionB", true, false) as Node3D
	var samples := [Vector3(-20, 0, -20), Vector3(20, 0, -20), Vector3(0, 3, -5), Vector3(10, 0, 10)]
	var projected: Array[Vector2] = []
	for sample in samples:
		projected.append(unproject_position(junction_a.to_global(sample)))
	# All mutations are synchronous: no frame can see a B player with an A camera.
	target.global_position.x += Part2.FRAME_B_X
	target.global_position.z = 0.0
	target.velocity = Vector3.ZERO
	Part2.set_frame_b(true)
	view_yaw = 0.0
	turning = false
	turn_finished = true
	snap()
	swap_screen_error = before.distance_to(unproject_position(target.global_position + Vector3.UP))
	for i in samples.size():
		swap_scenery_error = maxf(swap_scenery_error, projected[i].distance_to(unproject_position(junction_b.to_global(samples[i]))))
	target.reset_physics_interpolation()
	target.locked = false
	if TURN_FADE:
		_fade_time = 0.0

func _set_fade(amount: float) -> void:
	if not TURN_FADE:
		return
	if _fade_rect == null:
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		_fade_rect = ColorRect.new()
		_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_fade_rect)
	_fade_rect.color = Color(0, 0, 0, clampf(amount, 0.0, 1.0))
