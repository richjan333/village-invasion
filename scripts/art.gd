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

static var _mono: Shader = load("res://shaders/monoscope.gdshader")
static var _pattern: Shader = load("res://shaders/pattern.gdshader")
static var _soil: Shader = load("res://shaders/soil.gdshader")
static var _shiny: Shader = load("res://shaders/shiny.gdshader")

# TV test card sized to a screen mesh (uses the mesh's own bounds so any CRT model works).
static func monoscope(half: Vector2, centre: Vector2, seed_v := 0.0) -> ShaderMaterial:
	var key := "MONO%s|%s|%s" % [half, centre, seed_v]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _mono
	m.set_shader_parameter("half_size", half)
	m.set_shader_parameter("centre", centre)
	m.set_shader_parameter("seed", seed_v)
	_cache[key] = m
	return m

static func pattern(a: Color, b: Color, mode: int, cell: float, use_xz := false, origin := Vector2.ZERO, extent := Vector2.ONE, seed_v := 0.0) -> ShaderMaterial:
	var key := "PAT%s|%s|%d|%s|%s|%s|%s|%s" % [a.to_html(), b.to_html(), mode, cell, use_xz, origin, extent, seed_v]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _pattern
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("use_xz", use_xz)
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("extent", extent)
	m.set_shader_parameter("seed", seed_v)
	_cache[key] = m
	return m

static func soil(color: Color) -> ShaderMaterial:
	var key := "SOIL" + color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _soil
	m.set_shader_parameter("albedo", color)
	_cache[key] = m
	return m

# Reflective variant of toon(): metal/clearcoat surfaces such as car paint, chrome and pipes.
static func shiny(color: Color, metallic := 0.6, rough := 0.25, emission := Color.BLACK, energy := 0.0, outline := false) -> ShaderMaterial:
	var key := "S%s|%s|%s|%s|%s|%s" % [color.to_html(), metallic, rough, emission.to_html(), energy, outline]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shiny
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("metallic_amt", metallic)
	m.set_shader_parameter("rough_amt", rough)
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
		if String(mi.name).begins_with("screen") or String(mi.name) == "tvscreen":
			var bb := mi.mesh.get_aabb()
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, monoscope(Vector2(bb.size.x, bb.size.y) * 0.5, Vector2(bb.get_center().x, bb.get_center().y), float(abs(hash(String(n.get_path()))) % 100) / 10.0))
			return
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			if src is StandardMaterial3D:
				var sm := src as StandardMaterial3D
				var em := sm.emission if sm.emission_enabled else Color.BLACK
				var energy := sm.emission_energy_multiplier if sm.emission_enabled else 0.0
				if energy < 0.5 and (sm.metallic >= 0.3 or sm.roughness <= 0.35):
					mi.set_surface_override_material(s, shiny(sm.albedo_color, sm.metallic * 0.9, maxf(sm.roughness, 0.1), em, energy, outline))
				else:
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
