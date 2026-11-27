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
const PANIC_MESH := false      # the rigid Tripo sprint pose cannot walk: the crowd uses the animated villager models
var _speed := randf_range(3.4, 4.4)      # they RUN from one part of the square to the other (Rich: people on the square run, not stroll)
var _dir := 1.0 if randf() < 0.5 else -1.0      # the crowd streams along the square: east or west
var _lane := randf_range(Square.ZB + 7.0, Square.ZF - 2.0)
var _t := randf() * 10.0
var _say_in := randf_range(1.0, 5.0)
var _repath_in := 0.0
var _leaving := false
var _cur := 0.0
var _arm: Node3D
var _rest_arm: Node3D
var _panic_mesh := false      # Tripo sprint pose: a single rigid mesh, only bobbing and leaning
var _rig: HumanRig             # skinned villager (default; --no-rig-villager for the rigid parts)
var _step_in := randf_range(0.0, 0.5)
var _bubble_open := false
var _down := 0.0            # >0: lying on the ground (seconds left)
var _down_total := 1.0
var _stumble := 0.0         # >0: stumbling (slowed, tilted)
var _hiding := false        # running for the door of a building; disappears there
var _shock_cool := 0.0      # a person drops at most once per ~4 s, so a barrage does not keep the whole crowd flat
var _was_down := false
var _was_stumbled := false
const SHOCK_R := 9.0
const HIDE_CHANCE := 0.2
const STUMBLE_CHANCE := 0.15

# An impact or an explosion at `pos`: everyone close drops flat, a few stumble, a few run for the building.
static func shock(tree: SceneTree, pos: Vector3, radius := SHOCK_R) -> void:
	if tree == null:
		return
	for c in tree.get_nodes_in_group("crowd"):
		if c is CrowdPerson:
			(c as CrowdPerson)._on_shock(pos, radius)

func _on_shock(pos: Vector3, radius: float) -> void:
	if _leaving or _hiding or _down > 0.0 or _shock_cool > 0.0:
		return
	var d := Vector2(global_position.x - pos.x, global_position.z - pos.z).length()
	if d > radius:
		return
	_shock_cool = 4.0
	var r := randf()
	if r < HIDE_CHANCE:
		_hiding = true
		_repath_in = 0.0
		_say_in = 0.0
		_scream()
	elif r < HIDE_CHANCE + STUMBLE_CHANCE:
		_stumble = randf_range(0.8, 1.3)
		_was_stumbled = true
	else:
		_down_total = randf_range(1.6, 3.0)
		_down = _down_total
		_was_down = true
		_scream()

func is_down() -> bool:
	return _down > 0.0

func is_hiding() -> bool:
	return _hiding

static func spawn_group(parent: Node, count: int) -> void:
	for k in count:
		var p := CrowdPerson.new()
		var sp: Vector3 = Square.SPAWNS[randi() % Square.SPAWNS.size()]
		p.position = Vector3(sp.x + randf_range(-1.5, 1.5), 0.0, sp.z + randf_range(-1.0, 1.0))
		parent.add_child(p)

func _ready() -> void:
	add_to_group("crowd")
	var pick: String = MODELS[randi() % MODELS.size()]
	if not "--no-rig-villager" in OS.get_cmdline_user_args() and Art.TRIPO_PROPS.has(pick + "_rig"):
		_model = Art.model(pick + "_rig", false)      # skinned: a real run with the arms thrown up (HumanRig), not a bobbing statue
		_rig = HumanRig.attach_human(_model) if _model else null
		if _rig:
			for m in _model.find_children("*", "GeometryInstance3D", true, false):
				(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_model)
			_loco = Locomotion.new(_model, "panic")
			return
	_panic_mesh = PANIC_MESH and Art.has_tripo_carrier(pick + "_panic")
	_model = Art.model(pick + "_panic" if _panic_mesh else pick, false)      # no outline pass: halves the draw calls of a crowd
	if _model == null:
		_model = Node3D.new()
	var gp := _model.get_node_or_null("GunPivot") as Node3D
	if gp:
		gp.visible = false      # they dropped everything
	Art.set_civilian_pose(_model, true)
	_rest_arm = _model.get_node_or_null("RestArm") as Node3D
	_arm = _model.get_node_or_null("ArmB") as Node3D
	if _panic_mesh:
		for m in _model.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_model)
		_loco = Locomotion.new(_model, "villager")
		return
	Art.merge_static(_model, [_arm, _rest_arm, _model.get_node_or_null("LegL"), _model.get_node_or_null("LegR"), gp])      # ~100 surfaces -> ~16
	for m in _model.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # draw-call budget: the crowd is small and fast, no shadow pass
	add_child(_model)
	_loco = Locomotion.new(_model, "villager")

# The door is open: run to the nearest way out and disappear.
func leave() -> void:
	_leaving = true
	_repath_in = 0.0

func _exit_tree() -> void:
	if _bubble_open:      # the tween dies with the node: give the slot back
		_bubble_open = false
		bubbles = maxi(bubbles - 1, 0)

