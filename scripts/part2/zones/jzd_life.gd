class_name JzdLife
extends Node3D
# Everything on the farm that moves by itself: moths round the lamps, a failing lamp, the flag, chimney smoke, the silo beacon, crows that
# take off when the hero comes close, Bozenka at her hatch, idling tractors, the distant ship and drifting straw. All animation is
# procedural (no AnimationPlayer): one _process, no per-frame allocations. Only built for part 2, only runs while the hero is near.

const LAMPS := [1780, 1852, 1888, 1924]
const ACTIVE_RANGE := 60.0
const MOTH_COLOR := Color("ffe2a8")

var player: Node3D
var wind := 0.5
var _t := 0.0
var _moths: Array = []            # {node, lamp: Vector3, phase, rate, radius}
var _buzz_light: SpotLight3D
var _barn_lights: Array[OmniLight3D] = []
var _barn_base: Array[float] = []
var _beacon: Block
var _flag_mat: ShaderMaterial
var _bozenka: Node3D
var _boz_base := Vector3.ZERO
var _tractors: Array[Node3D] = []
var _tractor_base: Array[Vector3] = []
var _ship: Node3D
var _ship_base := Vector3.ZERO
var _ship_lights: Array[Node3D] = []
var _ship_rings: Array[Node3D] = []
var _crows: Array = []            # {node, wings: [l, r], perch, state, t, dir}
var _straw: CPUParticles3D
var _lantern: Node3D
var _lantern_light: OmniLight3D
var _mist: Array[MeshInstance3D] = []
var _searchlights: Array = []     # {pivot, base, speed, phase}

func setup(k: Part2Kit, bozenka: Node3D, tractors: Array[Node3D], ship: Node3D) -> void:
	name = "JzdLife"
	_bozenka = bozenka
	if _bozenka:
		_boz_base = _bozenka.rotation
	_tractors = tractors
	for tr in tractors:
		_tractor_base.append(tr.position)
	_ship = ship
	if ship:
		_ship_base = ship.position
		for i in 10:
			var l := ship.find_child("l%d" % i, true, false) as Node3D
			if l:
				_ship_lights.append(l)
		for i in 3:
			var r := ship.find_child("ring%d" % i, true, false) as Node3D
			if r:
				_ship_rings.append(r)
	_find_lights(k.root)
	_build_moths(k)
	_build_flag(k)
	_build_chimney(k)
	_build_beacon(k)
	_build_crows(k)
	_build_straw(k)
	_build_lantern(k)
	_build_mist(k)
	_build_searchlights()

func _find_lights(root: Node3D) -> void:
	var lamp := root.get_node_or_null("JzdLamp1888")
	if lamp:
		for c in lamp.get_children():
			if c is SpotLight3D:
				_buzz_light = c
	var barn := root.get_node_or_null("JzdSection1")
	if barn:
		for c in barn.find_children("*", "OmniLight3D", true, false):
			_barn_lights.append(c)
			_barn_base.append((c as OmniLight3D).light_energy)

