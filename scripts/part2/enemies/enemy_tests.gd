extends Node
# Main owns only the flag dispatch. These tests exercise real floor motion and weapon rays.
var failures: Array[String] = []
var main: Node3D
var pl: Player
var enemy: Enemy

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func run(scene: Node3D, kind: String) -> void:
	main = scene
	await get_tree().create_timer(0.5).timeout
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.spawner.active = false
	main.arena.set_physics_process(false)
	main.phases.set_process(false)
	for n in get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	pl = main.player
	pl.bot = true
	pl.locked = false
	pl.god = false
	pl.invulnerable = false
	pl.arena = false
	pl.set_gun(true)
	pl.inp = {"move": 0.0, "jump_pressed": false, "jump_held": false, "crouch": false, "shoot": false, "reload": false, "cover_pressed": false}
	Game.part2 = true
	Part2.frame_b = true      # the hero stands far east of the field crossroads: no camera turn
	Game.state = Game.State.PLAY
	Game.level_min_x = 2190
	Game.level_max_x = 2290
	var ground := Solid.make(Vector3(2240, -0.5, 0), Vector3(100, 1, 12))
	main.add_child(ground)
	main.add_child(Block.box(Vector3(2240, -0.04, -2), Vector3(100, 0.08, 14), Color("675d56")))
	pl.global_position = Vector3(2220, 0.05, 0)
	pl.velocity = Vector3.ZERO
	main.cam.snap()
	await get_tree().physics_frame
	# Spawn through the exact public floor-aware integration point, off camera.
	main.spawner._spawn_at(kind, 2240)
	await get_tree().physics_frame
	var nodes := get_tree().get_nodes_in_group("enemy")
	check(nodes.size() == 1, "Spawner must create exactly one enemy")
	if nodes.is_empty():
		finish(kind)
		return
	enemy = nodes[0] as Enemy
	check(enemy.kind == kind and enemy.hp == (40 if kind == "rider" else 36), "kind / HP registration")
	check(absf(enemy.global_position.y) < 0.15 and enemy.global_position.z == 0, "spawn on floor and hero plane")
	if "--enemy-preview" in OS.get_cmdline_user_args():
		enemy.global_position.x = pl.global_position.x + 3
		enemy._part2_ai.state = "tell" if kind == "rider" else "exposed"
		enemy._part2_ai.timer = 100
		enemy._model.visible = true
		if kind == "burrower":
			enemy._part2_ai.mound.visible = false
			enemy._model.position.y = 0
		enemy.set_physics_process(false)
		return # --shot saves the preview and exits
	if kind == "rider":
		await ridertest()
	else:
		await burrowertest()
	finish(kind)

func until_state(want: String, seconds := 8.0) -> bool:
	var elapsed := 0.0
	while elapsed < seconds and enemy._part2_ai.state != want:
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
	return enemy._part2_ai.state == want

func wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout

func ray_damage(from: Vector3, to: Vector3, damage := 7) -> Object:
	var q := PhysicsRayQueryParameters3D.create(from, to, 4)
	var hit := pl.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		check(false, "weapon ray missed enemy")
		return null
	var collider: Object = hit.collider
	collider.take_damage(damage)
	return collider

