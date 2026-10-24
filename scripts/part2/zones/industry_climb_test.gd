extends Node
# --climbtest: the hero physically walks up and over the industrial walkway and back; floor rays must see the walkway too.
var main: Node3D

func run(m: Node3D) -> void:
	main = m
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.player.locked = false
	main.player.bot = true
	main.player.god = true
	main.begin_part2()
	var shots := false
	for a in OS.get_cmdline_user_args():
		shots = shots or a.begins_with("--climbshots=")
	if not shots:
		Engine.physics_ticks_per_second = 240
		Engine.time_scale = 4.0
	await get_tree().physics_frame
	var fails: Array[String] = []
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--climbshots="):
			out = a.trim_prefix("--climbshots=")
	if out != "":
		Engine.time_scale = 1.0
		for x in [1208.0, 1224.0, 1240.0, 1254.0, 1272.0]:
			main.player.global_position = Vector3(x, IndustryClimb.height_at(x) + 0.1, 0)
			main.player.velocity = Vector3.ZERO
			main.cam.snap()
			await get_tree().create_timer(2.0).timeout
			get_viewport().get_texture().get_image().save_png("%s/climb_%d.png" % [out, int(x)])
		get_tree().quit()
		return
	for leg in [[1196.0, 1296.0], [1296.0, 1196.0]]:
		main.player.global_position = Vector3(leg[0], 0.05, 0)
		main.player.velocity = Vector3.ZERO
		var dir := signf(leg[1] - leg[0])
		var maxy := 0.0
		var stuck := 0.0
		var prev: float = main.player.global_position.x
		var frames := 0
		while (leg[1] - main.player.global_position.x) * dir > 0.3 and frames < 240 * 40:
			main.player.inp.move = dir
			await get_tree().physics_frame
			frames += 1
			var p: Vector3 = main.player.global_position
			maxy = maxf(maxy, p.y)
			stuck = stuck + 1.0 / 240 if absf(p.x - prev) < 0.0005 else 0.0
			prev = p.x
			if stuck > 1.5:
				fails.append("stuck at " + str(p))
				break
			if frames % 120 == 0:
				print("CLIMB x=%.1f y=%.2f" % [p.x, p.y])
		print("CLIMB leg ", leg, " max y ", maxy, " end ", main.player.global_position)
		if maxy < 4.8:
			fails.append("did not climb over the deck")
	main.player.inp.move = 0.0
	var space: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	for x in [1212.0, 1225.0, 1252.0, 1270.0]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 14, 0), Vector3(x, -2, 0), 1))
		print("CLIMB floor ray x=", x, " y=", hit.position.y if not hit.is_empty() else -99.0)
	print("CLIMBTEST ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit()
