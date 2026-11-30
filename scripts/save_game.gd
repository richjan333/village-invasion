extends Node
# Autoload "Save": save slots, the autosave and the hand-over of a loaded save to Main.
#
# A save is a point of the story (a stage = a `--start=` name of scripts/main.gd), optionally an exact route x (rests and plain stretches of road),
# the weapons Kája carries, the clues found in part 2 and the counters. Slot 0 is the autosave (a new part, a rest), slots 1..SLOTS are the player's.
# Autosaving works only in a run that began from the menu (or with --save-on), so dev launches (--start=..., screenshots, tests) never touch the saves.
# `--save-dir=<dir>` moves the files elsewhere (tests).

signal saved(slot: int)

const AUTO := 0
const SLOTS := 3
const VERSION := 1
const GAME_SCENE := "res://scenes/main.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
const PARTS := {1: "Soumrak nad vesnicí", 2: "Kam zmizely krávy?", 3: "Čmelák", 4: "Talíř"}
# id = the name `--start=` knows; exact = the saved x may be used (not in fights with set pieces, cutscenes and on the tower floors)
const STAGES := [
	{"id": "ulice", "part": 1, "name": "Ulice", "exact": true},
	{"id": "rodinne", "part": 1, "name": "Rodinné domky", "exact": true},
	{"id": "sidliste", "part": 1, "name": "Sídliště", "exact": true},
	{"id": "stara", "part": 1, "name": "Stará zástavba", "exact": true},
	{"id": "tuzex", "part": 1, "name": "Tuzex", "exact": true},
	{"id": "sidliste2", "part": 1, "name": "Druhé sídliště", "exact": true},
	{"id": "okraj", "part": 1, "name": "Okraj obce", "exact": true},
	{"id": "namesti", "part": 1, "name": "Náměstí", "exact": false},
	{"id": "uv", "part": 1, "name": "Před Výborem", "exact": false},
	{"id": "estate", "part": 2, "name": "Sídliště za ÚV", "exact": true},
	{"id": "industry", "part": 2, "name": "Průmyslová zóna", "exact": true},
	{"id": "fields", "part": 2, "name": "Pole", "exact": true},
	{"id": "forest", "part": 2, "name": "Les", "exact": true},
	{"id": "jzd", "part": 2, "name": "JZD Rudý říjen", "exact": false},
	{"id": "bozenka", "part": 3, "name": "U tety Boženky", "exact": false},
	{"id": "zetor", "part": 3, "name": "Polní cesta", "exact": true},
	{"id": "les3", "part": 3, "name": "Les za družstvem", "exact": true},
	{"id": "pole3", "part": 3, "name": "Pole u letiště", "exact": true},
	{"id": "letiste", "part": 3, "name": "Agroletiště", "exact": true},
	{"id": "vez", "part": 3, "name": "Letištní věž", "exact": false},
	{"id": "hangar", "part": 3, "name": "Hangár", "exact": false},
	{"id": "let", "part": 3, "name": "Let Čmelákem", "exact": false},
	{"id": "talir", "part": 4, "name": "Paluba talíře", "exact": false},
	{"id": "chodba", "part": 4, "name": "Chodba", "exact": true},
	{"id": "laborator", "part": 4, "name": "Laboratoř", "exact": true},
	{"id": "reaktor", "part": 4, "name": "Reaktor", "exact": false},
	{"id": "sklad", "part": 4, "name": "Hala dobytka", "exact": true},
	{"id": "strojovna", "part": 4, "name": "Strojovna", "exact": true},
	{"id": "mustek", "part": 4, "name": "Můstek", "exact": false},
	{"id": "pristani", "part": 4, "name": "Přistání u družstva", "exact": false},
]

