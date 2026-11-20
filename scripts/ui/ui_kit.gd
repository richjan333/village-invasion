class_name UiKit
extends RefCounted
# The look of the menus (main menu, pause, settings, save slots): the dark teal boxes of the HUD (HudStyle), big buttons, one Theme for all of it.

const INK := Color(0.82, 1.0, 0.97)
const INK_DIM := Color(0.55, 0.78, 0.76)
const INK_OFF := Color(0.4, 0.5, 0.5)
const ACCENT := Color(1.0, 0.82, 0.42)      # the hovered / focused item: warm lamp light against the teal
const BG := Color(0.03, 0.08, 0.11, 0.92)
const BG_ITEM := Color(0.05, 0.14, 0.18, 0.9)
const BG_HOVER := Color(0.09, 0.26, 0.31, 0.96)
const RIM := HudStyle.RIM

static var _theme: Theme

static func font(embolden := 0.4) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = embolden
	return fv

static func box(bg: Color, rim: Color, radius := 10, mx := 22.0, my := 10.0, rim_w := 2) -> StyleBoxFlat:
	return HudStyle.box(bg, rim, radius, mx, my, rim_w)

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 28
	t.set_color("font_color", "Label", INK)
	for cls in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", cls, box(BG_ITEM, Color(RIM, 0.45)))
		t.set_stylebox("hover", cls, box(BG_HOVER, ACCENT))
		t.set_stylebox("pressed", cls, box(BG_HOVER, ACCENT))
		t.set_stylebox("focus", cls, box(BG_HOVER, ACCENT, 10, 22.0, 10.0, 3))
		t.set_stylebox("disabled", cls, box(Color(BG_ITEM, 0.5), Color(RIM, 0.15)))
		t.set_color("font_color", cls, INK)
		t.set_color("font_hover_color", cls, ACCENT)
		t.set_color("font_focus_color", cls, ACCENT)
		t.set_color("font_pressed_color", cls, ACCENT)
		t.set_color("font_disabled_color", cls, INK_OFF)
		t.set_font_size("font_size", cls, 28)
	t.set_stylebox("normal", "CheckButton", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	t.set_stylebox("pressed", "CheckButton", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	t.set_stylebox("hover", "CheckButton", box(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0)))
	t.set_stylebox("panel", "PanelContainer", box(BG, RIM, 16, 28.0, 22.0, 2))
	t.set_stylebox("panel", "PopupMenu", box(BG, RIM, 8, 8.0, 6.0))
	t.set_stylebox("hover", "PopupMenu", box(BG_HOVER, ACCENT, 6, 8.0, 4.0))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", ACCENT)
	t.set_font_size("font_size", "PopupMenu", 26)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.02, 0.05, 0.07)
	groove.set_corner_radius_all(6)
	groove.content_margin_top = 7.0
	groove.content_margin_bottom = 7.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(RIM, 0.85)
	fill.set_corner_radius_all(6)
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_constant("separation", "VBoxContainer", 10)
	return t

# A big menu button (the column of the main menu and of the pause menu).
static func big_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(560, 74)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 34)
	return b

static func label(text: String, size := 28, ink := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ink)
	return l

# "1:23:45" / "23:45"
static func clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60] if s >= 3600 else "%d:%02d" % [s / 60, s % 60]
