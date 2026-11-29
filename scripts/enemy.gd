class_name Enemy
extends CharacterBody3D
# Alien machines: runner (melee rusher), heavy (slow, burst-firing walker) and
# drone (flying sniper). Part 2 adds rider and burrower (ground_enemy.gd).
# The original trio goes for the nearest of the hero and the villagers.

const GRAVITY := 22.0
static var death_style := "D"
static var _ragdolls: Array[Enemy] = []
const RAGDOLL_LIMIT := 8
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
	"rider": {"hp": 40, "speed": 7.5, "model": "rider", "radius": 0.35, "height": 0.9, "flying": false},
	"burrower": {"hp": 36, "speed": 3.8, "model": "burrower", "radius": 0.45, "height": 1.25, "flying": false},
}

var _part2_ai: RefCounted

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
static var flat_ranges: Array[Vector2] = []      # x spans (the narrow walkway) where aliens are drawn on the hero's plane, not in the road lane
var _vz := LANE_Z          # drawn depth of the model (0 = the hero's plane)
var arena := false         # on the square: free movement in X and Z toward the hero, from every side
var _orbit := 1.0 if randf() < 0.5 else -1.0
var _heavy_telegraph := 0.0    # heavy cannon charge wind-up
var _lunge_wind_up := 0.0      # runner melee wind-up before damage
var _lunge_target: Node3D = null   # target during lunge wind-up
var _lunge_pending := false        # the lunge has started and its hit lands when _lunge_wind_up runs out
var _charging := false             # the heavy is charging its cannon: the burst starts when _heavy_telegraph runs out
var _stagger_in := 0.0         # time remaining in knockback stagger state

# Running out of a side street: the body stands on the hero's plane at the mouth's x, only the picture runs along the depth (from -depth up to the lane),
# facing the camera. Untouchable until it steps onto the main street, then the normal AI takes over and it goes along x.
var _emerging := false
const EMERGE_SPEED := 4.0

func emerge_from(depth: float) -> void:
	if kind == "drone" or arena:
		return
	_emerging = true
	_vz = -depth

func is_emerging() -> bool:
	return _emerging

func _emerge_step(delta: float) -> void:
	if _loco == null:
		_loco = Locomotion.new(_model, ("runner_rig" if _rig else "runner") if kind == "runner" else ("heavy_rig" if _rig else "heavy"))
		_loco.squash = 0.65
	var speed := maxf(float(cfg.speed), EMERGE_SPEED)
	_vz = minf(_vz + speed * delta, LANE_Z)
	_model.position.z = _vz
	_model.rotation.y = -PI / 2.0      # facing the camera, down the side street
	_loco.update(delta, speed, true, 0.0)
	_loco.apply(1.0)
	if _rig:
		_model.scale = Vector3.ONE
		_rig.update(delta, _loco)
	if _vz >= LANE_Z - 0.01:
		_emerging = false
		collision_layer = 4
		var tw := _model.create_tween()
		tw.tween_property(_model, "rotation:y", 0.0, 0.3)      # turns into the street: from here on it walks along x

func setup(kind_name: String) -> void:
	kind = kind_name
	cfg = KINDS[kind]
	hp = cfg.hp

func _ready() -> void:
	if cfg.is_empty():
		setup(kind)
	add_to_group("enemy")
	collision_layer = 0 if _emerging else 4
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
	if kind in ["rider", "burrower"]:
		_vz = 0.0
		_model = preload("res://scripts/part2/enemies/ground_models.gd").make(kind)
	elif kind == "runner" and not "--no-rig-runner" in OS.get_cmdline_user_args() and ResourceLoader.exists(Art.TRIPO_PROPS["runner_rig"]):
		_model = Art.model("runner_rig")      # skinned, with a skeleton (tools/rig_alien_runner.py); AlienRig moves it
		_rig = AlienRig.attach(_model) if _model else null
	elif kind == "heavy" and not "--no-rig-heavy" in OS.get_cmdline_user_args() and ResourceLoader.exists(Art.TRIPO_PROPS["heavy_rig"]):
		_model = Art.model("heavy_rig")      # skinned (tools/rig_alien_heavy.py)
		_rig = AlienRig.attach(_model) if _model else null
	else:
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
	if kind in ["rider", "burrower"]:
		_part2_ai = load("res://scripts/part2/enemies/ground_enemy.gd").new(self)
	if arena and kind == "drone" and death_style != "D":
		Art.merge_static(_model, [_spin])
	# E2: initialize cached shapes for path queries
	_steer_shape = SphereShape3D.new()
	_steer_shape.radius = 0.7
	_steer_query = PhysicsShapeQueryParameters3D.new()
	_steer_query.shape = _steer_shape
	_steer_query.collision_mask = 1

func _exit_tree() -> void:
	_ragdolls.erase(self)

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
	if _rig:
		_rig.flinch(1.0)

func _physics_process(delta: float) -> void:
	if dead:
		if _ragdoll_root or _bone_sim:
			_update_ragdoll(delta)
			return
		if not _death_landed and _death_elapsed >= 0.0:
			_death_elapsed += delta
			_death_vertical_speed -= GRAVITY * delta
			position.y += _death_vertical_speed * delta
			position.x += _death_horizontal_speed * delta
			if kind == "drone":
				_model.rotation.z += _death_roll_speed * delta
			if position.y <= _floor_y + 0.05:
				position.y = _floor_y
				_death_landed = true
				_death_elapsed = -1.0
				_death_impact()
		return
	if _lift_t > 0.0:      # held in the saucer's lifting beam (beam_hit): frozen, then dropped
		_lift_step(delta)
		return
	if _part2_ai:
		_part2_ai.tick(delta)
		return
	if _emerging:
		_emerge_step(delta)
		return
	_damage_fx(delta)
	_t += delta
	_attack_cd -= delta
	_burst_cd -= delta
	_retarget_in -= delta
	_heavy_telegraph -= delta
	_lunge_wind_up -= delta
	_stagger_in -= delta
	if _lunge_pending and _lunge_wind_up <= 0.0:
		_lunge_pending = false
		_lunge_strike()
	if _charging and _heavy_telegraph <= 0.0:
		_charging = false
		if target and _burst_left == 0:
			_attack_cd = cfg.cd
			_burst_left = cfg.burst
			_burst_cd = 0.0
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
	for span in flat_ranges:
		if global_position.x > span.x and global_position.x < span.y:
			want_z = 0.0
	_vz = lerpf(_vz, want_z, minf(delta * 3.0, 1.0))
	_model.position.z = _vz
	if cfg.get("ranged", false):
		# ranged ones turn their gun toward the target's depth
		var yaw := (-signf(_model.scale.x) * atan2(_vz, maxf(absf(dx), 2.0)) if target else 0.0) + _turn_yaw
		_model.rotation.y = lerp_angle(_model.rotation.y, yaw, minf(delta * 8.0, 1.0))
	if _burst_left > 0 and _burst_cd <= 0.0:
		_fire_projectile()
		_burst_left -= 1
		_burst_cd = 0.28

