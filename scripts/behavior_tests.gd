class_name BehaviorTests
extends Node
# Playtest-behaviour checks (branch fixes/playtest-behavior). Run: godot --headless --path . -- --skipintro --behaviortest=<name>
# Scenarios: carry (neighbours carrying barricade junk), milan (uncle Milan's street talk with his Tripo body), more are added per issue. Cinematic scenarios use the real clock (no Engine.time_scale):
# MilanScene / UvScene wait on wall-clock timers. --bshot=<dir> saves screenshots (needs a window, not --headless).

var main: Node
var fails: Array[String] = []
var done := false      # set by the last line of a scenario: a script error in the middle of one must not read as a pass
var _shot_dir := ""

func run(m: Node, scenario: String) -> void:
	main = m
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bshot="):
			_shot_dir = a.substr(8)
	await get_tree().process_frame
	if scenario.contains("="):
		scenario = scenario.get_slice("=", 0)
	var fn := "_t_" + scenario
	if not has_method(fn):
		fails.append("unknown scenario %s" % scenario)
	else:
		await call(fn)
	_finish(scenario)

func _finish(scenario: String) -> void:
	var tag := "BEHAVIORTEST[%s]" % scenario
	if not done and not fails.has("unknown scenario %s" % scenario):
		fails.append("the scenario did not run to its end (script error?)")
	if fails.is_empty():
		print(tag, " OK")
	else:
		for f in fails:
			print(tag, " FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails.append(msg)

func shot(name: String) -> void:
	if _shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, name])

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

# ---------------------------------------------------------------- #2 neighbours carrying barricade junk

func _t_carry() -> void:
	await wait(1.0)
	var level: Level = main.level
	var player: Player = main.player
	check(level.sites.size() > 0, "no barricade sites")
	var site: BarricadeSite = null
	for s in level.sites:
		if absf(s.site_x - player.global_position.x) < 120.0 and level.nearest_door(s.site_x) != s.site_x:
			site = s
			break
	if site == null:
		site = level.sites[0]
	player.global_position = Vector3(site.site_x - 10.0, 0.05, 0.0)
	main.cam.snap()
	main.spawner.active = false
	site.start_t = 0.0
	var samples := 0
	var carrying_max := 0.0
	var empty_max := 0.0
	var held_ok := 0
	var held_bad := 0
	var last := {}
	var shot_done := false
	var placed_before := site._placed
	var t := 0.0
	var first_drop := -1.0
	while t < 40.0 and not site.complete:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		for c in site._carriers:
			if not is_instance_valid(c):
				continue
			var id: int = c.get_instance_id()
			if not last.has(id):
				last[id] = [c.position, t]
			elif t - float(last[id][1]) >= 0.3:      # speed over 0.3 s windows: single frames are too noisy
				var v: float = (c.position - (last[id][0] as Vector3)).length() / (t - float(last[id][1]))
				if c.has_meta("junk") and is_instance_valid(c.get_meta("junk")):
					carrying_max = maxf(carrying_max, v)
				else:
					empty_max = maxf(empty_max, v)
				last[id] = [c.position, t]
			if c.has_meta("junk"):
				var junk: Node3D = c.get_meta("junk")
				var model: Node3D = c.get_meta("model")
				# Check imported hand geometry against the item's actual grips.
				var pose: CarrierPose = c.get_meta("pose")
				if is_instance_valid(junk) and model.is_ancestor_of(junk):
					var contact := pose.arms.size() == 2 or model.has_meta("carry_anchor")      # pre-posed Tripo body: its fists are part of the mesh
					for arm in pose.arms:
						if pose.kind == "bucket" and arm.side < 0: continue
						var expected := junk.transform * pose.grips[arm.grip]
						var hand: Vector3 = model.to_local(arm.node.to_global(arm.hand))
						if hand.distance_to(expected) > .06: contact = false
					if contact: held_ok += 1
					else: held_bad += 1
					samples += 1
					if not shot_done and t > 2.0 and absf(c.position.x - site.site_x) < 6.0 and absf(c.position.z - 0.6) < 0.2:
						shot_done = true
						player.global_position = Vector3(c.position.x - 2.5, 0.05, 0.0)
						main.cam.distance = 6.0
						main.cam.snap()
						await shot("carry")
		if first_drop < 0.0 and site._placed > placed_before:
			first_drop = t
	print("CARRY samples=%d held_ok=%d held_bad=%d carrying_max=%.2f m/s empty_max=%.2f m/s placed=%d/%d at t=%.1fs complete=%s first_drop=%.1fs" % [samples, held_ok, held_bad, carrying_max, empty_max, site._placed, BarricadeSite.SLOTS.size(), t, site.complete, first_drop])
	check(samples > 20, "no carrier with a load was observed")
	check(held_bad == 0, "%d samples where the load was not at the hands" % held_bad)
	check(carrying_max <= 1.95, "carrying speed %.2f m/s is too fast" % carrying_max)
	check(empty_max <= 3.0, "empty-handed speed %.2f m/s too fast" % empty_max)
	check(site._placed >= 3, "only %d pieces placed in %.0fs" % [site._placed, t])
	# phase 2 while somebody is still on the street: nobody is left floating, every slot ends with a piece
	level.activate_phase2(true)
	await wait(6.0)
	var left := 0
	for c in site._carriers:
		if is_instance_valid(c):
			left += 1
	check(left == 0, "%d carriers still standing about after phase 2" % left)
	for i in BarricadeSite.SLOTS.size():
		check(site._pieces[i] != null, "slot %d has no piece after phase 2" % i)
	done = true

