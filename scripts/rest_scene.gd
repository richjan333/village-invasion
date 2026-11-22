class_name RestScene
extends Control
# The rest screen after Kája steps into a family house: a small 3D living room (own SubViewport world) with Kája lying on the sofa and the
# grandmother treating him with whatever her line says (peroxide, schnitzel, tea, plum brandy, a bandage, iodine ...). The line sits at the bottom
# in a white speech bubble, a health bar fills while he rests.
# Every treatment (and every part-2 rest spot) now has a still picture in assets/rest/; the 3D room is only the fallback when one is missing.

signal finished

# kind -> how the grandmother treats him; "react" is Kája's answer in the second half of the rest
const KINDS := {
	"peroxid": {"prop": "peroxid", "react": "Au! Štípe to jak čert!", "hand": "dab"},
	"caj": {"prop": "cup", "react": "Mmm, s tím rumem to jde.", "hand": "offer"},
	"alpa": {"prop": "alpa", "react": "Ten Alpa studí, to je báječný.", "hand": "dab"},
	"slivovice": {"prop": "slivovice", "react": "Hu! To probudí i dědu.", "hand": "offer"},
	"heřmánek": {"prop": "jar", "react": "Voní to jako u babičky.", "hand": "dab"},
	"obvaz": {"prop": "bandage", "react": "Jako mumie, ale drží to.", "hand": "wrap"},
	"jod": {"prop": "jod", "react": "Pozor, to pálí!", "hand": "dab"},
	"odpocinek": {"prop": "none", "react": "Tady mě fakt nikdo nenajde.", "hand": "none"},
	"rizek": {"prop": "plate", "react": "Řízek jak od maminky. Jdu dál!", "hand": "offer"},
}

const IMAGE_DIR := "res://assets/rest/"
const IMAGE_FILES := {"heřmánek": "house_hermanek"}      # file names are ASCII; everything else is "house_<kind>"

var kind := "peroxid"
var line := ""
var image := ""      # base name of the picture in assets/rest/ (default: the house picture of `kind`)
var place := ""      # part-2 rest spots: where he rests, for the tag at the top ("v kočárkárně")
var react := ""      # Kája's closing line when `kind` is not one of KINDS
var seconds := 5
var player: Player

var _t := 0.0
var _granny: Node3D
var _hero: Node3D
var _prop: Node3D
var _bubble: PanelContainer
var _bubble_label: Label
var _bar: ProgressBar
var _steam: Array = []
var _vp: SubViewport
const PROP_IN_HAND := Vector3(0.55, 1.05, 0.0)      # the carrier model's cupped hands, in her own space
var _hand := "dab"
var _done := false
var _lean := 0.0
var _root3d: Node3D
var _aura: OmniLight3D           # green glow over Kája while the treatment works
var _plus_t := 0.0
var _start_hp := 0
var _hp_tag: Label
var _bar_fill: StyleBoxFlat
var _sat_up := 0.0               # 0 = lying, 1 = sitting up (after the treatment)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	var tex := _picture()
	if tex:
		_build_picture(tex)
		_build_ui()
		_run()
		return
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.size = Vector2i(get_viewport_rect().size)
	_vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(_vp)
	_build_room()
	_build_ui()
	_hand = String(KINDS.get(kind, {}).get("hand", "none"))
	_run()

static func image_for_kind(k: String) -> String:
	return String(IMAGE_FILES.get(k, "house_" + k))

func _picture() -> Texture2D:
	var name := image if image != "" else image_for_kind(kind)
	var path := IMAGE_DIR + name + ".jpg"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

