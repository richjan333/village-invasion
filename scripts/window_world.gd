class_name WindowWorld
extends Node3D
# The view from Kája's window as a real little 3D scene (it lives in the WindowView's own SubViewport world, so nothing of it shows in the game):
# our own street seen from the first floor, with the same houses, red wire fences, lamps, pavement, kerb and parked cars as the family-house
# streets, and the invasion going on in it: saucers with beams, aliens striding along the road, neighbours running for cover, flintlock flashes.

const EYE := Vector3(0.0, 1.75, 0.0)      # the kitchen window on the ground floor, looking over our front garden
const JUMP_X := 2.5                 # where the alien clears our fence
const GARDEN_FENCE_Z := 4.5          # our front garden ends here
const PAVE_Z0 := 5.2
const KERB_Z := 7.3
const ROAD_Z0 := 7.45
const ROAD_Z1 := 11.45
const KERB2_Z := 11.6
const PAVE2_Z1 := 13.7
const FENCE2_Z := 13.9
const HOUSE2_Z := 18.6               # opposite houses stand behind their front gardens, like ours
const SPAN := 70.0                   # how far (x) the scene runs either side of the window

var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _actors: Array = []              # {node, kind, vx, legs, arms, phase, z}
var _bolts: Array = []               # {node, vel, life}
var _saucers: Array = []
var _bolt_cd := 0.8
var cam: Camera3D

func _ready() -> void:
	_rng.seed = 1984
	Env.build(self)
	for c in get_children():
		if c is WorldEnvironment:
			var e := (c as WorldEnvironment).environment      # the small view does without the screen-space effects (they need full-size buffers)
			e.ssao_enabled = false
			e.glow_enabled = false
	cam = Camera3D.new()
	cam.fov = 66.0
	cam.near = 0.1
	cam.far = 400.0
	add_child(cam)
	cam.look_at_from_position(EYE, EYE + Vector3(0.0, -1.3, 10.0))      # cameras look down -Z: turn it toward the street (+Z), tilted a little down
	cam.current = true
	_ground()
	_street()
	_houses()
	_lamps()
	_parked()
	_trees()
	_sky()
	_cast()

func _process(delta: float) -> void:
	_t += delta
	# the window is a fixed frame: the camera does not move or turn
	cam.fov = 64.0
	cam.look_at_from_position(EYE, EYE + Vector3(0.0, -0.9, 10.0))
	_run_alien(delta)
	for a in _actors:
		if not a.node.visible and _t >= a.reveal:
			a.node.visible = true
	for a in _actors:
		_animate(a, delta)
	for s in _saucers:
		var n: Node3D = s.node
		n.position.x += s.vx * delta
		if n.position.x > SPAN * 1.8:
			n.position.x = -SPAN * 1.8
		n.position.y = s.y + sin(_t * 1.1 + s.ph) * 0.8
		n.rotation.y += delta * 0.4
	_bolt_cd -= delta
	if _bolt_cd <= 0.0:
		_bolt_cd = _rng.randf_range(0.7, 1.6)
		_fire_bolt()
	for i in range(_bolts.size() - 1, -1, -1):
		var b: Dictionary = _bolts[i]
		b.life -= delta
		(b.node as Node3D).position += (b.vel as Vector3) * delta
		if b.life <= 0.0:
			(b.node as Node3D).queue_free()
			_bolts.remove_at(i)

# ------------------------------------------------------------------ the street

