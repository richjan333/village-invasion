class_name Player
extends CharacterBody3D
# Side-view hero (a chubby 80s nerd): moves along X, aims with mouse or right
# stick, fires a slow, strong flintlock (hitscan). Crouching behind cover blocks
# projectiles and slowly heals.

signal ammo_changed(current: int, max_ammo: int, reloading: bool)
signal weapon_changed(id: String)
signal health_changed(current: int, max_health: int)
signal died

const SPEED := 4.6
const CROUCH_SPEED := 1.9
const RUN_ACCEL := 19.0      # getting going (m/s²), tapering off near the top speed: about 0.35 s from standstill
const BRAKE := 17.0          # letting go: he slows over a step or two (~0.27 s, ~0.6 m)
const TURN_BRAKE := 30.0     # pushing the other way: a short skid before he runs back
const AIR_ACCEL := 12.0
const AIR_DRAG := 3.0        # no input in the air: the jump keeps most of its momentum
const DASH_ACCEL := 32.0     # sprint to the next cover
const FLIP_RATE := 11.0      # turning around: the body squeezes through edge-on instead of snapping (~0.18 s)
const JUMP_VELOCITY := 7.6
const GRAVITY := 22.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12

const MAX_HEALTH := 100
# Weapons: the grandad's break-action flintlock (a cone of pellets, strong up close) and the Committee's carbine "Evidence 58" (precise semi-automatic).
# ammo = magazine, pellets x damage per shot, interval / reload in seconds, spread = half-cone in radians, muzzle = barrel length (m), kick = recoil push (m/s), semi = one shot per press.
const WEAPONS := {
	"flintlock": {"ammo": 2, "pellets": 9, "damage": 3, "interval": 0.6, "reload": 1.1, "spread": 0.09, "range": 40.0, "muzzle": 1.01, "kick": 2.0, "semi": false, "pitch": 1.0, "db": -2.0},
	"e58": {"ammo": 8, "pellets": 1, "damage": 14, "interval": 0.28, "reload": 1.65, "spread": 0.012, "range": 40.0, "muzzle": 0.96, "kick": 0.45, "semi": true, "pitch": 1.55, "db": -5.0},
	# the Public Security (VB) patrol car's service pistol: 7 rounds, no cooldown (as fast as the mouse button is clicked), weaker and shorter-ranged than the carbine
	"pistol": {"ammo": 7, "pellets": 1, "damage": 7, "interval": 0.0, "reload": 1.15, "spread": 0.03, "range": 30.0, "muzzle": 0.52, "kick": 0.7, "semi": true, "pitch": 1.3, "db": -4.0},
	# part 4: the saucer's lifting beam gun. A hit lifts an alien off the floor and drops it (target.beam_hit(damage)); targets without beam_hit take plain damage.
	"beam": {"ammo": 6, "pellets": 1, "damage": 22, "interval": 0.45, "reload": 1.7, "spread": 0.0, "range": 32.0, "muzzle": 0.8, "kick": 0.15, "semi": true, "pitch": 0.6, "db": -3.0, "beam": true},
}
const WEAPON_NAMES := {"flintlock": "BROKOVNICE", "e58": "KARABINA", "pistol": "PISTOLE", "beam": "PAPRSKOMET"}
const COVER_DASH_SPEED := 9.5
const PEEK_TIME := 0.5       # how long the hero stays popped up after firing from cover
const STAND_HEIGHT := 1.5
const CROUCH_HEIGHT := 1.0

var health := MAX_HEALTH
var weapon_id := "flintlock"
var owned: Array = ["flintlock"]      # weapons the hero carries; Q / mouse wheel cycles through them
var _ammo_store := {}                 # weapon -> rounds left in its magazine while it is holstered
var _w: Dictionary = WEAPONS.flintlock
var max_ammo := 2
var ammo := 2
var _shoot_prev := false
var reloading := false
var aim_dir := Vector2.RIGHT
var facing := 1
var dead := false
var locked := false        # intro / cutscenes
var riding := false        # on a vehicle that places him (Zetor ride): locked in place, but he still aims and shoots
var script_speed := 0.0    # walk-cycle speed while a cutscene moves the hero
var script_in_place := false   # dev (--cycle): the walk cycle runs at script_speed although nothing moves him
var stair_gait := false     # cutscene: lifted knees on a flight of stairs
var cutscene_lean := 0.0     # cutscene: extra spine pitch (- bends forward over a drawer, a bed, a bundle)
var cutscene_head := 0.0     # cutscene: extra head pitch (+ looks up at a shelf / out of the window)
var cutscene_squat := 0.0    # cutscene: 0 standing .. 1 down on his haunches (thighs forward, knees folded, hips lowered; the feet stay put)
var cutscene_arms := Vector2.ZERO   # cutscene gestures of the unarmed hero: extra forward swing of the near (x) and far (y) arm, rad
var cutscene_ear := 0.0             # 0..1: the near hand goes up to the ear (the phone call) instead of swinging (KajaTripo)
var has_gun := true
var carry_slow := 1.0      # < 1 while carrying something in both hands (NeighborMissions box)
const SLING_ANGLE := 2.35      # the rifle over the shoulder: barrel up and behind (radians in the gun pivot's plane)
var slung := false:      # the rifle hangs on the shoulder (walking through the house): no aiming, no shooting, both arms swing
	set(v):
		slung = v
		if _civil_arm != null:
			_civil_arm.visible = v or not has_gun
		if v and _arm_b:
			_arm_b.rotation.z = 0.0
var crouching := false
var covered := false
var in_cover := false       # snapped to a barricade (C); hidden from projectiles until the hero pops up to shoot
var exposed := false        # popped up out of cover (firing)
var dashing := false        # sprinting to the next cover
var cover_range := Vector2.ZERO
var _dash_range := Vector2.ZERO
var _peek := 0.0

# Input state; filled from the real input unless a bot drives the hero.
var inp := {"move": 0.0, "jump_pressed": false, "jump_held": false, "crouch": false, "shoot": false, "reload": false, "cover_pressed": false}
var bot := false
var god := false            # cheat (F1): no damage
var inf_ammo := false       # cheat (F2): never runs dry
var street_mode := false     # inside a side street (MilanRescue): the arena controls outside the square (Arena must not switch them off)
var death_hook := Callable()      # optional (MallMission): called instead of dying; returns true when it took over (revives the hero itself)
var arena := false          # the square (milestone 6): the hero moves in X and Z, aims over the ground and fires level, the camera looks down
var arena_aim := Vector3.RIGHT
var arena_min := Vector2(-1e9, -1e9)     # x / z limits of the arena (set by Arena once the fight begins)
var arena_max := Vector2(1e9, 1e9)
var test_aim_enabled := false
var test_aim := Vector2.RIGHT

var _coyote := 0.0
var _jump_buffer := 0.0
var _fire_cd := 0.0
var _reload_left := 0.0
var _hurt_cd := 0.0
var _regen_wait := 0.0
var _since_hurt := 99.0      # seconds since the last hit
var _calm_t := 0.0
const CALM_AFTER := 6.0      # quiet seconds before the open-air regeneration starts
const CALM_REGEN_CAP := 35   # ... and the health it stops at
var _anim := 0.0
var _ghosted := false
static var _ghost_mat: ShaderMaterial = null
var _clock := 0.0
var _was_on_floor := true
var _flashing := false
var _shape: CollisionShape3D
var _cap: CapsuleShape3D
var _model: Node3D
var _civil_arm: Node3D
var _gun_pivot: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_b: Node3D

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	axis_lock_linear_z = true
	Game.player = self
	_build_body()
	_apply_hero_highlight()
	add_child(HeroLight.new())
	ammo_changed.emit(ammo, max_ammo, reloading)
	health_changed.emit(health, MAX_HEALTH)

