class_name StageShooter
extends Node
# Support fire of a staged character (the hunter on his stand, the milkmaid at her window). It has a rhythm the player can read:
#   1. a target is chosen (an exposed alien in range, the one nearest to the hero first) and marked with a shrinking ally-green ring above it,
#   2. the gun is raised on it for `telegraph` seconds,
#   3. the shot: tracer, flash, bang, damage (misses now and then),
#   4. a pause, and after `mag` shots a reload (the gun is lowered, the shooter says so).
# Never targets burrowers that are underground and never fires while the hero is dead or the game is not in play.

signal fired(enemy: Enemy, hit: bool)
signal reloading

var actor: StageActor
var range_x := 24.0
var range_y := 9.0
var damage := 12
var accuracy := 0.75
var interval := 2.0
var telegraph := 0.5
var mag := 5
var reload_time := 2.5
var reload_line := "Přebíjím!"
var enabled := true
var keep_gun := false      # the gun stays raised between targets (a guard holding the barricade)
var shots := 0
var hits := 0
var state := "idle"
var _timer := 1.0
var _ammo := 5
var _target: Enemy
var _mark: MeshInstance3D
var _idle_for := 0.0

static func attach(a: StageActor, config := {}) -> StageShooter:
	var s := StageShooter.new()
	s.actor = a
	for key in config:
		s.set(key, config[key])
	s._ammo = s.mag
	s.name = "Shooter"
	a.add_child(s)
	return s

func _exit_tree() -> void:
	_clear_mark()

func target_ok(e: Enemy) -> bool:
	if e == null or not is_instance_valid(e) or e.dead:
		return false
	var p := actor.global_position
	if absf(e.global_position.x - p.x) > range_x or absf(e.global_position.y - p.y) > range_y + 3.0:
		return false
	if e._part2_ai and e.kind == "burrower" and String(e._part2_ai.state) != "exposed":
		return false      # underground: nothing to aim at
	return true

func pick_target() -> Enemy:
	var hero := Game.player as Node3D
	var best: Enemy = null
	var best_d := 1e9
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if not target_ok(e):
			continue
		var d := absf(e.global_position.x - (hero.global_position.x if hero else actor.global_position.x))
		if d < best_d:
			best_d = d
			best = e
	return best

func _physics_process(delta: float) -> void:
	if not enabled or not Game.part2 or Game.state != Game.State.PLAY or actor == null:
		return
	var hero := Game.player as Player
	if hero == null or hero.dead or absf(hero.global_position.x - actor.global_position.x) > actor.ACTIVE_RANGE:
		return
	match state:
		"idle":
			_timer -= delta
			var t := pick_target()
			if t == null:
				_idle_for += delta
				if keep_gun:
					actor.aim_at(actor.global_position + Vector3(actor.facing * 6.0, 2.6, 0.0))
				elif _idle_for > 1.5 and actor.gun_visible_now():
					actor.lower_gun()
				return
			_idle_for = 0.0
			if _timer <= 0.0:
				_target = t
				state = "telegraph"
				_timer = telegraph
				_show_mark(t)
		"telegraph":
			if not target_ok(_target):
				_clear_mark()
				state = "idle"
				_timer = 0.3
				return
			actor.aim_at(_target.aim_point())
			_follow_mark(delta)
			_timer -= delta
			if _timer <= 0.0:
				var hit := actor.fire_at(_target, damage, accuracy)
				shots += 1
				if hit:
					hits += 1
				fired.emit(_target, hit)
				_clear_mark()
				_ammo -= 1
				_timer = maxf(interval - telegraph, 0.2)
				state = "reload" if _ammo <= 0 else "idle"
				if state == "reload":
					_timer = reload_time
					actor.lower_gun()
					actor.say(reload_line, reload_time)
					reloading.emit()
		"reload":
			_timer -= delta
			if _timer <= 0.0:
				_ammo = mag
				state = "idle"
				_timer = 0.4
				Sfx.play_at("reload", actor.global_position.x, -9.0, 1.2)

# An ally-green aiming ring that closes in on the target's body for the length of the telegraph.
func _show_mark(e: Enemy) -> void:
	_clear_mark()
	_mark = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.4
	torus.rings = 20
	torus.ring_segments = 5
	_mark.mesh = torus
	_mark.rotation.x = PI / 2.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(.35, .82, .65)
	mat.no_depth_test = true
	mat.render_priority = 9
	_mark.material_override = mat
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(_mark)
	_follow_mark(0.0)

func _follow_mark(_delta: float) -> void:
	if _mark == null or not is_instance_valid(_target):
		return
	_mark.global_position = _target.visual_point()
	var k := clampf(_timer / maxf(telegraph, 0.01), 0.0, 1.0)      # 1 at the start, 0 at the shot
	_mark.scale = Vector3.ONE * lerpf(0.55, 2.2, k)

func _clear_mark() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null
