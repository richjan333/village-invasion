extends CanvasLayer
# Autoload "Loading": the loading screen shown at the start of the game, when a save is loaded, and between the parts (the flight, the landing,
# F5 / the end of a part). A still picture of the place, the part and place names, a tip and a bar.
#
# Two ways to use it:
#   Loading.go_to_scene(path, stage)        swap the whole scene (menu -> game, flight, landing, retry) under the screen
#   await Loading.cover(stage) ... await Loading.uncover()      the screen over a heavy build inside the running scene (Main.begin_part2/3)
# Godot builds the village synchronously in Main._ready, so nothing on the screen can move during that stretch: the picture and the bar are
# drawn once at "Stavím…" and stay as they are until the world stands. The scene file itself is loaded on a thread (the bar moves with it).
#
# Active only for a run from the menu, a run without any dev flag, or with `--loading`; any other dev flag leaves scene switches alone
# (tests and screenshots must not wait), `--no-loading` turns it off, and a headless run never shows it.
# Dev: `godot --path . scenes/menu.tscn -- --menu --loading-shot=<png> [--loading-stage=<stage>]` saves the screen for one stage and quits.

const LAYER := 120
const MIN_SHOW := 1.8              # seconds the screen stays at least (a fast load must not flash it)
const FADE_IN := 0.35
const FADE_OUT := 0.6
const MENU_BG := "res://assets/ui/menu_bg.jpg"
const REST_DIR := "res://assets/rest/"

# stage (Save.STAGES id) -> the picture in assets/rest/ ("" = the street of the menu picture, "ship" = drawn, no picture)
const PICTURES := {
	"estate": "estate", "industry": "industry", "fields": "fields", "forest": "forest", "jzd": "jzd",
	"bozenka": "jzd", "zetor": "pole3", "les3": "les3", "pole3": "pole3", "letiste": "letiste", "vez": "letiste", "hangar": "letiste", "let": "letiste",
	"pristani": "jzd",
}
const TIPS_ALL := [
	"Esc otevře pauzu. Tam se dá hra uložit i načíst.",
	"Hra se ukládá sama na začátku každé části a u odpočívadel.",
	"Co se třpytí otazníkem, je stopa. Zapiš ji do zápisníku klávesou E.",
	"Fronta na banány už stála. Teď stojí i fronta na vetřelce.",
	"Soudruzi z Výboru se postarají. Prý. Jako vždycky.",
	"V obchodě mají zase jen ocet. Zbraň si radši najdi sám.",
	"Dobrý knihovník ví, kde co leží. I pár vetřelců.",
]
const TIPS_PART := {
	1: ["Barikády chrání ulici. Bez sousedů by to nešlo.", "Střechy a okna jsou tvoje výhoda. Vetřelci se šplhat neučili."],
	2: ["Odpočívadla ukládají hru. Neboj se k nim vrátit.", "Krávy nezmizely samy. Hledej stopy."],
	3: ["Tetička Boženka ví víc, než říká.", "Zetor je pomalý, ale vydrží všechno."],
	4: ["Na lodi je tma, hučení a hlavně krávy. Hodně krav.", "Cestu dole v reaktoru hlídá paprsek. Přejdi věž přes patra."],
}

var _root: Control
var _pic: TextureRect
var _ship: Control
var _bar: ProgressBar2
var _status: Label
var _part_label: Label
var _title: Label
var _place: Label
var _tip: Label
var _shown := false
var _busy := false
var _progress := 0.0
var _indeterminate := true
var _t0 := 0.0
var _last_tip := ""
var _kb: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = LAYER
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--loading-shot="):
			_dev_shot.call_deferred(a.trim_prefix("--loading-shot="), _arg_of(args, "--loading-stage="))

func _arg_of(args: PackedStringArray, prefix: String) -> String:
	for a in args:
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""

# Should the switch go through the screen? (see the header)
func active() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var args := OS.get_cmdline_user_args()
	if "--no-loading" in args:
		return false
	return "--loading" in args or args.is_empty() or Save.in_game

func is_busy() -> bool:
	return _busy or _shown

# ------------------------------------------------------------------ switching scenes

func go_to_scene(path: String, stage := "", status := "Stavím svět…") -> void:
	if not active() or _busy:
		get_tree().change_scene_to_file.call_deferred(path)
		return
	_busy = true
	await _show(stage)
	var packed: PackedScene = null
	if ResourceLoader.load_threaded_request(path) == OK:
		var prog := []
		while true:
			var st := ResourceLoader.load_threaded_get_status(path, prog)
			if not prog.is_empty():
				_set_progress(float(prog[0]) * 0.55)
			if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break
			await get_tree().process_frame
		packed = ResourceLoader.load_threaded_get(path) as PackedScene
	if packed == null:
		packed = load(path) as PackedScene
	_set_progress(0.6, status)
	get_tree().paused = false
	Engine.time_scale = 1.0
	await get_tree().process_frame      # the bar is drawn once more before the main thread is busy with the build
	await get_tree().process_frame
	get_tree().change_scene_to_packed(packed)
	await _settle()
	await _hide()
	_busy = false