func _build_body() -> void:
	_shape = CollisionShape3D.new()
	_cap = CapsuleShape3D.new()
	_cap.radius = 0.42
	_cap.height = STAND_HEIGHT
	_shape.shape = _cap
	_shape.position.y = STAND_HEIGHT / 2.0
	add_child(_shape)
	_model = Art.model("hero")
	if _model == null:
		_model = Node3D.new()
	add_child(_model)
	_gun_pivot = _model.get_node_or_null("GunPivot") as Node3D
	if _gun_pivot == null:
		_gun_pivot = Node3D.new()
		_gun_pivot.position = Vector3(0.05, 1.1, 0.3)
		_model.add_child(_gun_pivot)
	_leg_l = _model.get_node_or_null("LegL") as Node3D
	_leg_r = _model.get_node_or_null("LegR") as Node3D
	_arm_b = _model.get_node_or_null("ArmB") as Node3D
	_model.set_meta("upper_body", _upper)            # the Tripo pose driver bends the spine, neck and head from it
	var ch := _gun_pivot.get_node_or_null("WeaponSocket/CarbineHands") as Node3D
	if ch:
		ch.visible = false                            # shown by equip_weapon("e58")

func _apply_hero_highlight() -> void:
	if "--nohighlight" in OS.get_cmdline_user_args():      # A/B screenshots
		return
	HeroHighlight.apply(_model)

var invulnerable := false

func set_invulnerable() -> void:
	invulnerable = true

func heal(amount: int) -> void:
	health = mini(health + amount, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)

# Hiding inside a family house: the hero vanishes and cannot be hurt.
func set_inside(on: bool) -> void:
	_model.visible = not on
	invulnerable = on

func is_alive() -> bool:
	return not dead

func aim_point() -> Vector3:
	return global_position + Vector3(0, 0.8 if not crouching else 0.5, 0)

func _read_input() -> void:
	if bot:
		return
	inp.move = Input.get_axis("move_left", "move_right")
	inp.jump_pressed = Input.is_action_just_pressed("jump")
	inp.jump_held = Input.is_action_pressed("jump")
	inp.crouch = Input.is_action_pressed("crouch")
	inp.shoot = Input.is_action_pressed("shoot")
	inp.reload = Input.is_action_just_pressed("reload")
	inp["switch"] = Input.is_action_just_pressed("switch_weapon")
	inp.cover_pressed = Input.is_action_just_pressed("cover")

func _physics_process(delta: float) -> void:
	_clock += delta
	_hurt_cd -= delta
	if riding and locked and not dead:
		Game.cover_prompt = ""
		_read_input()
		velocity = Vector3.ZERO
		_update_aim()
		_weapon(delta)
		_animate(delta)
		_flash_check()
		return
	if locked or dead:
		Game.cover_prompt = ""      # _cover() does not run while locked: a stale "C – krýt se" would hang over a cutscene
		_animate(delta)
		return
	_read_input()
	if arena:
		_arena_step(delta)
		_weapon(delta)
		_animate_arena(delta)
		_flash_check()
		return
	_update_aim()
	_cover_input(delta)
	_move(delta)
	_weapon(delta)
	_cover(delta)
	_animate(delta)
	_flash_check()

func _flash_check() -> void:
	if _hurt_cd > 0.0:
		Art.set_flash(_model, 1.0 if int(_clock * 20.0) % 2 == 0 else 0.0)
		_flashing = true
	elif _flashing:
		Art.set_flash(_model, 0.0)
		_flashing = false

func _move(delta: float) -> void:
	var on_floor := is_on_floor()
	var want_crouch: bool = (inp.crouch or (in_cover and not exposed) or dashing) and on_floor
	if want_crouch != crouching:
		crouching = want_crouch
		_cap.height = CROUCH_HEIGHT if crouching else STAND_HEIGHT
		_shape.position.y = _cap.height / 2.0
	var top := (CROUCH_SPEED if crouching else SPEED) * carry_slow
	var move_in := float(inp.move)
	if dashing:
		top = COVER_DASH_SPEED
		move_in = signf((_dash_range.x + _dash_range.y) / 2.0 - global_position.x)
	var vx0 := velocity.x
	if dashing:
		velocity.x = move_toward(velocity.x, move_in * top, DASH_ACCEL * delta)
	else:
		velocity.x = _approach(Vector2(velocity.x, 0.0), Vector2(move_in * top, 0.0), top, on_floor, delta).x
	_drive_acc = (velocity.x - vx0) / delta
	if not on_floor:
		velocity.y -= GRAVITY * delta
		_coyote -= delta
	else:
		_coyote = COYOTE_TIME
		if not _was_on_floor:
			if not Dust.puff(global_position, signf(velocity.x), 1.3, true):
				Fx.burst(global_position + Vector3(0, 0.05, 0), Color(0.8, 0.6, 0.5), 5, 1.5, 0.05, 0.3, 4.0)
	_was_on_floor = on_floor
	_jump_buffer -= delta
	if inp.jump_pressed:
		_jump_buffer = JUMP_BUFFER
	if _jump_buffer > 0.0 and _coyote > 0.0 and not crouching:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
		Sfx.play("jump", -10.0)
	if velocity.y > 0.0 and not inp.jump_held:
		velocity.y -= GRAVITY * 0.8 * delta
	move_and_slide()
	global_position.z = 0.0
	if in_cover:
		global_position.x = clampf(global_position.x, cover_range.x + 0.35, cover_range.y - 0.35)
	global_position.x = clampf(global_position.x, Game.level_min_x_value(), Game.level_max_x_value())

# Horizontal velocity toward the wanted one: speeding up eases in and tapers off near the top speed (a heavy lad gets going),
# letting go brakes over a step or two, pushing against the motion skids; in the air there is little grip.
func _approach(v: Vector2, target: Vector2, top: float, on_floor: bool, delta: float) -> Vector2:
	var rate: float
	if target.length_squared() < 0.0001:
		rate = BRAKE if on_floor else AIR_DRAG
	elif v.dot(target) < 0.0:
		rate = TURN_BRAKE if on_floor else AIR_ACCEL
	elif v.length() <= target.length():
		var f := clampf(v.length() / maxf(top, 0.1), 0.0, 1.0)
		rate = (RUN_ACCEL if on_floor else AIR_ACCEL) * (1.0 - 0.5 * f * f)
	else:
		rate = BRAKE if on_floor else AIR_DRAG      # faster than allowed (crouched down mid-run, a shot's kick)
	return v.move_toward(target, rate * delta)

func _update_aim() -> void:
	var pivot := _gun_pivot.global_position
	if test_aim_enabled or bot:
		if test_aim_enabled:
			aim_dir = test_aim.normalized()
	else:
		var stick := Input.get_vector("aim_left", "aim_right", "aim_down", "aim_up")
		if stick.length() > 0.35:
			aim_dir = stick.normalized()
		else:
			var cam := get_viewport().get_camera_3d()
			if cam:
				var mp := get_viewport().get_mouse_position()
				var origin := cam.project_ray_origin(mp)
				var ray := cam.project_ray_normal(mp)
				var hit: Variant = Plane(Vector3.BACK, global_position.z).intersects_ray(origin, ray)
				var enemy := _mouse_enemy(cam, mp)
				if enemy:
					hit = enemy.aim_point()
				if hit != null:
					var d := Vector2(hit.x - pivot.x, hit.y - pivot.y)
					if d.length() > 0.1:
						aim_dir = d.normalized()
	if absf(aim_dir.x) > 0.05:
		facing = 1 if aim_dir.x > 0.0 else -1

# Pick the drawn silhouette, then aim on the collision plane.
func _mouse_enemy(cam: Camera3D, mp: Vector2) -> Enemy:
	var best: Enemy = null
	var best_score := 1.0
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or cam.is_position_behind(e.visual_point()):
			continue
		var center := e.visual_point()
		var screen := cam.unproject_position(center)
		var half_width := screen.distance_to(cam.unproject_position(center + Vector3.RIGHT * float(e.cfg.radius)))
		var half_height := screen.distance_to(cam.unproject_position(center + Vector3.UP * float(e.cfg.height) * 0.5))
		var offset := (mp - screen) / Vector2(maxf(half_width, 1.0), maxf(half_height, 1.0))
		var score := offset.length_squared()
		if score < best_score:
			best_score = score
			best = e
	return best

