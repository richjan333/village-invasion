class_name Part4Boss
extends Node3D
# Part 4: the ship's commander on the bridge (docs/DESIGN_part3_talir.md §3.9), a bureaucrat who answers every hit with a stamp.
# Grey-box placeholder built from boxes (the Tripo model is on the list in docs/tripo_status.md §9). Not an Enemy: the hero's shots reach it through a
# Hurtbox on layer 4 (take_damage / beam_hit), so the Director and the Spawner never count it.
# Phase 1 (hp > 2/3): hides behind his desk, sends drones and runners, pops up to fire.
# Phase 2 (hp > 1/3): a shield deflects the carbine ("ZAMÍTNUTO"); one beam-gun hit (Paprskomet) pulls the shield down for a few seconds.
# Phase 3: no shield, he walks at the hero, swings the stamp and fires fans of bolts while the escort keeps coming.

signal defeated
signal phase_changed(phase: int)

const MAX_HP := 300
const ARENA_X0 := Part4Build.BRIDGE_X0 + 12.0
const ARENA_X1 := Part4Build.X1 - 4.0
const DESK_X := Part4Build.BOSS_X - 1.2
const HIDE_TIME := 3.6
const EXPOSE_TIME := 4.0
const STUN_TIME := 6.0
const ENEMY_CAP := 4

class Hurtbox extends StaticBody3D:
	var boss: Part4Boss
	func take_damage(amount: int, _kind := "") -> void:
		boss.take_damage(amount)
	func beam_hit(amount: int) -> void:
		boss.beam_hit(amount)

enum State { IDLE, HIDDEN, EXPOSED, STUNNED, DEAD }

var hp := MAX_HP
var phase := 1
var state := State.IDLE
var active := false
var shield_up := false
var player: Player
var spawner: Spawner
var hurtbox: Hurtbox
var deflects := 0
var _visual: Node3D
var _stamp_arm: Node3D
var _tag: Label3D
var _shield: MeshInstance3D
var _shield_mat: StandardMaterial3D
var _t := 0.0
var _state_t := 0.0
var _fire_cd := 1.5
var _spawn_cd := 2.0
var _swing := 0.0
var _swing_wind := 0.0
var _face := -1.0
var _flash := 0.0
var _last_line := -9.0

func setup(p: Player, s: Spawner) -> void:
	player = p
	spawner = s
	name = "Part4Boss"
	position = Vector3(DESK_X, 0.0, 0.0)
	_visual = Node3D.new()
	add_child(_visual)
	_build_body()
	hurtbox = Hurtbox.new()
	hurtbox.boss = self
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 3.0, 1.4)
	cs.shape = box
	cs.position.y = 1.5
	hurtbox.add_child(cs)
	add_child(hurtbox)
	_tag = Label3D.new()
	_tag.position = Vector3(0, 4.3, 0.2)
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.font_size = 48
	_tag.pixel_size = 0.0055
	_tag.modulate = Color("f4e0a0")
	_tag.outline_modulate = Color(0.1, 0.05, 0.1)
	_tag.outline_size = 10
	_tag.no_depth_test = true
	AlienScript.apply(_tag)
	add_child(_tag)
	_tag.visible = false
	_update_tag()
	visible = false

func _build_body() -> void:
	var official := Art.model("uv_official_commander", false)      # assets/tripo/story: rigid Body / Head / ArmL / ArmR like the Committee officials
	if official != null:
		_build_tripo(official)
	else:
		_build_boxes()

	_shield = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 2.3
	sph.height = 4.6
	sph.radial_segments = 24
	sph.rings = 12
	_shield.mesh = sph
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_mat.albedo_color = Color(1.0, 0.45, 0.8, 0.16)
	_shield.material_override = _shield_mat
	_shield.position.y = 1.9
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield.visible = false
	_visual.add_child(_shield)

# The Tripo commander; the stamp (right hand) and the clipboard (left hand) are added to his hand markers.
func _build_tripo(official: Node3D) -> void:
	_visual.add_child(official)
	_stamp_arm = official.get_node("ArmR") as Node3D
	var sk := Part2Kit.new(_stamp_arm)
	var hand := (_stamp_arm.get_node("HandR") as Node3D).position
	sk.box(hand + Vector3(0.0, -0.28, 0.0), Vector3(0.16, 0.5, 0.16), Color("7a5a3a"))
	sk.box(hand + Vector3(0.0, -0.62, 0.0), Vector3(0.6, 0.18, 0.6), Color("c0392b"), Color("c0392b"), 0.5)
	var ck := Part2Kit.new(official.get_node("ArmL") as Node3D)
	var lhand := (official.get_node("ArmL/HandL") as Node3D).position
	ck.box(lhand + Vector3(0.0, 0.05, 0.2), Vector3(0.5, 0.7, 0.05), Color("d7d2c0"))
	ck.box(lhand + Vector3(0.0, 0.28, 0.23), Vector3(0.3, 0.06, 0.02), Color("c0392b"))

