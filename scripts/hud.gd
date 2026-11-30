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
var _caption: Label      # the text of a dialogue bubble (the bubble itself is _dialog_box)
var _dialog_box: PanelContainer
var _dialog_tag: Label
var _note: Label
var _cover_label: Label
var _hint: Label
var _objective: Label
var _bottom_stack: VBoxContainer
var _top_stack: VBoxContainer
var _center: Label
var _flash: ColorRect
var _dim: ColorRect
var _vignette: ColorRect
var _caption_tw: Tween
var _note_tw: Tween
var _hint_tw: Tween
var _objective_tw: Tween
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

# The project renders at 1920x1080 (canvas_items stretch). K scales the side panels, K_FULL the full-screen cards and end screens.
const K := 1.3
const K_FULL := 1.5
const BAR_W := 220.0 * K
const BAR_H := 22.0 * K
# Text kinds, each with its own place and look (see show_caption): dialogue = white bubble bottom centre, radio / phone = dark bubble in the same
# place, notes = small dark strip under the objective, hints = cyan strip below the dialogue, objective = amber strip top centre, cover prompt = key chip bottom left.
const DIALOG_W := 760.0
const STACK_W := 1000.0
const SIDE_GAP := 480.0
const TOP_W := 1920.0 - 2.0 * SIDE_GAP - 20.0      # the strips under the objective stay between the two panels
const RADIO_WORDS := ["rozhlas", "telefon", "lince", "vysílač", "ústřední"]
static var _speaker_re := RegEx.create_from_string("^\\p{Lu}[^\\d.!?%,\\n]{1,39}$")

func _ready() -> void:
	layer = 10
	add_to_group("hud")
	_build()
	_reticle = Control.new()
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.z_index = 100
	_reticle.draw.connect(_draw_reticle)
	add_child(_reticle)
	Game.caption.connect(show_caption)
	Game.hit_confirmed.connect(_on_hit)
	_edges = Control.new()      # arrows on the screen edge for aliens just out of view (they spawn off screen, often behind the hero)
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.draw.connect(_draw_edges)
	add_child(_edges)
	Game.zone_changed.connect(_on_zone)
	Game.state_changed.connect(_on_state)

	# Dev flag: simulate damage for demo
	if "--hud-demo" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.0).timeout
		if player:
			_on_health(22, Player.MAX_HEALTH)

# Light reticle that replaces the OS cursor while playing: a thin ring with four ticks and a dot, drawn on the mouse position.
var _reticle: Control

var _hit_t := 0.0          # the hit marker is showing (seconds left)
var _hit_kill := false

func _on_hit(kill: bool) -> void:
	if not Settings.get_value("hit_marker"):
		return
	_hit_kill = kill or (_hit_kill and _hit_t > 0.0)
	_hit_t = 0.32 if _hit_kill else 0.16
	_reticle.queue_redraw()

func _draw_reticle() -> void:
	var c := Color(1.0, 0.9, 0.15, 1.0)      # bright yellow with a thick dark outline: reads on the sky, the facades and the road alike
	var d := Color(0.0, 0.0, 0.0, 0.9)
	if _hit_t > 0.0:      # hit marker: four short diagonal strokes outside the ring, white for a hit, red and wider for a kill
		var hc := Color(1.0, 0.25, 0.2) if _hit_kill else Color(1.0, 1.0, 1.0)
		var r0 := 30.0 if _hit_kill else 27.0
		var r1 := r0 + (16.0 if _hit_kill else 11.0)
		for pass_i in 2:
			for a in 4:
				var v := Vector2.RIGHT.rotated(PI * 0.25 + a * PI * 0.5)
				_reticle.draw_line(v * r0, v * r1, d if pass_i == 0 else hc, (7.5 if pass_i == 0 else 4.0), true)
	for pass_i in 2:
		var col := d if pass_i == 0 else c
		var w := 7.0 if pass_i == 0 else 3.5
		_reticle.draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 36, col, w, true)
		for a in 4:
			var v := Vector2.RIGHT.rotated(a * PI * 0.5)
			_reticle.draw_line(v * 25.0, v * 38.0, col, w, true)
	_reticle.draw_circle(Vector2.ZERO, 6.0, d)
	_reticle.draw_circle(Vector2.ZERO, 3.8, c)