# Start the same scene again (a retry after a death) under the screen.
func reload_scene(stage := "") -> void:
	var scene := get_tree().current_scene
	if not active() or scene == null or scene.scene_file_path == "":
		get_tree().reload_current_scene()
		return
	go_to_scene(scene.scene_file_path, stage)

# After the new scene is in: three frames for its _ready, then (for a loaded save) until Main has put the hero on the saved spot.
func _settle() -> void:
	for i in 3:
		await get_tree().process_frame
	var t := 0.0
	while t < 12.0 and not Save.pending.is_empty():
		await get_tree().create_timer(0.1, true, false, true).timeout
		t += 0.1
	_set_progress(1.0, "Hotovo")

# ------------------------------------------------------------------ covering a build inside the running scene

func cover(stage := "", status := "Stavím svět…") -> void:
	if not active() or _busy or _shown:
		return
	_busy = true
	await _show(stage)
	_indeterminate = false
	_set_progress(0.6, status)
	await get_tree().process_frame
	await get_tree().process_frame

func uncover() -> void:
	if not _busy or not _shown:
		return
	_set_progress(1.0, "Hotovo")
	await get_tree().process_frame
	await get_tree().process_frame
	await _hide()
	_busy = false

# ------------------------------------------------------------------ the picture

# What the screen says for a stage: {part, part_text, title, place, picture}.
func info_for(stage: String) -> Dictionary:
	var info := Save.stage_info(stage)
	var part := int(info.get("part", 1))
	var picture := String(PICTURES.get(stage, ""))
	if part == 4 and stage != "pristani":
		picture = "ship"
	var place := String(info.get("name", ""))
	if stage == "" or stage == "dum" or info.is_empty():
		place = "Lhota  ·  ČSSR 1984"
	return {"part": part, "part_text": "%d. ČÁST" % part, "title": String(Save.PARTS.get(part, "")).to_upper(), "place": place, "picture": picture}

func _show(stage: String) -> void:
	_build()
	var info := info_for(stage)
	_part_label.text = String(info.part_text)
	_title.text = String(info.title)
	_place.text = String(info.place)
	_tip.text = _pick_tip(int(info.part))
	_set_picture(String(info.picture))
	_indeterminate = true
	_progress = 0.0
	_set_progress(0.05, "Načítám…")
	_root.modulate.a = 0.0
	_root.visible = true
	_shown = true
	_t0 = Time.get_ticks_msec() / 1000.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_root, "modulate:a", 1.0, FADE_IN)
	await tw.finished
	await get_tree().process_frame

func _hide() -> void:
	var left := MIN_SHOW - (Time.get_ticks_msec() / 1000.0 - _t0)
	if left > 0.0:
		await get_tree().create_timer(left, true, false, true).timeout
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_root, "modulate:a", 0.0, FADE_OUT)
	await tw.finished
	_root.visible = false
	_shown = false
	print("LOADING done after %.1f s" % (Time.get_ticks_msec() / 1000.0 - _t0))
	if _kb:
		_kb.kill()

func _pick_tip(part: int) -> String:
	var pool: Array = TIPS_ALL.duplicate()
	pool.append_array(TIPS_PART.get(part, []))
	pool.shuffle()
	for t in pool:
		if t != _last_tip:
			_last_tip = t
			return "Tip:  " + t
	return "Tip:  " + String(pool[0])

func _set_picture(pic: String) -> void:
	var path := MENU_BG if pic == "" else REST_DIR + pic + ".jpg"
	if pic == "ship" or not ResourceLoader.exists(path):
		_pic.texture = null
		_ship.visible = true
	else:
		_pic.texture = load(path) as Texture2D
		_ship.visible = false
	_pic.scale = Vector2.ONE
	_pic.pivot_offset = _pic.size * 0.5
	if _kb:
		_kb.kill()
	_kb = create_tween().set_ignore_time_scale(true)      # a slow push-in so the still does not look frozen while the bar moves
	_kb.tween_property(_pic, "scale", Vector2.ONE * 1.06, 14.0).set_trans(Tween.TRANS_SINE)

func _set_progress(p: float, status := "") -> void:
	_progress = maxf(_progress, p)
	if status != "":
		_status.text = status
	if _bar:
		_bar.queue_redraw()

func _process(_delta: float) -> void:
	if _shown and _bar and _indeterminate:
		_bar.queue_redraw()

# ------------------------------------------------------------------ building the nodes (once)

