class_name ZetorRide
extends Node3D
# Part 3: one minute on the JZD's Zetor down the field road (docs/DESIGN_part3_talir.md §3.2). Throttle → / brake ← only; the old tractor
# answers late (the input goes through RESPONSE seconds of delay), speeds up lazily and takes long to stop, so the player feels in his hands
# what Kája later says about the saucer's controls ("the same response as a Zetor"). In the mud before the forest it sinks and stays.
# Lives under FrameB: local x = route x.

signal mounted
signal stuck_for_good

enum State { PARKED, RIDING, SINKING, DONE }

const RESPONSE := 0.45        # s between the key and the tractor doing something
const ACCEL := 1.6
const BRAKE := 3.2
const COAST := 0.35
const MAX_SPEED := 7.5
# Kája sits in the cab. SEAT_F (his feet) and CAB_WINDOW_F (the side window cut into the solid Tripo cab so he shows) are fractions of the tractor model's
# bounding box (x forward, y up, z towards the camera), so a replacement Zetor mesh only needs these retuned, not the code.
const SEAT_F := Vector3(0.40, 0.22, 0.5)
const CAB_WINDOW_F := AABB(Vector3(0.15, 0.575, 0.663), Vector3(0.323, 0.378, 0.45))
const CAB_OPEN := true       # the open-cab Zetor (assets/tripo/story/zetor.glb) needs no window cut into the cab
const CAB_SHADER: Shader = preload("res://shaders/visual/tripo_cutaway.gdshader")
const MUD_DRAG := 4.5
const SPIN_TRIES := 2.6       # s of throttle in the mud before Kája gives up
const Nature = preload("res://scripts/part2/zones/nature.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const YAW := 0.0              # the Tripo tractor already faces +x (small front wheels ahead)

var state := State.PARKED
var speed := 0.0
var bot_throttle := NAN        # tests: the throttle instead of the keys
var player: Player
var _queue: Array[Vector2] = []      # (time, throttle)
var _clock := 0.0
var _spin := 0.0
var _said := {}
var _model: Node3D
var _seat := Vector3.ZERO       # Kája's feet in the tractor's local space
var _mud: CPUParticles3D
var _smoke: CPUParticles3D

func setup(p: Player, at_x: float) -> void:
	player = p
	name = "ZetorRide"
	position = Vector3(at_x, 0.0, 0.3)
	_model = Part2Kit.new(self).prop("tractor", Vector3.ZERO, 1.0, YAW, true, true)
	_fit_seat()
	_mud = _particles(Color("4a3a2a"), Vector3(-1.4, 0.4, 0.0), Vector3(-1.0, 1.4, 0.0), 0.12)
	_smoke = _particles(Color(0.25, 0.25, 0.25, 0.6), Vector3(0.9, 2.6, 0.2), Vector3(-0.3, 1.0, 0.0), 0.25)
	_smoke.emitting = true
	_smoke.amount = 10

# Seat and cab window from the model's bounds; the window is cut out of every mesh with the skin material.
func _fit_seat() -> void:
	if _model == null:
		return
	var meshes: Array = _model.find_children("*", "MeshInstance3D", true, false)
	if _model is MeshInstance3D:
		meshes.append(_model)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in meshes:
		var local := _model.global_transform.affine_inverse() * mi.global_transform if mi != _model else Transform3D.IDENTITY
		box = (local * mi.get_aabb()) if first else box.merge(local * mi.get_aabb())
		first = false
	_seat = box.position + box.size * SEAT_F
	if CAB_OPEN:
		return
	var window := AABB(box.position + box.size * CAB_WINDOW_F.position, box.size * CAB_WINDOW_F.size)
	for mi: MeshInstance3D in meshes:
		for surface in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(surface) as ShaderMaterial
			if m:
				m.shader = CAB_SHADER
				m.set_shader_parameter("hole_min", window.position)
				m.set_shader_parameter("hole_max", window.end)

func mount() -> void:
	if state != State.PARKED:
		return
	state = State.RIDING
	player.locked = true
	player.velocity = Vector3.ZERO
	player.script_speed = 0.0
	player.turn_to(1, 0.2)
	_place_player()
	mounted.emit()

func _physics_process(delta: float) -> void:
	if state == State.PARKED or state == State.DONE or not is_instance_valid(player):
		return
	_clock += delta
	var raw := bot_throttle if not is_nan(bot_throttle) else Input.get_axis("move_left", "move_right")
	_queue.append(Vector2(_clock, raw))
	while not _queue.is_empty() and _queue[0].x <= _clock - RESPONSE:
		_last = _queue.pop_front().y
	var throttle := _last
	var in_mud := position.x >= ZoneZetor.MUD_X0 + 1.5
	if state == State.RIDING:
		if throttle > 0.1:
			speed += ACCEL * throttle * (1.0 - speed / MAX_SPEED) * delta * 1.6
		elif throttle < -0.1:
			speed -= BRAKE * -throttle * delta
		else:
			speed -= COAST * delta
		if in_mud:
			speed -= MUD_DRAG * delta
			if speed <= 0.35:
				state = State.SINKING
				Game.say("Kája: Ne… ne, ne, ne!", 2.2)
		speed = clampf(speed, 0.0, MAX_SPEED)
		position.x += speed * delta
		_lines()
	elif state == State.SINKING:
		speed = move_toward(speed, 0.0, 3.0 * delta)
		position.x += speed * delta
		_model.position.y = move_toward(_model.position.y, -0.35, 0.25 * delta)      # it settles into the mud
		if throttle > 0.1:
			_spin += delta
			_mud.emitting = true
			_model.rotation.z = sin(_clock * 30.0) * 0.015
		else:
			_mud.emitting = false
		if _spin >= SPIN_TRIES or _clock > float(_said.get("sink_t", _clock)) + 7.0:
			_give_up()
		elif not _said.has("sink_t"):
			_said["sink_t"] = _clock
			get_tree().create_timer(2.4).timeout.connect(func(): if state == State.SINKING: Game.say("Kája: Plyn! No tak, Zetore… plyn!", 2.4))
	position.y = Nature.height(position.x, position.z, Dressing.AMP_F)      # the road is bumpy: ride up and down its swells
	# a little bounce over the ruts while moving
	if state == State.RIDING and _model:
		_model.position.y = absf(sin(position.x * 1.7)) * 0.04 * minf(speed / 3.0, 1.0)
		_model.rotation.z = sin(position.x * 0.9) * 0.012 * minf(speed / 3.0, 1.0)
	_place_player()

var _last := 0.0

func _place_player() -> void:
	if state == State.RIDING or state == State.SINKING:
		var p := Part2.world_x(position.x) + _seat.x
		player.global_position = Vector3(p, position.y + _seat.y + (_model.position.y if _model else 0.0), position.z + _seat.z)
		player.velocity = Vector3.ZERO

# What Kája says on the way; once each, by distance.
func _lines() -> void:
	var lines := [
		[1964.0, "Kája: Tak jo, Zetore. Hezky zlehka."],
		[2010.0, "Kája: Volant má vůli jak ÚV v pátek odpoledne."],
		[2080.0, "Kája: Brzdí to, až když si to rozmyslí."],
		[2150.0, "Kája: Ještě kousek a je les. Odtud už to bude…"],
	]
	for l in lines:
		if position.x >= float(l[0]) and not _said.has(l[0]):
			_said[l[0]] = true
			Game.say(String(l[1]), 3.0)

func _give_up() -> void:
	state = State.DONE
	_mud.emitting = false
	_smoke.emitting = false
	Game.say("Kája: Zapad až po nápravu. Tak pěšky… Boženka mě zabije.", 3.4)
	player.global_position = Vector3(Part2.world_x(position.x + 3.2), 0.05, 0.0)
	player.velocity = Vector3.ZERO
	player.locked = false
	stuck_for_good.emit()

func _particles(col: Color, at: Vector3, dir: Vector3, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 24
	p.lifetime = 0.9
	p.emitting = false
	p.direction = dir
	p.spread = 25.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -9.0, 0)
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.radial_segments = 6
	m.rings = 3
	p.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if col.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = mat
	add_child(p)
	return p
