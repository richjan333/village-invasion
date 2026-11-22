class_name StageActor
extends Node3D
# A live staged character of part 2 (witnesses, the granny with the carpet beater, the hunter, the milkmaid). The zone builders only place baked,
# immobile props; this is the same model with its limbs alive: breathing and weight shift, a head that follows the hero, arm gestures, walking and,
# for the armed ones, aiming and firing. No collision and not in any combat group: it can neither be hit nor block anything.
#
# Arm angles: 0 = hanging down, PI / 2 = forward (the way the model faces), PI = straight up. Models with the gun rig (GunPivot + ArmB) and the old
# villagers (ArmL + ArmR) both end up on this scale.

const GUN_PARTS := ["barrel", "stock", "Lock_plate_detail", "Shotgun_receiver_and_trigger"]
const ACTIVE_RANGE := 70.0      # farther from the hero than this the actor sleeps (no per-frame work at all)

var model_name := ""
var role := ""
var model: Node3D
var loco: Locomotion
var facing := 1.0
var gun_visible := false
var busy := false              # a scripted walk / action is running: the idle glance stays off
var speaking := 0.0            # seconds of "talking" left: the near hand gestures and the head bobs
var _head: Node3D
var _near: Node3D
var _far: Node3D
var _near_is_gun := false
var _angles := [0.0, 0.0]       # current arm angles (near, far)
var _goals := [0.0, 0.0]
var _talk_arm := 0.0           # additive motion of the near arm while talking
var _wave := 0.0               # additive motion of the near arm (waving, recoil)
var _wave_far := 0.0
var _look := 0.0
var _look_goal := 0.0
var _look_t := randf() * 3.0
var _t := randf() * 10.0
var _bubble: Label3D
var _rifle: Node3D              # a carried long gun for models without a gun rig
var _aim := 0.0
var _kick := 0.0
var _walking := false

static func create(parent: Node, name_of_model: String, at: Vector3, yaw_deg := 0.0, role_name := "") -> StageActor:
	var a := StageActor.new()
	a.model_name = name_of_model
	a.role = role_name
	a.position = at
	a.rotation_degrees.y = yaw_deg
	a.name = "Actor_" + (role_name if role_name != "" else name_of_model)
	parent.add_child(a)
	if parent is Node3D and not "--no-overlapfix" in OS.get_cmdline_user_args():
		Part2Kit.note_actor(parent, at)      # trees and clutter placed on the same spot slide away
	return a

func _ready() -> void:
	add_to_group("stage_actor")
	model = Art.model(model_name, false)
	if model == null:
		model = Node3D.new()
	add_child(model)
	for g in model.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loco = Locomotion.new(model, "villager")
	_head = model.get_node_or_null("Head") as Node3D
	if _head == null:      # rigid Tripo figures (assets/tripo/story/uv_official_*) keep the head under Body
		_head = model.find_child("Head", true, false) as Node3D
	var gp := model.get_node_or_null("GunPivot") as Node3D
	if gp:
		_near = gp
		_far = model.get_node_or_null("ArmB") as Node3D
		_near_is_gun = true
		for part in GUN_PARTS:
			var n := gp.find_child(part, true, false) as Node3D
			if n:
				n.visible = false      # only the arm of the gun pivot: the figure has both arms and holds nothing
		gp.visible = true
		if _far:
			_far.visible = true
	else:
		_near = model.get_node_or_null("ArmL") as Node3D
		_far = model.get_node_or_null("ArmR") as Node3D
	_apply_arms()

# ------------------------------------------------------------------ pose

func set_arms(near_angle: float, far_angle: float) -> void:
	_goals = [near_angle, far_angle]

func rest_arms() -> void:
	_goals = [0.0, 0.0]

func _apply_arms() -> void:
	var n: float = _angles[0] + _talk_arm + _wave
	var f: float = _angles[1] + _wave_far
	if _near:
		_near.rotation.z = (n - PI / 2.0) if _near_is_gun else n
	if _far:
		_far.rotation.z = f

# Turn to face left (-1) or right (+1).
func face(dir: float) -> void:
	facing = 1.0 if dir >= 0.0 else -1.0

func _process(delta: float) -> void:
	var pl := Game.player as Node3D
	if pl == null or not visible:
		return
	if absf(pl.global_position.x - global_position.x) > ACTIVE_RANGE:
		return
	_t += delta
	if not _walking:
		loco.update(delta, 0.0, true, 0.0)
		loco.apply(facing, 1.0, false)
	if speaking > 0.0:
		speaking -= delta
	var talk := 1.0 if speaking > 0.0 else 0.0
	_talk_arm = lerpf(_talk_arm, (sin(_t * 7.0) * 0.35 + 0.35) * talk, minf(delta * 8.0, 1.0))
	for i in 2:
		_angles[i] = lerpf(_angles[i], _goals[i], minf(delta * 9.0, 1.0))
	if not busy:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = randf_range(1.5, 4.0)
			_look_goal = randf_range(-0.3, 0.3)
			if absf(pl.global_position.x - global_position.x) < 14.0 and randf() < 0.7:
				_look_goal = clampf((pl.global_position.x - global_position.x) * facing * 0.12, -0.35, 0.35)
	_look = lerpf(_look, _look_goal, minf(delta * 3.0, 1.0))
	if _head:
		_head.rotation.y = _look
		_head.rotation.z = sin(_t * 0.9) * 0.03 + talk * sin(_t * 8.0) * 0.03
	_kick = lerpf(_kick, 0.0, minf(delta * 9.0, 1.0))
	if _rifle:
		_rifle.rotation.z = _aim + _kick
	_apply_arms()

