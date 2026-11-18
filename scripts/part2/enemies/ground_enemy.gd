extends RefCounted
# Only the presentation dives below ground; the CharacterBody always uses real floor collision.
const Models = preload("res://scripts/part2/enemies/ground_models.gd")
const DUST := Color("ad8961")
const RIDER_TELL := 0.8
const RIDER_REACH := 14.0
const BURROW_TELL := 1.0
const EXPOSED_TIME := 2.0
var e: Enemy
var state := "rest"
var timer := 0.6
var facing := 1.0
var heading := 1.0
var distance := 0.0
var hit_once := false
var dust_cd := 0.0
var sound_cd := 0.0
var clock := 0.0
var turn_from := 0.0
var eye: StaticBody3D
var wheel: Node3D
var drill: Node3D
var glow: Node3D
var glow_base_scale := Vector3.ONE
var mound: Node3D
var ring: MeshInstance3D

func _init(enemy: Enemy) -> void:
	e = enemy
	wheel = e._model.find_child("Wheel", true, false) as Node3D
	drill = e._model.find_child("Drill", true, false) as Node3D
	glow = e._model.find_child("Eye", true, false) as Node3D
	if glow:
		glow_base_scale = glow.scale
		if "--no-fx-ground-eye" in OS.get_cmdline_user_args():
			glow.visible = false
	if e.kind == "rider":
		eye = StaticBody3D.new()
		eye.set_script(preload("res://scripts/part2/enemies/eye_hitbox.gd"))
		eye.enemy = e
		eye.name = "EyeHitbox"
		eye.collision_layer = 4
		eye.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.28, 0.16, 0.42)
		shape.shape = box
		eye.add_child(shape)
		e.add_child(eye)
	else:
		state = "buried"
		timer = 1.4
		e.collision_layer = 0
		e._model.visible = false
		mound = Node3D.new()
		mound.name = "SoilMound"
		e.add_child(mound)
		var soil := Models.cylinder(mound, "Earth", Vector3(0, 0.09, 0), 0.6, 0.18, DUST)
		(soil.mesh as CylinderMesh).top_radius = 0.24
		for i in 4:
			Models.box(mound, "Clod%d" % i, Vector3((i - 1.5) * 0.26, 0.08, 0.27), Vector3(0.18, 0.13, 0.16), DUST.darkened(0.25))
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.85
		mesh.outer_radius = 0.94
		mesh.rings = 24
		mesh.ring_segments = 6
		ring = MeshInstance3D.new()
		ring.name = "EruptionWarning"
		ring.mesh = mesh
		ring.material_override = Fx._glow_mat(Models.GOLD, 1.2)
		ring.position.y = 0.04
		ring.visible = false
		e.add_child(ring)

func tick(delta: float) -> void:
	# Match ordinary enemies' pause/death behavior, and never start an unseen attack off screen.
	if Game.state != Game.State.PLAY:
		return
	clock += delta
	timer -= delta
	dust_cd -= delta
	sound_cd -= delta
	var pl := Game.player as Player
	e.target = pl if pl and pl.is_alive() else null
	if e._flash > 0:
		e._flash -= delta
		if e._flash <= 0:
			Art.set_flash(e._model, 0.0)
	if e.kind == "rider":
		e._damage_fx(delta)
		_rider(delta)
	else:
		_burrower(delta)

func _move(delta: float, speed: float) -> float:
	var previous := e.global_position.x
	e.velocity = Vector3(speed, 0 if e.is_on_floor() else e.velocity.y - Enemy.GRAVITY * delta, 0)
	e.move_and_slide()
	e.global_position.z = 0
	return absf(e.global_position.x - previous)

func _toward() -> float:
	return signf(e.target.global_position.x - e.global_position.x) if e.target else facing

func _gap() -> float:
	return absf(e.target.global_position.x - e.global_position.x) if e.target else INF

func _face(dir: float) -> void:
	if dir != 0:
		facing = dir
	e._face = facing
	# The burrower has a camera-facing eye and symmetric claws; only its lunge changes sides.
	e._model.rotation.y = (0 if facing > 0 else PI) if e.kind == "rider" else 0
	if eye:
		eye.position = Vector3(facing * 0.33, 0.77, 0)

func _dust(at: Vector3, count := 4) -> void:
	Fx.burst(at + Vector3(0, 0.09, 0), DUST, count, 1.5, 0.075, 0.45, 3.0)