func _weapon(delta: float) -> void:
	_fire_cd -= delta
	if inf_ammo and (ammo < max_ammo or reloading):
		ammo = max_ammo
		reloading = false
		_end_reload()
		ammo_changed.emit(ammo, max_ammo, false)
	_upper.reload_p = reload_progress()
	_upper.reload_kind = _reload_kind()      # the tipped gun and the lean come from HeroUpperBody, the hand path from KajaTripo
	if not has_gun:
		return
	if bool(inp.get("switch", false)) and owned.size() > 1:
		switch_weapon()
		return
	if reloading:
		if dev_reload_hold >= 0.0:      # dev: freeze the reload at this progress for screenshots
			_reload_left = float(_w.reload) * (1.0 - dev_reload_hold)
		else:
			_reload_left -= delta
		_reload_events()
		if _reload_left <= 0.0:
			_end_reload()
		return
	if inp.reload and ammo < max_ammo:
		_start_reload()
		return
	var pressed: bool = bool(inp.shoot) and (not bool(_w.semi) or bot or not _shoot_prev)      # semi-automatic: one shot per press (a bot just holds the button)
	_shoot_prev = bool(inp.shoot)
	if pressed and _fire_cd <= 0.0:
		shoot()

func _start_reload() -> void:
	reloading = true
	_reload_left = float(_w.reload)
	_reload_ev = 0
	ammo_changed.emit(ammo, max_ammo, reloading)

# How far the reload has got, 0..1.
func reload_progress() -> float:
	return 1.0 - clampf(_reload_left / maxf(float(_w.reload), 0.01), 0.0, 1.0) if reloading else -1.0

# A readable reload in beats (progress of the whole reload): the gun tips, the support hand pulls the old magazine and lets it fall,
# fetches a fresh one from the belt, pushes it home with a slap, racks the bolt and goes back to the fore-end.
# The same beat table drives the hand path in KajaTripo and HeroUpperBody (reload_p), the sounds and the props here.
const RELOAD_BEATS := {
	"mag": [{"p": 0.26, "e": "out"}, {"p": 0.46, "e": "fetch"}, {"p": 0.70, "e": "in"}, {"p": 0.84, "e": "rack"}],
	"pistol": [{"p": 0.26, "e": "out"}, {"p": 0.46, "e": "fetch"}, {"p": 0.70, "e": "in"}, {"p": 0.84, "e": "rack"}],
	"shells": [{"p": 0.2, "e": "out"}, {"p": 0.42, "e": "fetch"}, {"p": 0.64, "e": "in"}, {"p": 0.8, "e": "rack"}],
}
var _reload_ev := 0
var dev_reload_hold := -1.0
var _hand_mag: Node3D           # the fresh magazine / shells in the support hand (placed by KajaTripo each frame via reload_hand)
var reload_hand := Vector3.ZERO     # where the support hand is, in model space; written by KajaTripo while reloading
var reload_hand_basis := Basis.IDENTITY

func _reload_kind() -> String:
	return "pistol" if weapon_id == "pistol" else ("shells" if weapon_id == "flintlock" else "mag")

func _reload_events() -> void:
	var beats: Array = RELOAD_BEATS[_reload_kind()]
	var p := reload_progress()
	while _reload_ev < beats.size() and p >= float(beats[_reload_ev].p):
		_reload_beat(String(beats[_reload_ev].e))
		_reload_ev += 1

func _reload_beat(e: String) -> void:
	var kind := _reload_kind()
	match e:
		"out":
			Sfx.play("reload_out", -3.0, 1.15 if kind == "pistol" else (0.9 if kind == "shells" else 1.0))
			if kind == "shells":      # the opened shotgun drops its two spent shells
				for i in 2:
					Casings.eject(gun_pivot_position() + Vector3(0, 0.05, 0.08 * i), -float(facing) * 0.5, true)
			if kind == "mag" and _carbine_mag:
				_drop_magazine(_carbine_mag)
				_carbine_mag.visible = false
		"fetch":
			Sfx.play("reload", -9.0, 0.8)           # a rustle at the belt
			_show_hand_prop(true)
		"in":
			_show_hand_prop(false)
			Sfx.play("reload_in", -2.0, 1.25 if kind == "pistol" else (0.8 if kind == "shells" else 1.0))
			if kind == "mag" and _carbine_mag:
				_carbine_mag.visible = true
				var y0 := _carbine_mag.position.y
				_carbine_mag.position.y = y0 - 0.1
				create_tween().tween_property(_carbine_mag, "position:y", y0, 0.07)
			Game.add_shake(0.04)
		"rack":
			Sfx.play("reload_bolt", -3.0, 1.2 if kind == "pistol" else 1.0)
			if kind == "mag" and _carbine_bolt:
				var x0 := _carbine_bolt.position.x
				var tb := create_tween()
				tb.tween_property(_carbine_bolt, "position:x", x0 - 0.07, 0.12)
				tb.tween_property(_carbine_bolt, "position:x", x0, 0.05)

func _end_reload() -> void:
	reloading = false
	ammo = max_ammo
	_show_hand_prop(false)
	if _carbine_mag:
		_carbine_mag.visible = weapon_id == "e58"
	ammo_changed.emit(ammo, max_ammo, reloading)

# The spent magazine falls to the floor and fades out.
func _drop_magazine(mag: Node3D) -> void:
	var drop := Node3D.new()
	for mi in mag.find_children("*", "MeshInstance3D", true, false):
		var c := (mi as MeshInstance3D).duplicate() as MeshInstance3D
		c.global_transform = (mi as MeshInstance3D).global_transform
		drop.add_child(c)
	get_parent().add_child(drop)
	drop.global_position = mag.global_position
	drop.global_basis = mag.global_basis
	var floor_y := global_position.y + 0.04
	var t := create_tween()
	t.tween_property(drop, "global_position:y", floor_y + 0.05, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(drop, "global_position:x", drop.global_position.x - float(facing) * 0.12, 0.28)
	t.parallel().tween_property(drop, "rotation:z", drop.rotation.z + 1.2 * float(facing), 0.28)
	t.tween_interval(0.5)
	t.tween_callback(drop.queue_free)
	Sfx.play("reload", -14.0, 0.7)      # it clinks on the ground

func _show_hand_prop(on: bool) -> void:
	if on and _hand_mag == null:
		_hand_mag = _build_hand_mag()
		_model.add_child(_hand_mag)
	if _hand_mag:
		_hand_mag.visible = on
		_hand_mag.position = reload_hand
		_hand_mag.basis = reload_hand_basis

# A box magazine / a pair of shells, whatever the held weapon takes.
func _build_hand_mag() -> Node3D:
	var root := Node3D.new()
	root.name = "ReloadProp"
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.5, 0.54, 0.6)
	steel.roughness = 0.5
	steel.metallic = 0.3
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.85, 0.62, 0.2)
	brass.roughness = 0.35
	if weapon_id == "flintlock":
		for k in 2:
			var m := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.016
			c.bottom_radius = 0.016
			c.height = 0.07
			m.mesh = c
			m.material_override = brass
			m.position = Vector3(0.0, 0.0, -0.02 + 0.04 * k)
			m.rotation.z = PI / 2.0
			root.add_child(m)
	else:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.16, 0.034) if weapon_id != "pistol" else Vector3(0.036, 0.1, 0.026)
		m.mesh = b
		m.material_override = steel
		m.position = Vector3(0.0, -0.06 if weapon_id != "pistol" else -0.035, 0.0)
		root.add_child(m)
		var cap := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(0.05, 0.012, 0.03)
		cap.mesh = cb
		cap.material_override = brass
		cap.position = Vector3(0.0, 0.025 if weapon_id != "pistol" else 0.017, 0.0)
		root.add_child(cap)
	return root

func gun_pivot_position() -> Vector3:
	return _gun_pivot.global_position