func _build() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP      # no clicks reach the menu under it (a double click must not start two games)
	_root.theme = UiKit.theme()
	_root.visible = false
	add_child(_root)
	var back := ColorRect.new()
	back.color = Color(0.01, 0.03, 0.05)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(back)
	_pic = TextureRect.new()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_pic)
	_ship = ShipBackdrop.new()
	_ship.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ship.visible = false
	_root.add_child(_ship)
	var shade := TextureRect.new()      # darker at the bottom (the texts) and a little at the edges
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.01, 0.03, 0.05, 0.0), Color(0.01, 0.03, 0.05, 0.55), Color(0.01, 0.03, 0.05, 0.94)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	for top in [true, false]:      # film bars, 1984 television
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size = Vector2(0, 70)
		bar.offset_top = 0.0 if top else -70.0
		bar.offset_bottom = 70.0 if top else 0.0
		_root.add_child(bar)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 140.0
	col.offset_right = -140.0
	col.offset_top = 70.0
	col.offset_bottom = -70.0
	col.alignment = BoxContainer.ALIGNMENT_END
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	_root.add_child(col)
	_part_label = UiKit.label("", 36, UiKit.ACCENT)
	col.add_child(_part_label)
	_title = UiKit.label("", 92, UiKit.INK)
	_title.add_theme_constant_override("outline_size", 10)
	_title.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.05))
	col.add_child(_title)
	_place = UiKit.label("", 40, UiKit.INK_DIM)
	col.add_child(_place)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	col.add_child(gap)
	var tip_box := PanelContainer.new()
	tip_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tip_box.add_theme_stylebox_override("panel", UiKit.box(UiKit.BG_ITEM, Color(UiKit.RIM, 0.45), 10, 24.0, 12.0))
	_tip = UiKit.label("", 30, UiKit.INK)
	tip_box.add_child(_tip)
	col.add_child(tip_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.custom_minimum_size = Vector2(0, 52)
	col.add_child(row)
	_bar = ProgressBar2.new()
	_bar.loading = self
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.custom_minimum_size = Vector2(0, 14)
	row.add_child(_bar)
	_status = UiKit.label("Načítám…", 30, UiKit.ACCENT)
	_status.custom_minimum_size = Vector2(300, 0)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_status)

# ------------------------------------------------------------------ dev screenshot

func _dev_shot(file: String, stage: String) -> void:
	await get_tree().create_timer(1.0).timeout
	_busy = true
	await _show(stage if stage != "" else "ulice")
	_indeterminate = false
	_set_progress(0.6, "Stavím svět…")
	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_png(file)
	get_tree().quit()

# ------------------------------------------------------------------ small drawing controls

# The flat bar: a dark groove, a lamp-yellow fill (cel-shaded, no gradient), a sweeping block while the length is not known.
class ProgressBar2 extends Control:
	var loading

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.02, 0.05, 0.07, 0.9))
		draw_rect(r, Color(UiKit.RIM, 0.35), false, 2.0)
		var inner := r.grow(-4.0)
		if loading == null:
			return
		if loading._indeterminate:
			var w := inner.size.x * 0.22
			var t := fmod(Time.get_ticks_msec() / 1400.0, 1.0)
			var x := inner.position.x + (inner.size.x + w) * t - w
			var a := maxf(x, inner.position.x)
			var b := minf(x + w, inner.end.x)
			if b > a:
				draw_rect(Rect2(a, inner.position.y, b - a, inner.size.y), UiKit.ACCENT)
		else:
			draw_rect(Rect2(inner.position, Vector2(inner.size.x * clampf(loading._progress, 0.0, 1.0), inner.size.y)), UiKit.ACCENT)

# The part 4 stand-in for a picture: the saucer's underside as a flat silhouette with a beam, over the same teal night as the menu.
class ShipBackdrop extends Control:
	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.07, 0.1))
		for i in 40:      # stars
			var p := Vector2(fmod(i * 397.0, s.x), fmod(i * 211.0, s.y * 0.5))
			draw_circle(p, 1.5 + (i % 3), Color(0.8, 1.0, 0.95, 0.35 + 0.1 * (i % 4)))
		var c := Vector2(s.x * 0.62, s.y * 0.36)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-110, 150), c + Vector2(110, 150), c + Vector2(330, 700), c + Vector2(-330, 700)]), Color(0.45, 0.95, 0.85, 0.12))
		draw_set_transform(c, 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 520.0, Color(0.08, 0.2, 0.24))
		draw_circle(Vector2(0, -90), 300.0, Color(0.1, 0.26, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 9:      # the row of lights on the rim
			draw_circle(c + Vector2((i - 4) * 100.0, 62.0 - absf(i - 4) * 4.0), 9.0, Color(1.0, 0.82, 0.42))
		draw_circle(c + Vector2(0, -60), 70.0, Color(0.3, 0.9, 0.8, 0.5))