func _soft(color: Color, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := SphereMesh.new()
	q.radius = size
	q.height = size * 2.0
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _build_moths(k: Part2Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for x in LAMPS:
		for i in 4:
			var m := _soft(MOTH_COLOR, 0.03)
			add_child(m)
			_moths.append({"node": m, "lamp": Vector3(x, 5.4, -3.7), "phase": rng.randf() * TAU,
				"rate": rng.randf_range(1.6, 3.4), "radius": rng.randf_range(0.35, 0.9), "wing": rng.randf_range(18.0, 30.0)})

func _build_flag(k: Part2Kit) -> void:
	# A red flag on a pole on the gatehouse roof.
	var pole := Node3D.new()
	pole.position = Vector3(1741.2, 2.8, -7.0)
	add_child(pole)
	var pk := Part2Kit.new(pole)
	pk.cyl(Vector3(0, 1.4, 0), 0.035, 2.8, Color("505a5c"), false)
	pk.box(Vector3(0, 2.8, 0), Vector3(0.09, 0.09, 0.09), Color("d0b46a"))
	var cloth := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.5, 0.85)
	plane.subdivide_width = 14
	plane.subdivide_depth = 5
	plane.orientation = PlaneMesh.FACE_Z
	cloth.mesh = plane
	_flag_mat = ShaderMaterial.new()
	_flag_mat.shader = load("res://shaders/flag.gdshader")
	_flag_mat.set_shader_parameter("tint", Color("8a1d1c"))
	_flag_mat.set_shader_parameter("shade", Color("40080c"))
	cloth.material_override = _flag_mat
	cloth.position = Vector3(0.78, 2.35, 0)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole.add_child(cloth)
	var star := k.label("★", Vector3(1741.8, 2.38, -6.99), 64, 0.006, Color("e8c85a"), Color("40080c"))
	star.reparent(pole, true)
	star.billboard = BaseMaterial3D.BILLBOARD_DISABLED

func _build_chimney(k: Part2Kit) -> void:
	# The milk-hatch hut has a stove: a short tin pipe and a thread of smoke.
	var pk := Part2Kit.new(self)
	pk.cyl(Vector3(1817.6, 3.95, -3.5), 0.11, 1.2, Color("4b4f51"), false)
	pk.cyl(Vector3(1817.6, 4.62, -3.5), 0.17, 0.1, Color("34383a"), false)
	var p := CPUParticles3D.new()
	p.position = Vector3(1817.6, 4.7, -3.5)
	p.amount = 26
	p.lifetime = 4.2
	p.direction = Vector3(0.35, 1, 0)
	p.spread = 10.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.85
	p.gravity = Vector3(0.25, 0.12, 0)
	p.angular_velocity_min = -40
	p.angular_velocity_max = 40
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.62, 0.6, 0.7, 0.3)
	sm.material = mat
	p.mesh = sm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(0.5, 1.2))
	curve.add_point(Vector2(1, 2.2))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _build_beacon(k: Part2Kit) -> void:
	_beacon = Part2Kit.new(self).cyl(Vector3(1832, 12.75, -16), 0.2, 0.3, Color("ff4a3a"), false, Color("ff2418"), 3.0)

func _build_crows(k: Part2Kit) -> void:
	var perches := [Vector3(1832, 12.6, -16), Vector3(1736.5, 4.55, -4.0), Vector3(1826, 3.5, -3.5), Vector3(1789.2, 1.2, -4.7), Vector3(1900, 5.9, -3.7)]
	for i in perches.size():
		var crow := Node3D.new()
		crow.position = perches[i]
		add_child(crow)
		var ck := Part2Kit.new(crow)
		var ink := Color("15181c")
		ck.box(Vector3(0, 0.17, 0), Vector3(0.34, 0.2, 0.17), ink)
		ck.box(Vector3(0.2, 0.28, 0), Vector3(0.14, 0.14, 0.12), ink)
		ck.box(Vector3(0.3, 0.27, 0), Vector3(0.12, 0.04, 0.05), Color("5a4a2a"))
		ck.box(Vector3(-0.24, 0.15, 0), Vector3(0.22, 0.05, 0.1), ink)
		var wl := Node3D.new()
		var wr := Node3D.new()
		wl.position = Vector3(0, 0.22, 0.07)
		wr.position = Vector3(0, 0.22, -0.07)
		crow.add_child(wl)
		crow.add_child(wr)
		Part2Kit.new(wl).box(Vector3(0, 0, 0.19), Vector3(0.3, 0.025, 0.38), ink)
		Part2Kit.new(wr).box(Vector3(0, 0, -0.19), Vector3(0.3, 0.025, 0.38), ink)
		_crows.append({"node": crow, "wings": [wl, wr], "perch": perches[i], "state": 0, "t": randf() * 5.0, "dir": 1.0 if i % 2 == 0 else -1.0, "peck": randf() * 3.0})

func _build_straw(k: Part2Kit) -> void:
	_straw = CPUParticles3D.new()
	_straw.amount = 70
	_straw.lifetime = 7.0
	_straw.preprocess = 7.0
	_straw.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_straw.emission_box_extents = Vector3(22, 1.8, 7)
	_straw.direction = Vector3(1, 0.1, 0)
	_straw.spread = 25.0
	_straw.initial_velocity_min = 0.4
	_straw.initial_velocity_max = 1.4
	_straw.gravity = Vector3(0.3, -0.05, 0)
	_straw.angular_velocity_min = -120
	_straw.angular_velocity_max = 120
	_straw.local_coords = false
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("c9b36c")
	bm.material = m
	_straw.mesh = bm
	_straw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_straw.position = Vector3(1744, 1.6, 0)
	add_child(_straw)