# Part 4: the beam gun (Player weapon "beam") lifts an alien off the floor, holds it, drops it and hurts it (1.5 x the shot). Drones just take the hit.
const LIFT_TIME := 1.1
const LIFT_HEIGHT := 2.6
var _lift_t := 0.0
var _lift_y0 := 0.0
var _lift_dmg := 0

func beam_hit(amount: int) -> void:
	if dead:
		return
	if cfg.flying:
		take_damage(int(amount * 1.5))
		return
	if _lift_t > 0.0:
		return
	_lift_t = LIFT_TIME
	_lift_y0 = position.y
	_lift_dmg = int(amount * 1.5)
	velocity = Vector3.ZERO
	Fx.burst(visual_point(), Color(0.35, 1.0, 0.95), 8, 2.0, 0.06, 0.5, -1.0)

func _lift_step(delta: float) -> void:
	_lift_t -= delta
	var k := clampf((LIFT_TIME - _lift_t) / 0.45, 0.0, 1.0)
	position.y = _lift_y0 + LIFT_HEIGHT * sin(k * PI / 2.0) + sin(_t * 14.0) * 0.04
	_t += delta
	_animate_walk(delta)
	if _lift_t <= 0.0:
		_lift_t = 0.0
		velocity = Vector3.ZERO
		take_damage(_lift_dmg)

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
	# stagger: reduced acceleration during knockback recovery
	var accel := 30.0 if _stagger_in <= 0.0 else 6.0
	velocity.x = move_toward(velocity.x, dir * speed, accel * delta)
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
			_attack_cd = cfg.melee_cd      # the claws land 0.2 s after the lunge starts (see _lunge_strike)
			_lunge_wind_up = 0.2
			_lunge_pending = true
			_lunge_target = target
			if _loco:
				_loco.lunge(1.0)
			if _rig:
				_rig.strike(randf() < 0.6)
	elif target and cfg.get("ranged", false):
		if absf(dx) < cfg.range and _attack_cd <= 0.0 and _burst_left == 0 and _heavy_telegraph <= 0.0 and _clear_shot(tpos):
			_heavy_telegraph = 0.4      # 0.4 s of charging before the burst, so the player can react
			_charging = true
			Sfx.play_at("zap", global_position.x, -14.0, 0.5)
	_animate_walk(delta)

# The hit of a runner's lunge: it only lands if the target is still within reach after the wind-up.
func _lunge_strike() -> void:
	if dead or _lunge_target == null or not is_instance_valid(_lunge_target) or not _lunge_target.has_method("take_damage"):
		return
	var gap := _lunge_target.global_position - global_position
	if not arena:
		gap.z = 0.0
	if absf(gap.y) >= 1.8:      # the hero jumped out of reach during the wind-up
		return
	gap.y = 0.0
	if gap.length() >= 1.3:
		return
	_lunge_target.take_damage(cfg.melee, "melee")
	Fx.burst(_lunge_target.global_position + Vector3(0, 0.8, 0), Color(1, 0.4, 0.3), 6, 3.0, 0.06, 0.25)
	Sfx.play_at("hit", global_position.x, -4.0, 0.8)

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

# On screen (with a small margin): only then may the alien shoot. True when there is no camera (tests without one).
func _in_view() -> bool:
	var vp := get_viewport()
	var cam3 := vp.get_camera_3d() if vp else null
	if cam3 == null:
		return true
	var p := visual_point()      # the model, not the root (outside the arena the model stands at its own depth lane)
	if cam3.is_position_behind(p):
		return false
	var sp := cam3.unproject_position(p)
	var size := vp.get_visible_rect().size
	return sp.x >= 0.0 and sp.x <= size.x and sp.y >= 0.0 and sp.y <= size.y

func _fire_projectile() -> void:
	if target == null or not is_instance_valid(target):
		return
	if not _in_view():      # C1 (Rich: a shooter outside the frame in the mall): no shots from where the player cannot see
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
	if _rig and kind == "heavy":      # the skinned heavy has no Cannon node: the shot kicks the body back
		_rig.flinch(0.35)
		if _loco:
			_loco.recoil(0.7)
	var p := Projectile.make()
	p.damage = cfg.dmg
	p.arena = arena
	p.velocity = dir * (9.0 if kind == "heavy" else 8.0)
	p.color = Color(0.3, 0.95, 1.0) if kind == "heavy" else Color(1.0, 0.3, 0.8)
	get_tree().current_scene.add_child(p)
	p.global_position = from
	LightFx.muzzle(from, p.color)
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
	if cfg.flying:      # once a drone sees cover too tall to fly over it keeps routing a while: turning along the path its scan saw open ground,
		_tall_hold = 1.2 if hover > DRONE_CEIL else _tall_hold - delta      # it dropped the route, turned back into the wall and stuck there (navtest)
	if target and (not cfg.flying or _tall_hold > 0.0):
		dirv = _steer(dirv, delta)      # walkers always route around cover; a drone only when the obstacle is too tall to fly over
	var side := Vector3(-dirv.z, 0.0, dirv.x)
	var want := Vector3.ZERO
	if target:
		match kind:
			"runner":
				if dist > 1.0:
					want = dirv + side * sin(_t * 2.3 + _lane * 4.0) * (0.45 if dist > 3.0 and not _routed else 0.0)      # weaves while closing in
			"heavy":
				if dist > cfg.range * 0.6:
					want = dirv
			"drone":
				var hold := 6.5
				want = dirv * clampf((dist - hold) * 0.4, -1.0, 1.0) + side * 0.8 * _orbit * (0.0 if _routed else 1.0)      # no strafing while it goes around cover
	if want.length() > 1.0:
		want = want.normalized()
	# stagger: reduced acceleration during knockback recovery
	var accel := 30.0 if _stagger_in <= 0.0 else 6.0
	velocity.x = move_toward(velocity.x, want.x * speed, accel * delta)
	velocity.z = move_toward(velocity.z, want.z * speed, accel * delta)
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
			_attack_cd = cfg.melee_cd      # the claws land 0.2 s after the lunge starts (see _lunge_strike)
			_lunge_wind_up = 0.2
			_lunge_pending = true
			_lunge_target = target
			if _loco:
				_loco.lunge(1.0)
			if _rig:
				_rig.strike(randf() < 0.6)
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
		elif dist < cfg.range and _attack_cd <= 0.0 and _burst_left == 0 and _heavy_telegraph <= 0.0 and _arena_clear_shot():
			_heavy_telegraph = 0.4
			_charging = true
			Sfx.play_at("zap", global_position.x, -14.0, 0.5)
	if _burst_left > 0 and _burst_cd <= 0.0:
		_fire_projectile()
		_burst_left -= 1
		_burst_cd = 0.28
	_animate_walk(delta)

