extends Node
# Part 3 "Čmelák", the flight in the game (scenes/part3_flight.tscn): Part3Story switches here after boarding in the hangar.
# The flight is FlightLevel (scripts/part3/flight/); landing on the saucer's deck ends part 3 and goes on into part 4 "Talíř" (Part4Story, in Main).
# Dev: `godot --path . -- --start=let` (Main forwards it here), or run this scene directly.

var level: FlightLevel
var _bot: FlightBot
var _over: Label
var _dim: ColorRect
var _done := false

func _ready() -> void:
	Game.state = Game.State.PLAY
	Save.checkpoint("let")
	level = FlightLevel.new()
	level.name = "Flight"
	add_child(level)
	level.landed_on_ship.connect(_on_landed)
	level.process_physics_priority = 1
	for a in OS.get_cmdline_user_args():      # dev: --flightbot flies the autopilot, --flight-x=<route x> starts further on (fields 0, clouds 1800, ship 3600, deck 5000)
		if a == "--flightbot":
			level.plane.bot = true
			_bot = FlightBot.new(level)
		elif a.begins_with("--flight-x="):
			var fx := float(a.trim_prefix("--flight-x="))
			level.reset_to(fx, FlightRoute.floor_y(fx) + 12.0)
		elif a.begins_with("--shot="):      # dev: a screenshot after --shot-delay= seconds (default 6, past the take-off card)
			_shot.call_deferred(a.trim_prefix("--shot="))
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 1)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_dim)
	_over = Label.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_over.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_over.add_theme_font_size_override("font_size", 48)
	_over.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	_over.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_over.add_theme_constant_override("outline_size", 9)
	layer.add_child(_over)
	_over.text = "AGROLETIŠTĚ JZD\nVzlet\n\nŠipky / WASD: výška a rychlost · levé tlačítko: karabina · Shift / pravé: postřik"
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(_dim, "color:a", 0.0, 1.2)
	tw.parallel().tween_property(_over, "modulate:a", 0.0, 1.2)
	level.say("Operátor (vysílačka): Věž Čmelákovi, máte volno. Teda… nemáte, ale leťte.", 4.0)

func _shot(path: String) -> void:
	var delay := 6.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-delay="):
			delay = float(a.trim_prefix("--shot-delay="))
	await get_tree().create_timer(delay).timeout
	var xs := []
	for a in OS.get_cmdline_user_args():      # --flight-shots=300,1900 takes one picture per route x (path with %x)
		if a.begins_with("--flight-shots="):
			xs = Array(a.trim_prefix("--flight-shots=").split(","))
	if xs.is_empty():
		get_viewport().get_texture().get_image().save_png(path)
	for sx in xs:
		level.reset_to(float(sx), FlightRoute.floor_y(float(sx)) + 12.0)
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png(path.replace("%x", String(sx)))
	get_tree().quit()

func _physics_process(_delta: float) -> void:
	if _bot != null and level.plane.bot:
		_bot.drive()

func _on_landed() -> void:
	for a in OS.get_cmdline_user_args():      # dev: --finale-shots=<path with %t> takes pictures of the closing shot at 1, 3, 5 and 6.5 s
		if a.begins_with("--finale-shots="):
			for st in [1.0, 3.0, 5.0, 6.5]:
				await get_tree().create_timer(st - (level.finale_t)).timeout
				get_viewport().get_texture().get_image().save_png(a.trim_prefix("--finale-shots=").replace("%t", "%.1f" % st))
			get_tree().quit()
			return
	await get_tree().create_timer(FlightLevel.FINALE_LEN - 1.0).timeout      # the closing shot (FlightLevel._finale_tick) plays out first
	_over.text = "KONEC 3. ČÁSTI\n\nČmelák dosedl na hřbet talíře.\nKrávy jsou někde uvnitř."
	var tw := create_tween()
	tw.tween_property(_dim, "color:a", 1.0, 1.0)
	tw.parallel().tween_property(_over, "modulate:a", 1.0, 1.0)
	await tw.finished
	await get_tree().create_timer(2.6).timeout
	_done = true
	Part4Story.pending = "talir"      # Main starts part 4 (the ship) on the landing deck
	Loading.go_to_scene("res://scenes/main.tscn", "talir")

func _unhandled_input(e: InputEvent) -> void:
	if _done and ((e is InputEventKey and e.pressed and (e.physical_keycode == KEY_ENTER or e.physical_keycode == KEY_KP_ENTER)) or GameInput.is_joy_confirm(e)):
		Game.reset()
		Loading.go_to_scene("res://scenes/main.tscn")
