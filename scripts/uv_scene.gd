class_name UvScene
extends Node
"""The Central Committee cutaway: a compact in-engine briefing with a projected slide show."""

# [speaker, text, optional tag]: tags trigger the staging (phone, boom, slides, stamp)
const LINES := [
	["ROZHLAS", "Plán je splněn na sto deset procent. Opakuji: na sto deset procent."],
	["KÁJA", "Soudruzi, venku jsou vetřelci!"],
	["PŘEDSEDA", "Kájo, nemáme čas. Zítra je plenární schůze."],
	["TAJEMNÍK", "Vetřelci jsou vedeni jako zvýšená návštěvnost."],
	["ZAPISOVATELKA", "Do zápisu: kulturní výměna se zahraničím probíhá plánovaně.", "boom"],
	["PŘEDSEDA", "Ano. Ano. Plán se plní. Ano.", "phone"],
	["PŘEDSEDA", "Soudruhu, krávy zmizely. Všechny. A my nevíme kam.", "slide0"],
	["TAJEMNÍK", "Podle pětiletého plánu jsou krávy strategická surovina.", "slide1"],
	["ZAPISOVATELKA", "A bez nich nesplníme plán na sto deset procent.", "slide2"],
	["KÁJA", "A to mám jako… já?"],
	["PŘEDSEDA", "Máte flintu a oči. My máme jen razítka.", "slide3"],
	["TAJEMNÍK", "Najdete JZD a zjistíte, co se s kravami stalo."],
	["PŘEDSEDA", "Průkaz speciálního vyšetřovatele krav. Platí s razítkem.", "stamp"],
	["PŘEDSEDA", "Jděte. Za mléko!"],
]
# what the recording secretary makes of the hero's words
const MINUTES := {
	"Soudruzi, venku jsou vetřelci!": "ZÁPIS: soudruh Kája vyjádřil nadšení z návštěvy.",
	"A to mám jako… já?": "ZÁPIS: soudruh Kája se dobrovolně hlásí.",
	"A dědovu flintu?": "ZÁPIS: soudruh Kája daruje flintu evidenci.",
	"Takže šest?": "ZÁPIS: soudruh Kája souhlasí s osmi.",
}
const SLIDES := [
	["PLÁN VÝROBY MLÉKA", "dočasná stagnace"],
	["MAPA OKRESU", "JZD RUDÝ ŘÍJEN – LHOTA"],
	["STAV HOSPODÁŘSTVÍ", "KRÁVY: 0 KS     HLÁŠENÍ KRAV: 100 %"],
	["STRATEGICKÁ SUROVINA", "Bez krav není mléko. Bez mléka není máslo. Bez másla není socialismus."],
]

var player: Player
var cam: Camera3D
var hud: Hud
var _skip := false
var _had_gun := true
var _gun_on_table: Node3D
var _old_position := Vector3.ZERO
var _old_arena := false
var _room: Node3D
var _screen: Label3D
var _cam: Camera3D
var _old_cam: Camera3D
var _room_light: OmniLight3D
var _chandelier: Node3D
var _window_fx: Array[Dictionary] = []
var _window_gain := 1.0
var _window_flash := 0.0
var _swing := 0.0
var _clock := 0.0
var _dust: CPUParticles3D
var _speaker := ""
var _beats := 0
var _hero_x := -3.4
var _walk_in := false
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 40.0
var _off := {}                      # kind -> {root, model, head, al, ar, x, name, speak, look, phase}
var _slide := -1
var _slide_t := 0.0
var _slide_wide := 0.0
var _slide_img: Image
var _slide_tex: ImageTexture
var _slide_sprite: Sprite3D
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _phone: Node3D
var _handset: Node3D
var _arm_handset: Node3D
var _phone_t := -1.0                # >=0: ringing then answered (seconds since the first ring)
var _stamp_t := -1.0
var _stamp_tool: Node3D
var _card: Node3D
var _card_mark: MeshInstance3D
var _press_t := -1.0
var _minutes: Label3D
var _minutes_t := 0.0
var _clock_min: Node3D
var _clock_sec: Node3D
var _radio: Node3D
var _tap_in := 0.0
var _caption: Label3D
const ROOM_ORIGIN := Vector3(0.0, -200.0, 0.0)      # the briefing room hangs far below the village: no facade can cover it

