extends Node
# Comparable quiet-route benchmark: real game scene/lighting, stationary hero,
# encounters paused, grass streaming warmed before each 120-frame sample.
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await get_tree().create_timer(.5).timeout
	if Game.state != Game.State.PLAY: main.story.skip()
	main.spawner.active = false
	main.begin_part2()
	main.director.set_process(false)
	main.director.set_physics_process(false)
	for enemy in get_tree().get_nodes_in_group("enemy"): enemy.queue_free()
	main.player.set_arena(false)
	main.player.god = true
	main.player.locked = true
	main.player.script_speed = 0
	for point in [["estate",1100.0],["industry",1240.0],["fields",1490.0],["forest",1665.0],["jzd",1770.0]]:
		Part2.set_frame_b(float(point[1]) >= Part2.JUNCTION_X)
		main.cam.turn_finished = Part2.frame_b
		main.player.global_position = Vector3(Part2.world_x(point[1]),.05,0)
		main.cam.snap()
		await get_tree().create_timer(4.0).timeout
		if not get_tree().get_nodes_in_group("enemy").is_empty():
			push_error("Quiet-route profile unexpectedly contains an active encounter")
			get_tree().quit(1)
			return
		var timings: Array[float] = []
		var draws := 0
		for i in 120:
			await get_tree().process_frame
			timings.append(get_process_delta_time()*1000)
			draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var average := 0.0
		for t in timings: average += t
		timings.sort()
		print("ROUTE_PERF %s drawcalls=%d frame_avg=%.2fms frame_p95=%.2fms" % [point[0],draws/120,average/120,timings[114]])
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--routeperf-shots="):
				get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--routeperf-shots=").path_join("route_%s.png" % point[0]))
	get_tree().quit()
