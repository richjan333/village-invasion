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
const MAX_SPEED := 6.0
const OBSTACLES := [2062.0, 2178.0]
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
# The Tripo mesh is one piece: its wheels are cut out at load (by triangle position) so they can turn, and the body follows the road under
# both axles. Numbers are the model's own (mesh space: x forward, y up, z across); lateral >= WHEEL_Z keeps the hubs' inner sides in the body.
const REAR_AXLE := Vector3(-0.895, 0.695, 0.0)
const FRONT_AXLE := Vector3(1.27, 0.47, 0.0)
const REAR_R := 0.70
const FRONT_R := 0.36
const WHEEL_Z := 0.5
const REAR_TREAD := 0.03      # lowest point of the rear tyres above the mesh's origin
const FRONT_TREAD := 0.13

var state := State.PARKED
var speed := 0.0
var bot_throttle := NAN        # tests: the throttle instead of the keys
var player: Player
var _queue: Array[Vector2] = []      # (time, throttle)
var _clock := 0.0
var _spin := 0.0
var _obstacle_slow := 0.0
var _obstacles_hit := {}
var _said := {}
var _model: Node3D
var _body: MeshInstance3D       # the tractor without its wheels (the model itself when it is one mesh)
var _rear_pivot: Node3D
var _front_pivot: Node3D
var _sink := 0.0                # how deep it has settled into the mud
var _pitch := 0.0
var _seat := Vector3.ZERO       # Kája's feet in the tractor's local space
var _mud: CPUParticles3D
var _smoke: CPUParticles3D

func setup(p: Player, at_x: float) -> void:
	player = p
	name = "ZetorRide"
	position = Vector3(at_x, 0.0, 0.3)
	_model = Part2Kit.new(self).prop("tractor", Vector3.ZERO, 1.0, YAW, true, true)
	Art.matte_all(_model if _model else self)
	_split_wheels()
	_fit_seat()
	_mud = _particles(Color("4a3a2a"), Vector3(-1.4, 0.4, 0.0), Vector3(-1.0, 1.4, 0.0), 0.12)
	_smoke = _particles(Color(0.25, 0.25, 0.25, 0.6), Vector3(0.9, 2.6, 0.2), Vector3(-0.3, 1.0, 0.0), 0.25)
	_smoke.emitting = true
	_smoke.amount = 10
	_pitch = 0.0
	_suspend(0.0)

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