func play(p: Player, camera: Camera3D, overlay: Hud) -> void:
	player = p
	cam = camera
	hud = overlay
	_skip = false
	_old_position = player.global_position
	_old_arena = player.arena
	player.locked = true
	player.velocity = Vector3.ZERO
	player.set_arena(false)
	_build_room()
	_old_cam = cam
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam_pos = _room.position + Vector3(0, 2.8, 18.0)
	_cam_look = _room.position + Vector3(0, 2.6, -0.6)
	_cam_fov = 40.0
	_apply_camera()
	_cam.current = true
	_hero_x = -6.6
	player.global_position = _room.position + Vector3(_hero_x, 0.15, 3.2)
	player.aim_dir = Vector2.RIGHT
	Sfx.play("door")
	_had_gun = player.has_gun
	player.set_gun(false)          # the committee takes the flintlock at the door and lays it on the table, registered
	_gun_on_table = _model("flintlock", Vector3(-3.0, 1.1, 0.1), 0.2, 0.0, 1.2)
	_box(_room, Vector3(0.42, 0.01, 0.28), Vector3(-3.0, 1.075, 0.1), Color("e7e0c8"))
	_box(_room, Vector3(0.3, 0.012, 0.08), Vector3(-3.0, 1.09, 0.3), Color("a42626"))      # the ZAREGISTROVÁNO stamp
	_gun_on_table.visible = false
	_walk_in = true
	await get_tree().create_timer(2.6).timeout        # the hero walks in from the door while the officials look up
	_walk_in = false
	if not _skip:
		_gun_on_table.visible = true
		Sfx.play("pickup", -4.0, 0.7)
		_speaker = "TAJEMNÍK"
		Game.say("TAJEMNÍK: Zbraň prosím na stůl, soudruhu. Zaregistrujeme ji.", 3.0)
		await _pause(3.0)
	for i in LINES.size():
		if _skip:
			break
		await _say(LINES[i], 3.45)
	# the hand-over: the flintlock stays registered on the table, the Committee issues its own carbine "Evidence 58" (8 rounds, statistically)
	if not _skip:
		var carbine := _model("carbine_e58", Vector3(3.0, 1.095, 0.1), -0.25)
		for line in [["KÁJA", "A dědovu flintu?"], ["TAJEMNÍK", "Ta už je v evidenci. Nemůžeme s ní teď hýbat."], ["PŘEDSEDA", "Dostanete služební. Osm ran."],
				["ZAPISOVATELKA", "Dvě jsou vyhrazené pro kontrolní orgán."], ["KÁJA", "Takže šest?"], ["PŘEDSEDA", "Osm. Statisticky."]]:
			if _skip:
				break
			await _say(line, 2.9)
		if carbine:
			carbine.queue_free()
	player.set_gun(true)
	player.equip_weapon("e58")
	if not _skip:
		await _say(["ZAPISOVATELKA", "A za máslo."], 2.0)
	_speaker = ""
	if is_instance_valid(hud):
		await hud.card_in("1. část – KONEC", "2. část: Tajemství zmizelých krav", "", 0.5, 1.6)
	_cam.current = false
	_old_cam.current = true
	player.set_gun(true)
	player.equip_weapon("e58")      # also when the briefing is skipped
	player.set_arena(_old_arena)
	player.locked = false
	var main := get_parent()
	if main and main.has_method("begin_part2"):      # under the black card: build the road, put the hero at its start
		main.begin_part2()
	else:
		player.global_position = Vector3(Square.DOOR.x + 5.0, 0.05, Square.DOOR.z - 8.0)
		cam.snap()
	_room.queue_free()
	if is_instance_valid(hud):
		await hud.card_out(0.6)
		hud.set_objective("Najdi JZD Rudý Říjen a zjisti, co se stalo s krávami")
		Game.say("Kája: Osm ran, statisticky. Tak tedy za mléko, směr JZD Rudý Říjen!", 4.0)
	queue_free()

# one line of dialogue: the camera finds the speaker, the others look at them, the tag stages the gag
func _say(line: Array, seconds: float) -> void:
	_speaker = line[0]
	var tag: String = line[2] if line.size() > 2 else ""
	if tag == "boom":
		get_tree().create_timer(1.8).timeout.connect(_boom)
	elif tag.begins_with("slide"):
		if tag == "slide0":
			_set_projection(true)
		_set_slide(int(tag.substr(5)))
	elif tag == "phone":
		_ring_phone()
	elif tag == "stamp":
		_stamp_card()
	if line[0] == "KÁJA" and MINUTES.has(line[1]):
		_set_minutes(MINUTES[line[1]])
	_beats = 0
	Game.say("%s: %s" % [line[0], line[1]], seconds + 0.05)
	await _pause(seconds)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_skip = true

func _pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _skip:
		await get_tree().process_frame

func _set_slide(index: int) -> void:
	_slide = index
	_slide_t = 0.0
	_slide_wide = 1.8
	var data: Array = SLIDES[index]
	_screen.text = data[0]
	_caption.text = data[1]
	_screen.modulate = Color(0.83, 0.94, 0.72) if index < 3 else Color(1.0, 0.86, 0.48)
	_slide_sprite.visible = true
	_screen.visible = true
	_caption.visible = true
	_press_t = 0.0
	Sfx.play("pickup", -9.0, 2.2)
	_draw_slide()

func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	_slide_img.fill_rect(Rect2i(x, y, maxi(w, 1), maxi(h, 1)), c)

func _line(x0: float, y0: float, x1: float, y1: float, c: Color, th := 3) -> void:
	var n := int(maxf(absf(x1 - x0), absf(y1 - y0)))
	for i in n + 1:
		var f := float(i) / maxf(float(n), 1.0)
		_r(int(lerpf(x0, x1, f)) - th / 2, int(lerpf(y0, y1, f)) - th / 2, th, th, c)

func _disc(cx: int, cy: int, r: int, c: Color) -> void:
	for dy in range(-r, r + 1):
		var w := int(sqrt(maxf(float(r * r - dy * dy), 0.0)))
		_r(cx - w, cy + dy, w * 2 + 1, 1, c)

