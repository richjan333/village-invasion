class_name HouseBackdrop
extends Node3D
# The world round Kája's cutaway house in the opening (C1, Rich: "celý začátek v domě si vem na paškál"). The house used to float in a
# black void; now it stands in its garden at dawn: a sky going from night blue to a pink horizon with the last stars, the dark outlines of
# the neighbours' houses, trees and a chimney stack, a strip of lawn and the fence, and a saucer drifting high over the village.
# flyover() sends a saucer low over the roof: its searchlight sweeps through the house, the house shakes and the lamps flicker.
# Everything is unshaded (the void switches the sun off), built in code, gone with the void.

const HOUSE_X := -8.7
const SKY_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 top = vec3(0.42, 0.6, 0.84);
uniform vec3 mid = vec3(0.74, 0.8, 0.88);
uniform vec3 low = vec3(1.0, 0.86, 0.66);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float v = 1.0 - UV.y;      // 0 at the bottom of the quad, 1 at the top
	vec3 c = mix(low, mid, smoothstep(0.33, 0.47, v));      // the visible part of the quad is v ~0.34..0.75: the pink band sits on the horizon
	c = mix(c, top, smoothstep(0.47, 0.8, v));
	vec2 cell = floor(UV * vec2(220.0, 130.0));
	float s = step(0.9965, hash(cell)) * smoothstep(0.45, 0.85, v);
	float tw = 0.6 + 0.4 * sin(TIME * (1.0 + hash(cell + 3.1) * 3.0) + hash(cell) * 40.0);
	c += vec3(0.9, 0.92, 1.0) * s * tw * 0.0;      // (stars off: it is a May morning, 6:47 - like the window view and the street)
	ALBEDO = c;
}
"""

const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float strength = 0.0;
void fragment() {
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);      // bright in the middle, gone at the silhouette
	float along = 1.0 - UV.y * 0.75;                                       // strongest at the saucer
	ALBEDO = vec3(0.45, 1.0, 0.9) * 0.35 * edge * along * strength;
}
"""

var _saucer: Node3D
var _beam: SpotLight3D
var _t := 0.0
var level: Level

static func build(lvl: Level) -> HouseBackdrop:
	var b := HouseBackdrop.new()
	b.name = "HouseBackdrop"
	b.level = lvl
	lvl.add_child(b)
	return b

func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m