# The wheels become their own meshes on pivots at the axles; everything else stays the body.
func _split_wheels() -> void:
	_body = _model as MeshInstance3D
	if _body == null and _model != null:
		for mi in _model.find_children("*", "MeshInstance3D", true, false):
			_body = mi
			break
	if _body == null or not (_body.mesh is ArrayMesh):
		return
	var mesh := _body.mesh as ArrayMesh
	var arr := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(verts.size())
		for i in verts.size():
			idx[i] = i
	var parts := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]      # body, rear wheels, front wheels
	for t in range(0, idx.size() - 2, 3):
		var w := _wheel_of(verts[idx[t]])
		if w != 0 and _wheel_of(verts[idx[t + 1]]) == w and _wheel_of(verts[idx[t + 2]]) == w:
			parts[w].append_array(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
		else:
			parts[0].append_array(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
	if parts[1].is_empty() or parts[2].is_empty():
		return      # a replacement model with other proportions: leave it whole
	var mat: Material = _body.get_surface_override_material(0)
	var base_mat := mesh.surface_get_material(0)
	var meshes: Array[ArrayMesh] = []
	for k in 3:
		var a := arr.duplicate()
		a[Mesh.ARRAY_INDEX] = parts[k]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, base_mat)
		meshes.append(m)
	_body.mesh = meshes[0]
	_rear_pivot = _wheel_pivot(REAR_AXLE, meshes[1], mat)
	_front_pivot = _wheel_pivot(FRONT_AXLE, meshes[2], mat)

func _wheel_pivot(axle: Vector3, m: ArrayMesh, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = axle
	_body.add_child(pivot)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = -axle
	mi.material_override = _body.material_override
	if mat:
		mi.set_surface_override_material(0, mat)
	pivot.add_child(mi)
	return pivot

func _wheel_of(p: Vector3) -> int:
	if absf(p.z) < WHEEL_Z:
		return 0
	if Vector2(p.x - REAR_AXLE.x, p.y - REAR_AXLE.y).length() <= REAR_R:
		return 1
	if Vector2(p.x - FRONT_AXLE.x, p.y - FRONT_AXLE.y).length() <= FRONT_R:
		return 2
	return 0

# Both axles ride the road: the body pitches about the rear tyres' contact point to the front tyres' height. dist = metres rolled this frame.
func _suspend(dist: float, spin_extra := 0.0) -> void:
	if _rear_pivot:
		_rear_pivot.rotation.z -= (dist + spin_extra) / REAR_R
		_front_pivot.rotation.z -= dist / FRONT_R
	var xr := position.x + REAR_AXLE.x
	var xf := position.x + FRONT_AXLE.x
	var hr := Nature.height(xr, position.z, Dressing.AMP_F)
	var hf := Nature.height(xf, position.z, Dressing.AMP_F)
	var wheelbase := FRONT_AXLE.x - REAR_AXLE.x
	# the front tyres hang 0.1 m higher than the rear ones in the mesh: the base pitch cancels that
	var target := atan2((hf - FRONT_TREAD) - (hr - REAR_TREAD), wheelbase)
	_pitch = lerp_angle(_pitch, target, 0.35)
	var pivot_pt := Vector3(REAR_AXLE.x, REAR_TREAD, 0.0)      # rear contact point in mesh space
	var r := Basis(Vector3.BACK, _pitch)
	position.y = hr - REAR_TREAD
	var jolt := absf(sin(position.x * 1.9)) * 0.012 * minf(speed / 3.0, 1.0)      # a hair of play in the springs
	position.y += jolt
	var base := _body if _body else _model
	base.rotation.z = _pitch
	base.position = pivot_pt - r * pivot_pt + Vector3(0.0, _sink, 0.0)

func mount() -> void:
	if state != State.PARKED:
		return
	state = State.RIDING
	player.locked = true
	player.riding = true      # he stays put on the seat but may still aim and shoot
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
	var spin_extra := 0.0
	var x_before := position.x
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
		_obstacle_slow = maxf(0.0, _obstacle_slow - delta)
		for obstacle_x: float in OBSTACLES:
			if not _obstacles_hit.has(obstacle_x) and position.x + 1.3 >= obstacle_x and x_before <= obstacle_x + 1.0:
				_obstacles_hit[obstacle_x] = true
				_obstacle_slow = 1.0
		speed = clampf(speed, 0.0, MAX_SPEED)
		position.x += speed * delta * (0.7 if _obstacle_slow > 0.0 else 1.0)
		_run_over(x_before)
		_lines()
	elif state == State.SINKING:
		speed = move_toward(speed, 0.0, 3.0 * delta)
		position.x += speed * delta
		_sink = move_toward(_sink, -0.35, 0.25 * delta)      # it settles into the mud
		if throttle > 0.1:
			_spin += delta
			_mud.emitting = true
			spin_extra = 9.0 * delta      # the rear wheels churn in place
		else:
			_mud.emitting = false
		if _spin >= SPIN_TRIES or _clock > float(_said.get("sink_t", _clock)) + 7.0:
			_give_up()
		elif not _said.has("sink_t"):
			_said["sink_t"] = _clock
			get_tree().create_timer(2.4).timeout.connect(func(): if state == State.SINKING: Game.say("Kája: Plyn! No tak, Zetore… plyn!", 2.4))
	_suspend(position.x - x_before, spin_extra)      # the road is bumpy: the axles follow it, the wheels turn
	_place_player()

# Sweep the travelled x interval so a fast frame cannot pass through an alien.
func _run_over(x_before: float) -> void:
	if speed <= 3.0:
		return
	var from_x := Part2.world_x(x_before)
	var to_x := global_position.x
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.kind not in ["runner", "rider", "heavy"]:
			continue
		if e.global_position.x < minf(from_x, to_x) - 1.6 or e.global_position.x > maxf(from_x, to_x) + 1.6:
			continue
		if absf(e.global_position.z - global_position.z) > 1.6 or not e.is_on_floor():
			continue
		# _die normally creates a ragdoll for style D. Suppress that synchronously,
		# then freeze the dead enemy so its regular death animation cannot undo the pancake.
		var style := Enemy.death_style
		Enemy.death_style = "A"
		e._die()
		Enemy.death_style = style
		e.set_physics_process(false)
		e.velocity = Vector3.ZERO
		if is_instance_valid(e._model):
			e._model.rotation = Vector3.ZERO
			var sx := -1.0 if e._model.scale.x < 0.0 else 1.0
			e._model.scale = Vector3(1.35 * sx, 0.07, 1.35)
		Fx.burst(e.global_position + Vector3.UP * 0.1, Color(0.75, 0.6, 0.45), 14, 2.5, 0.12, 0.5, 3.0)
		get_tree().create_timer(1.2).timeout.connect(func() -> void: if is_instance_valid(e): e.queue_free())

var _last := 0.0

func _place_player() -> void:
	if state == State.RIDING or state == State.SINKING:
		var at := (_body if _body else _model).to_global(_seat)
		player.global_position = at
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
	player.riding = false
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