func _build_lantern(k: Part2Kit) -> void:
	# A storm lantern on a hook beside the barn doors, swinging in the gusts.
	_lantern = Node3D.new()
	_lantern.position = Vector3(1796.2, 3.25, -9.7)
	add_child(_lantern)
	var lk := Part2Kit.new(_lantern)
	lk.cyl(Vector3(0, -0.2, 0), 0.008, 0.4, Color("2d3234"), false)
	lk.box(Vector3(0, -0.52, 0), Vector3(0.2, 0.26, 0.2), Color("f2c77d"), Color("ffb85a"), 1.6)
	lk.box(Vector3(0, -0.36, 0), Vector3(0.24, 0.05, 0.24), Color("2d3234"))
	lk.box(Vector3(0, -0.68, 0), Vector3(0.24, 0.05, 0.24), Color("2d3234"))
	_lantern_light = lk.light(Vector3(0, -0.52, 0.15), Color("ffb85a"), 1.5, 6.5)      # swings with the lantern, so the wall and the hay flicker

# Low mist banks that drift with the wind, re-seeded ahead of the hero as they fall behind.
func _build_mist(k: Part2Kit) -> void:
	for i in 7:
		var m := k.ground_haze(Vector3(1740 + i * 32, 0.5, -3.0 + (i % 3) * 3.5), Vector2(26, 5.5), Color(0.55, 0.6, 0.72, 0.07))
		m.reparent(self, true)
		_mist.append(m)

# Far searchlights sweeping the sky (the army looking for the saucer): thin additive cones pivoting at the horizon.
func _build_searchlights() -> void:
	for i in 3:
		var pivot := Node3D.new()
		pivot.position = Vector3(1770 + i * 80, 0.0, -75)
		add_child(pivot)
		var cone := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.1
		cyl.bottom_radius = 1.8
		cyl.height = 90.0
		cyl.radial_segments = 10
		cyl.cap_top = false
		cyl.cap_bottom = false
		cone.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.75, 0.85, 1.0, 0.05)
		mat.disable_fog = true
		cone.material_override = mat
		cone.position.y = 45.0
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(cone)
		_searchlights.append({"pivot": pivot, "base": -0.5 + i * 0.5, "speed": 0.17 + i * 0.05, "phase": i * 2.1})

func _process(delta: float) -> void:
	if not Game.part2:
		return
	if player == null:
		player = Game.player as Node3D
	if player == null:
		return
	var px := Part2.route_x(player.global_position.x)
	if px < 1700.0 or px > 1960.0:
		return
	_t += delta
	# Wind: slow swell with short gusts on top.
	wind = clampf(0.45 + 0.3 * sin(_t * 0.31) + 0.25 * maxf(0.0, sin(_t * 0.93 + sin(_t * 0.17) * 2.0)), 0.0, 1.0)
	if _flag_mat:
		_flag_mat.set_shader_parameter("wind", wind)
	_straw.position.x = px
	_straw.gravity.x = 0.2 + wind * 1.2
	_straw.initial_velocity_max = 0.8 + wind * 2.4
	_moths_step()
	_lamp_and_lights()
	_beacon_step()
	_tractors_step()
	_bozenka_step(px)
	_ship_step()
	_crows_step(delta, px)
	_mist_step(delta, px)
	for sl in _searchlights:
		(sl.pivot as Node3D).rotation.z = sl.base + sin(_t * sl.speed + sl.phase) * 0.55
		(sl.pivot as Node3D).rotation.x = sin(_t * sl.speed * 0.6 + sl.phase) * 0.22
	if _lantern:
		_lantern.rotation.z = sin(_t * 1.9) * (0.05 + wind * 0.14)
		_lantern_light.light_energy = 1.5 * (0.85 + 0.1 * sin(_t * 13.0) + 0.05 * sin(_t * 29.0 + 1.0) + wind * 0.15)

func _moths_step() -> void:
	for m in _moths:
		var lamp: Vector3 = m.lamp
		var a: float = _t * m.rate + m.phase
		var node: Node3D = m.node
		# Erratic orbit: a circle in the lamp's plane plus a bob, with sudden swerves.
		var r: float = m.radius * (0.7 + 0.3 * sin(_t * 0.9 + m.phase * 2.0))
		node.position = lamp + Vector3(cos(a) * r, sin(a * 1.7) * 0.28 - 0.25, sin(a) * r * 0.6)
		node.scale = Vector3(1, 0.4 + 0.6 * absf(sin(_t * m.wing)), 1)   # wing flutter

func _lamp_and_lights() -> void:
	if _buzz_light:
		# A tired sodium lamp: steady, then a stutter every few seconds.
		var cycle := fmod(_t, 7.0)
		var f := 1.0
		if cycle > 5.6 and cycle < 6.3:
			f = 0.25 + 0.75 * (1.0 if fmod(_t * 17.0, 1.0) > 0.5 else 0.0) * (0.6 + 0.4 * sin(_t * 41.0))
		_buzz_light.light_energy = 2.2 * f
	for i in _barn_lights.size():
		_barn_lights[i].light_energy = _barn_base[i] * (0.92 + 0.08 * sin(_t * 7.3 + i) + 0.05 * sin(_t * 19.0 + i * 3.0))

