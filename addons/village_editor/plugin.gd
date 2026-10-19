@tool
extends EditorPlugin
# The "Vesnice" dock: a few buttons that make editing the village (scenes/scenery.tscn) comfortable.
#  - open the map, jump to a zone or to a metre (selects the nearest thing and frames it, like pressing F),
#  - play the game from the selected place (intro skipped), add a model or a sign next to the selection,
#  - regroup the scene into zone / kind folders (runs `-- --organize-scenery` in the background and reloads the scene).

const SCENERY := "res://scenes/scenery.tscn"
const PLAY_FROM := "user://editor_play_from.cfg"      # read by scripts/main.gd at start

var _dock: VBoxContainer
var _zones: ItemList
var _metre: SpinBox
var _models: OptionButton
var _status: Label
var _pick := preload("res://addons/village_editor/pick_gizmo.gd").new()

func _enter_tree() -> void:
	add_node_3d_gizmo_plugin(_pick)      # makes houses, trees, signs ... clickable in the 3D view
	_dock = VBoxContainer.new()
	_dock.name = "Vesnice"
	_add_button("Otevřít mapu (scenery.tscn)", _open_map)
	_dock.add_child(_title("Zóny – klik = vybrat a zaměřit"))
	_zones = ItemList.new()
	_zones.custom_minimum_size = Vector2(0, 190)
	_zones.item_selected.connect(_zone_picked)
	_dock.add_child(_zones)
	_add_button("Obnovit seznam zón", _fill_zones)
	_dock.add_child(_title("Metr na ulici (jako VZDÁLENOST ve hře)"))
	var row := HBoxContainer.new()
	_metre = SpinBox.new()
	_metre.min_value = -60
	_metre.max_value = 2000
	_metre.step = 1
	_metre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_metre)
	var go := Button.new()
	go.text = "Jdi"
	go.pressed.connect(_go_metre)
	row.add_child(go)
	_dock.add_child(row)
	_add_button("▶ Hrát odtud (x výběru, bez úvodu)", _play_here)
	_dock.add_child(_title("Přidat vedle výběru"))
	_models = OptionButton.new()
	for m in Prop.model_names():
		_models.add_item(m)
	_dock.add_child(_models)
	_add_button("+ Model", _add_model)
	_add_button("+ Nápis", _add_sign)
	_dock.add_child(_title("Údržba"))
	_add_button("Uspořádat do složek (uloží a znovu načte)", _organize)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(160, 0)
	_status.text = "Tip: vyber uzel ve stromu nebo ve 3D, F = zaměřit, Ctrl+D = kopie, W/E/R = posun/otočení/měřítko. Ulož Ctrl+S a spusť hru F5."
	_dock.add_child(_status)
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)
	scene_changed.connect(func(_r): _fill_zones())
	_fill_zones.call_deferred()

func _exit_tree() -> void:
	remove_node_3d_gizmo_plugin(_pick)
	if _dock:
		remove_control_from_docks(_dock)
		_dock.queue_free()