const DRONE_CEIL := 3.2        # cover up to this height is flown over, anything taller is routed around
const DRONE_CLEAR := 1.1       # how far above the top of the cover the drone hovers
var _fly_y := 1.35
var _tall_hold := 0.0      # seconds a drone keeps routing around tall cover after it last saw it
var _path := PackedVector3Array()
var _path_in := 0.0
var _path_i := 0
var _routed := false      # this frame the direction comes from the navigation path, not from the straight line
var _steer_shape: SphereShape3D      # E2: cached shape for _steer path queries
var _steer_query: PhysicsShapeQueryParameters3D      # E2: cached query params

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
	# cast_motion ignores initial overlaps. The centre ray can miss a corner that
	# the body already touches, so test the entire starting footprint as well.
	var clear: bool = free.size() > 0 and free[0] >= 1.0 and space.intersect_ray(ray).is_empty() and space.intersect_shape(sq, 1).is_empty()
	_routed = not (clear or global_position.distance_to(target.global_position) < 1.6)
	if not _routed:
		_path = PackedVector3Array()
		_path_in = 0.0
		return dirv
	_path_in -= delta
	if _path_in <= 0.0:
		_path_in = 0.35
		_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, target.global_position, true)
		_path_i = 1
	# E1: no path: head straight for the target instead of re-querying every frame
	if _path.is_empty():
		return dirv
	# A loose waypoint tolerance cuts the corner of rotated wrecks.
	while _path_i < _path.size() - 1 and Vector2(_path[_path_i].x - global_position.x, _path[_path_i].z - global_position.z).length() < 0.2:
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
var _face_d := 1.0        # the drawn facing, follows _face through edge-on (a yaw toward the camera) when the enemy turns round
var _turn_yaw := 0.0
var _rig: AlienRig      # skinned runner: bones driven from _loco (scripts/alien_rig.gd); null for the rigid-part models
var _turning := false
var _cannon_x := INF

func _animate_walk(delta: float) -> void:
	if cfg.flying:
		return
	if _loco == null:
		_loco = Locomotion.new(_model, ("runner_rig" if _rig else "runner") if kind == "runner" else ("heavy_rig" if _rig else "heavy"))
		_loco.squash = 0.65          # pops up out of the street when it appears
		_face_d = _face
	var sp := Vector2(velocity.x, velocity.z).length()
	var wind := 0.0
	if cfg.get("melee", 0) > 0 and target and is_instance_valid(target):
		var gap := absf(target.global_position.x - global_position.x) if not arena else Vector2(target.global_position.x - global_position.x, target.global_position.z - global_position.z).length()
		wind = 1.0 if (gap < 2.4 and _attack_cd < 0.3) else 0.0      # anticipation before the strike
	_loco.windup = lerpf(_loco.windup, wind, minf(delta * 14.0, 1.0))
	_loco.update(delta, sp, is_on_floor(), velocity.y)
	if _rig:
		_rig.look = clampf(((target.global_position.y + 1.0) - (global_position.y + 1.2)) * 0.3, -1.0, 1.0) if target and is_instance_valid(target) else 0.0
		_rig.update(delta, _loco)
	# turning around: the body swings through facing the camera (~0.25 s) instead of mirroring in one frame
	_face_d = move_toward(_face_d, _face, delta * 8.0)
	var fd := _face_d if absf(_face_d) > 0.05 else 0.05 * _face
	_turn_yaw = 0.0 if arena else -signf(fd) * (1.0 - minf(absf(fd), 1.0)) * (PI / 2.0)
	if _rig:
		# skinned: unit scale always (squash/stretch read as rubber, and physics cannot take a mirrored body); facing is a yaw that
		# swings through facing the camera
		_loco.apply(1.0)
		_model.scale = Vector3.ONE
		if not arena:
			_model.rotation.y = -(1.0 - clampf(fd, -1.0, 1.0)) * PI * 0.5
	else:
		_loco.apply(1.0 if arena else signf(fd))
	if not arena and not cfg.get("ranged", false) and not _rig:
		if absf(_turn_yaw) > 0.001:
			_model.rotation.y = _turn_yaw
			_turning = true
		elif _turning:
			_model.rotation.y = 0.0
			_turning = false
	if _charging and _heavy_telegraph > 0.0:
		_model.scale.y *= 1.0 + 0.08 * sin(_t * 80.0)      # the body shakes while the cannon charges (after apply(), which rewrites the scale every frame)
	if _loco.step_side >= 0 and sp > 1.0:
		var heavy := kind == "heavy"
		Fx.burst(global_position + Vector3(0, 0.05, 0), Color(0.7, 0.6, 0.5), 4 if heavy else 2, 1.8 if heavy else 1.0, 0.07 if heavy else 0.05, 0.35, 3.0)
		if heavy:
			var pl := Game.player as Node3D
			if pl and absf(pl.global_position.x - global_position.x) < 12.0:
				Game.add_shake(0.07)
			Sfx.play_at("hit", global_position.x, -12.0, 0.5)

func take_damage(amount: int, _kind := "", attacker: Node3D = null) -> void:
	if dead or (_emerging and amount < 9999):      # still running down the side street: out of reach
		return
	# Administrative purge damage must also clear hidden enemies (win / dev tests).
	if _part2_ai and amount < 9999 and not _part2_ai.accept_hit(_kind, attacker):
		return
	var shot_from := attacker if is_instance_valid(attacker) else Game.player as Node3D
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
	if _rig:
		_rig.flinch(0.8)
	_flash = 0.1
	Art.set_flash(_model, 1.0)
	if hp > 0:
		Sfx.play_at("hit", global_position.x, -2.0)
	Fx.burst(visual_point(), Color(1.0, 0.8, 0.4), 6, 3.5, 0.05, 0.3)
	# knockback: push away from the shot, scaled by damage and enemy type
	if hp > 0:  # don't knock back dying enemies
		var kb_scale := 1.0
		match kind:
			"runner":
				kb_scale = 1.5  # runner gets strong knockback
			"heavy":
				kb_scale = 0.3  # heavy gets little knockback
			"drone":
				kb_scale = 0.4  # drone gets a small nudge
		if arena:
			var away := (global_position - shot_from.global_position) if shot_from else Vector3.ZERO
			away.y = 0.0
			velocity += away.normalized() * amount * 0.08 * kb_scale
		else:
			# push along x (away from the hero: negative if hero is to the left, positive if to the right)
			var push_dir := 1.0 if (shot_from and shot_from.global_position.x < global_position.x) else -1.0
			velocity.x += push_dir * amount * 0.08 * kb_scale
		# stagger: reduced acceleration during knockback recovery
		_stagger_in = 0.08 if kind == "heavy" else 0.18
	else:
		_die()