# The pivot of the carbine as drawn: its +X runs along the barrel, its +Y is up (the torch is strapped to it).
func gun_pivot_transform() -> Transform3D:
	var socket := _gun_pivot.get_node_or_null("WeaponSocket") as Node3D
	return socket.global_transform if socket else _gun_pivot.global_transform

func muzzle_position() -> Vector3:
	return _gun_pivot.global_position + Vector3(aim_dir.x, aim_dir.y, 0.0) * float(_w.muzzle)

const TRACER_SLOPE := 0.22

func shoot() -> Dictionary:
	if arena:
		return _arena_shoot()
	if not has_gun or slung or ammo <= 0 or reloading or _fire_cd > 0.0:
		return {}
	ammo -= 1
	_fire_cd = float(_w.interval)
	if in_cover:
		_peek = PEEK_TIME
	var dir3 := Vector3(aim_dir.x, aim_dir.y, 0.0)
	var origin := _gun_pivot.global_position
	origin.z = 0.0
	var space := get_world_3d().direct_space_state
	var muzzle := muzzle_position()
	var hits := {}            # collider -> pellets that hit it (one take_damage call per target, so it flashes once)
	var result := {}
	var base_ang := atan2(dir3.y, dir3.x)
	for i in int(_w.pellets):
		var ang := base_ang + (0.0 if i == 0 else randf_range(-float(_w.spread), float(_w.spread)))
		var d := Vector3(cos(ang), sin(ang), 0.0)
		var query := PhysicsRayQueryParameters3D.create(origin, origin + d * float(_w.range), 1 | 4)
		query.exclude = [get_rid()]
		query.hit_from_inside = true
		var r := space.intersect_ray(query)
		if i == 0:
			result = r
		var end := origin + d * float(_w.range)
		if r:
			end = r.position
			var target: Object = r.collider
			if target and target.has_method("take_damage"):
				hits[target] = int(hits.get(target, 0)) + 1
			elif i < 3:
				Fx.burst(end, Color(1.0, 0.85, 0.5), 5, 2.5, 0.04, 0.25)
				if i == 0 and absf(r.normal.y) < 0.6:      # C1: the side view's shots leave a chip in a wall / a car / cover too (the square's arena had them already)
					HitMarks.add(end, r.normal, false, Color(0, 0, 0, 0), 0.8)
		if i < 4:
			var tr_end := end
			tr_end.z = muzzle.z + minf(absf(end.x - muzzle.x), 14.0) * TRACER_SLOPE      # everyone fires slightly toward the road
			if r and r.collider is Enemy:
				tr_end.z = (r.collider as Enemy).visual_point().z
			if bool(_w.get("beam", false)):
				Fx.tracer(muzzle, tr_end, Color(0.35, 1.0, 0.95), 0.14, 0.35)
			else:
				Fx.tracer(muzzle, tr_end)
	for t in hits:
		if is_instance_valid(t):
			var foe := t as Enemy
			var hp0 := foe.hp if foe else 0
			if bool(_w.get("beam", false)) and (t as Object).has_method("beam_hit"):
				(t as Object).beam_hit(int(hits[t]) * int(_w.damage))
			else:
				(t as Object).take_damage(int(hits[t]) * int(_w.damage))
			if foe and is_instance_valid(foe) and foe.hp < hp0:
				Game.hit_confirmed.emit(foe.dead)
	var beam_shot := bool(_w.get("beam", false))
	if not beam_shot and weapon_id != "flintlock":      # the carbine and the pistol throw a spent case out (scripts/casings.gd)
		Casings.eject(gun_pivot_position() + Vector3(0, 0.12, 0.1), -float(facing))
	Fx.flash(muzzle, Color(0.35, 1.0, 0.95) if beam_shot else Color(1.0, 0.7, 0.35), 4.0, 0.07)
	Fx.burst(muzzle, Color(0.5, 1.0, 0.95) if beam_shot else Color(0.9, 0.9, 0.95), 6, 1.6, 0.1, 0.6, -0.5)
	Fx.burst(muzzle + Vector3(aim_dir.x, aim_dir.y, 0) * 0.3, Color(0.75, 0.75, 0.78), 5, 0.7, 0.14, 1.2, -0.9)      # a wisp of powder smoke
	Sfx.play("zap" if beam_shot else "shot", float(_w.db), float(_w.pitch))
	Game.add_shake(0.16)
	_kick_gun()
	velocity.x -= aim_dir.x * float(_w.kick)
	ammo_changed.emit(ammo, max_ammo, reloading)
	if ammo <= 0:
		_start_reload()
	return result

# ------------------------------------------------------------------ the square: a top-down arena

func set_arena(on: bool) -> void:
	if arena == on:
		return
	arena = on
	axis_lock_linear_z = not on
	in_cover = false
	exposed = false
	covered = false
	dashing = false
	crouching = false
	_cap.height = STAND_HEIGHT
	_shape.position.y = STAND_HEIGHT / 2.0
	_model.rotation.y = 0.0
	_model.scale = Vector3.ONE
	_gun_pivot.rotation.z = 0.0
	if on:
		arena_aim = Vector3(1.0 if facing >= 0 else -1.0, 0.0, 0.0)
	else:
		global_position.z = 0.0
		velocity.z = 0.0

func _arena_step(delta: float) -> void:
	# aim: the mouse over the ground plane at chest height, or the right stick
	var pivot := global_position + Vector3(0, 1.05, 0)
	if test_aim_enabled:
		arena_aim = Vector3(test_aim.x, 0.0, -test_aim.y).normalized() if test_aim.length() > 0.01 else arena_aim
	elif not bot:
		var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if stick.length() > 0.35:
			arena_aim = Vector3(stick.x, 0.0, stick.y).normalized()
		else:
			var cam := get_viewport().get_camera_3d()
			if cam:
				var mp := get_viewport().get_mouse_position()
				var origin := cam.project_ray_origin(mp)
				var ray := cam.project_ray_normal(mp)
				var hit: Variant = Plane(Vector3.UP, pivot.y).intersects_ray(origin, ray)
				if hit != null:
					var d: Vector3 = (hit as Vector3) - pivot
					d.y = 0.0
					if d.length() > 0.3:
						arena_aim = d.normalized()
	# movement: WASD / arrows / left stick, in the world's X and Z (up on the screen is -Z)
	var mv := Vector2(float(inp.move), float(inp.get("move_z", 0.0)) if bot else 0.0)
	if not bot:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			mv.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			mv.y += 1.0
		var jy := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		if absf(jy) > 0.3:
			mv.y = jy
	if mv.length() > 1.0:
		mv = mv.normalized()
	var cam_yaw := 0.0
	var vcam := get_viewport().get_camera_3d()
	if vcam and "view_yaw" in vcam:
		cam_yaw = float(vcam.get("view_yaw"))
	if cam_yaw != 0.0 and not bot:      # the controls follow the camera (the bot already thinks in world axes): D goes to the screen's right, W away from the camera
		mv = Vector2(mv.x * cos(cam_yaw) + mv.y * sin(cam_yaw), -mv.x * sin(cam_yaw) + mv.y * cos(cam_yaw))
	var hv0 := Vector2(velocity.x, velocity.z)
	var hv := _approach(hv0, mv * SPEED, SPEED, is_on_floor(), delta)
	velocity.x = hv.x
	velocity.z = hv.y
	_drive_acc_v = (hv - hv0) / delta
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_min.x, arena_max.x)
	global_position.z = clampf(global_position.z, arena_min.y, arena_max.y)