# the slide is painted into one small texture each frame while it animates (curve drawing itself, the dot pulsing)
func _draw_slide() -> void:
	if _slide_img == null or _slide < 0:
		return
	var bg := Color("0b1410")
	var grid := Color("1c2f22")
	var green := Color("8fd47a")
	var red := Color("d8402f")
	var amber := Color("e8b64a")
	_slide_img.fill(bg)
	for gx in range(0, 640, 40):
		_r(gx, 0, 1, 286, grid)
	for gy in range(0, 286, 40):
		_r(0, gy, 640, 1, grid)
	var p := clampf(_slide_t / 2.4, 0.0, 1.0)
	match _slide:
		0:
			_r(60, 40, 3, 200, green)
			_r(60, 238, 520, 3, green)
			for dx in range(60, 580, 24):
				_r(dx, 70, 12, 3, red)                                      # the dashed 110 % plan line
			var prev := Vector2(64.0, 70.0)
			for i in range(1, int(60.0 * p) + 1):
				var u := float(i) / 60.0
				var pt := Vector2(64.0 + u * 500.0, 74.0 + 160.0 * pow(u, 1.7) + sin(u * 18.0) * 5.0 * (1.0 - u))
				_line(prev.x, prev.y, pt.x, pt.y, amber, 5)
				prev = pt
			if p > 0.98:
				_disc(564, 236, 7 + int(2.0 * sin(_clock * 8.0)), red)
		1:
			var land := Color("17301f")
			for c in [[200, 150, 90], [290, 130, 80], [360, 170, 85], [250, 200, 70], [430, 140, 60], [330, 100, 55]]:
				_disc(c[0], c[1], c[2], land)
			for c in [[200, 150, 90], [290, 130, 80], [360, 170, 85]]:
				for a in 40:
					var an := TAU * float(a) / 40.0
					_r(int(c[0] + cos(an) * c[2]) - 1, int(c[1] + sin(an) * c[2]) - 1, 3, 3, green.darkened(0.3))
			_line(100, 220, 260, 160, Color("55705a"), 3)
			_line(260, 160, 400, 150, Color("55705a"), 3)
			_line(400, 150, 560, 70, Color("55705a"), 3)
			for tx in [[150, 200], [235, 175], [300, 185], [420, 120], [470, 105]]:
				_r(tx[0] - 4, tx[1] - 4, 8, 8, Color("a9c79c"))
			var pulse := 8 + int(5.0 * (0.5 + 0.5 * sin(_clock * 5.0)))
			_disc(400, 150, pulse + 6, Color(red.r, red.g, red.b).darkened(0.5))
			_disc(400, 150, 8, red)
		2:
			_r(40, 215, 560, 5, Color("6b5a3a"))
			for fx in range(60, 600, 90):
				_r(fx, 130, 8, 90, Color("7a6845"))
				_r(fx - 40, 150, 90, 5, Color("7a6845"))
				_r(fx - 40, 185, 90, 5, Color("7a6845"))
			var blink := fmod(_clock, 1.2) < 0.8
			if blink:
				for dx in range(250, 390, 22):                               # a dashed cow-shaped gap in the pen
					_r(dx, 110, 12, 3, Color("55705a"))
					_r(dx, 190, 12, 3, Color("55705a"))
				for dy in range(110, 200, 18):
					_r(250, dy, 3, 9, Color("55705a"))
					_r(390, dy, 3, 9, Color("55705a"))
		3:
			for lvl in 3:
				var w := 440 - lvl * 130
				var c: Color = [Color("e9e4d0"), Color("e8c24a"), red][lvl]
				var h := int(52.0 * clampf(p * 3.0 - float(lvl), 0.0, 1.0))
				_r(320 - w / 2, 214 - lvl * 56 - h, w, h, c)
			_disc(320, 36, 12, amber)
	_slide_tex.update(_slide_img)

func _mat(color: Color, rough := 0.86) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.position = at
	mesh.material_override = _mat(color)
	parent.add_child(mesh)
	return mesh

func _build_room() -> void:
	_room = Node3D.new()
	_room.name = "UvBriefingRoom"
	_room.position = ROOM_ORIGIN
	add_child(_room)
	_box(_room, Vector3(15, 0.25, 9), Vector3(0, 0.0, 0), Color("675d46"))
	_box(_room, Vector3(15, 5, 0.22), Vector3(0, 2.5, -4.5), Color("a99b75"))
	_build_windows()
	_box(_room, Vector3(80, 40, 0.2), Vector3(0, 2.5, -9.0), Color("0c0a09"))      # the room is a cutaway: dark void behind it, not the village sky
	_box(_room, Vector3(80, 0.2, 40), Vector3(0, -3.0, 10.0), Color("0c0a09"))
	_box(_room, Vector3(15, 0.22, 9), Vector3(0, 5, 0), Color("554c3d"))
	_furnish()
	# projected slide screen, framed like a ministry presentation board
	_box(_room, Vector3(5.1, 2.3, 0.18), Vector3(0, 3.8, -4.25), Color("302d25"))
	_slide_img = Image.create(640, 286, false, Image.FORMAT_RGBA8)
	_slide_img.fill(Color("0b1410"))
	_slide_tex = ImageTexture.create_from_image(_slide_img)
	_slide_sprite = Sprite3D.new()
	_slide_sprite.texture = _slide_tex
	_slide_sprite.pixel_size = 0.0077
	_slide_sprite.shaded = false
	_slide_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_slide_sprite.position = Vector3(0, 3.8, -4.15)
	_room.add_child(_slide_sprite)
	_screen = Label3D.new()
	_screen.position = Vector3(0, 4.55, -4.12)
	_screen.width = 520
	_screen.pixel_size = 0.0085
	_screen.font_size = 30
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen.modulate = Color("dce9c7")
	_screen.outline_size = 8
	_screen.outline_modulate = Color(0.04, 0.05, 0.03, 1)
	_screen.no_depth_test = false
	_room.add_child(_screen)
	_caption = Label3D.new()
	_caption.position = Vector3(0, 3.05, -4.12)
	_caption.width = 560
	_caption.pixel_size = 0.0075
	_caption.font_size = 28
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.modulate = Color("f2e6a8")
	_caption.outline_size = 8
	_caption.outline_modulate = Color(0.04, 0.05, 0.03, 1)
	_room.add_child(_caption)
	_slide_sprite.visible = false
	_screen.visible = false
	_caption.visible = false
	_build_beam()
	_box(_room, Vector3(0.3, 0.45, 0.35), Vector3(0, 1.6, 1.6), Color("35332e"))
	_box(_room, Vector3(0.06, 1.2, 0.06), Vector3(0, 0.8, 1.6), Color("26241f"))                         # stand
	_box(_room, Vector3(0.5, 0.05, 0.4), Vector3(0, 0.2, 1.6), Color("26241f"))
	var lens := _box(_room, Vector3(0.14, 0.14, 0.08), Vector3(0, 1.72, 1.4), Color("cfe2f0"))
	lens.material_override = _glow(Color("cfe2f0"))
	_box(_room, Vector3(0.08, 0.08, 0.2), Vector3(0.12, 1.88, 1.6), Color("4a463d"))                       # film reel
	_room_light = OmniLight3D.new()
	_room_light.position = Vector3(0, 3.4, 1.4)
	_room_light.light_color = Color("ffe8ae")
	_room_light.light_energy = 0.7
	_room_light.omni_range = 9.0
	_room.add_child(_room_light)
	_build_dust()
	_decorate_wall()
	_details()

# ---- windows: one in each side wall, light falls in slanted and lands on the floor and the table

