class_name MenuScreen
extends Control
# The frame of the main menu and of the pause menu: a title, a column of big buttons, and sub-views (settings, save slots, a confirmation)
# that replace the column and come back with Esc / the gamepad's B / the "Zpět" button.

signal back_pressed      # Esc at the top level of the menu

var _page: VBoxContainer
var _head: VBoxContainer
var column: VBoxContainer
var _sub: PanelContainer
var _sub_header: Label
var _sub_body: Control
var _views: Array[Control] = []
var _heights: Array[float] = []
var _headers: Array[String] = []

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_page = VBoxContainer.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.offset_left = 140.0
	_page.offset_top = 60.0
	_page.offset_right = -140.0
	_page.offset_bottom = -50.0
	_page.add_theme_constant_override("separation", 14)
	add_child(_page)
	_head = VBoxContainer.new()
	_head.add_theme_constant_override("separation", 2)
	_page.add_child(_head)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_page.add_child(column)
	_sub = PanelContainer.new()
	_sub.visible = false
	_sub.custom_minimum_size = Vector2(1180, 0)
	_sub.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_sub.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_page.add_child(_sub)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	_sub.add_child(inner)
	_sub_header = UiKit.label("", 38, UiKit.ACCENT)
	inner.add_child(_sub_header)
	inner.add_child(HSeparator.new())
	_sub_body = Control.new()
	_sub_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(_sub_body)
	var back := Button.new()
	back.text = "Zpět"
	back.custom_minimum_size = Vector2(220, 60)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(pop)
	inner.add_child(back)

func set_titles(big: String, small: String, big_size := 84) -> void:
	for c in _head.get_children():
		c.queue_free()
	var l := UiKit.label(big, big_size, UiKit.ACCENT)
	l.add_theme_font_override("font", UiKit.font(0.9))
	l.add_theme_constant_override("line_spacing", -12)
	_head.add_child(l)
	if small != "":
		_head.add_child(UiKit.label(small, 30, UiKit.INK_DIM))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	_head.add_child(gap)

func add_button(text: String, cb: Callable) -> Button:
	var b := UiKit.big_button(text)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(cb)
	column.add_child(b)
	return b

func add_note(text: String) -> Label:
	var l := UiKit.label(text, 24, UiKit.INK_DIM)
	l.add_theme_constant_override("line_spacing", 0)
	column.add_child(l)
	return l

# Shows `content` (it fills the sub-view) under `header`; the column (or the view below) is hidden until pop().
func push(content: Control, header: String, height := 200.0) -> void:
	_hide_current()
	_views.append(content)
	_heights.append(height)
	_headers.append(header)
	_sub_header.text = header
	for c in _sub_body.get_children():
		_sub_body.remove_child(c)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub_body.add_child(content)
	_sub.visible = true
	_sub_body.custom_minimum_size.y = height
	await get_tree().process_frame
	focus_in(content)

func pop() -> void:
	if _views.is_empty():
		return
	var gone: Control = _views.pop_back()
	_heights.pop_back()
	_headers.pop_back()
	_sub_body.remove_child(gone)
	gone.queue_free()
	if _views.is_empty():
		_sub.visible = false
		column.visible = true
		_head.visible = true
		focus_column()
	else:
		var prev: Control = _views[-1]
		_sub_header.text = _headers[-1]
		_sub_body.custom_minimum_size.y = _heights[-1]
		_sub_body.add_child(prev)
		focus_in(prev)

func in_sub_view() -> bool:
	return not _views.is_empty()

func _hide_current() -> void:
	if _views.is_empty():
		column.visible = false
		_head.visible = false      # the title makes room for the wide sub-view
	else:
		_sub_body.remove_child(_views[-1])

# A yes/no question as a sub-view; "Ne" is focused first.
func confirm(question: String, yes_text: String, on_yes: Callable) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 24)
	var l := UiKit.label(question, 32)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1000, 0)
	v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var no := UiKit.big_button("Ne")
	no.custom_minimum_size = Vector2(260, 70)
	no.pressed.connect(pop)
	var yes := UiKit.big_button(yes_text)
	yes.custom_minimum_size = Vector2(420, 70)
	yes.pressed.connect(func():
		pop()
		on_yes.call())
	row.add_child(no)
	row.add_child(yes)
	v.add_child(row)
	push(v, "Opravdu?", 190.0)

func focus_column() -> void:
	for c in column.get_children():
		if c is Button and not (c as Button).disabled and c.visible:
			(c as Button).grab_focus()
			return

func focus_in(root: Node) -> void:
	for c in root.find_children("*", "Control", true, false):
		var ctl := c as Control
		if ctl.focus_mode == Control.FOCUS_ALL and ctl.is_visible_in_tree() and not ctl.has_meta("skip_focus") and not (ctl is Button and (ctl as Button).disabled):
			ctl.grab_focus()
			return

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if in_sub_view():
			pop()
		else:
			back_pressed.emit()
