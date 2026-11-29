extends Node
## CLI integration tests use real physics rays and the production update methods.
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func run(main: Node, finale_test: bool) -> void:
	await get_tree().create_timer(0.5).timeout
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.spawner.active = false
	main.begin_part2()
	main.director.set_physics_process(false)
	main.director._next = main.director._encs.size()
	var p: Player = main.player
	p.locked = false
	p.invulnerable = false
	p.god = true
	var pieces := main.get_node("Part2Setpieces") as Part2Setpieces
	pieces.set_physics_process(false)
	pieces.finale.set_physics_process(false)
	if finale_test:
		await _finale(main, pieces.finale)
	else:
		await _beam(main, pieces)
	print(("FINALETEST " if finale_test else "BEAMTEST ") + ("OK" if failures.is_empty() else "FAIL: " + "; ".join(failures)))
	get_tree().quit(0 if failures.is_empty() else 1)

func _ray(main: Node, at: Vector3) -> Object:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(-8, 0, 0), at + Vector3(8, 0, 0), 4)
	var result: Dictionary = main.player.get_world_3d().direct_space_state.intersect_ray(q)
	return result.get("collider")

func _beam(main: Node, pieces: Part2Setpieces) -> void:
	var b := pieces.field_beam
	var p: Player = main.player
	p.global_position = b.global_position + Vector3(0, 0.05, 0)
	p.set_physics_process(false)
	b.set_physics_process(false)
	p.god = false
	p.health = 100
	b.start()
	check(b.phase == AbductionBeam.Phase.WARNING, "warning first")
	for i in 71:
		b.advance(1.0 / 60)
	check(b.phase == AbductionBeam.Phase.WARNING and p.health == 100, "warning is harmless for 1.2 s")
	b.advance(1.0 / 60)
	check(b.phase == AbductionBeam.Phase.ACTIVE, "active at 1.2 s")
	# Player immunity uses its production clock; update it alongside deterministic time.
	for i in 150:
		p._hurt_cd = maxf(0, p._hurt_cd - 1.0 / 60)
		b.advance(1.0 / 60)
	check(p.health == 75, "active exposure must cause 25 HP over 2.5 s (got %d)" % p.health)
	check(b.phase == AbductionBeam.Phase.REST, "rest after active")
	for i in 180:
		b.advance(1.0 / 60)
	check(b.phase == AbductionBeam.Phase.REST, "rest at least 3 s")
	b.advance(0.5)
	check(b.phase == AbductionBeam.Phase.WARNING, "cycle restarts with full warning")
	check(not b.contains(b.global_position + Vector3(4, 1, 0)), "outside cone safe")
	check(not p.locked, "hazard does not lock controls")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var target := _ray(main, b.hit_point())
	check(target == b.hurtbox, "weapon ray hits layer-4 saucer")
	if target:
		for i in 3:
			target.take_damage(14)
	check(b.hp == 0 and b.phase == AbductionBeam.Phase.OFF, "three E58 hits disable beam")
	var health := p.health
	b.advance(20)
	check(p.health == health, "disabled beam harmless")
	await get_tree().create_timer(1.6).timeout
	check(is_instance_valid(pieces._tractor), "existing tractor available")
	if is_instance_valid(pieces._tractor):
		check(pieces._tractor.position.y < 0.05, "tractor lands after shutdown")
	check(main.director.is_physics_processing(), "director resumes after tutorial")