func _arena_shoot() -> Dictionary:
	if not has_gun or ammo <= 0 or reloading or _fire_cd > 0.0:
		return {}
	ammo -= 1
	_fire_cd = float(_w.interval)
	var origin := global_position + Vector3(0, 1.05, 0)
	var base := Vector3(arena_aim.x, 0.0, arena_aim.z).normalized()
	var muzzle := origin + base * float(_w.muzzle)
	var space := get_world_3d().direct_space_state
	var hits := {}
	var result := {}
	var base_ang := atan2(base.z, base.x)
	for i in int(_w.pellets):
		var ang := base_ang + (0.0 if i == 0 else randf_range(-float(_w.spread), float(_w.spread)))
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var query := PhysicsRayQueryParameters3D.create(origin, origin + d * float(_w.range), 1 | 4)
		query.exclude = [get_rid()]
		query.hit_from_inside = true
		var r := space.intersect_ray(query)
		if i == 0:
			result = r
		var end := origin + d * float(_w.range)
		if r:
			end = r.position
			var target: Object = r.collider
			if target and target.has_method("take_damage"):
				hits[target] = int(hits.get(target, 0)) + 1
			elif Destructible.hit(target, end, int(_w.damage)):
				pass      # breakable cover takes the pellet
			elif i < 3:
				Fx.burst(end, Color(1.0, 0.85, 0.5), 5, 2.5, 0.04, 0.25)
				if target is Solid:
					HitMarks.add(end, r.normal)      # a chip in the wall
		if i < 4:
			Fx.tracer(muzzle, end)
	for t in hits:
		if is_instance_valid(t):
			var foe := t as Enemy
			var hp0 := foe.hp if foe else 0
			(t as Object).take_damage(int(hits[t]) * int(_w.damage))
			if foe and is_instance_valid(foe) and foe.hp < hp0:
				Game.hit_confirmed.emit(foe.dead)
	var beam_shot := bool(_w.get("beam", false))
	if not beam_shot and weapon_id != "flintlock":      # the carbine and the pistol throw a spent case out (scripts/casings.gd)
		Casings.eject(gun_pivot_position() + Vector3(0, 0.12, 0.1), -float(facing))
	Fx.flash(muzzle, Color(0.35, 1.0, 0.95) if beam_shot else Color(1.0, 0.7, 0.35), 4.0, 0.07)
	Fx.burst(muzzle, Color(0.5, 1.0, 0.95) if beam_shot else Color(0.9, 0.9, 0.95), 6, 1.6, 0.1, 0.6, -0.5)
	Sfx.play("shot", float(_w.db), float(_w.pitch))
	Game.add_shake(0.16)
	velocity -= base * 2.0
	ammo_changed.emit(ammo, max_ammo, reloading)
	if ammo <= 0:
		_start_reload()
	return result

func _animate_arena(delta: float) -> void:
	if dead:
		return
	var yaw := atan2(-arena_aim.z, arena_aim.x)
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, minf(delta * 16.0, 1.0))
	_model.position.z = 0.0
	_gun_pivot.rotation.z = 0.0
	if _loco == null:
		_loco = Locomotion.new(_model, "hero")
	# the body faces the aim: moving against it walks backwards, the acceleration is measured along it too
	var hv := Vector2(velocity.x, velocity.z)
	var look := Vector2(arena_aim.x, arena_aim.z).normalized()
	var sp := hv.length()
	if hv.dot(look) < -0.3 * sp:
		sp = -sp
	_loco.update(delta, sp, is_on_floor(), velocity.y, 0.0, _drive_acc_v.dot(look))
	_loco.apply(1.0)
	_upper.update(delta, _loco, sp, 0.0, has_gun and _gun_pivot.visible, is_on_floor())
	_gun_pivot.rotation.z = _upper.gun_angle
	if _loco.step_side >= 0 and absf(sp) > 1.0:
		Fx.burst(global_position + Vector3(0.0, 0.04, 0), Color(0.8, 0.65, 0.5), 2, 1.0, 0.05, 0.25, 3.0)
	_skid_dust(delta)
	if has_gun and _gun_pivot.visible and _arm_b:
		_arm_b.rotation.z = lerp_angle(_arm_b.rotation.z, PI / 2.0, minf(delta * 16.0, 1.0))

func take_damage(amount: int, kind := "") -> void:
	if dead or god or invulnerable or _hurt_cd > 0.0:
		return
	if covered and kind == "proj":
		return
	if _loco:
		_loco.flinch(1.0)
	amount = maxi(1, roundi(amount * Settings.damage_taken()))      # Nastavení → Hra → Obtížnost
	health = maxi(health - amount, 0)
	_hurt_cd = 0.4
	_regen_wait = 2.5
	_since_hurt = 0.0
	Sfx.play("hurt", -2.0)
	Game.add_shake(0.35)
	health_changed.emit(health, MAX_HEALTH)
	if health <= 0:
		_die()

# Active cover (Deus Ex: Human Revolution style): C snaps the hero to a nearby barricade, shooting pops
# him up (vulnerable) for a moment, C + a direction sprints to the next barricade, C or jump leaves.
func _cover_input(delta: float) -> void:
	_peek = maxf(_peek - delta, 0.0)
	var pressed: bool = inp.get("cover_pressed", false)
	inp["cover_pressed"] = false   # edge-triggered: consume the press
	var dir := float(inp.move)
	if dashing:
		var mid := (_dash_range.x + _dash_range.y) / 2.0
		var arrived := global_position.x >= _dash_range.x + 0.5 and global_position.x <= _dash_range.y - 0.5
		if arrived or inp.jump_pressed:
			dashing = false
			if arrived:
				in_cover = true
				cover_range = _dash_range
				velocity.x = 0.0
				Sfx.play("pickup", -16.0)
		if absf(mid - global_position.x) > 40.0:
			dashing = false
		return
	if in_cover:
		if inp.jump_pressed or (pressed and absf(dir) < 0.2):
			in_cover = false
			exposed = false
			_peek = 0.0
			return
		if pressed and absf(dir) >= 0.2:
			var nxt := Game.next_cover(global_position.x, signf(dir), cover_range)
			if nxt != Vector2.ZERO:
				dashing = true
				in_cover = false
				exposed = false
				_dash_range = nxt
				Sfx.play("jump", -12.0)
			return
		exposed = _peek > 0.0
		return
	exposed = false
	if pressed and is_on_floor():
		var r := Game.cover_range_at(global_position.x)
		if r != Vector2.ZERO:
			in_cover = true
			cover_range = r
			velocity.x = 0.0
			Sfx.play("pickup", -16.0)

# The barricade the hero crouched behind fell apart.
func lose_cover(range_: Vector2) -> void:
	if in_cover and cover_range == range_:
		in_cover = false
		exposed = false
		_peek = 0.0

func _cover_prompt() -> String:
	if in_cover:
		return "C – opustit kryt    střelba – vykouknout    C + směr – přeběh ke krytu"
	if dashing or locked or dead:
		return ""
	if is_on_floor() and Game.cover_range_at(global_position.x) != Vector2.ZERO:
		return "C – krýt se"
	return ""

func _cover(delta: float) -> void:
	covered = in_cover and not exposed and not dashing
	if covered != _ghosted:
		_ghosted = covered
		if covered and not dead:
			Fx.burst(global_position + Vector3(0.0, 0.5, 0.8), Color(0.74, 0.66, 0.5), 7, 1.6, 0.09, 0.45, 1.5)      # dust shakes off the sandbags as he dives in
			Sfx.play_at("rummage", global_position.x, -12.0, 1.1)
		_apply_ghost(_model, covered)
	Game.cover_prompt = _cover_prompt()
	_regen_wait -= delta
	_since_hurt += delta
	if covered and _regen_wait <= 0.0 and health < MAX_HEALTH:
		health = mini(health + 1, MAX_HEALTH)
		_regen_wait = 0.18
		health_changed.emit(health, MAX_HEALTH)
	elif not covered and not dead and _since_hurt > CALM_AFTER and health < Settings.regen_cap(CALM_REGEN_CAP) and Game.state == Game.State.PLAY:
		# playtest balance: a few quiet seconds in the open bring back a little health (up to a third), so one bad fight does not end the run; full health still needs cover or a rest
		_calm_t -= delta
		if _calm_t <= 0.0:
			health += 1
			_calm_t = 0.4
			health_changed.emit(health, MAX_HEALTH)

