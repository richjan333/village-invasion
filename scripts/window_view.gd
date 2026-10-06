class_name WindowView
extends Control
# The view from the kitchen window: a drawn night street with saucers, striding robots and
# fleeing neighbours. Closes after `duration` seconds or on E (after a short while).

signal closed

var duration := 8.0
var _t := 0.0
var _closing := false
var _rng := RandomNumberGenerator.new()
var _blocks: Array = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
	Sfx.play("siren", -14.0, 0.7)
	_rng.seed = 1984
	var x := -40.0
	while x < 1400.0:
		var w := _rng.randf_range(90.0, 150.0)
		var h := _rng.randf_range(150.0, 300.0)
		_blocks.append(Rect2(x, 0.0, w, h))
		x += w + _rng.randf_range(10.0, 50.0)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _closing:
		return
	if _t > duration or (_t > 1.8 and Input.is_action_just_pressed("interact")):
		_closing = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		await tw.finished
		closed.emit()
		queue_free()

func _ellipse(c: Vector2, rx: float, ry: float, n := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _draw() -> void:
	var sz := get_viewport_rect().size
	var horizon := sz.y * 0.66
	# sky: violet to a fire-orange glow at the horizon
	var bands := 24
	for i in bands:
		var k := float(i) / (bands - 1)
		var c := Color(0.05, 0.03, 0.14).lerp(Color(0.62, 0.22, 0.2), pow(k, 2.2))
		draw_rect(Rect2(0, horizon * i / bands, sz.x, horizon / bands + 1.0), c)
	# stars and moon
	for i in 40:
		var sx := fmod(float(i) * 173.0, sz.x)
		var sy := fmod(float(i) * 61.0, horizon * 0.5)
		draw_circle(Vector2(sx, sy), 1.2, Color(1, 1, 1, 0.5 + 0.4 * sin(_t * 2.0 + i)))
	draw_circle(Vector2(sz.x * 0.82, sz.y * 0.16), 34.0, Color(0.95, 0.93, 0.8))
	# prefab estate on the horizon with lit windows
	for b in _blocks:
		var r := Rect2(b.position.x, horizon - b.size.y, b.size.x, b.size.y)
		draw_rect(r, Color(0.14, 0.1, 0.2))
		var wy := r.position.y + 14.0
		var row := 0
		while wy < horizon - 12.0:
			var wx := r.position.x + 10.0
			var col := 0
			while wx < r.end.x - 14.0:
				if (row * 7 + col * 13 + int(b.position.x)) % 5 < 2:
					draw_rect(Rect2(wx, wy, 8, 10), Color(1.0, 0.85, 0.45, 0.85))
				wx += 20.0
				col += 1
			wy += 24.0
			row += 1
	# saucers with tractor beams
	for i in 3:
		var sx := fmod(sz.x * (0.2 + 0.3 * i) + _t * (18.0 + 9.0 * i), sz.x + 300.0) - 150.0
		var sy := sz.y * (0.14 + 0.07 * i) + sin(_t * 1.3 + i) * 9.0
		var beam := PackedVector2Array([Vector2(sx - 14, sy + 14), Vector2(sx + 14, sy + 14), Vector2(sx + 70, horizon + 20), Vector2(sx - 70, horizon + 20)])
		draw_colored_polygon(beam, Color(0.5, 1.0, 0.8, 0.13 + 0.05 * sin(_t * 6.0 + i)))
		draw_colored_polygon(_ellipse(Vector2(sx, sy), 62.0, 15.0), Color(0.55, 0.58, 0.66))
		draw_colored_polygon(_ellipse(Vector2(sx, sy - 11.0), 24.0, 14.0), Color(0.45, 1.0, 0.85, 0.8))
		for k in 5:
			var on := int(_t * 4.0 + k + i) % 5 == 0
			draw_circle(Vector2(sx - 40.0 + k * 20.0, sy + 3.0), 3.0, Color(1.0, 0.2, 0.2) if on else Color(0.3, 0.1, 0.1))
	# street, kerb, lamp posts
	draw_rect(Rect2(0, horizon, sz.x, sz.y - horizon), Color(0.1, 0.09, 0.12))
	draw_rect(Rect2(0, horizon, sz.x, 8.0), Color(0.3, 0.28, 0.32))
	for i in 5:
		var lx := sz.x * (0.08 + 0.22 * i)
		draw_rect(Rect2(lx - 3, horizon - 120.0, 6, 120.0), Color(0.22, 0.2, 0.24))
		draw_circle(Vector2(lx + 12, horizon - 122.0), 12.0, Color(1.0, 0.7, 0.35, 0.9))
		draw_colored_polygon(PackedVector2Array([Vector2(lx + 4, horizon - 118.0), Vector2(lx + 20, horizon - 118.0), Vector2(lx + 60, horizon + 40), Vector2(lx - 30, horizon + 40)]), Color(1.0, 0.7, 0.35, 0.08))
	# robots striding along the street and fleeing neighbours
	for i in 4:
		var rx := fmod(sz.x * 1.2 - (_t * (46.0 + i * 8.0) + i * 300.0), sz.x + 200.0) - 100.0
		_robot(Vector2(rx, horizon + 44.0 + (i % 2) * 22.0), 0.9 + 0.12 * (i % 2), float(i))
	for i in 3:
		var px := fmod(_t * (110.0 + i * 20.0) + i * 330.0, sz.x + 100.0) - 50.0
		_person(Vector2(px, horizon + 66.0 + i * 12.0), float(i))
	# laser flashes
	var f := fmod(_t, 1.7)
	if f < 0.12:
		var from := Vector2(sz.x * 0.55, horizon + 20.0)
		draw_line(from, Vector2(sz.x * 0.12, horizon + 60.0), Color(1.0, 0.25, 0.25, 0.9), 3.0)
		draw_circle(Vector2(sz.x * 0.12, horizon + 60.0), 16.0, Color(1.0, 0.7, 0.3, 0.7))
	# window frame: dark outline, cross mullion, curtains
	var fr := Color(0.9, 0.86, 0.78)
	draw_rect(Rect2(0, 0, sz.x, 40), fr)
	draw_rect(Rect2(0, sz.y - 40, sz.x, 40), fr)
	draw_rect(Rect2(0, 0, 40, sz.y), fr)
	draw_rect(Rect2(sz.x - 40, 0, 40, sz.y), fr)
	draw_rect(Rect2(sz.x / 2.0 - 8, 0, 16, sz.y), fr)
	draw_rect(Rect2(0, sz.y * 0.4 - 6, sz.x, 12), fr)
	var cur := Color(0.78, 0.42, 0.3)
	draw_rect(Rect2(0, 0, 130, sz.y), cur)
	draw_rect(Rect2(sz.x - 130, 0, 130, sz.y), cur)
	for i in 6:
		draw_rect(Rect2(i * 22.0 + 6.0, 0, 3, sz.y), cur.darkened(0.25))
		draw_rect(Rect2(sz.x - 130.0 + i * 22.0 + 6.0, 0, 3, sz.y), cur.darkened(0.25))
	# siren glow tint
	var tint := 0.08 + 0.06 * sin(_t * 5.0)
	draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.1, 0.1, tint))
	var font := ThemeDB.fallback_font
	if _t > 1.8 and not _closing:
		draw_string(font, Vector2(sz.x / 2.0 - 120, sz.y - 14), "[E] odejít od okna", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.3, 0.2, 0.2))

