extends CanvasLayer
# Autoload "BugReport": F12 anywhere (menu, game, flight) saves a report for the testers to send:
# a screenshot, where the hero stands (stage, x, y), the build, the settings, the PC and the tail of the log, plus an optional note
# typed in a small box (Enter saves, Esc saves without a note). Files go to user://hlaseni/<date_time>/ and the folder opens.

const DIR := "user://hlaseni"
const LOG := "user://logs/godot.log"

var _box: PanelContainer
var _edit: LineEdit
var _shot: Image
var _info := ""
var _was_paused := false
var _time_scale := 1.0

var last_dir := ""      # the folder of the last report (tests)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	for a in OS.get_cmdline_user_args():      # dev: the R1 blink hunt (scripts/dev/blink_probe.gd)
		if a.begins_with("--blink-probe=") or a.begins_with("--hide-vis=") or a.begins_with("--pick="):
			add_child(load("res://scripts/dev/blink_probe.gd").new())
	if "--bugreporttest" in OS.get_cmdline_user_args():
		_self_test.call_deferred()

# Dev: `-- --start=jzd --bugreporttest` opens a report, types a note, saves it and checks the folder.
func _self_test() -> void:
	await get_tree().create_timer(6.0).timeout
	_open()
	_edit.text = "testovací hlášení"
	_finish()
	var fails: Array[String] = []
	var txt := FileAccess.get_file_as_string(last_dir + "/hlaseni.txt")
	if not txt.contains("testovací hlášení"):
		fails.append("note missing")
	if not txt.contains("Místo: jzd"):
		fails.append("stage missing: " + txt.replace("\n", " | "))
	if not txt.contains("Kája: x="):
		fails.append("hero position missing")
	if get_tree().paused or Engine.time_scale != 1.0:
		fails.append("game left paused")
	print("BUGREPORTTEST " + ("OK " + last_dir if fails.is_empty() else "FAIL: " + "; ".join(fails)))
	get_tree().quit(0 if fails.is_empty() else 1)

static func build() -> String:
	if FileAccess.file_exists("res://version.txt"):
		return FileAccess.get_file_as_string("res://version.txt").strip_edges()
	return "vývojová verze"

