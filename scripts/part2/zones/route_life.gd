class_name RouteLife
extends Node3D
# Small things that keep the route behind the Committee breathing: washing that flaps on the estate's drying
# frames (the part-1 cloth shader, shaders/ambient_cloth.gdshader), smoke from the factory chimneys on the
# industry skyline and steam that hisses out of the pipe racks in bursts. Purely decorative: no collision, no
# shadows, and the particles only run while the hero is within RANGE metres.

const RANGE := 70.0
const PUFF_TEX_SIZE := 64

static var _puff_tex: Texture2D
static var _cloth_mat: ShaderMaterial

var _plumes: Array = []      # [{node: CPUParticles3D, x: float, burst: float (0 = steady), ph: float}]
var _t := 0.0

static func ensure(parent: Node3D) -> RouteLife:
	var life := parent.get_node_or_null("RouteLife") as RouteLife
	if life == null:
		life = RouteLife.new()
		life.name = "RouteLife"
		parent.add_child(life)
	return life

# Washing pegged on a line: items are [Vector3 centre of the top edge, Vector2 size, int variant 0..10].
static func washing(parent: Node3D, items: Array, title := "Pradlo") -> MultiMeshInstance3D:
	if _cloth_mat == null:
		_cloth_mat = ShaderMaterial.new()
		_cloth_mat.shader = load("res://shaders/ambient_cloth.gdshader")
	var quad := QuadMesh.new()
	quad.subdivide_width = 6
	quad.subdivide_depth = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = items.size()
	for i in items.size():
		var top: Vector3 = items[i][0]
		var size: Vector2 = items[i][1]
		var xf := Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1.0)), top - Vector3(0, size.y * 0.5, 0))
		mm.set_instance_transform(i, xf)
		# kind 1 = pegged on its top edge; variant + phase; speed; amplitude (the breeze is stronger up on the frames)
		mm.set_instance_custom_data(i, Color(1.0, float(items[i][2]) + fmod(top.x * 0.137, 1.0), 1.6 + fmod(top.x * 0.31, 0.9), 0.13 + fmod(top.x * 0.07, 0.06)))
	var mi := MultiMeshInstance3D.new()
	mi.name = title
	mi.multimesh = mm
	mi.material_override = _cloth_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _puff() -> Texture2D:
	if _puff_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = PUFF_TEX_SIZE
		t.height = PUFF_TEX_SIZE
		_puff_tex = t
	return _puff_tex

# A column of soft puffs. kind "smoke": a steady factory plume bending away with the breeze;
# kind "steam": short white bursts every few seconds (a valve letting off pressure); kind "chimney": a thin pale wood-smoke column (part 3 huts).
func plume(pos: Vector3, kind := "smoke", size := 1.0) -> CPUParticles3D:
	var steam := kind == "steam"
	var chimney := kind == "chimney"
	var p := CPUParticles3D.new()
	p.name = "Para" if steam else "Kour"
	p.position = pos
	p.amount = 18 if steam else 34
	p.lifetime = 1.6 if steam else 9.0
	p.preprocess = 0.0 if steam else 9.0
	p.local_coords = false
	p.direction = Vector3(0.15, 1, 0) if steam else Vector3(0.35, 1, 0)
	p.spread = 14.0 if steam else 6.0
	p.initial_velocity_min = 1.6 * size if steam else 0.7
	p.initial_velocity_max = 2.4 * size if steam else 1.0
	p.gravity = Vector3(0.9, -0.4, 0) if steam else Vector3(0.55, -0.16, 0)    # cool evening air: the plume bends over and trails right with the shared breeze
	p.damping_min = 0.8 if steam else 0.22
	p.damping_max = 1.2 if steam else 0.3
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -25
	p.angular_velocity_max = 25
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (0.55 if steam else 1.6) * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _puff()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	p.mesh = quad
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.35))
	curve.add_point(Vector2(0.4, 1.0))
	curve.add_point(Vector2(1, 2.6 if not steam else 1.8))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	if steam:
		ramp.colors = PackedColorArray([Color(0.95, 0.96, 0.97, 0.0), Color(0.95, 0.96, 0.97, 0.55), Color(0.9, 0.92, 0.94, 0.0)])
	elif chimney:
		ramp.colors = PackedColorArray([Color(0.62, 0.6, 0.6, 0.0), Color(0.7, 0.68, 0.68, 0.3), Color(0.86, 0.84, 0.84, 0.0)])
	else:
		ramp.colors = PackedColorArray([Color(0.2, 0.19, 0.2, 0.0), Color(0.24, 0.23, 0.24, 0.95), Color(0.5, 0.47, 0.5, 0.0)])
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	_plumes.append({"node": p, "x": pos.x, "burst": 1.0 if steam else 0.0, "ph": fmod(pos.x * 0.73, 6.0)})
	return p

func _process(delta: float) -> void:
	_t += delta
	var px := INF
	if is_instance_valid(Game.player):
		px = Part2.route_x(Game.player.global_position.x) if Game.part2 else Game.player.global_position.x
	for pl in _plumes:
		var p: CPUParticles3D = pl.node
		var near := absf(float(pl.x) - px) < RANGE
		if float(pl.burst) > 0.0:
			# about 1.2 s of hiss every ~6 s, each valve on its own beat
			p.emitting = near and fmod(_t + float(pl.ph), 6.3) < 1.2
		elif p.emitting != near:
			p.emitting = near
