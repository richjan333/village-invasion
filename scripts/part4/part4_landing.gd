class_name Part4Landing
extends Node3D
# Part 4, the last playable piece (docs/DESIGN_part3_talir.md §3.10): Kája steers the saucer over the farm and sets the cows down in the pen with the
# tractor beam, one at a time like a crane game. The steering answers late, exactly like the Zetor (ZetorRide.RESPONSE): "the same response as a Zetor".
# Hold Space / left mouse / E: the beam lowers a cow; let go and it drops. In the pen it counts, anywhere else it lands in the field or the dung heap.
# After NEED cows in the pen the rest of the herd rains down and the ending plays (variant 1 "entry in the records + newspapers", see _end_card).
# A standalone scene (scenes/part4_landing.tscn) like the flight; dev: `godot --path . -- --start=pristani`, test: `-- --landingtest` (an autopilot plays it).

const RESPONSE := 0.45            # s between the key and the saucer doing something
const ACCEL := 4.2
const MAX_SPEED := 6.5
const DRAG := 1.1
const SAUCER_Y := 10.0
const X_MIN := -22.0
const X_MAX := 26.0
const PEN := Vector2(10.0, 21.0)
const HEAPS := [-7.0, 1.5]
const LOWER_SPEED := 3.4
const NEED := 5

var saucer: Node3D
var cam: Camera3D
var beam: MeshInstance3D
var beam_mat: StandardMaterial3D
var speed := 0.0
var in_pen := 0
var missed := 0
var in_heap := 0
var finished := false
var bot := false
var bot_move := 0.0
var bot_hold := false
var cow: Node3D
var cow_mode := ""            # "", "beam", "fall"
var cow_y := 0.0
var cow_vy := 0.0
var _queue: Array[Vector2] = []
var _clock := 0.0
var _last_throttle := 0.0
var _hud_count: Label
var _hud_hint: Label
var _hud_line: Label
var _card: ColorRect
var _card_label: Label
var _line_t := 0.0
var _penned: Array[Node3D] = []
var _cow_serial := 0

func _ready() -> void:
	Game.state = Game.State.PLAY
	Save.checkpoint("pristani")
	var args := OS.get_cmdline_user_args()
	bot = "--landingbot" in args or "--landingtest" in args
	_build_world()
	_build_saucer()
	_build_hud()
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.position = Vector3(0.0, 6.0, 25.0)
	cam.rotation_degrees.x = -1.5
	add_child(cam)
	cam.current = true
	_start_intro()
	for a in args:
		if a.begins_with("--landingshot="):
			_shot.call_deferred(a.trim_prefix("--landingshot="))
	if "--landingtest" in args:
		_test.call_deferred()

# ------------------------------------------------------------------------------------------------ world

