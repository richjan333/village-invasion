class_name HeroHighlight
extends Node
# Makes Kája easy to find among dozens of neighbours: a bolder outline and a stronger warm rim than anyone else.
# Runs once on the hero model (before the first hurt flash, which then duplicates these materials in turn).
# A ground blob shadow was tried and dropped: the low side camera sees a flat decal edge-on, and the sun shadow is already there.

const OUTLINE_SCALE := 2.0      # the hero's outline vs. everyone else's
const OUTLINE_MIN := 0.014      # thin fabric outlines (0.007) still get a readable line
const RIM := 0.6                # characters use 0.32 (Art.toon)

static func apply(model: Node) -> void:
	for c in model.get_children():
		apply(c)
	if not model is MeshInstance3D:
		return
	var mi := model as MeshInstance3D
	for s in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s) as ShaderMaterial
		if m == null or m.shader == null:
			continue
		var dup := m.duplicate() as ShaderMaterial      # never touch Art's cached materials: neighbours share them
		if _has_uniform(dup.shader, "rim"):
			dup.set_shader_parameter("rim", RIM)
		var ol := dup.next_pass as ShaderMaterial
		if ol and ol.shader and _has_uniform(ol.shader, "width"):
			ol = ol.duplicate() as ShaderMaterial
			# Headless renderer nemusí vrátit nenastavenou výchozí hodnotu shaderu.
			var width: Variant = ol.get_shader_parameter("width")
			ol.set_shader_parameter("width", maxf((float(width) if width != null else 0.017) * OUTLINE_SCALE, OUTLINE_MIN))
			dup.next_pass = ol
		mi.set_surface_override_material(s, dup)

static func _has_uniform(sh: Shader, name: String) -> bool:
	for u in sh.get_shader_uniform_list():
		if u.name == name:
			return true
	return false
