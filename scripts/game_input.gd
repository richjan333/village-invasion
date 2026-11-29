extends Node
# Registers all input actions in code (keyboard+mouse and gamepad), so the
# project file stays free of serialized input events.

func _ready() -> void:
	_add("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add("jump", [_key(KEY_SPACE), _key(KEY_W), _key(KEY_UP), _btn(JOY_BUTTON_A)])
	_add("crouch", [_key(KEY_S), _key(KEY_DOWN), _btn(JOY_BUTTON_B)])
	_add("shoot", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), _btn(JOY_BUTTON_RIGHT_SHOULDER)])
	_add("cover", [_key(KEY_C), _key(KEY_E), _btn(JOY_BUTTON_Y), _btn(JOY_BUTTON_LEFT_SHOULDER)])
	_add("interact", [_key(KEY_E), _btn(JOY_BUTTON_Y)])
	_add("reload", [_key(KEY_R), _btn(JOY_BUTTON_X)])
	_add("switch_weapon", [_key(KEY_Q), _mouse(MOUSE_BUTTON_WHEEL_UP), _mouse(MOUSE_BUTTON_WHEEL_DOWN), _btn(JOY_BUTTON_DPAD_UP)])
	_add("aim_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_add("aim_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_add("aim_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_add("aim_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])

func _add(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)
	for e in events:
		InputMap.action_add_event(action, e)

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e

func _btn(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e

func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e

# C1: the "go on" button of cutscenes and end screens on a gamepad (A); the keyboard keeps Enter / Space.
static func joy_confirm() -> bool:
	for id in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(id, JOY_BUTTON_A):
			return true
	return false

static func is_joy_confirm(e: InputEvent) -> bool:
	return e is InputEventJoypadButton and e.pressed and (e as InputEventJoypadButton).button_index == JOY_BUTTON_A