func _build_boxes() -> void:
	var k := Part2Kit.new(_visual)
	var coat := Color("4a3a6a")
	var gold := Color("d6a93c")
	k.box(Vector3(-0.28, 0.6, 0), Vector3(0.4, 1.2, 0.45), Color("2a2740"))      # legs
	k.box(Vector3(0.28, 0.6, 0), Vector3(0.4, 1.2, 0.45), Color("2a2740"))
	k.box(Vector3(0, 1.75, 0), Vector3(1.3, 1.5, 0.8), coat)                     # the long coat
	k.box(Vector3(0, 1.1, 0.0), Vector3(1.5, 0.5, 0.9), coat)
	for i in 4:
		k.box(Vector3(0.0, 1.35 + i * 0.28, 0.42), Vector3(0.1, 0.1, 0.06), gold, gold, 0.6)      # buttons
	k.box(Vector3(0, 2.55, 0), Vector3(1.5, 0.22, 0.9), gold)                    # epaulettes
	var head := k.box(Vector3(0, 3.0, 0), Vector3(0.95, 0.85, 0.8), Color("b9a8d6"))
	head.name = "Head"
	for side in [-1, 1]:
		k.box(Vector3(side * 0.22, 3.05, 0.4), Vector3(0.3, 0.38, 0.06), Color("0b0b12"), Color("49fff0"), 1.2)      # big dark eyes
	k.box(Vector3(0, 3.58, 0), Vector3(1.1, 0.26, 0.9), Color("2a2f4a"))         # the peaked cap
	k.box(Vector3(0.15, 3.42, 0.4), Vector3(1.1, 0.08, 0.5), Color("2a2f4a"))
	k.box(Vector3(0, 3.62, 0.46), Vector3(0.22, 0.22, 0.05), gold, gold, 1.0)
	# the left arm holds a clipboard, the right one the stamp (it swings)
	k.box(Vector3(-0.86, 1.8, 0.2), Vector3(0.28, 1.0, 0.3), coat)
	k.box(Vector3(-0.98, 1.45, 0.55), Vector3(0.5, 0.7, 0.05), Color("d7d2c0"))
	k.box(Vector3(-0.98, 1.65, 0.58), Vector3(0.3, 0.06, 0.02), Color("c0392b"))
	_stamp_arm = Node3D.new()
	_stamp_arm.position = Vector3(0.86, 2.3, 0.2)
	_visual.add_child(_stamp_arm)
	var sk := Part2Kit.new(_stamp_arm)
	sk.box(Vector3(0.0, -0.5, 0), Vector3(0.28, 1.0, 0.3), coat)
	sk.box(Vector3(0.0, -1.15, 0), Vector3(0.18, 0.5, 0.18), Color("7a5a3a"))
	sk.box(Vector3(0.0, -1.5, 0), Vector3(0.7, 0.2, 0.7), Color("c0392b"), Color("c0392b"), 0.5)

# ------------------------------------------------------------------------------------------------ the fight

func start() -> void:
	active = true
	visible = true
	hp = MAX_HP
	phase = 1
	_tag.visible = true
	_set_state(State.HIDDEN)
	_update_tag()

func reset_fight() -> void:
	active = false
	visible = false
	_tag.visible = false
	hurtbox.collision_layer = 0
	state = State.IDLE
	hp = MAX_HP
	phase = 1
	shield_up = false
	_shield.visible = false
	position = Vector3(DESK_X, 0.0, 0.0)

func _set_state(s: int) -> void:
	state = s
	_state_t = 0.0
	match s:
		State.HIDDEN:
			hurtbox.collision_layer = 0
			_visual.position.y = -1.9      # ducked behind the desk
			if phase == 1:
				position.x = DESK_X
				_send_escort(2)
		State.EXPOSED, State.IDLE:
			hurtbox.collision_layer = 4
			_visual.position.y = 0.0
		State.STUNNED:
			hurtbox.collision_layer = 4
			_visual.position.y = 0.0
			_set_shield(false)

func _set_shield(on: bool) -> void:
	shield_up = on
	_shield.visible = on

