class_name Npc
extends StaticBody3D
# Villager. Never moves: armed ones pop out of a window / from behind a
# barricade, fire at robots in range and duck again; unarmed ones just hide.

const SHOT_DAMAGE := 7
const RANGE := 15.0
const MAX_HEALTH := 30

var model_name := "villager_cap"
var armed := true
var mode := "cover"   # "window" (pops in/out of view) or "cover" (ducks behind a barricade)
var health := MAX_HEALTH
var dead := false
var facing := 1
var dormant := false

var _model: Node3D
var _gun_pivot: Node3D
var _state := "idle"
var _timer := randf_range(0.2, 1.5)
var _shots_left := 0
var _target: Enemy = null
var _scan_in := randf() * 0.4
var _aim_dir := Vector2.RIGHT
var _duck := 0.0   # 0 = up, 1 = fully hidden

func setup(model: String, is_armed: bool, post_mode: String, face := 1) -> void:
	model_name = model
	armed = is_armed
	mode = post_mode
	facing = face

func _ready() -> void:
	add_to_group("npc")
	collision_layer = 8
	collision_mask = 0
	Game.npcs_total += 1
	Game.npcs_alive += 1
	_model = Art.model(model_name)
	if _model == null:
		_model = Node3D.new()
	add_child(_model)
	_model.scale.x = float(facing)
	_gun_pivot = _model.get_node_or_null("GunPivot") as Node3D
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.8, 1.5, 0.8)
	cs.shape = b
	cs.position.y = 0.75
	add_child(cs)
	_set_duck(0.0 if mode == "window" or mode == "stand" else 0.4)

func can_be_hit() -> bool:
	return not dead and not dormant and _duck < 0.6

# Waiting for phase 2: invisible, untargetable and idle.
func set_dormant(on: bool) -> void:
	dormant = on
	visible = not on
	set_physics_process(not on)
	collision_layer = 0 if on else 8
	if on:
		remove_from_group("npc")
	else:
		add_to_group("npc")

func _set_duck(v: float) -> void:
	_duck = v
	if mode == "window":
		_model.visible = v < 0.5
		_model.position.y = 0.0
	else:
		_model.position.y = -0.95 * v

func _physics_process(delta: float) -> void:
	if dead:
		return
	if mode == "stand":
		_model.scale.x = float(facing)
		return
	_timer -= delta
	_scan_in -= delta
	if _scan_in <= 0.0:
		_scan_in = 0.3
		_target = _find_target()
	var threatened := _target != null
	if armed:
		_armed_logic(delta, threatened)
	else:
		_civilian_logic(delta, threatened)
	if _gun_pivot:
		_gun_pivot.rotation.z = atan2(_aim_dir.y, absf(_aim_dir.x))
	_model.scale.x = float(facing)

func _find_target() -> Enemy:
	var best: Enemy = null
	var best_d := RANGE
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead:
			continue
		var dx := e.global_position.x - global_position.x
		var dy := e.global_position.y - global_position.y
		var d := Vector2(dx, dy).length()
		if d < best_d and absf(dy) < 7.0:
			if absf(dx) > 0.4 and not _ray_clear(e):
				continue
			best_d = d
			best = e
	return best

func _ray_clear(e: Enemy) -> bool:
	var from := global_position + Vector3(0, 1.1, 0)
	var to := Vector3(e.global_position.x, e.aim_point().y, global_position.z)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _armed_logic(delta: float, threatened: bool) -> void:
	match _state:
		"idle":
			_set_duck(lerpf(_duck, 0.0 if mode == "window" else 0.35, delta * 6.0))
			if threatened and _timer <= 0.0:
				_state = "peek"
				_timer = 0.35
				_shots_left = 2
		"peek":
			_set_duck(lerpf(_duck, 0.0, delta * 14.0))
			if _target and is_instance_valid(_target) and not _target.dead:
				var d := _target.aim_point() - (global_position + Vector3(0, 1.1, 0))
				_aim_dir = Vector2(d.x, d.y).normalized()
				if absf(d.x) > 0.1:
					facing = 1 if d.x > 0.0 else -1
			if _timer <= 0.0:
				if _target and is_instance_valid(_target) and not _target.dead:
					_fire()
					_shots_left -= 1
					_timer = 0.55
				else:
					_shots_left = 0
				if _shots_left <= 0 or _target == null:
					_state = "duck"
					_timer = randf_range(0.9, 1.7)
		"duck":
			_set_duck(lerpf(_duck, 1.0, delta * 16.0))
			if _timer <= 0.0:
				_state = "idle"
				_timer = randf_range(0.1, 0.5)

func _civilian_logic(delta: float, threatened: bool) -> void:
	if threatened:
		_set_duck(lerpf(_duck, 1.0, delta * 8.0))
		if _timer <= 0.0:
			_timer = randf_range(3.0, 5.0)
			_state = "peek"
	else:
		_set_duck(lerpf(_duck, 0.0 if mode == "window" else 0.3, delta * 4.0))
		_timer = 1.0
	if _state == "peek":
		_set_duck(lerpf(_duck, 0.2, delta * 10.0))
		if _timer < 2.6:
			_state = "idle"

func _fire() -> void:
	var from := global_position + Vector3(0, 1.1, 0)
	if _gun_pivot:
		from = _gun_pivot.global_position
	var aim := _target.aim_point()
	aim.z = from.z
	var err := Vector3(randf_range(-0.55, 0.55), randf_range(-0.45, 0.45), 0.0)
	var dir := ((aim + err) - from).normalized()
	var end := from + dir * (RANGE + 3.0)
	# hit test against the target's circle
	var to_t := aim - from
	var along := to_t.dot(dir)
	var perp := (to_t - dir * along).length()
	var hit := along > 0.0 and perp < 0.65
	if hit and is_instance_valid(_target):
		end = from + dir * along
		_target.take_damage(SHOT_DAMAGE)
	var muzzle := from + dir * 1.0
	Fx.tracer(muzzle, end, Color(1.0, 0.9, 0.6), 0.035, 0.12)
	Fx.burst(muzzle, Color(0.9, 0.9, 0.95), 4, 1.2, 0.08, 0.5, -0.5)
	Sfx.play_at("npc_shot", global_position.x, -4.0)

func take_damage(amount: int, _kind := "") -> void:
	if dead:
		return
	health -= amount
	Fx.burst(global_position + Vector3(0, 0.9, 0), Color(1, 0.4, 0.3), 6, 3.0, 0.06, 0.3)
	if health <= 0:
		_die()
	elif armed:
		_state = "duck"
		_timer = 1.0

func _die() -> void:
	dead = true
	remove_from_group("npc")
	Game.npcs_alive -= 1
	Sfx.play_at("hurt", global_position.x, -4.0, 1.2)
	Fx.burst(global_position + Vector3(0, 0.9, 0), Color(1, 0.6, 0.5), 12, 4.0, 0.08, 0.5)
	var tw := create_tween()
	tw.tween_property(_model, "rotation:z", -PI / 2.0, 0.4)
	tw.parallel().tween_property(_model, "scale", Vector3(0.01, 0.01, 0.01), 0.6)
	tw.tween_callback(func(): _model.visible = false)
	Game.say("Ztratili jsme souseda!", 1.8)