func _die() -> void:
	if death_hook.is_valid() and death_hook.call():
		return
	dead = true
	velocity = Vector3.ZERO
	died.emit()
	Game.set_state(Game.State.LOSE)
	Sfx.play("lose", -2.0)
	Fx.burst(global_position + Vector3(0, 1, 0), Color(1, 0.8, 0.4), 14, 4.0, 0.08, 0.6)
	# C1 (Rich: animations want detail): the knees give first and the head drops, then he goes over backwards with a bounce (was a stiff plank)
	_death_k = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_death_k", 1.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(_model, "rotation:z", -PI / 2.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_death_k", 0.35, 0.45)
	if has_gun and _gun_pivot:      # the gun sags out of his hands as he goes down
		var gt := create_tween()
		gt.tween_property(_gun_pivot, "rotation:z", -1.2, 0.5).set_trans(Tween.TRANS_SINE)

# Pyjamas for the opening: the jacket becomes a striped top, the jeans and belt plain bottoms, the sneakers bare feet, the backpack stays off.
# The original materials are kept per surface, so set_pajamas(false) puts the day clothes back exactly.
const PJ_TOP := "pat|stripes|#8fb0e8|#f2efe4|#f2efe4|0|0.06,0,0,0"
const PJ_BOTTOM := Color(0.58, 0.7, 0.88)
const PJ_SKIN := Color(0.9373, 0.6314, 0.4235)
const PJ_BOTTOM_MATS := ["jeans_indigo", "jeans_cuffs", "denim_seam", "belt_dark_brown", "walkman_orange"]
const PJ_FEET_MATS := ["sole_ivory", "shirt_cream", "sneaker_blue"]      # the leg meshes' foot surfaces (the sneakers carry these names)
var _pj_saved := {}

const PJ_TEX := "res://assets/tripo/kaja_pajama_color.jpg"
var _day_tex := {}

# The Tripo body carries its clothes in one baked atlas: pyjamas are the same atlas recoloured (teal jacket -> cream, jeans -> pale blue).
func _tripo_pajamas(on: bool) -> bool:
	var body := _model.get_node_or_null("TripoBody")
	if body == null:
		return false
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var sm := m.get_surface_override_material(s) as ShaderMaterial
			if sm == null:
				continue
			var key := "%s:%d" % [m.get_path(), s]
			if on:
				if not _day_tex.has(key):
					_day_tex[key] = sm.get_shader_parameter("albedo_tex")
				sm.set_shader_parameter("albedo_tex", load(PJ_TEX))
			elif _day_tex.has(key):
				sm.set_shader_parameter("albedo_tex", _day_tex[key])
	return true

func set_pajamas(on: bool) -> void:
	if _tripo_pajamas(on):
		return
	var backpack := _model.find_child("Backpack", true, false) as Node3D
	if backpack:
		backpack.visible = not on
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.name == "Backpack" or m.name == "Flintlock":
			continue
		var is_leg := String(m.name).contains("sneaker")
		for s in m.mesh.get_surface_count():
			var key := "%s:%d" % [m.get_path(), s]
			if not on:
				if _pj_saved.has(key):
					m.set_surface_override_material(s, _pj_saved[key])
				continue
			var base := m.mesh.surface_get_material(s)
			var rn := String(base.resource_name) if base else ""
			var repl: Material = null
			if rn in ["jacket_teal", "jacket_seam"]:
				repl = Art.fabric(PJ_TOP)
			elif rn == "jacket_rib":
				repl = Art.toon(Color(0.95, 0.93, 0.87))
			elif rn in PJ_BOTTOM_MATS or (rn == "gun_brass" and m.name == "Static_body_head_details"):
				repl = Art.toon(PJ_BOTTOM)
			elif is_leg and rn in PJ_FEET_MATS:
				repl = Art.toon(PJ_SKIN)
			if repl != null:
				if not _pj_saved.has(key):
					_pj_saved[key] = m.get_surface_override_material(s)
				m.set_surface_override_material(s, repl)

func set_lying(on: bool) -> void:
	_lying = on
	_model.rotation.z = PI / 2.0 if on else 0.0
	_gun_pivot.visible = not on and has_gun

# Cutscenes: turn the model around the vertical axis (0 = facing along +X, -90 = toward the camera, 90 = away from it).
# While covered the hero is drawn through the barricade as a faint tint
func _apply_ghost(n: Node, on: bool) -> void:
	if n is MeshInstance3D:
		if on and _ghost_mat == null:
			_ghost_mat = ShaderMaterial.new()
			_ghost_mat.shader = load("res://shaders/ghost.gdshader")
		(n as MeshInstance3D).material_overlay = _ghost_mat if on else null
	for c in n.get_children():
		_apply_ghost(c, on)

func set_yaw(deg: float) -> void:
	_model.rotation_degrees.y = deg

func stand_up(duration := 0.7) -> void:
	_standing = true
	var tw := create_tween()
	tw.finished.connect(func(): _standing = false)
	tw.tween_property(_model, "rotation:z", 0.0, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Switches the weapon in the hero's hands: the carbine model hangs on the hero's WeaponSocket, the flintlock mesh is the socket's own child.
func equip_weapon(id: String) -> void:
	if not WEAPONS.has(id):
		return
	if not owned.has(id):
		owned.append(id)
	if id == "e58":
		owned.erase("flintlock")        # the Committee registered the grandad's flintlock; the carbine replaces it
	_ammo_store.erase(id)
	_equip(id)

# Adds a weapon to the hero's inventory and takes it in hand with a full magazine.
func give_weapon(id: String) -> void:
	equip_weapon(id)

# Holsters the current weapon (its magazine is remembered) and draws the next one.
func switch_weapon() -> void:
	if owned.size() < 2 or not has_gun:
		return
	_ammo_store[weapon_id] = ammo
	var next: String = owned[(owned.find(weapon_id) + 1) % owned.size()]
	_equip(next)
	ammo = int(_ammo_store.get(next, max_ammo))
	ammo_changed.emit(ammo, max_ammo, false)
	_fire_cd = 0.3
	Sfx.play("reload", -9.0, 1.7)

func _equip(id: String) -> void:
	weapon_id = id
	_w = WEAPONS[id]
	max_ammo = int(_w.ammo)
	ammo = max_ammo
	reloading = false
	_show_hand_prop(false)
	if _hand_mag:
		_hand_mag.queue_free()      # rebuilt for the new weapon's magazine / shells
		_hand_mag = null
	if _carbine_mag:
		_carbine_mag.visible = true
	_fire_cd = 0.0
	var socket := _gun_pivot.get_node_or_null("WeaponSocket") as Node3D
	if socket:
		var flint := socket.get_node_or_null("Flintlock") as Node3D
		if flint:
			flint.visible = id == "flintlock"          # the flintlock carries its own two fists as children
		var ch := socket.get_node_or_null("CarbineHands") as Node3D
		if ch:
			ch.visible = id == "e58"                  # the fists gripping the carbine's pistol grip and hand-guard
		var carbine := socket.get_node_or_null("Carbine") as Node3D
		if carbine == null and id == "e58":
			carbine = Art.model("carbine_e58", false)
			if carbine:
				carbine.name = "Carbine"
				socket.add_child(carbine)
				_carbine_mag = carbine.get_node_or_null("Magazine") as Node3D
				_carbine_bolt = carbine.get_node_or_null("Bolt") as Node3D
		if carbine:
			carbine.visible = id == "e58"
		var pistol := socket.get_node_or_null("Pistol") as Node3D
		if pistol == null and id == "pistol":
			pistol = _build_pistol()
			socket.add_child(pistol)
		if pistol:
			pistol.visible = id == "pistol"
		var beam_gun := socket.get_node_or_null("BeamGun") as Node3D
		if beam_gun == null and id == "beam":
			beam_gun = _build_beam_gun()
			socket.add_child(beam_gun)
		if beam_gun:
			beam_gun.visible = id == "beam"
	weapon_changed.emit(id)
	ammo_changed.emit(ammo, max_ammo, false)

# A toy-proportioned service pistol (slide, barrel, frame, grip) in the socket's space: +X is forward, the grip is held at x ~ 0.2.
func _build_pistol() -> Node3D:
	var root := Node3D.new()
	root.name = "Pistol"
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.13, 0.14, 0.17)
	steel.metallic = 0.6
	steel.roughness = 0.4
	var grip_m := StandardMaterial3D.new()
	grip_m.albedo_color = Color(0.32, 0.17, 0.09)
	grip_m.roughness = 0.7
	for part in [
			["Slide", Vector3(0.34, 0.07, 0.05), Vector3(0.31, 0.0, 0.0), 0.0, steel],
			["Barrel", Vector3(0.07, 0.035, 0.035), Vector3(0.5, 0.0, 0.0), 0.0, steel],
			["Frame", Vector3(0.24, 0.035, 0.045), Vector3(0.27, -0.05, 0.0), 0.0, steel],
			["Grip", Vector3(0.085, 0.17, 0.05), Vector3(0.2, -0.125, 0.0), 0.2, grip_m],
			["Guard", Vector3(0.1, 0.02, 0.04), Vector3(0.31, -0.085, 0.0), 0.0, steel]]:
		var box := BoxMesh.new()
		box.size = part[1]
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = box
		mi.position = part[2]
		mi.rotation.z = part[3]
		mi.material_override = part[4]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root

