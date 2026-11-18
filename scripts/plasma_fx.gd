class_name PlasmaFx
extends RefCounted
# Look of the alien plasma fire, built to be cheap (Steam Deck): everything a bolt or a splash needs is shared and made once.
#  - bolt: one billboard quad with shaders/plasma_bolt.gdshader (core, halo, flame tail, embers; no particles), shared mesh + material,
#    colour and direction go in per-instance shader parameters. Bolts are recycled through a pool (Projectile.make / Projectile._release).
#  - impact: a pool of a few splash nodes (flash + ring shader + a handful of spark particles) that are restarted, never created per hit.

const BOLT_SHADER := "res://shaders/plasma_bolt.gdshader"
const IMPACT_SHADER := "res://shaders/plasma_impact.gdshader"
const IMPACT_POOL := 8          # splashes alive at once (a firefight cannot flood the screen with them)
const SPARKS := 7               # spark particles of a splash
const SPLASH_LIFE := 0.4

static var _bolt_mesh: QuadMesh
static var _bolt_mat: ShaderMaterial
static var _impact_mesh: QuadMesh
static var _impact_mat: ShaderMaterial
static var _spark_mesh: QuadMesh
static var _spark_mat: StandardMaterial3D
static var _spark_tex: GradientTexture2D
static var _pool: Array[Node3D] = []
static var _pool_root: Node
static var _next := 0

# --- bolts

static func bolt_mesh() -> QuadMesh:
	if _bolt_mesh == null:
		_bolt_mesh = QuadMesh.new()
		_bolt_mesh.size = Vector2.ONE
		_bolt_mat = ShaderMaterial.new()
		_bolt_mat.shader = load(BOLT_SHADER)
		_bolt_mesh.material = _bolt_mat
	return _bolt_mesh

# A bolt's visual: a shared quad whose colour and direction are set per instance.
static func make_bolt_visual() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = bolt_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 1.5      # the vertex shader moves the corners, the box of the unit quad is smaller than the drawn bolt
	return mi

static func style_bolt(mi: MeshInstance3D, color: Color, dir: Vector3, seed: float) -> void:
	mi.set_instance_shader_parameter("tint", color)
	mi.set_instance_shader_parameter("dir", dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT)
	mi.set_instance_shader_parameter("seed", seed)
	mi.set_instance_shader_parameter("fade", 1.0)

# --- impacts

static func _ensure_pool() -> void:
	var root := Fx._root()
	if root == null:
		return
	if _pool_root == root and _pool.size() == IMPACT_POOL and is_instance_valid(_pool[0]):
		return
	_pool_root = root
	_pool.clear()
	_next = 0
	if _impact_mesh == null:
		_impact_mesh = QuadMesh.new()
		_impact_mesh.size = Vector2.ONE
		_impact_mat = ShaderMaterial.new()
		_impact_mat.shader = load(IMPACT_SHADER)
		_impact_mesh.material = _impact_mat
		_spark_mesh = QuadMesh.new()
		_spark_mesh.size = Vector2(0.11, 0.11)
		_spark_mat = StandardMaterial3D.new()
		_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_spark_mat.vertex_color_use_as_albedo = true
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_spark_tex = GradientTexture2D.new()      # a soft round dot, so a spark is not a hard square
		_spark_tex.gradient = g
		_spark_tex.fill = GradientTexture2D.FILL_RADIAL
		_spark_tex.fill_from = Vector2(0.5, 0.5)
		_spark_tex.fill_to = Vector2(0.5, 0.0)
		_spark_tex.width = 32
		_spark_tex.height = 32
		_spark_mat.albedo_texture = _spark_tex
		_spark_mat.disable_fog = true
		_spark_mesh.material = _spark_mat
	for i in IMPACT_POOL:
		_pool.append(_make_splash(root))

static func _make_splash(root: Node) -> Node3D:
	var n := PlasmaSplash.new()
	n.visible = false
	var quad := MeshInstance3D.new()
	quad.mesh = _impact_mesh
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.add_child(quad)
	n.quad = quad
	var sp := CPUParticles3D.new()
	sp.emitting = false
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.amount = SPARKS
	sp.lifetime = SPLASH_LIFE * 1.4
	sp.direction = Vector3.UP
	sp.spread = 80.0
	sp.initial_velocity_min = 1.2
	sp.initial_velocity_max = 4.0
	sp.gravity = Vector3(0, -7.0, 0)
	sp.damping_min = 1.5
	sp.damping_max = 3.0
	sp.mesh = _spark_mesh
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	sp.scale_amount_curve = curve
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(sp)
	n.sparks = sp
	root.add_child(n)
	return n

# Splash of a bolt at `pos`; `normal` is the direction the surface faces (sparks fly off along it), `size` scales it.
static func impact(pos: Vector3, normal: Vector3, color: Color, size := 1.0) -> void:
	if "--no-fx-plasma-impact" in OS.get_cmdline_user_args():
		return
	_ensure_pool()
	if _pool.is_empty():
		return
	var n := _pool[_next] as PlasmaSplash
	_next = (_next + 1) % _pool.size()
	n.play(pos, normal, color, size)

class PlasmaSplash extends Node3D:
	var quad: MeshInstance3D
	var sparks: CPUParticles3D
	var _age := 1.0
	var _life := PlasmaFx.SPLASH_LIFE

	func _ready() -> void:
		set_process(false)

	func play(pos: Vector3, normal: Vector3, color: Color, size: float) -> void:
		global_position = pos
		_life = PlasmaFx.SPLASH_LIFE * clampf(size, 0.6, 1.5)
		_age = 0.0
		visible = true
		quad.scale = Vector3.ONE * (0.95 * size)
		quad.set_instance_shader_parameter("tint", color)
		quad.set_instance_shader_parameter("seed", randf())
		quad.set_instance_shader_parameter("age", 0.0)
		var up := normal.normalized() if normal.length() > 0.001 else Vector3.UP
		sparks.direction = up
		sparks.color = Color(color.r, color.g, color.b, 1.0).lerp(Color.WHITE, 0.5)
		sparks.initial_velocity_max = 4.0 * size
		sparks.restart()
		sparks.emitting = true
		set_process(true)

	func _process(delta: float) -> void:
		_age += delta / _life
		if _age >= 1.0:
			visible = false
			set_process(false)
			return
		quad.set_instance_shader_parameter("age", _age)