func ridertest() -> void:
	var ai = enemy._part2_ai
	check(await until_state("tell"), "rider must approach and telegraph")
	var start := enemy.global_position
	var initial_hp := enemy.hp
	# Front shield, using the same ray mask and damage call as Player._weapon.
	var front := enemy.global_position + Vector3(ai.facing * 4, 0.45, 0)
	pl.global_position.x = front.x
	ray_damage(front, enemy.global_position + Vector3(0, 0.45, 0))
	check(enemy.hp == initial_hp, "front shot must ricochet")
	# The exposed eye must win a real ray against the capsule behind it.
	var eye_from := enemy.global_position + Vector3(ai.facing * 4, 0.77, 0)
	var hit := ray_damage(eye_from, enemy.global_position + Vector3(0, 0.77, 0))
	check(hit == ai.eye and enemy.hp == initial_hp - 7, "eye shot must penetrate front defense")
	pl.global_position = enemy.global_position + Vector3(0, 0.05, 3)
	ray_damage(pl.global_position + Vector3(0, 0.4, 0), enemy.global_position + Vector3(0, 0.45, 0))
	check(enemy.hp == initial_hp - 14, "side shot must damage")
	pl.global_position = start + Vector3(ai.heading * 4, 0, 0)
	await wait_seconds(0.35)
	check(ai.state == "tell" and absf(enemy.global_position.x - start.x) < 0.05, "warning holds rider still for 0.8 seconds")
	check(await until_state("charge"), "rider charge begins")
	var hp := pl.health
	# Jump shortly before impact: the peak must cover the whole wheel, including its rear.
	await wait_seconds(0.18)
	pl.inp.jump_pressed = true
	pl.inp.jump_held = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	pl.inp.jump_pressed = false
	var charge_start := enemy.global_position.x
	await wait_seconds(0.20)
	check(absf(enemy.global_position.x - charge_start) > 1.3, "charge speed approximately 7.5 m/s")
	check(await until_state("turn", 3), "rider stops and turns after passing")
	check(pl.health == hp, "well-timed real jump must avoid damage")
	check(absf(enemy.global_position.x - start.x) <= 14.2, "charge range bounded")
	initial_hp = enemy.hp
	enemy.take_damage(3)
	check(enemy.hp == initial_hp - 3, "turning rider vulnerable")
	pl.inp.jump_held = false
	await wait_seconds(0.7)
	check(ai.state == "rest", "0.6 second turn ends")
	# A grounded target must receive exactly one 18 damage impact on the next pass.
	pl.global_position = enemy.global_position + Vector3(ai.facing * 4, 0.05 - enemy.global_position.y, 0)
	pl.velocity = Vector3.ZERO
	pl._hurt_cd = 0
	hp = pl.health
	check(await until_state("charge", 5), "rider repeats attack after cooldown")
	check(await until_state("turn", 3), "second charge completes")
	check(pl.health == hp - 18, "grounded collision deals exactly 18 damage")
	# Miss into empty space: commit the heading and stop after fourteen metres.
	pl.global_position.x = enemy.global_position.x + ai.facing * 8
	check(await until_state("tell", 5), "range test warning")
	var committed: float = ai.heading
	pl.global_position.x = enemy.global_position.x + committed * 20
	check(await until_state("charge", 2), "range test charge")
	check(await until_state("turn", 3), "empty charge stops")
	check(ai.distance >= 13.9 and ai.distance <= 14.2, "empty charge covers at most fourteen metres")
	# Solid scenery stops the wheel, without damaging a hero through the wall.
	pl.global_position.x = enemy.global_position.x + committed * 8
	check(await until_state("tell", 5), "wall test warning")
	var wall := Solid.make(enemy.global_position + Vector3(ai.heading * 2.5, 1, 0), Vector3(0.6, 2, 4))
	main.add_child(wall)
	check(await until_state("charge", 2), "wall test charge")
	hp = pl.health
	check(await until_state("turn", 2), "wall stops charge")
	check(ai.distance < 3 and pl.health == hp, "solid cover blocks charge and impact")
	await _death_check()

func burrowertest() -> void:
	var ai = enemy._part2_ai
	check(enemy.collision_layer == 0 and not enemy._model.visible, "buried model hidden and absent from weapon rays")
	enemy.take_damage(7)
	check(enemy.hp == 36, "buried burrower invulnerable")
	check(await until_state("tell"), "mound approaches player")
	var warning_x := enemy.global_position.x
	check(ai.ring.visible, "visible eruption warning")
	await wait_seconds(0.6)
	check(ai.state == "tell" and absf(enemy.global_position.x - warning_x) < 0.05, "one-second warning stays at committed position")
	enemy.take_damage(7)
	check(enemy.hp == 36, "telegraph still invulnerable")
	var hp := pl.health
	check(await until_state("exposed", 2), "burrower emerges")
	await wait_seconds(0.32)
	check(enemy._model.visible and enemy.collision_layer == 4, "emerged body visible and shootable")
	check(pl.health == hp - 12, "eruption deals exactly 12 damage")
	ray_damage(enemy.global_position + Vector3(4, 0.55, 0), enemy.global_position + Vector3(0, 0.55, 0))
	check(enemy.hp == 29, "exposed body takes ray damage")
	await wait_seconds(1)
	check(ai.state == "exposed", "two-second vulnerability window")
	check(await until_state("buried", 2), "burrower dives back underground")
	enemy.take_damage(7)
	check(enemy.hp == 29 and not enemy._model.visible and enemy.collision_layer == 0, "dived body invulnerable again")
	# Both sides receive the same lunge; stepping away during the tell avoids it.
	for i in 3:
		check(await until_state("tell", 6), "repeat warning %d" % i)
		pl.global_position.x = enemy.global_position.x + (1.0 if i == 0 else (-1.0 if i == 1 else 3.5))
		pl._hurt_cd = 0
		hp = pl.health
		check(await until_state("exposed", 2), "repeat eruption %d" % i)
		await wait_seconds(0.4)
		check(pl.health == hp - (12 if i < 2 else 0), "symmetric eruption damage / warning dodge %d" % i)
		check(enemy.global_position.y >= -0.02 and enemy.global_position.y < 0.15, "body remains on floor")
		check(await until_state("buried", 4), "repeat dive %d" % i)
	# Kill during the real exposed window; common Enemy death must count only once.
	check(await until_state("exposed", 6), "last emergence")
	await _death_check()

func _death_check() -> void:
	var kills: int = Game.kills
	enemy.take_damage(100)
	enemy.take_damage(100)
	check(enemy.dead and not enemy.is_in_group("enemy"), "common death clears enemy group")
	check(Game.kills == kills + 1, "death counted exactly once")
	await wait_seconds(14)      # the ragdoll death (style D) lies on the floor for a while before the corpse is recycled
	check(not is_instance_valid(enemy), "common death FX and recycling finish")

func finish(kind: String) -> void:
	print(kind.to_upper() + "TEST ", "OK" if failures.is_empty() else "FAIL: " + "; ".join(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