# A dead alien fades to a dark, dull body: a translucent overlay on every surface, so the bodies do not read as live threats.
func _darken_corpse() -> void:
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color(0.07, 0.05, 0.1, 0.0)
	_overlay_all(_model, shade)
	create_tween().tween_property(shade, "albedo_color:a", 0.62, 0.5)

func _overlay_all(n: Node, mat: Material) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_overlay = mat
	for c in n.get_children():
		_overlay_all(c, mat)

func _corpse_shade() -> StandardMaterial3D:
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color(0.07, 0.05, 0.1, 0.62)
	return shade

func _die() -> void:
	dead = true
	if _part2_ai:
		_part2_ai.on_death()
	remove_from_group("enemy")
	if Game.counting_kills:
		Game.kills += 1
	collision_layer = 0
	collision_mask = 0
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
	Art.set_flash(_model, 0.0)
	_flash = 0.0
	Game.hitstop(0.08 if kind == "heavy" else 0.05)
	_stains.clear()
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.UP * 0.3 + Vector3.DOWN * 40.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	_floor_y = float(hit.position.y) if not hit.is_empty() else 0.0
	_death_vertical_speed = 1.2 if not cfg.flying else -1.0
	_death_horizontal_speed = velocity.x
	if kind == "drone":
		if absf(_death_horizontal_speed) < 0.8:
			_death_horizontal_speed = -_face * 2.2
		_death_roll_speed = randf_range(2.0, 4.0) * (-1.0 if randf() < 0.5 else 1.0)
	_death_velocity = velocity
	velocity = Vector3.ZERO
	_death_landed = false
	_death_elapsed = 0.0
	if _spin:
		_spin.rotation.z = 0.0
	if death_style == "D" and kind != "drone":
		_start_ragdoll()
		return

