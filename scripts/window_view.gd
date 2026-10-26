class_name WindowView
extends Control
# The view from the kitchen window: a 3D scene of our own street (WindowWorld, in a SubViewport with its own world) with saucers, striding
# robots and fleeing neighbours, seen through the window frame and curtains drawn on top. Closes after `duration` seconds or on E (after a short while).

signal closed

var duration := 8.0
var _t := 0.0
var _closing := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
	Sfx.play("siren", -14.0, 0.7)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.handle_input_locally = false
	vp.size = Vector2i(get_viewport_rect().size)      # a zero-sized viewport trips the SSAO / glow buffers
	vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(vp)
	var world := WindowWorld.new()
	vp.add_child(world)
	var frame := _Frame.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.view = self
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_t += delta
	if _closing:
		return
	if _t > duration or (_t > 1.8 and Input.is_action_just_pressed("interact")):
		_closing = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		await tw.finished
		closed.emit()
		queue_free()

# The window frame, curtains, siren glow and prompt drawn over the 3D view.
class _Frame extends Control:
	var view: WindowView

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var sz := get_viewport_rect().size
		var t := view._t
		var fr := Color(0.9, 0.86, 0.78)
		draw_rect(Rect2(0, 0, sz.x, 40), fr)
		draw_rect(Rect2(0, sz.y - 40, sz.x, 40), fr)
		draw_rect(Rect2(0, 0, 40, sz.y), fr)
		draw_rect(Rect2(sz.x - 40, 0, 40, sz.y), fr)
		draw_rect(Rect2(sz.x / 2.0 - 8, 0, 16, sz.y), fr)
		draw_rect(Rect2(0, sz.y * 0.4 - 6, sz.x, 12), fr)
		# bevel: lit upper-left edges and shaded lower-right edges make the frame read as a solid wooden window
		var hi := fr.lightened(0.35)
		var lo := fr.darkened(0.35)
		draw_rect(Rect2(40, 40, sz.x - 80, 5), lo)
		draw_rect(Rect2(40, 40, 5, sz.y - 80), lo)
		draw_rect(Rect2(40, sz.y - 45, sz.x - 80, 5), hi)
		draw_rect(Rect2(sz.x - 45, 40, 5, sz.y - 80), hi)
		draw_rect(Rect2(sz.x / 2.0 - 8, 0, 3, sz.y), hi)
		draw_rect(Rect2(sz.x / 2.0 + 5, 0, 3, sz.y), lo)
		draw_rect(Rect2(0, sz.y * 0.4 - 6, sz.x, 3), hi)
		draw_rect(Rect2(0, sz.y * 0.4 + 3, sz.x, 3), lo)
		var cur := Color(0.78, 0.42, 0.3)
		draw_rect(Rect2(0, 0, 130, sz.y), cur)
		draw_rect(Rect2(sz.x - 130, 0, 130, sz.y), cur)
		for i in 6:
			draw_rect(Rect2(i * 22.0 + 6.0, 0, 3, sz.y), cur.darkened(0.25))
			draw_rect(Rect2(sz.x - 130.0 + i * 22.0 + 6.0, 0, 3, sz.y), cur.darkened(0.25))
		# the sill with a geranium pot, and Kája's head and shoulders leaning in at the bottom left
		var sill := Color(0.62, 0.5, 0.4)
		draw_rect(Rect2(0, sz.y - 62, sz.x, 22), sill)
		draw_rect(Rect2(0, sz.y - 44, sz.x, 4), sill.darkened(0.3))
		var px := sz.x - 260.0
		draw_rect(Rect2(px, sz.y - 112, 46, 50), Color(0.72, 0.36, 0.24))
		for k in 5:
			draw_circle(Vector2(px + 8.0 + k * 8.0, sz.y - 122.0 - (k % 2) * 8.0), 11.0, Color(0.85, 0.15, 0.25))
			draw_circle(Vector2(px + 4.0 + k * 9.0, sz.y - 112.0), 9.0, Color(0.2, 0.5, 0.25))
		var lean := sin(t * 1.3) * 3.0
		var sc := Color(0.08, 0.06, 0.09, 0.93)
		draw_circle(Vector2(230.0 + lean, sz.y - 118.0), 62.0, sc)
		for k in 7:
			draw_circle(Vector2(190.0 + k * 13.0 + lean, sz.y - 168.0 + absf(k - 3) * 4.0), 20.0, sc)      # the curls
		draw_colored_polygon(PackedVector2Array([Vector2(60.0, sz.y - 40.0), Vector2(110.0 + lean, sz.y - 85.0), Vector2(350.0 + lean, sz.y - 85.0), Vector2(410.0, sz.y - 40.0)]), sc)
		var sway := sin(t * 0.8) * 5.0
		draw_rect(Rect2(130.0 + sway, 0, 6, sz.y * 0.15), cur.darkened(0.15))
		var tint := 0.08 + 0.06 * sin(t * 5.0)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.1, 0.1, tint))
		var font := ThemeDB.fallback_font
		if t > 1.8 and not view._closing:
			draw_string(font, Vector2(sz.x / 2.0 - 120, sz.y - 14), "[E] odejít od okna", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.3, 0.2, 0.2))