# The still picture, slowly pushed in so the screen does not feel frozen.
func _build_picture(tex: Texture2D) -> void:
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.pivot_offset = get_viewport_rect().size * 0.5
	create_tween().tween_property(pic, "scale", Vector2.ONE * 1.05, float(seconds)).set_trans(Tween.TRANS_SINE)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, shaded := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Art.toon(color) if shaded else _flat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func _cyl(parent: Node3D, pos: Vector3, r: float, h: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = Art.toon(color)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_room() -> void:
	var root := Node3D.new()
	_vp.add_child(root)
	_root3d = root
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.07, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.86, 0.7)
	env.ambient_light_energy = 0.9
	we.environment = env
	root.add_child(we)
	var key := OmniLight3D.new()
	key.position = Vector3(0.6, 2.4, 2.4)
	key.light_color = Color(1.0, 0.82, 0.6)
	key.light_energy = 2.2
	key.omni_range = 9.0
	root.add_child(key)
	# the room: wallpaper, floor, a window with curtains, a picture of the Virgin... and the telly
	var _wall := _box(root, Vector3(0, 1.6, -1.2), Vector3(8.0, 3.2, 0.1), Color(0.92, 0.82, 0.55))
	var _floor := _box(root, Vector3(0, -0.05, 1.0), Vector3(8.0, 0.1, 5.0), Color(0.55, 0.36, 0.22))
	_box(root, Vector3(0, 0.0, 1.0), Vector3(3.6, 0.04, 2.2), Color(0.7, 0.25, 0.22))      # rug
	_box(root, Vector3(-2.3, 1.7, -1.13), Vector3(1.2, 1.3, 0.05), Color(0.7, 0.85, 1.0), false)
	_box(root, Vector3(-2.3, 1.7, -1.1), Vector3(1.3, 0.06, 0.06), Color(0.95, 0.92, 0.86))
	_box(root, Vector3(-2.3, 1.7, -1.1), Vector3(0.06, 1.4, 0.06), Color(0.95, 0.92, 0.86))
	_box(root, Vector3(-3.05, 1.6, -1.0), Vector3(0.35, 1.7, 0.1), Color(0.75, 0.35, 0.28))
	_box(root, Vector3(-1.55, 1.6, -1.0), Vector3(0.35, 1.7, 0.1), Color(0.75, 0.35, 0.28))
	_box(root, Vector3(2.4, 1.8, -1.12), Vector3(0.9, 0.7, 0.04), Color(0.45, 0.3, 0.2))
	_box(root, Vector3(2.4, 1.8, -1.09), Vector3(0.74, 0.54, 0.02), Color(0.85, 0.8, 0.6))
	_box(root, Vector3(-0.4, 0.45, -0.95), Vector3(0.9, 0.9, 0.4), Color(0.4, 0.3, 0.22))      # cupboard behind
	var tv := _box(root, Vector3(-0.4, 1.05, -0.95), Vector3(0.6, 0.45, 0.35), Color(0.35, 0.25, 0.18))
	tv.name = "tv"
	_box(root, Vector3(-0.4, 1.05, -0.77), Vector3(0.44, 0.32, 0.02), Color(0.2, 0.3, 0.3), false)
	# the sofa: a base, a back, two arms and cushions
	var sofa := Node3D.new()
	sofa.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(sofa)
	var upholstery := Color(0.55, 0.32, 0.2)
	_box(sofa, Vector3(0, 0.22, 0), Vector3(2.4, 0.44, 0.95), upholstery)
	_box(sofa, Vector3(0, 0.75, -0.38), Vector3(2.4, 0.7, 0.2), upholstery.lightened(0.05))
	for sx in [-1.25, 1.25]:
		_box(sofa, Vector3(sx, 0.4, 0), Vector3(0.2, 0.8, 0.95), upholstery.darkened(0.1))
	_box(sofa, Vector3(0, 0.47, 0.05), Vector3(2.2, 0.1, 0.85), Color(0.78, 0.55, 0.3))      # a woven throw
	for k in 6:
		_box(sofa, Vector3(-1.0 + k * 0.4, 0.5, 0.05), Vector3(0.05, 0.11, 0.86), Color(0.9, 0.85, 0.7))
	var pillow := _box(sofa, Vector3(-0.95, 0.62, 0.12), Vector3(0.5, 0.18, 0.4), Color(0.95, 0.9, 0.78))
	pillow.rotation.z = -0.1
	# a coffee table with a doily, and a standard lamp
	_box(root, Vector3(0.1, 0.22, 1.7), Vector3(1.1, 0.04, 0.6), Color(0.45, 0.3, 0.2))
	for lx in [-0.5, 0.7]:
		for lz in [1.45, 1.95]:
			_box(root, Vector3(lx - 0.1, 0.1, lz), Vector3(0.05, 0.2, 0.05), Color(0.35, 0.22, 0.14))
	_cyl(root, Vector3(1.9, 0.9, -0.5), 0.02, 1.8, Color(0.2, 0.2, 0.22))
	var shade := _cyl(root, Vector3(1.9, 1.7, -0.5), 0.3, 0.35, Color(1.0, 0.9, 0.65))
	shade.material_override = _flat(Color(1.0, 0.92, 0.7))
	# Kája on the sofa, in his jacket, head on the pillow; the pose driver gets the plain rig so he lies still
	_hero = Art.model("hero")
	if _hero:
		var gp := _hero.get_node_or_null("GunPivot") as Node3D
		if gp:
			gp.visible = false
		root.add_child(_hero)
		_hero.position = Vector3(0.95, 0.55, 0.12)
		_hero.rotation.z = PI / 2.0      # lying on his back, head to the left
		_hero.rotation.y = 0.0
		_hero.scale = Vector3.ONE * 0.9
		_hero.position = Vector3(0.95, 0.52, 0.12)
	_aura = OmniLight3D.new()
	_aura.position = Vector3(0.6, 1.2, 0.9)
	_aura.light_color = Color(0.5, 1.0, 0.65)
	_aura.light_energy = 0.0
	_aura.omni_range = 3.0
	root.add_child(_aura)
	# the grandmother: headscarf and apron, standing at the sofa's foot-end, turned toward him
	_granny = Node3D.new()
	root.add_child(_granny)
	var g := Art.model("villager_scarf_carry", true)      # the carrier pose: arms held out in front, no shotgun
	if g == null:
		g = Art.model("villager_scarf", true)
	if g:
		_granny.add_child(g)
		(_granny as Node3D).position = Vector3(1.95, 0.0, 0.9)
		_granny.scale = Vector3(-1.0, 1.0, 1.0)      # model faces +X: turn her to look left at the sofa
		for gun in g.find_children("GunPivot", "Node3D", true, false):
			(gun as Node3D).visible = false      # the neighbour models were made aiming a shotgun; here only the arms stay raised
	_prop = _make_prop(String(KINDS[kind].prop))
	if _prop:
		_granny.add_child(_prop)      # in her hand: it travels with her (x is mirrored, she faces left)
		_prop.position = Vector3(PROP_IN_HAND.x, PROP_IN_HAND.y, 0.0)
	var cam := Camera3D.new()
	cam.fov = 48.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0.7, 1.35, 4.0), Vector3(0.7, 0.85, 0.0))
	cam.current = true