var _edges: Control
var _edge_marks: Array = []      # [screen pos on the edge, side (-1 left / 1 right), closeness 0..1]
const EDGE_RANGE := 22.0         # metres beyond the screen edge an alien is still marked

func _update_edges() -> void:
	_edge_marks.clear()
	var cam3 := get_viewport().get_camera_3d()
	if cam3 == null or player == null or cinema or Game.state != Game.State.PLAY or player.locked:
		_edges.queue_redraw()
		return
	var vs := get_viewport().get_visible_rect().size
	for e in get_tree().get_nodes_in_group("enemy"):
		var foe := e as Enemy
		if foe == null or foe.dead or not foe.visible:
			continue
		var p := foe.visual_point()
		if cam3.is_position_behind(p):
			continue
		var sp := cam3.unproject_position(p)
		if sp.x >= 0.0 and sp.x <= vs.x:
			continue
		var dist := absf(p.x - player.global_position.x)
		if dist > 40.0:
			continue
		var side := -1 if sp.x < 0.0 else 1
		var close := clampf(1.0 - (dist - 8.0) / EDGE_RANGE, 0.25, 1.0)
		_edge_marks.append([Vector2(18.0 if side < 0 else vs.x - 18.0, clampf(sp.y, 140.0, vs.y - 160.0)), side, close])
	_edges.queue_redraw()

func _draw_edges() -> void:
	if not Settings.get_value("hit_marker"):
		return
	for m in _edge_marks:
		var at: Vector2 = m[0]
		var side: int = m[1]
		var s := 14.0 + 10.0 * float(m[2])
		var pts := PackedVector2Array([at + Vector2(side * s, 0), at + Vector2(-side * s * 0.4, -s * 0.8), at + Vector2(-side * s * 0.4, s * 0.8)])
		_edges.draw_colored_polygon(pts, Color(0.0, 0.0, 0.0, 0.55 * float(m[2]) + 0.2))
		var inner := PackedVector2Array([at + Vector2(side * (s - 4.0), 0), at + Vector2(-side * (s * 0.4 - 2.5), -(s * 0.8 - 4.5)), at + Vector2(-side * (s * 0.4 - 2.5), s * 0.8 - 4.5)])
		_edges.draw_colored_polygon(inner, Color(1.0, 0.32, 0.25, 0.45 + 0.5 * float(m[2])))

# Cutscenes (the Committee, the farm's epilogue) hide the panels, the objective and the reticle; the dialogue stays.
var cinema := false

func set_cinema(on: bool) -> void:
	if cinema == on:
		return
	cinema = on
	for c: Control in [_panel, _stats_panel, _top_stack, _cover_label]:
		c.create_tween().tween_property(c, "modulate:a", 0.0 if on else 1.0, 0.4)

func _update_reticle() -> void:
	var playing := Game.state == Game.State.PLAY and DisplayServer.get_name() != "headless" and not cinema and not (player != null and player.locked)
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
	l.add_theme_font_size_override("font_size", int(size * 1.18 * K))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.03, 1.0))
	l.add_theme_constant_override("outline_size", int(8 * K))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l

# A rounded box for a text strip: background, optional border, margins around the text.
func _box(bg: Color, border: Color, radius: int, mx: float, my: float, border_w := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	return sb

# A plain-text strip (note, hint, objective, cover chip): no outline, the box carries the contrast.
func _strip(size: int, color: Color, box: StyleBox) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.4
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_stylebox_override("normal", box)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.visible = false
	return l

# Sets the label's minimum width to its text (wrapped at `max_w`) so a container shrinks the strip around the text; an empty text hides it.
func _fit(l: Label, max_w: float) -> void:
	l.visible = l.text != ""
	if l.text == "":
		return
	var sb := l.get_theme_stylebox("normal")
	var pad := sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var m := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, max_w - pad, fs)
	l.custom_minimum_size = Vector2(minf(m.x * 1.04 + 8.0, max_w - pad) + pad, 0.0)
	l.size.y = 0.0      # let the container take the wrapped height again

