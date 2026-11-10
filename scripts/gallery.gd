extends Node3D
# Development-only: shows one row of models side by side. `-- --row=N --shot=file.png`

const ROWS := [
	["hero", "villager_cap", "villager_scarf", "villager_old", "runner", "heavy", "drone", "crt", "boombox"],
	["crate", "crate_small", "barrel", "sandbags", "planks", "fence", "car_teal", "car_pink", "well"],
	["house_a", "house_b", "house_c", "house_d", "shop_a"],
	["pine", "oak", "lamp", "antenna", "gate", "bed", "nightstand", "wardrobe", "poster", "flintlock"],
	["car_teal", "car_pink", "car_wartburg"],
	["fridge", "kitchen", "chair", "sofa", "tvstand", "floorlamp", "desk", "bookshelf"],
	["guitar", "amp", "pizza_pile", "wallshelf", "bed", "nightstand", "wardrobe", "poster"],
	["sofa_cs", "wallunit", "bunkbed", "phonetable", "coatrack", "radio", "chandelier", "kidsdesk"],
	["poster_misha", "poster_cs", "coffeetable", "plant"],
	["house_kostka", "house_kostka2", "house_bungalow", "house_bungalow2"],
	["panelak3", "panelak3b"],
	["samoska", "posta", "kulturak", "hasicarna"],
	["trafo", "kaple", "hedge", "fence_wire", "lamp", "lamp2", "tractor", "phonebooth", "panels", "hay"],
	["kravin", "cow", "cow2"],
	["hriste", "pitch", "hrbitov"],
	["hero", "milan", "villager_cap", "villager_m3", "villager_old", "villager_scarf", "villager_f2", "villager_f3", "runner", "heavy", "drone"],
	["rock_a", "rock_b", "rock_moss", "stump", "log", "fern", "trailer", "round_bale", "windsock", "crate", "hay", "sandbags"],
	["car_teal", "car_vb", "tractor", "barrel", "milk_churn"],
	["silo", "water_tower", "combine", "cmelak", "fuel_bowser"],
	["cargo_robot", "cleaning_robot", "camera_drone", "centrifuge", "terminal", "holo_table", "stasis_pod"],
	["hedge", "hedge2", "hedge3", "fence_wire", "bush_round", "flowerbed", "gate_pillar", "trash_bin", "plant"],      # 20: hedges and fences (is one upside down?)
	["oak", "oak2", "oak3", "pine", "pine2", "fruit_tree"],      # 21: the Tripo trees
]
const GAPS := {2: 7.0, 9: 9.0, 10: 15.0, 11: 13.0, 12: 4.5, 13: 14.0, 14: 14.0, 15: 1.7, 16: 3.0, 17: 5.0, 18: 14.0, 19: 2.6, 20: 5.0, 21: 11.0}

func _ready() -> void:
	Env.build(self)
	Art.no_outline = _arg("--nooutline") != "" or OS.get_cmdline_user_args().has("--nooutline")
	var row := 0
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--row="):
			row = int(a.substr(6))
		if a.begins_with("--shot="):
			shot = a.substr(7)
	var x := 0.0
	var gap: float = GAPS.get(row, 0.0) if GAPS.has(row) else 4.2 if row == 7 else 3.2 if row >= 5 else 6.5 if row == 4 else 7.0 if row == 2 else (3.6 if row == 1 else 2.8)
	for n in ROWS[row]:
		var m := Art.model(n)
		if m:
			m.position = Vector3(x, 0, 0)
			add_child(m)
		x += gap
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(80, 30)
	ground.mesh = pl
	ground.material_override = Art.toon(Color(0.35, 0.28, 0.25), Color.BLACK, 0.0, false)
	ground.position = Vector3(x / 2, 0, 0)
	add_child(ground)
	var cam := Camera3D.new()
	var span := x
	cam.position = Vector3(span / 2 - gap / 2, 2.2 if row != 2 else 3.0, span * 0.62 + 2)
	cam.fov = 40
	var cx := _arg("--cx=")
	var dist := _arg("--dist=")
	if cx != "":
		var cy := _arg("--cy=")
		cam.position = Vector3(float(cx), float(cy) if cy != "" else 1.4, float(dist) if dist != "" else 6.0)
		var fov := _arg("--fov=")
		if fov != "":
			cam.fov = float(fov)
	if row == 4:
		cam.position = Vector3(span / 2 - gap / 2, 1.1, 9.5)
		cam.rotation_degrees.x = -3.0
	add_child(cam)
	cam.current = true
	if shot != "":
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()

func _arg(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return ""
