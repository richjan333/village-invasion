extends Node
# Physical end-to-end route, no teleporting or bypassing world collisions.
# --walktest; the earlier animation diagnostic remains under --movementtest.
var main: Node3D
var fails: Array[String] = []
var kills := 0
var activations: Array[String] = []
var _started := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		fails.append(message)

func run(m: Node3D) -> void:
	main = m
	_started = Time.get_ticks_msec()
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.player.locked = false
	main.player.bot = true
	main.player.god = true
	main.begin_part2()
	main.player.invulnerable = false
	main.checkpoints.activated.connect(func(id): activations.append(id))
	var original_encounters := _route_encounters().size()      # part 3 fights (x beyond the JZD end) are not on this route
	# Keep the normal physics step while accelerating the whole simulation.
	Engine.physics_ticks_per_second = 480
	Engine.time_scale = 8.0
	await get_tree().physics_frame
	print("WALKTEST start: checking initial respawn")
	await death_check(Part2.START, false)
	var stops: Array = []
	for clue in Part2.evidence():
		if clue.id != "d5":      # the eyewitness clue is collected by the finale rescue, not on the way
			stops.append({"x": clue.x, "id": "clue_" + clue.id})
	for cp in Part2Checkpoints.CHECKPOINTS:
		if float(cp.x) > 1948.0:      # the part-3 hut (les3) lies behind the end of part 2 and has its own test (--part3test)
			continue
		stops.append({"x": cp.x, "id": "rest_" + cp.id})
	stops.append({"x": 1300.0, "id": "death"})
	stops.append({"x": 1947.9, "id": "finish"})
	stops.sort_custom(func(a, b): return a.x < b.x)
	for stop in stops:
		print("WALKTEST heading to ", stop.id, " x=", stop.x)
		if not await walk_to(float(stop.x)):
			break
		if stop.id == "death":
			await death_check(Vector3(1148, 0.05, 0), false)
			if not await walk_to(float(stop.x)):
				break
		elif String(stop.id).begins_with("clue_"):
			await clear_fight()
			var before: int = main.evidence.found.size()
			main.evidence.interact(main.level.nearest_interactable())
			check(main.evidence.found.size() == before + 1, "unreachable clue: " + stop.id)
			main.evidence.interact({"id": stop.id})
			check(main.evidence.found.size() == before + 1, "duplicate clue: " + stop.id)
		elif String(stop.id).begins_with("rest_"):
			await clear_fight()
			main.player.health = 21
			main.player.ammo = 0
			main.player.reloading = true
			var before_time := Game.time
			main.checkpoints.interact(main.level.nearest_interactable())
			check(Game.resting and main.player.locked, "rest not started: " + stop.id)
			var guard := 0
			while main.checkpoints.busy and guard < 900:      # 5 s rest plus walking in and out of the shelter
				await get_tree().physics_frame
				guard += 1
			check(not main.checkpoints.busy, "rest timed out: " + stop.id)
			check(Game.time - before_time >= 5.0, "rest shorter than 5 seconds")
			check(main.player.health == Player.MAX_HEALTH and main.player.ammo == main.player.max_ammo and not main.player.reloading, "rest did not replenish: " + stop.id)
			check(main.checkpoints.last_id == String(stop.id).trim_prefix("rest_"), "checkpoint not saved")
	await clear_fight()
	check(Part2.route_x(main.player.global_position.x) >= 1947.5, "did not reach JZD endpoint")
	check(main.evidence.found.size() == 4, "not all four route clues collected")
	check(activations.size() == 5, "not all five checkpoints activated")
	check(main.director.done_ids.size() == original_encounters, "not all encounters cleared")
	# Exercise an interrupted wave using an already cleared entry with a fresh ID.
	# This test-only encounter must be retried and then removed from pending data.
	main.director._encs = _route_encounters()      # the pending part-3 fights would queue in front of the probe
	var probe := {"id": "walktest_retry", "x": 1840.0, "waves": [[["runner", 2, "R"]]]}
	main.director._encs.append(probe)
	main.director._start(probe)
	main.director._next = main.director._encs.size()
	main.director._spawn("runner", "L")
	check(not get_tree().get_nodes_in_group("enemy").is_empty(), "cleanup probe has no enemy")
	var bolt := Projectile.new()
	bolt.position = Vector3(1744, 4, 0)
	bolt.life = 30.0
	add_child(bolt)
	await death_check(Vector3(Part2.world_x(1744.0), 0.05, 0), true)
	var pending := _route_encounters()
	check(pending.size() == 1 and pending[0].id == "walktest_retry", "retry lost unfinished fight or replays completed fights")
	check(main.director._queue.is_empty() and main.director._waves.is_empty(), "stale wave queue after death")
	if await walk_to(1841.0):
		await clear_fight()
	check("walktest_retry" in main.director.done_ids, "interrupted encounter did not restart")
	print("WALKTEST ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails),
		" | route=1010..1948 clues=", main.evidence.found.size(), "/5 checkpoints=", activations.size(),
		"/5 encounters=", original_encounters, " kills=", kills, " deaths=", main.checkpoints.respawns,
		" game_s=", snappedf(Game.time, 0.1), " wall_s=", (Time.get_ticks_msec() - _started) / 1000.0)
	Engine.time_scale = 1.0
	get_tree().quit(0 if fails.is_empty() else 1)