var dir := "user://saves"
var in_game := false          # a run is on that may autosave (it began from the menu)
var pending := {}             # the save being loaded; Main reads it once
var progress := {}            # the latest point of this run: {stage, x?, place}
var run := {"clues": [], "kills": 0, "alien": ""}      # alien: the letters of the crew's script learned in part 4 (AlienScript.learned)
var hero := {}                # {weapon, owned}: refreshed by Main before every write
var playtime := 0.0
var run_has_autosave := false # this run has an autosave to retry from (after a death)
var _args_given := false      # Main has had the start flags of the pending save (the flight and the landing come back to Main: no second start)
var collector := Callable()   # set by Main: refreshes progress / run / hero from the live game before a write
var spot_is_live := true     # the last write could take the hero's own spot (false: a fight / cutscene / death, the older safe point is written)
var snapshot: Image = null    # the picture for the slot thumbnail while a menu covers the game (Pause sets it); else the live view is taken

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var boot_slot := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save-dir="):
			dir = a.trim_prefix("--save-dir=")
		elif a == "--save-on":
			in_game = true
		elif a.begins_with("--load-slot="):      # dev / tests: start the game as if this slot had been loaded from the menu
			boot_slot = int(a.trim_prefix("--load-slot="))
		elif a.begins_with("--perfprobe="):      # dev: frame time / draw calls (scripts/dev/perf_probe.gd), kept here so it survives scene changes
			add_child.call_deferred(load("res://scripts/dev/perf_probe.gd").new())
	if boot_slot >= 0 and not _prepare_load(boot_slot):
		push_warning("--load-slot=%d: no such save" % boot_slot)

func _process(delta: float) -> void:
	if in_game:
		playtime += delta

# ------------------------------------------------------------------ stages

func stage_index(id: String) -> int:
	for i in STAGES.size():
		if STAGES[i].id == id:
			return i
	return -1

func stage_info(id: String) -> Dictionary:
	var i := stage_index(id)
	return STAGES[i] if i >= 0 else {}

# "Les – v lesnickém přístřešku" / "Les"
func place_text(data: Dictionary) -> String:
	var info := stage_info(String(data.get("stage", "")))
	if info.is_empty():
		return "?"
	var place := String(data.get("place", ""))
	return "%s – %s" % [info.name, place] if place != "" else String(info.name)

func part_text(data: Dictionary) -> String:
	var info := stage_info(String(data.get("stage", "")))
	var part := int(info.get("part", 0))
	return "%d. část – %s" % [part, PARTS.get(part, "")] if part > 0 else ""

# ------------------------------------------------------------------ progress of the running game

# A new point. Never goes back to an earlier stage (the hero may walk back), but a later point of the same stage replaces the earlier one.
func note_progress(stage: String, x: Variant = null, place := "") -> void:
	var i := stage_index(stage)
	if i < 0:
		return
	var cur := stage_index(String(progress.get("stage", "")))
	if i < cur:
		return
	progress = {"stage": stage, "place": place}
	if x != null and bool(STAGES[i].exact):
		progress["x"] = snappedf(float(x), 0.1)

# Called when a new part begins and at a rest: notes the point and writes the autosave.
func checkpoint(stage: String, x: Variant = null, place := "") -> void:
	if not in_game:
		return
	var before := progress.duplicate()
	note_progress(stage, x, place)
	if progress != before:
		autosave()

# One line for the pause menu: what a manual save will hold and where a load of it starts.
func save_note() -> String:
	if not can_write():
		return ""
	var where := place_text(progress)
	var info := stage_info(String(progress.get("stage", "")))
	var txt := "Uloží se: %s." % where
	if not spot_is_live:
		txt = "Teď to nejde přesně (boj nebo scéna). Uloží se poslední bezpečné místo: %s." % where
	if not progress.has("x"):
		txt += " Po načtení začneš na začátku tohoto úseku."
	elif bool(info.get("exact", false)):
		txt += " Po načtení stojíš přesně tady, s plným zdravím."
	return txt

func autosave() -> bool:
	return write(AUTO)

func start_run(clean := true) -> void:
	in_game = true
	run_has_autosave = false
	if clean:
		progress = {}
		run = {"clues": [], "kills": 0, "alien": ""}
		hero = {}
		playtime = 0.0

func end_run() -> void:
	in_game = false
	progress = {}
	collector = Callable()

# ------------------------------------------------------------------ files

func _path(slot: int) -> String:
	return "%s/slot_%d.json" % [dir, slot]

func read(slot: int) -> Dictionary:
	var p := _path(slot)
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) > VERSION or stage_index(String(data.get("stage", ""))) < 0:
		return {}      # unreadable, from a newer game, or a stage this game does not know
	return data

func slots() -> Array:      # [{slot, data}] for 0..SLOTS, data empty when the slot is free
	var out := []
	for s in range(0, SLOTS + 1):
		out.append({"slot": s, "data": read(s)})
	return out

func has_any() -> bool:
	return latest_slot() >= 0

func latest_slot() -> int:
	var best := -1
	var best_t := -1.0
	for s in range(0, SLOTS + 1):
		var d := read(s)
		if not d.is_empty() and float(d.get("saved_at", 0.0)) > best_t:
			best = s
			best_t = float(d.get("saved_at", 0.0))
	return best