func _build_windows() -> void:
	for side in [-1.0, 1.0]:
		var wx: float = side * 7.5
		var wall := Color("837b62")
		_box(_room, Vector3(0.22, 5.0, 2.7), Vector3(wx, 2.5, -3.15), wall)      # opening: z -1.8..0.6, y 1.45..3.85
		_box(_room, Vector3(0.22, 5.0, 3.9), Vector3(wx, 2.5, 2.55), wall)
		_box(_room, Vector3(0.22, 1.45, 2.4), Vector3(wx, 0.725, -0.6), wall)
		_box(_room, Vector3(0.22, 1.15, 2.4), Vector3(wx, 4.425, -0.6), wall)
		var win := Node3D.new()
		win.position = Vector3(wx, 0.0, -0.6)
		win.rotation.y = -side * PI * 0.5          # local +Z points into the room
		_room.add_child(win)
		var frame := Color("c0b69d")
		for x in [-1.2, 1.2]:
			_box(win, Vector3(0.12, 2.52, 0.18), Vector3(x, 2.65, 0.0), frame)
		for y in [1.45, 3.85]:
			_box(win, Vector3(2.52, 0.12, 0.18), Vector3(0, y, 0.0), frame)
		_box(win, Vector3(0.08, 2.4, 0.1), Vector3(0, 2.65, 0.02), frame)
		_box(win, Vector3(2.4, 0.08, 0.1), Vector3(0, 2.65, 0.02), frame)
		_box(win, Vector3(2.7, 0.1, 0.45), Vector3(0, 1.43, 0.22), frame)        # sill
		for x in [-1.45, 1.45]:                                                   # curtains
			_box(win, Vector3(0.4, 2.7, 0.1), Vector3(x, 2.65, 0.28), Color("6b2b2b") if side < 0 else Color("56603a"))
		var col := Color("f0ae78") if side < 0 else Color("7f9cc4")
		var pane := _box(win, Vector3(2.28, 2.28, 0.03), Vector3(0, 2.65, -0.06), col)
		var pane_mat := pane.material_override as StandardMaterial3D
		pane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spot := SpotLight3D.new()
		spot.position = Vector3(0, 3.0, 0.2)
		spot.basis = Basis.looking_at(Vector3(0, -0.55, 1).normalized(), Vector3.UP)
		spot.spot_range = 8.0
		spot.spot_angle = 32.0
		spot.light_color = col
		win.add_child(spot)
		var beam := _shaft(win)
		_window_fx.append({"light": spot, "beam": beam, "pane": pane_mat, "color": col, "energy": 2.4 if side < 0 else 0.9})

func _shaft(parent: Node3D) -> StandardMaterial3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1.1, 3.75, 0.1), Vector3(1.1, 3.75, 0.1), Vector3(1.6, 0.15, 5.4), Vector3(-1.6, 0.15, 5.4),
		Vector3(-1.1, 1.55, 0.1), Vector3(1.1, 1.55, 0.1)])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0),
		Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 2, 4, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mat

func _glow(c: Color) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	return m

func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 36
	_dust.lifetime = 7.0
	_dust.preprocess = 7.0
	_dust.position = Vector3(0, 2.4, 1.5)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(6.0, 1.6, 2.5)
	_dust.gravity = Vector3(0.0, -0.03, 0.0)
	_dust.initial_velocity_min = 0.02
	_dust.initial_velocity_max = 0.08
	_dust.direction = Vector3(1, 0.2, 0)
	_dust.spread = 180.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.0
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.92, 0.75, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	_dust.mesh = q
	_room.add_child(_dust)

# the projector is on: the daylight is pulled down so the screen reads
func _set_projection(on: bool) -> void:
	create_tween().tween_property(self, "_window_gain", 0.3 if on else 1.0, 0.7)

# an explosion in the square: a blue flash through both windows, a bang and the chandelier swings
func _boom() -> void:
	if _skip or not is_instance_valid(_room):
		return
	_window_flash = 1.0
	_swing = 1.0
	Sfx.play("explode", -8.0, 0.8)

func _process(delta: float) -> void:
	if _room == null:
		return
	_clock += delta
	_window_flash = move_toward(_window_flash, 0.0, delta * 3.0)
	_swing = move_toward(_swing, 0.0, delta * 0.35)
	var blue := Color("9ecaff")
	for fx in _window_fx:
		var base: Color = fx["color"]
		var c := base.lerp(blue, _window_flash)
		var l := fx["light"] as SpotLight3D
		l.light_color = c
		l.light_energy = float(fx["energy"]) * _window_gain + 3.0 * _window_flash
		(fx["beam"] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, _window_gain * 0.8 + _window_flash * 0.4)
		(fx["pane"] as StandardMaterial3D).albedo_color = c
	if is_instance_valid(_room_light):
		_room_light.light_energy = lerpf(0.15, 0.7, _window_gain) + 0.6 * _window_flash
	if is_instance_valid(_chandelier):
		_chandelier.rotation.z = sin(_clock * 3.0) * deg_to_rad(4.0) * _swing
	# the hero walks in from the door, then stands and shifts his weight
	if _walk_in:
		_hero_x = minf(_hero_x + 1.25 * delta, -3.4)
		player.velocity = Vector3(1.25 if _hero_x < -3.4 else 0.0, 0.0, 0.0)
		player.global_position = _room.position + Vector3(_hero_x, 0.15, 3.2)
	else:
		player.velocity = Vector3.ZERO
		if _window_flash > 0.5 and player._loco:
			player._loco.flinch(0.8)
	_animate_officials(delta)
	# slides: animate the texture, the beam flickers
	_slide_wide = maxf(_slide_wide - delta, 0.0)
	if _slide >= 0:
		_slide_t += delta
		_draw_slide()
		_beam.visible = true
		_beam_mat.albedo_color = Color(1, 1, 1, 0.55 + 0.1 * sin(_clock * 31.0) + 0.05 * sin(_clock * 7.0))
	if is_instance_valid(_radio):
		var pulse := 1.0 + (0.04 * absf(sin(_clock * 9.0)) if _speaker == "ROZHLAS" else 0.0)
		_radio.scale = Vector3(1.0, pulse, 1.0)
	if _clock_sec:
		_clock_sec.rotation.z = -_clock * TAU / 8.0
		_clock_min.rotation.z = -_clock * TAU / 480.0 + 0.8
	# the camera: a slow drift while it rests on a speaker, eased cuts between them
	var tgt := _camera_target()
	var k := 1.0 - exp(-delta * 2.4)
	var drift := Vector3(sin(_clock * 0.35) * 0.25, sin(_clock * 0.27) * 0.06, 0.0)
	_cam_pos = _cam_pos.lerp(tgt[0] + drift, k)
	_cam_look = _cam_look.lerp(tgt[1], k)
	_cam_fov = lerpf(_cam_fov, tgt[2], k)
	_apply_camera()

