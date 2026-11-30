class_name SettingsPanel
extends VBoxContainer
# Sound, graphics and controls (Settings autoload). Changes apply at once and are saved by Settings.

const TABS := ["Zvuk", "Obraz", "Ovládání", "Hra"]
const LABEL_W := 430.0

var _tab := 0
var _body: VBoxContainer
var _tab_buttons: Array[Button] = []
var _capture := {}      # {action, slot, button} while a key is awaited

func _init() -> void:
	add_theme_constant_override("separation", 16)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(230, 58)
		b.pressed.connect(_show_tab.bind(i))
		bar.add_child(b)
		_tab_buttons.append(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)
	_show_tab(0)

func _show_tab(i: int) -> void:
	_cancel_capture()
	_tab = i
	for j in _tab_buttons.size():
		_tab_buttons[j].set_pressed_no_signal(j == i)
	for c in _body.get_children():
		c.queue_free()
	match i:
		0: _build_sound()
		1: _build_video()
		2: _build_controls()
		3: _build_game()

# ------------------------------------------------------------------ rows

func _row(text: String, control: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 20)
	var l := UiKit.label(text, 28)
	l.custom_minimum_size = Vector2(LABEL_W, 0)
	r.add_child(l)
	r.add_child(control)
	_body.add_child(r)
	return r

func _slider(key: String, text: String, lo := 0.0, hi := 1.0, step := 0.05) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Settings.get_value(key))
	s.custom_minimum_size = Vector2(420, 44)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_ALL
	var val := UiKit.label("%d %%" % roundi(s.value * 100.0), 26, UiKit.INK_DIM)
	val.custom_minimum_size = Vector2(90, 0)
	s.value_changed.connect(func(v: float):
		Settings.set_value(key, snappedf(v, step))
		val.text = "%d %%" % roundi(v * 100.0))
	box.add_child(s)
	box.add_child(val)
	_row(text, box)

func _check(key: String, text: String) -> void:
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.get_value(key))
	c.toggled.connect(func(on: bool): Settings.set_value(key, on))
	_row(text, c)

func _option(key: String, text: String, labels: Array, values: Array) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(420, 56)
	for l in labels:
		o.add_item(String(l))
	o.selected = maxi(values.find(Settings.get_value(key)), 0)
	o.item_selected.connect(func(i: int): Settings.set_value(key, values[i]))
	_row(text, o)
	return o

func _reset_button(keys: Array) -> void:
	var b := Button.new()
	b.text = "Obnovit výchozí"
	b.custom_minimum_size = Vector2(320, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		if _tab == 2:
			Settings.reset_bindings()
		else:
			Settings.reset_group(keys)
		_show_tab(_tab))
	_body.add_child(b)

# ------------------------------------------------------------------ tabs

func _build_sound() -> void:
	_slider("master", "Celková hlasitost")
	_slider("music", "Hudba")
	_slider("sfx", "Zvuky a prostředí")
	_reset_button(["master", "music", "sfx"])

func _build_video() -> void:
	_option("window_mode", "Zobrazení", Settings.WINDOW_MODES, [0, 1]).item_selected.connect(func(_i): _show_tab.call_deferred(1))
	var res_labels := []
	var res_values := []
	for i in Settings.RESOLUTIONS.size():
		var r: Vector2i = Settings.RESOLUTIONS[i]
		res_labels.append("%d × %d" % [r.x, r.y])
		res_values.append(i)
	var res := _option("resolution", "Velikost okna", res_labels, res_values)
	res.disabled = int(Settings.get_value("window_mode")) == 1
	_check("vsync", "Vertikální synchronizace")
	_option("max_fps", "Omezení snímků za sekundu", ["Bez omezení", "60", "120", "144"], Settings.FPS_CAPS)
	_option("msaa", "Vyhlazování hran", ["Vypnuto", "2×", "4×", "8×"], Settings.MSAA_LEVELS)
	_slider("render_scale", "Kvalita vykreslení", 0.5, 1.0, 0.05)
	_check("shake", "Třesení obrazovky")
	_reset_button(["window_mode", "resolution", "vsync", "max_fps", "msaa", "render_scale", "shake"])

func _build_game() -> void:
	_option("difficulty", "Obtížnost", Settings.DIFFICULTIES, [0, 1, 2])
	var hint := UiKit.label("Snadná: méně vetřelců, ubírají asi polovinu zdraví a v klidu se Kája vyléčí víc. Těžká: víc vetřelců a zásahy bolí víc. Platí hned, i rozehraná hra.", 22, UiKit.INK_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(1060, 0)
	_body.add_child(hint)
	_check("hit_marker", "Značky zásahu a šipky k vetřelcům mimo obraz")
	_reset_button(["difficulty", "hit_marker"])

func _build_controls() -> void:
	var hint := UiKit.label("Klikni na pole a stiskni klávesu nebo tlačítko myši. Esc zruší, Delete pole vymaže. Gamepad má pevné rozložení.", 22, UiKit.INK_DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(1060, 0)
	_body.add_child(hint)
	for a in Settings.ACTIONS:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		for slot in Settings.SLOTS:
			var b := Button.new()
			b.custom_minimum_size = Vector2(262, 52)
			b.clip_text = true
			b.add_theme_font_size_override("font_size", 22)
			_set_slot_text(b, a[0], slot)
			b.pressed.connect(_begin_capture.bind(a[0], slot, b))
			box.add_child(b)
		var l := UiKit.label(a[1], 28)
		l.custom_minimum_size = Vector2(240, 0)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 14)
		r.add_child(l)
		r.add_child(box)
		_body.add_child(r)
	_reset_button([])

func _set_slot_text(b: Button, action: String, slot: int) -> void:
	var c := Settings.slot_code(action, slot)
	b.text = Settings.code_label(c) if c != "" else "—"

# ------------------------------------------------------------------ key capture

func _begin_capture(action: String, slot: int, b: Button) -> void:
	_cancel_capture()
	_capture = {"action": action, "slot": slot, "button": b}
	b.text = "Stiskni klávesu…"

func _cancel_capture() -> void:
	if _capture.is_empty():
		return
	var b: Button = _capture.button
	if is_instance_valid(b):
		_set_slot_text(b, _capture.action, _capture.slot)
	_capture = {}

func _input(e: InputEvent) -> void:
	if _capture.is_empty():
		return
	var code := ""
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_cancel_capture()
			return
		if e.physical_keycode == KEY_DELETE:
			code = "clear"
		else:
			code = Settings.event_code(e)
	elif e is InputEventMouseButton and e.pressed:
		code = Settings.event_code(e)
	else:
		return
	get_viewport().set_input_as_handled()
	var action: String = _capture.action
	var slot: int = _capture.slot
	_capture = {}
	Settings.set_binding(action, slot, "" if code == "clear" else code)
	_show_tab(2)
