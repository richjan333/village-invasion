class_name Enemy
extends CharacterBody3D
# Alien machines: runner (melee rusher), heavy (slow, burst-firing walker) and
# drone (flying sniper). They go for the nearest of the hero and the villagers.

const GRAVITY := 22.0
const LANE_Z := 3.7        # the road, in front of the cars (Level.LANE_Z): the aliens only look like they walk there, the body stays on the hero's plane
const LANE_FAR := 6.0      # farther than this from the target they stay on the road, closer they step up onto the pavement and meet the hero in z = 0
const LANE_NEAR := 1.6

const KINDS := {
	"runner": {"hp": 24, "speed": 4.2, "model": "runner", "radius": 0.38, "height": 1.5, "flying": false,
		"melee": 6, "melee_cd": 1.0, "jump": 7.6},
	"heavy": {"hp": 70, "speed": 1.5, "model": "heavy", "radius": 0.6, "height": 2.4, "flying": false,
		"ranged": true, "cd": 3.4, "range": 15.0, "dmg": 8, "burst": 3, "jump": 0.0},
	"drone": {"hp": 20, "speed": 3.4, "model": "drone", "radius": 0.55, "height": 0.8, "flying": true,
		"ranged": true, "cd": 2.6, "range": 11.0, "dmg": 6, "burst": 1},
}

var kind := "runner"
var cfg: Dictionary
var hp := 24
var dead := false
var target: Node3D = null
var _model: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _cannon: Node3D
var _spin: Node3D
var _t := randf() * 10.0
var _retarget_in := 0.0
var _attack_cd := 0.8
var _burst_left := 0
var _burst_cd := 0.0
var _telegraph := 0.0
var _lane := randf_range(-0.7, 0.7)
var _speed_mul := randf_range(0.9, 1.12)
var _anim := 0.0
var _flash := 0.0
var _smoke_cd := 0.0       # countdowns for the damage smoke / sparks (no Timers)
var _spark_cd := 0.0
var _broke_50 := false     # the 50 % / 25 % hit effects fire once
var _broke_25 := false
var _vz := LANE_Z          # drawn depth of the model (0 = the hero's plane)
var arena := false         # on the square: free movement in X and Z toward the hero, from every side
var _orbit := 1.0 if randf() < 0.5 else -1.0

func setup(kind_name: String) -> void:
	kind = kind_name
	cfg = KINDS[kind]
	hp = cfg.hp

func _ready() -> void:
	if cfg.is_empty():
		setup(kind)
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1
	axis_lock_linear_z = not arena
	if arena:
		_vz = 0.0
	var cs := CollisionShape3D.new()
	if kind == "heavy":
		var b := BoxShape3D.new()
		b.size = Vector3(1.0, cfg.height, 1.0)
		cs.shape = b
		cs.position.y = cfg.height / 2.0
	elif kind == "drone":
		var s := SphereShape3D.new()
		s.radius = cfg.radius
		cs.shape = s
	else:
		var c := CapsuleShape3D.new()
		c.radius = cfg.radius
		c.height = cfg.height
		cs.shape = c
		cs.position.y = cfg.height / 2.0
	add_child(cs)
	_model = Art.model(cfg.model)
	if _model == null:
		_model = Node3D.new()
	add_child(_model)
	_leg_l = _model.get_node_or_null("LegL") as Node3D
	_leg_r = _model.get_node_or_null("LegR") as Node3D
	_arm_l = _model.get_node_or_null("ArmL") as Node3D
	_arm_r = _model.get_node_or_null("ArmR") as Node3D
	_cannon = _model.get_node_or_null("Cannon") as Node3D
	_spin = _model.get_node_or_null("Spin") as Node3D

# Where the enemy is drawn (aim_point() is its spot on the hero's plane, which hits and neighbours' aiming use).
func visual_point() -> Vector3:
	return aim_point() + Vector3(0, 0, _vz)

func aim_point() -> Vector3:
	return global_position + Vector3(0, cfg.height * 0.5 if not cfg.flying else 0.0, 0)

