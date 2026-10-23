extends Node
# Screenshots of the real game at chosen Part 2 stops (needs a display):
# godot --path . res://scripts/part2/detail_review.tscn -- --p2-review=/tmp/shots --p2-stops=1380,1600
# This copy of detail_review.gd's setup only walks the stops and saves PNGs.
var main: Node3D

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var output := "/tmp/nature-shots"
	var stops: Array = [1380.0, 1600.0, 1860.0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--p2-review="):
			output = arg.trim_prefix("--p2-review=")
		if arg.begins_with("--p2-stops="):
			stops = Array(arg.trim_prefix("--p2-stops=").split(",")).map(func(s): return float(s))
	DirAccess.make_dir_recursive_absolute(output)
	main = get_node("Main")
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.player.god = true
	main.spawner.active = false
	main.begin_part2()
	main.director.set_physics_process(false)
	main.director._next = main.director._encs.size()
	main.get_node("Part2Setpieces").set_physics_process(false)
	main.get_node("Part2Setpieces").finale.set_physics_process(false)
	main.player.set_physics_process(false)
	await get_tree().create_timer(12.0).timeout   # the story title card fades out first
	stops.push_front(stops[0])   # the first teleport after the title card shows a stale frame
	for x in stops:
		main.cam.turning = false
		main.cam._turn_shot = false
		main.cam.view_yaw = 0.0
		main.player.locked = false
		Part2.set_frame_b(x >= Part2.JUNCTION_X)
		main.cam.turn_finished = Part2.frame_b
		for attempt in 40:   # the intro cutscene keeps resetting the hero until it is over
			main.player.global_position = Vector3(Part2.world_x(x), 0.05, 0)
			main.cam.snap()
			for i in 15:
				await get_tree().process_frame
			if absf(main.player.global_position.x - Part2.world_x(x)) < 1.0:
				break
		for i in 90:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(output.path_join("%d.png" % int(x)))
		print("CAM ", main.cam.global_position, " player ", main.player.global_position)
		print("SHOT ", x, " calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit(0)
