extends Node
# Autoload "Settings": volume, graphics and key bindings. Stored in user://settings.cfg and applied at start (and live from the menu).
# Buses "Hudba" (music) and "Efekty" (everything else) are made here; Sfx and Ambience put their players on them.

const PATH := "user://settings.cfg"
const BUS_MUSIC := "Hudba"
const BUS_SFX := "Efekty"

const DEFAULTS := {
	"master": 1.0, "music": 1.0, "sfx": 1.0,
	"window_mode": 0, "resolution": 2, "vsync": true, "max_fps": 0, "msaa": 2, "render_scale": 1.0, "shake": true,
	"difficulty": 1, "hit_marker": true,
}
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const WINDOW_MODES := ["Okno", "Celá obrazovka"]
const FPS_CAPS := [0, 60, 120, 144]
const MSAA_LEVELS := [0, 2, 4, 8]
const DIFFICULTIES := ["Snadná", "Normální", "Těžká"]
const DAMAGE_TAKEN := [0.55, 1.0, 1.4]      # what an alien's hit takes off Kája, per difficulty
const REGEN_CAP := [60, 35, 25]             # open-air regeneration stops at this health (Player.CALM_REGEN_CAP is the normal one)

func damage_taken() -> float:
	return float(DAMAGE_TAKEN[clampi(int(values.get("difficulty", 1)), 0, 2)])

func difficulty() -> int:
	return clampi(int(values.get("difficulty", 1)), 0, 2)

# How many aliens a group of a scripted fight (parts 2-4) brings, per difficulty (2026-11-30, Rich: the difficulty should change more than the
# damage): easy one fewer per group (at least one), hard one more runner, drone or burrower per group (heavies and riders stay).
func enemy_group(kind: String, n: int) -> int:
	match difficulty():
		0:
			return maxi(1, n - 1) if n >= 2 else n
		2:
			return n + 1 if kind in ["runner", "drone", "burrower"] else n
	return n

# The street of part 1 (Spawner): the cap of live aliens, the gap between spawns and the ambushes.
const PRESSURE_MAX := [-2, 0, 1]
const PRESSURE_INTERVAL := [1.3, 1.0, 0.85]
const PRESSURE_AMBUSH := [-1, 0, 1]

func regen_cap(normal: int) -> int:
	var d := clampi(int(values.get("difficulty", 1)), 0, 2)
	return normal if d == 1 else int(REGEN_CAP[d])

# Actions the player may rebind (keyboard and mouse; the gamepad layout stays as GameInput made it). Up to SLOTS bindings each.
const SLOTS := 3
const ACTIONS := [
	["move_left", "Doleva"], ["move_right", "Doprava"], ["jump", "Skok"], ["crouch", "Krčení"], ["shoot", "Střelba"],
	["reload", "Přebití"], ["interact", "Použít / prohledat"], ["cover", "Krýt se"], ["switch_weapon", "Přepnout zbraň"],
]
const SHARED_PAIR := ["cover", "interact"]      # share E by default on purpose (cover at a barricade, use elsewhere)

signal changed

var values := DEFAULTS.duplicate()
var bindings := {}            # action -> Array of codes ("key:<physical keycode>", "mouse:<button>")
var _defaults := {}           # the bindings GameInput made, to reset to
var _save_queued := false
var _window_touched := false  # the player (or the exported game) has chosen a window mode: otherwise the window is left to the engine / dev flags
var ducked := false:      # the pause menu: effects off, music low
	set(v):
		ducked = v
		_apply("music")
		_apply("sfx")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_buses()
	for a in ACTIONS:
		_defaults[a[0]] = _codes_of(a[0])
		bindings[a[0]] = _defaults[a[0]].duplicate()
	if OS.has_feature("template") and not FileAccess.file_exists(PATH):
		values["window_mode"] = 1      # the exported game's first start (testers): full screen; a 1920×1080 window does not fit a laptop screen with its taskbar
	_load()
	apply_all()

# ------------------------------------------------------------------ values

func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS[key])

func set_value(key: String, v: Variant) -> void:
	if values.get(key) == v:
		return
	values[key] = v
	if key == "window_mode" or key == "resolution":
		_window_touched = true
	_apply(key)
	_queue_save()
	changed.emit()

func reset_group(keys: Array) -> void:
	for k in keys:
		values[k] = DEFAULTS[k]
		if k == "window_mode" or k == "resolution":
			_window_touched = true
		_apply(k)
	_queue_save()
	changed.emit()

func apply_all() -> void:
	for k in DEFAULTS:
		_apply(k)
	for a in ACTIONS:
		_apply_binding(a[0])

func _apply(key: String) -> void:
	match key:
		"master": _set_volume("Master", float(values[key]))
		"music": _set_volume(BUS_MUSIC, float(values[key]) * (0.35 if ducked else 1.0))
		"sfx": _set_volume(BUS_SFX, 0.0 if ducked else float(values[key]))
		"window_mode", "resolution": _apply_window()
		"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[key] else DisplayServer.VSYNC_DISABLED)
		"max_fps": Engine.max_fps = int(values[key])
		"msaa":
			if is_inside_tree():
				get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][clampi(MSAA_LEVELS.find(int(values[key])), 0, 3)]
		"render_scale":
			if is_inside_tree():
				var s := clampf(float(values[key]), 0.5, 1.0)
				get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if s >= 0.999 else Viewport.SCALING_3D_MODE_FSR
				get_viewport().scaling_3d_scale = s

