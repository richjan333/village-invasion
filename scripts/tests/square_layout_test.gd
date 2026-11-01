extends Node
# Run: godot --headless --path . scenes/tests/square_layout_test.tscn -- [--codeworld]
# Structural regression checks complement main.gd's movement/combat tests.

var failures: Array[String] = []

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _run() -> void:
	seed(1989)
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await get_tree().create_timer(2.0).timeout
	main.story.skip()
	main.spawner.active = false
	main.arena.set_physics_process(false)
	var level: Level = main.level
	var solids := level.find_children("*", "Solid", true, false).filter(func(n): return n.has_meta("hp"))
	check(solids.size() == 17, "Expected 17 cover colliders")
	check(get_tree().get_nodes_in_group("square_cover_visual").size() == 17, "Expected 17 explicit cover roots")
	var paving := level.get_node("SquarePavingRoute") as MeshInstance3D
	check(paving.mesh.get_surface_count() == 1, "Route should use one opaque surface")
	var arrays := paving.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	check(not vertices.is_empty(), "Route triangulation failed")
	for i in range(0, vertices.size(), 3):
		check((vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i]).y < 0, "Paving faces away from camera")
	check(level.find_children("SquareEntryFacade*", "Node3D", true, false).size() == 4, "Missing alley facade colours")
	var roots := {}
	for spec in Square.COVER:
		var found := false
		for so: Solid in solids:
			if absf(so.global_position.x - spec[1]) < 0.1 and absf(so.global_position.z - spec[2]) < 0.1:
				found = true
				check(so.size == spec[5], "Cover size differs from spec")
				check(absf(so.rotation_degrees.y - spec[4]) < 0.01, "Cover rotation differs from spec")
				check(so.get_meta("hp") == spec[3], "Cover HP differs from spec")
				var vis: Array = so.get_meta("vis")
				check(vis.size() == 1 and not roots.has(vis[0]), "Cover visual root must be unique")
				roots[vis[0]] = true
				var meshes:Array = vis[0].find_children("*","MeshInstance3D",true,false)
				check(not meshes.is_empty(), "Cover has no visible mesh")
				for mesh:MeshInstance3D in meshes:
					for surface in mesh.mesh.get_surface_count():
						check(mesh.get_active_material(surface)!=null,"Cover lost its material")
		check(found, "Missing cover at %s,%s" % [spec[1], spec[2]])
	await _check_routes(level, "intact")
	# Every cover, including all merged wreck details, must disappear completely.
	for so: Solid in solids:
		Destructible.hit(so, so.global_position, 10000)
	await get_tree().create_timer(2.0).timeout
	check(get_tree().get_nodes_in_group("square_cover_visual").is_empty(), "Cover roots survived destruction")
	await _check_routes(level, "destroyed")
	# OPEN brightens both panels and creates an edge objective; DONE hides it.
	get_tree().root.size = Vector2i(1920, 1080)
	main.cam.set_process(false)
	main.cam.position = Vector3(Square.UV_X, 14, 24)
	main.cam.look_at(Vector3(Square.UV_X, 14, 60))
	main.arena._open_door()
	main.arena._process(0.0)
	check(get_tree().get_nodes_in_group("square_uv_panel").size() == 2, "Missing entrance panels")
	for panel: Block in get_tree().get_nodes_in_group("square_uv_panel"):
		check(panel.energy > 2.0, "OPEN did not brighten entrance")
	check(is_instance_valid(main.arena._door_hint), "Missing screen-edge objective")
	check(main.arena._door_hint.visible, "Offscreen OPEN objective is hidden")
	check(Rect2(Vector2.ZERO, Vector2(1920, 1080)).has_point(main.arena._door_hint.position), "Objective outside viewport")
	main.arena.state = Arena.State.DONE
	main.arena._process(0.0)
	check(not main.arena._door_hint.visible, "Objective survived DONE")
	print("SQUARE_LAYOUT ", "OK" if failures.is_empty() else "FAIL", " (", "codeworld" if "--codeworld" in OS.get_cmdline_user_args() else "scenery", ")")
	get_tree().quit(0 if failures.is_empty() else 1)

func _check_routes(level: Level, phase: String) -> void:
	var map := level.get_world_3d().navigation_map
	var target := Vector3(Square.UV_X, 0, -10)
	for entry in Square.SPAWNS.size():
		for sample in 20:
			var p := Square.spawn_point(level, entry)
			check(p.is_finite(), "Unsafe spawn %d (%s)" % [entry, phase])
			if not p.is_finite():
				continue
			var path := NavigationServer3D.map_get_path(map, p, target, true)
			check(path.size() >= 2 and path[-1].distance_to(target) < 1.0, "No route from entry %d (%s)" % [entry, phase])
