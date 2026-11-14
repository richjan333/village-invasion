class_name AuditScene
extends RefCounted
# Dev: `-- --audit=2300,2340` prints tall thin meshes (posts, poles, columns) whose centre lies in that world-x range, so a pole standing in the middle of a forest can be
# traced back to the node that made it. Add `--audit-mats` to also list shiny materials (low roughness / metallic) under the tree.

static func run(tree: SceneTree, spec: String, mats: bool, look := false) -> void:
	await tree.create_timer(6.0).timeout
	var parts := spec.split(",")
	var x0 := float(parts[0])
	var x1 := float(parts[1]) if parts.size() > 1 else x0 + 40.0
	var found := 0
	for mi: MeshInstance3D in tree.current_scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb := mi.global_transform * mi.get_aabb()
		var c := bb.get_center()
		if c.x < x0 or c.x > x1:
			continue
		var w := maxf(bb.size.x, bb.size.z)
		if bb.size.y >= 8.0 and w <= 3.0 and w * 3.0 < bb.size.y:
			found += 1
			print("TALL %s %s pos=(%.1f,%.1f,%.1f) size=(%.2f,%.2f,%.2f) parent=%s mat=%s" % [mi.name, mi.mesh.get_class(), c.x, c.y, c.z, bb.size.x, bb.size.y, bb.size.z, mi.get_parent().name, _mat_name(mi)])
	print("AUDIT tall meshes in %.0f..%.0f: %d" % [x0, x1, found])
	if look:
		_look(tree, x0, x1)
	if mats:
		var seen := {}
		for mi: MeshInstance3D in tree.current_scene.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(s)
				if m == null:
					m = mi.material_override
				if m == null:
					m = mi.mesh.surface_get_material(s)
				if m == null or seen.has(m):
					continue
				seen[m] = true
				var shiny := ""
				if m is StandardMaterial3D:
					var sm := m as StandardMaterial3D
					if sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and sm.emission_enabled == false and (sm.metallic > 0.35 or sm.roughness < 0.4):
						shiny = "metal=%.2f rough=%.2f" % [sm.metallic, sm.roughness]
				elif m is ShaderMaterial:
					var sh := m as ShaderMaterial
					if sh.shader != null and sh.shader.resource_path.contains("tripo"):
						var mr := float(sh.get_shader_parameter("min_roughness")) if sh.get_shader_parameter("min_roughness") != null else 0.35
						var met := float(sh.get_shader_parameter("metallic_value")) if sh.get_shader_parameter("metallic_value") != null else 0.0
						if mr < 0.7 or met > 0.1:
							shiny = "tripo min_rough=%.2f metal=%.2f" % [mr, met]
				if shiny != "":
					print("SHINY %s on %s (%s)" % [shiny, mi.get_path(), m.resource_name])
	tree.quit()

# `--audit-look`: how much of the visible surface in x0..x1 has structure (tile texture, own albedo texture, Tripo) and how much is flat colour.
# Triangles per surface are the weight; the classes: tiled / textured (StandardMaterial with a map, or a shader with use_texture) / flat shader colour / other.
static func _look(tree: SceneTree, x0: float, x1: float) -> void:
	var tri := {"tiled": 0, "textured": 0, "flat": 0, "tripo": 0, "other": 0}
	var flat_cols := {}
	var flat_who := {}      # colour -> {node name: triangles}: which nodes carry the flat colour
	for mi: MeshInstance3D in tree.current_scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var c := (mi.global_transform * mi.get_aabb()).get_center()
		if c.x < x0 or c.x > x1:
			continue
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(s)
			if m == null:
				m = mi.material_override
			if m == null:
				m = mi.mesh.surface_get_material(s)
			var n: int = (mi.mesh as ArrayMesh).surface_get_array_len(s) / 3 if mi.mesh is ArrayMesh else 12
			var cls := "other"
			if m is ShaderMaterial:
				var sh := m as ShaderMaterial
				var path := sh.shader.resource_path if sh.shader != null else ""
				if path.contains("tripo"):
					cls = "tripo"
				elif sh.get_shader_parameter("tile_amount") != null and float(sh.get_shader_parameter("tile_amount")) > 0.0:
					cls = "tiled"
				elif sh.get_shader_parameter("use_texture") == true:
					cls = "textured"
				elif path.contains("surface"):
					cls = "flat"
					var bc: Variant = sh.get_shader_parameter("base_color")
					if bc is Color:
						var k := "#" + (bc as Color).to_html(false)
						flat_cols[k] = int(flat_cols.get(k, 0)) + n
						var who: Dictionary = flat_who.get(k, {})
						var nn := "%s/%s" % [mi.get_parent().name if mi.get_parent() else "", mi.name]
						who[nn] = int(who.get(nn, 0)) + n
						flat_who[k] = who
			elif m is StandardMaterial3D:
				cls = "textured" if (m as StandardMaterial3D).albedo_texture != null else "flat"
			tri[cls] += n
	var total := 0
	for k in tri:
		total += int(tri[k])
	var parts := []
	for k in tri:
		parts.append("%s %d (%.0f%%)" % [k, tri[k], 100.0 * float(tri[k]) / maxf(total, 1.0)])
	print("AUDIT-LOOK %.0f..%.0f triangles: %s" % [x0, x1, ", ".join(parts)])
	var keys := flat_cols.keys()
	keys.sort_custom(func(a, b): return flat_cols[a] > flat_cols[b])
	for i in mini(8, keys.size()):
		var names: Array = (flat_who[keys[i]] as Dictionary).keys()
		names.sort_custom(func(a, b): return flat_who[keys[i]][a] > flat_who[keys[i]][b])
		print("AUDIT-LOOK flat colour %s: %d triangles, mostly %s" % [keys[i], flat_cols[keys[i]], ", ".join(names.slice(0, 3))])