# How much health is left, 0..1.
func _damage_frac() -> float:
	if cfg.hp <= 0:
		return 0.0
	return clampf(float(hp) / float(cfg.hp), 0.0, 1.0)

# Wounded aliens limp: below half health they move slower and the drone sags.
func _speed_mul_damage() -> float:
	if _damage_frac() >= 0.5:
		return 1.0
	match kind:
		"runner":
			return 0.75
		"heavy":
			return 0.85
	return 1.0

# The drone drops smoothly as it is shot up (0 healthy, 1 at a quarter health).
func _drone_sag() -> float:
	return smoothstep(0.5, 0.25, _damage_frac()) if cfg.flying else 0.0

# Smoke while badly hurt, sparks once it is nearly gone.
func _damage_fx(delta: float) -> void:
	var frac := _damage_frac()
	if frac >= 0.5:
		return
	_smoke_cd -= delta
	if _smoke_cd <= 0.0:
		_smoke_cd = 0.12
		Fx.burst(visual_point() + Vector3(0, 0.3, 0), Color(0.55, 0.55, 0.6), 4, 1.5, 0.2, 1.2, -1.5)
	if frac < 0.25:
		_spark_cd -= delta
		if _spark_cd <= 0.0:
			_spark_cd = 0.5
			Fx.burst(visual_point(), Color(1.0, 0.85, 0.3), 4, 6.5, 0.04, 0.3, 2.0)

# Bigger spark shower when the alien crosses the 50 % / 25 % marks.
func _break_fx() -> void:
	Fx.burst(visual_point(), Color(1.0, 0.85, 0.3), 8, 5.0, 0.05, 0.4)
	Sfx.play_at("zap", global_position.x, -8.0, 0.6)
	if _loco:
		_loco.flinch(1.0)

func _physics_process(delta: float) -> void:
	if dead:
		return
	_damage_fx(delta)
	_t += delta
	_attack_cd -= delta
	_burst_cd -= delta
	_retarget_in -= delta
	if _retarget_in <= 0.0:
		_pick_target()
		_retarget_in = 0.5
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			Art.set_flash(_model, 0.0)
	if arena:
		_arena_think(delta)
		return
	var dx := 0.0
	var tpos := global_position
	if target and is_instance_valid(target):
		tpos = target.global_position + Vector3(_lane, 0, 0)
		if absf(tpos.x - global_position.x) < 2.5 and not cfg.get("ranged", false):
			tpos.x = target.global_position.x      # the final approach goes straight at the target, the lane offset only spreads a pack out
		dx = tpos.x - global_position.x
	if cfg.flying:
		_fly(delta, tpos, dx)
	else:
		_walk(delta, tpos, dx)
	if absf(dx) > 0.25:
		_face = 1.0 if dx > 0.0 else -1.0
		if cfg.flying:
			_model.scale.x = _face
	global_position.z = 0.0
	var want_z := LANE_Z
	if target and is_instance_valid(target):
		want_z = LANE_Z * smoothstep(LANE_NEAR, LANE_FAR, absf(dx))
	_vz = lerpf(_vz, want_z, minf(delta * 3.0, 1.0))
	_model.position.z = _vz
	if cfg.get("ranged", false):
		# ranged ones turn their gun toward the target's depth
		var yaw := -signf(_model.scale.x) * atan2(_vz, maxf(absf(dx), 2.0)) if target else 0.0
		_model.rotation.y = lerp_angle(_model.rotation.y, yaw, minf(delta * 8.0, 1.0))
	if _burst_left > 0 and _burst_cd <= 0.0:
		_fire_projectile()
		_burst_left -= 1
		_burst_cd = 0.28

func _pick_target() -> void:
	var best: Node3D = null
	var best_d := INF
	var pl := Game.player as Player
	if pl and pl.is_alive():
		best = pl
		best_d = absf(pl.global_position.x - global_position.x) * 0.85
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as Npc
		if npc == null or not npc.can_be_hit():
			continue
		var d := absf(npc.global_position.x - global_position.x)
		if d < best_d:
			best_d = d
			best = npc
	target = best