func _rider(delta: float) -> void:
	var speed := 0.0
	match state:
		"rest":
			_face(_toward())
			if e.target and _gap() > 11.5:
				speed = facing * 2.4
			elif e.target and timer <= 0:
				state = "tell"
				timer = RIDER_TELL
				heading = facing
				Sfx.play_at("siren", e.position.x, -10, 1.8)
		"tell":
			# The heading is committed before the warning; no last-frame tracking.
			e._model.rotation.z = -heading * 0.18 * (1.0 - maxf(timer, 0) / RIDER_TELL)
			if timer <= 0:
				state = "charge"
				distance = 0
				hit_once = false
				Sfx.play_at("zap", e.position.x, -8, 1.6)
		"charge":
			speed = heading * 7.5
		"turn":
			e._model.rotation.z = lerpf(e._model.rotation.z, 0, minf(delta * 10, 1))
			e._model.rotation.y = turn_from + PI * (1 - clampf(timer / 0.6, 0, 1))
			if timer <= 0:
				_face(_toward())
				state = "rest"
				timer = 2.4 # turn + rest = three seconds before the next warning
	var before := e.global_position
	var travelled := _move(delta, speed)
	if state == "charge":
		distance += travelled
		_contact(before, 0.9, 18)
		var passed := e.target and (e.global_position.x - e.target.global_position.x) * heading > 1.7
		if distance >= RIDER_REACH or (speed != 0 and e.is_on_wall()) or passed:
			state = "turn"
			timer = 0.6
			turn_from = e._model.rotation.y
			Sfx.play_at("reload", e.position.x, -12, 1.5)
	if wheel:
		wheel.rotation.z -= travelled * heading / 0.33
	if glow is MeshInstance3D:
		var mesh := glow as MeshInstance3D
		var mat := mesh.get_surface_override_material(0) as ShaderMaterial
		if mat:
			if not mesh.has_meta("pulse_material"):
				mat = mat.duplicate()
				mesh.set_surface_override_material(0, mat)
				mesh.set_meta("pulse_material", true)
			mat.set_shader_parameter("emission_energy", 2.2 + sin(clock * 8.0) * 0.5 if state == "tell" else 1.5)
	if glow:
		glow.scale = glow_base_scale * (1.0 + 0.08 * sin(clock * 8.0) if state == "tell" else 1.0)
	if state in ["tell", "charge"]:
		if dust_cd <= 0:
			dust_cd = 0.1
			_dust(e.global_position - Vector3(heading * 0.4, 0, 0))
		if sound_cd <= 0:
			sound_cd = 0.28
			Sfx.play_at("zap", e.position.x, -19, 0.5)

func _contact(from: Vector3, height: float, damage: int, reach := 0.72) -> void:
	if hit_once or not e.target:
		return
	var p := e.target.global_position
	# Swept X interval: a low enemy can be jumped over, even on a slow physics frame.
	if p.x < minf(from.x, e.global_position.x) - reach or p.x > maxf(from.x, e.global_position.x) + reach:
		return
	if absf(p.z - e.global_position.z) > 0.8 or p.y >= e.global_position.y + height or p.y + 1.7 <= e.global_position.y:
		return
	var q := PhysicsRayQueryParameters3D.create(e.aim_point(), p + Vector3(0, 0.5, 0), 1)
	if not e.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	hit_once = true
	e.target.take_damage(damage, "melee")
	Sfx.play_at("hit", e.position.x, -5, 0.8)
	Fx.burst(p + Vector3(0, 0.5, 0), Models.GOLD, 6, 3, 0.06, 0.3)

func _burrower(delta: float) -> void:
	var speed := 0.0
	match state:
		"buried":
			if e.target and _gap() > 1.1:
				speed = _toward() * 3.8
			if e.target and timer <= 0 and (_gap() < 1.35 or e.is_on_wall()):
				state = "tell"
				timer = BURROW_TELL
				_face(_toward())
				ring.visible = true
				Sfx.play_at("rummage", e.position.x, -6, 0.7)
		"tell":
			# The warning is fixed in place for a full second: walk or jump clear.
			ring.scale = Vector3.ONE * (1 + 0.12 * sin(clock * 22))
			mound.position.x = sin(clock * 45) * 0.045
			if timer <= 0:
				state = "exposed"
				timer = EXPOSED_TIME
				hit_once = false
				e._model.position.y = -1.25
				e._model.visible = true
				e.collision_layer = 4
				mound.visible = false
				ring.visible = false
				_dust(e.global_position, 22)
				Sfx.play_at("bag_break", e.position.x, -5, 0.8)
		"exposed":
			e._model.position.y = -1.25 * maxf((timer - 1.75) / 0.25, 0)
			e._model.position.x = facing * 0.32 * maxf(0, 1 - absf(timer - 1.65) / 0.22)
			if timer <= 1.7 and not hit_once:
				_contact(e.global_position, 1.25, 12, 1.65)
				# A single eruption, never delayed contact damage throughout the safe window.
				hit_once = true
			if timer <= 0:
				state = "dive"
				timer = 0.35
				e.collision_layer = 0
				Sfx.play_at("rummage", e.position.x, -10, 0.8)
		"dive":
			e._model.position.y = -1.25 * (1 - maxf(timer, 0) / 0.35)
			if timer <= 0:
				state = "buried"
				timer = 1.6
				e._model.visible = false
				mound.visible = true
	_move(delta, speed)
	if drill:
		drill.rotation.y += delta * 14
	if state in ["buried", "tell", "dive"] and dust_cd <= 0:
		dust_cd = 0.12 if state == "tell" else 0.24
		_dust(e.global_position)
		if state == "tell" and _gap() < 12:
			Game.add_shake(0.025)
	if state == "buried" and absf(speed) > 0 and sound_cd <= 0:
		sound_cd = 0.65
		Sfx.play_at("rummage", e.position.x, -17, 0.6)
	if state == "exposed":
		e._damage_fx(delta)

func accept_hit(hit_kind: String, attacker: Node3D = null) -> bool:
	if e.kind == "burrower":
		return state == "exposed"
	if hit_kind == "eye" or state in ["rest", "turn"]:
		return true
	var pl := attacker if is_instance_valid(attacker) else Game.player as Node3D
	if pl:
		var incoming := pl.global_position - e.global_position
		incoming.y = 0
		if incoming.normalized().dot(Vector3(facing, 0, 0)) > 0.7:
			Fx.burst(e.global_position + Vector3(facing * 0.5, 0.45, 0), Models.GOLD, 9, 5, 0.035, 0.25)
			Sfx.play_at("hit", e.position.x, -5, 1.8)
			return false
	return true

func on_death() -> void:
	if eye:
		eye.collision_layer = 0
	if mound:
		mound.visible = false
	if ring:
		ring.visible = false
	e._model.visible = true
	e._model.position = Vector3.ZERO
