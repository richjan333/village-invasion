class_name FlightPlane
extends Node3D
# The crop duster (grey box): flies along +X in the same side view as the rest of the game.
# Up/down = height, right/left = faster/slower within 18–40 m/s. Two weapons: Kája's carbine forward from the cockpit
# and the chemical spray, which leaves a cloud behind and under the plane that jams the aliens that fly into it.
# The level (FlightLevel) reads `want_*` and owns the bullets, the spray puffs, the floor and the landing.

signal hurt(amount: int, why: String)

const CLIMB_SPEED := 14.0
const CLIMB_ACCEL := 34.0
const THROTTLE_ACCEL := 10.0
const MAX_HEALTH := 100
const CLIP := 8               # Evidence 58, as on foot
const FIRE_CD := 0.22
const RELOAD := 1.6
const TANK := 100.0
const SPRAY_USE := 22.0       # tank units per second
const HIT_IMMUNITY := 0.6

var speed := FlightRoute.CRUISE
var vy := 0.0
var health := MAX_HEALTH
var ammo := CLIP
var tank := TANK
var reloading := false
var spraying := false
var landed := false
var god := false
var damage_taken := 0         # counted even in god mode (tests and tuning)
var crashes := 0
var inp := {"throttle": 0.0, "climb": 0.0, "shoot": false, "spray": false, "reload": false}
var bot := false              # inp is written by a test / autopilot instead of the player
var aim_dir := Vector2.ZERO   # where Kája's carbine points (mouse / right stick, any direction, like on foot); zero = along the flight path

var _last_mouse := Vector2.ZERO
var _fire_cd := 0.0
var _reload_left := 0.0
var _immune := 0.0
var _model: Node3D
var _prop: Node3D
var _nose_x := 2.4           # the Tripo plane is longer than the grey box

func _ready() -> void:
	_build_model()

func read_player_input() -> void:
	if bot:
		return
	inp.throttle = Input.get_axis("move_left", "move_right")
	inp.climb = Input.get_axis("fly_down", "fly_up")
	inp.shoot = Input.is_action_pressed("shoot")
	inp.spray = Input.is_action_pressed("spray")
	inp.reload = Input.is_action_just_pressed("reload")
	_read_aim()

# Kája shoots out of the cockpit wherever the reticle is: ahead, up, down, behind.
func _read_aim() -> void:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_down", "aim_up")
	if stick.length() > 0.35:
		aim_dir = stick.normalized()
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	if cam == null or DisplayServer.get_name() == "headless":
		return
	var mp := vp.get_mouse_position()
	if mp == _last_mouse and not bool(inp.shoot):      # an untouched mouse sits in the corner: keep shooting ahead until it moves
		return
	_last_mouse = mp
	var hit: Variant = Plane(Vector3.BACK, global_position.z).intersects_ray(cam.project_ray_origin(mp), cam.project_ray_normal(mp))
	if hit != null:
		var d := Vector2(hit.x - gun_pivot().x, hit.y - gun_pivot().y)
		if d.length() > 0.8:
			aim_dir = d.normalized()

# Moves the plane one step; the floor/ceiling are applied by the level afterwards (it knows the deck and the clouds).
func step(delta: float) -> void:
	_immune = maxf(_immune - delta, 0.0)
	if landed:
		speed = move_toward(speed, 0.0, 9.0 * delta)
		vy = 0.0
		position.x += speed * delta
		_animate(delta)
		return
	var t := clampf(float(inp.throttle), -1.0, 1.0)
	var goal := FlightRoute.CRUISE + t * ((FlightRoute.MAX_SPEED - FlightRoute.CRUISE) if t > 0.0 else (FlightRoute.CRUISE - FlightRoute.MIN_SPEED))
	speed = move_toward(speed, goal, THROTTLE_ACCEL * delta)
	vy = move_toward(vy, clampf(float(inp.climb), -1.0, 1.0) * CLIMB_SPEED, CLIMB_ACCEL * delta)
	position.x += speed * delta
	position.y += vy * delta
	_weapons(delta)
	_animate(delta)

func _weapons(delta: float) -> void:
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			reloading = false
			ammo = CLIP
	elif (inp.reload and ammo < CLIP) or ammo == 0:
		reloading = true
		_reload_left = RELOAD
	spraying = bool(inp.spray) and tank > 0.0
	if spraying:
		tank = maxf(tank - SPRAY_USE * delta, 0.0)

# True once per shot: the level spawns the bullet.
func try_fire() -> bool:
	if not inp.shoot or reloading or ammo <= 0 or _fire_cd > 0.0 or landed:
		return false
	ammo -= 1
	_fire_cd = FIRE_CD
	return true

func gun_pivot() -> Vector3:
	return global_position + Vector3(0.7, 0.3, 0.0)      # Kája's shoulder in the cockpit