func _box(pos: Vector3, size: Vector3, color: Color, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat if mat else Art.toon(color, Color.BLACK, 0.0, false)
	mi.position = pos
	add_child(mi)
	return mi

func _prop(model: String, pos: Vector3, yaw := 0.0, scale_f := 1.0, outline := true) -> Node3D:
	var m := Art.model(model, outline)
	if m == null:
		return null
	m.position = pos
	m.rotation_degrees.y = yaw
	m.scale = Vector3.ONE * scale_f
	add_child(m)
	return m

func _ground() -> void:
	_box(Vector3(0, -0.2, 60.0), Vector3(SPAN * 4.0, 0.4, 160.0), Level.GROUND_GRASS)

func _street() -> void:
	var lawn := _box(Vector3(0, 0.01, GARDEN_FENCE_Z / 2.0 - 0.6), Vector3(SPAN * 3.0, 0.03, GARDEN_FENCE_Z + 1.2), Color(0.38, 0.55, 0.26))      # our front garden, up to the fence
	lawn.material_override = Art.toon(Color(0.4, 0.58, 0.27))
	var len := SPAN * 2.0 + 40.0
	_box(Vector3(0, 0.0, (ROAD_Z0 + ROAD_Z1) / 2.0), Vector3(len, 0.01, ROAD_Z1 - ROAD_Z0), Color(0.3, 0.29, 0.33))
	var x := -SPAN
	while x < SPAN:
		_box(Vector3(x, 0.012, (ROAD_Z0 + ROAD_Z1) / 2.0), Vector3(1.6, 0.01, 0.16), Color(0.7, 0.55, 0.45))
		x += 5.0
	for side in [[PAVE_Z0, KERB_Z], [KERB2_Z + 0.2, PAVE2_Z1]]:
		var z0: float = side[0]
		var z1: float = side[1]
		var pave := _box(Vector3(0, 0.015, (z0 + z1) / 2.0), Vector3(len, 0.03, z1 - z0), Color(0.7, 0.69, 0.66))
		pave.material_override = Art.pattern(Color(0.80, 0.78, 0.74), Color(0.70, 0.68, 0.66), 9, 1.2, true)
	_box(Vector3(0, 0.075, KERB_Z + 0.1), Vector3(len, 0.15, 0.22), Color(0.74, 0.72, 0.68))
	_box(Vector3(0, 0.075, KERB2_Z), Vector3(len, 0.15, 0.22), Color(0.74, 0.72, 0.68))
	# front gardens on both sides: lawn strip, red wire fence with stone pillars, a hedge here and there
	for fz in [GARDEN_FENCE_Z, FENCE2_Z]:
		var fx := -SPAN
		var yaw := 0.0
		while fx < SPAN:
			_prop("fence_wire", Vector3(fx, 0, fz), yaw, 1.0, true)
			var pl := _box(Vector3(fx, 0.2, fz + 0.1), Vector3(2.0, 0.4, 0.2), Color(0.62, 0.6, 0.57))      # the low concrete plinth under the mesh
			pl.material_override = Art.pattern(Color(0.64, 0.62, 0.58), Color(0.56, 0.54, 0.5), 1, 0.5, false)
			fx += 2.0
		fx = -SPAN
		while fx < SPAN:
			_prop("gate_pillar", Vector3(fx, 0, fz), 0.0, 1.0, false)
			fx += 6.3
		fx = -SPAN + 3.0
		while fx < SPAN:
			if _rng.randf() < 0.6 and not (fz == GARDEN_FENCE_Z and absf(fx - JUMP_X) < 5.0):
				_prop("hedge" if _rng.randf() < 0.6 else "bush_round", Vector3(fx, 0, fz + (-0.5 if fz == GARDEN_FENCE_Z else 0.5)), 0.0, 0.9, false)
			fx += _rng.randf_range(4.0, 9.0)
	# paths to the doors
	var hx := -3.0 * 13.8
	for i in 7:
		_box(Vector3(hx + i * 13.8, 0.02, (HOUSE2_Z + FENCE2_Z) / 2.0 + 0.5), Vector3(1.0, 0.03, HOUSE2_Z - FENCE2_Z - 1.0), Color(0.66, 0.63, 0.58))

func _houses() -> void:
	var fam: Array = Level.FAMILY
	var x := -SPAN - 6.0
	var k := 0
	while x < SPAN + 14.0:
		var model: String = fam[(k * 7 + 3) % fam.size()]
		var yaw := 180.0
		var m := _prop(model, Vector3(x, 0, HOUSE2_Z), yaw, 1.0, true)
		if m and k % 2 == 1:
			m.scale.x = -1.0
		x += 13.8
		k += 1
	# the second row, a hint of a prefab estate on the horizon, with lit windows
	x = -SPAN - 20.0
	while x < SPAN + 30.0:
		var w := _rng.randf_range(10.0, 16.0)
		var h := _rng.randf_range(14.0, 26.0)
		var b := _box(Vector3(x, h / 2.0, 70.0), Vector3(w, h, 11.0), Color(0.58, 0.55, 0.55))
		var wy := 3.0
		while wy < h - 1.5:
			var wx := -w / 2.0 + 1.4
			while wx < w / 2.0 - 1.0:
				if _rng.randf() < 0.45:
					_box(Vector3(x + wx, wy, 64.4), Vector3(0.9, 1.2, 0.05), Color(1.0, 0.85, 0.5), Art.toon(Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4), 1.6, false))
				wx += 3.0
			wy += 3.2
		x += w + _rng.randf_range(1.0, 5.0)

func _lamps() -> void:
	# concrete lamp posts with the megaphone, on both kerbs, kept off the middle of the picture
	var spots := [[-10.5, 6.9, -90.0], [10.0, 6.9, -90.0], [-24.0, 6.9, -90.0], [26.0, 6.9, -90.0],
		[-5.5, 12.0, 90.0], [8.0, 12.0, 90.0], [-22.0, 12.0, 90.0], [24.0, 12.0, 90.0]]
	for sp in spots:
		_prop("lamp", Vector3(sp[0], 0, sp[1]), sp[2], 1.0, true)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.5)
		l.light_energy = 1.4
		l.omni_range = 9.0
		l.position = Vector3(sp[0], 5.0, sp[1] + (0.9 if sp[1] < 10.0 else -0.9))
		add_child(l)