func _death_impact() -> void:
	var big := 1.6 if kind == "heavy" else (0.9 if kind == "runner" else 0.8)
	Fx.burst(global_position + Vector3.UP * 0.1, Color(0.3, 0.95, 1.0) if kind == "heavy" else Color(0.65, 0.08, 0.52), 10, 4.0, 0.07, 0.5)
	if death_style == "D":
		if kind == "drone":
			_make_puddle()
			_tilt_body()
			Fx.explosion(global_position + Vector3.UP * 0.25, Color(1.0, 0.45, 0.15), big)
		elif _bone_sim:
			_make_puddle()
			_splat_fx()
			_overlay_all(_model, _corpse_shade())
		else:
			_make_puddle()
			_splat()
			for body in _ragdoll_bodies:
				var visual := body.get_node_or_null("Visual")
				if visual:
					_overlay_all(visual, _corpse_shade())
		var finish := create_tween()
		finish.tween_interval(1.0)
		finish.tween_callback(_recycle)
		finish.tween_interval(RECYCLE_T)
		finish.tween_callback(_finish_ragdoll_recycle)
		return
	_darken_corpse()
	_splat()
	if kind == "drone":
		_tilt_body()
		Fx.explosion(global_position + Vector3.UP * 0.25, Color(1.0, 0.45, 0.15), big)
		_make_puddle()
		var drone_tw := create_tween()
		drone_tw.tween_interval(1.0)
		drone_tw.tween_callback(_recycle)
		drone_tw.tween_interval(RECYCLE_T)
		drone_tw.tween_callback(queue_free)
	else:
		_splat()
		var impact_tw := create_tween()
		impact_tw.tween_property(self, "position:y", _floor_y + 0.12, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		impact_tw.tween_property(self, "position:y", _floor_y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		impact_tw.tween_property(_model, "rotation:z", signf(_death_horizontal_speed if absf(_death_horizontal_speed) > 0.1 else -_face) * PI * 0.5, 0.18)
		impact_tw.tween_callback(_twitch)
		impact_tw.tween_interval(1.0)
		impact_tw.tween_callback(_recycle)
		impact_tw.tween_interval(RECYCLE_T)
		impact_tw.tween_callback(queue_free)

func _finish_ragdoll_recycle() -> void:
	if is_instance_valid(_ragdoll_root):
		_ragdoll_root.queue_free()
	if is_instance_valid(_floor_slab):
		_floor_slab.queue_free()
	queue_free()

func _tilt_body() -> void:
	var direction := signf(_death_horizontal_speed if absf(_death_horizontal_speed) > 0.1 else -_face)
	var tw := create_tween()
	tw.tween_property(_model, "rotation:z", direction * PI * 0.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _knees(flex: float) -> void:
	Rig.set_knee(_leg_l, flex)
	Rig.set_knee(_leg_r, flex * 0.85)

# Impact: the dust cloud, the shake if the hero is close, the body splatting flat and the oozing puddle.
func _splat() -> void:
	_splat_fx()
	# squash it flat, keeping the mirroring sign of _model.scale.x in side mode
	var sx := signf(_model.scale.x)
	var up_l := (_model.global_transform.basis.orthonormalized().inverse() * Vector3.UP).abs()      # which model axis points up now that it lies on its back
	var flat := Vector3(1.3, 1.3, 1.3)
	flat[up_l.max_axis_index()] = 0.35
	var splat := create_tween()
	splat.tween_property(_model, "scale", Vector3(flat.x * sx, flat.y, flat.z), 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# the limbs whip past their trailing pose and settle loosely with a wobble; the knees go soft at random
	for limb in [_leg_l, _leg_r, _arm_l, _arm_r]:
		if limb:
			var z1: float = -limb.rotation.z * randf_range(0.3, 0.7) + randf_range(-0.4, 0.4)
			var lt := create_tween().set_parallel(true)
			lt.tween_property(limb, "rotation:z", z1, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			lt.tween_property(limb, "rotation:x", randf_range(-1.0, 1.0), 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for leg in [_leg_l, _leg_r]:
		if leg:
			var f := randf_range(0.2, 1.4)
			create_tween().tween_method(func(v: float): Rig.set_knee(leg, v), 0.4, f, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_make_puddle()

# The thud, the dust and the shake of a body hitting the ground (the skinned ragdoll uses only this, it does not squash).
func _splat_fx() -> void:
	Sfx.play_at("enemy_death", global_position.x, -1.5, 0.9 if kind == "heavy" else 1.0)
	var heavy := kind == "heavy"
	var pl := Game.player as Node3D
	var ground := _body_ground()
	Fx.burst(ground + Vector3(0, 0.12, 0), Color(0.75, 0.6, 0.5), 18 if heavy else 10, 2.6, 0.15 if heavy else 0.12, 0.6, 1.0)
	if heavy:
		Fx.explosion(ground + Vector3(0, 0.5, 0), Color(0.3, 0.95, 1.0), 0.6)      # the cannon goes off as it hits the ground
	if pl and global_position.distance_to(pl.global_position) < (14.0 if heavy else 10.0):
			Game.add_shake(0.25 if heavy else 0.1)

var _floor_y := 0.0
var _death_landed := false
var _death_elapsed := -1.0
var _death_vertical_speed := 0.0
var _death_horizontal_speed := 0.0
var _death_roll_speed := 0.0
var _ragdoll_root: Node3D
var _ragdoll_bodies: Array[RigidBody3D] = []
var _ragdoll_torso: RigidBody3D
var _ragdoll_elapsed := 0.0
var _ragdoll_done := false
var _drone_shards: Array[RigidBody3D] = []
static var _shard_material: PhysicsMaterial

func _start_ragdoll() -> void:
	if _loco:
		_loco = null
	if _rig:
		_start_bone_ragdoll()
		return
	for i in range(_ragdolls.size() - 1, -1, -1):
		var candidate: Variant = _ragdolls[i]
		if not is_instance_valid(candidate):
			_ragdolls.remove_at(i)
	while _ragdolls.size() >= RAGDOLL_LIMIT:
		var oldest: Enemy = _ragdolls.pop_front()
		oldest._freeze_ragdoll()
	_ragdoll_root = Node3D.new()
	_ragdoll_root.name = "Ragdoll"
	_ragdoll_root.top_level = true      # the bodies live in world space: nothing the alien node does afterwards may carry them along
	add_child(_ragdoll_root)
	_ragdoll_bodies.clear()
	var names := ["Body", "ArmL", "ArmR", "LegL", "LegR", "Tail", "Cannon"]
	var parts: Array[Node3D] = []
	for part_name in names:
		var part := _model.get_node_or_null(part_name) as Node3D
		if part and part not in parts:
			parts.append(part)
	# Hotové modely Codex mají trup přímo pod kořenem, bez uzlu Body.
	# Zbytek modelu vytvoří skutečný trup; samotné končetiny nemají kam připojit klouby.
	if not parts.is_empty() and _model.get_node_or_null("Body") == null:
		var torso := Node3D.new()
		torso.name = "Body"
		_model.add_child(torso)
		for child in _model.get_children():
			if child != torso and child is Node3D and child not in parts:
				child.reparent(torso, true)
		parts.push_front(torso)
	if parts.is_empty():
		parts.append(_model)
	for part in parts:
		var body := RigidBody3D.new()
		body.name = String(part.name) + "Body"
		body.mass = 1.0 if part.name == "Body" or part == _model else (0.4 if part.name.begins_with("Leg") else 0.3)
		body.collision_layer = 0
		body.collision_mask = 1
		body.linear_damp = 0.25
		body.angular_damp = 1.5
		body.continuous_cd = true
		body.physics_material_override = _ragdoll_material()
		if not arena:
			body.axis_lock_linear_z = true
			body.axis_lock_angular_x = true
			body.axis_lock_angular_y = true
		_ragdoll_root.add_child(body)
		body.add_to_group("ragdoll_body")
		body.global_transform = part.global_transform
		if not arena:
			body.global_position.z = 0.0      # the physics happens in the hero's plane (the only one with a floor under it); only the picture is drawn in the lane at _vz
		var visual := Node3D.new()
		visual.name = "Visual"
		body.add_child(visual)
		visual.global_transform = part.global_transform
		part.reparent(visual, true)
		var box := _part_bounds(part)
		var shape := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = maxf(0.12, minf(box.size.x, box.size.z) * 0.5)
		capsule.height = maxf(capsule.radius * 2.0, box.size.y)
		shape.shape = capsule
		shape.position = box.get_center()
		body.add_child(shape)
		_ragdoll_bodies.append(body)
		if part.name == "Body" or part == _model:
			_ragdoll_torso = body
	if _ragdoll_torso == null and not _ragdoll_bodies.is_empty():
		_ragdoll_torso = _ragdoll_bodies[0]      # a model without a "Body" node: its first part carries the fall
	for body in _ragdoll_bodies:
		if body == _ragdoll_torso:
			continue
		var joint: Joint3D = PinJoint3D.new() if arena else HingeJoint3D.new()
		joint.exclude_nodes_from_collision = true
		_ragdoll_root.add_child(joint)
		joint.global_position = body.global_position      # the hinge sits in the limb's own pivot (shoulder / hip), so nothing pulls at rest
		joint.node_a = _ragdoll_root.get_path_to(_ragdoll_torso)
		joint.node_b = _ragdoll_root.get_path_to(body)
		if joint is HingeJoint3D:
			(joint as HingeJoint3D).set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
			(joint as HingeJoint3D).set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(100.0))
			(joint as HingeJoint3D).set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(-100.0))
	if _ragdoll_torso:
		_ragdoll_torso.linear_velocity = velocity + Vector3(0, 2.5, 0)
		var away := Vector3(-1 if _face > 0 else 1, 0, 0)
		if Game.player:
			away = (global_position - (Game.player as Node3D).global_position)
			away.y = 0.0
		if away.length() > 0.01:
			_ragdoll_torso.linear_velocity += away.normalized() * 2.5
	for body in _ragdoll_bodies:
		body.angular_velocity = Vector3(0, 0, randf_range(-5.0, 5.0) if not arena else 0.0) if not arena else Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0))
		body.linear_velocity += _ragdoll_torso.linear_velocity * (0.2 if body != _ragdoll_torso else 0.0)
	_ragdolls.append(self)

# --- skinned ragdoll (the runner with a skeleton): physical bones on the main bones, cone joints, its own floor slab under the lane
const RAGDOLL_FLOOR := 1 << 18      # collision layer of the temporary slab: the drawn lane (z 3.7) lies beyond the street's colliders
# Few, firm pieces (work/rig-runner/RESERSE.md): one torso from the hips to the neck, the head, upper / lower arms and legs. The spine,
# neck and tail are not simulated: they keep their last pose and ride on the torso. [radius, mass, the bone the capsule reaches to, swing, twist]
const BONE_PHYS := {"Hips": [0.2, 3.0, "Neck", 0.0, 0.0], "Head": [0.12, 0.8, "", 25.0, 12.0],
	"UpperArm.L": [0.06, 0.6, "ForeArm.L", 45.0, 20.0], "UpperArm.R": [0.06, 0.6, "ForeArm.R", 45.0, 20.0],
	"ForeArm.L": [0.05, 0.4, "Hand.L", 60.0, 5.0], "ForeArm.R": [0.05, 0.4, "Hand.R", 60.0, 5.0],
	"Thigh.L": [0.09, 1.0, "Shin.L", 45.0, 20.0], "Thigh.R": [0.09, 1.0, "Shin.R", 45.0, 20.0],
	"Shin.L": [0.07, 0.7, "Foot.L", 60.0, 5.0], "Shin.R": [0.07, 0.7, "Foot.R", 60.0, 5.0]}
var _death_velocity := Vector3.ZERO      # the body's velocity at the moment of death: the ragdoll carries it on
var _still_t := 0.0
var _bone_sim: PhysicalBoneSimulator3D
var _bone_phys := {}
var _floor_slab: StaticBody3D

func _start_bone_ragdoll() -> void:
	var skel := _rig.skel
	_model.scale = Vector3.ONE      # the skinned runner is never mirrored (it turns by yaw), physics needs unit scale
	skel.force_update_all_bone_transforms()
	_bone_sim = PhysicalBoneSimulator3D.new()
	_bone_sim.name = "BoneRagdoll"
	skel.add_child(_bone_sim)
	for n in BONE_PHYS:
		var i := skel.find_bone(n)
		if i < 0:
			i = skel.find_bone(n.replace(".", "_"))
		if i < 0:
			continue
		var pb := PhysicalBone3D.new()
		pb.name = n.replace(".", "_")
		pb.bone_name = skel.get_bone_name(i)
		var big := 1.6 if kind == "heavy" else 1.0      # the heavy is 2.4 m tall and broad
		pb.mass = float(BONE_PHYS[n][1]) * big * big
		pb.friction = 0.9
		pb.bounce = 0.0
		pb.linear_damp = 0.6
		pb.angular_damp = 3.0
		pb.collision_layer = 0
		pb.collision_mask = 1 | RAGDOLL_FLOOR
		var spec: Array = BONE_PHYS[n]
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE if n != "Hips" else PhysicalBone3D.JOINT_TYPE_NONE
		if pb.joint_type == PhysicalBone3D.JOINT_TYPE_CONE:
			pb.set("joint_constraints/swing_span", float(spec[3]))
			pb.set("joint_constraints/twist_span", float(spec[4]))
			pb.set("joint_constraints/bias", 0.3)
			pb.set("joint_constraints/softness", 0.8)
			pb.set("joint_constraints/relaxation", 1.0)
		# the capsule runs from the bone's head to the named bone (in this bone's rest frame), or 0.3 m along it for the head
		var dir := Vector3(0, 0.3, 0)
		var to := skel.find_bone(String(spec[2]).replace(".", "_")) if String(spec[2]) != "" else -1
		if String(spec[2]) != "" and skel.find_bone(String(spec[2])) >= 0:
			to = skel.find_bone(String(spec[2]))
		if to >= 0:
			dir = skel.get_bone_global_rest(i).affine_inverse() * skel.get_bone_global_rest(to).origin
		var shape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = float(spec[0]) * big
		cap.height = maxf(dir.length() - 0.03, cap.radius * 2.0 + 0.01)      # a little short of the next joint: neighbours never start overlapping
		shape.shape = cap
		shape.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())), dir * 0.5)
		pb.add_child(shape)
		_bone_sim.add_child(pb)
		pb.global_transform = skel.global_transform * skel.get_bone_global_pose(i)
		_bone_phys[n] = pb
	if not arena:      # a floor under the drawn lane for as long as the body lies there
		_floor_slab = StaticBody3D.new()
		_floor_slab.top_level = true
		_floor_slab.collision_layer = RAGDOLL_FLOOR
		_floor_slab.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(8.0, 0.2, 4.0)
		cs.shape = box
		_floor_slab.add_child(cs)
		add_child(_floor_slab)
		_floor_slab.global_position = Vector3(global_position.x, _floor_y - 0.1, _vz)
	_bone_sim.physical_bones_start_simulation()
	_bone_sim.influence = 0.0      # the simulator would copy whole transforms (stretching the skin where a joint gives): _pose_from_bones copies rotations only
	# every piece takes the same velocity (the body's own at death, plus a small nudge away from the shot): differing kicks between
	# jointed pieces are what made the body fly apart
	var away := Vector3(-1 if _face > 0 else 1, 0, 0)
	if Game.player:
		away = global_position - (Game.player as Node3D).global_position
		away.y = 0.0
		if not arena:
			away.z = 0.0
	var v0 := _death_velocity * 0.6 + (away.normalized() * 0.9 if away.length() > 0.01 else Vector3.ZERO) + Vector3(0, 0.5, 0)
	for n in _bone_phys:
		var pb: PhysicalBone3D = _bone_phys[n]
		pb.linear_velocity = v0
		pb.angular_velocity = Vector3.ZERO
	_ragdolls.append(self)