# One small hand-held thing per treatment, built from primitives.
func _make_prop(id: String) -> Node3D:
	var p := Node3D.new()
	match id:
		"peroxid":
			_cyl(p, Vector3(0, 0, 0), 0.05, 0.22, Color(0.95, 0.95, 1.0))
			_cyl(p, Vector3(0, 0.13, 0), 0.025, 0.06, Color(0.2, 0.4, 0.8))
			var wad := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.05
			sm.height = 0.1
			wad.mesh = sm
			wad.material_override = Art.toon(Color(1.0, 1.0, 1.0))
			wad.position = Vector3(-0.2, -0.03, 0)
			wad.name = "wad"
			p.add_child(wad)
		"cup":
			_cyl(p, Vector3(0, 0, 0), 0.07, 0.09, Color(0.95, 0.95, 0.9))
			_cyl(p, Vector3(0, 0.03, 0), 0.06, 0.04, Color(0.55, 0.3, 0.12))
			_box(p, Vector3(0.09, 0, 0), Vector3(0.05, 0.04, 0.02), Color(0.95, 0.95, 0.9))
		"alpa":
			_cyl(p, Vector3(0, 0, 0), 0.04, 0.2, Color(0.2, 0.55, 0.3))
			_cyl(p, Vector3(0, 0.12, 0), 0.02, 0.05, Color(0.9, 0.9, 0.9))
		"slivovice":
			_cyl(p, Vector3(0, 0, 0), 0.05, 0.26, Color(0.35, 0.2, 0.45))
			_cyl(p, Vector3(0, 0.15, 0), 0.02, 0.07, Color(0.6, 0.45, 0.25))
			_cyl(p, Vector3(-0.17, -0.05, 0), 0.03, 0.07, Color(0.9, 0.9, 1.0))
		"jar":
			_cyl(p, Vector3(0, 0, 0), 0.06, 0.12, Color(0.85, 0.9, 0.7))
			_cyl(p, Vector3(0, 0.07, 0), 0.062, 0.03, Color(0.55, 0.3, 0.2))
		"bandage":
			var roll := _cyl(p, Vector3(0, 0, 0), 0.07, 0.1, Color(0.97, 0.97, 0.95))
			roll.rotation.x = PI / 2.0
			_box(p, Vector3(-0.12, -0.04, 0), Vector3(0.18, 0.01, 0.09), Color(0.97, 0.97, 0.95))
		"jod":
			_cyl(p, Vector3(0, 0, 0), 0.04, 0.16, Color(0.5, 0.28, 0.1))
			_cyl(p, Vector3(0, 0.1, 0), 0.02, 0.05, Color(0.1, 0.1, 0.1))
		"plate":
			_cyl(p, Vector3(0, 0, 0), 0.18, 0.02, Color(0.97, 0.97, 0.94))
			var sch := _cyl(p, Vector3(0, 0.025, 0), 0.14, 0.03, Color(0.82, 0.58, 0.25))
			sch.scale = Vector3(1.0, 1.0, 0.8)
			var lemon := _cyl(p, Vector3(0.1, 0.05, 0.03), 0.04, 0.02, Color(0.95, 0.9, 0.3))
			lemon.rotation.x = 0.2
			for k in 3:
				var st := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.05, 0.12)
				st.mesh = qm
				var sm2 := StandardMaterial3D.new()
				sm2.albedo_color = Color(1, 1, 1, 0.35)
				sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sm2.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
				st.material_override = sm2
				st.position = Vector3(-0.07 + k * 0.07, 0.12, 0)
				p.add_child(st)
				_steam.append(st)
		_:
			return null
	return p