# ---------------------------------------------------------------- part-2 helpers

func begin_part2(at_x: float, with_director := false) -> void:
	await wait(0.5)
	main.player.god = true
	main.player.locked = false
	main.spawner.active = false
	main.level.activate_phase2(true)      # part 2 starts long after the first minute: the part-1 countdown must not own the objective line
	main.begin_part2()
	var frame_b := at_x >= Part2.JUNCTION_X
	Part2.set_frame_b(frame_b)
	main.cam.turn_finished = frame_b
	main.player.global_position = Vector3(Part2.world_x(at_x), 0.05, 0.0)
	main.cam.snap()
	while main.director._next < main.director._encs.size() and float(main.director._encs[main.director._next].x) < at_x:
		main.director._next += 1      # a jump into the zone skips the fights behind the hero
	main.director.set_physics_process(with_director)      # the fights are the Director's own tests: here the actors are on their own
	await wait(0.5)

func walk_hero_to(x: float) -> void:
	var frame_b := x >= Part2.JUNCTION_X
	Part2.set_frame_b(frame_b)
	main.cam.turn_finished = frame_b
	main.player.global_position = Vector3(Part2.world_x(x), 0.05, 0.0)
	main.cam.snap()

# ---------------------------------------------------------------- #4 the granny and the carpet-beaten alien

func _t_granny() -> void:
	await begin_part2(1060.0)
	var cast: Part2Cast = main.get_node("Part2Cast")
	var granny := cast.actors.get("granny") as StageActor
	check(granny != null, "the granny is not a live actor")
	if granny == null:
		return
	var start := granny.global_position
	walk_hero_to(1086.0)
	var t := 0.0
	var beat_seen := false
	var carried := false
	var shot_beat := false
	var shot_carry := false
	var farthest := 0.0
	var life: Node = null
	for n in Part2.root.find_children("EstateLife", "Node3D", true, false):
		life = n
	while t < 60.0 and is_instance_valid(granny):
		await get_tree().process_frame
		t += get_process_delta_time()
		if not is_instance_valid(granny):
			break
		farthest = maxf(farthest, granny.global_position.distance_to(start))
		var alien: Node = null
		for c in life.get_children():
			if String(c.name).begins_with("runner"):
				alien = c
		if alien == null:
			for c in granny.model.get_children():
				if String(c.name).begins_with("runner"):
					alien = c
		if alien and granny.model.is_ancestor_of(alien):
			carried = true
			if not shot_carry and granny.global_position.distance_to(start) > 3.0:
				shot_carry = true
				await shot("granny_carry")
				if not is_instance_valid(granny):
					break
		if granny._near and abs(granny._angles[0]) > 2.0:
			beat_seen = true
			if not shot_beat:
				shot_beat = true
				await shot("granny_beat")
	print("GRANNY t=%.1fs beat_seen=%s carried=%s farthest=%.1fm freed=%s" % [t, beat_seen, carried, farthest, not is_instance_valid(granny)])
	check(beat_seen, "the granny never raised the beater")
	check(carried, "the alien was never carried by the granny")
	check(farthest > 6.0, "the granny did not walk away (%.1f m)" % farthest)
	check(not is_instance_valid(granny), "the granny is still standing about after %.0fs" % t)
	check(not cast.actors.has("granny"), "the cast still lists the granny")
	var leftover := 0
	for c in life.get_children():
		if String(c.name).begins_with("runner"):
			leftover += 1
	check(leftover == 0, "the beaten alien is still hanging on the rack")
	done = true