func _apply_window() -> void:
	if DisplayServer.get_name() == "headless" or not (_window_touched or OS.has_feature("template")):
		return
	for a in OS.get_cmdline_args():
		if a in ["--fullscreen", "--windowed", "--resolution"] or a.begins_with("--position"):
			return
	if int(values["window_mode"]) == 1:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var size: Vector2i = RESOLUTIONS[clampi(int(values["resolution"]), 0, RESOLUTIONS.size() - 1)]
	var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	size = Vector2i(mini(size.x, screen.x), mini(size.y, screen.y))
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - size) / 2)

func _make_buses() -> void:
	for n in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")

func _set_volume(bus: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, linear <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.001)))

# ------------------------------------------------------------------ key bindings

func _codes_of(action: String) -> Array:
	var out := []
	if not InputMap.has_action(action):
		return out
	for e in InputMap.action_get_events(action):
		var c := event_code(e)
		if c != "" and out.size() < SLOTS:
			out.append(c)
	return out

static func event_code(e: InputEvent) -> String:
	if e is InputEventKey:
		return "key:%d" % (e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode)
	if e is InputEventMouseButton:
		return "mouse:%d" % e.button_index
	return ""

static func code_event(code: String) -> InputEvent:
	var parts := code.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	if parts[0] == "key":
		var k := InputEventKey.new()
		k.physical_keycode = int(parts[1]) as Key
		return k
	if parts[0] == "mouse":
		var m := InputEventMouseButton.new()
		m.button_index = int(parts[1]) as MouseButton
		return m
	return null

static func code_label(code: String) -> String:
	var parts := code.split(":")
	if parts.size() != 2:
		return "—"
	var n := int(parts[1])
	if parts[0] == "mouse":
		match n:
			MOUSE_BUTTON_LEFT: return "Levé tlačítko myši"
			MOUSE_BUTTON_RIGHT: return "Pravé tlačítko myši"
			MOUSE_BUTTON_MIDDLE: return "Prostřední tlačítko myši"
			MOUSE_BUTTON_WHEEL_UP: return "Kolečko nahoru"
			MOUSE_BUTTON_WHEEL_DOWN: return "Kolečko dolů"
		return "Tlačítko myši %d" % n
	match n:
		KEY_SPACE: return "Mezerník"
		KEY_LEFT: return "Šipka vlevo"
		KEY_RIGHT: return "Šipka vpravo"
		KEY_UP: return "Šipka nahoru"
		KEY_DOWN: return "Šipka dolů"
		KEY_ENTER, KEY_KP_ENTER: return "Enter"
		KEY_SHIFT: return "Shift"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_TAB: return "Tab"
		KEY_BACKSPACE: return "Backspace"
	var s := OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(n as Key))
	if s == "":
		s = OS.get_keycode_string(n as Key)
	return s if s != "" else "Klávesa %d" % n

func slot_code(action: String, slot: int) -> String:
	var arr: Array = bindings.get(action, [])
	return arr[slot] if slot < arr.size() else ""

# Binds `code` to one slot of `action` ("" clears it). A key taken by another action is taken away from it (cover and interact may share one).
func set_binding(action: String, slot: int, code: String) -> void:
	var arr: Array = bindings[action].duplicate()
	while arr.size() <= slot:
		arr.append("")
	arr[slot] = code
	if code != "":
		for i in arr.size():
			if i != slot and arr[i] == code:
				arr[i] = ""
		for a in ACTIONS:
			var other: String = a[0]
			if other == action or (action in SHARED_PAIR and other in SHARED_PAIR):
				continue
			var oarr: Array = bindings[other].duplicate()
			var hit := false
			for i in oarr.size():
				if oarr[i] == code:
					oarr[i] = ""
					hit = true
			if hit:
				bindings[other] = _compact(oarr)
				_apply_binding(other)
	bindings[action] = _compact(arr)
	_apply_binding(action)
	_queue_save()
	changed.emit()

func reset_bindings() -> void:
	for a in ACTIONS:
		bindings[a[0]] = _defaults[a[0]].duplicate()
		_apply_binding(a[0])
	_queue_save()
	changed.emit()

func _compact(arr: Array) -> Array:
	return arr.filter(func(c): return c != "")

func _apply_binding(action: String) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey or e is InputEventMouseButton:
			InputMap.action_erase_event(action, e)
	for c in bindings.get(action, []):
		var e := code_event(c)
		if e != null:
			InputMap.action_add_event(action, e)

# ------------------------------------------------------------------ file

func _queue_save() -> void:
	if _save_queued:
		return
	_save_queued = true
	get_tree().create_timer(0.4, true, false, true).timeout.connect(save)

func save() -> void:
	_save_queued = false
	var cf := ConfigFile.new()
	for k in values:
		cf.set_value("settings", k, values[k])
	for a in ACTIONS:
		if bindings[a[0]] != _defaults[a[0]]:
			cf.set_value("controls", a[0], bindings[a[0]])
	if cf.save(PATH) != OK:
		push_warning("Settings: cannot write %s" % PATH)

func _load() -> void:
	values = DEFAULTS.duplicate()
	if OS.has_feature("template"):      # an exported game starts full screen
		values["window_mode"] = 1
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for k in DEFAULTS:
		if cf.has_section_key("settings", k) and typeof(cf.get_value("settings", k)) == typeof(DEFAULTS[k]):
			values[k] = cf.get_value("settings", k)
			if k == "window_mode" or k == "resolution":
				_window_touched = true
	for a in ACTIONS:
		if cf.has_section_key("controls", a[0]):
			var raw: Variant = cf.get_value("controls", a[0])
			if raw is Array:
				var arr := []
				for c in raw:
					if typeof(c) == TYPE_STRING and code_event(c) != null and arr.size() < SLOTS:
						arr.append(c)
				bindings[a[0]] = arr
