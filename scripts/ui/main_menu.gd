class_name MainMenu
extends MenuScreen
# The first screen (project main scene): continue, new game, load, settings, quit. Any dev flag after `--` skips it and starts the game as before
# (`--menu` shows it anyway; `--menu-view=load|settings|controls` opens a sub-view, `--menu-shot=<file.png>` saves the picture and quits).

const BG_PATH := "res://assets/ui/menu_bg.jpg"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and not "--menu" in args and _arg(args, "--menu-view=") == "" and _arg(args, "--menu-shot=") == "" and _arg(args, "--menu-press=") == "":
		get_tree().change_scene_to_file.call_deferred(Save.GAME_SCENE)
		return
	Save.end_run()
	_build_background()
	set_titles("VESNIČKO MÁ\nMIMOZEMSKÁ", "Invaze nad Lhotou  ·  ČSSR 1984")
	var latest := Save.latest_slot()
	if latest >= 0:
		var data := Save.read(latest)
		var go := add_button("Pokračovat", func(): Save.load_slot(latest))
		add_note("%s  ·  %s  ·  %s" % [Save.part_text(data), Save.place_text(data), UiKit.clock(float(data.get("playtime", 0.0)))])
		go.name = "Continue"
	add_button("Nová hra", _new_game).name = "NewGame"
	var load_btn := add_button("Načíst hru", _open_load)
	load_btn.disabled = latest < 0
	add_button("Kapitoly", func(): push(ChaptersPanel.new(self), "Kapitoly", 660.0)).name = "Chapters"
	add_button("Nastavení", func(): push(SettingsPanel.new(), "Nastavení", 640.0))
	add_button("Konec", func(): get_tree().quit())
	focus_column()
	var ver := UiKit.label("%s   ·   F12 = hlášení chyby" % BugReport.build(), 20, UiKit.INK_DIM)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_right = -30.0
	ver.offset_bottom = -20.0
	add_child(ver)
	if FileAccess.file_exists("res://assets/audio/music.wav"):
		Sfx.start_loop("music", -16.0)
	match _arg(args, "--menu-view="):
		"load": _open_load()
		"chapters": push(ChaptersPanel.new(self), "Kapitoly", 660.0)
		"settings": push(SettingsPanel.new(), "Nastavení", 640.0)
		"controls":
			var sp := SettingsPanel.new()
			sp._show_tab(2)
			push(sp, "Nastavení", 640.0)
	if _arg(args, "--menu-press=") != "":      # dev / tests: press a button by node name (Continue, NewGame, Ch_<stage>)
		if _arg(args, "--menu-press=").begins_with("Ch_"):
			push(ChaptersPanel.new(self), "Kapitoly", 660.0)
		await get_tree().create_timer(0.8).timeout
		(find_child(_arg(args, "--menu-press="), true, false) as Button).pressed.emit()
		return
	if _arg(args, "--menu-shot=") != "":
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png(_arg(args, "--menu-shot="))
		get_tree().quit()

func _arg(args: PackedStringArray, prefix: String) -> String:
	for a in args:
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""

func _new_game() -> void:
	if Save.has_any():
		confirm("Nová hra začne úplně od začátku a přepíše automatické uložení. Uložené sloty zůstanou.", "Začít novou hru", Save.new_game)
	else:
		Save.new_game()

func _open_load() -> void:
	var panel := SlotsPanel.new(SlotsPanel.Mode.LOAD, self, func(slot: int, _data: Dictionary): Save.load_slot(slot))
	push(panel, "Načíst hru", 620.0)

func _build_background() -> void:
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	if ResourceLoader.exists(BG_PATH):
		var pic := TextureRect.new()
		pic.texture = load(BG_PATH)
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.add_child(pic)
	else:
		var flat := ColorRect.new()
		flat.color = Color(0.03, 0.08, 0.11)
		flat.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.add_child(flat)
	var g := Gradient.new()      # the text side is darkened so the buttons read on any picture
	g.set_color(0, Color(0.01, 0.04, 0.06, 0.94))
	g.set_color(1, Color(0.01, 0.04, 0.06, 0.0))
	g.set_offset(0, 0.22)
	g.set_offset(1, 0.62)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.add_child(shade)