func _parked() -> void:
	# cars at the kerb with the near wheels up on the pavement, like in the game
	var cars := ["car_teal", "car_pink", "car_wartburg", "car_pink", "car_teal"]
	var spots := [[-30.0, 1], [-4.0, 1], [21.0, 1], [-22.0, -1], [14.0, -1]]
	for i in spots.size():
		var side: int = spots[i][1]
		var z := ROAD_Z0 - 0.15 + 0.65 if side > 0 else ROAD_Z1 + 0.15 - 0.65
		_prop(cars[i], Vector3(spots[i][0], 0, z), 0.0 if side > 0 else 180.0)

func _trees() -> void:
	var x := -SPAN
	while x < SPAN:
		x += _rng.randf_range(10.0, 20.0)
		_prop("oak" if _rng.randf() < 0.5 else "fruit_tree", Vector3(x, 0, 2.0 + _rng.randf_range(0.0, 1.6)), 0.0, _rng.randf_range(0.6, 0.9), false)
		_prop("pine", Vector3(x + 5.0, 0, 28.0 + _rng.randf_range(0.0, 10.0)), 0.0, _rng.randf_range(1.6, 3.0), false)

# ------------------------------------------------------------------ the alien that cuts through our garden

var _alien: Node3D
var _alien_legs: Array = []
var _alien_arms: Array = []

# From t = 2.5 s: it runs along the lawn right under the window, swerves toward the street, vaults our fence and sprints across the road.
func _run_alien(delta: float) -> void:
	if _alien == null:
		_alien = Node3D.new()
		add_child(_alien)
		var m := Art.model("runner", true)
		if m:
			_alien.add_child(m)
			_alien_legs = [m.get_node_or_null("LegL"), m.get_node_or_null("LegR")]
			_alien_arms = [m.get_node_or_null("ArmL"), m.get_node_or_null("ArmR")]
		_alien.position = Vector3(-14.0, 0.0, 3.0)
		_alien.visible = false
	var k := _t - 2.5
	if k < 0.0:
		return
	_alien.visible = true
	const SPEED := 8.0
	var run_x := JUMP_X - 4.0       # x where it swerves
	var x := -14.0 + SPEED * k
	var pos := Vector3(x, 0.0, 3.0)
	var yaw := 0.0
	var air := false
	if x > run_x:
		var u := clampf((x - run_x) / 4.0, 0.0, 1.0)      # 0 -> 1 over the diagonal run to the fence
		pos = Vector3(x, 0.0, lerpf(3.0, GARDEN_FENCE_Z - 0.6, u))
		yaw = -atan2(GARDEN_FENCE_Z - 0.6 - 3.0, 4.0) * u * 0.8
		if x > JUMP_X:
			var j := clampf((x - JUMP_X) / 3.2, 0.0, 1.0)      # the vault: up and over the fence line, down on the pavement
			air = j < 1.0
			pos = Vector3(x, 1.7 * sin(j * PI), lerpf(GARDEN_FENCE_Z - 0.6, PAVE_Z0 + 0.8, j))
			yaw = -0.5
			if j >= 1.0:
				var d := (x - JUMP_X - 3.2) / 6.0      # on the road it bends back to run along the street
				pos = Vector3(x, 0.0, lerpf(PAVE_Z0 + 0.8, 9.0, clampf(d, 0.0, 1.0)))
				yaw = -0.5 * (1.0 - clampf(d, 0.0, 1.0))
	_alien.position = pos
	_alien.rotation.y = yaw
	var ph := _t * 14.0
	var sw := 0.9 * sin(ph) if not air else 0.7
	if _alien_legs.size() == 2:
		if _alien_legs[0]:
			(_alien_legs[0] as Node3D).rotation.z = sw
		if _alien_legs[1]:
			(_alien_legs[1] as Node3D).rotation.z = -sw if not air else 0.7 * 0.0 - 0.5
	for i in _alien_arms.size():
		if _alien_arms[i]:
			(_alien_arms[i] as Node3D).rotation.z = (-sw if i == 0 else sw) * 0.7 if not air else 2.2
	if x > 60.0:
		_alien.visible = false

# ------------------------------------------------------------------ the sky