# Tiny vector icons drawn in code (house, heart) so the HUD does not depend on font glyphs.
func _icon(kind: String, color: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(24, 22) * K
	c.draw.connect(func():
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(K, K))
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
	_panel.position = Vector2(24, 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.11, 0.15, 0.94)
	sb.border_color = Color(0.25, 0.85, 0.78, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(14 * K))
	sb.set_content_margin_all(14 * K)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(8 * K))
	_panel.add_child(v)
	var zh := HBoxContainer.new()
	zh.add_theme_constant_override("separation", int(8 * K))
	v.add_child(zh)
	zh.add_child(_icon("house", Color(0.35, 0.95, 0.9)))
	_zone_label = _label(16, Color(0.35, 0.95, 0.9))
	zh.add_child(_zone_label)
	var hb := VBoxContainer.new()
	hb.add_theme_constant_override("separation", int(6 * K))
	v.add_child(hb)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", int(8 * K))
	hb.add_child(hh)
	hh.add_child(_icon("heart", Color(0.95, 0.22, 0.28)))
	_health_label = _label(18, _green)
	_health_label.text = "ZDRAVÍ"
	hh.add_child(_health_label)
	# Health bar with damage chip overlay
	var health_container := Control.new()
	health_container.custom_minimum_size = Vector2(BAR_W, BAR_H)
	hh.add_child(health_container)

	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(BAR_W, BAR_H)
	_health_bar.show_percentage = false
	_health_bar.max_value = Player.MAX_HEALTH
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.03, 0.04, 0.7)
	bg.set_corner_radius_all(int(6 * K))
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.2, 0.86, 0.58)
	fill.set_corner_radius_all(int(6 * K))
	_health_bar.add_theme_stylebox_override("background", bg)
	_health_bar.add_theme_stylebox_override("fill", fill)
	health_container.add_child(_health_bar)

	# Damage chip overlay (white segment behind current health)
	_health_chip_display = Control.new()
	_health_chip_display.custom_minimum_size = Vector2(BAR_W, BAR_H)
	_health_chip_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_chip_display.draw.connect(_draw_health_chip)
	health_container.add_child(_health_chip_display)
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", int(10 * K))
	v.add_child(ah)
	_ammo_label = _label(18, _amber)
	ah.add_child(_ammo_label)
	_ammo_shells = Control.new()
	_ammo_shells.custom_minimum_size = Vector2(60, 26) * K  # 10+6+10 px width, 24 px height, drawn at scale K
	_ammo_shells.draw.connect(_draw_shells)
	ah.add_child(_ammo_shells)
	# Top-right stats panel (same style as left panel)
	_stats_panel = PanelContainer.new()
	_stats_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stats_panel.position = Vector2(-(288.0 * K + 24.0), 22)
	var sb_stats := StyleBoxFlat.new()
	sb_stats.bg_color = Color(0.04, 0.11, 0.15, 0.94)
	sb_stats.border_color = Color(0.25, 0.85, 0.78, 1.0)
	sb_stats.set_border_width_all(3)
	sb_stats.set_corner_radius_all(int(14 * K))
	sb_stats.set_content_margin_all(14 * K)
	_stats_panel.add_theme_stylebox_override("panel", sb_stats)
	add_child(_stats_panel)
	_stats_label = _label(16, Color(0.35, 0.95, 0.9))  # Cyan like left panel labels
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_label.custom_minimum_size = Vector2(260, 90) * K  # Match left panel height
	_stats_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_stats_panel.add_child(_stats_label)
	# Bottom centre, growing upwards: the dialogue bubble with the hint strip under it, so they can never overlap.
	_bottom_stack = VBoxContainer.new()
	_bottom_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_stack.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_stack.offset_left = (1920.0 - STACK_W) * 0.5
	_bottom_stack.offset_right = -(1920.0 - STACK_W) * 0.5
	_bottom_stack.offset_bottom = -34.0
	_bottom_stack.offset_top = -40.0
	_bottom_stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_stack.alignment = BoxContainer.ALIGNMENT_END
	_bottom_stack.add_theme_constant_override("separation", 10)
	add_child(_bottom_stack)
	_dialog_box = PanelContainer.new()
	_dialog_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dialog_box.visible = false
	_bottom_stack.add_child(_dialog_box)
	var dv := VBoxContainer.new()
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_theme_constant_override("separation", 0)
	_dialog_box.add_child(dv)
	_dialog_tag = _strip(20, Color(0.1, 0.45, 0.5), StyleBoxEmpty.new())
	_dialog_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dialog_tag.size_flags_horizontal = Control.SIZE_FILL
	dv.add_child(_dialog_tag)
	_caption = _strip(28, Color(0.1, 0.1, 0.12), StyleBoxEmpty.new())
	_caption.size_flags_horizontal = Control.SIZE_FILL
	_caption.visible = true
	dv.add_child(_caption)
	_hint = _strip(22, Color(0.7, 1.0, 0.95), _box(Color(0.04, 0.11, 0.15, 0.88), Color(0.25, 0.85, 0.78), 14, 18, 7, 2))
	_hint.modulate.a = 0.0
	_bottom_stack.add_child(_hint)
	# Top centre between the two panels: the objective, with the one-line notes under it.
	_top_stack = VBoxContainer.new()
	_top_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_stack.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_stack.offset_left = SIDE_GAP
	_top_stack.offset_right = -SIDE_GAP
	_top_stack.offset_top = 22.0
	_top_stack.add_theme_constant_override("separation", 8)
	add_child(_top_stack)
	_objective = _strip(26, Color(1.0, 0.85, 0.45), _box(Color(0.1, 0.07, 0.02, 0.74), Color(1.0, 0.75, 0.3, 0.9), 14, 18, 6, 2))
	_objective.modulate.a = 0.0
	_top_stack.add_child(_objective)
	_note = _strip(22, Color(0.93, 0.96, 1.0), _box(Color(0.0, 0.0, 0.0, 0.58), Color(), 12, 16, 5))
	_top_stack.add_child(_note)
	_cover_label = _strip(22, Color(0.45, 1.0, 0.9), _box(Color(0.04, 0.11, 0.15, 0.9), Color(0.25, 0.85, 0.78), 10, 14, 5, 2))
	_cover_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_cover_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cover_label.offset_left = 34.0
	_cover_label.offset_bottom = -34.0
	_cover_label.offset_right = 34.0
	_cover_label.offset_top = -34.0
	add_child(_cover_label)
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
	_center.position = Vector2(-750, -210)
	_center.size = Vector2(1500, 420)
	_center.modulate.a = 0.0
	add_child(_center)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.1, 0.1, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

