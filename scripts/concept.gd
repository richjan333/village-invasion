extends Node3D
# Development-only: character style study. One lineup of the cast rendered in a chosen look.
#   godot --path . res://scenes/concept.tscn -- --style=toon|comic|pixel|clay|lowpoly|painterly --shot=out.png

const CAST := [["kaja", "Kája"], ["milan", "strejda Milan"], ["soused", "soused"], ["sousedka", "sousedka"], ["vetrelec", "vetřelec"]]
const STYLES := {
	"toon": ["B · Poloreálná 80s karikatura", "měkké stínování ve třech pásmech, tmavý obrys – blízko dnešního vzhledu hry"],
	"comic": ["C · Ploché komiksové kreslení", "dva tóny, tlustý inkoustový obrys, žádné detaily textur – jako český animák / komiks"],
	"pixel": ["D · Pixel-art", "hrubé pixely, omezená paleta, dithering – retro, ale ztrácí se detail obličeje"],
	"clay": ["E · Plastelína / stop-motion", "matný měkký povrch, vtlačený otisk prstů, bez obrysu – hřejivý, ruční dojem"],
	"lowpoly": ["F · Low-poly fasetovaný", "ostré plošky, žádné vyhlazení – moderní, čistý, graficky sevřený"],
	"painterly": ["G · Malířský (gouache)", "plochy barev jako tahy štětce, měkké přechody – působí jako ilustrace"],
}

func _arg(prefix: String, def := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return def

func _ready() -> void:
	var style := _arg("--style=", "toon")
	var shot := _arg("--shot=", "")
	Env.build(self)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 40)
	ground.mesh = pl
	ground.material_override = Art.toon(Color(0.42, 0.30, 0.34), Color.BLACK, 0.0, false)
	ground.position = Vector3(0, 0, -5)
	add_child(ground)
	var i := 0
	for c in CAST:
		var path := "res://assets/concepts/%s%s.glb" % [c[0], "_flat" if style == "lowpoly" else ""]
		var inst := (load(path) as PackedScene).instantiate() as Node3D
		if inst.get_child_count() == 1 and inst.get_child(0) is Node3D:
			var inner := inst.get_child(0) as Node3D
			inst.remove_child(inner)
			inst.free()
			inst = inner
		inst.position = Vector3((i - 2) * 1.8, 0.0, 0.0)
		inst.rotation_degrees.y = -18.0 if i < 3 else 18.0
		_style(inst, style)
		add_child(inst)
		var lb := Label3D.new()
		lb.text = c[1]
		lb.font_size = 56
		lb.pixel_size = 0.0045
		lb.position = Vector3((i - 2) * 1.8, -0.18, 0.4)
		lb.modulate = Color(1, 0.95, 0.85)
		lb.outline_modulate = Color(0.1, 0.05, 0.12)
		lb.outline_size = 10
		add_child(lb)
		i += 1
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.05, 10.5)
	cam.rotation_degrees.x = -2.0
	var cp := _arg("--cam=", "")
	if cp != "":
		var v := cp.split(",")
		cam.position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		cam.fov = float(v[3])
		cam.rotation_degrees.x = 0.0
	add_child(cam)
	cam.current = true
	var post_mode := 1 if style == "pixel" else (2 if style == "painterly" else 0)
	if post_mode > 0:
		var cl := CanvasLayer.new()
		cl.layer = 5
		var cr := ColorRect.new()
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/concept_post.gdshader")
		sm.set_shader_parameter("mode", post_mode)
		cr.material = sm
		cl.add_child(cr)
		add_child(cl)
	var ui := CanvasLayer.new()
	ui.layer = 8
	var info: Array = STYLES.get(style, [style, ""])
	var t := Label.new()
	t.text = info[0]
	t.add_theme_font_size_override("font_size", 38)
	t.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	t.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.12))
	t.add_theme_constant_override("outline_size", 8)
	t.position = Vector2(40, 24)
	ui.add_child(t)
	var d := Label.new()
	d.text = info[1]
	d.add_theme_font_size_override("font_size", 20)
	d.add_theme_color_override("font_color", Color(0.95, 0.88, 0.8))
	d.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.12))
	d.add_theme_constant_override("outline_size", 6)
	d.position = Vector2(42, 76)
	ui.add_child(d)
	add_child(ui)
	if shot != "":
		await get_tree().create_timer(1.8).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()

func _style(root: Node, style: String) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			if not (src is StandardMaterial3D):
				continue
			var sm := src as StandardMaterial3D
			var col := sm.albedo_color
			var em := sm.emission if sm.emission_enabled else Color.BLACK
			var en := sm.emission_energy_multiplier if sm.emission_enabled else 0.0
			var m: Material
			var small := false
			for pre in ["eye", "iris", "pupil", "brow", "lips", "dot", "stache", "bridge", "temple", "wkbtn", "nub", "alieneye"]:
				if String(mi.name).begins_with(pre):
					small = true
			match style:
				"toon", "pixel":
					m = Art.toon(col, em, en, en < 0.5 and not small)
				"comic":
					var cm := ShaderMaterial.new()
					cm.shader = load("res://shaders/comic.gdshader")
					cm.set_shader_parameter("albedo", col.lightened(0.04))
					cm.set_shader_parameter("emission_color", Vector3(em.r, em.g, em.b))
					cm.set_shader_parameter("emission_energy", en)
					if en < 0.5 and not small:
						var om := ShaderMaterial.new()
						om.shader = load("res://shaders/outline.gdshader")
						om.set_shader_parameter("width", 0.006)
						om.set_shader_parameter("color", Color(0.04, 0.03, 0.05))
						cm.next_pass = om
					m = cm
				"clay":
					var st := StandardMaterial3D.new()
					st.albedo_color = col.lerp(Color(0.8, 0.75, 0.7), 0.12)
					st.roughness = 0.92
					st.emission_enabled = en > 0.0
					st.emission = em
					st.emission_energy_multiplier = en
					var nt := NoiseTexture2D.new()
					nt.noise = FastNoiseLite.new()
					(nt.noise as FastNoiseLite).frequency = 0.05
					nt.as_normal_map = true
					nt.bump_strength = 4.0
					nt.width = 256
					nt.height = 256
					st.normal_enabled = true
					st.normal_texture = nt
					st.normal_scale = 0.7
					st.uv1_triplanar = true
					st.uv1_scale = Vector3(1.4, 1.4, 1.4)
					m = st
				"lowpoly":
					var lp := StandardMaterial3D.new()
					lp.albedo_color = col
					lp.roughness = 0.85
					lp.emission_enabled = en > 0.0
					lp.emission = em
					lp.emission_energy_multiplier = en
					m = lp
				_:  # painterly
					m = Art.toon(col, em, en, false)
			mi.set_surface_override_material(s, m)
	for ch in root.get_children():
		_style(ch, style)
