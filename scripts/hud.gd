class_name Hud
extends CanvasLayer
# CRT-flavoured HUD: health bar, ammo pips, zone name, captions, end screens.

var player: Player
var _panel: PanelContainer
var _stats_panel: PanelContainer
var _health_bar: ProgressBar
var _health_chip_display: Control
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
var _vignette: ColorRect
var _caption_tw: Tween
var _ammo_shells: Control
var _ammo_cur := 2
var _ammo_max := 2
var _ammo_reload := false
var _ammo_reload_progress := 0.0
var _damage_chip := 100
var _health_chip_tw: Tween
var _vignette_tw: Tween
var _green := Color(0.45, 1.0, 0.65)
var _amber := Color(1.0, 0.75, 0.3)

func _ready() -> void:
	layer = 10
	_build()
	_reticle = Control.new()
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.z_index = 100
	_reticle.draw.connect(_draw_reticle)
	add_child(_reticle)
	Game.caption.connect(show_caption)
	Game.zone_changed.connect(_on_zone)
	Game.state_changed.connect(_on_state)

	# Dev flag: simulate damage for demo
	if "--hud-demo" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.0).timeout
		if player:
			_on_health(22, Player.MAX_HEALTH)

# Light reticle that replaces the OS cursor while playing: a thin ring with four ticks and a dot, drawn on the mouse position.
var _reticle: Control

func _draw_reticle() -> void:
	var c := Color(1.0, 0.9, 0.15, 1.0)      # bright yellow with a thick dark outline: reads on the sky, the facades and the road alike
	var d := Color(0.0, 0.0, 0.0, 0.9)
	for pass_i in 2:
		var col := d if pass_i == 0 else c
		var w := 6.0 if pass_i == 0 else 3.0
		_reticle.draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 36, col, w, true)
		for a in 4:
			var v := Vector2.RIGHT.rotated(a * PI * 0.5)
			_reticle.draw_line(v * 21.0, v * 32.0, col, w, true)
	_reticle.draw_circle(Vector2.ZERO, 5.0, d)
	_reticle.draw_circle(Vector2.ZERO, 3.2, c)

func _update_reticle() -> void:
	var playing := Game.state == Game.State.PLAY and DisplayServer.get_name() != "headless"
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if playing else Input.MOUSE_MODE_VISIBLE
	_reticle.visible = playing
	if playing:
		_reticle.position = get_viewport().get_mouse_position()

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
	l.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.03, 1.0))
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l

# White speech bubble for the texts at the bottom of the screen: dark text, rounded corners, sized to the text and centred above `bottom` px from the bottom edge.
func _bubble_style(l: Label) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.96)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	l.add_theme_stylebox_override("normal", sb)
	l.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12))
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _fit_bubble(l: Label, bottom: float) -> void:
	l.visible = l.text != ""      # an empty label would still draw its white box at the old size
	if l.text == "":
		return
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var m := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, 900.0, fs)
	var w := minf(m.x, 900.0) + 56.0
	var h := m.y + 26.0
	l.offset_left = -w * 0.5      # offsets from the bottom-centre anchor (position would be read in parent coordinates once the HUD has a size)
	l.offset_right = w * 0.5
	l.offset_top = -bottom - h
	l.offset_bottom = -bottom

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
	var hb := VBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	v.add_child(hb)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 8)
	hb.add_child(hh)
	hh.add_child(_icon("heart", Color(0.95, 0.22, 0.28)))
	_health_label = _label(18, _green)
	_health_label.text = "ZDRAVÍ"
	hh.add_child(_health_label)
	# Health bar with damage chip overlay
	var health_container := Control.new()
	health_container.custom_minimum_size = Vector2(220, 22)
	hh.add_child(health_container)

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
	health_container.add_child(_health_bar)

	# Damage chip overlay (white segment behind current health)
	_health_chip_display = Control.new()
	_health_chip_display.custom_minimum_size = Vector2(220, 22)
	_health_chip_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_chip_display.draw.connect(_draw_health_chip)
	health_container.add_child(_health_chip_display)
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", 10)
	v.add_child(ah)
	_ammo_label = _label(18, _amber)
	ah.add_child(_ammo_label)
	_ammo_shells = Control.new()
	_ammo_shells.custom_minimum_size = Vector2(60, 26)  # 10+6+10 px width, 24 px height
	_ammo_shells.draw.connect(_draw_shells)
	ah.add_child(_ammo_shells)
	# Top-right stats panel (same style as left panel)
	_stats_panel = PanelContainer.new()
	_stats_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stats_panel.position = Vector2(-300, 18)
	var sb_stats := StyleBoxFlat.new()
	sb_stats.bg_color = Color(0.04, 0.11, 0.15, 0.94)
	sb_stats.border_color = Color(0.25, 0.85, 0.78, 1.0)
	sb_stats.set_border_width_all(3)
	sb_stats.set_corner_radius_all(14)
	sb_stats.set_content_margin_all(14)
	_stats_panel.add_theme_stylebox_override("panel", sb_stats)
	add_child(_stats_panel)
	_stats_label = _label(16, Color(0.35, 0.95, 0.9))  # Cyan like left panel labels
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.custom_minimum_size = Vector2(260, 90)  # Match left panel height
	_stats_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_stats_panel.add_child(_stats_label)
	_caption = _label(32, Color(1.0, 0.95, 0.8))
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_style(_caption)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.modulate.a = 0.0
	add_child(_caption)
	_cover_label = _label(26, Color(0.45, 1.0, 0.9))
	_cover_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_style(_cover_label)
	add_child(_cover_label)
	_objective = _label(26, Color(1.0, 0.85, 0.45))
	_objective.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective.position = Vector2(-380, 16)
	_objective.size = Vector2(760, 90)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.modulate.a = 0.0
	add_child(_objective)
	_hint = _label(24, Color(0.7, 1.0, 0.95))
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_style(_hint)
	_hint.modulate.a = 0.0
	add_child(_hint)
	# Red hurt vignette (under panels, full screen)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.z_index = -100  # Behind 3D content but in CanvasLayer
	var vignette_mat := ShaderMaterial.new()
	vignette_mat.shader = load("res://shaders/hurt_vignette.gdshader")
	_vignette.material = vignette_mat
	add_child(_vignette)
	# Ensure vignette covers full viewport
	_vignette.anchor_left = 0.0
	_vignette.anchor_top = 0.0
	_vignette.anchor_right = 1.0
	_vignette.anchor_bottom = 1.0
	_vignette.offset_left = 0.0
	_vignette.offset_top = 0.0
	_vignette.offset_right = 0.0
	_vignette.offset_bottom = 0.0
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