func _build_ui() -> void:
	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	# the line, at the bottom, in a white bubble
	_bubble = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 1.0, 1.0, 0.96)
	sb.set_corner_radius_all(26)
	sb.set_content_margin_all(18)
	sb.border_color = Color(0.15, 0.1, 0.1)
	sb.set_border_width_all(3)
	_bubble.add_theme_stylebox_override("panel", sb)
	_bubble.anchor_left = 0.5
	_bubble.anchor_right = 0.5
	_bubble.anchor_top = 1.0
	_bubble.anchor_bottom = 1.0
	_bubble.offset_left = -480.0
	_bubble.offset_right = 480.0
	_bubble.offset_bottom = -48.0
	_bubble.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bubble_label = Label.new()
	_bubble_label.text = line
	_bubble.visible = line != ""
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.add_theme_font_size_override("font_size", 34)
	_bubble_label.add_theme_color_override("font_color", Color(0.1, 0.07, 0.07))
	_bubble.add_child(_bubble_label)
	ui.add_child(_bubble)
	# health bar and the "Odpočíváš" tag at the top
	var tag := Label.new()
	tag.text = "Odpočíváš %s…" % place if place != "" else "Odpočíváš u sousedů…"
	tag.add_theme_font_size_override("font_size", 36)
	tag.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	tag.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.03))
	tag.add_theme_constant_override("outline_size", 11)
	tag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tag.position = Vector2(-240, 36)
	ui.add_child(tag)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = Player.MAX_HEALTH
	_bar.value = player.health if player else 0
	_bar.custom_minimum_size = Vector2(480, 28)
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.position = Vector2(-240, 100)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.4, 0.9, 0.55)
	fill.set_corner_radius_all(8)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar_fill = fill
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.12, 0.12, 0.8)
	bg.set_corner_radius_all(8)
	_bar.add_theme_stylebox_override("background", bg)
	ui.add_child(_bar)
	_start_hp = player.health if player else 0
	_hp_tag = Label.new()
	_hp_tag.add_theme_font_size_override("font_size", 38)
	_hp_tag.add_theme_color_override("font_color", Color(0.55, 1.0, 0.7))
	_hp_tag.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.07))
	_hp_tag.add_theme_constant_override("outline_size", 11)
	_hp_tag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hp_tag.position = Vector2(270, 84)
	_hp_tag.pivot_offset = Vector2(0, 16)
	ui.add_child(_hp_tag)