# ------------------------------------------------------------------ gestures (each returns when it is over)

func glance_at_hero(seconds := 2.0) -> void:
	var pl := Game.player as Node3D
	if pl:
		_look_goal = clampf((pl.global_position.x - global_position.x) * facing * 0.2, -0.4, 0.4)
		_look_t = seconds

func say(text: String, seconds := 3.0) -> void:
	speaking = seconds
	if is_instance_valid(_bubble):
		_bubble.queue_free()
	var l := Label3D.new()
	l.text = text
	l.font_size = 36
	l.pixel_size = 0.0085
	l.width = 420.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.outline_size = 10
	l.outline_modulate = Color(0.1, 0.06, 0.04)
	l.modulate = Color(1.0, 0.96, 0.82)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	l.no_depth_test = true
	l.render_priority = 12
	l.position = Vector3(0, 2.45, 0.35)
	add_child(l)
	_bubble = l
	var tw := l.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(l.queue_free)

# Both arms wave over the head (one wave, `seconds` long).
func wave(seconds := 1.6, both_arms := false) -> void:
	set_arms(2.7, 2.7 if both_arms else 0.0)
	var tw := create_tween()
	for i in int(seconds / 0.3):
		tw.tween_property(self, "_wave", 0.35, 0.15)
		if both_arms:
			tw.parallel().tween_property(self, "_wave_far", -0.35, 0.15)
		tw.tween_property(self, "_wave", -0.35, 0.15)
		if both_arms:
			tw.parallel().tween_property(self, "_wave_far", 0.35, 0.15)
	await tw.finished
	_wave = 0.0
	_wave_far = 0.0
	rest_arms()

# The near arm points in a direction (dir: -1 / 1 along x, rise: 0 level .. 1 steeply up) and holds it.
func point(dir: float, rise := 0.2, seconds := 1.6) -> void:
	face(dir)
	set_arms(PI / 2.0 + rise * 0.8, 0.0)
	await get_tree().create_timer(seconds).timeout
	rest_arms()

# Stamping papers: the far hand goes up and down three times, with a dull thump each.
func stamp(times := 3) -> void:
	for i in times:
		set_arms(0.0, 1.9)
		await get_tree().create_timer(0.25).timeout
		set_arms(0.0, 0.9)
		await get_tree().create_timer(0.12).timeout
		Sfx.play_at("rummage", global_position.x, -12.0, 0.7)
	rest_arms()

# Patting down the pockets (looking for a stamp, a pass ...): both hands flutter at the chest.
func pat_pockets(seconds := 2.0) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	var flip := false
	_look_goal = 0.3
	while Time.get_ticks_msec() < end and is_inside_tree():
		flip = not flip
		set_arms(0.9 if flip else 0.5, 0.5 if flip else 0.9)
		await get_tree().create_timer(0.18).timeout
	rest_arms()

# A shrug: both arms out a little, the head tilts.
func shrug(seconds := 1.2) -> void:
	set_arms(0.6, 0.6)
	_look_goal = 0.25
	await get_tree().create_timer(seconds).timeout
	rest_arms()

# ------------------------------------------------------------------ movement

# About-face on the spot (~0.26 s): the body turns toward the camera, the drawing flips while it faces us, and it turns on into the new direction.
func _turn_round(want: float) -> void:
	var old := facing
	var tw := create_tween()
	tw.tween_method(func(t: float):
		if t < 0.5:
			rotation.y = -old * (t * 2.0) * (PI / 2.0)
		else:
			facing = want
			rotation.y = -want * (2.0 - t * 2.0) * (PI / 2.0)
		loco.update(get_process_delta_time(), 0.0, true, 0.0)
		loco.apply(facing, 1.0, false), 0.0, 1.0, 0.26)
	await tw.finished
	facing = want
	rotation.y = 0.0