func _box(pos: Vector3, size: Vector3, c: Color, rot_z := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _flat(c)
	mi.position = pos
	mi.rotation.z = rot_z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _blob(pos: Vector3, r: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = _flat(c)
	mi.position = pos
	mi.scale = r
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _layer2(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 2
	for c in n.get_children():
		_layer2(c)

func _ready() -> void:
	# the sky: one big quad far behind
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(170.0, 90.0)
	sky.mesh = q
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY_SHADER
	sm.shader = sh
	sky.material_override = sm
	sky.position = Vector3(HOUSE_X, 14.0, -60.0)      # low enough that the pink dawn band shows over the horizon
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	# the lawn and the field behind, the garden fence in front
	_box(Vector3(HOUSE_X, -0.3, -27.0), Vector3(200.0, 0.5, 60.0), Color(0.42, 0.55, 0.34))
	_box(Vector3(HOUSE_X, -0.3, 4.5), Vector3(160.0, 0.5, 9.0), Color(0.34, 0.47, 0.28))
	for i in 34:
		var fx := HOUSE_X - 34.0 + i * 2.0
		if fx > -18.0 and fx < 1.0:
			continue      # no fence across the cutaway
		_box(Vector3(fx, 0.5, 1.6), Vector3(0.08, 1.0, 0.08), Color(0.55, 0.5, 0.46))
	for y in [0.35, 0.8]:
		_box(Vector3(HOUSE_X - 26.0, y, 1.6), Vector3(16.0, 0.06, 0.05), Color(0.55, 0.5, 0.46))
		_box(Vector3(HOUSE_X + 23.0, y, 1.6), Vector3(26.0, 0.06, 0.05), Color(0.55, 0.5, 0.46))
	# the neighbours' houses and gardens: the game's own models, lit by a morning sun of their own (layer 2: the cutaway's
	# interior keeps its lamp light), the farther ones paler in the haze
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, -40.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.1
	sun.light_cull_mask = 2
	sun.shadow_enabled = false
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, 140.0, 0.0)
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.light_energy = 0.45
	fill.light_cull_mask = 2
	add_child(fill)
	var rng := RandomNumberGenerator.new()
	rng.seed = 711
	var family := ["house_a", "house_b", "house_c", "house_d", "house_e", "house_f", "house_g", "house_h"]
	var spots := [[-34.0, -14.0], [-50.0, -20.0], [-66.0, -16.0], [16.0, -14.0], [31.0, -20.0], [47.0, -16.0], [-22.0, -30.0], [2.0, -32.0], [-40.0, -38.0], [24.0, -40.0]]
	for i in spots.size():
		var m := Art.model(family[(i * 3 + 1) % family.size()], true)
		if m == null:
			continue
		m.position = Vector3(spots[i][0], 0.0, spots[i][1])
		m.rotation_degrees.y = rng.randf_range(-8.0, 8.0)
		add_child(m)
		_layer2(m)
	var tree_spots := [[-23.0, -8.0], [-27.0, -18.0], [4.0, -8.0], [8.0, -18.0], [-41.0, -9.0], [23.0, -9.0], [-14.0, -22.0], [-3.0, -24.0], [38.0, -26.0], [-57.0, -26.0], [-31.0, -26.0], [14.0, -27.0]]
	for i in tree_spots.size():
		var tx: float = tree_spots[i][0] + rng.randf_range(-1.5, 1.5)
		var tz: float = tree_spots[i][1]
		var t := Art.model(["oak", "oak2", "fruit_tree", "pine", "oak3"][i % 5], false)
		if t == null:
			continue
		t.position = Vector3(tx, 0.0, tz)
		t.scale = Vector3.ONE * rng.randf_range(0.9, 1.4)
		add_child(t)
		_layer2(t)
	# the prefab blocks and the cooling tower on the horizon
	for i in 6:
		var bx := -70.0 + i * 24.0
		_box(Vector3(bx, 7.0, -54.0), Vector3(14.0, 14.0 + (i % 3) * 3.0, 3.0), Color(0.72, 0.76, 0.84))      # the prefab estate, pale in the morning haze
	_saucer = _make_saucer()
	_saucer.position = Vector3(HOUSE_X - 60.0, 30.0, -40.0)
	add_child(_saucer)

func _make_saucer() -> Node3D:
	var s := Node3D.new()
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.0
	sm.height = 1.6
	sm.radial_segments = 20
	sm.rings = 8
	body.mesh = sm
	body.material_override = _flat(Color(0.5, 0.52, 0.58))
	s.add_child(body)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 1.0
	dm.height = 1.2
	dome.mesh = dm
	dome.material_override = _flat(Color(0.45, 0.95, 0.9))
	dome.position.y = 0.6
	s.add_child(dome)
	for i in 8:      # the rim lights
		var a := TAU * i / 8.0
		var l := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.18
		lm.height = 0.36
		l.mesh = lm
		l.material_override = _flat(Color(1.0, 0.85, 0.4) if i % 2 else Color(0.5, 1.0, 0.95))
		l.position = Vector3(cos(a) * 2.9, -0.05, sin(a) * 2.9)
		s.add_child(l)
	return s

func _process(delta: float) -> void:
	_t += delta
	if _saucer and not _flying:
		# high over the village, slowly to the right and back, bobbing
		_saucer.position = Vector3(HOUSE_X + sin(_t * 0.05) * 55.0, 22.0 + sin(_t * 0.7) * 0.8, -50.0)
		_saucer.rotation.y = _t * 0.6

var _flying := false

# The saucer comes down low over the roof from the left: its searchlight sweeps through the house, the house shakes, the lamps flicker.
func flyover() -> void:
	if _saucer == null:
		return
	_flying = true
	_beam = SpotLight3D.new()
	_beam.light_color = Color(0.6, 1.0, 0.95)
	_beam.light_energy = 0.0
	_beam.spot_range = 30.0
	_beam.spot_angle = 18.0
	_beam.shadow_enabled = true
	add_child(_beam)
	var cone := MeshInstance3D.new()      # the visible shaft of the searchlight
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 3.2
	cm.height = 16.0
	cone.mesh = cm
	var bm := ShaderMaterial.new()      # soft: fades to the edges of the cone and towards its far end
	var bs := Shader.new()
	bs.code = BEAM_SHADER
	bm.shader = bs
	cone.material_override = bm
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)
	Sfx.play("hiss", -6.0, 0.55)
	Sfx.play("siren", -14.0, 0.7)
	var from := Vector3(HOUSE_X - 40.0, 16.5, -12.0)      # just over the roof ridge (~14 m)
	var to := Vector3(HOUSE_X + 40.0, 16.5, -12.0)
	_saucer.position = from
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_saucer, "position", to, 6.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_beam, "light_energy", 9.0, 1.0)
	tw.tween_method(func(a: float): bm.set_shader_parameter("strength", a), 0.0, 1.0, 1.0)
	tw.tween_method(func(u: float):
		_beam.global_position = _saucer.global_position + Vector3(0, -1.0, 0)
		var aim := Vector3(_saucer.global_position.x + 2.0, 2.0, 0.5)
		_beam.look_at(aim, Vector3.UP)      # down and forward, through the back windows into the rooms
		var d := aim - _beam.global_position
		cone.global_position = _beam.global_position + d * 0.5
		cone.global_basis = Basis(Quaternion(Vector3.UP, -d.normalized())).scaled(Vector3(1.0, d.length() / 16.0, 1.0))
		if absf(_saucer.global_position.x - HOUSE_X) < 12.0:
			Game.add_shake(0.05)
		_flicker(u), 0.0, 1.0, 6.0)
	await tw.finished
	var out := create_tween().set_parallel(true)
	out.tween_property(_beam, "light_energy", 0.0, 0.6)
	out.tween_method(func(a: float): bm.set_shader_parameter("strength", a), 1.0, 0.0, 0.6)
	await out.finished
	_beam.queue_free()
	cone.queue_free()
	_set_lamps(1.0)
	_flying = false

var _lamps: Array = []
var _lamp_base: Array = []

func _flicker(u: float) -> void:
	if _lamps.is_empty() and level and level.interior:
		for n in level.interior.find_children("*", "OmniLight3D", true, false):
			_lamps.append(n)
			_lamp_base.append((n as OmniLight3D).light_energy)
	var near := 1.0 - clampf(absf(_saucer.global_position.x - HOUSE_X) / 18.0, 0.0, 1.0)
	_set_lamps(1.0 - near * (0.5 + 0.5 * sin(u * 220.0)) * 0.85)

func _set_lamps(k: float) -> void:
	for i in _lamps.size():
		if is_instance_valid(_lamps[i]):
			(_lamps[i] as OmniLight3D).light_energy = float(_lamp_base[i]) * k
