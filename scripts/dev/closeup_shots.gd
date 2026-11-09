class_name CloseupShots
extends RefCounted
# Dev: close-up screenshots of named models in the running game, e.g.
#   godot --path . -- --start=les --closeups=rock_a,stump,log --closeup-out=/tmp/c --closeup-dist=1.8
# Each spec is `model` or `model@x` (the hero is moved to x first: part-2 metres when part 2 runs, world x otherwise). The model is found by the
# meta "art_model" that Art.model puts on every instance (nearest to the hero wins), a free camera frames it from the street side, the HUD is hidden and
# <out>/<model>.png is written. Always prints how many instances of the model stand in the world (0 = not built in this part), plus a census of all Tripo-registered
# models in the scene at the start (`CLOSEUP census`). `--closeup-dist=<f>` = camera distance as a multiple of the model's longest side (default 1.7),
# `--closeup-side=<deg>` rotates the viewpoint around the model (0 = from +z), `--closeup-hud` keeps the HUD. `p:x:y:z:dist[:label]` frames a bare spot (models merged by Art.merge_static lose their meta). A fill light sits on the camera.

static func run(tree: SceneTree, spec: String, out_dir: String, dist_mul: float, side_deg: float, keep_hud: bool) -> void:
	await tree.create_timer(6.0).timeout
	var scene := tree.current_scene
	var player = scene.get("player")
	var cam: Camera3D = scene.get("cam")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_census(scene)
	if not keep_hud:
		for cl: CanvasLayer in scene.find_children("*", "CanvasLayer", true, false):
			cl.visible = false
	var shot_cam := Camera3D.new()
	shot_cam.fov = 45.0
	shot_cam.near = 0.05
	shot_cam.far = 600.0
	if cam != null:
		shot_cam.environment = cam.environment
	scene.add_child(shot_cam)
	var fill := OmniLight3D.new()      # the forest and the ship are dark by design: a soft fill light at the camera so the model itself can be judged
	fill.omni_range = 40.0
	fill.light_energy = 1.6
	fill.shadow_enabled = false
	shot_cam.add_child(fill)
	for item in spec.split(","):
		if item.begins_with("p:"):      # p:x:y:z:dist[:label] = a free spot (x in part-2 metres / world x), for models that were merged into a static batch and lost their meta
			var q := item.split(":")
			var label := q[5] if q.size() > 5 else "spot_%s" % q[1]
			var wx := Part2.world_x(float(q[1])) if Game.part2 else float(q[1])
			if player != null:
				player.global_position = Vector3(wx, 0.05, 0.0)
				player.velocity = Vector3.ZERO
				if cam != null:
					cam.snap()
				await tree.create_timer(3.0).timeout
			var target := Vector3(wx, float(q[2]), float(q[3]))
			var dd := float(q[4])
			var ang2 := deg_to_rad(side_deg)
			shot_cam.global_position = target + Vector3(sin(ang2), 0.0, cos(ang2)) * dd + Vector3(0.0, dd * 0.18, 0.0)
			shot_cam.look_at(target, Vector3.UP)
			shot_cam.current = true
			await tree.create_timer(1.2).timeout
			scene.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, label])
			print("CLOSEUP %s spot x=%.1f -> %s/%s.png" % [label, wx, out_dir, label])
			continue
		var parts := item.split("@")
		var model := parts[0]
		if parts.size() > 1 and player != null:
			var px := float(parts[1])
			player.global_position = Vector3(Part2.world_x(px) if Game.part2 else px, 0.05, 0.0)
			player.velocity = Vector3.ZERO
			if cam != null:
				cam.snap()
			await tree.create_timer(3.0).timeout
		var found := _instances(scene, model)
		if found.is_empty():
			print("CLOSEUP %s count=0 (not in the world here)" % model)
			continue
		var origin: Vector3 = player.global_position if player != null else Vector3.ZERO
		var best: Node3D = found[0]
		for n: Node3D in found:
			if n.global_position.distance_to(origin) < best.global_position.distance_to(origin):
				best = n
		var bb := _aabb(best)
		var c := bb.get_center()
		var span := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
		var d := maxf(span * dist_mul, 1.2)
		var ang := deg_to_rad(side_deg)
		var dir := Vector3(sin(ang), 0.0, cos(ang))
		shot_cam.global_position = c + dir * d + Vector3(0.0, bb.size.y * 0.25 + span * 0.12, 0.0)
		shot_cam.look_at(c, Vector3.UP)
		shot_cam.current = true
		await tree.create_timer(1.2).timeout
		scene.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, model])
		print("CLOSEUP %s count=%d at=(%.1f, %.1f, %.1f) size=(%.2f, %.2f, %.2f) dist=%.1f -> %s/%s.png" % [model, found.size(), c.x, c.y, c.z, bb.size.x, bb.size.y, bb.size.z, d, out_dir, model])
	tree.quit()

static func _instances(scene: Node, model: String) -> Array:
	var out := []
	for n: Node in scene.find_children("*", "Node3D", true, false):
		if n.has_meta("art_model") and n.get_meta("art_model") == model and (n as Node3D).is_visible_in_tree():
			out.append(n)
	return out

static func _aabb(n: Node3D) -> AABB:
	var first := true
	var box := AABB()
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return AABB(n.global_position - Vector3.ONE * 0.5, Vector3.ONE)
	return box

# Counts of every model made through Art.model that is present in the scene right now (printed once; the Tripo-registered ones are marked).
static func _census(scene: Node) -> void:
	var counts := {}
	for n: Node in scene.find_children("*", "Node3D", true, false):
		if n.has_meta("art_model"):
			var k := String(n.get_meta("art_model"))
			counts[k] = int(counts.get(k, 0)) + 1
	var names := counts.keys()
	names.sort()
	var parts := []
	for k in names:
		var tag := "T" if (Art.UV_PROPS.has(k) or Art.TRIPO_PROPS.has(k) or Art.TRIPO_CARRIERS.has(k) or Art.TRIPO_VILLAGERS.has(k)) else "-"
		parts.append("%s[%s]=%d" % [k, tag, counts[k]])
	print("CLOSEUP census ", ", ".join(parts))