func _input(e: InputEvent) -> void:
	if _box != null and e is InputEventJoypadButton and e.pressed and (e as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		_finish()

func _unhandled_input(e: InputEvent) -> void:
	if _box != null:
		return
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_F12:
		get_viewport().set_input_as_handled()
		_open()

# From the pause menu: `shot` is the game picture taken when the pause opened (else the screen now).
func open_report(shot: Image = null) -> void:
	if _box != null:
		return
	_open(shot)

func _open(shot: Image = null) -> void:
	_shot = shot if shot != null else (get_viewport().get_texture().get_image() if get_viewport().get_texture() != null else null)
	_info = _describe()
	_was_paused = get_tree().paused
	_time_scale = Engine.time_scale
	get_tree().paused = true
	Engine.time_scale = 0.0
	_box = PanelContainer.new()
	_box.theme = UiKit.theme()
	_box.add_theme_stylebox_override("panel", UiKit.box(UiKit.BG, UiKit.RIM, 12, 28.0, 20.0))
	_box.set_anchors_preset(Control.PRESET_CENTER)
	_box.custom_minimum_size = Vector2(1000, 0)
	_box.position = Vector2(-500, -120)
	add_child(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_box.add_child(v)
	v.add_child(UiKit.label("Hlášení chyby", 36, UiKit.ACCENT))
	var hint := UiKit.label("Snímek obrazovky a místo ve hře jsou uložené. Napiš, co se stalo (nepovinné), a stiskni Enter. Esc = uložit bez popisu.", 22, UiKit.INK_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 940.0
	v.add_child(hint)
	_edit = LineEdit.new()
	_edit.placeholder_text = "např. Kája propadl podlahou u kravína"
	_edit.custom_minimum_size = Vector2(940, 56)
	_edit.add_theme_font_size_override("font_size", 26)
	_edit.text_submitted.connect(func(_t): _finish())
	_edit.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventKey and ev.pressed and (ev as InputEventKey).physical_keycode == KEY_ESCAPE:
			_edit.accept_event()
			_finish())
	v.add_child(_edit)
	var row := HBoxContainer.new()      # for a gamepad (the box can be opened from the pause menu): A on a button, B = save without a note
	row.add_theme_constant_override("separation", 16)
	var ok := UiKit.big_button("Uložit hlášení")
	ok.custom_minimum_size = Vector2(360, 60)
	ok.pressed.connect(_finish)
	row.add_child(ok)
	var skip := UiKit.big_button("Bez popisu")
	skip.custom_minimum_size = Vector2(300, 60)
	skip.pressed.connect(func():
		_edit.text = ""
		_finish())
	row.add_child(skip)
	v.add_child(row)
	if Input.get_connected_joypads().is_empty():
		_edit.grab_focus.call_deferred()
	else:
		ok.grab_focus.call_deferred()

func _finish() -> void:
	if _box == null:
		return
	var note := _edit.text.strip_edges()
	_box.queue_free()
	_box = null
	get_tree().paused = _was_paused
	Engine.time_scale = _time_scale
	var t := Time.get_datetime_dict_from_system()
	var dir := "%s/%04d-%02d-%02d_%02d%02d%02d" % [DIR, t.year, t.month, t.day, t.hour, t.minute, t.second]
	last_dir = dir
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if _shot != null and not _shot.is_empty():
		_shot.save_jpg(dir + "/snimek.jpg", 0.9)
	var f := FileAccess.open(dir + "/hlaseni.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("Popis: %s\n\n%s\n" % [note if note != "" else "(bez popisu)", _info])
		f.close()
	if FileAccess.file_exists(LOG):
		var log_text := FileAccess.get_file_as_string(LOG)
		var cut := maxi(0, log_text.length() - 60000)
		var lf := FileAccess.open(dir + "/log.txt", FileAccess.WRITE)
		if lf != null:
			lf.store_string(log_text.substr(cut))
			lf.close()
	_toast("Hlášení uloženo: " + ProjectSettings.globalize_path(dir))
	print("[BugReport] ", ProjectSettings.globalize_path(dir))
	if not OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		OS.shell_open(ProjectSettings.globalize_path(dir))

func _describe() -> String:
	var lines := PackedStringArray()
	lines.append("Verze: " + build())
	lines.append("Čas: " + Time.get_datetime_string_from_system(false, true))
	var scene := get_tree().current_scene
	lines.append("Scéna: " + (scene.scene_file_path if scene != null else "?"))
	if scene != null and scene.has_method("current_stage"):
		lines.append("Místo: " + String(scene.call("current_stage")))
	var hero := get_tree().get_first_node_in_group("player") as Node3D
	if hero == null and scene != null:
		hero = scene.get("player") as Node3D
	if hero != null:
		var p := hero.global_position
		lines.append("Kája: x=%.1f y=%.1f z=%.1f" % [p.x, p.y, p.z])
		if "health" in hero:
			lines.append("Zdraví: %s" % hero.get("health"))
	lines.append("FPS: %d" % Engine.get_frames_per_second())
	lines.append("Systém: %s %s, %s" % [OS.get_name(), OS.get_version(), OS.get_processor_name()])
	lines.append("Grafika: %s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	var win := DisplayServer.window_get_size()
	lines.append("Okno: %dx%d" % [win.x, win.y])
	lines.append("Hrací čas: " + UiKit.clock(Save.playtime))
	return "\n".join(lines)

func _toast(text: String) -> void:
	var l := UiKit.label(text, 24, UiKit.ACCENT)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.position = Vector2(40, 30)
	add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)