func _process(delta: float) -> void:
	_t += delta
	if _bar and player:
		_bar.value = lerpf(_bar.value, float(player.health), minf(delta * 6.0, 1.0))
	var treat := _t > 0.8 and _t < float(seconds) - 1.2
	# the grandmother steps up to the sofa and leans in with the thing in her hands; it moves with her, so it never leaves her hand
	var k := 0.0
	if treat:
		match _hand:
			"dab":
				k = 0.75 + 0.25 * sin(_t * 5.0)
			"wrap":
				k = 0.8
			"offer":
				k = 0.65 + 0.35 * smoothstep(0.0, 1.0, 0.5 + 0.5 * sin(_t * 1.4 - 1.2))
			_:
				k = 0.0
	if _granny:
		var lean := clampf(lerpf(_lean, k, minf(delta * 4.0, 1.0)), 0.0, 1.0)
		_lean = lean
		_granny.position.x = 1.95 - 0.3 * lean      # she bends over the sofa (a rigid figure gliding 0.8 m without a step looked like a slide)
		_granny.rotation.z = -0.22 * lean      # the mirrored model leans toward the sofa with a negative angle
		if _prop:
			_prop.position.y = PROP_IN_HAND.y - 0.12 * lean + (0.04 * sin(_t * 9.0) if _hand == "dab" and treat else 0.0)
			if _hand == "wrap" and treat:
				_prop.rotation.x += delta * 10.0
		for i in _steam.size():
			var st: Node3D = _steam[i]
			st.position.y = 0.1 + fposmod(_t * 0.15 + i * 0.3, 0.3)
	_heal_fx(delta, treat)
	if _hero:
		_sat_up = lerpf(_sat_up, 1.0 if _t > float(seconds) - 1.5 else 0.0, minf(delta * 3.0, 1.0))
		var wince := 0.0      # a twitch when the stuff stings (dab treatments), a relaxed breath otherwise
		if treat and _hand == "dab":
			wince = maxf(0.0, sin(_t * 5.0 - 0.4)) * 0.035
		_hero.rotation.z = PI / 2.0 - 0.5 * _sat_up - wince      # he props himself up at the end
		_hero.position.y = 0.52 + sin(_t * (1.6 + 1.2 * _sat_up)) * (0.008 + 0.006 * _sat_up) + 0.02 * _sat_up
	# after the treatment Kája answers
	var closing := react if react != "" else "KÁJA: " + String(KINDS.get(kind, {}).get("react", ""))
	if _t > float(seconds) - 1.5 and _bubble_label.text == line and closing != "KÁJA: ":
		_bubble_label.text = closing
		_bubble.visible = true

func _run() -> void:
	await get_tree().create_timer(float(seconds)).timeout
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	await tw.finished
	finished.emit()
	queue_free()

# Healing feedback: green crosses float up from Kája, a green glow breathes over him, the bar fills with a pulse and a "+N" counter runs up.
func _heal_fx(delta: float, treat: bool) -> void:
	if _aura:
		var want := (0.9 + 0.5 * sin(_t * 4.0)) if treat else 0.0
		_aura.light_energy = lerpf(_aura.light_energy, want, minf(delta * 5.0, 1.0))
	if treat and _root3d:
		_plus_t -= delta
		if _plus_t <= 0.0:
			_plus_t = 0.16
			_spawn_plus()
	if player and _hp_tag:
		var gained := maxi(0, int(round(_bar.value)) - _start_hp)
		_hp_tag.text = "+%d" % gained if gained > 0 else ""
		_hp_tag.scale = Vector2.ONE * (1.0 + 0.12 * maxf(0.0, sin(_t * 8.0))) if treat else Vector2.ONE
		if _bar_fill:
			_bar_fill.bg_color = Color(0.4, 0.9, 0.55).lerp(Color(0.8, 1.0, 0.85), 0.5 * maxf(0.0, sin(_t * 6.0)) if treat and gained > 0 else 0.0)

func _spawn_plus() -> void:
	var l := Label3D.new()
	l.text = "+"
	l.font_size = 96
	l.pixel_size = 0.004
	l.outline_size = 14
	l.outline_modulate = Color(0.05, 0.25, 0.1, 0.9)
	l.modulate = Color(0.55, 1.0, 0.7, 0.95)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	var from := Vector3(randf_range(-0.1, 1.5), 0.85, randf_range(0.0, 0.5))
	_root3d.add_child(l)
	l.position = from
	l.scale = Vector3.ONE * randf_range(0.7, 1.4)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", from.y + randf_range(0.7, 1.1), 1.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:x", from.x + randf_range(-0.2, 0.2), 1.1)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)