# ---- props that move: the telephone, the typewriter, the ID card and the projector beam

func _build_phone() -> void:
	_phone = Node3D.new()
	_phone.position = Vector3(1.25, 1.07, -1.15)
	_room.add_child(_phone)
	_box(_phone, Vector3(0.34, 0.09, 0.26), Vector3(0, 0.045, 0), Color("2d4a3a"))
	_box(_phone, Vector3(0.1, 0.03, 0.1), Vector3(0, 0.1, 0.02), Color("d8d2bd"))             # dial
	_handset = Node3D.new()
	_handset.position = Vector3(0, 0.14, -0.05)
	_phone.add_child(_handset)
	_box(_handset, Vector3(0.3, 0.05, 0.07), Vector3.ZERO, Color("23382c"))
	_box(_handset, Vector3(0.09, 0.09, 0.09), Vector3(-0.14, -0.03, 0), Color("23382c"))
	_box(_handset, Vector3(0.09, 0.09, 0.09), Vector3(0.14, -0.03, 0), Color("23382c"))

func _build_typewriter() -> void:
	var tw := Node3D.new()
	tw.position = Vector3(2.6, 1.07, -0.75)
	_room.add_child(tw)
	_box(tw, Vector3(0.5, 0.16, 0.34), Vector3(0, 0.08, 0), Color("2a3a33"))
	_box(tw, Vector3(0.44, 0.02, 0.2), Vector3(0, 0.17, 0.06), Color("14201b"))               # keys
	_box(tw, Vector3(0.52, 0.04, 0.05), Vector3(0, 0.22, -0.14), Color("a9a590"))             # carriage
	var paper := _box(tw, Vector3(0.34, 0.22, 0.01), Vector3(0, 0.3, -0.15), Color("efe9d2"))
	paper.rotation.x = -0.15
	_minutes = Label3D.new()
	_minutes.position = Vector3(0, 0.34, -0.14)
	_minutes.pixel_size = 0.0021
	_minutes.font_size = 24
	_minutes.width = 150
	_minutes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_minutes.modulate = Color("30302a")
	_minutes.outline_size = 0
	_minutes.rotation.x = -0.15
	tw.add_child(_minutes)
	_minutes.text = ""

func _build_card() -> void:
	_card = Node3D.new()
	_card.position = Vector3(0.45, 1.075, -0.55)
	_card.visible = false
	_room.add_child(_card)
	_box(_card, Vector3(0.42, 0.012, 0.28), Vector3.ZERO, Color("a42626"))                      # the red ID booklet
	_box(_card, Vector3(0.2, 0.014, 0.05), Vector3(0, 0.002, 0.0), Color("e0c24a"))
	_card_mark = _box(_card, Vector3(0.14, 0.016, 0.14), Vector3(0.0, 0.003, 0.0), Color("f4eed8"))
	_card_mark.visible = false

func _build_beam() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var apex := Vector3(0, 1.85, 1.6)
	var cs := [Vector3(-2.45, 4.9, -4.15), Vector3(2.45, 4.9, -4.15), Vector3(2.45, 2.7, -4.15), Vector3(-2.45, 2.7, -4.15)]
	var v := PackedVector3Array([apex])
	var col := PackedColorArray([Color(1, 1, 1, 0.16)])
	for c in cs:
		v.append(c)
		col.append(Color(1, 1, 1, 0.02))
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 1])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.vertex_color_use_as_albedo = true
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_beam = MeshInstance3D.new()
	_beam.mesh = mesh
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_room.add_child(_beam)

func _ring_phone() -> void:
	_phone_t = 0.0

func _stamp_card() -> void:
	_stamp_t = 0.0
	_card.visible = true
	_card_mark.visible = false

func _set_minutes(text: String) -> void:
	_minutes_t = 4.0
	_minutes.text = text

# ---- the camera finds the speaker; the others look at them; small gestures, breathing, phone, stamp, typing

func _apply_camera() -> void:
	_cam.global_position = _cam_pos
	_cam.look_at(_cam_look)
	_cam.fov = _cam_fov

func _camera_target() -> Array:
	var o := _room.position
	var sp := _speaker
	if _slide_wide > 0.0 or sp == "ROZHLAS" or sp == "":
		return [o + Vector3(0, 3.0, 16.5), o + Vector3(0, 2.9, -0.8), 38.0]
	if sp == "KÁJA":
		return [o + Vector3(_hero_x * 0.5, 2.1, 10.5), o + Vector3(_hero_x * 0.6, 1.9, 0.5), 36.0]
	for k in _off:
		var d: Dictionary = _off[k]
		if d["name"] == sp:
			var x: float = d["x"]
			return [o + Vector3(x * 0.55, 2.6, 12.0), o + Vector3(x * 0.85, 2.15, -1.5), 33.0]
	return [o + Vector3(0, 2.8, 18.0), o + Vector3(0, 2.6, -0.6), 40.0]

func _speaker_x(sp: String) -> float:
	if sp == "KÁJA":
		return _hero_x
	for k in _off:
		if _off[k]["name"] == sp:
			return _off[k]["x"]
	return 0.0

