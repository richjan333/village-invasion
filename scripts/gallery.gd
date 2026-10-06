extends Node3D
# Development-only: shows one row of models side by side. `-- --row=N --shot=file.png`

const ROWS := [
	["hero", "villager_cap", "villager_scarf", "villager_old", "runner", "heavy", "drone", "crt", "boombox"],
	["crate", "crate_small", "barrel", "sandbags", "planks", "fence", "car_teal", "car_pink", "well"],
	["house_a", "house_b", "house_c", "house_d", "shop_a"],
	["pine", "oak", "lamp", "antenna", "gate", "bed", "nightstand", "wardrobe", "poster", "flintlock"],
]

func _ready() -> void:
	Env.build(self)
	var row := 0
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--row="):
			row = int(a.substr(6))
		if a.begins_with("--shot="):
			shot = a.substr(7)
	var x := 0.0
	var gap := 7.0 if row == 2 else (3.6 if row == 1 else 2.8)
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
	add_child(cam)
	cam.current = true
	if shot != "":
		await get_tree().create_timer(1.5).timeout
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()
