class_name Hud
extends CanvasLayer
# CRT-flavoured HUD: health bar, ammo pips, zone name, captions, end screens.

var player: Player
var _panel: PanelContainer
var _health_bar: ProgressBar
var _health_label: Label
var _ammo_label: Label
var _zone_label: Label
var _stats_label: Label
var _caption: Label
var _cover_label: Label
var _hint: Label
var _objective: Label
var _center: Label
var _flash: ColorRect
var _dim: ColorRect
var _caption_tw: Tween
var _ammo_coins: Control
var _ammo_cur := 2
var _ammo_max := 2
var _ammo_reload := false
var _green := Color(0.45, 1.0, 0.65)
var _amber := Color(1.0, 0.75, 0.3)

func _ready() -> void:
	layer = 10
	_build()
	Game.caption.connect(show_caption)
	Game.zone_changed.connect(_on_zone)
	Game.state_changed.connect(_on_state)

func bind(p: Player) -> void:
	player = p
	p.ammo_changed.connect(_on_ammo)
	p.health_changed.connect(_on_health)
	_on_ammo(p.ammo, p.max_ammo, false)
	_on_health(p.health, Player.MAX_HEALTH)

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.55
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", int(size * 1.18))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	return l

# Tiny vector icons drawn in code (house, heart) so the HUD does not depend on font glyphs.
func _icon(kind: String, color: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(24, 22)
	c.draw.connect(func():
		if kind == "house":
			c.draw_colored_polygon(PackedVector2Array([Vector2(12, 1), Vector2(23, 11), Vector2(19, 11), Vector2(19, 21), Vector2(5, 21), Vector2(5, 11), Vector2(1, 11)]), color)
			c.draw_rect(Rect2(10, 13, 5, 8), Color(0.03, 0.08, 0.08))
		else:
			c.draw_circle(Vector2(7.5, 8), 5.5, color)
			c.draw_circle(Vector2(16.5, 8), 5.5, color)
			c.draw_colored_polygon(PackedVector2Array([Vector2(2.2, 10.5), Vector2(21.8, 10.5), Vector2(12, 21)]), color))
	return c

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(20, 18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.11, 0.15, 0.94)
	sb.border_color = Color(0.25, 0.85, 0.78, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var zh := HBoxContainer.new()
	zh.add_theme_constant_override("separation", 8)
	v.add_child(zh)
	zh.add_child(_icon("house", Color(0.35, 0.95, 0.9)))
	_zone_label = _label(16, Color(0.35, 0.95, 0.9))
	zh.add_child(_zone_label)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	v.add_child(hb)
	hb.add_child(_icon("heart", Color(0.95, 0.22, 0.28)))
	_health_label = _label(18, _green)
	_health_label.text = "ZDRAVÍ"
	hb.add_child(_health_label)
	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(220, 22)
	_health_bar.show_percentage = false
	_health_bar.max_value = Player.MAX_HEALTH
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.03, 0.04, 0.7)
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.2, 0.86, 0.58)
	fill.set_corner_radius_all(6)
	_health_bar.add_theme_stylebox_override("background", bg)
	_health_bar.add_theme_stylebox_override("fill", fill)
	hb.add_child(_health_bar)
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", 10)
	v.add_child(ah)
	_ammo_label = _label(18, _amber)
	ah.add_child(_ammo_label)
	_ammo_coins = Control.new()
	_ammo_coins.custom_minimum_size = Vector2(120, 26)
	_ammo_coins.draw.connect(func():
		for i in _ammo_max:
			var full := i < _ammo_cur and not _ammo_reload
			var c := Vector2(13 + i * 28, 13)
			_ammo_coins.draw_circle(c, 10.0, Color(1.0, 0.8, 0.25) if full else Color(0.25, 0.22, 0.15, 0.8))
			if full:
				_ammo_coins.draw_circle(c + Vector2(-2.5, -2.5), 3.5, Color(1.0, 0.95, 0.65)))
	ah.add_child(_ammo_coins)
	_stats_label = _label(16, Color(0.85, 0.8, 1.0))
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stats_label.position = Vector2(-300, 20)
	_stats_label.size = Vector2(280, 60)
	add_child(_stats_label)
	_caption = _label(26, Color(1.0, 0.95, 0.8))
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.position = Vector2(-500, -150)
	_caption.size = Vector2(1000, 50)
	_caption.modulate.a = 0.0
	add_child(_caption)
	_cover_label = _label(20, Color(0.45, 1.0, 0.9))
	_cover_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cover_label.position = Vector2(-500, -95)
	_cover_label.size = Vector2(1000, 40)
	add_child(_cover_label)
	_objective = _label(20, Color(1.0, 0.85, 0.45))
	_objective.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective.position = Vector2(-450, 16)
	_objective.size = Vector2(900, 30)
	_objective.modulate.a = 0.0
	add_child(_objective)
	_hint = _label(18, Color(0.7, 1.0, 0.95))
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(-500, -64)
	_hint.size = Vector2(1000, 30)
	_hint.modulate.a = 0.0
	add_child(_hint)
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.0, 0.06, 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_center = _label(54, Color(1, 1, 1))
	_center.set_anchors_preset(Control.PRESET_CENTER)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center.position = Vector2(-500, -140)
	_center.size = Vector2(1000, 280)
	_center.modulate.a = 0.0
	add_child(_center)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.1, 0.1, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