func can_write() -> bool:
	if collector.is_valid():
		collector.call()
	return not progress.is_empty()

func write(slot: int) -> bool:
	if not can_write():
		return false
	var dt := Time.get_datetime_dict_from_system(false)
	var data := {
		"version": VERSION, "kind": "auto" if slot == AUTO else "manual",
		"saved_at": Time.get_unix_time_from_system(),
		"date": "%d. %d. %d  %02d:%02d" % [dt.day, dt.month, dt.year, dt.hour, dt.minute],
		"playtime": snappedf(playtime, 1.0),
		"stage": progress.stage, "place": progress.get("place", ""),
		"hero": hero, "clues": run.get("clues", []), "kills": int(run.get("kills", 0)), "alien": String(run.get("alien", "")),
	}
	if progress.has("x"):
		data["x"] = progress.x
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var tmp := _path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save: cannot write %s" % tmp)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(_path(slot))) != OK:
		push_warning("Save: cannot replace %s" % _path(slot))
		return false
	_write_thumb(slot)
	if slot == AUTO:
		run_has_autosave = true
	saved.emit(slot)
	return true

func thumb_path(slot: int) -> String:
	return "%s/slot_%d.jpg" % [dir, slot]

func _write_thumb(slot: int) -> void:
	var path := ProjectSettings.globalize_path(thumb_path(slot))
	var img: Image = snapshot
	if img == null and DisplayServer.get_name() != "headless" and get_viewport().get_texture() != null:
		img = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		DirAccess.remove_absolute(path)      # no stale picture of an older save
		return
	img = img.duplicate()
	img.resize(384, maxi(int(384.0 * img.get_height() / img.get_width()), 1), Image.INTERPOLATE_BILINEAR)
	img.save_jpg(path, 0.8)

func delete_slot(slot: int) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path(slot)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(thumb_path(slot)))

# ------------------------------------------------------------------ starting and loading

func new_game() -> void:
	pending = {}
	start_run(true)
	_enter_game()

# Main menu → Kapitoly: a new run from the start of a stage (the hero armed, as with `--start=<stage>`).
func start_chapter(stage: String) -> void:
	pending = {"stage": stage}
	_args_given = false
	start_run(true)
	progress = {"stage": stage, "place": ""}
	_enter_game()

func load_slot(slot: int) -> bool:
	if not _prepare_load(slot):
		return false
	_enter_game()
	return true

func _prepare_load(slot: int) -> bool:
	var data := read(slot)
	if data.is_empty():
		return false
	pending = data
	_args_given = false
	start_run(true)
	progress = {"stage": data.stage, "place": data.get("place", "")}
	if data.has("x"):
		progress["x"] = data.x
	run = {"clues": data.get("clues", []), "kills": int(data.get("kills", 0)), "alien": String(data.get("alien", ""))}
	hero = data.get("hero", {})
	playtime = float(data.get("playtime", 0.0))
	run_has_autosave = slot == AUTO
	return true

# After a death outside part 2 (which has its own rests): the last autosave of this run, if there is one.
func retry_from_autosave() -> bool:
	return in_game and run_has_autosave and load_slot(AUTO)

func to_menu() -> void:
	end_run()
	pending = {}
	get_tree().paused = false
	Engine.time_scale = 1.0
	Game.reset()
	get_tree().change_scene_to_file(MENU_SCENE)

func _enter_game() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Loading.go_to_scene(GAME_SCENE, String(pending.get("stage", "")))      # the loading screen of the stage (a new game: the first part)

# Main calls this before it reads its arguments: the flags that put the hero where the save was made.
func start_args() -> Array:
	if pending.is_empty() or _args_given:
		return []
	_args_given = true
	var stage := String(pending.stage)
	var info := stage_info(stage)
	var out := []
	var x: Variant = pending.get("x", null)
	if x != null and bool(info.get("exact", false)):
		match int(info.part):
			1:
				out.append_array(["--skipintro", "--start-x=%s" % x])
				return out
			2: out.append("--shot-x=%s" % x)
			3: out.append_array(["--p3x=%s" % x, "--load-exact"])      # --load-exact: the fights ahead of the spot stay (screenshots skip 30 m more)
			4: out.append_array(["--p4x=%s" % x, "--load-exact"])
	out.append("--start=" + stage)
	return out

# What Main restores once the hero stands there (clues, weapons, counters). Empty after the first call.
func take_state() -> Dictionary:
	var d := pending
	pending = {}
	return d