func _mat(color: Color, emission := Color.BLACK, energy := 0.0, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emission := Color.BLACK, energy := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, emission, energy)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_world() -> void:
	# C1: the evening light of the estate preset (warm low sun, long shadows) instead of the farm's night blue: the flight ends at sunset,
	# the triumphant landing was murky and hard to read; the fog no longer greys out the sunset sky.
	var preset := Part2EnvController.preset("estate")
	var env := Environment.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = Part2EnvController.SKY_SHADER
	for key in Part2EnvController.SKY_KEYS:
		sky_material.set_shader_parameter(key, preset[key])
	var sky := Sky.new()
	sky.sky_material = sky_material
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.adjustment_enabled = true
	env.glow_enabled = true
	for key in Part2EnvController.ENV_KEYS:
		env.set(key, preset[key])
	env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = preset.sun_rotation
	sun.light_energy = preset.sun_energy
	sun.light_color = preset.sun_color
	sun.shadow_enabled = true
	sun.shadow_opacity = preset.shadow_opacity
	sun.shadow_blur = preset.shadow_blur
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = preset.fill_rotation
	fill.light_color = preset.fill_color
	fill.light_energy = preset.fill_energy
	add_child(fill)
	# the field, the road and the farm yard
	_box(self, Vector3(0, -0.5, -20.0), Vector3(240.0, 1.0, 90.0), Color("6d9a4f"))
	_box(self, Vector3(0, 0.01, 4.0), Vector3(240.0, 0.04, 6.0), Color("a89570"))      # the yard road in front
	# the pen: straw floor, a fence on three sides (the near side is open so the camera sees in)
	_box(self, Vector3((PEN.x + PEN.y) * 0.5, 0.04, -1.0), Vector3(PEN.y - PEN.x, 0.08, 9.0), Color("c9b062"))
	for px in range(int(PEN.x), int(PEN.y) + 1, 1):
		_box(self, Vector3(px, 0.65, -5.4), Vector3(0.14, 1.3, 0.14), Color("7a5a3a"))
	_box(self, Vector3((PEN.x + PEN.y) * 0.5, 0.95, -5.4), Vector3(PEN.y - PEN.x, 0.1, 0.1), Color("8a6a46"))
	_box(self, Vector3((PEN.x + PEN.y) * 0.5, 0.5, -5.4), Vector3(PEN.y - PEN.x, 0.1, 0.1), Color("8a6a46"))
	for side_x in [PEN.x, PEN.y]:
		for pz in range(-5, 4, 1):
			_box(self, Vector3(side_x, 0.65, pz), Vector3(0.14, 1.3, 0.14), Color("7a5a3a"))
		_box(self, Vector3(side_x, 0.95, -1.0), Vector3(0.1, 0.1, 9.0), Color("8a6a46"))
	var sign_root := Node3D.new()
	sign_root.position = Vector3(PEN.x - 0.6, 0.0, 3.4)
	add_child(sign_root)
	_box(sign_root, Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), Color("5a4a36"))
	_box(sign_root, Vector3(0, 2.1, 0), Vector3(5.0, 1.15, 0.12), Color("e8dfc0"))
	var sl := Label3D.new()
	sl.text = "OHRADA\nSTAV DOBYTKA ODPOVÍDÁ EVIDENCI"
	sl.font_size = 40
	sl.pixel_size = 0.0062
	sl.modulate = Color("2a2a2a")
	sl.position = Vector3(0, 2.1, 0.08)
	sign_root.add_child(sl)
	# the barn and a cow shed behind the lane
	_box(self, Vector3(-17.0, 3.5, -9.0), Vector3(14.0, 7.0, 8.0), Color("a8483a"))
	_box(self, Vector3(-17.0, 7.4, -9.0), Vector3(15.0, 0.9, 9.0), Color("5a5f68"))
	_box(self, Vector3(-17.0, 2.0, -4.95), Vector3(4.0, 4.0, 0.12), Color("4a2a22"))
	var bl := Label3D.new()
	bl.text = "JZD RUDÝ ŘÍJEN"
	bl.font_size = 64
	bl.pixel_size = 0.006
	bl.modulate = Color("f0e6c8")
	bl.position = Vector3(-17.0, 5.6, -4.9)
	add_child(bl)
	_box(self, Vector3(-5.0, 2.2, -11.0), Vector3(8.0, 4.4, 5.0), Color("b9a07a"))
	_box(self, Vector3(-5.0, 4.6, -11.0), Vector3(8.6, 0.5, 5.6), Color("6a4a3a"))
	# dung heaps (a cow dropped there is Boženka's problem)
	for hx in HEAPS:
		var heap := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 1.5
		hs.height = 2.0
		heap.mesh = hs
		heap.material_override = _mat(Color("4a3626"))
		heap.position = Vector3(hx, 0.0, 1.0)
		heap.scale = Vector3(1.2, 0.55, 0.9)
		add_child(heap)
	# trees and fence on the far side
	for i in 12:
		var t := Art.model("oak" if i % 2 == 0 else "pine", false)
		if t:
			t.position = Vector3(-60.0 + i * 11.0 + sin(i * 4.1) * 3.0, 0.0, -24.0 - (i % 3) * 7.0)
			t.scale = Vector3.ONE * 2.6
			add_child(t)
	# Aunt Boženka watches from the yard
	var bz := Art.model("villager_scarf", false)
	if bz:
		bz.position = Vector3(PEN.x - 3.0, 0.0, 2.2)
		bz.scale = Vector3.ONE * 1.3
		add_child(bz)
	_dress_farm()

func _model(model: String, pos: Vector3, scale_f: float, yaw := 0.0) -> Node3D:
	var m := Art.model(model, false)
	if m:
		m.position = pos
		m.scale = Vector3.ONE * scale_f
		m.rotation_degrees.y = yaw
		add_child(m)
	return m

