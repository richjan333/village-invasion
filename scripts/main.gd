extends Node3D
# Level 1 "Soumrak nad vesnicí": wires up level, hero, camera, horde, HUD and the intro.
# Dev flags (after `--`): --skipintro, --autoplay, --selftest, --shot=file.png[,--shot-delay=s]

var level: Level
var player: Player
var cam: Camera3D
var spawner: Spawner
var hud: Hud
var story: Story
var phases: Phases
var _zone := -1
var _door_block: StaticBody3D
var _picked_up := false
var _uv_scene_started := false
var _args := OS.get_cmdline_user_args()

# The editor's "Vesnice" dock (addons/village_editor) asks for a start at some metre: no intro, the hero stands there. One run only.
func _editor_play_from() -> void:
	const PATH := "user://editor_play_from.cfg"
	if not OS.has_feature("editor") or not FileAccess.file_exists(PATH):
		return
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		_args.append("--skipintro")
		_args.append("--start-x=%s" % cf.get_value("play", "x", 0.0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

# `-- --start=<part>` begins at the start of one part of the game (no intro, hero armed). `--start=list` prints the names. Part 1 = metres of the village,
# part 2 = the Part2.ZONES ids; "uv" starts the Committee scene right away. Other dev flags still combine with it.
const START_PARTS := {
	"ulice": 2.0, "rodinne": 6.0, "sidliste": Level.ES_START, "stara": 215.0 + Level.EX + Level.ES, "tuzex": 300.0 + Level.EX + Level.ES,
	"sidliste2": 348.0 + Level.EX + Level.ES, "okraj": 390.0 + Level.EX + Level.ES, "namesti": Level.SQ_X0 - 14.0,
}
const START_ALIASES := {"za-uv": "estate", "prumysl": "industry", "pole": "fields", "les": "forest", "jzd": "jzd"}

# Returns true when this scene is being left right away (another scene, or --start=list quits): _ready must not build the village then.
func _apply_start() -> bool:
	var part := _opt("--start=")
	if part == "" or part == "dum":
		return false
	var p2 := String(START_ALIASES.get(part, part))
	if part == "let":      # part 3: the flight is its own scene
		get_tree().change_scene_to_file.call_deferred(Part3Story.FLIGHT_SCENE)
		return true
	if part == "pristani":      # part 4: the landing at the farm is its own scene
		get_tree().change_scene_to_file.call_deferred(Part4Story.LANDING_SCENE)
		return true
	if part == "list" or not (START_PARTS.has(part) or part == "uv" or p2 in ["estate", "industry", "fields", "forest", "jzd"] or Part3Story.SPOTS.has(part) or Part4Story.SPOTS.has(part)):
		print("--start= dum | ", " | ".join(START_PARTS.keys()), " | uv | za-uv | prumysl | pole | les | jzd | ", " | ".join(Part3Story.SPOTS.keys()), " | let | ", " | ".join(Part4Story.SPOTS.keys()), " | pristani")
		if part != "list":
			push_error("unknown --start=%s" % part)
		get_tree().quit(0 if part == "list" else 1)
		return true
	_args.append("--skipintro")
	if START_PARTS.has(part):
		_args.append("--start-x=%s" % START_PARTS[part])
	elif part == "uv":
		_args.append("--clip-win")
	elif Part3Story.SPOTS.has(part):
		_args.append("--part3=%s" % part)
	elif Part4Story.SPOTS.has(part):
		_args.append("--part4=%s" % part)
	else:
		_args.append("--part2=%s" % p2)
	return false

# F5 (scripts/cheats.gd): skip to the start of the next part, in the order of `--start=list`.
const SKIP_STAGES := ["dum", "ulice", "rodinne", "sidliste", "stara", "tuzex", "sidliste2", "okraj", "namesti", "uv", "estate", "industry", "fields", "forest", "jzd",
	"zetor", "les3", "pole3", "letiste"]

func _skip_stage_now() -> int:
	if Game.part2:
		return SKIP_STAGES.find(Part2.zone_id(Part2.route_x(player.global_position.x)))
	if _uv_scene_started:
		return SKIP_STAGES.find("uv")
	var x := player.global_position.x
	var now := 0
	for i in SKIP_STAGES.size():
		if START_PARTS.has(SKIP_STAGES[i]) and x >= float(START_PARTS[SKIP_STAGES[i]]) - 0.5:
			now = i
	return now

# The part F5 would go to ("" = none) and whether it builds a part of the world on the way (then F5 goes under the loading screen).
func peek_next_part() -> String:
	if _uv_scene_started and not Game.part2:
		return ""
	var next := _skip_stage_now() + 1
	return SKIP_STAGES[next] if next < SKIP_STAGES.size() else ""

func skip_is_heavy(part: String) -> bool:
	if START_PARTS.has(part) or part == "uv":
		return false
	return not Game.part2 or (Part3Story.SPOTS.has(part) and not Game.part3)

# Returns the name of the part the hero was moved to ("" when there is no next part right now).
func skip_to_next_part() -> String:
	if _uv_scene_started and not Game.part2:
		return ""      # the Committee briefing is playing
	var next := _skip_stage_now() + 1
	if next >= SKIP_STAGES.size():
		return ""
	var part: String = SKIP_STAGES[next]
	if Game.state == Game.State.INTRO:      # the intro and the house are skipped like with --skipintro
		_pickup_gun(true)
		story.skip()
		player.locked = false
	if START_PARTS.has(part):
		player.set_inside(false)
		cheats.teleport_to(float(START_PARTS[part]))
	elif part == "uv":
		player.set_inside(false)
		player.set_arena(true)
		arena.debug_finish_fight()
		player.global_position = Vector3(Square.DOOR.x, 1.3, Square.DOOR.z + 1.0)
		cam.snap()
	elif Part3Story.SPOTS.has(part):      # part 3 continues the route behind the farm
		if not Game.part2:
			begin_part2()
		begin_part3(part)
	else:
		if not Game.part2:
			begin_part2()
		for z in Part2.ZONES:
			if z.id == part:
				Part2.set_frame_b(float(z.x0) >= Part2.JUNCTION_X)
				cam.turn_finished = Part2.frame_b
				player.velocity = Vector3.ZERO
				player.global_position.x = Part2.world_x(float(z.x0) + 4.0)
				cam.snap()
				director.skip_to(Part2.route_x(player.global_position.x))      # a jump into a zone skips the fights behind the hero
				checkpoints.last_position = Vector3(player.global_position.x, 0.05, 0.0)      # and a death brings him back here, not to the start of part 2
	return part

# ------------------------------------------------------------------ save games (scripts/save_game.gd, the menus in scripts/ui/)

# The stage the hero stands in, named like `--start=` (see Save.STAGES); "dum" while the story is still in the house.
func current_stage() -> String:
	var x := player.global_position.x
	if Part4Story.active and part4 != null:
		return _last_spot(Part4Story.SPOTS, Part2.route_x(x), "talir")
	if Game.part3:
		return _last_spot(Part3Story.SPOTS, Part2.route_x(x), "bozenka")
	if Game.part2:
		var z := Part2.zone_id(Part2.route_x(x))
		return z if Save.stage_index(z) >= 0 else "estate"
	if _uv_scene_started:
		return "uv"
	var now := "dum"
	for id in START_PARTS:
		if x >= float(START_PARTS[id]) - 0.5 and (now == "dum" or float(START_PARTS[id]) > float(START_PARTS[now])):
			now = id
	return now

func _last_spot(spots: Dictionary, rx: float, fallback: String) -> String:
	var best := fallback
	var best_x := -INF
	for id in spots:
		if rx >= float(spots[id]) - 4.0 and float(spots[id]) > best_x:
			best = id
			best_x = float(spots[id])
	return best

func _hero_x() -> float:
	return player.global_position.x if not Game.part2 else Part2.route_x(player.global_position.x)

var _save_t := 0.0

# A new part reached: the autosave. (Rests save through Part2Checkpoints.activated.)
func _save_tick(delta: float) -> void:
	_save_t += delta
	if _save_t < 0.5 or not Save.in_game:
		return
	_save_t = 0.0
	if Game.state != Game.State.PLAY or player.dead or player.locked:
		return
	var st := current_stage()
	if st != "dum" and Save.stage_index(st) > Save.stage_index(String(Save.progress.get("stage", ""))):
		_save_collect_run()
		Save.checkpoint(st)

func _on_rest_saved(id: String) -> void:
	_save_collect_run()
	for cp in Part2Checkpoints.CHECKPOINTS:
		if cp.id == id:
			Save.checkpoint(id, cp.x, String(cp.name))

func _save_collect_run() -> void:
	Save.hero = {"weapon": player.weapon_id, "owned": player.owned.duplicate()}
	Save.run = {"clues": evidence.found.duplicate() if evidence != null else Save.run.get("clues", []), "kills": Game.kills, "alien": AlienScript.learned}

# Before every write: the weapons, the clues and (a manual save) the exact spot, unless a fight, a cutscene or a death makes the last point safer.
func _save_collect() -> void:
	if player == null or not is_instance_valid(player):
		return
	_save_collect_run()
	Save.spot_is_live = false
	if Game.state != Game.State.PLAY or player.dead or player.locked or player.riding or (director != null and director.is_fighting()):
		return
	var st := current_stage()
	if st != "dum":
		Save.note_progress(st, _hero_x())
		Save.spot_is_live = String(Save.progress.get("stage", "")) == st

# After a load: the weapons, clues and counters of the save, once the hero stands at the loaded spot.
func _save_restore() -> void:
	if Save.pending.is_empty():
		return
	var d := Save.take_state()
	var stage_part := int(Save.stage_info(String(d.stage)).get("part", 1))
	var t := 0.0
	while t < 8.0 and (Game.state != Game.State.PLAY or (stage_part >= 2 and evidence == null)):
		await get_tree().create_timer(0.25).timeout
		t += 0.25
	if player == null or not is_instance_valid(player):
		return
	var hero: Dictionary = d.get("hero", {})
	var carried: Array = hero.get("owned", [])
	for id in carried:
		if not player.owned.has(id):
			player.equip_weapon(String(id))
	if player.owned.has(hero.get("weapon", "")) and player.weapon_id != hero.get("weapon", ""):
		player.equip_weapon(String(hero.weapon))
	Game.kills = int(d.get("kills", 0))
	if String(d.get("alien", "")) != "":      # the letters of the crew's script learned in part 4 (side quest „Slabikář“)
		AlienScript.learned = ""
		AlienScript.learn(String(d.alien))
		if part4 != null and part4.primer != null:
			part4.primer.sync(level)
	if evidence != null:
		for c in d.get("clues", []):
			if not String(c) in evidence.found:
				evidence.found.append(String(c))
		evidence._refresh_folder()
	# A save from a rest or a plain stretch of road: a death brings the hero back to the saved spot (the rests of part 2 and the spots of parts 3-4
	# set their own points only when the hero reaches them, so after a load the last point would still be the start of part 2).
	if Game.part2 and checkpoints != null and d.has("x") and Part2.route_x(player.global_position.x) > Part2.route_x(checkpoints.last_position.x):
		checkpoints.last_position = Vector3(player.global_position.x, 0.05, 0.0)

# Dev: `godot --headless --path . -- --skiptest` presses F5 through every part and checks where the hero ends up.
func _skiptest() -> void:
	await get_tree().create_timer(0.5).timeout
	var fails: Array[String] = []
	var seen: Array[String] = []
	for i in SKIP_STAGES.size() + 2:
		var part := skip_to_next_part()
		if part == "uv":      # the Committee briefing plays; let it run (or skip it) until part 2 starts
			if player.global_position.distance_to(Vector3(Square.DOOR.x, 1.3, Square.DOOR.z + 1.0)) > 1.0:
				fails.append("uv: hero not at the Committee door")
			var t := 0.0
			while not Game.part2 and t < 120.0:
				await get_tree().create_timer(0.5).timeout
				t += 0.5
			if not Game.part2:
				fails.append("uv: the briefing never started part 2")
				break
			seen.append(part)
			seen.append("estate")      # the briefing ends at the start of the estate behind the Committee
			continue
		await get_tree().process_frame
		if part == "":
			break
		seen.append(part)
		var expect := float(START_PARTS[part]) if START_PARTS.has(part) else Part2.world_x(float(Part2.ZONES[SKIP_STAGES.find(part) - SKIP_STAGES.find("estate")].x0) + 4.0)
		if absf(player.global_position.x - expect) > 1.0:
			fails.append("%s: x %.1f, expected %.1f" % [part, player.global_position.x, expect])
		if _skip_stage_now() != SKIP_STAGES.find(part):
			fails.append("%s: stage detected as %d" % [part, _skip_stage_now()])
	if seen != SKIP_STAGES.slice(1):
		fails.append("visited %s" % [seen])
	print("SKIPTEST ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev shortcuts that only rewrite the argument list, so the existing flags do the work:
#   --jzd=<gate|yard|window|finale|node1..3|end|act1..3>  skip the intro, start part 2 at that spot of the farm (ZoneJzd.STAGES);
#       node1..3 / end also pick the finale stage (--finale=), unless one is given
#   --jzdv2 builds the grey-box tower of the JZD v2 design (t1..t4 / leap of --jzd= do so too; --at-y=<m> sets the starting height)
#   --finale=<stage2|stage3|rescue>  with the hero on the farm: skip the earlier stages / jump to the rescue and epilogue
#   --clues=d1,d2,d3  mark those part-2 clues as found (the recap and the Committee's edit depend on them)
# Combine with --god --infammo for walk-throughs; the exact x of any zone is still --part2=<zone> --shot-x=N.
func _expand_dev_presets() -> void:
	JzdTower.active = _flag("--jzdv2") or _flag("--jzdclimbtest")
	if _flag("--jzdclimbtest"):
		_args.append("--skipintro")
	var jzd := _opt("--jzd=")
	if jzd == "":
		return
	var x := ZoneJzd.stage_x(jzd)
	if x < 0.0:
		push_warning("--jzd=%s: unknown spot, use one of %s" % [jzd, ", ".join(ZoneJzd.STAGES.keys())])
		return
	_args.append("--skipintro")
	if _opt("--part2=") == "":
		_args.append("--part2=jzd")
	if _opt("--shot-x=") == "":
		_args.append("--shot-x=%s" % x)
	if ZoneJzd.stage_y(jzd) > 0.0:      # a spot on the v2 tower: build it and stand on the right floor
		JzdTower.active = true
		_args.append("--at-y=%s" % (ZoneJzd.stage_y(jzd) + 0.1))
	if _opt("--finale=") == "":
		if jzd.begins_with("node") and jzd.length() == 5:
			_args.append("--finale=stage%s" % jzd[4])
		elif jzd == "end":
			_args.append("--finale=rescue")

func _flag(name: String) -> bool:
	return name in _args

func _opt(prefix: String) -> String:
	for a in _args:
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return ""

func _ready() -> void:
	_editor_play_from()
	for a in Save.start_args():      # a loaded save: the same flags as --start= (scripts/save_game.gd)
		_args.append(a)
	if _apply_start():
		Save.take_state()      # the flight / landing scenes need no restore here
		return

	_expand_dev_presets()
	var death_arg := _opt("--deathstyle=").to_upper()
	if death_arg in ["A", "D"]:
		Enemy.death_style = death_arg
	if _opt("--viewbaked=") != "":
		_view_baked(_opt("--viewbaked="))
		return
	Game.reset()
	AlienScript.learned = ""      # a new run, a reload: the save restore (_save_restore) brings back what was learned
	Sfx.stop_loop("siren")
	Sfx.stop_loop("music")
	Env.build(self)
	SkyLife.attach(self, get_node_or_null("LateSun") as DirectionalLight3D)
	level = Level.new()
	add_child(level)
	Level.use_scenery = not (_flag("--codeworld") or _flag("--bake-scenery"))
	level.build()
	VisualWorld.attach(level)
	get_viewport().use_taa = true
	if _flag("--bake-scenery"):
		get_tree().quit(0 if level.bake_scenery(_flag("--force")) == OK else 1)
		return
	if _flag("--organize-scenery"):
		get_tree().quit(0 if await level.organize_scenery() == OK else 1)
		return
	if _flag("--bake"):
		_bake()
		return
	player = Player.new()
	player.position = Vector3(-11.6, 1.05, 0)
	add_child(player)
	cam = Camera3D.new()
	cam.set_script(load("res://scripts/camera_rig.gd"))
	add_child(cam)
	cam.target = player
	cam.snap()
	spawner = Spawner.new()
	spawner.player = player
	spawner.level = level
	spawner.camera = cam
	add_child(spawner)
	hud = Hud.new()
	add_child(hud)
	hud.bind(player)
	if _flag("--nohud"):      # dev: clean screenshots (the menu picture)
		hud.visible = false
	# The graphics profile renders directly without a full-screen CRT pass.
	_add_door_block()
	arena = Arena.new()
	arena.player = player
	arena.level = level
	arena.hud = hud
	arena.spawner = spawner
	arena.finished.connect(_play_uv_scene)
	add_child(arena)
	cheats = Cheats.new()
	cheats.player = player
	cheats.level = level
	cheats.spawner = spawner
	cheats.arena = arena
	cheats.cam = cam
	add_child(cheats)
	if _flag("--god"):
		player.god = true
	if _flag("--infammo"):
		player.inf_ammo = true
	if _flag("--nospawn"):
		spawner.active = false
	phases = Phases.new()
	phases.level = level
	phases.hud = hud
	add_child(phases)
	story = Story.new()
	add_child(story)
	story.setup(level, player, cam, hud)
	if not _flag("--nomall"):      # the optional side mission inside the department store (scripts/mall/)
		mall_mission = MallMission.new()
		mall_mission.name = "MallMission"
		add_child(mall_mission)
		mall_mission.setup(level, player, cam, spawner, hud)
		if _opt("--mall-test=") != "":
			mall_mission.dev_test.call_deferred(_opt("--mall-test="))
		if _opt("--mall-view=") != "":
			mall_mission.dev_view.call_deferred(_opt("--mall-view="))
	if not _flag("--nomilan"):
		milan_rescue = MilanRescue.new()
		milan_rescue.name = "MilanRescue"
		add_child(milan_rescue)
		milan_rescue.setup(level, player, cam, spawner, hud)
		if _opt("--milan-test=") != "":
			milan_rescue.dev_test.call_deferred(_opt("--milan-test="))
	_vb_car = VbCar.new()
	_vb_car.name = "VbCar"
	add_child(_vb_car)
	_vb_car.setup(level, player, VB_CAR_X)
	story.gun_found.connect(_pickup_gun)
	story.door_opened.connect(func(): if is_instance_valid(_door_block): _door_block.queue_free())
	story.finished.connect(_start_play)
	player.died.connect(func(): spawner.active = false)
	if not _flag("--noambience"): add_child(Ambience.new())      # zone-driven ambient bed + accents (scripts/ambience.gd)
	Save.collector = _save_collect
	_save_restore.call_deferred()
	if _flag("--skipintro") or _flag("--autoplay") or _flag("--selftest") or _flag("--uvtest") or _opt("--uvshot=") != "":
		_skip_intro()
	else:
		_run_intro()
	if _flag("--phase2") or _flag("--autoplay") or _flag("--selftest") or _flag("--shot-cover"):
		level.activate_phase2(true)
	if _flag("--autoplay"):
		var bot := Bot.new()
		bot.player = player
		add_child(bot)
		player.bot = true
	if _opt("--shot=") != "":
		_shot.call_deferred()
	if _opt("--audit=") != "":
		AuditScene.run(get_tree(), _opt("--audit="), _flag("--audit-mats"), _flag("--audit-look"))
	if _opt("--audit-overlap=") != "" or _flag("--audit-overlap"):
		AuditOverlap.run(get_tree(), _opt("--audit-overlap="))
	if _opt("--audit-house=") != "" or _flag("--audit-house"):      # dev: furniture of Kája's house that grows into each other / the stairs / the lane (scripts/dev/audit_house.gd)
		AuditHouse.run(get_tree(), _opt("--audit-house="))
	if _opt("--audit-ray=") != "":
		AuditScene.ray(get_tree(), _opt("--audit-ray="))
	if _opt("--closeups=") != "":      # dev: close-up shots of named models, see scripts/dev/closeup_shots.gd
		CloseupShots.run(get_tree(), _opt("--closeups="), _opt("--closeup-out=") if _opt("--closeup-out=") != "" else "/tmp/closeups",
			float(_opt("--closeup-dist=")) if _opt("--closeup-dist=") != "" else 1.7, float(_opt("--closeup-side=")) if _opt("--closeup-side=") != "" else 0.0, _flag("--closeup-hud"))
	if _flag("--audit-texts") or _opt("--audit-texts=") != "":
		AuditScene.texts(get_tree(), float(_opt("--audit-texts=")) if _opt("--audit-texts=") != "" else 0.3)
	if _flag("--selftest"):
		_selftest.call_deferred()
	if _flag("--uvtest"):
		_uvtest.call_deferred()
	if _opt("--start-x=") != "" or _flag("--clip-exit") or _flag("--clip-milan") or _flag("--clip-win"):
		_clip.call_deferred()
	if _opt("--uvshot=") != "":
		_uvshot.call_deferred()
	if _flag("--hometest"):
		_hometest.call_deferred()
	if _flag("--arenatest"):
		_arenatest.call_deferred()
	if _opt("--demoshots=") != "":
		_demoshots.call_deferred()
	if _opt("--demodeath=") != "":
		_demodeath.call_deferred()
	if _opt("--democrowd=") != "":
		_democrowd.call_deferred()
	if _flag("--perftest"):
		_perftest.call_deferred()
	if _flag("--cardtest"):
		var ct: Node = load("res://scripts/dev/card_test.gd").new()
		add_child(ct)
		ct.run.call_deferred(self)
	if _opt("--pondprobe") != "":
		var pp: Node = load("res://scripts/dev/pond_probe.gd").new()
		add_child(pp)
		pp.run.call_deferred(self)
	if _opt("--fpsprobe") != "" or _flag("--fpsprobe"):      # dev: frame time standing vs. walking (scripts/dev/fps_probe.gd)
		var probe: Node = load("res://scripts/dev/fps_probe.gd").new()
		add_child(probe)
		probe.run.call_deferred(self)
	if _opt("--part2=") != "" or _flag("--part2"):      # dev: jump straight into part 2, e.g. --part2=fields (estate | industry | fields | forest | jzd)
		_dev_part2.call_deferred()
	# Part-2 ground enemy tests live with their owned implementation.
	if _flag("--ridertest") or _flag("--burrowertest"):
		var tests = load("res://scripts/part2/enemies/enemy_tests.gd").new()
		add_child(tests)
		tests.run.call_deferred(self, "rider" if _flag("--ridertest") else "burrower")
	if _opt("--part3=") != "":      # dev: part 3 at a spot, e.g. --part3=vez (see Part3Story.SPOTS); --start= sets it
		_dev_part3.call_deferred()
	if _opt("--part4=") != "" or Part4Story.pending != "":      # dev / the flight's landing: part 4 inside the ship at a spot (see Part4Story.SPOTS)
		_dev_part4.call_deferred()
	if _flag("--part3test"):
		var p3: Node = load("res://scripts/part3/part3_tests.gd").new()
		add_child(p3)
		p3.run.call_deferred(self)
	if _flag("--part4test"):
		var p4t: Node = load("res://scripts/part4/part4_tests.gd").new()
		add_child(p4t)
		p4t.run.call_deferred(self)
	if _flag("--savetest") or _flag("--savetest-load") or _flag("--savetest-death"):
		var st: Node = load("res://scripts/dev/save_tests.gd").new()
		add_child(st)
		(st.run_death if _flag("--savetest-death") else st.run_load if _flag("--savetest-load") else st.run).call_deferred(self)
	if _opt("--savetest-pause=") != "":
		var sp: Node = load("res://scripts/dev/save_tests.gd").new()
		add_child(sp)
		sp.run_pause.call_deferred(self, _opt("--savetest-pause="))
	if _flag("--skiptest"):
		_skiptest.call_deferred()
	if _flag("--turntest"):
		_turntest.call_deferred()
	if _opt("--shot-turn=") != "" and _opt("--part2=") == "" and not _flag("--part2"):
		_dev_part2.call_deferred()
	if _flag("--beamtest") or _flag("--finaletest"):
		var tests = load("res://scripts/part2/abduction_tests.gd").new()
		add_child(tests)
		tests.run.call_deferred(self, _flag("--finaletest"))
	if _flag("--part2test"):
		_part2test.call_deferred()
	if _flag("--gagtest"):
		_gagtest.call_deferred()
	if _flag("--crowdtest"):
		_crowdtest.call_deferred()
	if _flag("--barricadetest"):
		_barricadetest.call_deferred()
	if _flag("--covertest"):
		_covertest.call_deferred()
	if _flag("--navtest"):
		_navtest.call_deferred()
	if _flag("--deathtest"):
		_deathtest.call_deferred()
	if _flag("--emergetest"):
		_emergetest.call_deferred()
	if _flag("--npcshow"):
		_npcshow.call_deferred()
	if _flag("--runnershow"):
		_runnershow.call_deferred()
	if _flag("--pantrytest"):
		PantryMission.dev_test.call_deferred(self)
	if _flag("--boxtest"):
		NeighborMissions.dev_box_test.call_deferred(self)
	if _flag("--cattest"):
		CatMission.dev_test.call_deferred(self)
	if _flag("--primertest"):
		AlienPrimer.dev_test.call_deferred(self)
	if _flag("--bolttest"):
		_bolttest.call_deferred()
	if _opt("--tour=") != "":
		_tour.call_deferred()
	if _flag("--movementtest"):
		_walktest.call_deferred()
	if _flag("--jzdclimbtest"):
		var jclimb = load("res://scripts/part2/zones/jzd_tower_test.gd").new()
		add_child(jclimb)
		jclimb.run.call_deferred(self)
	if _flag("--climbtest"):
		var climb = load("res://scripts/part2/zones/industry_climb_test.gd").new()
		add_child(climb)
		climb.run.call_deferred(self)
	if _flag("--walktest"):
		var walk = load("res://scripts/part2/part2_walktest.gd").new()
		add_child(walk)
		walk.run.call_deferred(self)
	if _opt("--cycle=") != "":
		_cycle.call_deferred()
	if _flag("--phasetest"):
		_phasetest.call_deferred()
	if _flag("--introtest"):
		_introtest.call_deferred()
	if _flag("--exittest"):
		_exittest.call_deferred()
	if _opt("--behaviortest=") != "":      # playtest-behaviour scenarios, see scripts/behavior_tests.gd
		var bt := BehaviorTests.new()
		add_child(bt)
		bt.run.call_deferred(self, _opt("--behaviortest="))

# Dev: `godot --headless --path . -- --bake` writes the generated world (environment + level) to res://scenes/world_baked.scn, a scene you can open
# and edit in the Godot editor. The running game still builds its level from scripts/level.gd; the baked scene is a snapshot for looking at and
# editing the layout (it does not feed back into the game).
# Dev: `-- --viewbaked=out.png` loads scenes/world_baked.scn, looks through its PreviewCamera and saves a screenshot (checks the baked scene).
func _view_baked(out_png: String) -> void:
	var inst := (load("res://scenes/world_baked.scn") as PackedScene).instantiate()
	add_child(inst)
	var pc := inst.get_node_or_null("PreviewCamera") as Camera3D
	if pc:
		pc.current = true
	await get_tree().create_timer(2.5).timeout
	get_viewport().get_texture().get_image().save_png(out_png)
	get_tree().quit()

func _bake() -> void:
	var world := Node3D.new()
	world.name = "World"
	for c in get_children():
		if c is WorldEnvironment or c is DirectionalLight3D or c == level:
			remove_child(c)
			world.add_child(c)
	level.name = "Level"
	var cam_node := Camera3D.new()
	cam_node.name = "PreviewCamera"
	cam_node.fov = 52.0
	cam_node.position = Vector3(60.0, 4.6, 17.0)
	cam_node.rotation_degrees = Vector3(-3.0, 0.0, 0.0)
	world.add_child(cam_node)
	var stack: Array = [world]
	var count := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			c.owner = world
			count += 1
			stack.append(c)
	var ps := PackedScene.new()
	var err := ps.pack(world)
	if err == OK:
		err = ResourceSaver.save(ps, "res://scenes/world_baked.scn")
	print("BAKE nodes=", count, " err=", err)
	level.set_process(false)
	get_tree().quit(0 if err == OK else 1)

func _add_crt() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/crt.gdshader")
	rect.material = m
	layer.add_child(rect)
	add_child(layer)

func _add_door_block() -> void:
	_door_block = StaticBody3D.new()
	_door_block.collision_layer = 1
	_door_block.position = Vector3(-0.6, 2, 0)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.4, 4, 3)
	cs.shape = b
	_door_block.add_child(cs)
	add_child(_door_block)

# ------------------------------------------------------------------ intro

func _skip_intro() -> void:
	player.position = Vector3(2.0, 0.05, 0)
	cam.snap()
	_pickup_gun(true)
	story.skip()

func _run_intro() -> void:
	story.begin()

var _vb_car: VbCar
var mall_mission: MallMission      # the optional side mission inside the department store
var milan_rescue: MilanRescue      # the optional side quest of part 1: save uncle Milan at the second side street
const VB_CAR_X := 560.0      # the patrol car with the pistol: a good way into the housing estate, well before the Committee

func _start_play() -> void:
	if Game.state != Game.State.INTRO:
		return
	Game.set_state(Game.State.PLAY)
	spawner.active = not _flag("--nospawn")
	if not _flag("--skipintro") and not _flag("--autoplay") and not _flag("--selftest"):
		Game.say("Vetřelci! Musím se probít až ke konci obce!", 4.0)
		hud.set_objective("Dojdi na konec obce – na ÚV")
		hud.show_hint(controls_hint(), 10.0)
	elif Save.in_game:      # C1: a run from Kapitoly or a load skips the intro, and with it the only word about the controls
		hud.show_hint.call_deferred(controls_hint(), 9.0)
	Sfx.start_loop("music", -15.0)
	Sfx.set_loop_volume("siren", -22.0)

func controls_hint() -> String:
	if not Input.get_connected_joypads().is_empty():
		return "Pravá páka – mířit   RT – střílet   X – přebít   Y / LB – krýt se za barikádou   nahoru na kříži – zbraň   Start – pauza"
	return "Myš – mířit a střílet   R – přebít   C – krýt se za barikádou (střelba tě vykloní, C + směr = přeběh ke krytu)   Esc – pauza a menu"

func _pickup_gun(silent := false) -> void:
	if _picked_up:
		return
	_picked_up = true
	player.set_gun(true)
	if level.gun_node:
		level.gun_node.visible = false
	if silent and is_instance_valid(_door_block):
		_door_block.queue_free()

# ------------------------------------------------------------------ per frame

var _calm_windows := false
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		_calm_windows = not _calm_windows
		Art.set_window_calm(_calm_windows)
		Game.say("Blikání oken: %s" % ("vypnuto" if _calm_windows else "zapnuto"), 1.6)

const P2_END_WAIT := 9.0      # seconds the end-of-part-2 card stays before part 3 starts on its own
var _p2_end_t := 0.0

func _process(delta: float) -> void:
	if player == null:      # --bake / --viewbaked have no hero
		return
	_save_tick(delta)
	if Game.state == Game.State.WIN or Game.state == Game.State.LOSE:
		var enter := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or GameInput.joy_confirm()
		if enter and has_node("Part2Setpieces") and $Part2Setpieces.retry_finale():      # a death in the JZD finale restarts the finale
			return
		var p2_done: bool = Game.state == Game.State.WIN and Game.part2 and not Game.part3 and has_node("Part2Setpieces") and $Part2Setpieces.finale.state == JzdFinale.State.DONE
		_p2_end_t = _p2_end_t + delta if p2_done else 0.0
		if p2_done and (enter or Input.is_key_pressed(KEY_SPACE) or _p2_end_t > P2_END_WAIT):
			_p2_end_t = 0.0
			begin_part3("bozenka")      # the end of part 2 goes on into part 3 (Enter / Space, or by itself after the ending card)
			return
		if not (Game.part2 and Game.state == Game.State.LOSE) and enter:      # part 2: the checkpoint system revives the hero
			if not Save.retry_from_autosave():      # a run from the menu goes on from its autosave, anything else starts the scene again
				Loading.reload_scene(current_stage())      # under the loading screen (or plain when it is off)
		return
	if Input.is_action_just_pressed("interact") and not player.locked and (Game.state == Game.State.INTRO or Game.state == Game.State.PLAY):
		var near := level.nearest_interactable()
		if near.get("id", "") == VbCar.ID:
			_vb_car.search()
		elif level.has_node("NeighborMissions") and level.get_node("NeighborMissions").interact(near):
			pass
		elif milan_rescue != null and milan_rescue.interact(near):
			pass
		elif mall_mission != null and mall_mission.interact(near):
			pass
		elif Part4Story.active and part4 != null and part4.interact(near):
			pass
		elif Game.part3 and part3 != null and part3.interact(near):
			pass
		elif Game.part2 and has_node("Part2Cast") and $Part2Cast.interact(near):
			pass
		elif Game.part2 and checkpoints != null and checkpoints.interact(near):
			pass
		elif not (Game.part2 and evidence != null and evidence.interact(near)):
			story.interact(near)
	if not _picked_up and not player.locked and player.global_position.x > -1.2 and player.global_position.y < 1.0 and _door_block and Game.state == Game.State.INTRO:
		if not _nag:
			_nag = true
			Game.say("KÁJA: Bez brokovnice ven nejdu. Kde je ta dědova flinta?!", 2.6)
			get_tree().create_timer(5.0).timeout.connect(func(): _nag = false)
	var z := level.zone_at(Part2.route_x(player.global_position.x) if Game.part2 else player.global_position.x)
	if mall_mission != null and mall_mission.interior_active():
		z = _zone      # inside the department store (a stage off the map): the zone label stays
	if z != _zone:
		_zone = z
		Game.zone_changed.emit(Level.ZONES[z].name)
		if z > 1:
			Game.say(Level.ZONES[z].name, 2.0)

var _nag := false
var arena: Arena
var cheats: Cheats
var director: Part2Director
var evidence: Part2Evidence
var checkpoints: Part2Checkpoints
var part3: Part3Story
var part4: Part4Story

func _win() -> void:
	Game.set_state(Game.State.WIN)
	spawner.active = false
	player.set_invulnerable()
	Sfx.play("win")
	Game.counting_kills = false
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e:
			e.take_damage(9999)
	Game.counting_kills = true

# The first part is over: build the road to the JZD (once), put the hero at its start in the side view and give the new objective.
func begin_part2() -> void:
	var at := Part2.begin(level)
	player.set_inside(false)
	player.equip_weapon("e58")
	if director == null:
		director = Part2Director.new()
		director.name = "Part2Director"
		add_child(director)
		director.setup(player, spawner)
		evidence = Part2Evidence.new()
		evidence.name = "Part2Evidence"
		add_child(evidence)
		evidence.setup(level, player, hud, director, cam)
	if checkpoints == null:
		checkpoints = Part2Checkpoints.new()
		add_child(checkpoints)
		checkpoints.setup(level, player, hud, director, cam)
		checkpoints.activated.connect(_on_rest_saved)
	if not has_node("Part2Setpieces"):
		var setpieces := Part2Setpieces.new()
		setpieces.name = "Part2Setpieces"
		add_child(setpieces)
		setpieces.setup(player, director, spawner, hud, cam, evidence)
	if not has_node("Part2Cast"):
		var cast := Part2Cast.new()
		cast.name = "Part2Cast"
		add_child(cast)
		cast.setup(player, director, evidence)
	spawner.active = false
	player.set_arena(false)
	player.arena_min = Vector2(-1e6, -1e6)
	player.arena_max = Vector2(1e6, 1e6)
	player.global_position = at
	player.velocity = Vector3.ZERO
	cam.focus_active = false
	cam.snap()
	if not has_node("ProcessGate"):
		var gate: Node = preload("res://scripts/process_gate.gd").new()
		gate.name = "ProcessGate"
		add_child(gate)
	if not has_node("Part2EnvController"):
		var p2_env := Part2EnvController.new()
		p2_env.name = "Part2EnvController"
		add_child(p2_env)
		p2_env.setup_from_level(level)

# Part 3 "Čmelák" (docs/DESIGN_part3_talir.md): the road behind the farm opens, Part3Story runs the talk, the Zetor, the tower and the hangar.
func begin_part3(spot := "bozenka") -> void:
	if part3 == null:
		part3 = Part3Story.new()
		add_child(part3)
		part3.setup(self)
	part3.begin(spot)

# Part 4 "Talíř": the ship is built under Part4World far from the route; the hero comes from the flight's landing (Part4Story.pending) or a dev flag.
func begin_part4(spot := "talir") -> void:
	if part4 == null:
		part4 = Part4Story.new()
		add_child(part4)
		part4.setup(self)
	part4.begin(spot)

func _dev_part4() -> void:
	var spot := Part4Story.pending if Part4Story.pending != "" else _opt("--part4=")
	Part4Story.pending = ""
	await get_tree().create_timer(0.3).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	player.locked = false
	player.set_gun(true)
	spawner.active = false
	begin_part2()
	begin_part4(spot)
	if _opt("--p4x=") != "":      # screenshots: a route x inside the ship
		player.global_position = Vector3(Part2.world_x(float(_opt("--p4x="))), 0.05 + (float(_opt("--p4y=")) if _opt("--p4y=") != "" else 0.0), 0.0)      # --p4y=: a floor of the reactor tower
		director.skip_to(float(_opt("--p4x=")) + (0.0 if _flag("--load-exact") else 30.0))      # a loaded save keeps the fights ahead
		cam.snap()

func _dev_part3() -> void:
	await get_tree().create_timer(0.3).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	player.locked = false
	player.set_gun(true)
	spawner.active = false
	begin_part2()
	begin_part3(_opt("--part3="))
	if _opt("--p3x=") != "":      # screenshots: a route x inside part 3 (height of the tower stairs included)
		var x := float(_opt("--p3x="))
		player.global_position = Vector3(Part2.world_x(x), ZoneLetiste.height_at(x) + 0.05, 0.0)
		director.skip_to(x + (0.0 if _flag("--load-exact") else 30.0))      # a loaded save keeps the fights ahead
		cam.snap()
		# C1: the forest behind the farm has hills: at y 0.05 a loaded save (or a shot) put the hero inside one and he fell through.
		# Once the colliders are in the physics space, stand him on whatever ground is under that x.
		await get_tree().physics_frame
		await get_tree().physics_frame
		var ground := ground_y_at(player.global_position.x, player.global_position.y + 8.0) if x >= Part2.P3_FOREST_X0 and x <= 2420.0 else NAN
		if not is_nan(ground) and ground > player.global_position.y - 0.3:
			player.global_position.y = ground + 0.05
			player.velocity = Vector3.ZERO
			cam.snap()

# The top of the walkable ground at world x on the lane (NAN when there is none): a ray down from from_y.
func ground_y_at(wx: float, from_y := 40.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(wx, from_y, 0.0), Vector3(wx, -20.0, 0.0), 1)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float((hit.position as Vector3).y) if not hit.is_empty() else NAN

func _play_uv_scene() -> void:
	if _uv_scene_started:
		return
	_uv_scene_started = true
	spawner.active = false
	player.set_invulnerable()
	Game.counting_kills = false
	for n in get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	Game.counting_kills = true
	var cutscene := UvScene.new()
	add_child(cutscene)
	await cutscene.play(player, cam, hud)

func _uvtest() -> void:
	var cutscene := UvScene.new()
	add_child(cutscene)
	await cutscene.play(player, cam, hud)
	var fails: Array[String] = []
	if player.locked:
		fails.append("hero remained locked")
	if player.arena:
		fails.append("hero remained in arena mode")
	if not Game.part2 or absf(player.global_position.x - Part2.START.x) > 0.1:
		fails.append("hero did not start the second part after the briefing")
	if player.script_speed != 0.0 or player.cutscene_arms != Vector2.ZERO or absf(player._model.rotation.y) > 0.001:
		fails.append("hero kept the briefing pose (walk %.2f, arms %s, yaw %.2f)" % [player.script_speed, player.cutscene_arms, player._model.rotation.y])
	if not player.has_gun or player.weapon_id != "e58":
		fails.append("hero did not receive the carbine")
	if not hud._objective.text.contains(Part2Evidence.objective(0)):
		fails.append("new objective was not set")
	if fails.is_empty():
		print("UVTEST OK")
	else:
		for reason in fails:
			print("UVTEST FAIL: ", reason)
	get_tree().quit(0 if fails.is_empty() else 1)

# ------------------------------------------------------------------ dev helpers

func _dev_bolts_lane() -> void:
	var dl := float(_opt("--shot-delay=")) if _opt("--shot-delay=") != "" else 1.5
	var t := 0.0
	var n := 0
	while t < dl + 1.0:
		var lx := player.global_position.x
		var boom_only := _flag("--shot-boom")      # only the explosions, no bolts
		var lj := Projectile.new()
		var from_right := n % 2 == 0
		lj.velocity = Vector3(-6.0 if from_right else 6.0, 0.0, 0.0)
		lj.damage = 0
		lj.life = 2.6
		if n % 3 == 0:
			lj.color = Color(0.3, 0.95, 1.0)
		if not boom_only:
			add_child(lj)
			lj.global_position = Vector3(lx + (8.0 if from_right else -8.0), 1.3 + 0.25 * (n % 3), 0.0)
		else:
			lj.free()
		if n % 9 == 8 or (boom_only and n % 7 == 6):
			Fx.explosion(Vector3(lx + (randf_range(-4.0, 4.0) if not boom_only else 3.5), 0.5, 0.5))
		n += 1
		await get_tree().create_timer(0.2).timeout
		t += 0.2

func _dev_reload_seq(steps: PackedStringArray, out: String) -> void:
	await get_tree().create_timer(2.5).timeout
	player.locked = false
	for st in steps:
		player.reloading = false
		player._start_reload()
		player.dev_reload_hold = float(st)
		for i in 8:
			await get_tree().process_frame
		await get_tree().create_timer(0.35).timeout
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, st])
	get_tree().quit()

