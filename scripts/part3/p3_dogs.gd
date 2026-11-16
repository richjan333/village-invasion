class_name P3Dogs
extends Node3D
# Part 3: the farm's watch dogs. They hid when the saucer came; once the boss is down they creep back across the yard and slip into
# their kennels, and Kája has a word about them. Built from Part3Story at the start of the morning (lives under FrameB: local x = route x).
# The dogs use the street dogs' meshes and shader (Animals.dog_walk / dog_sit), posed here from a tiny state machine.

const KENNELS := [[1809.0, -5.0, 1], [1825.5, -5.2, 3], [1834.5, -5.6, 0]]      # route x, z, dog look (Animals.DOGS index)
const LANE_Z := -2.7
const SPEED := 2.3
const SCALE := 1.45

enum { HIDDEN, TROT, TURN, ENTER, INSIDE }

class Dog extends RefCounted:
	var mmi: MultiMeshInstance3D
	var sit_mmi: MultiMeshInstance3D
	var st := HIDDEN
	var pos := Vector3.ZERO
	var yaw := 0.0
	var kennel := Vector3.ZERO
	var ph := 0.0
	var amp := 0.0
	var t := 0.0
	var delay := 0.0
	var scale := 1.0

var _dogs: Array[Dog] = []
var _running := false
var _said := false
var _kennel_nodes: Array[Node3D] = []

func _ready() -> void:
	name = "P3Dogs"
	var kit := Part2Kit.new(self)
	var mat := _material()
	for i in KENNELS.size():
		var kx: float = KENNELS[i][0]
		var kz: float = KENNELS[i][1]
		var h := kit.prop("doghouse", Vector3(kx, _ground(kx, kz), kz), 1.1, 0.0, false, false)
		if h == null:
			h = kit.box(Vector3(kx, 0.45, kz), Vector3(1.0, 0.9, 0.9), Color("6d5a3c"))
		_kennel_nodes.append(h)
		var look: Array = Animals.DOGS[int(KENNELS[i][2])]
		var d := Dog.new()
		d.kennel = Vector3(kx, 0.0, kz + 0.35)
		d.scale = float(look[4]) * SCALE
		d.mmi = _make_mmi(Animals.dog_walk(look[0], look[1], look[2], look[3]), mat)
		d.sit_mmi = _make_mmi(Animals.dog_sit(look[0], look[1], look[2], look[3]), mat)
		d.delay = 1.2 + i * 1.7
		d.pos = Vector3(kx + (7.0 + i * 1.5) * (1.0 if i % 2 == 0 else -1.0), _ground(kx, LANE_Z), LANE_Z - 0.1 * i)
		d.yaw = PI if d.pos.x > kx else 0.0
		_dogs.append(d)
		_write(d)

# The dogs creep out of the yard; called when the morning begins (or from a test).
func start() -> void:
	_running = true

func all_inside() -> bool:
	for d in _dogs:
		if d.st != INSIDE:
			return false
	return not _dogs.is_empty()

func _process(delta: float) -> void:
	if not _running:
		return
	for d in _dogs:
		_step(d, delta)
	if not _said and _player_near_returning_dog():
		_said = true
		Game.say("Kája: Hele, psi se vracejí do bud. Vyloženě nebojsové.", 4.0)

func _player_near_returning_dog() -> bool:
	var player := Game.player as Node3D
	if not is_instance_valid(player):
		return false
	var camera := player.get_viewport().get_camera_3d()
	if camera == null:
		return false
	var screen := player.get_viewport().get_visible_rect()
	for d in _dogs:
		if d.st in [TROT, TURN, ENTER] and is_instance_valid(d.mmi) and d.mmi.visible:
			var dog_pos := d.mmi.global_position
			if d.mmi.global_position.distance_to(player.global_position) < 10.0 and not camera.is_position_behind(dog_pos) and screen.has_point(camera.unproject_position(dog_pos)):
				return true
	return false

func _step(d: Dog, dt: float) -> void:
	d.t += dt
	match d.st:
		HIDDEN:
			if d.t >= d.delay:
				d.st = TROT
				d.t = 0.0
		TROT:
			var dir := signf(d.kennel.x - d.pos.x)
			d.yaw = lerp_angle(d.yaw, 0.0 if dir > 0.0 else PI, minf(dt * 8.0, 1.0))
			d.pos.x += dir * SPEED * dt
			d.pos.y = _ground(d.pos.x, d.pos.z)
			d.ph += dt * 10.0
			d.amp = lerpf(d.amp, 0.7, minf(dt * 6.0, 1.0))
			if absf(d.kennel.x - d.pos.x) < 0.1:
				d.st = TURN
				d.t = 0.0
		TURN:
			d.yaw = lerp_angle(d.yaw, PI / 2.0, minf(dt * 9.0, 1.0))      # faces into the scene, towards the kennel's mouth
			d.amp = lerpf(d.amp, 0.3, minf(dt * 6.0, 1.0))
			d.ph += dt * 6.0
			if absf(angle_difference(d.yaw, PI / 2.0)) < 0.08:
				d.st = ENTER
				d.t = 0.0
		ENTER:
			d.pos.z -= dt * 1.1
			d.ph += dt * 6.0
			d.amp = lerpf(d.amp, 0.4, minf(dt * 6.0, 1.0))
			d.yaw = PI / 2.0
			if d.pos.z <= d.kennel.z - 0.7:
				d.st = INSIDE
				d.t = 0.0
	var inside := d.st == INSIDE
	d.mmi.visible = d.st != HIDDEN and not inside
	d.sit_mmi.visible = false
	_write(d)

func _write(d: Dog) -> void:
	var bs := Basis(Vector3.UP, d.yaw).scaled(Vector3.ONE * d.scale)
	var low := 0.0 if d.st != TROT else 0.1 * sin(d.t * 3.0)
	d.mmi.position = d.pos
	d.mmi.multimesh.set_instance_transform(0, Transform3D(bs, Vector3.ZERO))
	d.mmi.multimesh.set_instance_custom_data(0, Color(d.ph, d.amp, 0.32 + low, -0.28))      # head low, tail down: cowed

func _make_mmi(mesh: ArrayMesh, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = 1
	mm.custom_aabb = AABB(Vector3(-1.6, -0.5, -1.6), Vector3(3.2, 3.2, 3.2))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visible = false
	add_child(mmi)
	return mmi

func _ground(x: float, z: float) -> float:
	var n := preload("res://scripts/part2/zones/nature.gd")
	return 0.03 if x < 1960.0 else n.height(x, z, preload("res://scripts/part2/zones/nature_dressing.gd").AMP_F)

# The street dogs' material (Animals._material(0, 0.0, 0.5, 9.0, 0.0, 0.013)).
func _material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/animals.gdshader") as Shader
	var om := ShaderMaterial.new()
	om.shader = load("res://shaders/animals_outline.gdshader") as Shader
	om.set_shader_parameter("width", 0.013)
	for sm: ShaderMaterial in [mat, om]:
		sm.set_shader_parameter("kind", 0)
		sm.set_shader_parameter("gallop", 0.0)
		sm.set_shader_parameter("wag", 0.5)
		sm.set_shader_parameter("wag_speed", 9.0)
		sm.set_shader_parameter("eye_glow", 0.0)
		sm.set_shader_parameter("base_glow", 0.12)
	mat.next_pass = om
	return mat