# The skeleton follows the physical bones by rotation only: every bone keeps its rest length and its place at the parent's joint,
# so however much a physics joint gives, the skin never stretches like plasticine. Only the hips take the body's position.
func _pose_from_bones() -> void:
	var skel := _rig.skel
	var inv := skel.global_transform.affine_inverse()
	for n in BONE_PHYS:
		if not _bone_phys.has(n):
			continue
		var pb: PhysicalBone3D = _bone_phys[n]
		var i := skel.find_bone(pb.bone_name)
		var want := inv * pb.global_transform
		if n == "Hips":
			skel.set_bone_global_pose(i, Transform3D(want.basis.orthonormalized(), want.origin))
			continue
		var parent := skel.get_bone_parent(i)
		var pg := skel.get_bone_global_pose(parent).basis.orthonormalized()
		var local := pg.inverse() * want.basis.orthonormalized()
		skel.set_bone_pose_position(i, skel.get_bone_rest(i).origin)
		skel.set_bone_pose_rotation(i, local.get_rotation_quaternion())

# Hold the pose the body fell into, then stop the physics.
func _freeze_bone_ragdoll() -> void:
	_pose_from_bones()
	_bone_sim.physical_bones_stop_simulation()
	_bone_sim.active = false
	if is_instance_valid(_floor_slab):
		_floor_slab.queue_free()


func _part_bounds(part: Node3D) -> AABB:
	var bounds := AABB()
	var found := false
	for node in [part] + part.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var local := part.global_transform.affine_inverse() * mesh_instance.global_transform * mesh_instance.mesh.get_aabb()
		bounds = local if not found else bounds.merge(local)
		found = true
	return bounds if found else AABB(Vector3(-0.2, -0.3, -0.15), Vector3(0.4, 0.6, 0.3))

static func _ragdoll_material() -> PhysicsMaterial:
	if _shard_material == null:
		var material := PhysicsMaterial.new()
		material.friction = 0.8
		material.bounce = 0.15
		_shard_material = material
	return _shard_material

