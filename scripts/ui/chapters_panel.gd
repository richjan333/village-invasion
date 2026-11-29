class_name ChaptersPanel
extends ScrollContainer
# Main menu → "Kapitoly": every stage of Save.STAGES as a button, grouped by part. Picking one starts a new run there
# (the hero armed, like `--start=<stage>`), so a tester stuck somewhere can carry on further. The autosave then follows that run.

var screen: MenuScreen

func _init(p_screen: MenuScreen) -> void:
	screen = p_screen
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var note := UiKit.label("Začne novou hru od vybraného místa, Kája už má zbraň. Hodí se, když se někde zasekneš.", 22, UiKit.INK_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 1080.0
	v.add_child(note)
	var part := 0
	var grid: GridContainer
	for st in Save.STAGES:
		if int(st.part) != part:
			part = int(st.part)
			v.add_child(UiKit.label("%d. část – %s" % [part, Save.PARTS[part]], 28, UiKit.ACCENT))
			grid = GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", 8)
			v.add_child(grid)
		var b := Button.new()
		b.text = String(st.name)
		b.name = "Ch_" + String(st.id)
		b.custom_minimum_size = Vector2(350, 54)
		b.add_theme_font_size_override("font_size", 24)
		var id := String(st.id)
		b.pressed.connect(func(): Save.start_chapter(id))
		grid.add_child(b)
