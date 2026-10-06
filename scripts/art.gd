class_name Art
extends RefCounted
# Loads Blender-made .glb models and restyles them with the toon + outline shaders.

static var _toon: Shader = load("res://shaders/toon.gdshader")
static var _outline_mat: ShaderMaterial = null
static var _cache := {}

static func outline_material() -> ShaderMaterial:
	if _outline_mat == null:
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = load("res://shaders/outline.gdshader")
	return _outline_mat

static func toon(color: Color, emission := Color.BLACK, energy := 0.0, outline := true) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [color.to_html(), emission.to_html(), energy, outline]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _toon
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("emission_color", Vector3(emission.r, emission.g, emission.b))
	m.set_shader_parameter("emission_energy", energy)
	if outline:
		m.next_pass = outline_material()
	_cache[key] = m
	return m

# Returns an instance of assets/models/<name>.glb restyled as toon, or null if missing.
static func model(model_name: String, outline := true) -> Node3D:
	var path := "res://assets/models/%s.glb" % model_name
	if not ResourceLoader.exists(path):
		push_warning("missing model " + path)
		return null
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	# The importer wraps the scene's single root object in an extra node; unwrap it
	# so callers can address LegL, GunPivot, ... directly.
	if inst.get_child_count() == 1 and inst.get_child(0) is Node3D:
		var inner := inst.get_child(0) as Node3D
		inst.remove_child(inner)
		inst.free()
		inst = inner
	_restyle(inst, outline)
	return inst

static func _restyle(n: Node, outline: bool) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			if src is StandardMaterial3D:
				var sm := src as StandardMaterial3D
				var em := sm.emission if sm.emission_enabled else Color.BLACK
				var energy := sm.emission_energy_multiplier if sm.emission_enabled else 0.0
				mi.set_surface_override_material(s, toon(sm.albedo_color, em, energy, outline and energy < 0.5))
	for c in n.get_children():
		_restyle(c, outline)

static func set_flash(root: Node, amount: float) -> void:
	# Tints every toon surface under root white; used for hit feedback.
	for c in root.get_children():
		set_flash(c, amount)
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m is ShaderMaterial:
				var dup: ShaderMaterial = mi.get_meta("flash_mat_%d" % s) if mi.has_meta("flash_mat_%d" % s) else null
				if dup == null:
					dup = (m as ShaderMaterial).duplicate()
					mi.set_meta("flash_mat_%d" % s, dup)
					mi.set_surface_override_material(s, dup)
				dup.set_shader_parameter("flash", amount)