func _physics_process(delta: float) -> void:
	if not active or state == State.DEAD or Game.state != Game.State.PLAY:
		return
	_t += delta
	_state_t += delta
	if _flash > 0.0:
		_flash -= delta
		_visual.position.x = sin(_t * 70.0) * 0.05
	else:
		_visual.position.x = 0.0
	if is_instance_valid(player) and not player.dead:
		var dx := player.global_position.x - global_position.x
		if absf(dx) > 0.3:
			_face = 1.0 if dx > 0.0 else -1.0
	_visual.scale.x = _face
	if shield_up:
		_shield_mat.albedo_color.a = 0.13 + 0.05 * sin(_t * 9.0)
	match phase:
		1:
			_phase1(delta)
		2:
			_phase2(delta)
		3:
			_phase3(delta)
	if _swing > 0.0:
		_swing -= delta
		_stamp_arm.rotation.z = -sin((1.0 - _swing / 0.4) * PI) * 2.0 * _face
	elif _swing_wind > 0.0:
		_swing_wind -= delta
		_stamp_arm.rotation.z = 0.9 * _face
		if _swing_wind <= 0.0:
			_stamp_hit()
	else:
		_stamp_arm.rotation.z = lerpf(_stamp_arm.rotation.z, 0.0, minf(delta * 8.0, 1.0))
	_tag.position.y = 4.3 + _visual.position.y

func _phase1(delta: float) -> void:
	if state == State.HIDDEN:
		if _state_t >= HIDE_TIME:
			_set_state(State.EXPOSED)
			_fire_cd = 0.6
	elif state == State.EXPOSED:
		_fire_cd -= delta
		if _fire_cd <= 0.0:
			_fire_fan(3, 0.16)
			_fire_cd = 1.5
		if _state_t >= EXPOSE_TIME:
			_set_state(State.HIDDEN)

func _phase2(delta: float) -> void:
	if state == State.STUNNED:
		_visual.position.y = 0.55 + 0.1 * sin(_t * 8.0)
		if _state_t >= STUN_TIME:
			_visual.position.y = 0.0
			_set_state(State.IDLE)
			_set_shield(true)
			_say("ŠTÍT OBNOVEN. Formulář B.")
		return
	_fire_cd -= delta
	_spawn_cd -= delta
	if _fire_cd <= 0.0:
		_fire_fan(3, 0.14)
		_fire_cd = 1.9
	if _spawn_cd <= 0.0:
		_send_escort(1)
		_spawn_cd = 7.0
	position.x = clampf(position.x + signf(sin(_t * 0.5)) * 0.6 * delta, ARENA_X0 + 20.0, ARENA_X1 - 2.0)

func _phase3(delta: float) -> void:
	_fire_cd -= delta
	_spawn_cd -= delta
	if state == State.STUNNED:
		_visual.position.y = 0.4 + 0.1 * sin(_t * 8.0)
		if _state_t >= 1.6:
			_set_state(State.IDLE)
		return
	if is_instance_valid(player) and not player.dead:
		var dx := player.global_position.x - global_position.x
		if absf(dx) > 2.0 and _swing_wind <= 0.0 and _swing <= 0.0:
			position.x = clampf(position.x + signf(dx) * 3.4 * delta, ARENA_X0, ARENA_X1)
		elif absf(dx) <= 2.3 and _swing_wind <= 0.0 and _swing <= 0.0 and _state_t > 0.8:
			_swing_wind = 0.5
			_state_t = 0.0
			_say("RAZÍTKO!")
	if _fire_cd <= 0.0:
		_fire_fan(5, 0.12)
		_fire_cd = 2.3
	if _spawn_cd <= 0.0:
		_send_escort(1)
		_spawn_cd = 8.0

func _stamp_hit() -> void:
	_swing = 0.4
	Sfx.play("hit", -2.0, 0.6)
	Game.add_shake(0.35)
	Fx.burst(global_position + Vector3(_face * 1.7, 0.4, 0.4), Color("e0584a"), 12, 4.0, 0.08, 0.4)
	if is_instance_valid(player) and absf(player.global_position.x - (global_position.x + _face * 1.6)) < 1.7 and player.global_position.y < 1.5:
		player.take_damage(18)

func _fire_fan(n: int, spread: float) -> void:
	if not is_instance_valid(player) or player.dead:
		return
	var from := global_position + Vector3(_face * 1.0, 2.0 + _visual.position.y, 0.0)
	var to := player.global_position + Vector3(0, 0.9, 0)
	var base := (to - from).normalized()
	var ang := atan2(base.y, base.x)
	for i in n:
		var a := ang + (float(i) - float(n - 1) * 0.5) * spread
		var p := Projectile.make()
		p.damage = 7
		p.velocity = Vector3(cos(a), sin(a), 0.0) * 8.0
		p.color = Color(1.0, 0.35, 0.75)
		get_tree().current_scene.add_child(p)
		p.global_position = from
	LightFx.muzzle(from, Color(1.0, 0.35, 0.75))
	Sfx.play_at("zap", from.x, -4.0, 0.7)