func _process(delta: float) -> void:
	_update_reticle()
	if _cover_label.text != Game.cover_prompt:
		_cover_label.text = Game.cover_prompt
		_fit_bubble(_cover_label, 150.0)
	var route_position := Part2.route_x(player.global_position.x) if player and Game.part2 else (player.global_position.x if player else 0.0)
	var metres := roundi(route_position)
	# Format stats: label name + value, right-aligned
	_stats_label.text = "SESTŘELENO %d\nOBČANÉ %d/%d\nVZDÁLENOST %d m" % [Game.kills, Game.npcs_alive, Game.npcs_total, metres]

	# Update reload progress
	if _ammo_reload:
		_ammo_reload_progress = 1.0 - clampf(player._reload_left / float(player._w.reload), 0.0, 1.0)
		_ammo_shells.queue_redraw()
	else:
		_ammo_reload_progress = 0.0

	# Redraw health chip
	if _health_chip_display:
		_health_chip_display.queue_redraw()

func _draw_health_chip() -> void:
	# Draw white damage chip segment that lags behind current health
	var bar_width := 220.0
	var bar_height := 22.0
	var mx := Player.MAX_HEALTH

	# Calculate positions
	var current_pos := (_health_bar.value / float(mx)) * bar_width
	var chip_pos := (_damage_chip / float(mx)) * bar_width

	# Draw white segment from current health to damage chip (if damage chip is ahead)
	if chip_pos > current_pos and _damage_chip > _health_bar.value:
		var chip_width := chip_pos - current_pos
		_health_chip_display.draw_rect(Rect2(current_pos, 0, chip_width, bar_height), Color(1.0, 1.0, 1.0, 0.4))

func _on_health(cur: int, mx: int) -> void:
	var prev := _health_bar.value
	_health_bar.value = cur
	_health_label.text = "ZDRAVÍ %3d" % cur

	# Update health bar color: green -> amber -> red
	var fill := _health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if cur > mx * 0.5:
		fill.bg_color = _green
	elif cur > mx * 0.25:
		fill.bg_color = _amber
	else:
		fill.bg_color = Color(1.0, 0.3, 0.3)

	# Hurt feedback: a red flash on damage that fades into the low-health pulse (below 30 %)
	var low := cur < mx * 0.3
	if cur < prev:
		_flash_vignette(low)
		# Animate damage chip from previous health down to current health
		if _health_chip_tw:
			_health_chip_tw.kill()
		_damage_chip = prev
		_health_chip_tw = create_tween()
		_health_chip_tw.tween_property(self, "_damage_chip", cur, 0.4)

	if cur >= prev:
		if low:
			if not _pulsing:
				_pulse_vignette()
		else:
			_pulsing = false
			if _vignette_tw:
				_vignette_tw.kill()
			_vignette.material.set_shader_parameter("intensity", 0.0)

func _on_ammo(cur: int, mx: int, reloading: bool) -> void:
	_ammo_cur = cur
	_ammo_max = mx
	_ammo_reload = reloading
	var wname: String = Player.WEAPON_NAMES.get(player.weapon_id, "") if player and player.owned.size() > 1 else ""
	_ammo_label.text = "PŘEBÍJÍM…" if reloading else ("NÁBOJE" if wname == "" else wname)
	if _ammo_shells:
		_ammo_shells.custom_minimum_size = Vector2(maxf(60.0, mx * 16.0 + 4.0), 26)      # the carbine's magazine is longer
		_ammo_shells.queue_redraw()

