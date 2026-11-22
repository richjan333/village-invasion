class_name Part2Guide
extends Control
# "Where do I go?" for a player who does not read: a small bobbing arrow (shrunk 2026-11-22: the big one fought the scenery for attention) at the edge of the screen pointing at the next clue while it is off screen,
# with a gold "?" in it (the same "?" that stands over the clue). Hidden during fights and while the clue is already in view.
# Evidence drives it with update(target_world_pos or null); no text, only a short ping when the arrow appears after a pause.

var cam: Camera3D
var _t := 0.0
var _side := 1.0          # +1: the clue is to the right of the screen, -1: to the left
var _alpha := 0.0
var _want := false
var _off_for := 99.0
var _font: Font

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

# `target` is a world position, or null when there is nothing to point at; `allowed` is false during fights and cutscenes.
func update(target, allowed: bool, delta: float) -> void:
	_t += delta
	_want = false
	if target != null and allowed and cam != null:
		var p: Vector3 = target
		var vp := get_viewport_rect().size
		var behind := cam.is_position_behind(p)
		var sp := cam.unproject_position(p)
		var on_screen := not behind and sp.x > vp.x * 0.08 and sp.x < vp.x * 0.92
		if not on_screen:
			_want = true
			if behind:
				_side = 1.0
			else:
				_side = 1.0 if sp.x > vp.x * 0.5 else -1.0
	if _want and _alpha < 0.05 and _off_for > 10.0:
		Sfx.play("pickup", -10.0, 1.4)
	_off_for = 0.0 if _want else _off_for + delta
	_alpha = move_toward(_alpha, 1.0 if _want else 0.0, delta * 3.0)
	visible = _alpha > 0.01
	queue_redraw()

func _draw() -> void:
	if _alpha <= 0.01:
		return
	var vp := get_viewport_rect().size
	var pulse := 1.0 + sin(_t * 5.0) * 0.08
	var nudge := (sin(_t * 5.0) * 0.5 + 0.5) * 12.0
	var c := Vector2(vp.x * 0.5 + _side * (vp.x * 0.5 - 84.0 - nudge), vp.y * 0.46)
	var col := Color(1.0, 0.82, 0.25, _alpha * 0.85)
	var dark := Color(0.2, 0.1, 0.0, _alpha * 0.85)
	var s := 40.0 * pulse
	# the arrow: a fat chevron pointing to the side of the clue, outlined so that it reads on any background
	var pts := PackedVector2Array([
		c + Vector2(_side * s, 0), c + Vector2(-_side * s * 0.1, -s * 0.95), c + Vector2(-_side * s * 0.1, -s * 0.42),
		c + Vector2(-_side * s * 0.9, -s * 0.42), c + Vector2(-_side * s * 0.9, s * 0.42), c + Vector2(-_side * s * 0.1, s * 0.42),
		c + Vector2(-_side * s * 0.1, s * 0.95)])
	var outline := PackedVector2Array(pts)
	outline.append(pts[0])
	draw_colored_polygon(pts, col)
	draw_polyline(outline, dark, 5.0)
	# the gold "?" disc above it: the thing to look for
	var d := c + Vector2(0, -s * 1.6)
	draw_circle(d, 26.0, dark)
	draw_circle(d, 22.0, col)
	var q := "?"
	var fs := 36
	var w := _font.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(_font, d + Vector2(-w * 0.5, 12.0), q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, dark)
