extends Node
# Dev: the save system end to end (the menus are checked by hand and by screenshots).
#   godot --headless --path . -- --savetest --save-on --save-dir=<dir> --skipintro --start=fields --nospawn   writes saves, then
#   godot --headless --path . -- --savetest-load --load-slot=2 --save-dir=<dir>                               loads one back and checks where the hero stands.
# Both print SAVETEST ... OK / FAIL and quit.

var fails: Array[String] = []

func _check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)

func run(main: Node) -> void:
	await get_tree().create_timer(2.0).timeout
	var rx := Part2.route_x(main.player.global_position.x)
	_check(Save.progress.get("stage", "") == "fields", "autosave stage at the start: %s" % [Save.progress])
	_check(Save.read(Save.AUTO).get("stage", "") == "fields", "slot 0 written: %s" % [Save.read(Save.AUTO)])
	_check(FileAccess.file_exists(Save.dir + "/slot_0.json"), "slot_0.json exists")
	var part: String = main.skip_to_next_part()      # F5 moves the hero to the forest
	await get_tree().create_timer(1.5).timeout
	_check(part == "forest", "F5 to forest, got %s" % part)
	_check(Save.read(Save.AUTO).get("stage", "") == "forest", "autosave follows to the forest: %s" % [Save.read(Save.AUTO)])
	main.player.global_position.x += 20.0
	_check(Save.write(2), "manual write")
	var d: Dictionary = Save.read(2)
	_check(d.get("stage", "") == "forest" and d.has("x") and absf(float(d.x) - Part2.route_x(main.player.global_position.x)) < 0.2, "slot 2 holds the exact x: %s" % [d])
	_check(d.get("hero", {}).get("weapon", "") == main.player.weapon_id and not d.get("hero", {}).get("owned", []).is_empty(), "hero stored: %s" % [d.get("hero")])
	# A save that cannot be read is ignored instead of crashing the menu.
	var f := FileAccess.open(Save.dir + "/slot_3.json", FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	_check(Save.read(3).is_empty(), "corrupt slot ignored")
	f = FileAccess.open(Save.dir + "/slot_1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 99, "stage": "forest"}))
	f.close()
	_check(Save.read(1).is_empty(), "newer version ignored")
	# every stage must be one `--start=` accepts
	for st in Save.STAGES:
		var id: String = st.id
		var known: bool = main.START_PARTS.has(id) or id in ["uv", "let", "pristani"] or main.START_ALIASES.values().has(id) or Part3Story.SPOTS.has(id) or Part4Story.SPOTS.has(id)
		_check(known, "stage %s is not a --start= name" % id)
	for id in main.START_PARTS:
		_check(Save.stage_index(id) >= 0, "START_PARTS %s missing from Save.STAGES" % id)
	for id in Part3Story.SPOTS:
		_check(Save.stage_index(id) >= 0, "Part3 spot %s missing from Save.STAGES" % id)
	for id in Part4Story.SPOTS:
		_check(Save.stage_index(id) >= 0, "Part4 spot %s missing from Save.STAGES" % id)
	for z in Part2.ZONES:
		_check(Save.stage_index(z.id) >= 0, "zone %s missing from Save.STAGES" % z.id)
	print("SAVETEST ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails), "  (x=%.1f)" % rx)
	get_tree().quit(0 if fails.is_empty() else 1)

func run_load(main: Node) -> void:
	var want := Save.read(int(_slot_arg()))
	await get_tree().create_timer(6.0).timeout
	var part := int(Save.stage_info(String(want.get("stage", ""))).get("part", 0))
	var rx: float = main.player.global_position.x if part == 1 else Part2.route_x(main.player.global_position.x)
	var expect_x := float(want.get("x", main.START_PARTS.get(want.get("stage", ""), rx)))
	_check(Game.part2 == (part >= 2), "part 2 flag %s for part %d" % [Game.part2, part])
	_check(main.current_stage() == want.get("stage", "?"), "stage %s, expected %s" % [main.current_stage(), want.get("stage")])
	_check(absf(rx - expect_x) < 3.0, "x %.1f, expected %.1f" % [rx, expect_x])
	_check(Save.pending.is_empty(), "pending consumed")
	_check(Save.in_game and Save.progress.get("stage", "") == want.get("stage", "?"), "run state carried: %s" % [Save.progress])
	_check(main.player.weapon_id == want.get("hero", {}).get("weapon", ""), "weapon %s" % main.player.weapon_id)
	print("SAVETEST-LOAD ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails), "  (stage=%s x=%.1f)" % [main.current_stage(), rx])
	get_tree().quit(0 if fails.is_empty() else 1)

# Load a save, die there and check the respawn: the hero comes back at (or after) the saved spot and no fight behind the save starts again.
#   godot --headless --path . -- --savetest-death --load-slot=N --save-dir=<dir>
func run_death(main: Node) -> void:
	var want := Save.read(int(_slot_arg()))
	await get_tree().create_timer(6.0).timeout
	var stage := String(want.get("stage", ""))
	var spot: Variant = Part3Story.SPOTS.get(stage, Part4Story.SPOTS.get(stage, null))
	var save_x := float(want.get("x", spot if spot != null else Part2.route_x(main.player.global_position.x)))
	var started: Array = []
	main.director.started.connect(func(enc: Dictionary): started.append(enc))
	var count: int = main.checkpoints.respawns
	main.player.god = false
	main.player.invulnerable = false
	main.player._hurt_cd = 0.0
	main.player.take_damage(9999)
	var t := 0.0
	while main.checkpoints.respawns == count and t < 10.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check(main.checkpoints.respawns == count + 1, "no respawn after death")
	await get_tree().create_timer(3.0).timeout
	var rx := Part2.route_x(main.player.global_position.x)
	_check(rx >= save_x - 40.0, "respawn at x %.1f, far behind the save at %.1f" % [rx, save_x])
	for enc in started:
		_check(float(enc.x) >= save_x - 1.0, "fight %s at x %.1f behind the save (%.1f) started again" % [enc.get("id", "?"), float(enc.x), save_x])
	print("SAVETEST-DEATH ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails), "  (stage=%s save_x=%.1f respawn_x=%.1f fights=%d)" % [stage, save_x, rx, started.size()])
	get_tree().quit(0 if fails.is_empty() else 1)

func _slot_arg() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--load-slot="):
			return a.trim_prefix("--load-slot=")
	return "0"

# Windowed (needs a renderer): opens the pause menu, takes pictures of it, saves through it and closes it again.
#   godot --path . -- --savetest-pause=<out dir> --save-on --save-dir=<dir> --skipintro --start=sidliste --nospawn
func run_pause(main: Node, out: String) -> void:
	await get_tree().create_timer(2.5).timeout
	Pause.open()
	await get_tree().create_timer(0.6, true, false, true).timeout
	_check(get_tree().paused and Engine.time_scale == 0.0, "game paused")
	var x0: float = main.player.global_position.x
	get_viewport().get_texture().get_image().save_png(out + "/pause_main.png")
	Pause._open_save()
	await get_tree().create_timer(0.6, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(out + "/pause_save.png")
	_check(Pause._menu != null and Pause._menu.in_sub_view(), "save slots open")
	_check(Save.write(1), "write slot 1 through the pause")
	_check(FileAccess.file_exists(Save.thumb_path(1)), "thumbnail written")
	Pause._menu.pop()
	Pause._menu.confirm("Zpět do hlavního menu? Postup od posledního uložení se ztratí.", "Do hlavního menu", func(): pass)
	await get_tree().create_timer(0.6, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png(out + "/pause_confirm.png")
	Pause._menu.pop()
	Pause._menu.push(SettingsPanel.new(), "Nastavení", 640.0)
	await get_tree().create_timer(0.6, true, false, true).timeout
	Pause.close()
	await get_tree().create_timer(0.3, true, false, true).timeout
	_check(not get_tree().paused and Engine.time_scale == 1.0, "game resumed")
	_check(absf(main.player.global_position.x - x0) < 0.5, "hero did not move while paused")
	print("SAVETEST-PAUSE ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