func _shot() -> void:
	var pondshot := _flag("--pondshot") or _opt("--pondshot=") in ["pond", "brook", "hero"]
	if pondshot and _opt("--part3=") == "les3":
		await get_tree().create_timer(5.0).timeout
		var nature = preload("res://scripts/part2/zones/nature.gd")
		var pd: Array = nature.PONDS3[1 if _opt("--pondshot=") == "brook" else 0]
		var frame := Part2.root.get_node("FrameB") as Node3D
		var bank_x: float = pd[0] - 5.0
		nature.forest3 = true
		var bank_y: float = nature.height(bank_x, 0.0, 1.0) + 0.1
		nature.forest3 = false
		player.god = true
		player.velocity = Vector3.ZERO
		player.global_position = frame.to_global(Vector3(bank_x, bank_y, 0.0))
		if _opt("--pondshot=") == "hero":      # dev: the hero stands on the third stone, the game camera stays as it is (the reflection as the player sees it)
			var st: Array = preload("res://scripts/part3/zones/forest_run.gd").steps(pd)[2]
			player.global_position = frame.to_global(Vector3(st[1], -0.42 + 0.6, -0.2))
			player.reset_physics_interpolation()
			cam.snap()
			await get_tree().create_timer(3.0).timeout
			if DisplayServer.get_name() != "headless":
				get_viewport().get_texture().get_image().save_png(_opt("--shot="))
			print("PONDSHOT hero")
			get_tree().quit()
			return
		var center := frame.to_global(Vector3((pd[0] + pd[1]) * 0.5, 0.0, pd[2]))
		var distance: float = maxf(14.0, float(pd[3]) * 3.0)
		hud.visible = false
		cam.dev_override = true
		cam.fov = 55.0
		cam.global_position = center + Vector3(0.0, distance * tan(deg_to_rad(40.0)), distance)
		cam.look_at(center, Vector3.UP)
		cam.reset_physics_interpolation()
		await get_tree().create_timer(1.5).timeout
		if DisplayServer.get_name() != "headless":
			get_viewport().get_texture().get_image().save_png(_opt("--shot="))
		print("PONDSHOT ", "brook" if _opt("--pondshot=") == "brook" else "pond")
		get_tree().quit()
		return
	var delay := float(_opt("--shot-delay=")) if _opt("--shot-delay=") != "" else 1.5
	var px := _opt("--shot-x=")
	if _flag("--shot-house"):      # dev: the opening film is cut short, Kája walks about the cutaway house in his day clothes (use with --skipcard, --shot-x / --shot-y)
		await get_tree().create_timer(0.6).timeout
		story._abort_film()
		story.stage = "search"
		story.looked = true
		level.bed_solid.collision_layer = 1
		player.set_pajamas(false)
		player.locked = false
		if _flag("--shot-slung"):      # dev: Kája with grandad's gun over the shoulder in the kitchen, walking (close-up)
			player.has_gun = true
			player.set_gun(true)
			player.slung = true
			player.global_position = Vector3(-6.5, 0.05, 0.0)
			cam.focus_active = true
			cam.focus_pos = Vector2(-5.6, 1.1)
			cam.focus_dist = 3.4
			if _flag("--shot-walk"):
				Input.action_press("move_right")
		if _flag("--shot-phone"):      # dev: Kája on the phone, the handset at his ear and the cord to the base (close-up)
			player.global_position = Story.PHONE_STAND
			player.facing = 1
			player.locked = true
			player.set_gun(false)
			player.cutscene_ear = 1.0
			story._make_handset()
			cam.focus_active = true
			cam.focus_pos = Vector2(-4.0, 1.2)
			cam.focus_dist = 2.2
	if _flag("--dump-near"):      # dev: after the shot delay print every visible Node3D within 3 m of the hero (who stands where)
		get_tree().create_timer(maxf(delay - 1.0, 0.5)).timeout.connect(func():
			for n in get_tree().root.find_children("*", "Node3D", true, false):
				var nd := n as Node3D
				if nd.is_visible_in_tree() and nd.global_position.distance_to(player.global_position + Vector3(-1.5, 1.0, 0.0)) < 3.0 and (nd.get_script() != null or nd.get_class() == "CharacterBody3D" or nd.has_meta("art_model") or nd is MultiMeshInstance3D):
					print("NEAR ", nd.get_path(), " ", nd.get_class(), " ", nd.get_script().resource_path if nd.get_script() else "", " ", nd.global_position, " ", nd.get_meta("art_model", "")))
	if _opt("--shot-dist=") != "":
		cam.distance = float(_opt("--shot-dist="))
	if _opt("--shot-height=") != "":
		cam.height = float(_opt("--shot-height="))
	if px != "":
		player.global_position.x = Part2.world_x(float(px)) if Game.part2 else float(px)
		cam.snap()
	if _opt("--shot-y=") != "":
		player.global_position.y = float(_opt("--shot-y="))
	if _flag("--shot-break"):      # dev: the barricade nearest Kája collapses 3 s in, its neighbours run for their houses
		get_tree().create_timer(3.0).timeout.connect(func():
			var best: BarricadeSite = null
			for n in get_tree().get_nodes_in_group("barricade_site"):
				var b := n as BarricadeSite
				if b and (best == null or absf(b.site_x - player.global_position.x) < absf(best.site_x - player.global_position.x)):
					best = b
			if best:
				best.take_hit(9999))
	if _flag("--shot-die"):      # dev: Kája is killed 2 s in (the death animation, use with --write-movie / tools/record.sh)
		get_tree().create_timer(2.0).timeout.connect(func():
			player.god = false
			player.take_damage(9999))
	if _flag("--shot-close"):      # dev: a close-up that follows Kája (the house camera otherwise shows all floors)
		var follow := func():
			while is_instance_valid(player):
				cam.focus_active = true
				cam.focus_pos = Vector2(player.global_position.x, player.global_position.y + 1.0)
				cam.focus_dist = 4.2
				await get_tree().process_frame
		follow.call()
	if _opt("--shot-search=") != "":      # dev: with --shot-house, Kája searches a spot (bed, wardrobe, bundle, window ...) and the shot catches him at it (--shot-delay)
		story.thought = true
		cam.snap()
		await get_tree().create_timer(0.3).timeout
		story.interact(_it(_opt("--shot-search=")))
	if _flag("--vbtest"):      # dev: loot the patrol car, then switch weapons and print the state
		player.global_position.x = _vb_car.position.x
		await _vb_car.search()
		var before := [player.weapon_id, player.owned.duplicate(), player.ammo]
		player.switch_weapon()
		var mid := [player.weapon_id, player.ammo]
		player.switch_weapon()
		print("VBTEST ", before, mid, [player.weapon_id, player.ammo, player.owned], " looted=", _vb_car.looted)
		get_tree().quit()
		return
	if _flag("--shot-pistol"):      # dev: the pistol in hand (with the flintlock holstered)
		player.set_gun(true)
		player.give_weapon("pistol")
	if _opt("--shot-reload=") != "":      # dev: a reload frozen at a progress, e.g. --shot-reload=0.3 (add --shot-pistol / --shot-carbine / --shot-flintlock)
		player.set_gun(true)
		if _flag("--shot-carbine"):
			player.give_weapon("e58")
		if _flag("--shot-pistol"):
			player.give_weapon("pistol")
		if float(_opt("--shot-reload=")) >= 0.0:
			player.ammo = 0
			player._start_reload()
			player.dev_reload_hold = float(_opt("--shot-reload="))
		cam.focus_active = true      # close-up on the hero
		cam.focus_pos = Vector2(player.global_position.x + 0.2, player.global_position.y + 1.0)
		cam.focus_dist = 3.0
		player.test_aim_enabled = true      # the gun points ahead and a little up, not at the mouse
		player.test_aim = Vector2(1.0, 0.12)
		if _opt("--reload-seq=") != "":      # dev: one frame per progress value, e.g. --reload-seq=0.1,0.3,0.5 --reload-out=/tmp/dir (then quits)
			_dev_reload_seq.call_deferred(_opt("--reload-seq=").split(","), _opt("--reload-out=") if _opt("--reload-out=") != "" else "/tmp")
	if _flag("--shot-loft"):      # dev: the loft stairs unfolded
		level.ladder.visible = true
		cam.focus_active = true
		cam.focus_pos = Vector2(-7.0, 7.0)
		cam.focus_dist = 11.0
	if _flag("--shot-climb"):      # dev: the loft stairs unfolded, Kája climbing them (use with --shot-delay)
		level.ladder.visible = true
		cam.focus_active = true
		cam.focus_pos = Vector2(-7.0, 7.0)
		cam.focus_dist = 11.0
		story.skip_cine()
		await get_tree().create_timer(1.0).timeout
		player.global_position = Level.LOFT_BASE + Vector3(0, 0.05, 0)
		story._climb_loft(true)
	if _opt("--shot-mouse=") != "":      # dev: put the mouse (reticle) at x,y in the viewport for a screenshot
		var mp := _opt("--shot-mouse=").split(",")
		get_viewport().warp_mouse(Vector2(float(mp[0]), float(mp[1])))
	if _flag("--shot-bolts"):      # dev: alien bolts fly across the street into the estate facade (use with --shot-x and --shot-delay=4)
		var bx := player.global_position.x
		for i in 40:
			var pj := Projectile.new()
			pj.velocity = Vector3(0, randf_range(-0.2, 0.9), -8.0)
			pj.damage = 8
			add_child(pj)
			pj.global_position = Vector3(bx + randf_range(-6.0, 6.0), randf_range(0.8, 7.0), 2.0)
			await get_tree().create_timer(0.05).timeout
	if _flag("--shot-bolts-lane"):      # dev: alien bolts (pink and cyan) crawl through the lane round the hero, and an explosion goes off shortly before the shot (use with --shot-delay=3, --hero-light=1)
		_dev_bolts_lane()
	if _opt("--shot-rest=") != "":      # dev: the rest screen, e.g. --shot-rest=peroxid or a part-2 spot (estate, industry, fields, forest, jzd) (use --shot-delay=2..4)
		player.health = 40
		var rest := _opt("--shot-rest=")
		if RestScene.KINDS.has(rest):
			hud.show_rest(6, "v domě", rest, "BABIČKA: Tak pojď, Kájo, nalijeme na to peroxid a bude to dobrý.", player)
		else:      # a part-2 rest spot picture, e.g. --shot-rest=fields
			var cp: Dictionary = Part2Checkpoints.CHECKPOINTS.filter(func(c): return c.id == rest)[0]
			hud.show_rest(5, cp.name, "", cp.line, player, rest, cp.react)
	if _flag("--shot-window"):
		hud.show_window_view(30.0)
	if _flag("--shot-ui"):      # dev: every kind of on-screen text at once (objective, note, dialogue, radio, hint, cover chip) for HUD layout screenshots
		await get_tree().create_timer(maxf(delay - 0.8, 0.1)).timeout      # after the scene's own opening lines
		hud.set_objective("Sousedé staví barikády – hotovo za 60 s")
		Game.say("Odpočívadlo uloženo. Zdraví i zásobník doplněny.", 60.0)
		if _flag("--shot-ui-radio"):
			Game.say("Rozhlas: Občané, zachovejte klid! Toto není cvičení.", 60.0)
		else:
			Game.say("Kája: JZD Rudý Říjen. Tady dojí teta Boženka… Teto?! Jsi tu?", 60.0)
		hud.show_hint("Oranžový ŠTÍT drží, dokud létá doprovod. Pak střílej do talíře!", 60.0)
		(func():
			for i in 600:
				Game.cover_prompt = "C – krýt se"      # the player clears it every frame while no cover is near
				await get_tree().process_frame).call()
	if _opt("--shot-site=") != "":
		player.global_position.x = level.sites[int(_opt("--shot-site="))].site_x
		cam.snap()
	if _flag("--shot-arena"):
		player.set_arena(true)
		player.global_position = Vector3(Level.SQ_X0 + 16.0 + (float(_opt("--shot-ax=")) if _opt("--shot-ax=") != "" else 0.0), 0.05, float(_opt("--shot-z=")) if _opt("--shot-z=") != "" else 2.0)
		cam.snap()
	if _flag("--shot-win"):
		player.set_arena(true)
		arena.debug_finish_fight()
		player.global_position = Vector3(Square.DOOR.x, 1.3, Square.DOOR.z + 1.0)
	if _opt("--shot-gag=") != "":      # dev: one running gag (train | granny) on the square, e.g. --shot-arena --shot-gag=granny
		await get_tree().create_timer(1.5).timeout      # the navigation mesh is baked by now
		var gag := ChaseGag.spawn(self, _opt("--shot-gag="))
		if OS.get_environment("GAGDEBUG") != "slow":
			player.global_position = gag.point_after(maxf(delay - 1.5, 0.5)) + Vector3(0, 0.05, 0)
		cam.snap()
		if OS.get_environment("GAGDEBUG") == "slow":
			get_tree().call_group("crowd", "queue_free")
	var spawn := _opt("--shot-spawn=")
	if spawn != "":
		var i := 0
		for k in spawn.split(","):
			var e := Enemy.new()
			e.setup(k)
			e.position = Vector3(player.global_position.x + 3.0 + i * 2.5, 2.0 if k == "drone" else 0.05, 0)
			add_child(e)
			i += 1
	if _flag("--showcase-veh"):
		var vm := ShaderMaterial.new()
		vm.shader = load("res://shaders/ambient_prop.gdshader")
		var vx: float = player.global_position.x
		var vehicles := [[Ambient._bus_mesh(), -12.0, 0.0], [Ambient._truck_mesh(), 2.0, 0.0], [Ambient._jet_mesh(), 12.0, 3.5]]
		for v in vehicles:
			var vi := MeshInstance3D.new()
			vi.mesh = v[0]
			vi.material_override = vm
			vi.position = Vector3(vx + float(v[1]) - 3.0, float(v[2]), 4.0)
			add_child(vi)
	if _flag("--showcase"):
		# dev: the background figures (people, dog, hen, crow) in a row in front of the camera, to judge their modelling
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/ambient_figure.gdshader")
		var hm := ShaderMaterial.new()
		hm.shader = load("res://shaders/ambient_figure.gdshader")
		hm.set_shader_parameter("palette", 1)
		var items := [["man", 0.0], ["woman", 1.0], ["cap", 2.0], ["dog", 0.0], ["hen", 0.0], ["bird", 0.0]]
		var sx0: float = player.global_position.x
		for k in items.size():
			var kind: String = items[k][0]
			var mesh: Mesh = null
			match kind:
				"man", "woman", "cap":
					mesh = Ambient._person_mesh(kind)
				"dog":
					mesh = Ambient._dog_mesh()
				"hen":
					mesh = Ambient._hen_mesh()
				"bird":
					mesh = Ambient._bird_mesh()
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = hm if kind == "hen" else sm
			mi.position = Vector3(sx0 - 3.2 + k * 1.3, 0.9 if kind == "bird" else 0.0, 1.0)
			mi.rotation.y = -PI / 2.0
			mi.scale = Vector3.ONE * (3.0 if kind in ["hen", "bird"] else 1.0)
			add_child(mi)
	if _opt("--knee=") != "":
		# dev: freeze the hero (and spawned aliens) with bent knees and swung thighs, to check the two-segment legs
		var kf := float(_opt("--knee="))
		player.locked = true
		for pn in ["LegL", "LegR"]:
			var lg := player.get_node("hero").get_node_or_null(pn) if player.has_node("hero") else null
		var hm: Node3D = player._model
		for pn in ["LegL", "LegR"]:
			var lg := hm.get_node_or_null(pn) as Node3D
			if lg:
				Rig.set_knee(lg, kf)
				lg.rotation.z = 0.5 if pn == "LegL" else -0.4
	if _flag("--shot-fire"):
		player.test_aim_enabled = true
		player.test_aim = Vector2(1, 0.35)
	if _flag("--shot-cover"):
		await get_tree().create_timer(0.3).timeout
		Input.action_press("cover")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("cover")
	if _flag("--shot-exit"):
		# Dev: skip to the moment Kája has the gun and reaches the door; --shot-delay is counted from there
		await get_tree().create_timer(5.5).timeout
		story.stage = "gun"
		player.slung = true
		player.locked = false
		player.global_position = Vector3(-1.5, 0.05, 0)
	if _flag("--shot-kill") or _flag("--shot-killair"):
		await get_tree().create_timer(1.0).timeout
		for n in get_tree().get_nodes_in_group("enemy"):
			var enemy := n as Enemy
			if _flag("--shot-killair"):
				enemy.position.y += 1.8
				if enemy.kind != "drone":
					enemy.velocity.y = 0.0
			enemy.take_damage(9999)
	# Dev: several part-2 shots in one run: --shot-xs=1360,1420 --shot=/tmp/a_%x.png
	if _opt("--shot-xs=") != "":
		await get_tree().create_timer(delay).timeout
		for sx in _opt("--shot-xs=").split(","):
			Part2.set_frame_b(float(sx) >= Part2.JUNCTION_X)
			cam.turn_finished = Part2.frame_b
			player.global_position.x = Part2.world_x(float(sx))
			var nat = preload("res://scripts/part2/zones/nature.gd")
			nat.forest3 = true      # the hills of the part-3 forest are on only while it is built: switch them on for this one query
			player.global_position.y = maxf(player.global_position.y, nat.height(Part2.phys_x(float(sx)), 0.0) + 0.1)
			nat.forest3 = false
			player.velocity = Vector3.ZERO
			cam.snap()
			while director._next < director._encs.size() and float(director._encs[director._next].x) < float(sx) + 40.0:
				director._next += 1      # keep fights out of the review shots
			await get_tree().create_timer(delay).timeout
			get_viewport().get_texture().get_image().save_png(_opt("--shot=").replace("%x", sx))
			print("SHOT %s draw_calls=%d objects=%d primitives=%d fps=%d" % [sx,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.TIME_FPS)])
		get_tree().quit()
		return
	await get_tree().create_timer(delay).timeout
	if _flag("--shot-fire"):
		player.shoot()
		await get_tree().create_timer(0.07).timeout
	if _flag("--shot-info"):      # dev: frame cost at the screenshot (draw calls, objects, primitives)
		print("SHOTINFO draws=%d objects=%d primitives=%d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png(_opt("--shot="))
	get_tree().quit()

func _selftest() -> void:
	var fails: Array[String] = []
	for n in ["hero", "runner", "heavy", "drone", "villager_cap", "house_a", "sandbags", "car_teal", "gate"]:
		if Art.model(n) == null:
			fails.append("missing model " + n)
	await get_tree().create_timer(0.5).timeout
	if not player.is_on_floor():
		fails.append("player not on floor")
	var x0 := player.global_position.x
	player.inp = {"move": 1.0, "jump_pressed": false, "jump_held": false, "crouch": false, "shoot": false, "reload": false, "cover_pressed": false}
	player.bot = true
	await get_tree().create_timer(1.0).timeout
	if player.global_position.x - x0 < 3.0:
		fails.append("player did not move right")
	player.inp.move = 0.0
	await get_tree().create_timer(0.4).timeout
	var y0 := player.global_position.y
	player.inp.jump_pressed = true
	player.inp.jump_held = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.inp.jump_pressed = false
	await get_tree().create_timer(0.35).timeout
	if player.global_position.y - y0 < 0.5:
		fails.append("jump too low (dy=%.2f floor=%s vy=%.2f)" % [player.global_position.y - y0, player.is_on_floor(), player.velocity.y])
	player.inp.jump_held = false
	await get_tree().create_timer(1.2).timeout
	# shoot a runner placed in front of the hero
	player.global_position.x = 1.0
	var e := Enemy.new()
	e.setup("runner")
	e.position = Vector3(7.0, 0.05, 0)
	add_child(e)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.test_aim_enabled = true
	player.test_aim = Vector2(1, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var res := player.shoot()
	if res.is_empty() or not res.collider is Enemy:
		fails.append("shot did not hit the runner (res=%s player=%s enemy=%s)" % [res, player.global_position, e.global_position])
	elif (res.collider as Enemy).hp >= 24:
		fails.append("runner hp wrong: %d" % (res.collider as Enemy).hp)
	var misplaced := level.audit_furniture()
	if not misplaced.is_empty():
		fails.append("street furniture in front of a gate or side street: %s" % str(misplaced))
	# cover logic
	if not Game.covers.is_empty():
		var c: Vector2 = Game.covers[0]
		var outside := true      # the spot just left of the first cover must not be covered by a neighbouring range either
		for o in Game.covers:
			if o != c and (c.x - 1.0) >= o.x and (c.x - 1.0) <= o.y:
				outside = false
		if not Game.is_covered((c.x + c.y) / 2.0) or (outside and Game.is_covered(c.x - 1.0)):
			fails.append("cover ranges broken")
	# active cover: C snaps to a barricade, shooting pops the hero up, C again leaves
	if not Game.covers.is_empty():
		var cr: Vector2 = Game.covers[0]
		for e2 in get_tree().get_nodes_in_group("enemy"):
			e2.queue_free()
		player.global_position = Vector3((cr.x + cr.y) / 2.0, 0.05, 0)
		player.ammo = player.max_ammo
		await get_tree().create_timer(0.4).timeout
		player.inp.cover_pressed = true
		await get_tree().create_timer(0.3).timeout
		if not player.in_cover or not player.covered:
			fails.append("C did not put the hero in cover (in_cover=%s covered=%s)" % [player.in_cover, player.covered])
		player.inp.shoot = true
		await get_tree().create_timer(0.2).timeout
		if not player.exposed or player.covered:
			fails.append("firing should pop the hero up out of cover")
		player.inp.shoot = false
		await get_tree().create_timer(0.9).timeout
		if not player.covered:
			fails.append("hero should drop back into cover after firing")
		player.inp.cover_pressed = true
		await get_tree().create_timer(0.2).timeout
		if player.in_cover:
			fails.append("C should leave cover")
	if Game.npcs_total < 10:
		fails.append("too few villagers: %d" % Game.npcs_total)
	if fails.is_empty():
		print("SELFTEST PASS")
	else:
		for f in fails:
			print("SELFTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

func _phasetest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(0.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	if not Game.covers.is_empty():
		fails.append("covers active in phase 1")
	var hidden := 0
	for n in level.phase2_nodes:
		if is_instance_valid(n) and not (n as Node3D).visible:
			hidden += 1
	if hidden < 40:
		fails.append("too few phase-2 nodes hidden: %d" % hidden)
	for n in get_tree().get_nodes_in_group("npc"):
		if n.get_parent() is NeighborMissions or n.name == "MilanRescue":
			continue      # the side-mission givers and Milan in his side street stand there from the start; they are not barricade neighbours
		if (n as Npc).protected and (n as Npc).global_position.y < 2.0 and (n as Npc).global_position.x > 10.0 and (n as Npc).visible:
			fails.append("a barricade neighbour is active in phase 1: %s at x %.0f" % [n.name, (n as Npc).global_position.x])
			break
	Game.time = Phases.PHASE2_AT - 0.2
	await get_tree().create_timer(1.0).timeout
	if Game.phase != 2:
		fails.append("phase 2 did not start")
	if Game.covers.is_empty():
		fails.append("covers missing in phase 2")
	if not level.phase2_nodes.is_empty():
		fails.append("phase-2 nodes not released")
	if fails.is_empty():
		print("PHASETEST PASS")
	else:
		for f in fails:
			print("PHASETEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

func _hometest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(0.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	player.locked = false
	var it := _it("home")
	if it.is_empty():
		fails.append("no family house door found")
	else:
		player.global_position = Vector3(it.x, 0.05, 0)
		player.health = 20
		await get_tree().create_timer(0.3).timeout
		story.interact(it)
		await get_tree().create_timer(2.0).timeout
		if not player.invulnerable or not player.locked:
			fails.append("hero is not resting inside")
		await get_tree().create_timer(4.5).timeout
		if player.health != Player.MAX_HEALTH:
			fails.append("not healed: %d" % player.health)
		if player.locked or player.invulnerable:
			fails.append("hero did not come back out")
	if fails.is_empty():
		print("HOMETEST PASS")
	else:
		for f in fails:
			print("HOMETEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev: a contact sheet of the walk cycle: the hero (and one runner, one heavy, one neighbour model) walks in place in front of a close camera and 8 frames
# of one cycle are saved into the --cycle=<dir> folder (names <model>_NN.png); --cycle-speed=<m/s> (default 4.6).
func _cycle() -> void:
	var dir := _opt("--cycle=")
	DirAccess.make_dir_recursive_absolute(dir)
	var spd := float(_opt("--cycle-speed=")) if _opt("--cycle-speed=") != "" else 4.6
	await get_tree().create_timer(1.5).timeout
	player.locked = false
	spawner.active = false
	cheats.teleport_to(30.0)
	player.global_position.y = 0.05
	player.god = true
	cam.distance = 7.0
	cam.height = 1.1
	cam.snap()
	player.locked = true
	player.script_in_place = true
	player.script_speed = spd
	await get_tree().create_timer(1.0).timeout
	var period := 1.0 / (spd * Locomotion.STYLES["hero"].cpm)
	for k in 8:
		await get_tree().create_timer(period / 8.0 - 0.001).timeout
		get_viewport().get_texture().get_image().save_png("%s/hero_%02d.png" % [dir, k])
	print("CYCLE DONE")
	get_tree().quit(0)

# Dev: the hero's starts, stops and turns: `godot --path . -- --skipintro --movementtest` - a bot sets off, lets go, runs, pushes the other way (a skid, then
# he walks backwards still aiming ahead), stops, turns round and runs the other way; checks the timings (getting going 0.25-0.6 s, stopping 0.15-0.45 s
# within 0.3-1.0 m, turning back 0.2-0.75 s, the braking pose shows). Exit code 1 when one is off. The camera sits close and holds the hero in the middle,
# so `--write-movie <dir>/f.png --fixed-fps 60` before the `--` gives a frame-by-frame look.
func _walktest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(1.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	player.locked = false
	spawner.active = false
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	cheats.teleport_to(12.0)
	player.global_position.y = 0.05
	player.god = true
	player.bot = true
	player.test_aim_enabled = true
	player.test_aim = Vector2.RIGHT
	player.inp = {"move": 0.0, "jump_pressed": false, "jump_held": false, "crouch": false, "shoot": false, "reload": false, "cover_pressed": false}
	cam.distance = 6.0
	cam.height = 1.0
	cam.look_ahead = 0.0
	cam.smooth = 60.0
	cam.snap()
	await get_tree().create_timer(0.8).timeout
	# [label, move, aim x, seconds]
	var steps := [["start", 1.0, 1.0, 1.2], ["stop", 0.0, 1.0, 0.8], ["run", 1.0, 1.0, 0.8], ["skid", -1.0, 1.0, 0.9], ["stop_back", 0.0, 1.0, 0.6],
			["turn", 0.0, -1.0, 0.5], ["start_left", -1.0, -1.0, 0.8], ["stop_left", 0.0, -1.0, 0.7]]
	for s in steps:
		player.inp.move = float(s[1])
		player.test_aim = Vector2(float(s[2]), 0.0)
		var t := 0.0
		var x0 := player.global_position.x
		var v0 := absf(player.velocity.x)
		var f0 := Engine.get_frames_drawn()
		var t_top := -1.0
		var t_stop := -1.0
		var brake := 0.0
		while t < float(s[3]):
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var v := absf(player.velocity.x)
			brake = maxf(brake, player._loco.brake)
			if t_top < 0.0 and float(s[1]) != 0.0 and v >= Player.SPEED * 0.95 and signf(player.velocity.x) == signf(float(s[1])):
				t_top = t
			if t_stop < 0.0 and float(s[1]) == 0.0 and v < 0.05:
				t_stop = t
		var dist := absf(player.global_position.x - x0)
		print("WALKTEST %-10s frames %d-%d from %.2f m/s: reached top %.2f s, stopped %.2f s, moved %.2f m, braking pose up to %.2f" % [s[0], f0, Engine.get_frames_drawn(), v0, t_top, t_stop, dist, brake])
		if s[0] == "start" and (t_top < 0.25 or t_top > 0.6):
			fails.append("getting going took %.2f s" % t_top)
		if s[0] == "stop" and (t_stop < 0.15 or t_stop > 0.45 or dist < 0.3 or dist > 1.0 or brake < 0.3):
			fails.append("stopping took %.2f s over %.2f m (braking pose %.2f)" % [t_stop, dist, brake])
		if s[0] == "skid" and (t_top < 0.2 or t_top > 0.75 or brake < 0.6):
			fails.append("turning back took %.2f s (braking pose %.2f)" % [t_top, brake])
	if fails.is_empty():
		print("WALKTEST PASS")
	else:
		for f in fails:
			print("WALKTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev: a tour of the whole map with godmode: teleports the hero along the village and saves one screenshot per stop into the --tour=<dir> folder
# (names NN_<label>.png). --tour-combat adds a few aliens at every stop (the spawner stays off so the clean shots are clean).
func _tour_points() -> Array:
	var pts: Array = []
	if _opt("--tour-step=") != "":      # dev: one stop every N metres along the street instead of the hand-picked stops (x = metres from the street start)
		var step := float(_opt("--tour-step="))
		var mx := float(_opt("--tour-from=")) if _opt("--tour-from=") != "" else 0.0      # dev: start the stops further along
		var mx_end := float(_opt("--tour-to=")) if _opt("--tour-to=") != "" else Level.SQ_X0 + 20.0
		while mx < mx_end:
			pts.append(["m", mx, 0.0, 0.05])
			mx += step
		return pts
	pts.append(["house_bedroom", -9.0, 0.0, 0.05])
	pts.append(["house_attic", -9.0, 0.0, 10.6])
	var x := 6.0
	while x < Level.ES_START:
		pts.append(["suburb", x, 0.0, 0.05])
		x += 22.0
	for sx in [81.9, 164.7, 247.5, 330.3]:
		pts.append(["sidestreet", sx, 0.0, 0.05])
	x = Level.ES_START + 10.0
	while x < Level.ES_START + Level.ES_LEN:
		pts.append(["estate", x, 0.0, 0.05])
		x += 26.0
	for tx in [700.0, 722.0, 750.0, 782.0, 808.0, 830.0, 852.0, 872.0, 896.0, 908.0]:
		pts.append(["village", tx, 0.0, 0.05])
	var ax := Level.SQ_X0
	pts.append(["arena_entry", ax - 6.0, 0.0, 0.05])
	pts.append(["arena_mouth", ax + 8.0, 3.0, 0.05])
	pts.append(["arena_left", ax + 14.0, -20.0, 0.05])
	pts.append(["arena_rocket", ax + 38.0, -8.0, 0.05])
	pts.append(["arena_uv", ax + 38.0, -33.0, 0.05])
	pts.append(["arena_right", ax + 62.0, -20.0, 0.05])
	pts.append(["arena_front", ax + 38.0, 6.0, 0.05])
	return pts

func _tour() -> void:
	var dir := _opt("--tour=")
	DirAccess.make_dir_recursive_absolute(dir)
	var combat := _flag("--tour-combat")
	await get_tree().create_timer(1.5).timeout
	player.locked = false
	player.god = true
	player.inf_ammo = true
	spawner.active = false
	arena.set_physics_process(false)
	level.activate_phase2(true)
	var pts := _tour_points()
	var n := 0
	for p in pts:
		var label: String = p[0]
		var in_arena := label.begins_with("arena_") and label != "arena_entry"
		cheats.teleport_to(float(p[1]), float(p[2]))
		player.global_position.y = float(p[3])
		if label.begins_with("house"):
			player.set_arena(false)
		if combat:
			for k in ["runner", "heavy", "drone"]:
				var e := Enemy.new()
				e.arena = in_arena
				e.setup(k)
				e.position = player.global_position + Vector3(4.0 + randf() * 3.0, 0.1 if k != "drone" else (1.4 if in_arena else 2.2), (randf() - 0.5) * 6.0 if in_arena else 0.0)
				add_child(e)
		await get_tree().create_timer(1.6).timeout
		var path := "%s/%02d_%s_x%d.png" % [dir, n, label, int(p[1])]
		get_viewport().get_texture().get_image().save_png(path)
		n += 1
	print("TOUR DONE ", n, " shots in ", dir)
	get_tree().quit(0)

# Dev: screenshots of the damage on the square into the folder given by --demoshots= (needs a window, not --headless).
func _demoshots() -> void:
	var dir := _opt("--demoshots=")
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	player.locked = false
	player.god = true
	spawner.active = false
	arena.set_physics_process(false)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var X0 := Square.X0
	player.set_arena(true)
	player.arena_min = Vector2(-1e9, -1e9)
	player.arena_max = Vector2(1e9, 1e9)
	player.global_position = Vector3(X0 + 27.0, 0.05, -22.0)
	cam.snap()
	var pieces := level.find_children("*", "Solid", true, false).filter(func(n): return n.has_meta("hp"))
	var dc := Camera3D.new()
	dc.fov = 45.0
	add_child(dc)
	dc.make_current()
	player.global_position = Vector3(X0 + 60.0, 0.05, 0.0)      # the hero is out of the picture
	var targets := [
		["bags", Vector3(X0 + 22.0, 0.0, -28.0), Vector3(0, 3.2, 6.0)],
		["planter", Vector3(X0 + 30.0, 0.0, -14.0), Vector3(0, 3.5, 6.0)],
		["wreck", Vector3(X0 + 14.0, 0.0, -4.0), Vector3(0, 4.0, 7.0)],
	]
	for t in targets:
		var tp: Vector3 = t[1]
		var so: Solid = null
		for n in pieces:
			if absf(n.global_position.x - tp.x) < 0.2 and absf(n.global_position.z - tp.z) < 0.2:
				so = n
		dc.global_position = tp + (t[2] as Vector3)
		dc.look_at(tp + Vector3(0, 0.5, 0))
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("%s/%s_a_before.png" % [dir, t[0]])
		while so.collision_layer != 0:
			Destructible.hit(so, so.global_position, 5)
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("%s/%s_b_bursting.png" % [dir, t[0]])
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png("%s/%s_c_after.png" % [dir, t[0]])
	get_tree().quit()

# Dev: screenshots of aliens dying on the square into the folder given by --demodeath= (needs a window).
func _demodeath() -> void:
	var dir := _opt("--demodeath=")
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	player.locked = false
	player.god = true
	spawner.active = false
	arena.set_physics_process(false)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var X0 := Square.X0
	player.set_arena(true)
	player.arena_min = Vector2(-1e9, -1e9)
	player.arena_max = Vector2(1e9, 1e9)
	player.global_position = Vector3(X0 + 37.0, 0.05, -2.0)
	cam.snap()
	var dc := Camera3D.new()
	dc.fov = 45.0
	add_child(dc)
	dc.make_current()
	var kinds := ["runner", "heavy", "drone"]
	for k in kinds:
		var e := Enemy.new()
		e.arena = true
		e.setup(k)
		e.position = Vector3(X0 + 33.0, 0.1, -6.0)
		add_child(e)
		await get_tree().create_timer(0.3).timeout
		var c0 := e.global_position
		dc.global_position = c0 + Vector3(0, 3.2, 8.0)
		dc.look_at(c0 + Vector3(0, 1.4, 0))      # high enough to see the recycling saucer
		e.take_damage(9999)
		var prev := 0.0
		for t in [0.15, 0.3, 0.45, 0.6, 0.9, 1.3, 1.6, 1.9, 2.2, 2.5, 2.8, 3.4]:      # the fall, then the saucer's recycling beam
			await get_tree().create_timer(t - prev).timeout
			prev = t
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [dir, k, int(t * 100)])
		await get_tree().create_timer(1.5).timeout
	get_tree().quit()

# Dev: close screenshots of the panicking crowd into the folder given by --democrowd= (needs a window): crowd_0..3 the running crowd, then
# react_0..5 every 0.6 s after an explosion beside the first person: people in range drop flat (tilted back, lowered), a few stumble or run
# for the door of the Committee building, and the last frames show them getting up again.
func _democrowd() -> void:
	var dir := _opt("--democrowd=")
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	player.locked = false
	player.god = true
	spawner.active = false
	player.global_position = Vector3(Level.SQ_X0 + 16.0, 0.05, 2.0)
	await get_tree().create_timer(5.0).timeout
	var dc := Camera3D.new()
	dc.fov = 50.0
	add_child(dc)
	dc.make_current()
	for k in 4:
		var crowd := get_tree().get_nodes_in_group("crowd")
		var c: Node3D = crowd[0]
		dc.global_position = c.global_position + Vector3(2.0, 3.0, 7.0)
		dc.look_at(c.global_position + Vector3(0, 1.0, 0))
		await get_tree().create_timer(0.7).timeout
		get_viewport().get_texture().get_image().save_png("%s/crowd_%d.png" % [dir, k])
	var c0: Node3D = get_tree().get_nodes_in_group("crowd")[0]
	dc.global_position = c0.global_position + Vector3(2.0, 3.0, 7.0)
	dc.look_at(c0.global_position + Vector3(0, 1.0, 0))
	Fx.explosion(c0.global_position + Vector3(1.5, 0.5, 0), Color(1.0, 0.45, 0.15), 1.0)
	for k in 6:
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("%s/react_%d.png" % [dir, k])
	get_tree().quit()

# Dev: `godot --disable-vsync --path . -- --skipintro --perftest` (needs a window, not --headless) prints the draw calls /
# objects / frame time on the square: calm (before the fight), during the fight and after every cover has collapsed, the last two also
# with the crowd and the aliens hidden. Ceiling (docs/PLAN_milestones_3_5.md): at most +400 draw calls over the calm square.
func _perftest() -> void:
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	player.locked = false
	player.god = true
	player.inf_ammo = true
	# the calm square: the arena waits, no aliens
	arena.set_physics_process(false)
	spawner.active = false
	for n in get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	player.set_arena(true)
	player.global_position = Vector3(Level.SQ_X0 + 12.0, 0.05, 3.0)
	cam.snap()
	await get_tree().create_timer(8.0).timeout     # the camera climbs to the arena view
	var calm := await _perf_sample("calm")
	arena.set_physics_process(true)
	await get_tree().create_timer(8.0).timeout
	var fight := await _perf_sample("fight")
	await _perf_empty("fight")
	for so in level.find_children("*", "Solid", true, false):
		if so.has_meta("hp"):
			var n_hits := 0
			while so.collision_layer != 0 and n_hits < 300:
				Destructible.hit(so, so.global_position, 5)
				n_hits += 1
	await get_tree().create_timer(1.0).timeout
	var rubble := await _perf_sample("rubble")
	await _perf_empty("rubble")
	var worst := maxi(fight, rubble) - calm
	print("PERFTEST ", "OK" if worst <= 400 else "FAIL", " largest increase over the calm square=", worst)
	get_tree().quit(0 if worst <= 400 else 1)

# the same view with the crowd and the aliens hidden; they come back afterwards
func _perf_empty(label: String) -> int:
	var hid: Array = []
	for g in ["crowd", "enemy"]:
		for n in get_tree().get_nodes_in_group(g):
			if n.visible:
				n.visible = false
				hid.append(n)
	var r := await _perf_sample(label + " without crowd and aliens")
	for n in hid:
		if is_instance_valid(n):
			n.visible = true
	return r

# average draw calls over 120 frames
func _perf_sample(label: String) -> int:
	var dc := 0.0
	var ob := 0.0
	var ft := 0.0
	var mx := 0
	var n := 120
	for i in n:
		await get_tree().process_frame
		var c := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		dc += c
		mx = maxi(mx, c)
		ob += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		ft += get_process_delta_time()
	print("PERFTEST %s drawcalls_avg=%d drawcalls_max=%d objects=%d frame=%.2fms enemies=%d crowd=%d" % [label, int(dc / n), mx, int(ob / n), ft / n * 1000.0, get_tree().get_nodes_in_group("enemy").size(), get_tree().get_nodes_in_group("crowd").size()])
	return int(dc / n)

# Dev: the panicking crowd on the square: it appears with the fight, keeps running, and leaves when the door opens.
# Part 2 plumbing: the fight starts at its trigger, ends when the aliens are down, and only then the clue can be examined.
func _part2test() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(0.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	player.locked = false
	player.god = true
	spawner.active = false
	begin_part2()
	if director._encs.is_empty() or evidence.total() < 1:
		fails.append("no encounter or clue in the zones")
	player.global_position.x = 1099.0
	await get_tree().create_timer(0.3).timeout
	evidence.interact({"id": "clue_d1"})
	if "d1" in evidence.found:
		fails.append("the clue was examined with the fight still ahead")  # the fight at 1040 is behind: collecting is allowed
	player.global_position.x = 1041.0
	await get_tree().create_timer(1.5).timeout
	if not director.is_fighting():
		fails.append("the encounter did not start")
	var guard := 0
	while director.is_fighting() and guard < 120:
		for n in get_tree().get_nodes_in_group("enemy"):
			(n as Enemy).take_damage(9999)
		await get_tree().create_timer(0.5).timeout
		guard += 1
	if director.is_fighting():
		fails.append("the encounter did not end")
	evidence.interact({"id": "clue_d1"})
	if not ("d1" in evidence.found):
		fails.append("the clue cannot be examined after the fight")
	print("PART2TEST ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)

func _dev_part2() -> void:
	await get_tree().create_timer(0.3).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	player.locked = false
	player.set_gun(true)
	spawner.active = false
	begin_part2()
	for z in Part2.ZONES:
		if z.id == _opt("--part2="):
			Part2.set_frame_b(float(z.x0) >= Part2.JUNCTION_X)
			cam.turn_finished = Part2.frame_b
			player.global_position.x = Part2.world_x(float(z.x0) + 4.0)
			cam.snap()
			director.skip_to(Part2.route_x(player.global_position.x))      # a jump into a zone skips the fights behind the hero
	if _opt("--shot-x=") != "":      # screenshots at an exact x
		Part2.set_frame_b(float(_opt("--shot-x=")) >= Part2.JUNCTION_X)
		cam.turn_finished = Part2.frame_b
		player.global_position.x = Part2.world_x(float(_opt("--shot-x=")))
		if _opt("--at-y=") != "":
			player.global_position.y = float(_opt("--at-y="))
		cam.snap()
		director.skip_to(Part2.route_x(player.global_position.x))

	if _opt("--jzd=") != "":      # the jump skipped the story: replace the leftover street objective
		hud.set_objective("JZD Rudý Říjen: zjisti, kam zmizely krávy")
	for clue in _opt("--clues=").split(",", false):
		if clue in ["d1", "d2", "d3"] and not clue in evidence.found:
			evidence.found.append(clue)
	if _opt("--finale=") != "":      # needs the farm built in frame B and the hero standing on it
		await get_tree().create_timer(0.5).timeout
		(get_node("Part2Setpieces") as Part2Setpieces).finale.debug_jump(_opt("--finale="))

	if _opt("--shot-turn=") != "":
		Part2.set_frame_b(false)
		cam.turn_finished = false
		while director._next < director._encs.size() and float(director._encs[director._next].x) < Part2.JUNCTION_X:
			director._next += 1
		cam.preview_turn(clampf(float(_opt("--shot-turn=")), 0.0, 1.0))
	if _opt("--finale-shot=") != "":      # dev: the JZD saucer, e.g. --finale-shot=up:a.png (escort flying, shield on) or down:b.png (shield down)
		var spec := _opt("--finale-shot=").split(":")
		Part2.set_frame_b(true)
		cam.turn_finished = true
		player.global_position.x = Part2.world_x(1838.0)
		cam.snap()
		while director._next < director._encs.size():
			director._next += 1
		await get_tree().create_timer(1.0).timeout
		var f: JzdFinale = $Part2Setpieces.finale
		f.start()
		f.advance(11.1)
		await get_tree().create_timer(3.5).timeout
		if spec[0] == "down":
			f._queue.clear()
			for e in get_tree().get_nodes_in_group("enemy"):
				e.take_damage(9999)
			await get_tree().create_timer(1.6).timeout
		get_viewport().get_texture().get_image().save_png(spec[1])
		get_tree().quit(0)
	if _opt("--rest-cp=") != "":      # dev: walk into a part-2 rest stop (e.g. --rest-cp=fields), combine with --shot-delay to catch a moment
		for cp in Part2Checkpoints.CHECKPOINTS:
			if cp.id == _opt("--rest-cp="):
				Part2.set_frame_b(float(cp.x) >= Part2.JUNCTION_X)
				cam.turn_finished = Part2.frame_b
				player.global_position.x = Part2.world_x(float(cp.x) - 1.5)
				cam.snap()
				while director._next < director._encs.size():
					director._next += 1
				await get_tree().create_timer(1.0).timeout
				checkpoints._rest(cp)
				if _opt("--rest-shots=") != "":      # e.g. --rest-shots=out.png@0.5,1.5,9: frames from the start of the walk-in, then quit
					var spec := _opt("--rest-shots=").split("@")
					var t := 0.0
					for at in spec[1].split(","):
						await get_tree().create_timer(float(at) - t).timeout
						t = float(at)
						get_viewport().get_texture().get_image().save_png(spec[0].replace(".png", "_%s.png" % at))
					get_tree().quit(0)

# The running gags: a pair crosses the square, the alien can be hit by the hero's rays and a kill pays a bonus.
func _gagtest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	player.locked = false
	player.god = true
	spawner.active = false
	player.set_arena(true)
	player.global_position = Vector3(Level.SQ_X0 + 5.0, 0.05, 3.0)      # short of the trigger that starts the waves (they clear the gags)
	await get_tree().create_timer(2.0).timeout
	for which in ["train", "granny"]:
		var gag := ChaseGag.spawn(self, which)
		await get_tree().create_timer(2.0).timeout
		if not is_instance_valid(gag):
			fails.append("%s gag vanished at once (no route?)" % which)
			continue
		var alien := gag._alien as Node3D
		var start := alien.global_position
		await get_tree().create_timer(1.0).timeout
		if alien.global_position.distance_to(start) < 3.0:
			fails.append("%s gag does not move" % which)
		var p := alien.global_position
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 2.0), p + Vector3(0, 0.8, -2.0), 4)
		var r := get_viewport().world_3d.direct_space_state.intersect_ray(q)
		if r.is_empty() or not r.collider.has_method("take_damage"):
			fails.append("%s alien is not hit by a ray" % which)
		else:
			var kills := Game.kills
			player.ammo = 0
			for k in 8:
				r.collider.take_damage(int(player._w.damage) * 3)
			if Game.kills != kills + 1 or player.ammo != player.max_ammo:
				fails.append("%s: no bonus after the kill (kills %d -> %d, ammo %d)" % [which, kills, Game.kills, player.ammo])
		await get_tree().create_timer(5.0).timeout
		print("GAGTEST ", which, " done")
	print("GAGTEST ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)

func _crowdtest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	player.locked = false
	player.god = true
	spawner.active = false
	player.global_position = Vector3(Level.SQ_X0 + 12.0, 0.05, 3.0)
	await get_tree().create_timer(1.5).timeout
	var crowd := get_tree().get_nodes_in_group("crowd")
	if crowd.size() < 4:
		fails.append("too few townspeople: %d" % crowd.size())
	var before := {}
	for c in crowd:
		before[c] = c.global_position
	await get_tree().create_timer(4.0).timeout
	var moved := 0
	for c in crowd:
		if is_instance_valid(c) and c.global_position.distance_to(before[c]) > 4.0:
			moved += 1
	print("CROWDTEST ", crowd.size(), " people, ", moved, " ran more than 4 m")
	if moved < crowd.size() / 2:
		fails.append("most of the crowd does not run")
	# an explosion in the middle of the crowd: someone drops, someone stumbles or runs for the building, and after a while nobody is stuck
	var victim: CrowdPerson = crowd[0]
	var boom_at := victim.global_position
	var near: Array = []
	for c in get_tree().get_nodes_in_group("crowd"):
		if (c as Node3D).global_position.distance_to(boom_at) < 8.0:
			near.append(c)
	Fx.explosion(boom_at + Vector3(0, 0.5, 0), Color(1.0, 0.45, 0.15), 1.0)
	await get_tree().create_timer(0.5).timeout
	var down := 0
	var other := 0
	for c in near:
		if is_instance_valid(c):
			if c.is_down():
				down += 1
			elif c._was_stumbled or c.is_hiding():
				other += 1
	print("CROWDTEST explosion: ", near.size(), " in range, ", down, " on the ground")
	if down + other < 1:      # each person drops, stumbles or runs for the building at random
		fails.append("nobody in range reacted to the explosion")
	for k in 12:      # keep blasting (each person reacts at most every few seconds) until someone stumbles or runs
		if other > 0:
			break
		await get_tree().create_timer(4.2).timeout
		for c in get_tree().get_nodes_in_group("crowd"):      # blast where somebody still is (the first victim may have run off)
			if is_instance_valid(c) and not c.is_down() and not c.is_hiding():
				boom_at = (c as Node3D).global_position
				break
		Fx.explosion(boom_at + Vector3(0, 0.5, 0), Color(1.0, 0.45, 0.15), 1.0)
		CrowdPerson.shock(get_tree(), boom_at)
		await get_tree().create_timer(0.1).timeout
		for c in get_tree().get_nodes_in_group("crowd"):
			if c._was_stumbled or c.is_hiding():
				other += 1
	print("CROWDTEST stumbled or ran for the building: ", other)
	if other < 1:
		fails.append("nobody stumbled or ran into the building")
	await get_tree().create_timer(8.0).timeout
	var stuck := 0
	for c in get_tree().get_nodes_in_group("crowd"):
		if c.is_down():
			stuck += 1
	print("CROWDTEST still lying after 8 s: ", stuck)
	if stuck > 0:
		fails.append("%d people stuck on the ground" % stuck)
	arena.debug_finish_fight()
	arena._open_door()
	await get_tree().create_timer(20.0).timeout
	var left := get_tree().get_nodes_in_group("crowd").size()
	print("CROWDTEST left on the square after the door opened: ", left)
	if left > crowd.size() / 2:
		fails.append("the crowd did not leave (%d of %d still there)" % [left, crowd.size()])
	if fails.is_empty():
		print("CROWDTEST OK")
	else:
		for f in fails:
			print("CROWDTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev: a street barricade that takes enough bolts collapses, stops being cover and the neighbours behind it run into their house.
func _barricadetest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	level.activate_phase2(true)
	await get_tree().create_timer(1.0).timeout
	var site: BarricadeSite = null
	var guards: Array[Npc] = []
	for s2 in level.sites:
		var g: Array[Npc] = []
		for n in get_tree().get_nodes_in_group("npc"):
			if (n as Npc).protected and absf(n.global_position.x - s2.site_x) < 2.0:
				g.append(n)
		if not g.is_empty():
			site = s2
			guards = g
			break
	if site == null:
		fails.append("no barricade with neighbours behind it")
	else:
		var covers_before := Game.covers.size()
		var n_hits := 0
		var stages: Array[int] = [site.stage]
		while not site.broken and n_hits < 100:
			site.take_hit(8)
			n_hits += 1
			if site.stage != stages[-1]:
				stages.append(site.stage)
			if site.stage == 3 and site.warnings_said == 0 and not site.broken:
				site.take_hit(0)      # more shots in the last stage must not repeat the warning
				await get_tree().create_timer(9.0).timeout
				print("BARRICADETEST warnings said: ", site.warnings_said)
				if site.warnings_said != 3:
					fails.append("expected exactly 3 warning lines, got %d" % site.warnings_said)
		print("BARRICADETEST stages: ", stages)
		if stages != [0, 1, 2, 3]:
			fails.append("stages out of order: %s" % [stages])
		if site.warnings_said != 3:
			fails.append("warning count %d at the end" % site.warnings_said)
		print("BARRICADETEST collapsed after ", n_hits, " hits, ", guards.size(), " neighbours behind")
		if not site.broken:
			fails.append("barricade never collapsed")
		if Game.covers.size() != covers_before - 1:
			fails.append("cover was not removed (%d -> %d)" % [covers_before, Game.covers.size()])
		await get_tree().create_timer(6.0).timeout
		for g in guards:
			if not g.fleeing:
				fails.append("a neighbour did not flee")
			elif g.visible:
				fails.append("a neighbour is still visible after the run")
	if fails.is_empty():
		print("BARRICADETEST OK")
	else:
		for f in fails:
			print("BARRICADETEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev: breakable cover on the square: every piece is found, takes damage in stages and collapses into rubble that no longer blocks.
func _covertest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(2.0).timeout
	var pieces := level.find_children("*", "Solid", true, false).filter(func(n): return n.has_meta("hp"))
	if pieces.size() != Square.COVER.size():
		fails.append("found %d breakable pieces, expected %d" % [pieces.size(), Square.COVER.size()])
	for k in ["bags", "planter", "wreck"]:
		var so: Solid = null
		for n in pieces:
			if n.get_meta("kind") == k:
				so = n
				break
		if so == null:
			fails.append("no %s found" % k)
			continue
		var vis: Array = so.get_meta("vis")
		if vis.is_empty():
			fails.append("%s has no visuals" % k)
		var n_hits := 0
		while so.collision_layer != 0 and n_hits < 200:
			Destructible.hit(so, so.global_position, 3)
			n_hits += 1
		print("COVERTEST ", k, " collapsed after ", n_hits, " hits, ", vis.size(), " visuals")
		if so.collision_layer != 0:
			fails.append("%s never collapsed" % k)
	await get_tree().create_timer(1.0).timeout
	if fails.is_empty():
		print("COVERTEST OK")
	else:
		for f in fails:
			print("COVERTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev: aliens on the square must get around the cover (a runner and a heavy in an alley behind the buildings) and a drone must fly over it.
func _navtest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	player.locked = false
	player.god = true
	spawner.active = false
	arena.set_physics_process(false)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	player.global_position = Vector3(Level.SQ_X0 + 12.0, 0.05, 3.0)
	await get_tree().create_timer(1.0).timeout
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	player.set_arena(true)
	player.arena_min = Vector2(-1e9, -1e9)
	player.arena_max = Vector2(1e9, 1e9)
	player.global_position = Vector3(Square.KD_X, 0.05, -50.0)      # in the alley behind the buildings: the straight line runs into the culture house
	var set: Array[Enemy] = []
	for k in ["runner", "heavy", "drone"]:
		var e := Enemy.new()
		e.arena = true
		e.setup(k)
		e.position = Vector3(Square.KD_X + (-1.0 if k == "heavy" else 1.0), 0.1 if k != "drone" else 1.4, -29.5)
		add_child(e)
		set.append(e)
	var closest := {"runner": INF, "heavy": INF, "drone": INF}
	var peak := 0.0
	for i in 1500:
		await get_tree().physics_frame
		for e in set:
			if is_instance_valid(e) and not e.dead:
				closest[e.kind] = minf(closest[e.kind], e.global_position.distance_to(player.global_position))
				if e.kind == "drone":
					peak = maxf(peak, e.global_position.y)

	print("NAVTEST closest ", closest, " drone peak ", peak)
	if closest.runner > 2.0:
		fails.append("runner did not get around the buildings (%.1f m)" % closest.runner)
	if closest.heavy > 10.0:
		fails.append("heavy did not get around the buildings (%.1f m)" % closest.heavy)
	if closest.drone > 9.0:
		fails.append("drone did not reach the hero (%.1f m)" % closest.drone)
	if fails.is_empty():
		print("NAVTEST OK")
	else:
		for f in fails:
			print("NAVTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev: exercise all three death sequences and the bounded ground decal pool.
func _deathtest() -> void:
	spawner.active = false
	var made: Array[Enemy] = []
	var near := float(_opt("--death-x=")) if _opt("--death-x=") != "" else 16.0      # --death-x=5 drops them in view for a video
	for i in 3:
		var enemy := Enemy.new()
		enemy.setup(["runner", "heavy", "drone"][i])
		enemy.position = player.global_position + Vector3(near + i * 3.0, 1.8, 0.0)      # clear street: no ladder shaft in the ground
		add_child(enemy)
		made.append(enemy)
		call_deferred("_kill_test_enemy", enemy)
	var failures: Array[String] = []
	var checked := {}      # the floor test runs the moment a ragdoll freezes: the saucer then carries the body down into the ground
	var waited := 0.0
	while waited < 4.0 and checked.size() < 2:
		await get_tree().process_frame
		waited += get_process_delta_time()
		for i in 2:
			var enemy := made[i]
			if not checked.has(i) and is_instance_valid(enemy) and enemy._bone_sim and enemy._ragdoll_done:
				# skinned runner: the physical bones lie on the floor, the hips not hovering, nothing sunk through
				checked[i] = true
				var bk: String = ["runner", "heavy", "drone"][i]
				for bn in enemy._bone_phys:
					var by: float = (enemy._bone_phys[bn] as PhysicalBone3D).global_position.y
					if by < enemy._floor_y - 0.2:
						failures.append("bone %s below floor %.2f < %.2f (bones, %s)" % [bn, by, enemy._floor_y, bk])
				var hy: float = (enemy._bone_phys["Hips"] as PhysicalBone3D).global_position.y
				if hy > enemy._floor_y + 0.8:
					failures.append("hips hang in the air %.2f (bones, %s)" % [hy, bk])
				continue
			if checked.has(i) or not is_instance_valid(enemy) or enemy._ragdoll_bodies.is_empty():
				continue
			var all_frozen := true
			for body in enemy._ragdoll_bodies:
				if not body.freeze:
					all_frozen = false
					break
			if not all_frozen:
				continue
			checked[i] = true
			var kind: String = ["runner", "heavy", "drone"][i]
			for body in enemy._ragdoll_bodies:
				# the picture of every part must rest on or above the floor: a part that tunnelled through ends metres below it
				var low: float = enemy._visual_low_y(body.get_node("Visual"))
				if low < enemy._floor_y - 0.15:
					failures.append("part below floor %.2f < %.2f (D, %s)" % [low, enemy._floor_y, kind])
				if low > enemy._floor_y + 0.9 and body == enemy._ragdoll_torso:
					failures.append("torso hangs in the air %.2f (D, %s)" % [low, kind])
				if absf(body.global_position.z) > 0.01:
					failures.append("physics body left the floor plane z=%.2f (D, %s)" % [body.global_position.z, kind])
	for i in 2:
		if not checked.has(i):
			failures.append("not frozen within 4s (D, %s)" % ["runner", "heavy"][i])
	await get_tree().create_timer(6.0).timeout
	var bodies := get_tree().get_nodes_in_group("ragdoll_body").size()
	var decals := get_tree().get_nodes_in_group("death_decal").size()
	for i in made.size():
		if is_instance_valid(made[i]):
			failures.append("node survived 10s (D, %s)" % ["runner", "heavy", "drone"][i])
	if bodies > 64:
		failures.append("%d rigid bodies remain (D, all)" % bodies)
	if decals > 24:
		failures.append("%d stains remain (D, all)" % decals)
	if failures.is_empty():
		print("DEATHTEST OK")
	else:
		for reason in failures:
			print("DEATHTEST FAIL: ", reason)
	get_tree().quit(0 if failures.is_empty() else 1)

# Dev: a close camera on the neighbour with the cap from the side missions (x 110, stand mode): he looks round, waves, walks a few
# metres, turns, walks back and runs (the skinned HumanRig is the default, --no-rig-villager for the rigid one; needs a window).
func _npcshow() -> void:
	spawner.active = false
	await get_tree().create_timer(1.0).timeout
	var nm := level.get_node_or_null("NeighborMissions")
	if nm == null:
		get_tree().quit()
		return
	var n: Npc = nm.people[0]
	if _opt("--npcshow-model=") != "":      # e.g. milan: a fresh standing one of that model in place of the cap neighbour
		var nn := Npc.new()
		nn.setup(_opt("--npcshow-model="), false, "stand", 1)
		nn.position = Vector3(n.global_position.x + 1.5, 0.0, 0.9)
		level.add_child(nn)
		n.visible = false
		n = nn
	var want := _opt("--npcshow-mode=")      # window / cover: the nearest neighbour posted that way, a runner nearby so he aims and fires
	if want != "":
		var best := INF
		for c in get_tree().get_nodes_in_group("npc"):
			var cn := c as Npc
			if cn and cn.mode == want and cn.armed and absf(cn.global_position.x - 70.0) < best:
				best = absf(cn.global_position.x - 70.0)
				n = cn
		player.global_position = Vector3(n.global_position.x - 4.0, 0.2, 0.0)
		var cam_w := Camera3D.new()
		cam_w.fov = 30.0
		add_child(cam_w)
		cam_w.make_current()
		var c0 := n.global_position + Vector3(0, 0.9, 0)
		cam_w.global_position = Vector3(c0.x + 1.5, c0.y + 0.6, maxf(c0.z, 0.0) + 7.0)
		cam_w.look_at(c0)
		var e := Enemy.new()
		e.setup("runner")
		e.position = Vector3(n.global_position.x + 9.0, 0.1, 0.0)
		add_child(e)
		e.hp = 100000
		await get_tree().create_timer(9.0).timeout
		get_tree().quit()
		return
	n.global_position.z = 0.9      # out on the pavement, in front of the garden fence
	player.global_position = Vector3(n.global_position.x - 6.0, 0.2, 0.0)
	var dc := Camera3D.new()
	dc.fov = 35.0
	add_child(dc)
	dc.make_current()
	var follow := func():
		var c := n.global_position + Vector3(0, 0.9, 0)
		dc.global_position = c + Vector3(1.2, 0.3, 4.2)
		dc.look_at(c)
	var x0 := n.global_position.x
	var steps := [[1.5, 0.0, 0.0], [1.5, 0.0, 1.4], [0.6, 0.0, 0.0], [2.5, 3.0, 0.0], [0.6, 3.0, 0.0], [2.5, 0.0, 0.0], [1.5, 5.0, 0.0], [1.0, 5.0, 0.0]]      # [seconds, x offset to reach, right-arm wave]
	for st in steps:
		var t := 0.0
		var from := n.global_position.x
		var to := x0 + float(st[1])
		if absf(to - from) > 0.1:
			n.facing = 1 if to > from else -1
		while t < float(st[0]):
			await get_tree().process_frame
			var d := get_process_delta_time()
			t += d
			n.global_position.x = lerpf(from, to, smoothstep(0.0, 1.0, t / float(st[0])))
			n.gesture_r = float(st[2]) * (0.8 + 0.4 * sin(t * 9.0)) if float(st[2]) > 0.0 else 0.0
			follow.call()
	get_tree().quit()

# Dev: a close camera on one runner (the skinned AlienRig model): it runs in to the hero, swipes, is hit twice and dies (needs a window, use with --god).
func _runnershow() -> void:
	spawner.active = false
	await get_tree().create_timer(1.0).timeout
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	player.locked = true
	var e := Enemy.new()
	e.setup(_opt("--showkind=") if _opt("--showkind=") != "" else "runner")      # --showkind=heavy
	e.position = player.global_position + Vector3(9.0, 0.1, 0.0)
	add_child(e)
	e.hp = 100000      # the neighbours in the windows shoot too: only the scripted hits count
	var dc := Camera3D.new()
	dc.fov = 40.0
	add_child(dc)
	dc.make_current()
	var t := 0.0
	var hit := [2.6, 3.4]
	while t < 8.5 and is_instance_valid(e):
		await get_tree().process_frame
		t += get_process_delta_time()
		var c := e.global_position + Vector3(0, 0.9, e._vz)
		dc.global_position = dc.global_position.lerp(c + Vector3(0.0, 0.6, 5.5), 0.2) if t > 0.05 else c + Vector3(0.0, 0.6, 5.5)
		dc.look_at(c)
		if not hit.is_empty() and t > float(hit[0]):
			hit.pop_front()
			e.take_damage(6, "", player)
		if t > 5.0 and not e.dead:
			e.hp = 1
			e.take_damage(9999, "", player)
	get_tree().quit()

# Dev: aliens running out of a side street (Spawner._spawn_from_side_street / Enemy.emerge_from): out of reach on the way, on the lane afterwards.
func _emergetest() -> void:
	spawner.active = false
	var failures: Array[String] = []
	if level.side_streets.is_empty():
		failures.append("the level has no side streets")
	else:
		var sx: float = level.side_streets[0]
		player.global_position = Vector3(sx - 12.0, 0.5, 0.0)
		await get_tree().create_timer(0.5).timeout
		var found := spawner._side_street_x(sx - 12.0, 12.0)
		if is_nan(found):
			failures.append("Spawner finds no side street near the hero")
		for kind in ["runner", "heavy"]:
			var enemy := Enemy.new()
			enemy.setup(kind)
			enemy.position = Vector3(sx, 0.1, 0.0)
			enemy.emerge_from(25.0)
			add_child(enemy)
			await get_tree().create_timer(0.3).timeout
			enemy.take_damage(10)
			if enemy.hp != int(enemy.cfg.hp):
				failures.append("%s took damage while still in the side street" % kind)
			if enemy.collision_layer != 0:
				failures.append("%s is targetable in the side street" % kind)
			var waited := 0.0
			while enemy.is_emerging() and waited < 12.0:
				await get_tree().process_frame
				waited += get_process_delta_time()
			if enemy.is_emerging():
				failures.append("%s did not reach the street within 12 s (z %.1f)" % [kind, enemy._vz])
			elif absf(enemy.position.x - sx) > 1.5 or enemy.collision_layer != 4:
				failures.append("%s: bad state after emerging (x %.1f, layer %d)" % [kind, enemy.position.x, enemy.collision_layer])
			enemy.queue_free()
	print("EMERGETEST OK" if failures.is_empty() else "EMERGETEST FAIL: " + "; ".join(failures))
	get_tree().quit(0 if failures.is_empty() else 1)

# Dev: alien bolts that miss the hero burn into the ground and the front of a family house (Projectile._scorch, HouseDamage).
func _bolttest() -> void:
	spawner.active = false
	var failures: Array[String] = []
	var hx := 0.0
	for h in level._houses:
		if Level.FAMILY.has(h[0]) and h[1] > 40.0:
			hx = h[1]
			break
	player.global_position = Vector3(hx, 0.5, 0.0)
	await get_tree().create_timer(0.5).timeout
	var cases := {"ground": [Vector3(hx + 20.0, 1.0, 1.0), Vector3(0.0, -8.0, -1.0)], "house": [Vector3(hx, 1.6, 3.7), Vector3(0.0, 0.0, -8.0)]}
	for name in cases:
		var before := HitMarks._marks.size()
		var p := Projectile.make()
		p.velocity = cases[name][1]
		get_tree().current_scene.add_child(p)
		p.global_position = cases[name][0]
		await get_tree().create_timer(1.6).timeout
		if HitMarks._marks.size() <= before:
			failures.append("no scorch left by the %s bolt" % name)
		if p.is_inside_tree():
			failures.append("the %s bolt flies on" % name)
	print("BOLTTEST OK" if failures.is_empty() else "BOLTTEST FAIL: " + "; ".join(failures))
	get_tree().quit(0 if failures.is_empty() else 1)

func _kill_test_enemy(enemy: Enemy) -> void:
	if is_instance_valid(enemy):
		enemy.take_damage(999)

# Dev: the square. Walks onto it, checks the mode switch, the first wave (aliens on the floor in X and Z, one reaches the hero), the end of the
# fight, the opening door and the win by reaching the Central Committee building.
func _arenatest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	player.locked = false
	player.set_gun(true)
	spawner.active = false
	player.global_position = Vector3(Level.SQ_X0 + 12.0, 0.05, 3.0)
	await get_tree().create_timer(1.0).timeout
	if not player.arena:
		fails.append("hero did not switch to the arena mode")
	if arena.state == Arena.State.OFF:
		fails.append("the arena did not start")
	await get_tree().create_timer(6.0).timeout
	var alive := get_tree().get_nodes_in_group("enemy")
	if alive.is_empty():
		fails.append("no aliens in wave 1")
	else:
		var off_plane := false
		for n in alive:
			if absf((n as Node3D).global_position.z) > 1.5:
				off_plane = true
		if not off_plane:
			fails.append("aliens stay on the hero's plane")
	# the hero shoots north and the shot must fire without error
	player.test_aim_enabled = true
	player.test_aim = Vector2(0, 1)
	await get_tree().physics_frame
	player.shoot()
	arena.debug_finish_fight()
	await get_tree().create_timer(0.5).timeout
	if arena.state != Arena.State.OPEN:
		fails.append("the door did not open")
	player.global_position = Vector3(Square.DOOR.x, 1.3, Square.DOOR.z + 1.0)
	await get_tree().create_timer(0.5).timeout
	# the door starts the Committee briefing: the flintlock is taken, and after the (skipped) scene the hero is out on the road with it back
	if not _uv_scene_started:
		fails.append("reaching the door did not start the Committee briefing")
	else:
		var waited := 0.0
		while player.has_gun and waited < 90.0:      # the flintlock is laid on the table at the door, some way into the scene
			await get_tree().create_timer(0.5).timeout
			waited += 0.5
		for n in get_children():
			if n is UvScene:
				if player.has_gun:
					fails.append("the hero still has the gun in the briefing room")
				n._skip = true
		await get_tree().create_timer(7.0).timeout
		if player.locked or not player.has_gun:
			fails.append("after the briefing the hero is still locked or has no gun (locked %s, gun %s)" % [player.locked, player.has_gun])
		for n in get_children():
			if n is UvScene:
				fails.append("the briefing scene did not clean up")
	if fails.is_empty():
		print("ARENATEST PASS")
	else:
		for f in fails:
			print("ARENATEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

func _it(id: String) -> Dictionary:
	for it in level.interactables:
		if it.id == id:
			return it
	return {}

# Dev: jumps to the moment Kája has the gun and walks to the door; checks Milan's call, the exit and the house swap.
func _exittest() -> void:
	await get_tree().create_timer(7.0).timeout        # title card + the wake-up film
	story.skip_cine()                                 # Kája is at the phone; the call runs (~22 s) and gives the hero back
	await get_tree().create_timer(27.0).timeout
	Sfx.stop_loop("phone")
	story.stage = "gun"
	player.locked = false
	player.global_position = Vector3(-1.5, 0.05, 0)
	await get_tree().create_timer(30.0).timeout
	var ok: bool = level.exterior.visible and not level.interior.visible and not player.locked and player.global_position.x > 1.5 and story.stage == "done" and hud._card == null      # the title card has faded out
	print("EXITTEST ", "PASS" if ok else "FAIL", " x=%.1f stage=%s exterior=%s interior=%s locked=%s" % [player.global_position.x, story.stage, level.exterior.visible, level.interior.visible, player.locked])
	get_tree().quit(0 if ok else 1)

func _introtest() -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(7.0).timeout        # title card (~4.4 s), the phone rings, Kája wakes up and walks to the phone by himself
	if not player.locked or story.stage != "ring":
		fails.append("the wake-up film should be running (locked=%s stage=%s)" % [player.locked, story.stage])
	story.interact(_it("window"))                      # while the phone rings the window is not available
	await get_tree().create_timer(0.5).timeout
	if story.looked or story.stage != "ring":
		fails.append("window worked before the phone call")
	story.skip_cine()                                  # Enter skips the rest of the film: Kája is at the phone and picks up
	await get_tree().create_timer(2.0).timeout
	if absf(player.global_position.y - 0.05) > 0.3 or player.global_position.x > -4.0:
		fails.append("Kája is not at the phone after the film (x=%.1f y=%.1f)" % [player.global_position.x, player.global_position.y])
	await get_tree().create_timer(25.0).timeout        # Milan's call
	if story.stage != "search" or player.locked:
		fails.append("the phone call did not finish (stage=%s locked=%s)" % [story.stage, player.locked])
	if absf(player.global_position.z) > 0.1:
		fails.append("Kája did not step back into the lane after the call (z=%.2f)" % player.global_position.z)
	if not level.ladder.visible:
		fails.append("the loft stairs should be there from the start")
	player.global_position = Vector3(-6.3, 0.05, 0)
	await get_tree().create_timer(0.3).timeout
	story.interact(_it("window"))      # optional: it neither blocks nor advances anything
	await get_tree().create_timer(11.5).timeout
	if not story.looked or story.stage != "search" or story.thought:
		fails.append("window look changed the story (stage=%s thought=%s)" % [story.stage, story.thought])
	for id in ["bed", "wardrobe", "fridge", "sofa"]:
		story.interact(_it(id))
		for w in 40:      # he walks to the spot, rummages and steps back (from the window the bed is 6 m away)
			await get_tree().create_timer(0.25).timeout
			if not story._busy and not player.locked:
				break
	if story.searched.size() != 4:
		fails.append("searched count %d" % story.searched.size())
	await get_tree().create_timer(5.0).timeout
	if not story.thought:
		fails.append("Kája did not think of the loft after four searched spots")
	player.global_position = Vector3(-1.5, 0.05, 0)
	await get_tree().create_timer(0.5).timeout
	story.interact(_it("stairs_up"))
	await get_tree().create_timer(8.0).timeout
	if absf(player.global_position.y - Level.F2) > 0.3 or not player.is_on_floor():
		fails.append("not on the second floor (y=%.2f floor=%s)" % [player.global_position.y, player.is_on_floor()])
	player.global_position = Vector3(-1.5, Level.F2 + 0.05, 0)
	await get_tree().create_timer(0.5).timeout
	story.interact(_it("hatch_up"))
	await get_tree().create_timer(6.0).timeout
	if absf(player.global_position.y - Level.F3) > 0.3 or not player.is_on_floor():
		fails.append("not in the loft (y=%.2f floor=%s)" % [player.global_position.y, player.is_on_floor()])
	player.global_position = Vector3(-13.0, Level.F3 + 0.05, 0)
	await get_tree().create_timer(0.5).timeout
	story.interact(_it("bundle"))
	await get_tree().create_timer(6.0).timeout
	if not player.has_gun or story.stage != "gun":
		fails.append("gun not found (stage=%s)" % story.stage)
	player.global_position = Vector3(-1.5, Level.F3 + 0.05, 0)
	await get_tree().create_timer(0.5).timeout
	story.interact(_it("hatch_down"))
	await get_tree().create_timer(6.5).timeout
	player.global_position = Vector3(-1.5, Level.F2 + 0.05, 0)
	await get_tree().create_timer(0.3).timeout
	story.interact(_it("stairs_down"))
	player.health = 9999      # the test only watches the exit; the first aliens must not finish the idle hero meanwhile
	# The scripted exit now includes the camera move, door, walk, fade to the street and conversation.
	await get_tree().create_timer(36.0).timeout
	if Game.state != Game.State.PLAY:
		fails.append("state is not PLAY (x=%.1f state=%d stage=%s)" % [player.global_position.x, Game.state, story.stage])
	if player.global_position.x < 1.5 or player.locked:
		fails.append("player did not leave the house (x=%.1f locked=%s)" % [player.global_position.x, player.locked])
	if fails.is_empty():
		print("INTROTEST PASS")
	else:
		for f in fails:
			print("INTROTEST FAIL: ", f)
	get_tree().quit(0 if fails.is_empty() else 1)

# Dev: plays the Committee scene in real time and saves screenshots at the given seconds: --uvshot=1,6,12 -> /tmp/uvs_<t>.png (needs a window).
func _uvshot() -> void:
	await get_tree().create_timer(5.5).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
		await get_tree().create_timer(0.5).timeout
	Engine.max_physics_steps_per_frame = 240      # slow dev machine: let the cutscene clock follow the wall clock
	spawner.active = false      # as in _play_uv_scene: the fight on the square must not hurt the hero behind the briefing
	player.set_invulnerable()
	for n in get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	var cutscene := UvScene.new()
	add_child(cutscene)
	cutscene.play(player, cam, hud)
	var t0 := Time.get_ticks_msec()
	for tt in _opt("--uvshot=").split(","):
		var target := float(tt)
		while float(Time.get_ticks_msec() - t0) / 1000.0 < target:
			Engine.time_scale = 1.0      # the fight behind the scene may leave a slow-motion hit-stop running
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png((_opt("--uvshot-outdir=") if _opt("--uvshot-outdir=") != "" else "/tmp").path_join("uvs_%s.png" % tt))
	get_tree().quit()

# Dev, for tools/record.sh (video clips): --start-x=<m> puts the hero (and the camera) there; --clip-exit plays the leave-the-house scene from the moment Kája
# has the gun (stairs down, door, Milan); --clip-win ends the fight on the square at once, so the Committee scene starts. Combine with --autoplay --god.
func _clip() -> void:
	await get_tree().create_timer(0.2).timeout
	if _opt("--start-x=") != "":
		player.global_position.x = float(_opt("--start-x="))
		cam.snap()
	if _flag("--clip-exit"):
		await get_tree().create_timer(5.3).timeout
		story.stage = "gun"
		player.has_gun = true
		player.locked = false
		player.global_position = Vector3(-1.5, Level.F2 + 0.05, 0)
		await get_tree().create_timer(0.3).timeout
		story.interact(_it("stairs_down"))
	if _flag("--clip-milan"):      # the street part of the exit scene only (use with --skipintro --god)
		player.has_gun = true
		level._milan()      # --skipintro already removed him
		level.milan.visible = false
		player.global_position = Vector3(-1.0, 0.05, 0)
		cam.snap()
		story._exit_house()
	if _flag("--clip-win"):
		player.set_arena(true)
		arena.debug_finish_fight()
		player.global_position = Vector3(Square.DOOR.x, 1.3, Square.DOOR.z + 1.0)
		cam.snap()
# Real input/physics approach, timed orbit and an uninterrupted walk to the hunter.
func _turntest() -> void:
	await get_tree().create_timer(0.3).timeout
	if Game.state != Game.State.PLAY:
		story.skip()
	spawner.active = false
	player.locked = false
	player.god = true
	begin_part2()
	var fails: Array[String] = []
	while director._next < director._encs.size() and float(director._encs[director._next].x) < Part2.JUNCTION_X:
		director._next += 1
	player.global_position = Vector3(Part2.JUNCTION_X - 2, 0.05, 0)
	player.bot = true
	player.test_aim_enabled = true
	player.test_aim = Vector2.RIGHT
	cam.snap()
	var began := false
	var lock_frames := 0
	for frame in 360:
		player.inp.move = 1.0
		await get_tree().physics_frame
		if cam.turning:
			began = true
			lock_frames += 1
			if not player.locked or absf(player.global_position.z) > 0.001:
				fails.append("orbit lost lock or z=0")
		if cam.turn_finished:
			break
	if not began or not cam.turn_finished or not Part2.frame_b:
		fails.append("approach/orbit/swap did not finish")
	if absf(player.global_position.x - (Part2.JUNCTION_X + Part2.FRAME_B_X)) > 0.3 or cam.view_yaw != 0.0 or player.locked:
		fails.append("swap position/camera/unlock incorrect")
	if lock_frames < 175 or lock_frames > 182:
		fails.append("orbit duration is not 3 seconds: %d ticks" % lock_frames)
	if Game.level_max_x != Part2.world_x(Part2.MAX_X):
		fails.append("spawner/player bounds did not follow B")
	if cam.swap_screen_error > 0.1:
		fails.append("hero jumped on screen at swap: %.3f px" % cam.swap_screen_error)
	if cam.swap_scenery_error > 0.1:
		fails.append("junction geometry jumped: %.3f px" % cam.swap_scenery_error)
	var spawned_in_b := false
	var forest_started := false
	var clue_reached := false
	for frame in 7200:
		player.inp.move = 1.0
		for enemy in get_tree().get_nodes_in_group("enemy"):
			if enemy.global_position.x >= Part2.JUNCTION_X + Part2.FRAME_B_X - 30:
				spawned_in_b = true
			(enemy as Enemy).take_damage(9999)
		await get_tree().physics_frame
		if not director.active.is_empty() and director.active.zone == "forest":
			forest_started = true
		var rx := Part2.route_x(player.global_position.x)
		if rx >= 1667.2 and not director.is_fighting():
			player.inp.move = 0.0
			player.velocity = Vector3.ZERO
			player.global_position.x = Part2.world_x(1664.0)      # the hunter's prompt stands at 1664 since 69cd544 (the forest clue at 1668 is gone)
			await get_tree().physics_frame
			var near := level.nearest_interactable()
			if near.get("id", "") == "hunter_talk":
				$Part2Cast.interact(near)
				clue_reached = true
			break
		if rx > 1671:
			break
	if not spawned_in_b:
		fails.append("no enemies spawned on B floor within B bounds")
	if not forest_started or not clue_reached:
		fails.append("forest encounter/hunter unreachable or not interactive")
	var env_controller := get_node("Part2EnvController") as Part2EnvController
	if absf(env_controller._last_x - Part2.route_x(player.global_position.x)) > 1.0:
		fails.append("environment sampled world X instead of route X")
	if evidence.cam.focus_active and absf(evidence.cam.focus_pos.x - Part2.world_x(1668)) > 0.01:
		fails.append("clue focus used route coordinates")
	print("TURNTEST ", "OK" if fails.is_empty() else "FAIL: " + "; ".join(fails), " route_x=", Part2.route_x(player.global_position.x), " orbit_ticks=", lock_frames, " swap_error_px=", cam.swap_screen_error, " scenery_error_px=", cam.swap_scenery_error)
	get_tree().quit(0 if fails.is_empty() else 1)