func _cyl(pos: Vector3, r: float, h: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = _mat(color)
	mi.position = pos
	add_child(mi)
	return mi

# Detail pass (2026-11-05): the farm waits for its cows. Neighbours in the yard, a bed-sheet banner, hens, churns on the ramp, bales,
# the silo and the old tractor, a trough in the pen and the telegraph line along the back.
func _dress_farm() -> void:
	for v in [["villager_old", Vector3(3.5, 0.0, 4.2), -70.0], ["villager_f2", Vector3(-1.8, 0.0, 5.2), -110.0], ["villager_cap", Vector3(23.6, 0.0, 3.4), -130.0],
			["villager_m3", Vector3(-11.5, 0.0, 4.6), -60.0], ["villager_f3", Vector3(25.2, 0.0, 1.6), -150.0]]:
		var name_v := String(v[0])
		var m: Node3D = null
		if name_v != "villager_old" and Art.has_tripo_carrier(name_v + "_tuck"):
			m = _model(name_v + "_tuck", v[1], 1.3, float(v[2]))      # arms bent in front: holding their breath, not a shotgun
		if m == null:
			m = _model(name_v, v[1], 1.3, float(v[2]))
		if m:
			for gun in m.find_children("GunPivot", "Node3D", true, false):
				(gun as Node3D).visible = false
	# the banner, painted on a bed sheet between two poles
	for bx in [-4.5, 3.5]:
		_box(self, Vector3(bx, 2.0, -6.4), Vector3(0.14, 4.0, 0.14), Color("5a4a36"))
	_box(self, Vector3(-0.5, 3.2, -6.4), Vector3(7.6, 1.4, 0.05), Color("f2efe6"))
	var bl := Label3D.new()
	bl.text = "VÍTEJTE DOMA, KRAVIČKY!"
	bl.font_size = 64
	bl.pixel_size = 0.0075
	bl.modulate = Color("b0322a")
	bl.position = Vector3(-0.5, 3.2, -6.35)
	add_child(bl)
	# hens by the barn, churns on the ramp of the cow shed, bales and a stack behind the pen
	for i in 6:
		_model("rooster" if i == 0 else "hen", Vector3(-14.0 + i * 1.1 + sin(i * 2.3) * 0.4, 0.0, -2.6 + cos(i * 1.7) * 0.8), 1.0, i * 67.0)
	_box(self, Vector3(-1.6, 0.4, -8.2), Vector3(3.6, 0.8, 1.6), Color("8c8f86"))
	for i in 6:
		if _model("milk_churn", Vector3(-3.0 + i * 0.55, 0.8, -8.2 + (i % 2) * 0.4), 1.0, i * 61.0) == null:
			_cyl(Vector3(-3.0 + i * 0.55, 1.07, -8.2 + (i % 2) * 0.4), 0.17, 0.54, Color("a9aeab"))
	for i in 4:
		var b := _cyl(Vector3(24.5 + (i % 2) * 1.3, 0.62, -7.5 - (i / 2) * 1.4), 0.62, 1.0, Color("c9a95a"))
		b.rotation_degrees.x = 90
	var stack := _cyl(Vector3(29.0, 1.8, -12.0), 2.0, 3.6, Color("b59a52"))
	(stack.mesh as CylinderMesh).top_radius = 0.6
	# the silo and the farm's old tractor
	_cyl(Vector3(-29.0, 7.0, -16.0), 2.6, 14.0, Color("b8b4a8"))
	var dome := MeshInstance3D.new()
	var ds := SphereMesh.new()
	ds.radius = 2.7
	ds.height = 2.6
	dome.mesh = ds
	dome.material_override = _mat(Color("8a8f96"))
	dome.position = Vector3(-29.0, 14.0, -16.0)
	add_child(dome)
	_model("tractor", Vector3(-31.0, 0.0, -4.0), 1.0, 20.0)
	# a water trough in the pen and the telegraph line at the back
	_box(self, Vector3(PEN.y - 2.0, 0.35, -4.4), Vector3(2.4, 0.5, 0.7), Color("6a6f72"))
	_box(self, Vector3(PEN.y - 2.0, 0.58, -4.4), Vector3(2.2, 0.04, 0.5), Color("4f6670"), Color("6f8a96"), 0.2)
	for i in 7:
		var px := -45.0 + i * 16.0
		_box(self, Vector3(px, 3.6, -19.0), Vector3(0.22, 7.2, 0.22), Color("5b4a36"))
		_box(self, Vector3(px, 6.9, -19.0), Vector3(0.12, 0.12, 1.6), Color("5b4a36"))
		if i < 6:
			for wz in [-19.6, -18.4]:
				_box(self, Vector3(px + 8.0, 6.85, wz), Vector3(16.0, 0.03, 0.03), Color("2c2c2c"))

func _build_saucer() -> void:
	saucer = Node3D.new()
	saucer.position = Vector3(-12.0, SAUCER_Y, 0.0)
	add_child(saucer)
	var hull := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.2
	cm.bottom_radius = 2.8
	cm.height = 1.3
	hull.mesh = cm
	var hm := _mat(Color("aeb6c2"), Color.BLACK, 0.0, 0.35)
	hm.metallic = 0.6
	hull.material_override = hm
	saucer.add_child(hull)
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 5.5
	rm.bottom_radius = 5.5
	rm.height = 0.22
	rim.mesh = rm
	rim.material_override = hm
	rim.position.y = 0.62
	saucer.add_child(rim)
	var dome := MeshInstance3D.new()
	var ds := SphereMesh.new()
	ds.radius = 2.4
	ds.height = 4.8
	dome.mesh = ds
	dome.scale = Vector3(1.0, 0.55, 1.0)
	var dm := _mat(Color(0.5, 0.95, 1.0, 0.55), Color("49fff0"), 0.5, 0.1)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dome.material_override = dm
	dome.position.y = 0.7
	saucer.add_child(dome)
	for i in 14:
		var a := TAU * i / 14.0
		var lamp := MeshInstance3D.new()
		var ls := SphereMesh.new()
		ls.radius = 0.2
		ls.height = 0.4
		lamp.mesh = ls
		lamp.material_override = _mat(Color("ffb347") if i % 2 else Color("49fff0"), Color("ffb347") if i % 2 else Color("49fff0"), 2.5)
		lamp.position = Vector3(cos(a) * 5.0, 0.62, sin(a) * 5.0)
		saucer.add_child(lamp)
	var em := MeshInstance3D.new()
	var ec := CylinderMesh.new()
	ec.top_radius = 1.5
	ec.bottom_radius = 1.5
	ec.height = 0.15
	em.mesh = ec
	em.material_override = _mat(Color("49fff0"), Color("49fff0"), 2.0)
	em.position.y = -0.7
	saucer.add_child(em)
	var spotlight := SpotLight3D.new()
	spotlight.position.y = -0.8
	spotlight.rotation_degrees.x = -90.0
	spotlight.light_color = Color("b9fff4")
	spotlight.light_energy = 2.0
	spotlight.spot_range = SAUCER_Y + 3.0
	spotlight.spot_angle = 28.0
	saucer.add_child(spotlight)
	beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.2
	bm.bottom_radius = 2.8
	bm.height = 1.0
	bm.radial_segments = 24
	beam.mesh = bm
	beam_mat = StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.albedo_color = Color(0.4, 1.0, 0.95, 0.22)
	beam.material_override = beam_mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	add_child(beam)
	# (C1: no "ZEMĚDĚLSKÝ STROJ, 1 KS" tag over the saucer any more: it gave away the punch line of the first end page, where the chairman writes it down)

# ------------------------------------------------------------------------------------------------ HUD

func _label(size: int, anchor_top: bool) -> Label:
	var l := HudStyle.strip(Label.new(), size, Color(0.97, 0.95, 0.88))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_CENTER_TOP if anchor_top else Control.PRESET_CENTER_BOTTOM)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN if not anchor_top else Control.GROW_DIRECTION_END
	l.visible = false
	return l

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_hud_count = _label(34, true)
	_hud_count.offset_top = 22.0
	_hud_count.offset_bottom = 22.0
	layer.add_child(_hud_count)
	_hud_hint = _label(24, true)
	_hud_hint.offset_top = 84.0
	_hud_hint.offset_bottom = 84.0
	layer.add_child(_hud_hint)
	_hud_line = _label(30, false)
	_hud_line.offset_top = -60.0
	_hud_line.offset_bottom = -60.0
	layer.add_child(_hud_line)
	_card = ColorRect.new()
	_card.color = Color(0, 0, 0, 1)
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_card)
	_card_label = Label.new()
	_card_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_label.add_theme_font_size_override("font_size", 38)
	_card_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	_card_label.offset_left = 160.0
	_card_label.offset_right = -160.0
	_card.add_child(_card_label)
	_update_counter()