func _walk(delta: float, tpos: Vector3, dx: float) -> void:
	var speed: float = cfg.speed * _speed_mul * _speed_mul_damage()
	var stop_at := 1.05
	if cfg.get("ranged", false):
		stop_at = cfg.range * 0.6
	var dir := 0.0
	if target and absf(dx) > stop_at:
		dir = signf(dx)
	velocity.x = move_toward(velocity.x, dir * speed, 30.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
		var step_up: bool = target != null and (tpos.y - global_position.y) > 0.8 and absf(dx) < 3.5
		if cfg.jump > 0.0 and ((is_on_wall() and dir != 0.0) or step_up):
			velocity.y = cfg.jump
	move_and_slide()
	# attacks
	if target and cfg.get("melee", 0) > 0:
		var dy: float = absf(target.global_position.y - global_position.y)
		if absf(dx) < 1.15 and dy < 1.8 and _attack_cd <= 0.0:
			_attack_cd = cfg.melee_cd
			if _loco:
				_loco.lunge(1.0)
			if target.has_method("take_damage"):
				target.take_damage(cfg.melee, "melee")
			Fx.burst(target.global_position + Vector3(0, 0.8, 0), Color(1, 0.4, 0.3), 6, 3.0, 0.06, 0.25)
			Sfx.play_at("hit", global_position.x, -4.0, 0.8)
	elif target and cfg.get("ranged", false):
		if absf(dx) < cfg.range and _attack_cd <= 0.0 and _burst_left == 0 and _clear_shot(tpos):
			_attack_cd = cfg.cd
			_burst_left = cfg.burst
			_burst_cd = 0.0
	_animate_walk(delta)

func _fly(delta: float, tpos: Vector3, dx: float) -> void:
	var want := Vector3.ZERO
	var hover_y := tpos.y + 3.4 + sin(_t * 2.0) * 0.4 - 0.5 * _drone_sag()      # a shot-up drone sinks lower
	if target:
		var ax := absf(dx)
		if ax > 7.0:
			want.x = signf(dx)
		elif ax < 4.0:
			want.x = -signf(dx) * 0.6
		want.y = clampf((hover_y - global_position.y) * 1.5, -2.5, 2.5)
	var smul := _speed_mul_damage()
	velocity = velocity.lerp(Vector3(want.x * cfg.speed * _speed_mul * smul, want.y * cfg.speed * 0.5 * smul, 0), 4.0 * delta)
	move_and_slide()
	if _spin:
		_spin.rotation.y += delta * 25.0
	_model.rotation.z = clampf(velocity.x * 0.04, -0.3, 0.3) * _model.scale.x + sin(_t * 9.0) * 0.12 * _drone_sag()
	if target and _attack_cd <= 0.0 and absf(dx) < cfg.range and _burst_left == 0:
		if _telegraph <= 0.0:
			_telegraph = 0.45
			Sfx.play_at("zap", global_position.x, -12.0, 1.6)
	if _telegraph > 0.0:
		_telegraph -= delta
		_model.scale.y = 1.0 + 0.15 * sin(_t * 60.0)
		if _telegraph <= 0.0:
			_model.scale.y = 1.0
			_attack_cd = cfg.cd
			_burst_left = 1
			_burst_cd = 0.0

func _clear_shot(tpos: Vector3) -> bool:
	var from := global_position + Vector3(0, cfg.height * 0.7, 0)
	var q := PhysicsRayQueryParameters3D.create(from, tpos + Vector3(0, 0.8, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _fire_projectile() -> void:
	if target == null or not is_instance_valid(target):
		return
	var from := global_position + Vector3(0, cfg.height * 0.7 if not cfg.flying else 0.0, 0)
	if kind == "heavy" and _cannon:
		from = _cannon.global_position + Vector3(signf(_model.scale.x) * 1.0, 0, 0)
	var to := target.global_position + Vector3(0, 0.8, 0)
	if arena:
		to = target.global_position + Vector3(0, 0.9, 0)
	else:
		from.z = _vz
		to.z = 0.0
	var dir := (to - from).normalized()
	if kind == "heavy" and _cannon:
		if _cannon_x == INF:
			_cannon_x = _cannon.position.x
		var ctw := create_tween()
		ctw.tween_property(_cannon, "position:x", _cannon_x - 0.3, 0.05)
		ctw.tween_property(_cannon, "position:x", _cannon_x, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if _loco:
			_loco.recoil(0.7)
	var p := Projectile.new()
	p.damage = cfg.dmg
	p.arena = arena
	p.velocity = dir * (9.0 if kind == "heavy" else 8.0)
	p.color = Color(0.3, 0.95, 1.0) if kind == "heavy" else Color(1.0, 0.3, 0.8)
	get_tree().current_scene.add_child(p)
	p.global_position = from
	Sfx.play_at("zap", from.x, -6.0, 0.8 if kind == "heavy" else 1.0)

# ------------------------------------------------------------------ the square: free movement toward the hero

func _arena_think(delta: float) -> void:
	var pl := Game.player as Player
	target = pl if (pl and pl.is_alive()) else null
	var to := Vector3.ZERO
	if target:
		to = target.global_position - global_position
		to.y = 0.0
	var dist := to.length()
	var dirv := to / dist if dist > 0.001 else Vector3.ZERO
	var speed: float = cfg.speed * _speed_mul * _speed_mul_damage()
	var hover := _scan_ahead(dirv) if cfg.flying else 0.0
	if target and (not cfg.flying or hover > DRONE_CEIL):
		dirv = _steer(dirv, delta)      # walkers always route around cover; a drone only when the obstacle is too tall to fly over
	var side := Vector3(-dirv.z, 0.0, dirv.x)
	var want := Vector3.ZERO
	if target:
		match kind:
			"runner":
				if dist > 1.0:
					want = dirv + side * sin(_t * 2.3 + _lane * 4.0) * (0.45 if dist > 3.0 else 0.0)      # weaves while closing in
			"heavy":
				if dist > cfg.range * 0.6:
					want = dirv
			"drone":
				var hold := 6.5
				want = dirv * clampf((dist - hold) * 0.4, -1.0, 1.0) + side * 0.8 * _orbit * (0.0 if _routed else 1.0)      # no strafing while it goes around cover
	if want.length() > 1.0:
		want = want.normalized()
	velocity.x = move_toward(velocity.x, want.x * speed, 30.0 * delta)
	velocity.z = move_toward(velocity.z, want.z * speed, 30.0 * delta)
	if cfg.flying:
		_fly_y = lerpf(_fly_y, (minf(hover + DRONE_CLEAR, DRONE_CEIL + DRONE_CLEAR) if hover > 0.0 and hover <= DRONE_CEIL else 1.35) - 0.5 * _drone_sag(), minf(delta * 2.5, 1.0))
		velocity.y = (_fly_y + sin(_t * 2.0) * 0.15 - global_position.y) * 4.0
		_model.rotation.z = lerpf(_model.rotation.z, clampf(velocity.y * 0.08, -0.35, 0.35) + sin(_t * 9.0) * 0.12 * _drone_sag(), minf(delta * 5.0, 1.0))
		if _spin:
			_spin.rotation.y += delta * 25.0
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if dist > 0.4:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-dirv.z, dirv.x), minf(delta * 10.0, 1.0))
	if target and cfg.get("melee", 0) > 0:
		if dist < 1.2 and _attack_cd <= 0.0:
			_attack_cd = cfg.melee_cd
			if _loco:
				_loco.lunge(1.0)
			target.take_damage(cfg.melee, "melee")
			Fx.burst(target.global_position + Vector3(0, 0.8, 0), Color(1, 0.4, 0.3), 6, 3.0, 0.06, 0.25)
			Sfx.play_at("hit", global_position.x, -4.0, 0.8)
	elif target and cfg.get("ranged", false):
		if cfg.flying:
			if dist < cfg.range and _attack_cd <= 0.0 and _burst_left == 0 and _telegraph <= 0.0:
				_telegraph = 0.45
				Sfx.play_at("zap", global_position.x, -12.0, 1.6)
			if _telegraph > 0.0:
				_telegraph -= delta
				if _telegraph <= 0.0:
					_attack_cd = cfg.cd
					_burst_left = 1
					_burst_cd = 0.0
		elif dist < cfg.range and _attack_cd <= 0.0 and _burst_left == 0 and _arena_clear_shot():
			_attack_cd = cfg.cd
			_burst_left = cfg.burst
			_burst_cd = 0.0
	if _burst_left > 0 and _burst_cd <= 0.0:
		_fire_projectile()
		_burst_left -= 1
		_burst_cd = 0.28
	_animate_walk(delta)

const DRONE_CEIL := 3.2        # cover up to this height is flown over, anything taller is routed around
const DRONE_CLEAR := 1.1       # how far above the top of the cover the drone hovers
var _fly_y := 1.35
var _path := PackedVector3Array()
var _path_in := 0.0
var _path_i := 0
var _routed := false      # this frame the direction comes from the navigation path, not from the straight line

# Height of the tallest cover under the drone and 1.5 / 3.5 m ahead along its heading (0 = open ground).
func _scan_ahead(dirv: Vector3) -> float:
	var heading := Vector3(velocity.x, 0.0, velocity.z)
	heading = heading.normalized() if heading.length() > 0.5 else dirv
	var top := 0.0
	var space := get_world_3d().direct_space_state
	for d in [0.0, 1.5, 3.5]:
		var at: Vector3 = global_position + heading * d
		var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 40.0, at.z), Vector3(at.x, 0.05, at.z), 1)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			top = maxf(top, hit.position.y)
	return top

# Direction to walk toward the target: straight when nothing is in the way, otherwise along the baked navigation path around the cover.
func _steer(dirv: Vector3, delta: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var sp := SphereShape3D.new()
	sp.radius = 0.7      # the line must be free for the whole body, otherwise it catches a corner of the cover
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = sp
	sq.collision_mask = 1
	sq.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, 0.9, 0))
	sq.motion = target.global_position - global_position
	sq.motion.y = 0.0
	var free: Array = space.cast_motion(sq)
	var ray := PhysicsRayQueryParameters3D.create(sq.transform.origin, target.global_position + Vector3(0, 0.9, 0), 1)      # cast_motion reports "free" when the body already touches the cover
	_routed = not ((free[0] >= 1.0 and space.intersect_ray(ray).is_empty()) or global_position.distance_to(target.global_position) < 1.6)
	if not _routed:
		_path = PackedVector3Array()
		return dirv
	_path_in -= delta
	if _path.is_empty() or _path_in <= 0.0:
		_path_in = 0.35
		_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, target.global_position, true)
		_path_i = 1
	while _path_i < _path.size() - 1 and Vector2(_path[_path_i].x - global_position.x, _path[_path_i].z - global_position.z).length() < 0.7:
		_path_i += 1
	if _path_i >= _path.size():
		return dirv
	var step := _path[_path_i] - global_position
	step.y = 0.0
	return step.normalized() if step.length() > 0.05 else dirv