func _update_ragdoll(delta: float) -> void:
	if _ragdoll_done:
		return
	_ragdoll_elapsed += delta
	if _bone_sim:
		_pose_from_bones()
		var calm := _ragdoll_elapsed > 0.4
		for n in _bone_phys:
			var pb: PhysicalBone3D = _bone_phys[n]
			if pb.linear_velocity.length() > 0.2 or pb.angular_velocity.length() > 0.5:
				calm = false
		_still_t = _still_t + delta if calm else 0.0
		if _ragdoll_elapsed >= 3.0 or _still_t > 0.4:
			_freeze_ragdoll()
			_death_landed = true
			_death_impact()
		return
	var settled := _ragdoll_torso == null or (_ragdoll_torso.linear_velocity.length() < 0.15 and _ragdoll_torso.angular_velocity.length() < 0.3)
	if _ragdoll_elapsed >= 1.6 or settled:
		_freeze_ragdoll()
		_death_landed = true
		_death_impact()

func _freeze_ragdoll() -> void:
	if _ragdoll_done:
		return
	_ragdoll_done = true
	if _bone_sim:
		_freeze_bone_ragdoll()
		return
	var low := INF
	for body in _ragdoll_bodies:
		if is_instance_valid(body):
			var visual := body.get_node_or_null("Visual") as Node3D
			if visual:
				low = minf(low, _visual_low_y(visual))
	var drop := 0.0
	if low > _floor_y + 0.12 and low < INF:      # frozen in mid-air by the time limit: the whole body sinks to the ground instead of hanging there
		drop = _floor_y - 0.04 - low
	for body in _ragdoll_bodies:
		if is_instance_valid(body):
			body.global_position.y += drop
			body.freeze = true
			body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
			body.collision_mask = 0
			var visual := body.get_node_or_null("Visual") as Node3D
			if visual:
				var body_low := _visual_low_y(visual)
				if body_low < _floor_y - 0.04:
					body.global_position.y += _floor_y - 0.04 - body_low
			if body.global_position.y < _floor_y:
				body.global_position.y = _floor_y

func _visual_low_y(root: Node) -> float:
	var low := INF
	if root is MeshInstance3D:
		var mesh_instance := root as MeshInstance3D
		if mesh_instance.mesh:
			var bounds := mesh_instance.global_transform * mesh_instance.mesh.get_aabb()
			low = bounds.position.y
	for child in root.get_children():
		low = minf(low, _visual_low_y(child))
	return low

func _break_drone() -> void:
	if not _drone_shards.is_empty():
		return
	var pieces: Array[Node3D] = []
	for part_name in ["Body", "Jaw", "Eye", "Rotor", "PlateL", "PlateR", "Plate"]:
		var piece := _model.get_node_or_null(part_name) as Node3D
		if piece and piece not in pieces:
			pieces.append(piece)
	if pieces.size() < 5:
		for part_name in ["Spin", "ArmL", "ArmR", "Tail"]:
			var piece := _model.get_node_or_null(part_name) as Node3D
			if piece and piece not in pieces:
				pieces.append(piece)
	if pieces.is_empty():
		pieces.append(_model)
	for piece in pieces:
		if _drone_shards.size() >= 7:
			break
		var shard := RigidBody3D.new()
		shard.name = "DroneShard"
		shard.collision_layer = 0
		shard.collision_mask = 1
		shard.mass = 0.25
		shard.linear_damp = 0.15
		shard.angular_damp = 0.8
		shard.continuous_cd = true
		shard.physics_material_override = _ragdoll_material()
		add_child(shard)
		shard.add_to_group("ragdoll_body")
		shard.global_transform = piece.global_transform
		if not arena:
			shard.global_position.z = 0.0      # same as the ragdoll: the floor only reaches z = 3, the drawn lane is farther
			shard.axis_lock_linear_z = true
		piece.reparent(shard, true)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		var bounds := _part_bounds(piece)
		box.size = Vector3(maxf(0.12, bounds.size.x), maxf(0.12, bounds.size.y), maxf(0.12, bounds.size.z))
		shape.shape = box
		shape.position = bounds.get_center()
		shard.add_child(shape)
		var away := (shard.global_position - global_position).normalized()
		if away.length() < 0.1:
			away = Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)).normalized()
		shard.linear_velocity = away * randf_range(3.0, 6.0) + Vector3.UP * 2.0
		shard.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
		_drone_shards.append(shard)
		var fade := shard.create_tween()
		fade.tween_interval(1.6)
		fade.tween_property(shard, "scale", Vector3.ZERO, 0.4)
		fade.tween_callback(shard.queue_free)

# Where the body actually is on the ground: the model is drawn deeper in z than the physics body in side mode (_vz), and it lies away from its pivot.
func _body_ground() -> Vector3:
	if _bone_sim and _rig:
		var hp: Vector3 = (_bone_phys["Hips"] as PhysicalBone3D).global_position if _bone_phys.has("Hips") else _model.global_position
		return Vector3(hp.x, _floor_y, hp.z)
	if death_style == "D" and _ragdoll_torso and is_instance_valid(_ragdoll_torso) and not arena:
		return Vector3(_ragdoll_torso.global_position.x, _floor_y, _vz)      # the ragdoll's physics sit in z = 0, the picture in the lane
	var c := _model.to_global(Vector3(0.0, float(cfg.height) * 0.3, 0.0))
	return Vector3(c.x, _floor_y, c.z)

# After the impact: a few twitches, sparks and a wisp of smoke from the wound.
func _twitch() -> void:
	var tt := create_tween()
	tt.set_loops(3)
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
	var gp := _body_ground()
	var stain := DeathFx.stain(scene, Vector3(gp.x, gp.y + 0.025, gp.z), kind)
	_stains.append(stain)
	Fx.burst(Vector3(gp.x, gp.y + 0.08, gp.z), Color(0.68, 0.08, 0.55) if kind == "runner" else Color(0.15, 0.72, 0.82), 10, 2.3, 0.07, 0.55, 3.0)

const RECYCLE_T := 1.8      # the saucer's whole visit, from arrival to departure (the task allows at most 2 s)
const BEAM_COL := Color(0.55, 1.0, 0.8)
var _stains: Array[Node3D] = []      # the puddle and its droplets: the beam takes them too
static var _saucer_parts: Array = []

