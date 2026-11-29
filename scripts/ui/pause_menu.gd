extends CanvasLayer
# Autoload "Pause": Esc (or Start on the gamepad) opens the pause menu in the game and in the flight scenes: continue, save, load, settings, main menu, quit.
# The game stops (tree paused, Engine.time_scale 0 so that timers of the story stop as well); the sound effects are muted, the music is ducked.

const GAME_SCENES := ["res://scenes/main.tscn", "res://scenes/part3_flight.tscn", "res://scenes/part4_landing.tscn"]

var _menu: MenuScreen
var _shade: ColorRect
var _open := false
var _time_scale := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100

func is_open() -> bool:
	return _open

func _in_game() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path in GAME_SCENES and not "--no-pause" in OS.get_cmdline_user_args()

func _unhandled_input(e: InputEvent) -> void:
	if _open or not _in_game() or Loading.is_busy():
		return
	var esc: bool = e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE
	var start: bool = e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START
	if esc or start:
		get_viewport().set_input_as_handled()
		open()

func open() -> void:
	if _open:
		return
	_open = true
	if DisplayServer.get_name() != "headless" and get_viewport().get_texture() != null:
		Save.snapshot = get_viewport().get_texture().get_image()      # the thumbnail of a manual save shows the game, not this menu
	_time_scale = Engine.time_scale if Engine.time_scale > 0.0 else 1.0
	get_tree().paused = true
	Engine.time_scale = 0.0
	Settings.ducked = true
	_shade = ColorRect.new()
	_shade.color = Color(0.01, 0.03, 0.05, 0.9)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_menu = MenuScreen.new()
	_shade.add_child(_menu)
	_menu.set_titles("PAUZA", "")
	_menu.add_button("Pokračovat", close).name = "Resume"
	var save_btn := _menu.add_button("Uložit hru", _open_save)
	save_btn.disabled = not Save.in_game or not Save.can_write()
	if not Save.in_game:
		_menu.add_note("Ukládání je vypnuté (hra spuštěná s vývojovými přepínači).")
	elif save_btn.disabled:
		_menu.add_note("Ukládat jde od ulice, v domě se zatím nic neukládá.")
	_menu.add_button("Načíst hru", _open_load).disabled = not Save.has_any()
	_menu.add_button("Nastavení", func(): _menu.push(SettingsPanel.new(), "Nastavení", 640.0))
	_menu.add_button("Nahlásit chybu (F12)", func():      # also for a gamepad; the picture is the game as it was when the pause opened
		var shot := Save.snapshot
		close()
		BugReport.open_report(shot))
	_menu.add_button("Hlavní menu", func(): _menu.confirm("Zpět do hlavního menu? Postup od posledního uložení se ztratí.", "Do hlavního menu", _to_menu))
	_menu.add_button("Ukončit hru", func(): _menu.confirm("Ukončit hru? Postup od posledního uložení se ztratí.", "Ukončit", func(): get_tree().quit()))
	_menu.back_pressed.connect(close)
	_menu.focus_column()

func close() -> void:
	if not _open:
		return
	_open = false
	Settings.save()
	Settings.ducked = false
	Save.snapshot = null
	Engine.time_scale = _time_scale
	get_tree().paused = false
	if _shade != null:
		_shade.queue_free()
		_shade = null
	_menu = null

func _open_save() -> void:
	var panel := SlotsPanel.new(SlotsPanel.Mode.SAVE, _menu, func(slot: int, data: Dictionary):
		if data.is_empty():
			_write(slot)
		else:
			_menu.confirm("Přepsat slot %d?" % slot, "Přepsat", _write.bind(slot)))
	_menu.push(panel, "Uložit hru", 620.0)

func _write(slot: int) -> void:
	if Save.write(slot):
		_menu.pop()
		Game.say("Hra uložena do slotu %d: %s." % [slot, Save.place_text(Save.read(slot))], 3.0)
		close()
	else:
		_menu.confirm("Hru se nepodařilo uložit.", "Zkusit znovu", _write.bind(slot))

func _open_load() -> void:
	var panel := SlotsPanel.new(SlotsPanel.Mode.LOAD, _menu, func(slot: int, _data: Dictionary):
		_menu.confirm("Načíst tuto pozici? Postup od posledního uložení se ztratí.", "Načíst", func():
			close()
			Save.load_slot(slot)))
	_menu.push(panel, "Načíst hru", 620.0)

func _to_menu() -> void:
	close()
	Save.to_menu()