# ---------------------------------------------------------------- #6 the staged actors of the estate and the industrial zone are alive

func _t_industry() -> void:
	await begin_part2(1150.0)
	var cast: Part2Cast = main.get_node("Part2Cast")
	for role in ["hubacek", "guard", "kuba", "novotny", "gate_alien"]:
		check(cast.actors.has(role), "no live actor for %s" % role)
	var alien := cast.actors.get("gate_alien") as StageActor
	var guard := cast.actors.get("guard") as StageActor
	walk_hero_to(1168.0)
	var start := alien.position
	var min_x := start.x
	var max_x := start.x
	var guard_arm_up := false
	var pockets := false
	var t := 0.0
	var shot_done := false
	while t < 24.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		min_x = minf(min_x, alien.position.x)
		max_x = maxf(max_x, alien.position.x)
		if guard._angles[0] > 1.5:
			guard_arm_up = true
		if alien._angles[0] > 0.3 and alien._angles[1] > 0.3 and alien.busy == false:
			pockets = true
		if not shot_done and guard._angles[0] > 1.8:
			shot_done = true
			await shot("gate_guard")
	print("GATE alien x range %.2f..%.2f guard_stop=%s pockets=%s" % [min_x, max_x, guard_arm_up, pockets])
	check(start.x - min_x > 1.5, "the alien never walked up to the barrier")
	check(max_x - start.x > 1.0, "the alien never backed away from the barrier")
	check(guard_arm_up, "the guard never raised his hand")
	# the watchman and the electrician: every captioned witness gestures and the idle ones keep breathing
	var novotny := cast.actors.get("novotny") as StageActor
	walk_hero_to(1280.0)
	await wait(0.3)
	Game.say("Novotný: Já je nepustil. Já jen nechal.", 3.0)
	await wait(0.2)
	check(novotny.speaking > 1.0, "the watchman does not speak when his line is shown")
	await wait(3.5)
	var lo := 1e9
	var hi := -1e9
	for i in 120:
		await get_tree().process_frame
		lo = minf(lo, novotny.model.position.y)
		hi = maxf(hi, novotny.model.position.y)
	check(hi - lo > 0.003, "the watchman does not even breathe (%.4f)" % (hi - lo))
	done = true

# every staged actor of the whole route moves when the hero is near (nobody is inert by accident)
func _t_inert() -> void:
	await begin_part2(1010.0)
	var cast: Part2Cast = main.get_node("Part2Cast")
	var stills: Array[String] = []
	for role in cast.actors:
		var a := cast.actors[role] as StageActor
		if not is_instance_valid(a):
			continue
		walk_hero_to(Part2.route_x(a.global_position.x) - 6.0)
		await wait(0.3)
		var lo := 1e9
		var hi := -1e9
		var head_lo := 1e9
		var head_hi := -1e9
		for i in 150:
			await get_tree().process_frame
			lo = minf(lo, a.model.position.y)
			hi = maxf(hi, a.model.position.y)
			var hd := a.model.get_node_or_null("Head") as Node3D
			if hd:
				head_lo = minf(head_lo, hd.rotation.y)
				head_hi = maxf(head_hi, hd.rotation.y)
		var moved := (hi - lo > 0.003) or (head_hi - head_lo > 0.01)
		print("INERT ", role, " breathing=%.4f head=%.3f" % [hi - lo, head_hi - head_lo])
		if not moved:
			stills.append(role)
	check(cast.actors.size() >= 7, "only %d live actors in the cast" % cast.actors.size())
	check(stills.is_empty(), "inert actors: %s" % [stills])
	done = true