func _animate_officials(delta: float) -> void:
	var t := _clock
	for k in _off:
		var d: Dictionary = _off[k]
		var speaking: bool = d["name"] == _speaker
		d["speak"] = move_toward(d["speak"], 1.0 if speaking else 0.0, delta * 4.0)
		var sp: float = d["speak"]
		var ph: float = d["phase"]
		var x: float = d["x"]
		# gaze: the speaker looks at the hero, the others at the speaker; during a slide everyone at the screen
		var tx := _hero_x
		var up := 0.0
		if _speaker == "ROZHLAS":
			up = -0.25
		elif not speaking and _speaker != "":
			tx = _speaker_x(_speaker)
		if _slide >= 0 and _slide_t < 1.5 and not speaking:
			up = -0.3
			tx = 0.0
		var want := clampf(atan2(tx - x, 3.0), -0.75, 0.75)
		d["look"] = lerpf(d["look"], want, minf(delta * 4.0, 1.0))
		var head := d["head"] as Node3D
		if head:
			var nod := 0.06 * sin(t * 5.4 + ph) * sp + (0.05 * sin(t * 1.1 + ph) if k == "secretary" else 0.0)
			head.rotation = Vector3(0.0, d["look"], nod + up)
		var root := d["root"] as Node3D
		var m := d["model"] as Node3D
		m.rotation.y = -PI / 2.0 + float(d["look"]) * 0.3
		var br := 1.0 + 0.012 * sin(t * 1.7 + ph)
		m.scale = Vector3(1.0, br, 1.0) * float(d["scale"])
		var al := d["al"] as Node3D
		var ar := d["ar"] as Node3D
		var la := ARM_TABLE
		var ra := ARM_TABLE
		# talking: the nearer hand lifts and chops the air
		if sp > 0.01:
			ra -= sp * (0.4 + 0.3 * sin(t * 4.2 + ph))
			la -= sp * 0.2 * sin(t * 3.1 + ph + 1.0)
		match k:
			"writer":
				var typing := _speaker != "" and _speaker != "ROZHLAS"
				var ty := 0.07 * sin(t * 22.0) if typing else 0.0
				la = ARM_TABLE - 0.2 + ty
				ra = ARM_TABLE - 0.2 - ty
				if typing:
					_tap_in -= delta
					if _tap_in <= 0.0:
						_tap_in = randf_range(0.12, 0.3)
						Sfx.play("hit", -26.0, randf_range(2.4, 3.2))
				if _minutes_t > 0.0:
					_minutes_t -= delta
					if _minutes_t <= 0.0:
						_minutes.text = ""
			"secretary":
				if _press_t >= 0.0:
					_press_t += delta
					var f := clampf(_press_t / 0.5, 0.0, 1.0)
					ra = lerpf(ARM_TABLE, ARM_TABLE - 0.9 - 0.15 * sin(_press_t * 18.0), sin(f * PI) if f < 1.0 else 0.0)
					if _press_t > 0.6:
						_press_t = -1.0
				elif _speaker != "" and _speaker != "TAJEMNÍK":
					ra = ARM_TABLE - 0.08 * sin(t * 2.0)
			"chair":
				var phone_busy := false
				if _phone_t >= 0.0:
					_phone_t += delta
					phone_busy = true
					if _phone_t < 1.8:
						var jitter := sin(_phone_t * 55.0) * 0.012 if fmod(_phone_t, 0.9) < 0.5 else 0.0
						_phone.position.x = 1.25 + jitter
						_handset.position.y = 0.14 + absf(jitter) * 3.0
						if fmod(_phone_t, 0.9) < 0.04:
							Sfx.play("pickup", -5.0, 3.0)
						if _phone_t > 1.2:
							ra = lerpf(ARM_TABLE, ARM_TABLE - 1.0, smoothstep(1.2, 1.8, _phone_t))
					elif _phone_t < 5.0:
						_handset.visible = false
						_arm_handset_set(ar, true)
						ra = ARM_TABLE - 1.9 - 0.05 * sin(t * 6.0)                                 # the handset at the ear
					else:
						_handset.visible = true
						_arm_handset_set(ar, false)
						_phone_t = -1.0
						_phone.position.x = 1.25
				if _stamp_t >= 0.0 and not phone_busy:
					_stamp_t += delta
					_arm_stamp_set(ar, true)
					var u := _stamp_t
					if u < 0.8:
						ra = lerpf(ARM_TABLE, ARM_TABLE - 1.5, smoothstep(0.0, 0.8, u))
					elif u < 1.0:
						ra = lerpf(ARM_TABLE - 1.5, ARM_TABLE + 0.1, (u - 0.8) / 0.2)
					else:
						ra = ARM_TABLE + 0.1 - smoothstep(1.6, 2.2, u) * 0.1
					if u >= 1.0 and not _card_mark.visible:
						_card_mark.visible = true
						Sfx.play("hit", -2.0, 0.6)
						Fx.burst(_card.global_position + Vector3(0, 0.1, 0), Color(0.9, 0.9, 0.8), 6, 0.8, 0.04, 0.3, 1.5)
					if u > 2.6:
						_stamp_t = -1.0
						_arm_stamp_set(ar, false)
		if al:
			al.rotation.z = lerpf(al.rotation.z, la, minf(delta * 12.0, 1.0))
		if ar:
			ar.rotation.z = lerpf(ar.rotation.z, ra, minf(delta * 12.0, 1.0))

func _arm_handset_set(arm: Node3D, on: bool) -> void:
	if arm == null:
		return
	if _arm_handset == null:
		_arm_handset = Node3D.new()
		_arm_handset.position = Vector3(0, -0.55, 0)
		arm.add_child(_arm_handset)
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 0.3, 0.07)
		b.mesh = bm
		b.material_override = _mat(Color("23382c"))
		_arm_handset.add_child(b)
	_arm_handset.visible = on

func _arm_stamp_set(arm: Node3D, on: bool) -> void:
	if arm == null:
		return
	if _stamp_tool == null:
		_stamp_tool = Node3D.new()
		_stamp_tool.position = Vector3(0, -0.6, 0)
		arm.add_child(_stamp_tool)
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 0.16, 0.1)
		b.mesh = bm
		b.material_override = _mat(Color("5a3a22"))
		_stamp_tool.add_child(b)
		var base := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.16, 0.04, 0.16)
		base.mesh = sm
		base.material_override = _mat(Color("a42626"))
		base.position = Vector3(0, -0.1, 0)
		_stamp_tool.add_child(base)
	_stamp_tool.visible = on


# ---- furniture and people: the project's own models, grounded on the floor by their bounding box