func _process(_delta: float) -> void:
	_cover_label.text = Game.cover_prompt
	var metres := roundi(player.global_position.x) if player else 0
	_stats_label.text = "SESTŘELENO %d\nOBČANÉ %d/%d\nVZDÁLENOST %d m" % [Game.kills, Game.npcs_alive, Game.npcs_total, metres]

func _on_health(cur: int, mx: int) -> void:
	var prev := _health_bar.value
	_health_bar.value = cur
	_health_label.text = "ZDRAVÍ %3d" % cur
	var fill := _health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = _green if cur > mx * 0.5 else (_amber if cur > mx * 0.25 else Color(1.0, 0.3, 0.3))
	if cur < prev:
		_flash.color.a = 0.35
		create_tween().tween_property(_flash, "color:a", 0.0, 0.35)

func _on_ammo(cur: int, mx: int, reloading: bool) -> void:
	_ammo_cur = cur
	_ammo_max = mx
	_ammo_reload = reloading
	_ammo_label.text = "PŘEBÍJÍM…" if reloading else "NÁBOJE"
	if _ammo_coins:
		_ammo_coins.custom_minimum_size = Vector2(maxf(120.0, mx * 28.0), 26)
		_ammo_coins.queue_redraw()

func _on_zone(zone_name: String) -> void:
	_zone_label.text = zone_name

func show_caption(text: String, seconds := 3.0) -> void:
	_caption.text = text
	if _caption_tw:
		_caption_tw.kill()
	_caption.modulate.a = 1.0
	_caption_tw = create_tween()
	_caption_tw.tween_interval(seconds)
	_caption_tw.tween_property(_caption, "modulate:a", 0.0, 0.6)

func set_objective(text: String) -> void:
	var full := "◆ " + text if text != "" else ""
	if full == _objective.text:
		return
	_objective.text = full
	create_tween().tween_property(_objective, "modulate:a", 1.0 if text != "" else 0.0, 0.4)

# Full-screen view out of the window; returns when the hero closes it.
func show_window_view(seconds := 8.0) -> void:
	var wv := WindowView.new()
	wv.duration = seconds
	add_child(wv)
	await wv.closed