func _finale(main: Node, f: JzdFinale) -> void:
	var p: Player = main.player
	p.global_position = Vector3(Part2.world_x(1835), 0.05, 0)      # the farm is in frame B: world x, not route x
	main.cam.snap()
	await get_tree().physics_frame
	f.advance(0.02)
	check(f.state == JzdFinale.State.REVEAL, "reveal starts after entrance clears")
	check(not main.director.is_physics_processing(), "director suspended")
	var pieces := main.get_node("Part2Setpieces") as Part2Setpieces
	var saved_kills := Game.kills
	Game.kills += 7
	p.dead = true
	Game.set_state(Game.State.LOSE)
	check(pieces.retry_finale(), "farm retry handles death locally")
	check(not p.dead and p.health == Player.MAX_HEALTH and p.ammo == 8, "checkpoint restores hero")
	check(p.global_position.x == Part2.world_x(1744.0) and Game.kills == saved_kills, "checkpoint returns to gate without duplicate kills")
	f = pieces.finale
	f.set_physics_process(false)
	p.global_position.x = Part2.world_x(1835)
	main.cam.snap()
	f.advance(0.02)
	f.advance(7.9)
	check(f.state == JzdFinale.State.REVEAL, "8 s readable reveal")
	f.advance(0.2)
	check(f.stage == 0 and f.phase == JzdFinale.Phase.ARRIVE, "stage one starts with the saucer gliding over the first cow")
	check(f.cows.size() == 3 and f.cows.all(func(c): return c.position.y == 0.0), "the cows wait in the pen")
	# Fill every combat slot: the queued finite wave must wait, not overshoot.
	for i in 6:
		var alien := Enemy.new()
		alien.setup("runner")
		alien.position = Vector3(1830 - i, 0.1, 0)
		main.add_child(alien)
	var before: int = main.spawner._spawned
	f.advance(1.0)
	check(f._alive() == 6 and main.spawner._spawned == before and f._queue.size() == 3, "full cap defers queued reinforcement")
	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.take_damage(9999)
	await get_tree().create_timer(4.5).timeout      # the saucer swoops in on the real clock
	for stage in 3:
		check(f.stage == stage and f.shield_up and not f.lifting(), "stage starts behind the shield")
		p.global_position.x = Part2.world_x(1850 + stage * 30)
		main.cam.snap()
		await get_tree().physics_frame
		await get_tree().physics_frame
		var target := _ray(main, f.saucer.global_position)
		check(target == f._hull, "saucer shootable in hero plane")
		if target:
			target.take_damage(14)
		check(f.hits == stage and f.state == JzdFinale.State.FIGHT, "shield holds while the saucer is not pulling: the hit glances off")
		# the saucer starts pulling the cow
		f.advance(JzdFinale.ARRIVE_TIME + 0.1)
		f._update_shield(0.016)
		check(f.lifting() and not f.shield_up, "shield drops when the saucer pulls a cow")
		await get_tree().create_timer(1.5).timeout
		check(f.cows[stage].position.y > 0.0 and f.cows[stage].position.y < JzdFinale.LIFT_HEIGHT, "the cow is on its way up, slowly")
		for i in 6:
			f.advance(1.0)
			check(f._alive() <= 6, "hard cap six")
			await get_tree().physics_frame
		if target:
			target.take_damage(14)
		check(f.hits == stage + 1, "a hit while pulling counts (%d)" % f.hits)
		if stage < 2:
			check(f.state == JzdFinale.State.PAUSE and f.shield_up, "stage has recovery pause behind the shield")
			await get_tree().create_timer(2.5).timeout
			check(is_equal_approx(f.cows[stage].position.y, 0.0), "the cow lands back in the pen")
			var count := f.spawned_kinds.size()
			f.advance(JzdFinale.PAUSE_TIME - 0.01)
			check(f.stage == stage and f.spawned_kinds.size() == count, "no early next wave")
			f.advance(0.02)
		for enemy in get_tree().get_nodes_in_group("enemy"):
			enemy.take_damage(9999)
	check(f.hits == 3 and f.state == JzdFinale.State.RESCUE, "rescue after the third hit")
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(f._queue.is_empty() and f._alive() == 0, "the escort is gone with the saucer")
	# the epilogue runs on the real clock: radio, milkmaid, Kája's conclusion, the report cards (Enter / Space skip the waits)
	var said: Array[String] = []
	var on_caption := func(text: String, _s: float): said.append(text)
	Game.caption.connect(on_caption)
	var waited := 0.0
	while f.state != JzdFinale.State.DONE and waited < 90.0:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	Game.caption.disconnect(on_caption)
	print("FINALETEST epilogue took %.1fs, %d captions: %s" % [waited, said.size(), " | ".join(said)])
	check(f.rescued == 3, "three cows rescued")
	check(f.gate.position.y > 4, "cage opens")
	check(f.saucer.position.y > 20 and f.saucer.scale.x < 0.5, "saucer departs toward the mothership")
	check(said.any(func(t): return t.contains("Krávy unášejí mimozemšťané")), "Kája never states the conclusion")
	check(said.any(func(t): return t.contains("proč zrovna krávy")), "the question that remains is not asked")
	check(said.any(func(t): return t.contains("tři sta procent")), "no radio statistic")
	check(said.any(func(t): return t.begins_with("Kája: Důkazy jsem minul") or t.contains("zapadá")), "no conclusion built from the clues")
	var ships := 0
	for c in f.get_children():
		if String(c.name).begins_with("EpilogueShip"):
			ships += 1
	check(ships >= 2, "nothing answers from the clouds (%d silhouettes)" % ships)
	await get_tree().process_frame      # the finale hands over to part 3 (begin_part3, deferred): no WIN screen since part 3 exists
	check(f.state == JzdFinale.State.DONE and Game.part3, "part 2 ends by going on into part 3")
	check(main.evidence.found.size() <= 3, "unexpected notebook entry at rescue")
	check(main.hud._card != null, "chapter ending card")
