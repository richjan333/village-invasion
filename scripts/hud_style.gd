class_name HudStyle
extends RefCounted
# The look of the HUD text strips (see Hud._strip) for screens that build their own labels: a dark teal box with a teal rim carries the contrast,
# so the text needs no outline and reads on any background. Used by the part 2 evidence folder, the flight HUD and the landing HUD.

const BG := Color(0.04, 0.11, 0.15, 0.88)
const RIM := Color(0.25, 0.85, 0.78)
const INK := Color(0.7, 1.0, 0.95)

static func box(bg := BG, rim := RIM, radius := 14, mx := 18.0, my := 7.0, rim_w := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = mx
	sb.content_margin_right = mx
	sb.content_margin_top = my
	sb.content_margin_bottom = my
	sb.border_color = rim
	sb.set_border_width_all(rim_w)
	return sb

# Turns an existing Label into a boxed strip.
static func strip(l: Label, size: int, ink := INK, bg := BG, rim := RIM) -> Label:
	var fv := FontVariation.new()
	fv.base_font = ThemeDB.fallback_font
	fv.variation_embolden = 0.4
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ink)
	l.remove_theme_color_override("font_outline_color")
	l.remove_theme_constant_override("outline_size")
	l.add_theme_stylebox_override("normal", box(bg, rim))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# Shrinks a strip round its text (wrapped at `max_w`) and hides it while the text is empty; call after every text change. The label must be anchored
# at its centre (PRESET_CENTER_TOP / BOTTOM with grow both) so it spreads from there.
static func fit(l: Label, max_w: float) -> void:
	l.visible = l.text != ""
	if l.text == "":
		return
	var sb := l.get_theme_stylebox("normal")
	var pad := sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
	var m := l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, max_w - pad, l.get_theme_font_size("font_size"))
	l.custom_minimum_size = Vector2(minf(m.x * 1.04 + 8.0, max_w - pad) + pad, 0.0)
	l.size = Vector2(l.custom_minimum_size.x, 0.0)