# The saucer's lifting beam gun (part 4): a fat grey-and-teal toy blaster with a glowing emitter ring, same socket space as the pistol.
func _build_beam_gun() -> Node3D:
	var root := Node3D.new()
	root.name = "BeamGun"
	var tripo := Art.model("beamgun", false)      # assets/tripo/story/beamgun.glb, centred, muzzle +X; the boxes below are the fallback
	if tripo:
		tripo.scale = Vector3.ONE * 0.85
		tripo.position = Vector3(0.38, -0.12, 0.0)      # the grip sits at x ~ 0.2 like the pistol's
		root.add_child(tripo)
		return root
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.72, 0.76, 0.82)
	hull.metallic = 0.4
	hull.roughness = 0.45
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.35, 1.0, 0.95)
	glow.emission_enabled = true
	glow.emission = Color(0.35, 1.0, 0.95)
	glow.emission_energy_multiplier = 2.0
	var grip_m := StandardMaterial3D.new()
	grip_m.albedo_color = Color(0.2, 0.24, 0.3)
	for part in [
			["Body", Vector3(0.46, 0.13, 0.09), Vector3(0.34, 0.0, 0.0), 0.0, hull],
			["Emitter", Vector3(0.1, 0.17, 0.12), Vector3(0.62, 0.0, 0.0), 0.0, glow],
			["Ring", Vector3(0.04, 0.2, 0.15), Vector3(0.52, 0.0, 0.0), 0.0, glow],
			["Cell", Vector3(0.16, 0.05, 0.1), Vector3(0.3, 0.085, 0.0), 0.0, glow],
			["Grip", Vector3(0.09, 0.19, 0.06), Vector3(0.2, -0.14, 0.0), 0.2, grip_m]]:
		var box := BoxMesh.new()
		box.size = part[1]
		var mi := MeshInstance3D.new()
		mi.name = part[0]
		mi.mesh = box
		mi.position = part[2]
		mi.rotation.z = part[3]
		mi.material_override = part[4]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root

var _carbine_mag: Node3D
var _carbine_bolt: Node3D

func set_gun(on: bool) -> void:
	# The weapon pivot contains the near arm too. Give unarmed Kaja a complete
	# civilian silhouette instead of removing his arm with the rifle.
	if not on and _civil_arm == null and _arm_b != null:
		_civil_arm = _arm_b.duplicate() as Node3D
		_civil_arm.name = "CivilianNearArm"
		_civil_arm.position.z = -_arm_b.position.z
		_model.add_child(_civil_arm)
	if _civil_arm != null:
		_civil_arm.visible = not on or slung
	if not on and _arm_b or slung and _arm_b:
		_arm_b.rotation.z = 0
	has_gun = on
	_gun_pivot.visible = on
	if _arm_b:
		_arm_b.visible = true

var _upper := HeroUpperBody.new()     # spine / head / gun sway and recoil on top of Locomotion

func _kick_gun() -> void:
	if weapon_id == "e58" and _carbine_bolt:      # the bolt cycles with each shot
		var x0 := _carbine_bolt.position.x
		var tb := create_tween()
		tb.tween_property(_carbine_bolt, "position:x", x0 - 0.03, 0.04)
		tb.tween_property(_carbine_bolt, "position:x", x0, 0.08)
	_upper.fire(weapon_id)
	if _loco:
		_loco.recoil(1.0)

var _loco: Locomotion
var _lying := false
var _standing := false
var _crouch_blend := 0.0
var _cover_dip := 0.0
var _drive_acc := 0.0          # acceleration the controls gave this step (not the shot's kick), along X
var _drive_acc_v := Vector2.ZERO   # the same on the square, in X / Z
var _face_s := 1.0             # the drawn facing: follows `facing` through edge-on when turning around
var _skid_t := 0.0
var _cine_last := Vector3.INF     # where the hero stood last frame while a cutscene moves him (measured walk speed)
var _cine_acc_d := 0.0
var _cine_acc_t := 0.0
var _walk_s := 0.0              # the walk speed the legs and arms animate at this frame
var _cine_speed := 0.0           # smoothed horizontal speed the cutscene really moves him at: the walk cycle follows it, so the feet do not slide or tread on the spot

# Cutscenes set script_speed > 0 to say "he walks"; how fast the feet step comes from how fast the tweens actually carry him (a turn on the spot or a pause
# with script_speed still set is an idle, a slow tween a slow walk). Riding and lying keep the plain value.
func _cine_walk_speed(delta: float) -> float:
	var p := global_position
	if _cine_last != Vector3.INF:
		_cine_acc_d += Vector2(p.x - _cine_last.x, p.z - _cine_last.z).length()
		_cine_acc_t += delta
	_cine_last = p
	if absf(script_speed) <= 0.3 or _lying or script_in_place:
		_cine_speed = 0.0
		_cine_acc_d = 0.0
		_cine_acc_t = 0.0
		return script_speed
	if _cine_acc_t >= 0.1:      # tweens move him on idle frames, this runs on physics ticks: measure over a few ticks
		var meas := _cine_acc_d / _cine_acc_t
		_cine_speed = lerpf(_cine_speed, minf(meas, 4.5), 0.6)
		_cine_acc_d = 0.0
		_cine_acc_t = 0.0
	return signf(script_speed) * (_cine_speed if _cine_speed > 0.25 else 0.0)

# Braking hard: puffs of dust from the planted heel.
func _skid_dust(delta: float) -> void:
	_skid_t -= delta
	if _loco.brake > 0.45 and is_on_floor() and Vector2(velocity.x, velocity.z).length() > 1.2 and _skid_t <= 0.0:
		_skid_t = 0.05
		var ahead := Vector3(velocity.x, 0.0, velocity.z).normalized() * 0.35
		Fx.burst(global_position + ahead + Vector3(0.0, 0.04, 0.0), Color(0.8, 0.66, 0.52), 2, 0.9, 0.05, 0.3, 2.5)

func _turn_facing(delta: float) -> float:
	if _turn_hold > 0.0:
		_turn_hold -= delta
		return _face_s
	_face_s = move_toward(_face_s, float(facing), delta * FLIP_RATE)
	return _face_s if absf(_face_s) > 0.12 else 0.12 * float(facing)

