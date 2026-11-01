extends Node
# --jzdclimbtest: the JZD v2 grey-box tower. The numbers first (JzdTower.validate), then a bot physically jumps from step to step up to the loading arm,
# then a deliberate fall into the leap gap must put the hero back on the top floor. Run: godot --headless --path . -- --jzdclimbtest
var main: Node3D

func run(m: Node3D) -> void:
	main = m
	var fails: Array[String] = []
	for problem in JzdTower.validate():
		fails.append("route rule: " + problem)
	await get_tree().create_timer(0.3).timeout      # like Main._dev_part2: let the intro start before it is skipped
	if Game.state != Game.State.PLAY:
		main.story.skip()
		await get_tree().create_timer(1.5).timeout      # the skipped intro still moves and locks the hero for a moment
	main.player.locked = false
	main.player.set_gun(true)
	main.player.bot = true
	main.player.god = true
	main.spawner.active = false
	main.begin_part2()
	Part2.set_frame_b(true)
	main.cam.turn_finished = true
	while main.director._next < main.director._encs.size():
		main.director._next += 1      # no fights during the climb
	Engine.physics_ticks_per_second = 240
	Engine.time_scale = 4.0
	var p: Player = main.player
	var surfaces := JzdTower.surfaces()
	_place(p, JzdTower.X0 + 1.0, 0.05)
	main.cam.snap()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var reached := 0
	for i in range(surfaces.size() - 1):
		var a: Dictionary = surfaces[i]
		var b: Dictionary = surfaces[i + 1]
		var edge: float = a.x1 - 0.35
		var guard := 0
		while Part2.route_x(p.global_position.x) < edge and guard < 240 * 12:
			p.inp.move = 1.0
			await get_tree().physics_frame
			guard += 1
		p.inp.jump_pressed = true
		p.inp.jump_held = true
		await get_tree().physics_frame
		p.inp.jump_pressed = false
		var landed := false
		for f in 240 * 2:
			await get_tree().physics_frame
			if p.is_on_floor() and p.global_position.y > b.y - 0.15 and Part2.route_x(p.global_position.x) >= b.x0 + 0.1:
				landed = true
				break
		p.inp.jump_held = false
		if not landed:
			fails.append("could not reach %s %d at x=%.1f y=%.2f (hero at %.1f, %.2f)" % [b.kind, b.level, b.x0, b.y, Part2.route_x(p.global_position.x), p.global_position.y])
			break
		reached += 1
		if b.kind == "floor" or b.kind == "leap":
			print("JZDCLIMB reached %s %d y=%.1f" % [b.kind, b.level, b.y])
	p.inp.move = 0.0
	print("JZDCLIMB surfaces reached ", reached, "/", surfaces.size() - 1)
	# a fall into the leap gap: back on the top floor, not at the bottom of the pit
	var gap_x := JzdTower.floor_x(JzdTower.LEVELS) + JzdTower.FLOOR_W + JzdTower.LEAP_GAP * 0.5
	_place(p, gap_x, JzdTower.floor_y(JzdTower.LEVELS) + 0.5)
	for f in 240 * 2:
		await get_tree().physics_frame
	var rx := Part2.route_x(p.global_position.x)
	var on_top := p.global_position.y > JzdTower.floor_y(JzdTower.LEVELS) - 0.3 and rx < JzdTower.floor_x(JzdTower.LEVELS) + JzdTower.FLOOR_W
	print("JZDCLIMB after the fall: x=%.1f y=%.2f" % [rx, p.global_position.y])
	if not on_top:
		fails.append("a fall into the leap gap did not return the hero to the top floor")
	print("JZDCLIMBTEST ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)

func _place(p: Player, route_x: float, y: float) -> void:
	p.global_position = Vector3(Part2.world_x(route_x), y, 0.0)
	p.velocity = Vector3.ZERO