func _update_counter() -> void:
	_hud_count.text = "Krávy v ohradě: %d / %d" % [mini(in_pen, NEED), NEED]
	HudStyle.fit(_hud_count, 1200.0)

func _say(text: String, seconds := 3.6) -> void:
	_hud_line.text = text
	HudStyle.fit(_hud_line, 1200.0)
	_hud_line.modulate.a = 1.0
	_line_t = seconds

func _start_intro() -> void:
	_card.color.a = 1.0
	_card_label.text = "ZPÁTKY V JZD\n\nTalíř se vznáší nad dvorem. Krávy jsou v podpalubí."
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(_card, "color:a", 0.0, 1.2)
	tw.parallel().tween_property(_card_label, "modulate:a", 0.0, 1.2)
	tw.tween_callback(func():
		_hud_hint.text = "A / D: talíř (reaguje s půlvteřinovým zpožděním)   ·   cíl: ohrada vpravo\nMezerník / levé tlačítko / E (držet): paprsek spustí krávu, pustit = upustí ji"
		HudStyle.fit(_hud_hint, 1500.0)
		_say("Boženka: Pozor, ať mi je nezašlápneš! Ohrada je tady vpravo.", 5.0))

# ------------------------------------------------------------------------------------------------ play

func _physics_process(delta: float) -> void:
	_clock += delta
	if _line_t > 0.0:
		_line_t -= delta
		if _line_t < 0.6:
			_hud_line.modulate.a = maxf(_line_t / 0.6, 0.0)
	var raw := bot_move if bot else Input.get_axis("move_left", "move_right")
	_queue.append(Vector2(_clock, raw))
	while not _queue.is_empty() and _queue[0].x <= _clock - RESPONSE:
		_last_throttle = _queue.pop_front().y
	if not finished:
		speed += _last_throttle * ACCEL * delta
		speed -= speed * DRAG * delta
		speed = clampf(speed, -MAX_SPEED, MAX_SPEED)
		saucer.position.x = clampf(saucer.position.x + speed * delta, X_MIN, X_MAX)
		if saucer.position.x <= X_MIN or saucer.position.x >= X_MAX:
			speed = 0.0
	saucer.position.y = SAUCER_Y + sin(_clock * 1.3) * 0.15
	saucer.rotation.z = -speed * 0.025
	var hold := bot_hold if bot else (Input.is_action_pressed("jump") or Input.is_action_pressed("shoot") or Input.is_action_pressed("interact"))
	if not finished:
		_cow_step(hold, delta)
	cam.position.x = lerpf(cam.position.x, clampf(saucer.position.x * 0.8 + 4.0, -12.0, 18.0), minf(delta * 2.0, 1.0))
	beam.visible = cow_mode == "beam" and not finished