func _physics_process(delta: float) -> void:
	_t += delta
	_shock_cool = maxf(_shock_cool - delta, 0.0)
	if _down > 0.0:
		_lie(delta)
		return
	_stumble = maxf(_stumble - delta, 0.0)
	_model.rotation.x = lerpf(_model.rotation.x, 0.0, minf(delta * 8.0, 1.0))
	_model.position.y = lerpf(_model.position.y, 0.0, minf(delta * 8.0, 1.0))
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
	var want := dir * _speed * (1.45 if (_leaving or _hiding) else 1.0) * (1.0 + 0.1 * sin(_t * 3.0)) * (0.35 if _stumble > 0.0 else 1.0)
	if _stumble > 0.0:
		_model.rotation.x = sin(_t * 18.0) * 0.35
		want += Vector3(-dir.z, 0.0, dir.x) * sin(_t * 14.0) * 1.5
	global_position += want * delta
	global_position.y = 0.0
	_cur = lerpf(_cur, want.length() if moving else 0.0, minf(delta * 6.0, 1.0))
	if _panic_mesh:      # rigid sprint pose: hop with the stride, lean into the run, a little shake of the shoulders
		var hop := absf(sin(_t * 9.0)) * 0.07 * clampf(_cur / _speed, 0.0, 1.0)
		_model.position.y = lerpf(_model.position.y, hop, minf(delta * 20.0, 1.0))
		_model.rotation.z = lerpf(_model.rotation.z, -0.10 * clampf(_cur / _speed, 0.0, 1.0) + sin(_t * 9.0) * 0.04, minf(delta * 10.0, 1.0))
	elif _rig:
		_loco.update(delta, _cur, true, 0.0)
		var fl := 0.45 + 0.55 * clampf(_cur / maxf(_speed, 0.1), 0.0, 1.0)
		_rig.gesture = [2.3 + sin(_t * 11.0) * 0.5 * fl, 2.1 + sin(_t * 11.0 + 0.7) * 0.45 * fl]      # both arms up and flailing
		_rig.update(delta, _loco)
		_model.position.y = _loco.body_y
	else:
		_loco.update(delta, _cur, true, 0.0)
		_loco.apply(1.0)
	if moving:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-dir.z, dir.x), minf(delta * 9.0, 1.0))
	var run := true      # arms up and flailing the whole time: the whole crowd is running for its life
	var flail := 0.45 + 0.55 * clampf(_cur / maxf(_speed, 0.1), 0.0, 1.0)      # stopped on the path the arms stay up but wave less
	if _arm and (run or _panic_mesh):      # arms are thrown up only when running for cover
		_arm.rotation.z = 2.4 + sin(_t * 11.0) * 0.5 * flail
	if _rest_arm and (run or _panic_mesh):
		_rest_arm.rotation.z = -2.2 + sin(_t * 11.0 + 0.7) * 0.45 * flail
	if moving:
		_step_in -= delta
		if _step_in <= 0.0:
			_step_in = 0.9 / _speed * 2.6 * randf_range(0.9, 1.2)
			_footstep()
	_say_in -= delta
	if _say_in <= 0.0:
		_say_in = randf_range(3.0, 8.0)
		if not _leaving and bubbles < MAX_BUBBLES and _bubble_in_view():
			_shout(LINES[randi() % LINES.size()])
			_scream()
	if (_leaving or _hiding) and _i >= _path.size() - 1:      # arrived (an empty path counts: nothing to walk)
		queue_free()

# Flat on the ground for a while, then up again and back to running.
func _lie(delta: float) -> void:
	_down -= delta
	var k := clampf(minf(_down_total - _down, _down) / 0.25, 0.0, 1.0)      # quick drop, quick getting up
	_model.rotation.x = lerpf(_model.rotation.x, -1.45 * k, minf(delta * 14.0, 1.0))
	_model.position.y = lerpf(_model.position.y, 0.25 * k, minf(delta * 14.0, 1.0))
	if _arm:
		_arm.rotation.z = 0.3
	_cur = 0.0
	if _down <= 0.0:
		_repath_in = 0.0

# Where to run: a random walkable point that is far from the aliens (and not too close to where we stand), or out of the square once the fight is over.
func _new_path() -> void:
	var map := get_world_3d().navigation_map
	var target := global_position
	if _hiding:
		target = Square.DOOR + Vector3(0, -Square.DOOR.y, 2.0)
	elif _leaving:
		var best := 1e9
		for sp in Square.SPAWNS:
			var d := global_position.distance_to(sp)
			if d < best:
				best = d
				target = sp
	elif not _hiding:
		# stream across the square: toward the far side in my lane, turn around there (back and forth, no random zig-zag)
		if absf(global_position.x - (Square.X1 - 3.0 if _dir > 0.0 else Square.X0 + 3.0)) < 3.0:
			_dir = -_dir
		target = Vector3(Square.X1 - 3.0 if _dir > 0.0 else Square.X0 + 3.0, 0.0, _lane + randf_range(-1.5, 1.5))
		target = NavigationServer3D.map_get_closest_point(map, target)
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
	_repath_in = randf_range(6.0, 10.0)
	if _path.size() < 2 and (_leaving or _hiding):
		_i = _path.size()      # no way there: let the arrival check remove the person instead of re-planning every frame
		_repath_in = 100.0     # prevent re-planning every frame

# A shout is only worth making when its bubble lands well inside the picture (the square is wide, most of the crowd is off screen).
func _bubble_in_view() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var at := global_position + Vector3(0, 2.9, 0)
	if cam.is_position_behind(at):
		return false
	var size := get_viewport().get_visible_rect().size
	var p := cam.unproject_position(at)
	return p.x > size.x * 0.15 and p.x < size.x * 0.85 and p.y > size.y * 0.12 and p.y < size.y * 0.85

func _shout(text: String) -> void:
	bubbles += 1
	_bubble_open = true
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.0075
	l.width = 420.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.outline_size = 10
	l.modulate = Color(1.0, 0.95, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 2.4, 0)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", 2.9, 1.5)
	tw.tween_callback(func():
		if _bubble_open:
			_bubble_open = false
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
