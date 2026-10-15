class_name CrowdPerson
extends Node3D
# A panicking townsperson on the square (milestone 6): flees from the aliens, arms flailing, zig-zagging along the baked navigation mesh and screaming now and then.
# Not a target and not a neighbour (no hp, no collisions); when the door of the Central Committee opens the crowd runs off into the streets.

const MODELS := ["villager_cap", "villager_scarf", "villager_old", "villager_m3", "villager_f2", "villager_f3"]
const LINES := ["Aaaaa!", "Utíkejte!", "Jsou tady!", "Maminko!", "Pomoc!", "Kam to běžíte?!", "Zachraň se, kdo můžeš!", "Já chci domů!", "Ne, ne, ne!", "To je konec míru!"]
const MAX_BUBBLES := 2
static var bubbles := 0
const MAX_STEPS := 3        # footsteps allowed per physics tick bucket (shared by the whole crowd)
static var _steps_frame := -1
static var _steps_left := 0
static var _scream_cool := 0.0

var _model: Node3D
var _loco: Locomotion
var _path := PackedVector3Array()
var _i := 0
var _speed := randf_range(4.2, 5.6)
var _t := randf() * 10.0
var _say_in := randf_range(1.0, 5.0)
var _repath_in := 0.0
var _leaving := false
var _cur := 0.0
var _arm: Node3D
var _step_in := randf_range(0.0, 0.5)

static func spawn_group(parent: Node, count: int) -> void:
	for k in count:
		var p := CrowdPerson.new()
		var sp: Vector3 = Square.SPAWNS[randi() % Square.SPAWNS.size()]
		p.position = Vector3(sp.x + randf_range(-1.5, 1.5), 0.0, sp.z + randf_range(-1.0, 1.0))
		parent.add_child(p)

func _ready() -> void:
	add_to_group("crowd")
	_model = Art.model(MODELS[randi() % MODELS.size()], false)      # no outline pass: halves the draw calls of a crowd
	if _model == null:
		_model = Node3D.new()
	var gp := _model.get_node_or_null("GunPivot") as Node3D
	if gp:
		gp.visible = false      # they dropped everything
	_arm = _model.get_node_or_null("ArmB") as Node3D
	Art.merge_static(_model, [_arm, _model.get_node_or_null("LegL"), _model.get_node_or_null("LegR"), gp])      # ~100 surfaces -> ~16
	for m in _model.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # draw-call budget: the crowd is small and fast, no shadow pass
	add_child(_model)
	_loco = Locomotion.new(_model, "villager")

# The door is open: run to the nearest way out and disappear.
func leave() -> void:
	_leaving = true
	_repath_in = 0.0

func _physics_process(delta: float) -> void:
	_t += delta
	_repath_in -= delta
	if _repath_in <= 0.0 or _i >= _path.size():
		_new_path()
	var dir := Vector3.ZERO
	var moving := false
	if _i < _path.size():
		var to := _path[_i] - global_position
		to.y = 0.0
		if to.length() < 0.6:
			_i += 1
		else:
			dir = to.normalized()
			moving = true
	var want := dir * _speed * (1.0 + 0.15 * sin(_t * 3.0))
	global_position += want * delta
	global_position.y = 0.0
	_cur = lerpf(_cur, _speed if moving else 0.0, minf(delta * 6.0, 1.0))
	_loco.update(delta, _cur, true, 0.0)
	_loco.apply(1.0)
	if moving:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-dir.z, dir.x), minf(delta * 9.0, 1.0))
	if _arm:      # the one arm these models have is thrown up in the air, flailing
		_arm.rotation.z = 2.4 + sin(_t * 11.0) * 0.5
	if moving:
		_step_in -= delta
		if _step_in <= 0.0:
			_step_in = 0.9 / _speed * 2.6 * randf_range(0.9, 1.2)
			_footstep()
	_say_in -= delta
	if _say_in <= 0.0:
		_say_in = randf_range(3.0, 8.0)
		if not _leaving and bubbles < MAX_BUBBLES:
			_shout(LINES[randi() % LINES.size()])
			_scream()
	if _leaving and _i >= _path.size() - 1 and _path.size() > 0:
		queue_free()

# Where to run: a random walkable point that is far from the aliens (and not too close to where we stand), or out of the square once the fight is over.
func _new_path() -> void:
	var map := get_world_3d().navigation_map
	var target := global_position
	if _leaving:
		var best := 1e9
		for sp in Square.SPAWNS:
			var d := global_position.distance_to(sp)
			if d < best:
				best = d
				target = sp
	else:
		var enemies := get_tree().get_nodes_in_group("enemy")
		var best_score := -1e9
		for k in 6:
			var pt := NavigationServer3D.map_get_random_point(map, 1, true)
			if pt.x < Square.X0 + 2.0 or pt.x > Square.X1 - 2.0 or pt.z < Square.ZB + 6.0 or pt.z > Square.ZF - 1.0:
				continue
			var near := 1e9
			for e in enemies:
				near = minf(near, (e as Node3D).global_position.distance_to(pt))
			var dist := global_position.distance_to(pt)
			var score := minf(near, 25.0) + (dist if dist < 22.0 else 44.0 - dist) * 0.3 - (30.0 if dist < 5.0 else 0.0)
			if score > best_score:
				best_score = score
				target = pt
	_path = NavigationServer3D.map_get_path(map, global_position, target, true)
	_i = 1
	_repath_in = randf_range(2.5, 6.0)

func _shout(text: String) -> void:
	bubbles += 1
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.006
	l.outline_size = 10
	l.modulate = Color(1.0, 0.95, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 2.4, 0)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", 2.9, 1.5)
	tw.tween_callback(func():
		bubbles -= 1
		l.queue_free())

# Sparse crowd audio: only ~1 in 3 steps sounds, at most MAX_STEPS per frame, and only nearby (Sfx.play_at attenuates by distance).
func _footstep() -> void:
	if randf() > 0.33:
		return
	var f := Engine.get_physics_frames()
	if f != _steps_frame:
		_steps_frame = f
		_steps_left = MAX_STEPS
	if _steps_left <= 0:
		return
	_steps_left -= 1
	Sfx.play_at("crowd_step", global_position.x, -14.0, randf_range(0.85, 1.15))

# At most one scream per ~1.2 s across the whole crowd, tied to the speech bubble.
func _scream() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _scream_cool:
		return
	_scream_cool = now + 1.2
	Sfx.play_at("crowd_scream%d" % (1 + randi() % 3), global_position.x, -10.0, randf_range(0.9, 1.15))