func muzzle() -> Vector3:
	if aim_dir != Vector2.ZERO:
		return gun_pivot() + aim() * 1.8
	return global_position + Vector3(_nose_x, 0.15, 0.0)

func nozzle() -> Vector3:
	return global_position + Vector3(-0.8, -0.7, 0.0)

func aim() -> Vector3:
	if aim_dir != Vector2.ZERO:
		return Vector3(aim_dir.x, aim_dir.y, 0.0)
	return Vector3(speed, vy, 0.0).normalized()

func take_damage(amount: int, why: String, ignore_immunity := false) -> void:
	if landed or (_immune > 0.0 and not ignore_immunity):
		return
	damage_taken += amount
	_immune = HIT_IMMUNITY
	if not god:
		health = maxi(health - amount, 0)
	hurt.emit(amount, why)

func refill() -> void:
	tank = TANK

func restore() -> void:
	health = MAX_HEALTH
	ammo = CLIP
	tank = TANK
	reloading = false
	landed = false
	vy = 0.0
	speed = FlightRoute.CRUISE
	_immune = 0.0

func grant_immunity(seconds: float) -> void:
	_immune = seconds

func immune() -> bool:
	return _immune > 0.0

func _animate(delta: float) -> void:
	if _prop:
		_prop.rotate_x(delta * (10.0 + speed * 1.2))
	if _model:
		var pitch := atan2(vy, maxf(speed, 1.0)) * 0.8
		_model.rotation.z = lerp_angle(_model.rotation.z, pitch, 1.0 - exp(-8.0 * delta))
		_model.visible = not (_immune > 0.0 and not landed and fmod(_immune, 0.16) < 0.05)

# Grey box of a low-wing crop duster: yellow fuselage, chemical hopper in front of the cockpit, long straight wings.
func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	var tripo := Art.model("cmelak", false)       # assets/tripo/story/cmelak.glb: a Z-37 Čmelák (no propeller: the blade below spins in code)
	if tripo:
		tripo.scale = Vector3.ONE * 1.3      # a hero: 8.6 m long, as big as the farmhouses allow
		tripo.position = Vector3(0.0, -1.55, 0.0)      # the Z-37 (tools/prepare_cmelak.py): origin at the belly, the propeller axis 2.05 m above it, 3.33 m ahead
		_model.add_child(tripo)
		_nose_x = 4.5
		_prop = Node3D.new()
		_prop.position = Vector3(4.37, 1.1, 0.0)
		_model.add_child(_prop)
		_box(_prop, Vector3.ZERO, Vector3(0.05, 2.5, 0.16), _mat(Color(0.14, 0.15, 0.16)))
		var hub := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.26
		hm.height = 0.46
		hub.mesh = hm
		hub.material_override = _mat(Color(0.7, 0.2, 0.14))
		hub.position = Vector3(0.1, 0.0, 0.0)
		_prop.add_child(hub)
		return
	var yellow := _mat(Color(0.93, 0.74, 0.18))
	var dark := _mat(Color(0.22, 0.24, 0.26))
	var white := _mat(Color(0.9, 0.9, 0.86))
	_box(_model, Vector3(0.2, 0.0, 0.0), Vector3(4.2, 0.85, 0.85), yellow)        # fuselage
	_box(_model, Vector3(-2.3, 0.15, 0.0), Vector3(1.0, 0.5, 0.5), yellow)        # tail boom
	_box(_model, Vector3(0.9, 0.62, 0.0), Vector3(1.0, 0.45, 0.75), white)         # hopper
	_box(_model, Vector3(-0.3, 0.7, 0.0), Vector3(0.9, 0.5, 0.65), dark)           # canopy
	_box(_model, Vector3(0.3, -0.38, 0.0), Vector3(1.3, 0.1, 11.0), yellow)        # wing (lateral = Z)
	_box(_model, Vector3(-2.6, 0.25, 0.0), Vector3(0.7, 0.08, 3.4), yellow)        # tailplane
	_box(_model, Vector3(-2.65, 0.85, 0.0), Vector3(0.7, 1.0, 0.08), yellow)       # fin
	_box(_model, Vector3(0.4, -0.85, 0.0), Vector3(0.08, 0.5, 3.2), dark)          # spray bar under the wing
	_box(_model, Vector3(0.6, -1.0, 0.9), Vector3(0.4, 0.4, 0.2), dark)            # wheels
	_box(_model, Vector3(0.6, -1.0, -0.9), Vector3(0.4, 0.4, 0.2), dark)
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.2
	s.height = 0.4
	head.mesh = s
	head.material_override = _mat(Color(0.95, 0.78, 0.62))
	head.position = Vector3(-0.3, 0.95, 0.0)
	_model.add_child(head)
	_prop = Node3D.new()
	_prop.position = Vector3(2.4, 0.05, 0.0)
	_model.add_child(_prop)
	_box(_prop, Vector3.ZERO, Vector3(0.08, 2.4, 0.18), dark)

static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m

static func _box(parent: Node3D, at: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi
