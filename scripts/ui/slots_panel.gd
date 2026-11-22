class_name SlotsPanel
extends VBoxContainer
# The list of save slots (the autosave and the player's slots) with a picture, the place in the story, the play time and the date.
# SAVE: picking a free slot writes it; LOAD: picking a slot loads it. `on_pick(slot, data)` decides (the owner asks for confirmation).

enum Mode { SAVE, LOAD }

var mode: int
var screen: MenuScreen
var on_pick: Callable

func _init(p_mode: int, p_screen: MenuScreen, p_on_pick: Callable) -> void:
	mode = p_mode
	screen = p_screen
	on_pick = p_on_pick
	add_theme_constant_override("separation", 12)
	rebuild()

func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	if mode == Mode.SAVE:      # what the save will hold: the hero's spot, or the older safe point during a fight
		var note := Save.save_note()
		if note != "":
			var l := UiKit.label(note, 22, UiKit.INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 1100.0
			add_child(l)
	for entry in Save.slots():
		add_child(_row(int(entry.slot), entry.data))
	if mode == Mode.SAVE:
		add_child(UiKit.label("Automatické uložení se zapisuje samo na začátku každé části a u odpočívadel.", 22, UiKit.INK_DIM))
	if is_inside_tree():
		screen.focus_in.call_deferred(self)

func _row(slot: int, data: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(192, 108)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := _thumb(slot) if not data.is_empty() else null
	if tex != null:
		pic.texture = tex
	else:
		var ph := ColorRect.new()
		ph.color = Color(0.02, 0.06, 0.08)
		ph.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.add_child(ph)
	row.add_child(pic)
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(780, 108)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 26)
	var title := "Automatické uložení" if slot == Save.AUTO else "Slot %d" % slot
	if data.is_empty():
		b.text = "%s\nprázdný" % title
		b.disabled = mode == Mode.LOAD
	else:
		b.text = "%s  ·  %s\n%s\n%s  ·  %s" % [title, Save.part_text(data), Save.place_text(data), UiKit.clock(float(data.get("playtime", 0.0))), data.get("date", "")]
		b.disabled = mode == Mode.SAVE and slot == Save.AUTO
	b.pressed.connect(func(): on_pick.call(slot, data))
	row.add_child(b)
	var del := Button.new()
	del.text = "Smazat"
	del.custom_minimum_size = Vector2(150, 108)
	del.add_theme_font_size_override("font_size", 24)
	if data.is_empty():      # keeps the rows the same width
		del.modulate.a = 0.0
		del.disabled = true
		del.focus_mode = Control.FOCUS_NONE
		del.mouse_filter = Control.MOUSE_FILTER_IGNORE
	del.set_meta("skip_focus", true)      # a menu opens on the slot, not on Smazat
	del.pressed.connect(func():
		screen.confirm("Smazat %s?" % title.to_lower(), "Smazat", func():
			Save.delete_slot(slot)
			rebuild()))
	row.add_child(del)
	return row

func _thumb(slot: int) -> Texture2D:
	var path := Save.thumb_path(slot)
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img != null and not img.is_empty() else null