func _process(delta: float) -> void:
	_update_reticle()
	_update_edges()
	if _cover_label.text != Game.cover_prompt:
		_cover_label.text = Game.cover_prompt
		_fit(_cover_label, 520.0)
		_cover_label.offset_right = _cover_label.offset_left + _cover_label.custom_minimum_size.x
		_cover_label.offset_top = -34.0 - 40.0
	var route_position := Part2.route_x(player.global_position.x) if player and Game.part2 else (player.global_position.x if player else 0.0)
	if player and player.has_meta("hud_x"):      # inside the department store (MallMission): the distance stays that of the shop door
		route_position = float(player.get_meta("hud_x"))
	var metres := roundi(route_position)
	# Format stats: label name + value, right-aligned
	if Part4Story.active:      # inside the mother ship the road's metres mean nothing
		_stats_label.text = "SESTŘELENO %d" % Game.kills
		if AlienScript.learned != "":      # the side quest „Slabikář“ (AlienPrimer)
			_stats_label.text += "\nSLABIKÁŘ %d/%d" % [AlienPrimer.pages_found(), AlienPrimer.PAGES.size()]
	elif Game.part2:      # the villagers to protect are part 1's; behind the Committee the counter only stood still
		_stats_label.text = "SESTŘELENO %d\nVZDÁLENOST %d m" % [Game.kills, metres]
	else:
		_stats_label.text = "SESTŘELENO %d\nOBČANÉ %d/%d\nVZDÁLENOST %d m" % [Game.kills, Game.npcs_alive, Game.npcs_total, metres]
	if _hit_t > 0.0:
		_hit_t = maxf(_hit_t - delta, 0.0)
		_reticle.queue_redraw()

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
	var bar_width := BAR_W
	var bar_height := BAR_H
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
		_ammo_shells.custom_minimum_size = Vector2(maxf(60.0, mx * 16.0 + 4.0), 26) * K      # the carbine's magazine is longer
		_ammo_shells.queue_redraw()

func _draw_shells() -> void:
	_ammo_shells.draw_set_transform(Vector2.ZERO, 0.0, Vector2(K, K))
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