func _sky() -> void:
	for i in 3:
		var holder := Node3D.new()
		add_child(holder)
		var y := 20.0 + i * 5.0
		holder.position = Vector3(-60.0 + i * 55.0, y, 40.0 + i * 15.0)
		if i == 0:
			y = 13.0      # the first one hangs low over the roofs opposite, large, and sweeps slowly across the picture
			holder.position = Vector3(-26.0, y, 30.0)
		var ship := Art.model("mothership", false)
		if ship:
			ship.scale = Vector3.ONE * (0.9 if i == 0 else 0.5)
			holder.add_child(ship)
		var beam := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.6
		cone.bottom_radius = 4.0
		cone.height = y
		cone.radial_segments = 16
		beam.mesh = cone
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(0.5, 1.0, 0.8, 0.14)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.position = Vector3(0, -y / 2.0, 0)
		holder.add_child(beam)
		_saucers.append({"node": holder, "vx": 2.6 if i == 0 else 1.5 + i * 0.7, "y": y, "ph": float(i)})

# ------------------------------------------------------------------ the cast

func _cast() -> void:
	# aliens striding along the road (some run, the heavy ones plod), neighbours bolting along the pavements
	for i in 5:
		_actor("runner", -SPAN * 0.5 + i * 22.0, 8.1 + (i % 2) * 3.0, 4.0 + i * 0.5, -1.0 if i % 2 == 0 else 1.0)
	for i in 2:
		_actor("heavy", -20.0 + i * 50.0, 9.4, 1.4, 1.0 if i == 0 else -1.0)
	for i in 6:
		var v: String = Level.VILLAGERS[i % Level.VILLAGERS.size()]
		_actor(v, -30.0 + i * 11.0, 6.3 if i % 2 == 0 else 12.6, 3.6 + (i % 3) * 0.5, 1.0 if i % 2 == 0 else -1.0)
	_actor("drone", 10.0, 9.0, 3.0, -1.0)

func _actor(model: String, x: float, z: float, speed: float, dir: float) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var m := Art.model(model, true)
	if m == null:
		holder.queue_free()
		return
	holder.add_child(m)
	holder.position = Vector3(x, 0.0, z)
	var flying := model == "drone"
	if flying:
		holder.position.y = 6.5
	holder.visible = false      # the street starts empty and quiet; the cast comes on one by one
	var a := {"node": holder, "model": m, "kind": model, "reveal": 1.6 + float(_actors.size()) * 0.45 + _rng.randf() * 0.4, "vx": speed * dir, "phase": _rng.randf() * 6.0, "z": z,
		"legs": [m.get_node_or_null("LegL"), m.get_node_or_null("LegR")],
		"arms": [m.get_node_or_null("ArmL"), m.get_node_or_null("ArmR")], "flying": flying}
	m.scale.x = signf(dir)
	_actors.append(a)

func _animate(a: Dictionary, delta: float) -> void:
	var n: Node3D = a.node
	n.position.x += a.vx * delta
	if absf(n.position.x) > SPAN + 10.0:
		n.position.x = -signf(a.vx) * (SPAN + 8.0)
	var sp := absf(a.vx)
	var ph: float = a.phase + _t * sp * 2.6
	if a.flying:
		n.position.y = 6.5 + sin(_t * 2.0 + a.phase) * 0.4
		var spin: Node3D = (a.model as Node3D).get_node_or_null("Spin") as Node3D
		if spin:
			spin.rotation.y += delta * 25.0
		return
	var sw := sin(ph) * (0.9 if a.kind == "runner" else 0.5)
	var legs: Array = a.legs
	if legs[0]:
		(legs[0] as Node3D).rotation.z = sw
	if legs[1]:
		(legs[1] as Node3D).rotation.z = -sw
	var arms: Array = a.arms
	if arms[0]:
		(arms[0] as Node3D).rotation.z = -sw * 0.6
	if arms[1]:
		(arms[1] as Node3D).rotation.z = sw * 0.6
	(a.model as Node3D).position.y = absf(cos(ph)) * 0.06

# A bolt of the aliens' plasma crossing the street toward a house, now and then.
func _fire_bolt() -> void:
	var shooters: Array = []
	for a in _actors:
		if a.kind == "runner" or a.kind == "heavy":
			var px: float = (a.node as Node3D).position.x
			if absf(px) < SPAN * 0.5:
				shooters.append(a)
	if shooters.is_empty():
		return
	var s: Dictionary = shooters[_rng.randi() % shooters.size()]
	var from: Vector3 = (s.node as Node3D).position + Vector3(0, 1.3, 0)
	var to := Vector3(from.x + _rng.randf_range(-6.0, 6.0), _rng.randf_range(1.5, 5.0), HOUSE2_Z - 1.0)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	sm.material = Fx._glow_mat(Color(1.0, 0.3, 0.8))
	mi.mesh = sm
	add_child(mi)
	mi.position = from
	var vel := (to - from).normalized() * 18.0
	_bolts.append({"node": mi, "vel": vel, "life": (to - from).length() / 18.0})