func _send_escort(n: int) -> void:
	if spawner == null or get_tree() == null:
		return
	var alive := get_tree().get_nodes_in_group("enemy").size()
	for i in n:
		if alive >= ENEMY_CAP:
			return
		var kind := "drone" if (phase == 1 and i == 0) or phase == 2 else "runner"
		spawner._spawn_at(kind, global_position.x - 24.0 - i * 3.0)
		alive += 1

# ------------------------------------------------------------------------------------------------ damage

func take_damage(amount: int, _kind := "") -> void:
	if not active or state == State.DEAD or state == State.HIDDEN:
		return
	if shield_up:
		deflects += 1
		_flash = 0.06
		_say("ZAMÍTNUTO", Color("ff8cc8"))
		Sfx.play("hit", -8.0, 1.8)
		Fx.burst(global_position + Vector3(0, 2.0, 0.5), Color(1.0, 0.5, 0.85), 4, 3.0, 0.05, 0.25)
		if Time.get_ticks_msec() / 1000.0 - _last_line > 12.0:
			_last_line = Time.get_ticks_msec() / 1000.0
			Game.say("Kája: Nic to s ním nedělá! Je tu něco, co ten štít sundá?", 3.0)
		return
	_hurt(amount)

func beam_hit(amount: int) -> void:
	if not active or state == State.DEAD or state == State.HIDDEN:
		return
	if shield_up:
		_set_state(State.STUNNED)
		Fx.burst(global_position + Vector3(0, 2.0, 0.5), Color(0.35, 1.0, 0.95), 14, 4.0, 0.08, 0.6)
		_say("ŠTÍT: PORUCHA", Color("8ffff0"))
		Game.say("Kája: Padá! Teď do něj!", 2.4)
		return
	if phase == 3 and state != State.STUNNED:
		_set_state(State.STUNNED)
	_hurt(int(amount * 1.3))

func _hurt(amount: int) -> void:
	hp -= amount
	_flash = 0.12
	Sfx.play("hit", -3.0, 0.8)
	Fx.burst(global_position + Vector3(0, 2.0, 0.5), Color(1.0, 0.8, 0.4), 6, 3.5, 0.05, 0.3)
	if randf() < 0.3:
		_say(["NEVYŘÍZENO", "REKLAMACE", "RAZÍTKO: NE", "PŘÍLOHA CHYBÍ"][randi() % 4], Color("ffd28a"))
	_update_tag()
	if hp <= 0:
		_die()
		return
	var np := 1 if hp > MAX_HP * 2 / 3 else (2 if hp > MAX_HP / 3 else 3)
	if np != phase:
		_enter_phase(np)

func _enter_phase(np: int) -> void:
	phase = np
	phase_changed.emit(np)
	_state_t = 0.0
	_swing = 0.0
	_swing_wind = 0.0
	_fire_cd = 1.2
	_spawn_cd = 1.5
	if np == 2:
		position.x = DESK_X - 6.0
		_set_state(State.IDLE)
		_set_shield(true)
		Game.say("Velitel: Žádost o zásah byla ZAMÍTNUTA. Zapínám ochranný štít, formulář B/7.", 3.6)
	elif np == 3:
		_set_shield(false)
		_set_state(State.IDLE)
		Game.say("Velitel: Tak dost! Osobně vás vyřídím. Razítkem!", 3.2)

func _die() -> void:
	state = State.DEAD
	active = false
	hurtbox.collision_layer = 0
	_set_shield(false)
	_say("VYŘÍZENO", Color("8ffff0"))
	_tag.visible = false
	for e in get_tree().get_nodes_in_group("enemy"):
		e.take_damage(9999)
	for b in get_tree().get_nodes_in_group("projectile"):
		b.queue_free()
	Fx.explosion(global_position + Vector3(0, 2.0, 0.5), Color(1.0, 0.45, 0.8), 1.5)
	var tw := create_tween()
	tw.tween_property(_visual, "rotation:z", -1.45 * _face, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_visual, "position:y", 0.9, 0.6)
	tw.tween_callback(func(): defeated.emit())

func _update_tag() -> void:
	var n := clampi(int(ceil(float(hp) / float(MAX_HP) * 10.0)), 0, 10)
	_tag.text = "VELITEL LODI  %s%s" % ["▮".repeat(n), "▯".repeat(10 - n)]

func _say(text: String, color := Color("ffe9a8")) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 56
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_modulate = Color(0.1, 0.03, 0.1)
	l.outline_size = 12
	l.no_depth_test = true
	l.position = global_position + Vector3(randf_range(-0.6, 0.6), 4.0, 0.8)
	get_tree().current_scene.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1.4, 1.0)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.0).set_delay(0.4)
	tw.tween_callback(l.queue_free)
