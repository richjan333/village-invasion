extends Node
# Part 4 end to end without teleporting (`godot --headless --path . -- --skipintro --part4test`): the landing deck, the airlock, the corridors and the laboratory
# (the beam gun), a rest panel, the cow hall (test lift, the panel that unlocks the bridge), the bridge, the commander's three phases (shield, beam gun),
# the explanation and the helm. Same accelerated clock as `--part3test`. The landing minigame has its own test: `res://scenes/part4_landing.tscn -- --landingtest`.
var main: Node3D
var fails: Array[String] = []
var _p4: Part4Story

func check(ok: bool, message: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", message])
	if not ok:
		fails.append(message)

func run(m: Node3D) -> void:
	main = m
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.player.locked = false
	main.player.bot = true
	main.player.god = true
	main.begin_part2()
	main.begin_part4("talir")
	_p4 = main.part4
	_p4.stay_in_scene = true
	Engine.physics_ticks_per_second = 480
	Engine.time_scale = 8.0
	await get_tree().physics_frame
	var p: Player = main.player
	check(Part4Story.active and Game.part3, "part 4 is active")
	check(absf(Part2.route_x(p.global_position.x) - Part4Story.SPOTS.talir) < 0.5, "hero starts on the deck")
	check(is_instance_valid(Part4Build.airlock_solid) and Part4Build.airlock_solid.collision_layer == 1, "the airlock is closed")

	# --- the deck: the arrival scene, the first fight, the airlock
	await walk_to(5040.0)
	await clear_fight()
	check(main.director.done_ids.size() >= 1, "the deck fight was played and cleared")
	check(await walk_to(5100.0), "walked through the airlock into corridor A (it opens when Kája walks up to it)")
	check(Part4Build.airlock_solid.collision_layer == 0, "the airlock is open")
	await clear_fight()

	# --- the rest panel
	p.health = 30
	await walk_to(Part4Build.HEAL_XS[0])
	await clear_fight()
	var heal_it: Dictionary = main.level.nearest_interactable()
	main.part4.interact(heal_it)
	var guard := 0
	while _p4._busy and guard < 4000:
		await get_tree().physics_frame
		guard += 1
	check(p.health == Player.MAX_HEALTH and main.checkpoints.last_position.x > Part2.world_x(5140.0), "the rest panel healed and saved")

	# --- the laboratory: the beam gun
	await walk_to(Part4Build.WEAPON_X)
	main.part4.interact(main.level.nearest_interactable())
	check(_p4.has_beam and p.owned.has("beam") and p.weapon_id == "beam", "took the beam gun")
	check(p.max_ammo == 6 and Player.WEAPON_NAMES.get("beam", "") == "PAPRSKOMET", "the beam gun has its magazine and name")
	await walk_to(Part4Build.LAB_X1 - 4.0)
	await clear_fight()

	# --- the reactor tower: sealed on the ground, over the top by four scripted flights (nothing is spawned on the floors)
	await walk_to(ShipTower.X0 + 2.0)
	await clear_fight()
	var sealed := await walk_to(ShipTower.SEAL_X + 4.0, true, true)
	check(not sealed, "the ground floor of the tower is sealed")
	for step in [[0, true, 5306.0], [1, true, 5336.0], [2, false, 5364.0], [3, false, 5380.0]]:
		await walk_to(float(step[2]))
		var fid := "p4_%s%d" % ["up" if step[1] else "down", int(step[0])]
		_p4.interact({"id": fid})
		var wait := 0.0
		while _p4._busy and wait < 60.0:
			await get_tree().physics_frame
			wait += 8.0 / 480.0
		var f: Array = ShipTower.FLIGHTS[int(step[0])]
		var want_y: float = float(f[3]) if step[1] else float(f[1])
		check(absf(p.global_position.y - want_y) < 0.4, "flight %d done: Kája is at y %.1f" % [int(step[0]), p.global_position.y])
	await walk_to(Part4Build.HALL_X0 + 6.0)
	await clear_fight()

	# --- beam gun vs aliens: lifts a runner, then it dies
	var runner := Enemy.new()
	runner.setup("runner")
	runner.position = Vector3(p.global_position.x + 4.0, 0.05, 0.0)
	main.add_child(runner)
	await get_tree().physics_frame
	runner.beam_hit(22)
	await _sec(0.6)
	check(runner._lift_t > 0.0 and runner.position.y > 1.5, "the beam gun lifts a runner (y %.1f)" % runner.position.y)
	await _sec(1.4)
	check(runner.dead or runner.hp < runner.cfg.hp, "... and drops it hurt (hp %d)" % runner.hp)
	kill_enemies()

	# --- the cow hall: the test lift, then the panel and its fight
	await walk_to(Part4Build.COW_PANEL_X)
	main.part4.interact(main.level.nearest_interactable())
	var t := 0.0
	while not _p4.cow_tested and t < 120.0:
		await get_tree().physics_frame
		t += 8.0 / 480.0
	check(_p4.cow_tested and not p.locked, "the test lift scene played")
	await walk_to(Part4Build.DOOR_PANEL_X)
	check(is_instance_valid(Part4Build.hall_solid) and Part4Build.hall_solid.collision_layer == 1, "the bridge door is locked")
	main.part4.interact(main.level.nearest_interactable())
	check(_p4.hall_open and Part4Build.hall_solid.collision_layer == 0, "the panel opened the bridge door at once (no fight needed)")

	# --- the engine room: three fights on the way to the bridge
	await walk_to(5540.0)
	await clear_fight()
	check(main.director.done_ids.has("p4_7"), "the first engine room fight was played")
	await walk_to(5590.0)
	await clear_fight()
	await walk_to(5634.0)
	await clear_fight()
	check(main.director.done_ids.has("p4_9"), "all three engine room fights were played and cleared")

	# --- the bridge and the commander
	check(await walk_to(Part4Build.BRIDGE_X0 + 8.0), "walked to the bridge")
	t = 0.0
	while not _p4.boss.active and t < 60.0:
		await get_tree().physics_frame
		t += 8.0 / 480.0
	var boss: Part4Boss = _p4.boss
	check(boss.active and Part4Build.bridge_solid.collision_layer == 1, "the commander's fight started and the door closed behind")
	t = 0.0
	while boss.state != Part4Boss.State.EXPOSED and t < 20.0:
		await get_tree().physics_frame
		t += 8.0 / 480.0
	check(boss.state == Part4Boss.State.EXPOSED, "he pops up from behind the desk")
	boss.take_damage(110)
	check(boss.phase == 2 and boss.shield_up, "phase 2: the shield is up (hp %d)" % boss.hp)
	var hp_before := boss.hp
	boss.take_damage(40)
	check(boss.hp == hp_before and boss.deflects >= 1, "the carbine is deflected")
	boss.beam_hit(22)
	check(not boss.shield_up and boss.state == Part4Boss.State.STUNNED, "the beam gun pulls the shield down")
	boss.take_damage(100)
	check(boss.phase == 3, "phase 3: he comes for the hero (hp %d)" % boss.hp)
	await _sec(2.0)
	boss.take_damage(9999)
	t = 0.0
	while not _p4.boss_done and t < 5.0:
		await get_tree().physics_frame
		t += 8.0 / 480.0
	check(_p4.boss_done, "the commander is down")
	t = 0.0
	while _p4._busy and t < 120.0:
		await get_tree().physics_frame
		t += 8.0 / 480.0
	check(not p.locked and main.level.nearest_interactable().get("id", "") != "p4_nope", "the explanation played out, the hero is free")

	# --- the helm and the hand-over to the landing scene
	await walk_to(Part4Build.HELM_X)
	var near: Dictionary = main.level.nearest_interactable()
	check(near.get("id", "") == "p4_helm", "the helm is the nearest interactable")
	main.part4.interact(near)
	t = 0.0
	while not _p4.landing and t < 5.0:
		await get_tree().physics_frame
		t += 8.0 / 480.0
	check(_p4.landing, "the helm starts the landing")
	var scene := load(Part4Story.LANDING_SCENE) as PackedScene
	check(scene != null and scene.can_instantiate(), "the landing scene loads")
	# a death on the bridge restarts the commander (a fresh fight after the respawn)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	print("PART4TEST ", "PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)

func _sec(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		t += 8.0 / 480.0

func kill_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.dead:
			enemy.take_damage(9999)

func walk_to(x: float, exact := true, expect_block := false) -> bool:
	var wx := Part2.world_x(x)
	var p: Player = main.player
	var elapsed := 0.0
	var stuck := 0.0
	var previous := p.global_position.x
	while absf(p.global_position.x - wx) > 0.12 and elapsed < 300.0:
		kill_enemies()
		if p.locked:      # a scene took over
			if not exact:
				return true
			await get_tree().physics_frame
			elapsed += 8.0 / 480.0
			continue
		p.inp.move = clampf((wx - p.global_position.x) * 2.0, -1.0, 1.0)
		p.inp.jump_pressed = false
		await get_tree().physics_frame
		var dt := 8.0 / 480.0
		elapsed += dt
		if p.global_position.y < -0.5:
			check(false, "floor gap at %s" % p.global_position)
			return false
		stuck = stuck + dt if absf(p.global_position.x - previous) < 0.001 else 0.0
		previous = p.global_position.x
		if stuck > 3.0:
			if expect_block:
				return false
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