# ---------------------------------------------------------------- #8 hunter Hajný and #9 Boženka fire in support, with a telegraphed target

func _spawn_enemies(kind: String, route_x: float, count: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in count:
		var e := Enemy.new()
		e.setup(kind)
		e.position = Vector3(Part2.world_x(route_x + i * 2.0), 2.0 if kind == "drone" else 0.05, 0.0)
		main.add_child(e)
		out.append(e)
	return out

func _shooter_scenario(role: String, hero_x: float, enemy_x: float, shooter: StageShooter, shot_name: String) -> bool:
	var cast: Part2Cast = main.get_node("Part2Cast")
	var actor := cast.actors.get(role) as StageActor
	check(actor != null and shooter != null, "%s has no shooter" % role)
	if actor == null or shooter == null:
		return false
	walk_hero_to(hero_x)
	main.player.god = true
	main.player.set_gun(false)      # the hero does not help: every kill below is the support fire's
	var enemies := _spawn_enemies("runner", enemy_x, 3)
	for e in enemies:
		e._speed_mul = 0.05      # they stand about: the test is about the shooter's aim, not about the aliens' march
	var telegraph_seen := false
	var mark_seen := false
	var aimed := false
	var t := 0.0
	var shot_done := false
	while t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if shooter.state == "telegraph":
			telegraph_seen = true
			mark_seen = mark_seen or is_instance_valid(shooter._mark)
			aimed = aimed or actor.gun_visible_now()
			if not shot_done and t > 0.2:
				shot_done = true
				await shot(shot_name)
		var alive := 0
		for e in enemies:
			if is_instance_valid(e) and not e.dead:
				alive += 1
		if alive == 0:
			break
	var alive_end := 0
	var hp_remaining := 0
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			alive_end += 1
			hp_remaining += e.hp
			print("SURVIVOR hp=%d at %s actor at %s" % [e.hp, e.global_position, actor.global_position])
	print("SHOOTER %s shots=%d hits=%d telegraph=%s mark=%s aimed=%s alive_end=%d t=%.1fs" % [role, shooter.shots, shooter.hits, telegraph_seen, mark_seen, aimed, alive_end, t])
	check(shooter.shots >= 3, "%s fired only %d shots" % [role, shooter.shots])
	check(shooter.hits >= 2, "%s scored only %d hits" % [role, shooter.hits])
	check(telegraph_seen and mark_seen, "%s never showed a marked target before shooting" % role)
	check(aimed, "%s never raised a gun" % role)
	check(hp_remaining < 3 * 24, "support fire did not damage the staged runners")
	# Support helps the player; knockback can push slow test enemies out of range.
	# It need not clear an entire wave without the player.
	main.player.set_gun(true)
	return true

func _t_hunter() -> void:
	await begin_part2(1630.0)
	var cast: Part2Cast = main.get_node("Part2Cast")
	print("HUNTER erased baked triangles: ", cast.erased_hunter)
	var ok = await _shooter_scenario("hunter", 1658.0, 1676.0, cast.hunter_fire, "hunter_fire")
	done = ok == true

func _t_bozenka() -> void:
	await begin_part2(1790.0)
	var cast: Part2Cast = main.get_node("Part2Cast")
	print("BOZENKA erased baked triangles: ", cast.erased_bozenka)
	var ok = await _shooter_scenario("bozenka", 1806.0, 1822.0, cast.bozenka_fire, "bozenka_fire")
	done = ok == true

# ---------------------------------------------------------------- #3 the Committee moves (real clock: UvScene waits on wall-clock timers)

# ---------------------------------------------------------------- uncle Milan: the Tripo body plays the street talk

func _t_milan() -> void:
	await wait(0.5)
	main.spawner.active = false
	main.player.god = true
	var level: Level = main.level
	if not is_instance_valid(level.milan):      # --skipintro already removed him: stand him on the street again
		level.milan = Npc.new()
		level.milan.setup("milan", false, "stand", -1)
		level.add_child(level.milan)
	await wait(0.3)
	var body := level.milan.get_node_or_null("MilanTripo") as Node3D
	check(body != null and body.has_meta("tripo_character"), "Milan is not the pre-posed Tripo body")
	check(body != null and body.get_node_or_null("LegL") != null and body.get_node_or_null("LegR") != null, "Milan has no leg pivots")
	var talk := MilanScene.new()
	main.add_child(talk)
	var state := {"running": true}      # a lambda captures locals by value: share a dictionary
	talk.tree_exited.connect(func(): state.running = false)
	talk.play(main.player, main.cam, level)
	var i := 0
	var t0 := Time.get_ticks_msec()
	while state.running and Time.get_ticks_msec() - t0 < 40000:
		await wait(0.5)
		await shot("milan_%02d" % i)
		i += 1
	check(not state.running, "the street talk did not end")
	done = true

func _t_uv() -> void:
	await wait(0.5)
	main.spawner.active = false
	main.player.god = true
	var cutscene := UvScene.new()
	main.add_child(cutscene)
	cutscene.play(main.player, main.cam, main.hud)
	await wait(0.3)
	var com: UvCommittee = cutscene._committee
	check(com != null and com.officials.size() == 3, "the committee has no three animated officials")
	var yaw_lo := {}
	var yaw_hi := {}
	var arm_up := {}
	var stood := {}
	var flinch_max := 0.0
	var chair_down_early := false
	var chair_up_later := false
	var wrote := false
	var t0 := Time.get_ticks_msec()
	var shot_times := [2.0, 20.0, 30.0, 52.0]
	var shots_taken := 0
	var started_standing := false
	while is_instance_valid(cutscene) and (Time.get_ticks_msec() - t0) < 120000:
		await get_tree().process_frame
		if not is_instance_valid(cutscene):
			break
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		for kind in com.officials:
			var o: UvCommittee.Official = com.officials[kind]
			if not is_instance_valid(o.head) or not is_instance_valid(o.arm_l) or not is_instance_valid(o.body):
				continue      # the room is being freed under the black card
			yaw_lo[kind] = minf(yaw_lo.get(kind, 9.0), o.head.rotation.y)
			yaw_hi[kind] = maxf(yaw_hi.get(kind, -9.0), o.head.rotation.y)
			if o.arm_l.rotation.x < -0.7 or o.arm_r.rotation.x < -0.7:
				arm_up[kind] = true
			if o.stand > 0.9:
				stood[kind] = stood.get(kind, 0) + 1
			if kind != "chair":
				flinch_max = maxf(flinch_max, absf(o.body.rotation.z))
			if o.typing > 0.5 and absf(o.arm_l.rotation.x) > 0.01:
				wrote = true
		var chair: UvCommittee.Official = com.officials.get("chair")
		if chair and is_instance_valid(chair.head) and t > 8.0 and t < 14.0 and chair.head.rotation.x > 0.3:
			chair_down_early = true
		if chair and is_instance_valid(chair.head) and t > 30.0 and chair.head.rotation.x < 0.2:
			chair_up_later = true
		if t > 0.5 and not started_standing:
			started_standing = true
		if shots_taken < shot_times.size() and t >= shot_times[shots_taken]:
			await shot("uv_%d" % int(shot_times[shots_taken]))
			shots_taken += 1
	var secs := float(Time.get_ticks_msec() - t0) / 1000.0
	print("UV played %.1fs yaw ranges: %s arm_up=%s stood=%s flinch_max=%.3f wrote=%s chair_down_early=%s chair_up_later=%s" % [secs, [yaw_lo, yaw_hi], arm_up.keys(), stood.keys(), flinch_max, wrote, chair_down_early, chair_up_later])
	for kind in ["chair", "secretary", "writer"]:
		check(yaw_hi.get(kind, 0.0) - yaw_lo.get(kind, 0.0) > 0.3, "%s never turns his head" % kind)
		check(stood.has(kind), "%s never stands up" % kind)
	check(arm_up.has("secretary") and arm_up.has("chair") and arm_up.has("writer"), "gestures: arms up for %s" % [arm_up.keys()])
	check(flinch_max > 0.03, "nobody flinches at the blast (%.3f)" % flinch_max)
	check(wrote, "nobody types or writes")
	check(chair_down_early and chair_up_later, "the chairman does not first read his papers and then look up")
	check(not main.player.locked, "the hero stayed locked after the scene")
	check(main.hud._objective.text.contains("Najdi JZD"), "no new objective after the scene")
	check(secs > 40.0 and secs < 110.0, "scene length %.1fs" % secs)
	done = true

# the briefing can still be skipped (Enter / Space) and ends at the same place
func _t_uvskip() -> void:
	await wait(0.5)
	main.spawner.active = false
	main.player.god = true
	var cutscene := UvScene.new()
	main.add_child(cutscene)
	cutscene.play(main.player, main.cam, main.hud)
	await wait(6.0)
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.pressed = true
	Input.parse_input_event(ev)
	cutscene._input(ev)
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(cutscene) and (Time.get_ticks_msec() - t0) < 15000:
		await get_tree().process_frame
	var secs := float(Time.get_ticks_msec() - t0) / 1000.0
	print("UVSKIP ended %.1fs after Enter" % secs)
	check(not is_instance_valid(cutscene), "the briefing did not end after Enter")
	check(secs < 8.0, "skipping took %.1fs" % secs)
	check(not main.player.locked, "the hero stayed locked after skipping")
	check(main.player.has_gun, "no carbine after skipping")
	check(main.hud._objective.text.contains("Najdi JZD"), "no objective after skipping")
	done = true

# ---------------------------------------------------------------- #5 the first clue is introduced: the oddity is named, E examines it, the folder and the next lead follow

func _t_clue() -> void:
	await begin_part2(1080.0)
	var ev: Part2Evidence = main.evidence
	var said: Array[String] = []
	var on_caption := func(text: String, _s: float): said.append(text)
	Game.caption.connect(on_caption)
	var hints: Array[String] = []
	var hint_label: Label = main.hud._hint
	# walking up to the can in the car: Kája names the oddity once
	walk_hero_to(1090.0)
	await wait(0.6)
	var teased := said.filter(func(t): return t.begins_with("Kája: Auto promáčknuté"))
	check(teased.size() == 1, "Kája did not point out the dented car (said: %s)" % [said])
	check(hint_label.text.contains("E –") and hint_label.modulate.a > 0.5, "the key is not explained (hint '%s')" % hint_label.text)
	var mark := main.level.find_child("ClueMark_d1", true, false) as Label3D
	check(mark != null and mark.visible, "no '?' marker over the clue")
	# the prompt names the thing
	walk_hero_to(1099.0)
	await wait(0.3)
	var prompt := ""
	for it in main.level.interactables:
		if it.id == "clue_d1":
			prompt = (it.label as Label3D).text
	check(prompt == "[E] Prohlédnout konev", "prompt is '%s'" % prompt)
	# walking away and back must not repeat the comment
	walk_hero_to(1070.0)
	await wait(0.3)
	walk_hero_to(1095.0)
	await wait(0.6)
	check(said.filter(func(t): return t.begins_with("Kája: Auto promáčknuté")).size() == 1, "the comment repeated")
	# E: found, objective moves on, the folder holds the entry
	walk_hero_to(1100.0)
	await wait(0.2)
	var objective_before: String = main.hud._objective.text
	ev.interact({"id": "clue_d1"})
	await wait(0.3)
	check("d1" in ev.found, "d1 was not collected")
	check(main.hud._objective.text != objective_before and main.hud._objective.text.contains("továrny"), "the next lead is not the objective ('%s')" % main.hud._objective.text)
	check(ev._folder.text.contains("D1 – Konev"), "the folder does not hold the entry ('%s')" % ev._folder.text)
	check(hint_label.text.contains("Tab"), "the folder / Tab is not explained after the first find")
	check(not mark.visible, "the '?' stays over a collected clue")
	var journal := ev._journal_text()
	print("JOURNAL\n", journal)
	check(journal.contains("D1 – Konev") and journal.contains("D2 – ???") and journal.contains("průmyslová zóna"), "the folder view lacks the entry or the blanks")
	Game.caption.disconnect(on_caption)
	done = true

# ---------------------------------------------------------------- #7 the power nodes say what they are and answer every hit

func _lit(b: AbductionBeam) -> int:
	var n := 0
	for c in b._cells:
		if c.energy > 0.5:
			n += 1
	return n

func _t_nodes() -> void:
	await begin_part2(1835.0)
	var pieces := main.get_node("Part2Setpieces") as Part2Setpieces
	var f := pieces.finale
	f.set_physics_process(false)
	pieces.set_physics_process(false)
	var hint_label: Label = main.hud._hint
	walk_hero_to(1845.0)
	var n0 := f.nodes[0]
	var n1 := f.nodes[1]
	check(n0._node_label.text.contains("ŠTÍT") and n1._node_label.text.contains("ŠTÍT"), "before the stage the nodes are not marked as shielded ('%s')" % n0._node_label.text)
	check(not n0._marker.visible and _lit(n0) == 0, "an inactive node shows a marker or lit cells")
	f.start()
	check(hint_label.text.contains("UZEL") and hint_label.text.contains("3 zásahy"), "the finale does not explain the nodes ('%s')" % hint_label.text)
	f._begin_stage(0)
	await wait(0.2)
	check(n0._node_label.text == "NAPÁJECÍ UZEL", "the target node is not named ('%s')" % n0._node_label.text)
	check(n0._marker.visible and not n1._marker.visible, "only the target node carries the arrow")
	check(_lit(n0) == 3, "target node shows %d cells" % _lit(n0))
	await shot("node_target")
	# a shot at a shielded node is deflected with a message, and costs nothing
	var texts_before := main.get_children().filter(func(c): return c is Label3D).size()
	n1.take_damage(14)
	check(n1.hp == AbductionBeam.NODE_HP, "the shielded node took damage")
	var shield_text := false
	for c in main.get_children():
		if c is Label3D and (c as Label3D).text.contains("ŠTÍT"):
			shield_text = true
	check(shield_text, "no message when the shield deflects a shot")
	# three hits: cells 3 -> 2 -> 1 -> 0, flash, floating text, the beam gets weaker, then the shutdown
	var seen_lit: Array[int] = []
	var flash_seen := false
	for i in 3:
		n0.take_damage(14)
		flash_seen = flash_seen or n0._flash > 0.5
		seen_lit.append(_lit(n0))
		await wait(0.15)
	print("NODES cells after each hit: ", seen_lit)
	check(seen_lit == [2, 1, 0], "cells after the hits: %s" % [seen_lit])
	check(flash_seen, "the node does not flash when hit")
	check(n0.hp == 0 and n0._node_label.text == "VYPNUTO", "the node does not read as switched off")
	var feedback := false
	for c in main.get_children():
		if c is Label3D and ((c as Label3D).text.contains("VYPNUTO") or (c as Label3D).text.contains("ZÁSAH")):
			feedback = true
	check(feedback, "no floating feedback text")
	await wait(0.4)
	check(n0._core.energy == 0.0 and n0.node_visual.scale.is_equal_approx(Vector3.ONE), "a disabled node keeps glowing after its final hit flash")
	await shot("node_off")
	done = true

# ---------------------------------------------------------------- #10 the resolution follows from the clues the player really holds

func _t_ending() -> void:
	await begin_part2(1835.0)
	var pieces := main.get_node("Part2Setpieces") as Part2Setpieces
	var f := pieces.finale
	f.set_physics_process(false)
	pieces.set_physics_process(false)
	var ev: Part2Evidence = main.evidence
	# the Committee's edit by the number of clues, exactly the design table
	check(f.report_edit(0) == "Dobytek vyslán na zahraniční stáž. Plán splněn." and f.report_edit(2) == f.report_edit(0), "0-2 clues: wrong edit")
	check(f.report_edit(3).begins_with("Zaznamenán mimořádný pohyb dobytka směrem vzhůru") and f.report_edit(4) == f.report_edit(3), "3-4 clues: wrong edit")
	check(f.report_edit(5) == "Dobytek odvezen mimozemskou technikou.", "5 clues: wrong edit")
	# the conclusion lists only what the folder holds
	ev.found.assign([])
	check(f.recap_text().contains("Důkazy jsem minul"), "no clue: no honest admission ('%s')" % f.recap_text())
	ev.found.assign(["d2", "d4"])
	var r := f.recap_text()
	check(r.contains("elektroměr") and r.contains("fotka") and not r.contains("konev") and not r.contains("spálený"), "recap does not match the folder: %s" % r)
	# recognition at the reveal: the latest clue speaks
	var said: Array[String] = []
	var on_caption := func(text: String, _s: float): said.append(text)
	Game.caption.connect(on_caption)
	f.state = JzdFinale.State.REVEAL
	f._recognition_line()
	check(said.size() == 1 and said[0].contains("fotky"), "reveal recognition ignores the photo: %s" % [said])
	said.clear()
	ev.found.assign([])
	f._recognition_line()
	check(said.size() == 1 and said[0].contains("zahraniční stáž"), "no clue: wrong reveal line: %s" % [said])
	# a full run with four clues in the folder, skipped with Enter after the first lines
	ev.found.assign(["d1", "d2", "d3", "d4"])
	said.clear()
	f.state = JzdFinale.State.FIGHT
	f.rescue()
	check(main.hud._objective.text.contains("zachráněny"), "the rescue still asks the player to destroy the nodes")
	var t0 := Time.get_ticks_msec()
	var cards: Array[String] = []
	var skipped := false
	var scenic_shot := false
	var cloud_shot := false
	while f.state != JzdFinale.State.DONE and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
		var secs := float(Time.get_ticks_msec() - t0) / 1000.0
		if not scenic_shot and secs > 10.0:
			scenic_shot = true
			await shot("ending_scene")
		if not cloud_shot and secs > 18.0:
			cloud_shot = true
			await shot("ending_clouds")
		if not skipped and secs > 12.0 and not OS.get_cmdline_user_args().has("--ending-full"):
			skipped = true
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			f._input(key)
		if main.hud._card_label != null and is_instance_valid(main.hud._card_label):
			var text: String = main.hud._card_label.text
			if text != "" and (cards.is_empty() or cards[-1] != text) and text.length() > 40:
				cards.append(text)
		if secs > 20.0 and cards.size() > 0 and cards[-1].contains("ZPRÁVA") and not (shot_taken):
			shot_taken = true
			await shot("ending_report")
	var secs_total := float(Time.get_ticks_msec() - t0) / 1000.0
	await wait(5.0)      # the last card is typed out after the state has changed
	if main.hud._card_label != null and is_instance_valid(main.hud._card_label):
		cards.append(main.hud._card_label.text)
	Game.caption.disconnect(on_caption)
	print("ENDING finished after %.1fs, %d captions, last card:\n%s" % [secs_total, said.size(), cards[-1] if not cards.is_empty() else ""])
	check(f.state == JzdFinale.State.DONE and Game.state == Game.State.WIN, "the ending did not complete (state %d)" % f.state)
	check(secs_total < 60.0, "the skipped ending still took %.0fs" % secs_total)
	check("d5" in ev.found and ev.found.size() == 5, "D5 was not written down at the end (%s)" % [ev.found])
	var all := "\n".join(cards)
	check(all.contains("ZPRÁVA PRO ÚV") and all.contains("Dobytek odvezen mimozemskou technikou") and all.contains("Pak ji upravíme"), "the report card lacks the 5/5 edit: %s" % all)
	check(all.contains("KONEC") and all.contains("D5 [x]") and all.contains("odemkla"), "the ending card lacks the folder summary / unlock")
	check(said.any(func(t): return t.contains("elektroměr") and t.contains("konev")), "the conclusion does not cite the clues")
	check(not main.player.locked, "the hero is still locked after the ending")
	done = true

var shot_taken := false