func _arena_clear_shot() -> bool:
	if target == null:
		return false
	var from := global_position + Vector3(0, cfg.height * 0.7, 0)
	var q := PhysicsRayQueryParameters3D.create(from, target.global_position + Vector3(0, 0.9, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

var _loco: Locomotion
var _face := 1.0
var _cannon_x := INF

func _animate_walk(delta: float) -> void:
	if cfg.flying:
		return
	if _loco == null:
		_loco = Locomotion.new(_model, "runner" if kind == "runner" else "heavy")
		_loco.squash = 0.65          # pops up out of the street when it appears
	var sp := Vector2(velocity.x, velocity.z).length()
	var wind := 0.0
	if cfg.get("melee", 0) > 0 and target and is_instance_valid(target):
		var gap := absf(target.global_position.x - global_position.x) if not arena else Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()
		wind = 1.0 if (gap < 2.4 and _attack_cd < 0.3) else 0.0      # anticipation before the strike
	_loco.windup = lerpf(_loco.windup, wind, minf(delta * 14.0, 1.0))
	_loco.update(delta, sp, is_on_floor(), velocity.y)
	_loco.apply(1.0 if arena else _face)
	if _loco.step_side >= 0 and sp > 1.0:
		var heavy := kind == "heavy"
		Fx.burst(global_position + Vector3(0, 0.05, 0), Color(0.7, 0.6, 0.5), 4 if heavy else 2, 1.8 if heavy else 1.0, 0.07 if heavy else 0.05, 0.35, 3.0)
		if heavy:
			var pl := Game.player as Node3D
			if pl and absf(pl.global_position.x - global_position.x) < 12.0:
				Game.add_shake(0.07)
			Sfx.play_at("hit", global_position.x, -12.0, 0.5)

func take_damage(amount: int, _kind := "") -> void:
	if dead:
		return
	var before := _damage_frac()
	hp -= amount
	if before >= 0.5 and _damage_frac() < 0.5 and not _broke_50:
		_broke_50 = true
		_break_fx()
	if before >= 0.25 and _damage_frac() < 0.25 and not _broke_25:
		_broke_25 = true
		_break_fx()
	if _loco:
		_loco.flinch(0.35 if kind == "heavy" else 1.0)
	_flash = 0.1
	Art.set_flash(_model, 1.0)
	if hp > 0:
		Sfx.play_at("hit", global_position.x, -2.0)
	Fx.burst(visual_point(), Color(1.0, 0.8, 0.4), 6, 3.5, 0.05, 0.3)
	if arena:
		var away := (global_position - (Game.player as Node3D).global_position) if Game.player else Vector3.ZERO
		away.y = 0.0
		velocity += away.normalized() * 1.2 * (1.0 if kind != "heavy" else 0.2)
	else:
		velocity.x += (-1.0 if _model.scale.x > 0.0 else 1.0) * 0.8 * (1.0 if kind != "heavy" else 0.2)
	if hp <= 0:
		_die()

func _die() -> void:
	dead = true
	remove_from_group("enemy")
	if Game.counting_kills:
		Game.kills += 1
	collision_layer = 0
	collision_mask = 0
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
	Art.set_flash(_model, 0.0)
	# Aliens do not vanish in a puff: they fall, lie there for a moment and sink away. Neighbours never die.
	var big := 1.6 if kind == "heavy" else (0.9 if kind == "runner" else 0.8)
	Fx.burst(visual_point(), Color(1.0, 0.25, 0.9) if kind != "heavy" else Color(0.3, 0.95, 1.0), 10, 5.0, 0.07, 0.6)
	var tw := create_tween()
	if cfg.flying:
		# the drone drops, spinning, and bursts on impact
		if _spin:
			_spin.rotation.z = 0.0
		var spin := 5.0 * (1.0 if randf() < 0.5 else -1.0)
		var floor_y := 0.0
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3(0, -40, 0), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			floor_y = hit.position.y      # it crashes onto the roof or scaffold it was shot over, not through it
		tw.tween_property(self, "position:y", floor_y + 0.2, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(self, "rotation:z", spin, 0.7)
		tw.tween_callback(func(): Fx.explosion(global_position + Vector3(0, 0.3, 0), Color(1.0, 0.45, 0.15), big))
		tw.tween_interval(1.4)
	else:
		# Runners die in one of three ways (back flip, face-plant, spinning roll); heavies stagger, drop to their knees and topple slowly.
		# Everything lands in _splat(); the twitching and sparks after it in _twitch().
		var heavy := kind == "heavy"
		var variant := 0 if heavy else randi() % 3
		var sgn := 1.0 if _model.scale.x > 0.0 else -1.0
		var dir := Vector3(-sgn, 0.0, 0.0)      # side mode: away from the way it used to face
		if arena:
			var pl := Game.player as Node3D
			var away := global_position - pl.global_position if pl else Vector3(0.0, 0.0, 1.0)
			away.y = 0.0
			dir = away.normalized() if away.length() > 0.05 else Vector3(0.0, 0.0, 1.0)
		var fall_t := 0.9 if heavy else (0.6 if variant == 0 else 0.42)
		var hop := 0.15 if heavy else (0.95 if variant == 0 else 0.45)
		var kick := 0.5 if heavy else (1.4 if variant == 0 else (2.6 if variant == 1 else 1.0))
		var angle_end := -PI / 2.0 if (heavy or variant == 1) else (PI / 2.0 + TAU if variant == 0 else PI / 2.0)
		var y0 := position.y
		_floor_y = y0
		var rest: float = float(cfg.radius) * 0.9
		if heavy:
			# a stagger: sways side to side with sparks from the cannon arm, then the knees give way
			for sway in [0.14, -0.12, 0.08]:
				tw.tween_property(_model, "rotation:z", sway, 0.11)
				tw.tween_callback(func(): Fx.burst(_cannon.global_position if _cannon else visual_point(), Color(0.3, 0.95, 1.0), 4, 4.0, 0.05, 0.3, 4.0))
			tw.tween_property(self, "position:y", y0 - 0.3, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(_model, "rotation:z", 0.0, 0.05)
		var kb := create_tween()      # the push slides the body along
		kb.tween_interval(0.5 if heavy else 0.0)
		kb.tween_property(self, "position:x", position.x + dir.x * kick, fall_t + 0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		if arena:
			kb.parallel().tween_property(self, "position:z", position.z + dir.z * kick, fall_t + 0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		# the rotation of the whole body (starts when the up-and-down motion does)
		var rot_delay := 0.5 + 0.2 if heavy else 0.0
		var rt := create_tween()
		rt.tween_interval(rot_delay)
		if arena:
			var axis := Vector3.UP.cross(dir).normalized()
			if variant == 2:
				axis = dir      # roll onto the side
			var q0 := quaternion
			rt.tween_method(func(t: float): quaternion = Quaternion(axis, angle_end * t) * q0, 0.0, 1.0, fall_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if not heavy else Tween.EASE_IN_OUT)
		else:
			var z0 := rotation.z
			rt.tween_method(func(t: float): rotation.z = z0 + sgn * angle_end * t, 0.0, 1.0, fall_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if not heavy else Tween.EASE_IN_OUT)
		if variant == 2:
			rt.parallel().tween_property(_model, "rotation:y", _model.rotation.y + TAU * 1.5, fall_t)
		for limb in [_leg_l, _leg_r, _arm_l, _arm_r]:      # limbs flail through the air
			if limb:
				var ft := create_tween()
				ft.tween_interval(rot_delay)
				ft.tween_property(limb, "rotation:z", randf_range(-1.6, 1.6), fall_t * 0.5)
				ft.tween_property(limb, "rotation:z", randf_range(-1.0, 1.0), fall_t * 0.5)
		# up (a hop), down onto the pavement
		tw.tween_property(self, "position:y", y0 + hop, fall_t * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "position:y", y0 + rest, fall_t * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_splat)      # dust, shake, squash, sprawled limbs and the puddle: all on impact
		if not heavy:
			tw.tween_property(self, "position:y", y0 + rest + 0.15, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(self, "position:y", y0 + rest, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_twitch)
		tw.tween_interval(2.4)
		tw.tween_property(self, "position:y", y0 - 0.9, 1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queue_free)

# Impact: the dust cloud, the shake if the hero is close, the body splatting flat and the oozing puddle.
func _splat() -> void:
	Sfx.play_at("enemy_death", global_position.x, -1.5, 0.9 if kind == "heavy" else 1.0)
	var heavy := kind == "heavy"
	var pl := Game.player as Node3D
	var ground := _body_ground()
	Fx.burst(ground + Vector3(0, 0.12, 0), Color(0.75, 0.6, 0.5), 18 if heavy else 10, 2.6, 0.15 if heavy else 0.12, 0.6, 1.0)
	if heavy:
		Fx.explosion(ground + Vector3(0, 0.5, 0), Color(0.3, 0.95, 1.0), 0.6)      # the cannon goes off as it hits the ground
	if pl and global_position.distance_to(pl.global_position) < (14.0 if heavy else 10.0):
		Game.add_shake(0.2 if heavy else 0.1)
	# squash it flat, keeping the mirroring sign of _model.scale.x in side mode
	var sx := signf(_model.scale.x)
	var up_l := (_model.global_transform.basis.orthonormalized().inverse() * Vector3.UP).abs()      # which model axis points up now that it lies on its back
	var flat := Vector3(1.3, 1.3, 1.3)
	flat[up_l.max_axis_index()] = 0.35
	var splat := create_tween()
	splat.tween_property(_model, "scale", Vector3(flat.x * sx, flat.y, flat.z), 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for limb in [_leg_l, _leg_r, _arm_l, _arm_r]:
		if limb:
			var lt := create_tween().set_parallel(true)
			lt.tween_property(limb, "rotation:z", randf_range(-1.2, 1.2), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			lt.tween_property(limb, "rotation:x", randf_range(-1.2, 1.2), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_make_puddle()

var _floor_y := 0.0

# Where the body actually is on the ground: the model is drawn deeper in z than the physics body in side mode (_vz), and it lies away from its pivot.
func _body_ground() -> Vector3:
	var c := _model.to_global(Vector3(0.0, float(cfg.height) * 0.3, 0.0))
	return Vector3(c.x, _floor_y, c.z)

# After the impact: a few twitches, sparks and a wisp of smoke from the wound.
func _twitch() -> void:
	var tt := create_tween()
	tt.set_loops(4)
	tt.tween_callback(func():
		var c := _body_ground() + Vector3(0, 0.25, 0)
		Fx.burst(c, Color(1.0, 0.85, 0.3), 3, 5.0, 0.04, 0.3, 3.0)
		Fx.burst(c, Color(0.55, 0.55, 0.6), 2, 1.0, 0.15, 1.0, -1.2)
		_model.rotation.x = randf_range(-0.15, 0.15)
		_model.position.x = randf_range(-0.06, 0.06))
	tt.tween_interval(0.25)

# A flat, unshaded stain under the body that spreads out and fades away.
func _make_puddle() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var stain := MeshInstance3D.new()
	stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc := CylinderMesh.new()
	disc.top_radius = 0.1
	disc.bottom_radius = 0.1
	disc.height = 0.01
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.15, 0.5, 0.35, 0.7) if kind == "heavy" else Color(0.55, 0.08, 0.4, 0.7)
	disc.material = mat
	stain.mesh = disc
	scene.add_child(stain)
	var gp := _body_ground()
	stain.global_position = Vector3(gp.x, gp.y + 0.02, gp.z)
	for k in 3:      # a few small droplets around the main stain, sharing its colour and fade
		var drop := MeshInstance3D.new()
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dm := CylinderMesh.new()
		dm.top_radius = randf_range(0.06, 0.16)
		dm.bottom_radius = dm.top_radius
		dm.height = 0.01
		dm.material = mat
		drop.mesh = dm
		scene.add_child(drop)
		var ang := randf() * TAU
		drop.global_position = Vector3(gp.x + cos(ang) * randf_range(0.5, 0.9), gp.y + 0.02, gp.z + sin(ang) * randf_range(0.5, 0.9))
		drop.scale = Vector3.ZERO
		var dt := drop.create_tween()
		dt.tween_property(drop, "scale", Vector3.ONE, 0.4).set_delay(0.2)
		dt.tween_interval(4.0)
		dt.tween_callback(drop.queue_free)
	var pt := stain.create_tween()
	pt.tween_property(stain, "scale", Vector3(7.0, 1.0, 7.0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pt.tween_interval(4.0)
	pt.tween_property(mat, "albedo_color:a", 0.0, 0.6)
	pt.parallel().tween_property(stain, "scale", Vector3.ZERO, 0.6)
	pt.tween_callback(stain.queue_free)
