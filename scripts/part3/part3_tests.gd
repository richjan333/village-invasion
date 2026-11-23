extends Node
# Part 3 on foot, end to end without teleporting through walls (`godot --headless --path . -- --skipintro --part3test`):
# part 3 opens behind the farm, the Zetor answers late and sinks in the mud, the hero walks the forest, the fields and the airfield,
# rests in the three new huts, dies and comes back in part 3, climbs the tower, talks to the operator, breaks the drawer,
# goes down the far stairs, opens the hangar and boards the Čmelák. Same accelerated clock as --walktest.
var main: Node3D
var fails: Array[String] = []
var _p3: Part3Story
var _boarded := false

func check(ok: bool, message: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", message])
	if not ok:
		fails.append(message)

func run(m: Node3D) -> void:
	main = m
	if OS.get_cmdline_user_args().has("--forestwalk"):      # only the forest: hills, hurdles, traps and the pond crossed on stones
		await _forest_walk()
		return
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.player.locked = false
	main.player.bot = true
	main.player.god = true
	main.begin_part2()
	main.begin_part3("zetor")
	_p3 = main.part3
	_p3.stay_in_scene = true
	Engine.physics_ticks_per_second = 480
	Engine.time_scale = 8.0
	await get_tree().physics_frame
	var p: Player = main.player
	check(Part2.part3_open and Game.part3, "part 3 opened")
	check(is_equal_approx(Game.level_max_x, Part2.world_x(Part2.MAX_X3)), "the route reaches the airfield (max x %.0f)" % Game.level_max_x)
	check(absf(Part2.route_x(p.global_position.x) - Part3Story.SPOTS.zetor) < 0.5, "hero starts by the Zetor")

	# --- the Zetor: late response, then the mud
	main.level.remove_interactable("p3_hangar")
	_p3.interact({"id": "p3_zetor"})
	var z := _p3.zetor
	check(z.state == ZetorRide.State.RIDING and p.locked, "mounted the Zetor")
	z.bot_throttle = 1.0
	await _sec(0.3)
	check(z.speed == 0.0, "the Zetor has not reacted after 0.3 s (speed %.2f)" % z.speed)
	await _sec(0.6)
	check(z.speed > 0.0, "... and moves after 0.9 s (speed %.2f)" % z.speed)
	var ride := 0.9
	while z.state != ZetorRide.State.DONE and ride < 120.0:
		await get_tree().physics_frame
		ride += 1.0 / 60.0
	check(z.state == ZetorRide.State.DONE, "the Zetor got stuck for good")
	check(ride > 30.0 and ride < 80.0, "the ride takes about a minute (%.0f s)" % ride)
	check(z.position.x > ZoneZetor.MUD_X0 and z.position.x < ZoneZetor.MUD_X1, "stuck in the mud (x %.0f)" % z.position.x)
	check(not p.locked and p.global_position.y < 0.5, "Kája is on his feet after the mud")

	# --- forest, fields, airfield gate on foot, resting in the new huts
	var stops := [
		{"x": ZoneLes3.HUT_ROUTE, "rest": "les3"}, {"x": ZonePole3.SHED_X, "rest": "pole3"}, {"x": 2610.0, "rest": ""},
	]
	for s in stops:
		if not await walk_to(float(s.x)):
			break
		await clear_fight()
		if s.rest != "":
			p.health = 30
			main.checkpoints.interact(main.level.nearest_interactable())
			var guard := 0
			while main.checkpoints.busy and guard < 2000:
				await get_tree().physics_frame
				guard += 1
			check(main.checkpoints.last_id == s.rest and p.health == Player.MAX_HEALTH, "rest in the %s hut" % s.rest)
	# a death in part 3 comes back at the last part-3 rest, not in part 2
	p.god = false
	p.invulnerable = false
	p._hurt_cd = 0.0
	var count: int = main.checkpoints.respawns
	p.take_damage(9999)
	var guard := 0
	while main.checkpoints.respawns == count and guard < 3000:
		await get_tree().physics_frame
		guard += 1
	p.god = true
	check(absf(Part2.route_x(p.global_position.x) - ZonePole3.SHED_X) < 0.5 and not p.dead, "death in part 3 respawns at the shed (x %.0f)" % Part2.route_x(p.global_position.x))

	# --- the tower: the flights are climbed by the scripted walk whoever is around, warning shots in the radio room, no fights are spawned on the floors
	await walk_to(ZoneLetiste.XL + 1.0)      # the drones round the tower are fought on the way
	await clear_fight()
	var fights_before: int = main.director.done_ids.size()
	for i in ZoneLetiste.FLIGHTS.size():
		var f: Array = ZoneLetiste.FLIGHTS[i]
		await walk_to(float(f[0]))
		check(p.global_position.y > float(f[1]) - 0.3 and p.global_position.y < float(f[1]) + 0.6, "on storey %d (y %.1f)" % [i, p.global_position.y])
		_p3.interact({"id": "p3_up%d" % i})
		await get_tree().physics_frame
		var climb := 0.0
		while p.locked and climb < 30.0:
			await get_tree().physics_frame
			climb += 8.0 / 480.0
		check(absf(p.global_position.y - float(f[3])) < 0.3, "climbed flight %d (y %.1f)" % [i, p.global_position.y])
		if i == 1:      # the radio room: the operator shoots down the stairwell
			await _sec(7.0)
			check(_p3.warning_shots >= 1, "the operator fired warning shots in the radio room (%d)" % _p3.warning_shots)
		if i + 1 < ZoneLetiste.FLIGHTS.size():
			await walk_to(float(ZoneLetiste.FLIGHTS[i + 1][0]))
	check(main.director.done_ids.size() == fights_before, "no fight was spawned on the tower's floors")
	var t := 0.0
	while not _p3.talked and t < 60.0:
		kill_enemies()
		await get_tree().physics_frame
		t += 8.0 / 480.0
	check(_p3.talked and not p.locked, "talked to the operator")
	await walk_to(ZoneLetiste.DRAWER_X)
	_p3.interact(main.level.nearest_interactable())
	check(_p3.has_key, "broke the drawer: hangar key")
	# the way out is the way in: down the same flights, out of the hall's right doorway
	for i in [2, 1, 0]:
		var f: Array = ZoneLetiste.FLIGHTS[i]
		await walk_to(float(f[2]))
		_p3.interact({"id": "p3_down%d" % i})
		await get_tree().physics_frame
		var down := 0.0
		while p.locked and down < 30.0:
			await get_tree().physics_frame
			down += 8.0 / 480.0
		check(absf(p.global_position.y - float(f[1])) < 0.3, "came down flight %d (y %.1f)" % [i, p.global_position.y])
	if await walk_to(2708.0):
		check(p.global_position.y < 0.5, "walked out of the tower's hall on the ground")
	await clear_fight()

	# --- the hangar and boarding
	await walk_to(ZoneLetiste.HANGAR_DOOR_X)
	_p3.interact(main.level.nearest_interactable())
	check(_p3.hangar_open, "unlocked the hangar")
	await _sec(3.2)
	await walk_to(ZoneLetiste.PLANE_X)
	_p3.boarded.connect(func(): _boarded = true)      # lambdas capture locals by value: a member flag
	_p3.interact(main.level.nearest_interactable())
	t = 0.0
	while not _boarded and t < 20.0:
		await get_tree().physics_frame
		t += 8.0 / 480.0
	check(_boarded, "boarded the Čmelák")
	var scene := load(Part3Story.FLIGHT_SCENE) as PackedScene
	check(scene != null and scene.can_instantiate(), "the flight scene loads")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	print("PART3TEST ", "PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)

func _forest_walk() -> void:
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.player.locked = false
	main.player.bot = true
	main.player.god = true
	main.begin_part2()
	main.begin_part3("les3")
	_p3 = main.part3
	_p3.stay_in_scene = true
	Engine.physics_ticks_per_second = 480
	Engine.time_scale = 8.0
	await get_tree().physics_frame
	var p: Player = main.player
	var x_max := 0.0
	var crest := 0.0
	var ok := await walk_to(ZoneLes3.HUT_ROUTE)
	check(ok, "walked the whole forest to the hut")
	crest = maxf(crest, p.global_position.y)
	check(absf(Part2.route_x(p.global_position.x) - ZoneLes3.HUT_ROUTE) < 0.5, "arrived at the hut (x %.1f)" % Part2.route_x(p.global_position.x))
	check(p.global_position.y < 0.6, "the hut stands on level ground (y %.2f)" % p.global_position.y)
	check(p.health >= 80 or p.god, "health after the walk %d" % p.health)
	print("  pond falls: %d  highest point: %.2f m" % [P3ForestRun.falls, _highest])
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	print("FORESTWALK ", "PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)

var _highest := 0.0
var _last_hop := -99.0
var _jumps: Array = P3ForestRun.jump_points()

func _sec(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		t += 8.0 / 480.0

func kill_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.dead:
			enemy.take_damage(9999)

func walk_to(x: float, exact := true) -> bool:
	var wx := Part2.world_x(x)
	var p: Player = main.player
	var elapsed := 0.0
	var stuck := 0.0
	var previous := p.global_position.x
	while absf(p.global_position.x - wx) > 0.12 and elapsed < 300.0:
		kill_enemies()
		if p.locked:      # a scene (the operator) took over
			if not exact:
				return true
			await get_tree().physics_frame
			elapsed += 8.0 / 480.0
			continue
		p.inp.move = clampf((wx - p.global_position.x) * 2.0, -1.0, 1.0)
		p.inp.jump_pressed = false
		p.inp.jump_held = true      # a held jump is the full 1.3 m
		for pd in P3ForestRun.Nature.PONDS3:      # over the ford the stones are ~2.75 m apart: short hops, as a player taps the jump there
			var fx := p.global_position.x - Part2.FRAME_B_X - Part2.FIELD_EXTRA
			if fx > float(pd[0]) and fx < float(pd[1]):
				p.inp.jump_held = false
		var rx := p.global_position.x - Part2.FRAME_B_X - Part2.FIELD_EXTRA      # physical x of the forest
		_highest = maxf(_highest, p.global_position.y)
		if p.is_on_floor() and p.inp.move > 0.5:      # the forest's hurdles, traps and stones are hopped at fixed takeoffs
			for jx in _jumps:
				if absf(rx - float(jx)) < 0.08 and absf(rx - _last_hop) > 0.5:
					p.inp.jump_pressed = true
					_last_hop = rx
		await get_tree().physics_frame
		var dt := 8.0 / 480.0
		elapsed += dt
		if p.global_position.y < -0.5:
			check(false, "floor gap at %s" % p.global_position)
			return false
		stuck = stuck + dt if absf(p.global_position.x - previous) < 0.001 else 0.0
		previous = p.global_position.x
		if stuck > 3.0:
			check(false, "blocked at route x %.1f y %.1f" % [Part2.route_x(p.global_position.x), p.global_position.y])
			return false
	p.inp.move = 0.0
	p.velocity = Vector3.ZERO
	return elapsed < 300.0

func clear_fight() -> void:
	var guard := 0
	await get_tree().physics_frame
	while main.director.is_fighting() and guard < 3600:
		kill_enemies()
		await get_tree().physics_frame
		guard += 1