const FLOOR_Y := 0.125

func _aabb(n: Node3D, inv: Transform3D, out: Array) -> void:
	if n is MeshInstance3D:
		var box := (n as MeshInstance3D).get_aabb()
		var t: Transform3D = inv * (n as MeshInstance3D).global_transform
		for i in 8:
			var p: Vector3 = t * box.get_endpoint(i)
			out[0] = out[0].min(p)
			out[1] = out[1].max(p)
	for c in n.get_children():
		if c is Node3D:
			_aabb(c, inv, out)

# model standing on the floor (or `y` above it); `height` > 0 rescales it to that height
func _model(name: String, at: Vector3, ry := 0.0, height := 0.0, scale_f := 1.0, parent: Node3D = null) -> Node3D:
	var m := Art.model(name, false)
	if m == null:
		return null
	var holder := Node3D.new()
	holder.add_child(m)
	(parent if parent else _room).add_child(holder)
	var out := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_aabb(m, m.global_transform.affine_inverse(), out)
	var size: Vector3 = out[1] - out[0]
	var k := (height / size.y) if height > 0.0 else scale_f
	m.scale = Vector3.ONE * k
	m.position = Vector3(-(out[0].x + out[1].x) * 0.5 * k, -out[0].y * k, -(out[0].z + out[1].z) * 0.5 * k)
	holder.position = at
	holder.rotation.y = ry
	return holder

