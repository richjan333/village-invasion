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
		var cur := Color(0.78, 0.42, 0.3)
		draw_rect(Rect2(0, 0, 130, sz.y), cur)
		draw_rect(Rect2(sz.x - 130, 0, 130, sz.y), cur)
		for i in 6:
			draw_rect(Rect2(i * 22.0 + 6.0, 0, 3, sz.y), cur.darkened(0.25))
			draw_rect(Rect2(sz.x - 130.0 + i * 22.0 + 6.0, 0, 3, sz.y), cur.darkened(0.25))
		var tint := 0.08 + 0.06 * sin(t * 5.0)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.1, 0.1, tint))
		var font := ThemeDB.fallback_font
		if t > 1.8 and not view._closing:
			draw_string(font, Vector2(sz.x / 2.0 - 120, sz.y - 14), "[E] odejít od okna", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.3, 0.2, 0.2))