# Climbing a flight (scripted): each foot is lifted high onto the next tread, knee folded, then pushes back while the body leans into the slope.
func _stair_gait() -> void:
	for k in 2:
		var leg := _leg_l if k == 0 else _leg_r
		if leg == null:
			continue
		var u := fposmod(_loco.phase + 0.5 * k, 1.0)
		var thigh: float
		var flex: float
		if u < 0.5:      # swing: from the pushed-back end of the stance up onto the next tread (the ends meet, no snap per cycle)
			var t := u * 2.0
			thigh = -0.30 + 0.55 * t + 0.95 * sin(t * PI)
			flex = 0.12 + 1.13 * sin(t * PI)
		else:
			var t := (u - 0.5) * 2.0
			thigh = 0.25 - 0.55 * t
			flex = 0.12
		leg.rotation.z = thigh
		Rig.set_knee(leg, flex)

# A scripted about-face: the body swings through the view toward the camera and settles mirrored (no flat edge-on squeeze).
# First half: he turns from his profile toward the camera (still drawn the old way), then the drawing flips (invisible face-on) and he turns on into the new profile.
var _turn_hold := 0.0      # seconds the drawn facing must not follow `facing` yet (the first half of a scripted turn)
var _turn_tw: Tween

func turn_to(dir: int, dur := 0.32) -> void:
	if dir == facing and absf(_face_s - float(dir)) < 0.01:
		return
	var old := -dir
	facing = dir
	if _turn_tw and _turn_tw.is_valid():
		_turn_tw.kill()
	_face_s = float(old)
	_turn_hold = dur * 0.5
	_turn_tw = create_tween()
	_turn_tw.tween_property(_model, "rotation:y", -float(old) * (PI / 2.0), dur * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_turn_tw.tween_callback(func():
		_turn_hold = 0.0
		_face_s = float(dir)
		_model.rotation.y = -float(dir) * (PI / 2.0))
	_turn_tw.tween_property(_model, "rotation:y", 0.0, dur * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _civilian_pose() -> void:
	if (has_gun and not slung) or _civil_arm == null or _arm_b == null: return
	var speed := minf(absf(_walk_s) if locked else absf(velocity.x), 3.0)
	var swing := sin(_loco.phase * TAU) * speed * .26 * _upper.arm_swing
	_civil_arm.rotation.z = swing + cutscene_arms.x
	_arm_b.rotation.z = -swing + cutscene_arms.y

var _death_k := 0.0      # 0..1 the knees buckle as he dies (_die)

func _animate(delta: float) -> void:
	if dead:
		if _death_k > 0.001 and not _lying:
			var a := 0.8 * _death_k
			for leg in [_leg_l, _leg_r]:
				if leg != null:
					(leg as Node3D).rotation.z = a
					Rig.set_knee(leg, 1.8 * a)
			_upper.head_pitch = -0.5 * _death_k
			_upper.spine_pitch = -0.25 * _death_k
		return
	if _loco == null:
		_loco = Locomotion.new(_model, "hero")
	_model.position.z = lerpf(_model.position.z, -0.3 if (in_cover and not exposed) else 0.0, delta * 12.0)
	_cover_dip = lerpf(_cover_dip, -0.16 if (in_cover and not exposed and is_on_floor()) else 0.0, minf(delta * 12.0, 1.0))      # squats right down behind the pile
	if locked and not riding:
		_walk_s = _cine_walk_speed(delta)
	else:
		_cine_last = Vector3.INF
		_walk_s = script_speed
	_civilian_pose()
	if slung:
		_gun_pivot.rotation.z = lerp_angle(_gun_pivot.rotation.z, SLING_ANGLE, minf(delta * 10.0, 1.0))
	var crouch_f := 1.0 if crouching else 0.0
	var face := _turn_facing(delta)
	if locked and not riding:
		if script_speed > 0.3 or not _lying:
			_loco.update(delta, _walk_s, true, 0.0, 0.0)
			_loco.apply(signf(face), 1.0, not _lying and not _standing)
			if stair_gait:
				_stair_gait()
			if not _lying and not _standing:
				_upper.update(delta, _loco, _walk_s, 0.0, has_gun and not slung and _gun_pivot.visible, true)
				if stair_gait:
					_upper.spine_pitch -= 0.2      # leaning into the slope
				_upper.spine_pitch += cutscene_lean
				_upper.head_pitch += cutscene_head
			if cutscene_squat > 0.001 and not _lying:
				var a := 0.95 * clampf(cutscene_squat, 0.0, 1.0)      # thigh forward by a, knee folded by 2a: the shin stays upright, the foot under the hip
				for leg in [_leg_l, _leg_r]:
					if leg != null:
						(leg as Node3D).rotation.z = a
						Rig.set_knee(leg, 2.0 * a)
				_model.position.y -= 0.653 * (1.0 - cos(a))
			if has_gun and not slung and _gun_pivot.visible and _arm_b:      # an armed cutscene (the Committee, the finale): the support hand stays on the fore-end
				_arm_b.rotation.z = lerp_angle(_arm_b.rotation.z, _gun_pivot.rotation.z + PI / 2.0, minf(delta * 16.0, 1.0))
			if _loco.step_side >= 0 and absf(_walk_s) > 0.3 and not Dust.puff(global_position, signf(script_speed), 0.7):
				Fx.burst(global_position + Vector3(0, 0.04, 0), Color(0.8, 0.65, 0.5), 3, 1.2, 0.05, 0.3, 3.0)
		return
	if _hand_mag and _hand_mag.visible:
		_hand_mag.position = reload_hand
		_hand_mag.basis = reload_hand_basis
	var aim_pitch := atan2(aim_dir.y, absf(aim_dir.x))
	# speed and acceleration along the way he faces (he aims one way and may walk the other: then the feet step backwards)
	var along := velocity.x * float(facing)
	_crouch_blend = lerpf(_crouch_blend, crouch_f, minf(delta * 14.0, 1.0))
	_loco.update(delta, along, is_on_floor(), velocity.y, _crouch_blend, _drive_acc * float(facing))
	_loco.apply(signf(face), 1.0 - 0.1 * _crouch_blend)
	_model.position.y += _cover_dip
	# turning around: the body swings through the view toward the camera (a real yaw), then ends up mirrored - never squeezed edge-on into a flat sheet
	_model.rotation.y = -signf(_face_s) * (1.0 - minf(absf(_face_s), 1.0)) * (PI / 2.0)
	_upper.update(delta, _loco, along, aim_pitch, has_gun and not slung and _gun_pivot.visible, is_on_floor())
	if not slung:
		_gun_pivot.rotation.z = aim_pitch + _upper.gun_angle
	if _loco.step_side >= 0 and absf(along) > 1.0 and not Dust.puff(global_position, signf(velocity.x), clampf(absf(along) / SPEED, 0.5, 1.2)):
		Fx.burst(global_position + Vector3(0.0, 0.04, 0), Color(0.8, 0.65, 0.5), 2, 1.0, 0.05, 0.25, 3.0)
	_skid_dust(delta)
	# aiming: the back arm supports the fore-end of the gun (rifle hold), following the aim angle
	if has_gun and not slung and _gun_pivot.visible and _arm_b:
		_arm_b.rotation.z = lerp_angle(_arm_b.rotation.z, _gun_pivot.rotation.z + PI / 2.0, minf(delta * 16.0, 1.0))

# Checkpoint recovery after the death animation has finished.
func respawn(at: Vector3) -> void:
	dead = false
	_death_k = 0.0
	locked = false
	set_inside(false)
	set_lying(false)
	_standing = false
	in_cover = false
	covered = false
	exposed = false
	dashing = false
	crouching = false
	cover_range = Vector2.ZERO
	_cap.height = STAND_HEIGHT
	_shape.position.y = STAND_HEIGHT / 2.0
	_apply_ghost(_model, false)
	_ghosted = false
	Art.set_flash(_model, 0.0)
	_flashing = false
	_model.rotation = Vector3.ZERO
	global_position = at
	velocity = Vector3.ZERO
	_jump_buffer = 0.0
	_coyote = 0.0
	_hurt_cd = 1.5
	_peek = 0.0
	inp = {"move": 0.0, "jump_pressed": false, "jump_held": false, "crouch": false, "shoot": false, "reload": false, "cover_pressed": false}
	heal(MAX_HEALTH)
	equip_weapon(weapon_id)