# Every on-screen line arrives here from Game.say and is sorted by what it is:
#  "Name: text"            dialogue: white bubble with the speaker's name, bottom centre
#  "Rozhlas: ..", phone    the same place, dark radio-style bubble
#  anything else           a note (zone name, wave announcement, save message): small dark strip under the objective
func show_caption(text: String, seconds := 3.0) -> void:
	var kind := "note"
	var who := ""
	var body := text
	var i := text.find(": ")
	if i > 1 and _speaker_re.search(text.substr(0, i)) != null and not text.begins_with("CHEAT"):
		who = text.substr(0, i)
		body = text.substr(i + 2)
		kind = "radio" if RADIO_WORDS.any(func(w): return who.to_lower().contains(w)) or who == "ÚV" else "dialog"
	if kind == "note":
		_note.text = text
		_fit(_note, TOP_W)
		_note.modulate.a = 1.0
		_note_tw = _restart_fade(_note_tw, _note, seconds, 0.5)
		return
	var radio := kind == "radio"
	_dialog_box.add_theme_stylebox_override("panel", _box(Color(0.04, 0.11, 0.15, 0.93) if radio else Color(1, 1, 1, 0.94), Color(0.25, 0.85, 0.78) if radio else Color(), 18, 22, 11, 2 if radio else 0))
	_caption.add_theme_color_override("font_color", Color(0.85, 1.0, 0.97) if radio else Color(0.1, 0.1, 0.12))
	_dialog_tag.add_theme_color_override("font_color", Color(0.45, 1.0, 0.9) if radio else (Color(0.08, 0.45, 0.52) if who.to_lower().begins_with("kája") else Color(0.72, 0.36, 0.08)))
	_dialog_tag.text = _speaker_title(who)
	_dialog_tag.visible = true
	_caption.text = body
	_fit(_caption, DIALOG_W)
	_caption.visible = true
	_dialog_box.visible = true
	_dialog_box.custom_minimum_size = Vector2.ZERO
	_dialog_box.size = Vector2.ZERO
	_dialog_box.modulate.a = 1.0
	_caption_tw = _restart_fade(_caption_tw, _dialog_box, seconds, 0.5)

# "STRÝC MILAN (telefon)" -> "Strýc Milan (telefon)"; names that are already written normally stay as they are.
func _speaker_title(who: String) -> String:
	if who != who.to_upper():
		return who
	var p := who.find(" (")
	var base := who if p < 0 else who.substr(0, p)
	var rest := "" if p < 0 else who.substr(p).to_lower()
	return (base if base.length() <= 3 else base.to_lower().capitalize()) + rest

# Holds a strip for `seconds`, fades it out and hides it (a hidden strip gives its room back to the others in the stack).
func _restart_fade(old: Tween, c: Control, seconds: float, fade: float) -> Tween:
	if old:
		old.kill()
	var tw := create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(c, "modulate:a", 0.0, fade)
	tw.tween_callback(func(): c.visible = false)
	return tw

func set_objective(text: String) -> void:
	var full := "◆ " + text if text != "" else ""
	if full == _objective.text:
		return
	_objective.text = full
	if _objective_tw:
		_objective_tw.kill()
	if text != "":
		_fit(_objective, TOP_W)
		_objective_tw = create_tween()
		_objective_tw.tween_property(_objective, "modulate:a", 1.0, 0.4)
	else:
		_objective_tw = create_tween()
		_objective_tw.tween_property(_objective, "modulate:a", 0.0, 0.4)
		_objective_tw.tween_callback(func(): _objective.visible = false)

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
	l.position = Vector2(-600, -60)
	l.size = Vector2(1200, 120)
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

var _card_gen := 0          # bumped by every card_in; a card_out / typing loop that was overtaken by a newer card leaves it alone

