class_name Player
extends CharacterBody3D
# Side-view hero: moves along X, aims with mouse or right stick, fires a slow,
# strong flintlock (hitscan). Placeholder visuals until the Blender models land.

signal ammo_changed(current: int, max_ammo: int, reloading: bool)
signal health_changed(current: int, max_health: int)

const SPEED := 4.6
const ACCEL := 40.0
const AIR_ACCEL := 22.0
const JUMP_VELOCITY := 7.6
const GRAVITY := 22.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12

const MAX_AMMO := 2
const FIRE_INTERVAL := 0.65
const RELOAD_TIME := 1.1
const DAMAGE := 12
const RANGE := 40.0
const MAX_HEALTH := 100
const MUZZLE_HEIGHT := 1.15

var health := MAX_HEALTH
var ammo := MAX_AMMO
var reloading := false
var aim_dir := Vector2.RIGHT
var facing := 1

# Lets the self test drive the aim without a mouse.
var test_aim_enabled := false
var test_aim := Vector2.RIGHT

var _coyote := 0.0
var _jump_buffer := 0.0
var _fire_cd := 0.0
var _reload_left := 0.0
var _gun_pivot: Node3D
var _visual: Node3D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	axis_lock_linear_z = true
	_build_body()
	ammo_changed.emit(ammo, MAX_AMMO, reloading)
	health_changed.emit(health, MAX_HEALTH)

func _physics_process(delta: float) -> void:
	_update_aim()
	_move(delta)
	_weapon(delta)

func _move(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, dir * SPEED, accel * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		_coyote -= delta
	else:
		_coyote = COYOTE_TIME
	_jump_buffer -= delta
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER
	if _jump_buffer > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
	# Variable jump height: releasing early cuts the jump.
	if velocity.y > 0.0 and not Input.is_action_pressed("jump"):
		velocity.y -= GRAVITY * 0.8 * delta
	move_and_slide()
	global_position.z = 0.0

func _update_aim() -> void:
	var muzzle := muzzle_position()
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
				if hit != null:
					var d := Vector2(hit.x - muzzle.x, hit.y - muzzle.y)
					if d.length() > 0.1:
						aim_dir = d.normalized()
	if absf(aim_dir.x) > 0.05:
		facing = 1 if aim_dir.x > 0.0 else -1
	_visual.scale.x = facing
	_gun_pivot.rotation.z = atan2(aim_dir.y, absf(aim_dir.x))

func _weapon(delta: float) -> void:
	_fire_cd -= delta
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			reloading = false
			ammo = MAX_AMMO
			ammo_changed.emit(ammo, MAX_AMMO, reloading)
		return
	if Input.is_action_just_pressed("reload") and ammo < MAX_AMMO:
		_start_reload()
		return
	if Input.is_action_pressed("shoot") and _fire_cd <= 0.0:
		shoot()

func _start_reload() -> void:
	reloading = true
	_reload_left = RELOAD_TIME
	ammo_changed.emit(ammo, MAX_AMMO, reloading)

func muzzle_position() -> Vector3:
	return global_position + Vector3(0.0, MUZZLE_HEIGHT, 0.0)

func shoot() -> Dictionary:
	if ammo <= 0 or reloading or _fire_cd > 0.0:
		return {}
	ammo -= 1
	_fire_cd = FIRE_INTERVAL
	var from := muzzle_position() + Vector3(aim_dir.x, aim_dir.y, 0.0) * 0.6
	var to := from + Vector3(aim_dir.x, aim_dir.y, 0.0) * RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4)
	query.exclude = [get_rid()]
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	var end := to
	if result:
		end = result.position
		var target: Object = result.collider
		if target and target.has_method("take_damage"):
			target.take_damage(DAMAGE)
	_spawn_tracer(from, end)
	velocity.x -= aim_dir.x * 2.0  # small recoil nudge
	ammo_changed.emit(ammo, MAX_AMMO, reloading)
	if ammo <= 0:
		_start_reload()
	return result

func take_damage(amount: int) -> void:
	health = maxi(health - amount, 0)
	health_changed.emit(health, MAX_HEALTH)

func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var len := from.distance_to(to)
	if len < 0.01:
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.05, len)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.8, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	get_parent().add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.look_at(to, Vector3.UP)
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(mi.queue_free)

func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.5
	shape.shape = cap
	shape.position.y = 0.75
	add_child(shape)

	_visual = Node3D.new()
	add_child(_visual)
	var sweater := _mat(Color(0.55, 0.30, 0.20))
	var skin := _mat(Color(0.95, 0.78, 0.65))
	var dark := _mat(Color(0.12, 0.12, 0.15))
	var body := _mesh(SphereMesh.new(), sweater)
	(body.mesh as SphereMesh).radius = 0.5
	(body.mesh as SphereMesh).height = 1.0
	body.position.y = 0.6
	body.scale = Vector3(1.0, 1.1, 0.9)
	_visual.add_child(body)
	var head := _mesh(SphereMesh.new(), skin)
	(head.mesh as SphereMesh).radius = 0.28
	(head.mesh as SphereMesh).height = 0.56
	head.position = Vector3(0.0, 1.35, 0.0)
	_visual.add_child(head)
	var glasses := _mesh(CylinderMesh.new(), dark)
	var cm := glasses.mesh as CylinderMesh
	cm.top_radius = 0.13
	cm.bottom_radius = 0.13
	cm.height = 0.04
	glasses.rotation.x = deg_to_rad(90)
	glasses.position = Vector3(0.2, 1.4, 0.1)
	_visual.add_child(glasses)
	_gun_pivot = Node3D.new()
	_gun_pivot.position = Vector3(0.0, MUZZLE_HEIGHT - 0.1, 0.0)
	_visual.add_child(_gun_pivot)
	var gun := _mesh(BoxMesh.new(), dark)
	(gun.mesh as BoxMesh).size = Vector3(0.9, 0.1, 0.1)
	gun.position.x = 0.5
	_gun_pivot.add_child(gun)

func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	return mi

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m
