class_name BehaviorTests
extends Node
# Playtest-behaviour checks (branch fixes/playtest-behavior). Run: godot --headless --path . -- --skipintro --behaviortest=<name>
# Scenarios: carry (neighbours carrying barricade junk), more are added per issue. Cinematic scenarios use the real clock (no Engine.time_scale):
# MilanScene / UvScene wait on wall-clock timers. --bshot=<dir> saves screenshots (needs a window, not --headless).

var main: Node
var fails: Array[String] = []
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
				# attached: the load is a descendant of the carrier's model, and within arm's reach (<1 m) of his chest
				if is_instance_valid(junk) and model.is_ancestor_of(junk):
					var d := junk.global_position.distance_to(model.global_position + Vector3(0, 1.1, 0))
					if d < 1.0:
						held_ok += 1
					else:
						held_bad += 1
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
	check(carrying_max <= 1.6, "carrying speed %.2f m/s is too fast" % carrying_max)
	check(empty_max <= 2.5, "empty-handed speed %.2f m/s too fast" % empty_max)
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