func card_in(place: String, time: String, description: String, fade := 0.9, hold := 3.2, background_alpha := 1.0) -> void:
	_card_gen += 1
	var gen := _card_gen
	# A card that is still on screen (or on its way out) is taken over, not replaced: two stacked black cards, or the old card's
	# card_out freeing the new one, made the hand-over (end of part 2 -> part 3) flicker.
	if _card == null or not is_instance_valid(_card):
		_card = ColorRect.new()
		_card.color = Color(0, 0, 0, 0)
		_card.set_anchors_preset(Control.PRESET_FULL_RECT)
		_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_card)
		_card_label = Label.new()
		_card_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_card_label.offset_left = 220.0      # C1: a long description ran off both screen edges in the intro card
		_card_label.offset_right = -220.0
		_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_card_label.add_theme_font_size_override("font_size", int(30 * K_FULL))
		_card_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
		_card.add_child(_card_label)
	var card := _card
	var label := _card_label
	label.text = ""
	if _card_tw != null and _card_tw.is_valid():
		_card_tw.kill()
	_card_tw = create_tween()
	_card_tw.tween_property(card, "color:a", background_alpha, fade)
	await _card_tw.finished
	if gen != _card_gen or not is_instance_valid(label):      # dismissed or taken over while it was fading in
		return
	var head := "%s\n%s\n\n" % [place.to_upper(), time]
	var total := description.length()
	var typed_time := minf(hold * 0.7, total * 0.045)
	var t := 0.0
	while t < hold:
		if gen != _card_gen or not is_instance_valid(label):      # the card was dismissed (part 3 starts on Enter) while it was still typing
			return
		var n := int(clampf(t / maxf(typed_time, 0.01), 0.0, 1.0) * total)
		label.text = head + description.substr(0, n)
		await get_tree().process_frame
		t += get_process_delta_time()
	if gen == _card_gen and is_instance_valid(label):
		label.text = head + description

var _card_tw: Tween

func card_out(fade := 1.0) -> void:
	if _card == null or not is_instance_valid(_card):
		return
	var card := _card
	var gen := _card_gen
	_card_label.text = ""
	if _card_tw != null and _card_tw.is_valid():
		_card_tw.kill()
	_card_tw = create_tween()
	_card_tw.tween_property(card, "color:a", 0.0, fade)
	await _card_tw.finished
	if gen != _card_gen:      # a newer card took this one over while it faded: it is that card's now
		return
	card.queue_free()
	if _card == card:
		_card = null

func show_hint(text: String, seconds := 8.0) -> void:
	_hint.text = text
	_fit(_hint, STACK_W)
	_hint.modulate.a = 1.0
	_hint_tw = _restart_fade(_hint_tw, _hint, seconds, 1.0)

func _on_state(s: int) -> void:
	if s == Game.State.PLAY and Game.part2:
		_center.text = ""
		_center.modulate.a = 0.0
		_dim.color.a = 0.0
	if s == Game.State.WIN and Game.part2:
		_center.add_theme_color_override("font_color", Color(0.5, 1.0, 0.8))
		_center.text = "KONEC DRUHÉ ČÁSTI\n\nEnter / A – pokračovat 3. částí"      # under the ending card; Main starts part 3 on Enter
		_center.add_theme_font_size_override("font_size", int(34 * K_FULL))
		create_tween().tween_property(_center, "modulate:a", 1.0, 0.8)
		create_tween().tween_property(_dim, "color:a", 0.6, 0.8)
	elif s == Game.State.WIN:
		var secs := int(Game.time)
		_center.add_theme_color_override("font_color", Color(0.5, 1.0, 0.8))
		# the radio always rounds up to 110 %; the real figure counts citizens saved, aliens shot and (a little) the time
		var saved := float(Game.npcs_alive) / maxf(float(Game.npcs_total), 1.0)
		var real := int(round(clampf(20.0 + 50.0 * saved + 25.0 * minf(Game.kills / 60.0, 1.0) + 15.0 * clampf(1.0 - (Game.time - 300.0) / 900.0, 0.0, 1.0), 0.0, 99.0)))
		_center.text = "KONEC PRVNÍ ČÁSTI – ÚV TĚ PŘIJAL\n\nPLÁN SPLNĚN NA 110 %%\n(Rozhlas zaokrouhlil, skutečně %d %%)\n\nčas %d:%02d   sestřeleno %d   občané %d/%d\n\nEnter / A – hrát znovu" % [real, secs / 60, secs % 60, Game.kills, Game.npcs_alive, Game.npcs_total]
		_center.add_theme_font_size_override("font_size", int(34 * K_FULL))
		create_tween().tween_property(_center, "modulate:a", 1.0, 0.8)
		create_tween().tween_property(_dim, "color:a", 0.6, 0.8)
	elif s == Game.State.LOSE:
		_center.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
		_center.text = "Zpátky na poslední odpočívadlo" if Game.part2 else "VETŘELCI ZVÍTĚZILI\n\nEnter / A – zkusit znovu"
		_center.add_theme_font_size_override("font_size", int(44 * K_FULL))
		create_tween().tween_property(_center, "modulate:a", 1.0, 0.8)
		create_tween().tween_property(_dim, "color:a", 0.6, 0.8)