func _beacon_step() -> void:
	if _beacon:
		var on := fmod(_t, 1.6) < 0.28
		_beacon.energy = 4.0 if on else 0.15

func _tractors_step() -> void:
	for i in _tractors.size():
		var tr := _tractors[i]
		if not is_instance_valid(tr):
			continue
		# Idling diesel: a fast low shudder and a slow breathing of the body.
		var s := sin(_t * 31.0 + i) * 0.006 + sin(_t * 13.0) * 0.004
		tr.position.y = _tractor_base[i].y + s
		tr.rotation.z = sin(_t * 23.0 + i * 2.0) * 0.003

func _bozenka_step(px: float) -> void:
	if not is_instance_valid(_bozenka):
		return
	var near := absf(px - _bozenka.position.x) < 12.0
	# She breathes, shifts her weight and, when the hero is near, turns to him and wags a finger.
	_bozenka.rotation.z = _boz_base.z + sin(_t * 1.3) * 0.012
	_bozenka.scale.y = 0.98 * (1.0 + sin(_t * 1.9) * 0.006)
	var want := _boz_base.y
	if near:
		want = lerp_angle(_boz_base.y, atan2(player.global_position.x - _bozenka.global_position.x, 3.5) * 0.6, 0.65)
	_bozenka.rotation.y = lerp_angle(_bozenka.rotation.y, want, 0.06)
	var arm := _bozenka.find_child("ArmB", true, false) as Node3D
	if arm:
		var gesture := (maxf(0.0, sin(_t * 2.3)) if near else 0.0)
		arm.rotation.z = lerpf(arm.rotation.z, -0.9 * gesture - 0.15, 0.12)
		arm.rotation.x = sin(_t * 9.0) * 0.25 * gesture

func _ship_step() -> void:
	if _ship == null:
		return
	_ship.position = _ship_base + Vector3(sin(_t * 0.07) * 6.0, sin(_t * 0.4) * 0.6, 0)
	_ship.rotation.y = _t * 0.05
	for i in _ship_lights.size():
		var s := 0.55 + 0.75 * maxf(0.0, sin(_t * 2.6 - i * 0.63))   # a chase round the rim
		_ship_lights[i].scale = Vector3.ONE * s
	for i in _ship_rings.size():
		_ship_rings[i].rotation.y = _t * (0.5 + i * 0.35) * (-1.0 if i % 2 else 1.0)

func _crows_step(delta: float, px: float) -> void:
	for c in _crows:
		var node: Node3D = c.node
		var perch: Vector3 = c.perch
		var wings: Array = c.wings
		match c.state:
			0: # perched: look around, peck, fold wings
				c.peck -= delta
				node.rotation.y = (0.0 if c.dir > 0 else PI) + sin(_t * 0.6 + c.t) * 0.12
				node.rotation.z = maxf(0.0, sin(_t * 3.0 + c.t)) * 0.35 if fmod(_t + c.t, 6.0) < 1.0 else 0.0
				for w in wings:
					(w as Node3D).rotation.x = 0.0
				if absf(px - perch.x) < 13.0 or Game.state != Game.State.PLAY:
					c.state = 1
					c.t = 0.0
			1: # fly off with a flap, up and away
				c.t += delta
				var side: float = c.dir
				node.position = perch + Vector3(side * c.t * 7.0, c.t * 5.0 - 1.2 * c.t * c.t * 0.3 + sin(c.t * 4.0) * 0.12, -c.t * 5.0)
				node.rotation.y = 0.0 if side > 0 else PI
				node.rotation.z = 0.25
				var flap := sin(c.t * 38.0) * 0.9
				(wings[0] as Node3D).rotation.x = flap
				(wings[1] as Node3D).rotation.x = -flap
				if c.t > 3.4:
					c.state = 2
					c.t = 0.0
					node.visible = false
			2: # away; come back after a while once the hero has passed
				c.t += delta
				if c.t > 25.0 and absf(px - perch.x) > 40.0:
					node.visible = true
					node.position = perch
					node.rotation = Vector3.ZERO
					c.state = 0

func _mist_step(delta: float, px: float) -> void:
	for m in _mist:
		m.position.x += delta * (0.25 + wind * 0.9)
		if m.position.x > px + 70.0:
			m.position.x = px - 70.0
		elif m.position.x < px - 80.0:
			m.position.x = px + 60.0
