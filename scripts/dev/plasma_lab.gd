extends Node3D
# Dev: the plasma bolt on a plain backdrop, for before/after screenshots and a quick look at the cost.
#   godot --path . res://scenes/dev/plasma_lab.tscn -- --shot=out.png [--bolts=N] [--bg=dark|street]
# Several bolts of both colours fly towards a wall, so the splash and the tail are in the picture. Without --shot it keeps running.
func _opt(k: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k):
			return a.substr(k.length())
	return ""

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.22) if _opt("--bg=") != "light" else Color(0.7, 0.7, 0.75)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(float(_opt("--camx=")) if _opt("--camx=") != "" else 0.0, 1.4, 6.0)
	cam.fov = 40
	add_child(cam)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.4, 6, 6)
	cs.shape = bx
	wall.add_child(cs)
	wall.position = Vector3(4.0, 2, 0)
	var front := OS.get_cmdline_user_args().has("--front")      # a wall facing the camera, the bolts fly into it (like the facade in the game)
	if front:
		bx.size = Vector3(14, 6, 0.4)
		wall.position = Vector3(0, 2, -1.8)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.5, 0.45)
	bm.material = mat
	mi.mesh = bm
	wall.add_child(mi)
	add_child(wall)
	var n := int(_opt("--bolts=")) if _opt("--bolts=") != "" else 6
	for i in n:
		var p := Projectile.new()
		p.arena = true
		p.damage = 0
		p.life = 30.0
		p.velocity = Vector3(1.2, 0.0, -3.0) if front else Vector3(3.0, 0.0, 0.0)
		if i % 3 == 2:
			p.color = Color(0.3, 0.95, 1.0)
		add_child(p)
		p.global_position = Vector3(-3.3 + (i % 3) * 1.45 + float(i / 3) * 0.3, 0.6 + 0.7 * (i % 4), 0.0)
		if front:
			p.global_position = Vector3(-1.6 + (i % 3) * 1.4, 0.7 + 0.6 * (i % 4), 0.5 - 0.5 * i)
	if OS.get_cmdline_user_args().has("--churn"):      # pooling check: many short-lived bolts, the pool must stay small and nothing may leak
		var made := 0
		var fresh := 0
		for k in 240:
			var before := Projectile._pool.size()
			var q := Projectile.make()
			if before == 0:
				fresh += 1
			q.arena = true
			q.damage = 0
			q.life = 0.5
			q.velocity = Vector3(2.0, 0.0, 0.0)
			add_child(q)
			q.global_position = Vector3(-2.0, 1.0, 0.0)
			made += 1
			await get_tree().create_timer(0.02).timeout
		await get_tree().create_timer(1.0).timeout
		print("CHURN made=", made, " newly allocated=", fresh, " pooled=", Projectile._pool.size(), " in group=", get_tree().get_nodes_in_group("projectile").size(), " lights=", LightFx._bolt_lights)
		get_tree().quit()
		return
	if _opt("--shot=") != "":
		await get_tree().create_timer(float(_opt("--delay=")) if _opt("--delay=") != "" else 0.9).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_opt("--shot="))
		get_tree().quit()