static func _mat_name(mi: MeshInstance3D) -> String:
	var m: Material = mi.material_override
	if m == null and mi.mesh and mi.mesh.get_surface_count() > 0:
		m = mi.mesh.surface_get_material(0)
	if m is StandardMaterial3D:
		return "col=%s" % (m as StandardMaterial3D).albedo_color.to_html(false)
	return str(m)

# Dev: `-- --audit-ray=2320,1655,500` puts the hero at route x 2320, waits, then lists every visual node whose box the camera ray through that pixel (of a 1920 px wide
# screenshot) crosses, tallest first: finds what a mystery column in a screenshot really is.
static func ray(tree: SceneTree, spec: String) -> void:
	var p := spec.split(",")
	await tree.create_timer(6.0).timeout
	var scene := tree.current_scene
	var player = scene.get("player")
	var cam: Camera3D = scene.get("cam")
	if player == null or cam == null:
		print("AUDIT-RAY: no player/cam")
		tree.quit()
		return
	player.global_position = Vector3(Part2.world_x(float(p[0])) if Game.part2 else float(p[0]), 0.05, 0.0)
	cam.snap()
	await tree.create_timer(3.0).timeout
	var vp := scene.get_viewport()
	var size := vp.get_visible_rect().size
	var px := Vector2(float(p[1]) / 1920.0 * size.x, float(p[2]) / 1011.0 * size.y)
	var cam3: Camera3D = vp.get_camera_3d()
	var from := cam3.project_ray_origin(px)
	var dir := cam3.project_ray_normal(px)
	var hits := []
	for vi: VisualInstance3D in scene.find_children("*", "VisualInstance3D", true, false):
		if not vi.is_visible_in_tree():
			continue
		var bb := vi.global_transform * vi.get_aabb()
		var inv := Vector3(1.0 / (dir.x if dir.x != 0.0 else 1e-9), 1.0 / (dir.y if dir.y != 0.0 else 1e-9), 1.0 / (dir.z if dir.z != 0.0 else 1e-9))
		var t1 := (bb.position - from) * inv
		var t2 := (bb.position + bb.size - from) * inv
		var tmin := maxf(maxf(minf(t1.x, t2.x), minf(t1.y, t2.y)), minf(t1.z, t2.z))
		var tmax := minf(minf(maxf(t1.x, t2.x), maxf(t1.y, t2.y)), maxf(t1.z, t2.z))
		if tmax >= maxf(tmin, 0.0) and bb.size.y < 200.0:
			hits.append([bb.size.y, "%s [%s] path=%s size=(%.1f,%.1f,%.1f) at=(%.1f,%.1f,%.1f)" % [vi.name, vi.get_class(), vi.get_path(), bb.size.x, bb.size.y, bb.size.z, bb.get_center().x, bb.get_center().y, bb.get_center().z]])
	hits.sort_custom(func(a, b): return a[0] > b[0])
	for h in hits.slice(0, 25):
		print("RAYHIT ", h[1])
	print("AUDIT-RAY done: ", hits.size(), " boxes")
	tree.quit()

# Dev: `-- --audit-texts[=min_height_m]` lists every Label3D under the scene with its text, world position, letter height (font_size * pixel_size * scale, in metres),
# whether it is a billboard / drawn over everything, and how much material sits behind it. Texts lower than the limit (default 0.30 m) are marked SMALL.
static func texts(tree: SceneTree, limit: float) -> void:
	await tree.create_timer(6.0).timeout
	var rows: Array = []
	for l: Label3D in tree.current_scene.find_children("*", "Label3D", true, false):
		var sc := l.global_transform.basis.get_scale()
		var h := float(l.font_size) * l.pixel_size * maxf(sc.y, 0.0001)
		var p := l.global_position
		rows.append([p.x, "%s %s pos=(%.1f,%.1f,%.1f) h=%.2fm %s%s%s vis=%s parent=%s" % ["SMALL" if h < limit else "     ", String(l.text).replace("\n", " / ").left(48), p.x, p.y, p.z, h, "B" if l.billboard != BaseMaterial3D.BILLBOARD_DISABLED else "-", "N" if l.no_depth_test else "-", "S" if l.shaded else "-", l.is_visible_in_tree(), l.get_parent().name]])
	rows.sort_custom(func(a, b): return a[0] < b[0])
	for r in rows:
		print("TEXT ", r[1])
	print("AUDIT-TEXTS %d labels" % rows.size())
