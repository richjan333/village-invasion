extends Node
# Dev (R1 "blikátka"): `--blink-probe=<frame>:<x>:<y>[,…]` with --write-movie (deterministic frames): at that drawn frame, list every
# visual instance (meshes, multimesh instances, sprites, labels, particles) whose centre projects within 60 px of x,y (1920×1080 picture).
# `--pick=<x>:<y>[@seconds]` (2026-11-30): what is under that pixel of a screenshot (1920×1080 coordinates, default 7 s in): a ray from the
# camera against the triangles of every mesh and multimesh instance, the hits nearest first (works for merged meshes too).

var _spots: Array = []
var _hide: PackedStringArray = []      # --hide-vis=a|b: visual instances whose path contains one of these are hidden (bisecting the blink source)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hide-vis="):
			_hide = a.trim_prefix("--hide-vis=").split("|")
		if a.begins_with("--pick="):
			var v := a.trim_prefix("--pick=")
			var at := 7.0
			if "@" in v:
				at = float(v.get_slice("@", 1))
				v = v.get_slice("@", 0)
			_pick.call_deferred(Vector2(float(v.get_slice(":", 0)), float(v.get_slice(":", 1))), at)
		if a.begins_with("--blink-probe="):
			for s in a.trim_prefix("--blink-probe=").split(","):
				var p := s.split(":")
				_spots.append([int(p[0]), Vector2(float(p[1]), float(p[2]))])

func _process(_d: float) -> void:
	var f := Engine.get_frames_drawn()
	if not _hide.is_empty() and f % 20 == 0:
		for n in get_tree().root.find_children("*", "VisualInstance3D", true, false):
			var path := str(n.get_path())
			for h in _hide:
				if h in path:
					(n as VisualInstance3D).visible = false
					break
	for s in _spots:
		if int(s[0]) == f:
			_probe(f, s[1])

func _probe(frame: int, at: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var k := vs.x / 1920.0
	var target := at * k
	var out := PackedStringArray()
	for n in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		var vi := n as VisualInstance3D
		if not vi.is_visible_in_tree():
			continue
		if vi is MultiMeshInstance3D and (vi as MultiMeshInstance3D).multimesh != null:
			var mm := (vi as MultiMeshInstance3D).multimesh
			for i in mini(mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count, 20000):
				var p := vi.global_transform * mm.get_instance_transform(i).origin
				if not cam.is_position_behind(p) and cam.unproject_position(p).distance_to(target) < 60.0 * k:
					out.append("MM %s #%d at %s" % [vi.get_path(), i, p])
			continue
		var c := vi.global_transform * vi.get_aabb().get_center()
		if cam.is_position_behind(c):
			continue
		var d := cam.unproject_position(c).distance_to(target)
		var box := vi.global_transform * vi.get_aabb()
		var inside := false
		if box.size.length() < 12.0:      # small things: does the point fall inside the projected box?
			var r := Rect2(cam.unproject_position(box.position), Vector2.ZERO)
			for i in 8:
				r = r.expand(cam.unproject_position(box.get_endpoint(i)))
			inside = r.has_point(target)
		if d < 60.0 * k or inside:
			out.append("%s %s size=%s at %s d=%.0f" % [vi.get_class(), vi.get_path(), vi.get_aabb().size, c, d])
	print("BLINKPROBE frame %d at %s: %d hits" % [frame, at, out.size()])
	for l in out:
		print("BLINKPROBE   ", l)

func _pick(at: Vector2, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var px := at * (get_viewport().get_visible_rect().size.x / 1920.0)
	var from := cam.project_ray_origin(px)
	var dir := cam.project_ray_normal(px)
	var hits: Array = []
	var tri_cache := {}
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var xforms: Array[Transform3D] = []
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
			xforms.append(gi.global_transform)
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			for i in mini(mm.instance_count, 20000):
				xforms.append(gi.global_transform * mm.get_instance_transform(i))
		if mesh == null:
			continue
		if not tri_cache.has(mesh):
			tri_cache[mesh] = mesh.generate_triangle_mesh()
		var tm: TriangleMesh = tri_cache[mesh]
		if tm == null:
			continue
		for i in xforms.size():
			var inv := xforms[i].affine_inverse()
			var r: Dictionary = tm.intersect_ray(inv * from, (inv.basis * dir).normalized())
			if not r.is_empty():
				var wp: Vector3 = xforms[i] * Vector3(r.position)
				hits.append([from.distance_to(wp), "%s%s %s at %s" % [gi.get_path(), (" #%d" % i) if xforms.size() > 1 else "", gi.get_class(), wp]])
	hits.sort_custom(func(a, b): return a[0] < b[0])
	print("PICK %s: %d hits" % [at, hits.size()])
	for h in hits.slice(0, 8):
		print("PICK   %.1f m  %s" % [h[0], h[1]])
