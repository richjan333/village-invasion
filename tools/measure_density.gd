extends SceneTree
# Counts visible objects and triangles per 100 m of route under the given scene (world x bins).
var bins := {}
func _initialize() -> void:
	var path := "res://scenes/main.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="): path = a.trim_prefix("--scene=")
	var inst := (load(path) as PackedScene).instantiate()
	root.add_child(inst)
	for i in 90: await process_frame
	_walk(root)
	var keys := bins.keys(); keys.sort()
	for k in keys:
		print("BIN %5d objs=%5d tris=%8d" % [k, bins[k].o, bins[k].t])
	quit()
func _tris(m: Mesh) -> int:
	if m == null: return 0
	var t := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		if arr.is_empty(): continue
		var idx = arr[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null and idx.size() > 0 else arr[Mesh.ARRAY_VERTEX].size()) / 3
	return t
func _add(x: float, o: int, t: int) -> void:
	var b := int(floor(x / 100.0)) * 100
	if not bins.has(b): bins[b] = {"o": 0, "t": 0}
	bins[b].o += o; bins[b].t += t
func _walk(n: Node) -> void:
	if n is Node3D and not (n as Node3D).is_visible_in_tree():
		return
	if n is MultiMeshInstance3D:
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm != null and mm.mesh != null and mm.instance_count > 0:
			var per := _tris(mm.mesh)
			var cnt := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			for i in cnt:
				var x := ((n as Node3D).global_transform * mm.get_instance_transform(i)).origin.x
				_add(x, 1, per)
	elif n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			_add(mi.global_position.x, 1, _tris(mi.mesh))
	for c in n.get_children():
		_walk(c)