# Resting inside a house: dark screen and a countdown.
func show_rest(seconds: int, place := "v domě") -> void:
	var layer := ColorRect.new()
	layer.color = Color(0.02, 0.01, 0.04, 0.0)
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	var l := _label(34, Color(1.0, 0.9, 0.7))
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(-400, -40)
	l.size = Vector2(800, 80)
	layer.add_child(l)
	create_tween().tween_property(layer, "color:a", 0.75, 0.4)
	for i in range(seconds, 0, -1):
		l.text = "Odpočíváš %s…  %d" % [place, i]
		await get_tree().create_timer(1.0).timeout
	var tw := create_tween()
	tw.tween_property(layer, "color:a", 0.0, 0.4)
	await tw.finished
	layer.queue_free()

# A black title card between two scenes, TV-series style (white capitals for place and time, a typed line of description under them).
# card_in() fades to black and types the text, card_out() fades back to the game.
var _card: ColorRect
var _card_label: Label

func card_in(place: String, time: String, description: String, fade := 0.9, hold := 3.2) -> void:
	_card = ColorRect.new()
	_card.color = Color(0, 0, 0, 0)
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_card_label = Label.new()
	_card_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_label.add_theme_font_size_override("font_size", 30)
	_card_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	_card.add_child(_card_label)
	var tw := create_tween()
	tw.tween_property(_card, "color:a", 1.0, fade)
	await tw.finished
	var head := "%s\n%s\n\n" % [place.to_upper(), time]
	var total := description.length()
	var typed_time := minf(hold * 0.7, total * 0.045)
	var t := 0.0
	while t < hold:
		var n := int(clampf(t / maxf(typed_time, 0.01), 0.0, 1.0) * total)
		_card_label.text = head + description.substr(0, n)
		await get_tree().process_frame
		t += get_process_delta_time()
	_card_label.text = head + description

func card_out(fade := 1.0) -> void:
	if _card == null:
		return
	_card_label.text = ""
	var tw := create_tween()
	tw.tween_property(_card, "color:a", 0.0, fade)
	await tw.finished
	_card.queue_free()
	_card = null

func show_hint(text: String, seconds := 8.0) -> void:
	_hint.text = text
	_hint.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(_hint, "modulate:a", 0.0, 1.0)

func _on_state(s: int) -> void:
	if s == Game.State.PLAY and Game.part2:
		_center.text = ""
		_center.modulate.a = 0.0
		_dim.color.a = 0.0
	if s == Game.State.WIN:
		var secs := int(Game.time)
		_center.add_theme_color_override("font_color", Color(0.5, 1.0, 0.8))
		# the radio always rounds up to 110 %; the real figure counts citizens saved, aliens shot and (a little) the time
		var saved := float(Game.npcs_alive) / maxf(float(Game.npcs_total), 1.0)
		var real := int(round(clampf(20.0 + 50.0 * saved + 25.0 * minf(Game.kills / 60.0, 1.0) + 15.0 * clampf(1.0 - (Game.time - 300.0) / 900.0, 0.0, 1.0), 0.0, 99.0)))
		_center.text = "KONEC PRVNÍ ČÁSTI – ÚV TĚ PŘIJAL\n\nPLÁN SPLNĚN NA 110 %%\n(Rozhlas zaokrouhlil, skutečně %d %%)\n\nčas %d:%02d   sestřeleno %d   občané %d/%d\n\nEnter – hrát znovu" % [real, secs / 60, secs % 60, Game.kills, Game.npcs_alive, Game.npcs_total]
		_center.add_theme_font_size_override("font_size", 34)
		create_tween().tween_property(_center, "modulate:a", 1.0, 0.8)
		create_tween().tween_property(_dim, "color:a", 0.6, 0.8)
	elif s == Game.State.LOSE:
		_center.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
		_center.text = "Zpátky na poslední odpočívadlo" if Game.part2 else "VETŘELCI ZVÍTĚZILI\n\nEnter – zkusit znovu"
		_center.add_theme_font_size_override("font_size", 44)
		create_tween().tween_property(_center, "modulate:a", 1.0, 0.8)
		create_tween().tween_property(_dim, "color:a", 0.6, 0.8)
