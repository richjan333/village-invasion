extends Node3D
# A handful of moths fluttering round a night lamp (C1, Rich: "přidej hezké efekty"): small pale wings on a wobbly orbit under the lamp head,
# now and then darting in to the glass. Not glowing (the forest's glowing fireflies were turned down in the 2026-11-09 playtest), no shadows,
# one MultiMesh per lamp. Only runs while the hero is within 40 m.

const COUNT := 7

var _mm: MultiMeshInstance3D
var _seed := []
var _t := 0.0

func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.82, 0.7)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = COUNT
	_mm = MultiMeshInstance3D.new()
	_mm.multimesh = mm
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mm)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 13.0)
	for i in COUNT:
		_seed.append([rng.randf_range(0.0, TAU), rng.randf_range(0.25, 0.7), rng.randf_range(1.6, 3.2), rng.randf_range(-0.5, 0.3)])

func _process(delta: float) -> void:
	var hero := Game.player as Node3D
	var near := hero != null and absf(hero.global_position.x - global_position.x) < 40.0
	_mm.visible = near
	if not near:
		return
	_t += delta
	for i in COUNT:
		var s: Array = _seed[i]
		var a: float = s[0] + _t * s[2]
		var r: float = s[1] * (0.6 + 0.4 * sin(_t * 1.7 + i))      # now and then in close to the glass
		var p := Vector3(cos(a) * r, s[3] + 0.25 * sin(_t * 3.1 + i * 1.3), sin(a) * r)
		var flap := 0.35 + 0.65 * absf(sin(_t * 26.0 + i))            # wing beat: the quad narrows and widens
		_mm.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(flap, 1.0, 1.0)), p))