func _route_encounters() -> Array:
	return main.director._encs.filter(func(e): return float(e.x) <= 1948.0)

func kill_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.dead:
			enemy.take_damage(9999)
			kills += 1

func walk_to(x: float) -> bool:
	x = Part2.world_x(x)      # targets are route x; after the field crossroads the hero is in frame B
	var elapsed := 0.0
	var stuck := 0.0
	var previous: float = main.player.global_position.x
	while absf(main.player.global_position.x - x) > 0.12 and elapsed < 300.0:
		kill_enemies()
		var distance: float = x - main.player.global_position.x
		main.player.inp.move = clampf(distance * 2.0, -1.0, 1.0)
		main.player.inp.jump_pressed = false
		await get_tree().physics_frame
		var dt := 8.0 / 480.0
		elapsed += dt
		if main.player.global_position.y < -0.5:
			fails.append("floor gap at " + str(main.player.global_position))
			return false
		if absf(main.player.global_position.x - previous) < 0.001:
			stuck += dt
		else:
			stuck = 0.0
		previous = main.player.global_position.x
		if stuck > 3.0:
			fails.append("blocked route at " + str(main.player.global_position))
			for i in main.player.get_slide_collision_count():
				print("WALKTEST blocker: ", main.player.get_slide_collision(i).get_collider())
			return false
	main.player.inp.move = 0.0
	main.player.velocity = Vector3.ZERO
	check(elapsed < 300.0, "walk timeout toward " + str(x))
	return elapsed < 300.0

func clear_fight() -> void:
	var guard := 0
	# Allow a trigger on the current position to enter the director first.
	await get_tree().physics_frame
	while main.director.is_fighting() and guard < 3600:
		kill_enemies()
		await get_tree().physics_frame
		guard += 1
	check(not main.director.is_fighting(), "encounter stuck")

func death_check(expected: Vector3, has_enemies: bool) -> void:
	var found: Array = main.evidence.found.duplicate()
	var done: Array = main.director.done_ids.duplicate()
	var count: int = main.checkpoints.respawns
	var score := Game.kills
	main.player.god = false
	main.player.invulnerable = false
	main.player._hurt_cd = 0.0
	main.player.take_damage(9999)
	check(Game.state == Game.State.LOSE and main.player.dead, "death did not enter LOSE")
	var guard := 0
	while main.checkpoints.respawns == count and guard < 400:
		await get_tree().physics_frame
		guard += 1
	main.player.god = true
	check(main.checkpoints.respawns == count + 1, "respawn timed out")
	check(main.player.global_position.distance_to(expected) < 0.15, "wrong respawn position: " + str(main.player.global_position))
	check(Game.state == Game.State.PLAY and not main.player.dead and not main.player.locked, "hero not revived")
	check(main.player.health == Player.MAX_HEALTH and main.player.ammo == main.player.max_ammo, "respawn supplies missing")
	check(main.evidence.found == found and main.director.done_ids == done, "death lost progress")
	check(not Game.resting and main.spawner.active == false, "rest/spawner state leaked")
	if has_enemies:
		check(get_tree().get_nodes_in_group("enemy").is_empty(), "old enemies survived death")
		check(get_tree().get_nodes_in_group("projectile").is_empty(), "old projectiles survived death")
		check(Game.kills == score, "cleanup inflated kill score")