# Walk to a point (x and z, the floor is at y = 0 + the actor's own height). Returns when there. Speed in m/s.
func walk_to(target: Vector3, speed := 1.3, backwards := false) -> void:
	busy = true
	_walking = true
	var from := position
	var to := Vector3(target.x, from.y if is_nan(target.y) else target.y, target.z)
	var dist := from.distance_to(to)
	if dist > 0.05:
		if absf(to.x - from.x) > 0.1 and not backwards:
			var want := 1.0 if to.x > from.x else -1.0      # backwards: he keeps looking where he was looking
			if want != facing:
				await _turn_round(want)
		rotation.y = 0.0
		var tw := create_tween()
		tw.tween_method(func(t: float):
			position = from.lerp(to, t)
			loco.update(get_process_delta_time(), -speed if backwards else speed, true, 0.0)
			loco.apply(facing, 1.0, false), 0.0, 1.0, dist / speed)
		await tw.finished
	_walking = false
	busy = false

# Walk away (to `to`) and leave the stage for good: the actor is freed once he is far enough from the hero to be off screen.
func leave(to: Vector3, speed := 1.3) -> void:
	await walk_to(to, speed)
	queue_free()

# ------------------------------------------------------------------ guns

# Models without a gun rig (the old villagers) carry a long gun of their own, held in both hands at chest height.
func give_rifle(rifle_model := "carbine_e58", scale_f := 1.1) -> void:
	_rifle = Node3D.new()
	_rifle.position = Vector3(0.12, 1.12, 0.0)
	model.add_child(_rifle)
	var r := Art.model(rifle_model, false)
	if r:
		r.scale = Vector3.ONE * scale_f
		r.position = Vector3(0.35, 0.0, 0.0)
		_rifle.add_child(r)
		for g in r.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rifle.visible = false

# A small sidearm held in front of the chest for good (the gatehouse guard); nothing to aim, it is only to be seen.
func give_pistol() -> void:
	var pistol := Node3D.new()
	pistol.position = Vector3(0.34, 1.28, 0.05)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("22262a")
	for part in [[Vector3(0.26, 0.08, 0.05), Vector3(0.1, 0.0, 0.0)], [Vector3(0.06, 0.16, 0.05), Vector3(0.0, -0.1, 0.0)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0]
		b.material = dark
		m.mesh = b
		m.position = part[1]
		pistol.add_child(m)
	model.add_child(pistol)

# Raise the gun toward a point (world) and hold it there; call lower_gun() to put it down.
func aim_at(world_point: Vector3) -> void:
	var from := global_position + Vector3(0, 1.15, 0)
	var d := world_point - from
	if absf(d.x) > 0.05:
		facing = 1.0 if d.x > 0.0 else -1.0
	var ang := atan2(d.y, maxf(absf(d.x), 0.2))
	_aim = clampf(ang, -0.9, 1.2)
	if _rifle:
		_rifle.visible = true
		set_arms(PI / 2.0 + _aim, PI / 2.0 + _aim)
	elif _near_is_gun and _near:
		for part in GUN_PARTS:
			var n := (_near as Node3D).find_child(part, true, false) as Node3D
			if n:
				n.visible = true
		set_arms(PI / 2.0 + _aim, PI / 2.0 + _aim)
		gun_visible = true

func gun_visible_now() -> bool:
	return (_rifle != null and _rifle.visible) or gun_visible

func lower_gun() -> void:
	if _rifle:
		_rifle.visible = false
	if _near_is_gun and _near:
		for part in GUN_PARTS:
			var n := (_near as Node3D).find_child(part, true, false) as Node3D
			if n:
				n.visible = false
		gun_visible = false
	rest_arms()

# The muzzle in world space (for the tracer).
func muzzle() -> Vector3:
	var base := global_position + Vector3(0.0, 1.15, 0.0)
	return base + Vector3(cos(_aim) * 0.9 * facing, sin(_aim) * 0.9, 0.0)

# One shot at an enemy: recoil, tracer, flash, sound and the damage (a miss now and then, so the hero stays the main gun).
func fire_at(enemy: Enemy, damage: int, accuracy := 0.8) -> bool:
	if enemy == null or not is_instance_valid(enemy) or enemy.dead:
		return false
	aim_at(enemy.aim_point())
	_kick = -0.18
	_kick_gun_pivot()
	var from := muzzle()
	var end := enemy.visual_point()
	var hit := randf() < accuracy
	if not hit:
		end += Vector3(randf_range(-0.9, 0.9), randf_range(0.4, 1.0), 0.0)
	Fx.tracer(from, end, Color(1.0, 0.9, 0.6), 0.04, 0.14)
	Fx.burst(from, Color(0.95, 0.9, 0.8), 5, 1.4, 0.08, 0.5, -0.4)
	Fx.flash(from, Color(1.0, 0.85, 0.5), 2.0, 0.05)
	Sfx.play_at("npc_shot", global_position.x, -2.0, 0.8)
	if hit:
		var hp_before := enemy.hp
		enemy.take_damage(damage, "npc", self)
		return enemy.hp < hp_before
	return false

func _kick_gun_pivot() -> void:
	if _near_is_gun and _near:
		var tw := create_tween()
		tw.tween_property(self, "_wave", 0.22, 0.04)
		tw.tween_property(self, "_wave", 0.0, 0.18)