func _cow_step(hold: bool, delta: float) -> void:
	match cow_mode:
		"":
			if hold:
				_spawn_cow()
		"beam":
			if hold:
				cow_y = maxf(cow_y - LOWER_SPEED * delta, 0.0)
				cow.position = Vector3(saucer.position.x, cow_y, 0.0)
				cow.rotation.z = sin(_clock * 3.0) * 0.12
				_place_beam()
			else:
				cow_mode = "fall"
				cow_vy = 0.0
		"fall":
			cow_vy -= 22.0 * delta
			cow_y += cow_vy * delta
			cow.position.y = maxf(cow_y, 0.0)
			cow.rotation.z = lerpf(cow.rotation.z, 0.0, delta * 6.0)
			if cow_y <= 0.0:
				_land()

func _spawn_cow() -> void:
	cow = Node3D.new()
	cow.name = "Cow%d" % _cow_serial
	_cow_serial += 1
	var m := Art.model("cow" if _cow_serial % 2 else "cow2", false)
	if m:
		m.rotation_degrees.y = 90.0 if _cow_serial % 2 else -90.0
		m.scale = Vector3.ONE * 2.0
		cow.add_child(m)
	add_child(cow)
	cow_y = saucer.position.y - 1.8
	cow.position = Vector3(saucer.position.x, cow_y, 0.0)
	cow_mode = "beam"
	Sfx.play("zap", -8.0, 0.5)