# Recycling: a small saucer drops in above the body and shines a cone of light down on it. The body glows, lifts, shrinks and
# goes up the beam in sparks, the puddle dries up, the beam closes and the saucer zips away. RECYCLE_T in all.
func _recycle() -> void:
	var heavy := kind == "heavy"
	var mid := _body_ground() + Vector3(0, 0.3, 0) if _bone_sim else _ragdoll_torso.global_position if death_style == "D" and _ragdoll_torso else _model.to_global(Vector3(0.0, float(cfg.height) * 0.5, 0.0))      # center of the fallen body
	var g := _body_ground() if _bone_sim or (death_style == "D" and _ragdoll_torso) else Vector3(mid.x, _floor_y, mid.z)
	var r := 1.5 if heavy else (0.7 if kind == "drone" else 0.9)       # beam radius on the ground
	var h := 3.6 if heavy else 3.0                                      # saucer height above the body
	var fx := Node3D.new()
	fx.top_level = true      # does not turn with the fallen body; freed with it
	add_child(fx)
	fx.global_transform = Transform3D(Basis(), g)
	var ufo := _saucer()
	ufo.scale = Vector3.ONE * (1.3 if heavy else 1.0)
	fx.add_child(ufo)
	var side := 1.0 if randf() < 0.5 else -1.0
	ufo.position = Vector3(-3.5 * side, h + 3.0, 0.0)
	var beam_mat := _beam_material()
	var beam := MeshInstance3D.new()
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cone := CylinderMesh.new()
	cone.top_radius = 0.18
	cone.bottom_radius = r
	cone.height = h - 0.1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = beam_mat
	beam.mesh = cone
	beam.position.y = (h - 0.1) * 0.5
	beam.scale = Vector3(0.0, 1.0, 0.0)
	fx.add_child(beam)
	var pool_mat := _beam_material()
	var pool := MeshInstance3D.new()
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc := CylinderMesh.new()
	disc.top_radius = r
	disc.bottom_radius = r
	disc.height = 0.01
	disc.material = pool_mat
	pool.mesh = disc
	pool.position.y = 0.04
	pool.scale = Vector3(0.0, 1.0, 0.0)
	fx.add_child(pool)
	Sfx.play_at("zap", g.x, -6.0, 0.6)
	var tw := create_tween().set_parallel(true)
	# 0.0-0.3 the saucer arrives, 0.25 the beam opens
	tw.tween_property(ufo, "position", Vector3(0.0, h, 0.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float): ufo.rotation.z = 0.12 * sin(t * 14.0) * (1.0 - t * 0.5), 0.0, 1.0, RECYCLE_T)
	tw.tween_property(beam, "scale", Vector3.ONE, 0.15).set_delay(0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(beam_mat, "albedo_color:a", 0.32, 0.15).set_delay(0.25)
	tw.tween_property(pool, "scale", Vector3.ONE, 0.2).set_delay(0.3)
	tw.tween_property(pool_mat, "albedo_color:a", 0.5, 0.2).set_delay(0.3)
	# 0.35-0.8 the body lights up; 0.6-1.35 it lifts and shrinks into the beam; the puddle dries up
	tw.tween_method(func(v: float): Art.set_flash(_model, v), 0.0, 1.0, 0.45).set_delay(0.35)
	if death_style == "D" and not _ragdoll_bodies.is_empty():
		# the ragdoll's parts are lit, lifted and shrunk into the beam like the old single body (they were left lying until the node vanished)
		for body in _ragdoll_bodies:
			var vis := body.get_node_or_null("Visual") as Node3D
			if vis == null:
				continue
			var pivot := vis.position
			tw.tween_method(func(v: float): Art.set_flash(vis, v), 0.0, 1.0, 0.45).set_delay(0.35)
			tw.tween_property(vis, "position:y", pivot.y + 0.7, 0.75).set_delay(0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(vis, "scale", Vector3.ONE * 0.02, 0.75).set_delay(0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if _bone_sim:      # the frozen skinned body is lit, lifted and shrunk into the beam about the spot where it lies
		var orig := _model.global_transform
		var at := g + Vector3(0, 0.2, 0)
		var shrink := func(v: float):
			if is_instance_valid(_model):
				_model.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * v), at * (1.0 - v) + Vector3(0, 0.7 * (1.0 - v), 0)) * orig
		tw.tween_method(shrink, 1.0, 0.02, 0.75).set_delay(0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	elif death_style != "D" or kind == "drone":
		tw.tween_property(self, "position:y", position.y + 0.7, 0.75).set_delay(0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(_model, "scale", _model.scale * 0.02, 0.75).set_delay(0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	for s in _stains:
		if is_instance_valid(s):
			tw.tween_property(s, "scale", Vector3.ZERO, 0.45).set_delay(0.7 + randf() * 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in 9:      # sparks drift up the beam
		tw.tween_callback(func():
			if is_instance_valid(_model):
				var c := g + Vector3(0.0, float(cfg.height) * 0.3, 0.0)
				Fx.burst(c, BEAM_COL, 5, 1.0, 0.05, 0.7, -6.0)).set_delay(0.45 + i * 0.1)
	tw.tween_callback(func(): Fx.flash(g + Vector3(0, h * 0.5, 0), BEAM_COL, 2.0, 0.12)).set_delay(1.35)
	# 1.35-1.55 the beam closes, 1.5-1.8 the saucer leaves
	tw.tween_property(beam, "scale", Vector3(0.0, 1.0, 0.0), 0.2).set_delay(1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(pool_mat, "albedo_color:a", 0.0, 0.2).set_delay(1.35)
	tw.tween_property(ufo, "position", Vector3(4.0 * side, h + 4.5, 0.0), 0.3).set_delay(1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ufo, "scale", Vector3.ZERO, 0.3).set_delay(1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

static func _beam_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = Color(BEAM_COL.r, BEAM_COL.g, BEAM_COL.b, 0.0)
	return m

# The recycling saucer: a flat metal disc, a glowing dome and a ring of lights. Meshes and materials are shared.
static func _saucer() -> Node3D:
	if _saucer_parts.is_empty():
		var hull := SphereMesh.new()
		hull.radius = 0.55
		hull.height = 0.2
		hull.material = Art.shiny(Color(0.62, 0.66, 0.72), 0.8, 0.3)
		var dome := SphereMesh.new()
		dome.radius = 0.22
		dome.height = 0.26
		var dm := StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.albedo_color = BEAM_COL
		dome.material = dm
		var lamp := SphereMesh.new()
		lamp.radius = 0.05
		lamp.height = 0.1
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.albedo_color = Color(1.0, 0.85, 0.3)
		lamp.material = lm
		_saucer_parts = [hull, dome, lamp]
	var root := Node3D.new()
	var parts: Array = [[_saucer_parts[0], Vector3.ZERO], [_saucer_parts[1], Vector3(0, 0.08, 0)]]
	for k in 6:
		var a := TAU * k / 6.0
		parts.append([_saucer_parts[2], Vector3(cos(a) * 0.47, -0.01, sin(a) * 0.47)])
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.position = p[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root