func _robot(p: Vector2, s: float, ph: float) -> void:
	var step := sin(_t * 5.0 + ph) * 8.0 * s
	var dark := Color(0.08, 0.1, 0.14)
	draw_line(p + Vector2(-8, 0) * s, p + Vector2(-8 + step, 40) * s, dark, 7.0 * s)
	draw_line(p + Vector2(8, 0) * s, p + Vector2(8 - step, 40) * s, dark, 7.0 * s)
	draw_rect(Rect2(p + Vector2(-18, -52) * s, Vector2(36, 54) * s), Color(0.2, 0.24, 0.3))
	draw_rect(Rect2(p + Vector2(-12, -74) * s, Vector2(24, 20) * s), Color(0.28, 0.32, 0.4))
	draw_rect(Rect2(p + Vector2(-9, -68) * s, Vector2(18, 5) * s), Color(1.0, 0.1, 0.1))
	draw_line(p + Vector2(-18, -40) * s, p + Vector2(-34, -20) * s, dark, 6.0 * s)
	draw_line(p + Vector2(18, -40) * s, p + Vector2(34, -26) * s, dark, 6.0 * s)

func _person(p: Vector2, ph: float) -> void:
	var step := sin(_t * 12.0 + ph) * 6.0
	var c := Color(0.85, 0.7, 0.45) if int(ph) % 2 == 0 else Color(0.5, 0.7, 0.9)
	draw_line(p + Vector2(-3, 0), p + Vector2(-3 + step, 22), Color(0.1, 0.1, 0.15), 4.0)
	draw_line(p + Vector2(3, 0), p + Vector2(3 - step, 22), Color(0.1, 0.1, 0.15), 4.0)
	draw_rect(Rect2(p + Vector2(-7, -24), Vector2(14, 26)), c)
	draw_circle(p + Vector2(0, -32), 8.0, Color(0.9, 0.75, 0.6))
	draw_line(p + Vector2(-7, -18), p + Vector2(-14, -34), c, 4.0)
	draw_line(p + Vector2(7, -18), p + Vector2(14, -34), c, 4.0)