func _furnish() -> void:
	var wood := Color("5b3d27")
	# the long conference table: a proper body with a green cloth top and a dark front panel
	_box(_room, Vector3(7.8, 0.1, 1.7), Vector3(0, 1.02, -0.6), Color("174b3b"))
	_box(_room, Vector3(7.9, 0.07, 1.8), Vector3(0, 0.96, -0.6), wood)
	_box(_room, Vector3(7.5, 0.84, 0.08), Vector3(0, 0.55, 0.2), wood.darkened(0.2))
	for x in [-3.6, 3.6]:
		_box(_room, Vector3(0.12, 0.84, 1.5), Vector3(x, 0.55, -0.6), wood.darkened(0.2))
	# carpet runner, skirting boards, a dado band on the walls
	_box(_room, Vector3(3.0, 0.02, 7.6), Vector3(0, 0.14, 0.3), Color("7a2a28"))
	_box(_room, Vector3(2.6, 0.022, 7.2), Vector3(0, 0.145, 0.3), Color("9a4a3a"))
	_box(_room, Vector3(14.8, 0.3, 0.05), Vector3(0, 0.3, -4.37), Color("4b3a2a"))
	_box(_room, Vector3(14.8, 1.1, 0.04), Vector3(0, 0.7, -4.38), Color("5f6d5a"))     # green dado
	for side in [-1.0, 1.0]:
		_box(_room, Vector3(0.05, 0.3, 8.8), Vector3(side * 7.36, 0.3, 0), Color("4b3a2a"))
	# officials behind the table, facing the hero
	_official("chair")
	_official("secretary")
	_official("writer")
	# on the table: a lamp, a CRT, a phone, a teapot with glasses, stamps and papers
	_model("crt", Vector3(-1.4, 1.07, -0.9), 0.3, 0.5)
	_build_phone()
	_radio = _model("radio", Vector3(-3.2, 1.07, -0.5), 0.2, 0.3)
	_build_typewriter()
	_build_card()
	_box(_room, Vector3(1.6, 0.02, 0.5), Vector3(0.9, 1.08, -0.35), Color("e7e0c8"))
	_box(_room, Vector3(0.18, 0.1, 0.18), Vector3(1.9, 1.12, -0.3), Color("2c2a28"))
	_box(_room, Vector3(0.14, 0.16, 0.14), Vector3(-0.3, 1.14, -0.2), Color("c9c4b0"))
	# room dressing
	_model("bookshelf", Vector3(-6.7, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(-5.5, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(6.0, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(4.8, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("coatrack", Vector3(6.75, FLOOR_Y, -2.4), -PI / 2.0, 1.9)
	_model("plant", Vector3(-6.6, FLOOR_Y, 3.6), 0.0, 1.4)
	_model("floorlamp", Vector3(6.6, FLOOR_Y, 3.4), 0.0, 1.9)
	_model("trash_bin", Vector3(4.6, FLOOR_Y, -3.7), 0.0, 0.6)
	_chandelier = Node3D.new()
	_chandelier.position = Vector3(-3.7, 5.0, 0.8)
	_room.add_child(_chandelier)
	_box(_chandelier, Vector3(0.05, 0.8, 0.05), Vector3(0, -0.4, 0), Color("2a2822"))
	_model("chandelier", Vector3(0, -1.3, 0), 0.0, 0.0, 2.0, _chandelier)

func _sphere(parent: Node3D, r: float, at: Vector3, color: Color, squash := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0 * squash
	mi.mesh = sp
	mi.material_override = _mat(color)
	mi.position = at
	parent.add_child(mi)
	return mi

# the three officials are the project's own character models, standing behind the table (hips and legs are hidden by it), scaled to the oversized room
const OFFICIALS := {
	"chair": {"name": "PŘEDSEDA", "x": 0.0, "model": "villager_old", "scale": 1.38},
	"secretary": {"name": "TAJEMNÍK", "x": -2.6, "model": "villager_m3", "scale": 1.3},
	"writer": {"name": "ZAPISOVATELKA", "x": 2.6, "model": "villager_f2", "scale": 1.28},
}
const ARM_TABLE := -0.8          # arms forward and down onto the cloth (rotation.z of the shoulder pivot; more negative = further up)

func _official(kind: String) -> void:
	var d: Dictionary = OFFICIALS[kind]
	var x: float = d["x"]
	var root := Node3D.new()
	root.position = Vector3(x, FLOOR_Y + 0.02, -1.75)
	_room.add_child(root)
	_box(root, Vector3(0.7, 1.25, 0.1), Vector3(0, 1.0, -0.5), Color("3a2c22"))                     # chair back behind
	_box(root, Vector3(0.74, 0.1, 0.5), Vector3(0, 0.62, -0.2), Color("3a2c22"))                    # seat
	var m := Art.model(d["model"], false)
	m.rotation.y = -PI / 2.0                                                                         # models face +X: turn towards the camera
	m.scale = Vector3.ONE * float(d["scale"])
	root.add_child(m)
	for hide_name in ["GunPivot", "ArmB", "RestArm"]:
		var n := m.get_node_or_null(hide_name) as Node3D
		if n:
			n.visible = false
	var info := {"root": root, "model": m, "head": m.get_node_or_null("Head"), "al": m.get_node_or_null("ArmL"), "ar": m.get_node_or_null("ArmR"),
		"x": x, "name": d["name"], "speak": 0.0, "look": 0.0, "phase": randf() * TAU, "scale": d["scale"]}
	_off[kind] = info

func _decorate_wall() -> void:
	# two flags on poles flanking the screen, tricolour pennants with the gold star
	for side in [-1.0, 1.0]:
		var fx: float = side * 3.3
		_box(_room, Vector3(0.07, 3.6, 0.07), Vector3(fx, 1.9, -4.0), Color("a8946a"))
		_sphere(_room, 0.09, Vector3(fx, 3.75, -4.0), Color("d9b53a"))
		var cloth := Node3D.new()
		cloth.position = Vector3(fx - side * 0.5, 3.1, -3.98)
		_room.add_child(cloth)
		_box(cloth, Vector3(0.9, 0.9, 0.04), Vector3.ZERO, Color("a42626"))
		_box(cloth, Vector3(0.9, 0.3, 0.045), Vector3(0, -0.3, 0), Color("22408a"))
		_box(cloth, Vector3(0.18, 0.18, 0.05), Vector3(-0.2, 0.2, 0), Color("e6c43a"))
	# the anonymous leader's portrait in a gilded frame (a silhouette, no real person) and a wall clock
	_box(_room, Vector3(1.5, 1.9, 0.1), Vector3(-5.5, 3.2, -4.3), Color("b08a35"))
	_box(_room, Vector3(1.3, 1.7, 0.06), Vector3(-5.5, 3.2, -4.25), Color("3a352c"))
	_sphere(_room, 0.28, Vector3(-5.5, 3.45, -4.2), Color("8d8a80"))
	_box(_room, Vector3(0.9, 0.7, 0.05), Vector3(-5.5, 2.85, -4.2), Color("8d8a80"))
	_box(_room, Vector3(0.18, 0.18, 0.04), Vector3(-5.5, 3.1, -4.15), Color("a42626"))
	var clock := _sphere(_room, 0.38, Vector3(3.9, 4.2, -4.25), Color("e9e4d4"), 0.15)
	clock.rotation.x = PI / 2.0
	_clock_min = Node3D.new()
	_clock_min.position = Vector3(3.9, 4.2, -4.1)
	_room.add_child(_clock_min)
	_box(_clock_min, Vector3(0.04, 0.26, 0.02), Vector3(0, 0.13, 0), Color("201e1a"))
	_clock_sec = Node3D.new()
	_clock_sec.position = Vector3(3.9, 4.2, -4.09)
	_room.add_child(_clock_sec)
	_box(_clock_sec, Vector3(0.015, 0.32, 0.01), Vector3(0, 0.14, 0), Color("a42626"))
	# a notice board with papers
	_box(_room, Vector3(1.6, 1.0, 0.06), Vector3(5.4, 3.5, -4.3), Color("6b4a2a"))
	for i in 5:
		_box(_room, Vector3(0.28, 0.36, 0.02), Vector3(4.8 + i * 0.3, 3.55 + (i % 2) * 0.12, -4.25), Color("e7e0c8") if i % 2 == 0 else Color("d9cfae"))

func _details() -> void:
	# ceiling beams, radiators under the windows, wall sconces and little things on the table
	for z in [-3.2, -0.4, 2.4]:
		_box(_room, Vector3(14.8, 0.2, 0.3), Vector3(0, 4.88, z), Color("4a3a2c"))
	for side in [-1.0, 1.0]:
		var rad := Node3D.new()
		rad.position = Vector3(side * 7.25, 0.75, -0.6)
		_room.add_child(rad)
		for i in 8:
			_box(rad, Vector3(0.1, 0.55, 0.07), Vector3(0, 0, -0.85 + i * 0.24), Color("d8d4c6"))
		_box(rad, Vector3(0.12, 0.06, 1.95), Vector3(0, 0.3, 0), Color("c4c0b2"))
	for x in [-1.9, 1.9]:
		_box(_room, Vector3(0.22, 0.4, 0.14), Vector3(x, 3.1, -4.3), Color("b9a35a"))
		var g := _box(_room, Vector3(0.18, 0.26, 0.1), Vector3(x, 3.4, -4.28), Color("ffe9a8"))
		g.material_override = _glow(Color("ffe9a8"))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# tea glasses in metal holders, a teapot, a stamp pad and a stack of folders
	for i in 3:
		_box(_room, Vector3(0.1, 0.14, 0.1), Vector3(-0.6 + i * 0.25, 1.14, -0.05), Color("d79a4a"))
		_box(_room, Vector3(0.12, 0.05, 0.12), Vector3(-0.6 + i * 0.25, 1.1, -0.05), Color("9d9a92"))
	_sphere(_room, 0.16, Vector3(-1.2, 1.2, -0.15), Color("c9c4b0"))
	_box(_room, Vector3(0.3, 0.06, 0.22), Vector3(2.35, 1.1, -0.1), Color("7a2a28"))
	_box(_room, Vector3(0.1, 0.12, 0.1), Vector3(2.35, 1.17, -0.1), Color("5a3a22"))
	for i in 4:
		_box(_room, Vector3(0.46, 0.04, 0.34), Vector3(-2.2, 1.09 + i * 0.045, -0.6), Color("b99a5a") if i % 2 == 0 else Color("8a7a5a"))
	# a rug-edge shadow and a worn patch in front of the table
	_box(_room, Vector3(2.2, 0.01, 1.0), Vector3(0, 0.15, 1.1), Color("6a2220"))