func _place_beam() -> void:
	var top := saucer.position.y - 0.8
	var h := maxf(top - 0.0, 0.5)
	beam.position = Vector3(saucer.position.x, top - h * 0.5, 0.0)
	beam.scale = Vector3(1.0, h, 1.0)

func _land() -> void:
	cow_mode = ""
	var c := cow
	cow = null
	c.position.y = 0.0
	var x := c.position.x
	Fx_bump(c.position)
	_squash(c)      # C1 (animations want detail): a landing with a squash and a little hop, not a dead stop
	if x > PEN.x + 0.9 and x < PEN.y - 0.9:
		in_pen += 1
		_penned.append(c)
		# spread over the pen in a loose grid (they used to stack on the spot where the beam set them down)
		var slot := (in_pen - 1) % 6
		var tx := lerpf(PEN.x + 1.6, PEN.y - 1.6, float(slot % 3) / 2.0) + randf_range(-0.3, 0.3)
		var tz := (-2.4 if slot < 3 else 0.9) + randf_range(-0.3, 0.3)
		c.position.x = clampf(x, PEN.x + 1.2, PEN.y - 1.2)
		var walk := c.create_tween()      # it ambles over to its place
		walk.tween_interval(0.45)
		walk.tween_property(c, "position", Vector3(tx, 0.0, tz), 1.4).set_trans(Tween.TRANS_SINE)
		_update_counter()
		_graze.call_deferred(c)
		_say(["Boženka: Tak! Tamta je Jarmila, poznám ji po očích.", "Boženka: Hezky, ještě trochu doleva… ne, to je dobrý!", "Boženka: Ta se hned rozhlídne po sousedkách.", "Boženka: Jedna doma. A nikdo se nezlobí."][mini(in_pen - 1, 3)] if in_pen <= 4 else "Boženka: A je tu! Poslední z první várky.", 3.4)
		Sfx.play("hit", -10.0, 0.7)
		if in_pen >= NEED:
			_finale()
	else:
		missed += 1
		var in_dung := false
		for hx in HEAPS:
			if absf(x - float(hx)) < 1.9:
				in_dung = true
		if in_dung:
			in_heap += 1
			_say(["Boženka: Do hnoje! Ta Jarmila bude celý týden vonět.", "Boženka: Kájo! To je čerstvý! To se nepere!", "Boženka: Na hnůj ji nedávej, ta má ráda čistotu."][in_heap % 3], 3.6)
		else:
			_say(["Boženka: Vedle! Ohrada je vpravo.", "Boženka: To není ohrada, to je moje rajčata. Teda byla.", "Boženka: Nemíříš trochu doprava?"][missed % 3], 3.4)
		# the cow shakes itself and trots off out of the picture (it used to sink into the ground)
		var away := -1.0 if x < (PEN.x + PEN.y) * 0.5 else 1.0
		var model := c.get_child(0) as Node3D if c.get_child_count() > 0 else null
		if model:
			model.rotation_degrees.y = -90.0 if away < 0.0 else 90.0
		var tw := c.create_tween()
		tw.tween_interval(1.0)
		tw.tween_method(func(t: float):
			c.position.x = x + away * t * 14.0
			c.position.y = absf(sin(t * 40.0)) * 0.15, 0.0, 1.0, 3.0)
		tw.tween_callback(c.queue_free)