func _draw_shells() -> void:
	# Draw shotgun shells: 10×24 px each (18 px body + 6 px brass base), 6 px gap, vertically centered
	for i in _ammo_max:
		var full := i < _ammo_cur and not _ammo_reload
		var x := 2 + i * 16  # 10 px shell + 6 px gap
		var y := 1  # Vertically center 24 px height in 26 px container

		# Brass base (tan, wider bottom) - 10 px wide, 6 px tall at bottom
		var brass_color := Color(0.92, 0.78, 0.35) if full else Color(0.45, 0.38, 0.18, 0.7)
		_ammo_shells.draw_rect(Rect2(x, y + 18, 10, 6), brass_color)

		# Shell body (red cylinder) - 10 px wide, 18 px tall
		var body_color := Color(1.0, 0.35, 0.25) if full else Color(0.45, 0.15, 0.1, 0.7)
		_ammo_shells.draw_rect(Rect2(x, y, 10, 18), body_color)

		# Highlight stripe on full shell (left edge)
		if full:
			_ammo_shells.draw_rect(Rect2(x + 2, y + 3, 2, 12), Color(1.0, 0.65, 0.45, 0.8))

		# Rim detail (line between body and brass)
		if full:
			_ammo_shells.draw_line(Vector2(x, y + 18), Vector2(x + 10, y + 18), Color(0.75, 0.62, 0.25, 0.9), 0.5)

	# Draw reload progress bar if reloading - thin (3 px tall)
	if _ammo_reload:
		var bar_width := 55.0
		var bar_height := 3.0
		var bar_x := 2.0
		var bar_y := 26.0

		# Background
		_ammo_shells.draw_rect(Rect2(bar_x, bar_y, bar_width, bar_height), Color(0.1, 0.1, 0.1, 0.6))

		# Progress fill
		_ammo_shells.draw_rect(Rect2(bar_x, bar_y, bar_width * _ammo_reload_progress, bar_height), _amber)

func _on_zone(zone_name: String) -> void:
	_zone_label.text = zone_name

var _pulsing := false

func _flash_vignette(then_pulse: bool) -> void:
	# Flash the vignette red on damage (strong, visible flash); at low health it fades into the pulse instead of switching off
	if _vignette_tw:
		_vignette_tw.kill()
	_pulsing = false
	_vignette.material.set_shader_parameter("intensity", 0.8)
	_vignette_tw = create_tween()
	_vignette_tw.tween_property(_vignette.material, "shader_parameter/intensity", 0.35 if then_pulse else 0.0, 0.4)
	if then_pulse:
		_vignette_tw.tween_callback(_pulse_vignette)

func _pulse_vignette() -> void:
	# Gently pulse the vignette when health is below 30%
	if _vignette_tw:
		_vignette_tw.kill()
	_pulsing = true
	_vignette_tw = create_tween()
	_vignette_tw.set_loops()
	_vignette_tw.tween_property(_vignette.material, "shader_parameter/intensity", 0.35, 1.2)
	_vignette_tw.tween_property(_vignette.material, "shader_parameter/intensity", 0.15, 1.2)

func show_caption(text: String, seconds := 3.0) -> void:
	_caption.text = text
	_fit_bubble(_caption, 100.0)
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

# Resting inside a house: a still picture of the treatment (assets/rest/) with the line, or a dark screen and a countdown.
# `image` names a picture in assets/rest/ directly (part-2 rest spots); a house passes its `kind` instead.
func show_rest(seconds: int, place := "v domě", kind := "", line := "", player: Player = null, image := "", react := "") -> void:
	if kind != "" or image != "":
		var scene := RestScene.new()
		scene.kind = kind
		scene.image = image
		scene.place = place if image != "" else ""
		scene.react = react
		scene.line = line
		scene.seconds = seconds
		scene.player = player
		add_child(scene)
		await scene.finished
		return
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
var _fade: ColorRect

# Full-screen black fade (alpha 0 = clear, 1 = black) over the picture, e.g. a cut from the dark intro to the street. Returns when it is done.
func fade_black(to_alpha: float, seconds: float) -> void:
	if _fade == null:
		_fade = ColorRect.new()
		_fade.color = Color(0, 0, 0, 0)
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fade)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", to_alpha, seconds)
	await tw.finished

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
	_fit_bubble(_hint, 24.0)
	_hint.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(_hint, "modulate:a", 0.0, 1.0)

func _on_state(s: int) -> void:
	if s == Game.State.PLAY and Game.part2:
		_center.text = ""
		_center.modulate.a = 0.0
		_dim.color.a = 0.0
	if s == Game.State.WIN and Game.part2:
		_center.add_theme_color_override("font_color", Color(0.5, 1.0, 0.8))
		_center.text = "KONEC DRUHÉ ČÁSTI\n\nEnter – pokračovat 3. částí"      # under the ending card; Main starts part 3 on Enter
		_center.add_theme_font_size_override("font_size", 34)
		create_tween().tween_property(_center, "modulate:a", 1.0, 0.8)
		create_tween().tween_property(_dim, "color:a", 0.6, 0.8)
	elif s == Game.State.WIN:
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