func _title(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	return l

func _add_button(t: String, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	_dock.add_child(b)

func _say(t: String) -> void:
	_status.text = t

# ---------------------------------------------------------------- map and zones

func _root() -> Node3D:
	var r := EditorInterface.get_edited_scene_root()
	if r == null or r.scene_file_path != SCENERY:
		return null
	return r as Node3D

func _open_map() -> void:
	EditorInterface.open_scene_from_path(SCENERY)
	EditorInterface.set_main_screen_editor("3D")
	_fill_zones.call_deferred()

func _fill_zones() -> void:
	if _zones == null:
		return
	_zones.clear()
	var r := _root()
	if r == null:
		_zones.add_item("(otevři mapu)")
		return
	for c in r.get_children():
		if c.get_script() == null and c is Node3D:
			_zones.add_item(String(c.name))
			_zones.set_item_metadata(_zones.item_count - 1, c.get_path())

func _zone_picked(i: int) -> void:
	var r := _root()
	if r == null:
		_open_map()
		return
	var zone := r.get_node_or_null(_zones.get_item_metadata(i)) if _zones.get_item_metadata(i) != null else null
	if zone == null:
		return
	# frame the zone's first building (or whatever it has first), not the folder: a folder sits at x = 0
	var target: Node3D = null
	for kind in zone.get_children():
		if String(kind.name) == "Budovy" and kind.get_child_count() > 0:
			target = kind.get_child(kind.get_child_count() / 2)
	if target == null:
		for kind in zone.get_children():
			if kind.get_child_count() > 0:
				target = kind.get_child(kind.get_child_count() / 2)
				break
	if target == null:
		target = zone
	_select_and_frame(target)

func _go_metre() -> void:
	var r := _root()
	if r == null:
		_open_map()
		return
	var x := _metre.value
	var best: Node3D = null
	var bd := 1e9
	for n in Level.scenery_nodes(r):
		if n is Prop:
			var d := absf((n as Node3D).global_position.x - x) + absf((n as Node3D).global_position.z + 3.0) * 0.2
			if d < bd:
				bd = d
				best = n
	if best:
		_select_and_frame(best)
		_say("Vybráno: %s (x %.1f)" % [best.name, best.global_position.x])

func _select_and_frame(n: Node) -> void:
	var sel := EditorInterface.get_selection()
	sel.clear()
	sel.add_node(n)
	EditorInterface.edit_node(n)
	EditorInterface.set_main_screen_editor("3D")
	_frame_selection.call_deferred()

# There is no API to move the editor camera: send the "focus selection" key (F) to the 3D viewport, as if you pressed it.
func _frame_selection() -> void:
	var vp := EditorInterface.get_editor_viewport_3d(0)
	if vp == null:
		return
	var ctl := vp.get_parent() as Control      # the SubViewportContainer inside the 3D viewport panel
	if ctl == null:
		return
	ctl.grab_focus()
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_F
		ev.physical_keycode = KEY_F
		ev.pressed = pressed
		Input.parse_input_event(ev)

# ---------------------------------------------------------------- play from here

func _selected_x() -> float:
	for n in EditorInterface.get_selection().get_selected_nodes():
		if n is Node3D and n != _root():
			return (n as Node3D).global_position.x
	return _metre.value

func _play_here() -> void:
	var x := clampf(_selected_x(), Level.MIN_X + 1.0, Level.MAX_X - 1.0)
	var cf := ConfigFile.new()
	cf.set_value("play", "x", x)
	cf.save(PLAY_FROM)
	if EditorInterface.get_edited_scene_root() != null and EditorInterface.get_edited_scene_root().scene_file_path == SCENERY:
		EditorInterface.save_scene()
	EditorInterface.play_main_scene()
	_say("Hra startuje na x %.1f m (bez úvodu)." % x)

# ---------------------------------------------------------------- adding things

func _place_parent_and_pos() -> Array:
	var r := _root()
	var parent: Node = r
	var pos := Vector3(_metre.value, 0, -6.0)
	for n in EditorInterface.get_selection().get_selected_nodes():
		if n is Node3D and n != r:
			pos = (n as Node3D).global_position + Vector3(2.5, 0, 0)
			parent = n.get_parent() if n.get_script() != null else n      # next to a thing: same folder; a folder selected: into it
			break
	return [parent, pos]

func _add_node(n: Node3D, label: String) -> void:
	var r := _root()
	if r == null:
		_say("Nejdřív otevři mapu.")
		return
	var pp := _place_parent_and_pos()
	var parent: Node = pp[0]
	var ur := get_undo_redo()
	ur.create_action(label)
	ur.add_do_method(parent, "add_child", n, true)
	ur.add_do_method(n, "set_owner", r)
	ur.add_do_property(n, "position", (parent as Node3D).global_transform.affine_inverse() * (pp[1] as Vector3))
	ur.add_do_reference(n)
	ur.add_undo_method(parent, "remove_child", n)
	ur.commit_action()
	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(n)
	_say("Přidáno: %s. Posuň ho (W) a ulož Ctrl+S." % n.name)

func _add_model() -> void:
	var p := Prop.new()
	p.model = _models.get_item_text(_models.selected)
	p.shadow = false
	p.name = p.model
	_add_node(p, "Přidat model " + p.model)

func _add_sign() -> void:
	var s := StreetSign.new()
	s.text = "NÁPIS"
	s.name = "Sign"
	_add_node(s, "Přidat nápis")

# ---------------------------------------------------------------- regroup

func _organize() -> void:
	var r := _root()
	if r != null:
		EditorInterface.save_scene()
	_say("Uspořádávám… (chvíli to trvá)")
	await get_tree().process_frame
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--organize-scenery"], out, true)
	var text := "".join(out)
	var line := ""
	for l in text.split("\n"):
		if l.begins_with("ORGANIZE-SCENERY"):
			line = l
	if code == 0:
		EditorInterface.reload_scene_from_path(SCENERY)
		_say("Hotovo: " + line)
	else:
		_say("Nepovedlo se (kód %d). %s" % [code, line])
	_fill_zones.call_deferred()