# The cow lands: squashed flat for a moment, then a little hop back up.
func _squash(c: Node3D) -> void:
	var m := c.get_child(0) as Node3D if c.get_child_count() > 0 else null
	if m == null:
		return
	var base := m.scale
	var tw := c.create_tween()
	tw.tween_property(m, "scale", base * Vector3(1.15, 0.75, 1.15), 0.08)
	tw.tween_property(m, "scale", base, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "position:y", 0.35, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

# A penned cow grazes: now and then it lowers its head to the straw, looks up, turns a little.
func _graze(c: Node3D) -> void:
	await get_tree().create_timer(0.6).timeout
	var m := c.get_child(0) as Node3D if is_instance_valid(c) and c.get_child_count() > 0 else null
	if m == null:
		return
	var yaw := m.rotation_degrees.y
	var tw := c.create_tween().set_loops()
	var pause := randf_range(1.2, 2.4)
	tw.tween_property(m, "rotation_degrees:x", 0.0, 0.01)
	tw.tween_property(m, "rotation_degrees:z", -9.0, 0.6).set_trans(Tween.TRANS_SINE)      # the head goes down to the straw
	tw.tween_interval(pause)
	tw.tween_property(m, "rotation_degrees:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "rotation_degrees:y", yaw + randf_range(-25.0, 25.0), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(pause * 0.7)
	tw.tween_property(m, "rotation_degrees:y", yaw, 0.9).set_trans(Tween.TRANS_SINE)

# A small thud of dust where a cow lands.
func Fx_bump(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.emitting = true
	p.one_shot = true
	p.amount = 14
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.1
	p.scale_amount_max = 0.3
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	p.mesh = sm
	sm.material = _mat(Color(0.7, 0.62, 0.45, 0.8))
	p.position = at + Vector3(0, 0.2, 0.5)
	add_child(p)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

# ------------------------------------------------------------------------------------------------ the ending

func _finale() -> void:
	finished = true
	cow_mode = ""
	beam.visible = false
	_say("Boženka: Šlape ti to! A zbytek? Pusť je všechny najednou!", 4.0)
	await get_tree().create_timer(2.4).timeout
	var tw := create_tween()
	tw.tween_property(saucer, "position:x", (PEN.x + PEN.y) * 0.5, 2.0).set_trans(Tween.TRANS_SINE)
	await tw.finished
	beam.visible = true
	beam.position = Vector3(saucer.position.x, SAUCER_Y * 0.5 - 0.4, 0.0)
	beam.scale = Vector3(1.4, SAUCER_Y - 0.8, 1.0)
	for i in 26:
		var c := Node3D.new()
		var m := Art.model("cow" if i % 2 else "cow2", false)
		if m:
			m.rotation_degrees.y = 90.0 if i % 2 else -90.0
			m.scale = Vector3.ONE * 2.0
			c.add_child(m)
		add_child(c)
		var ex := randf_range(PEN.x + 1.2, PEN.y - 1.2)
		var ez := randf_range(-2.6, 1.8)
		c.position = Vector3(saucer.position.x + randf_range(-1.0, 1.0), SAUCER_Y - 1.5, ez)
		var drop := create_tween()
		drop.tween_property(c, "position", Vector3(ex, 0.0, ez), 1.5 + randf() * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_penned.append(c)
		await get_tree().create_timer(0.16).timeout
	await get_tree().create_timer(1.6).timeout
	beam.visible = false
	_say("Boženka: Osmdesát jedna, osmdesát dvě… Jedna ve skafandru! Ta si rozmyslí, co po nás chce.", 5.0)
	await get_tree().create_timer(5.0).timeout
	_say("Kája: Teď už stačí všechno vysvětlit předsedovi. Hodně štěstí nám.", 4.0)
	await get_tree().create_timer(4.0).timeout
	_end_card()

# The ending (Rich picked variant 1 of docs/DESIGN_part3_talir.md §6): the chairman writes the saucer into the records, the sign by the pen finally
# tells the truth, the newspapers report a good harvest, and something big flashes over the forest. Pages fade one after another, then KONEC.
const END_PAGES := [
	"ZÁPIS DO EVIDENCE\n\nRáno přijel předseda z ÚV, obešel talíř a zapsal:\n\n„Zemědělský stroj, 1 ks. Pořízen z vlastních zdrojů. Zásluhy si zapíšu osobně.“",
	"Cedule u ohrady konečně platí:\n\nSTAV DOBYTKA ODPOVÍDÁ EVIDENCI.\n\nBoženka dojí. Jarmila ve skafandru žvýká.",
	"ZEMĚDĚLSKÉ NOVINY\n\nÚSPĚŠNÁ SKLIZEŇ V JZD RUDÝ ŘÍJEN\nPlán splněn na 140 %. Dojnice Jarmila vzornou pracovnicí.\n\nO vetřelcích ani slovo.",
]

func _end_card() -> void:
	set_meta("ending", true)
	_card_label.modulate.a = 0.0
	var fade_in := create_tween()
	fade_in.tween_property(_card, "color:a", 1.0, 1.4)
	await fade_in.finished
	for page in END_PAGES:
		_card_label.text = page
		var tw := create_tween()
		tw.tween_property(_card_label, "modulate:a", 1.0, 0.8)
		tw.tween_interval(clampf(page.length() / 26.0, 4.8, 7.0))      # long pages stay up long enough to read
		tw.tween_property(_card_label, "modulate:a", 0.0, 0.8)
		await tw.finished
	_flash_over_forest()
	_card_label.text = "Nad lesem na okamžik zazářilo cosi velkého.\n\nKája se nedíval. Zatím."
	var tw2 := create_tween()
	tw2.tween_property(_card_label, "modulate:a", 1.0, 1.0)
	tw2.tween_interval(4.5)
	tw2.tween_property(_card_label, "modulate:a", 0.0, 0.8)
	await tw2.finished
	_card_label.text = "KONEC\n\nEnter / A – zpět do hlavního menu"
	var tw3 := create_tween()
	tw3.tween_property(_card_label, "modulate:a", 1.0, 1.0)
	await tw3.finished
	set_meta("ended", true)

# A white flash that fades, like the mother ship passing the sky behind the card.
func _flash_over_forest() -> void:
	var flash := ColorRect.new()
	flash.color = Color(0.85, 0.95, 1.0, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(flash)
	_card.move_child(flash, 0)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.9, 0.12)
	tw.tween_property(flash, "color:a", 0.0, 1.6)
	tw.tween_callback(flash.queue_free)

func _unhandled_input(e: InputEvent) -> void:
	if has_meta("ended") and ((e is InputEventKey and e.pressed and (e.physical_keycode == KEY_ENTER or e.physical_keycode == KEY_KP_ENTER)) or GameInput.is_joy_confirm(e)):
		Save.to_menu()

# ------------------------------------------------------------------------------------------------ dev

func _shot(path: String) -> void:
	await get_tree().create_timer(3.8).timeout
	saucer.position.x = 6.0
	cow_y = SAUCER_Y - 4.0
	bot_hold = true
	bot = true
	await get_tree().create_timer(1.5).timeout
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()

# Autopilot for `--landingtest`: parks over the pen with the same lag the player has, lowers and releases the cow low, five times; checks the ending.
func _test() -> void:
	Engine.time_scale = 4.0
	var fails: Array[String] = []
	await get_tree().create_timer(4.5).timeout
	var t := 0.0
	bot_move = 1.0
	while saucer.position.x < PEN.x + 4.0 and t < 60.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	bot_move = -1.0
	var brake := 0.0
	while speed > 0.2 and brake < 20.0:      # the late response: counter-steer until the drift dies
		await get_tree().physics_frame
		brake += get_physics_process_delta_time()
	bot_move = 0.0
	while absf(speed) > 0.05 and t < 90.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	var x_ok := saucer.position.x > PEN.x + 1.0 and saucer.position.x < PEN.y - 1.0
	print("  saucer parked at x %.1f (pen %.0f..%.0f)" % [saucer.position.x, PEN.x, PEN.y])
	if not x_ok:
		fails.append("the saucer did not stop over the pen (x %.1f)" % saucer.position.x)
		saucer.position.x = (PEN.x + PEN.y) * 0.5
	speed = 0.0
	for i in NEED:
		bot_hold = true
		var guard := 0.0
		while cow_y > 0.8 and guard < 10.0 or cow_mode == "":
			await get_tree().physics_frame
			guard += get_physics_process_delta_time()
		bot_hold = false
		guard = 0.0
		while cow_mode != "" and guard < 5.0:
			await get_tree().physics_frame
			guard += get_physics_process_delta_time()
		await get_tree().physics_frame
	if in_pen != NEED:
		fails.append("cows in the pen %d of %d" % [in_pen, NEED])
	print("  in pen %d, missed %d" % [in_pen, missed])
	var wait := 0.0
	while not has_meta("ended") and wait < 120.0:
		await get_tree().physics_frame
		wait += get_physics_process_delta_time()
	if not has_meta("ended"):
		fails.append("the ending card never showed")
	print("LANDINGTEST ", "PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
