extends Node3D
## Isolated preview: imports Codex GLB and uses the game's actual toon materials.
## No replacement of assets/models/hero.glb is necessary.

func _ready() -> void:
	Env.build(self)
	var wrapper := (load("res://assets/models_codex/hero_codex.glb") as PackedScene).instantiate() as Node3D
	add_child(wrapper)
	var model := wrapper.get_node("HeroCodex") as Node3D
	for joint in ["LegL", "LegR", "ArmB", "GunPivot"]:
		assert(model.get_node_or_null(joint) is Node3D, "Missing joint: " + joint)
	Art._restyle(model, true, true)
	model.get_node("ArmB").rotation.z = PI / 2.0
	# Exercise the exact Godot rotation convention used by player.gd.
	var gun := model.get_node("GunPivot") as Node3D
	var support := model.get_node("ArmB") as Node3D
	for angle in [-0.5, 0.0, 0.5]:
		gun.rotation.z = angle
		support.rotation.z = angle + PI / 2.0
		assert(gun.transform.basis.is_finite() and support.transform.basis.is_finite())
	gun.rotation.z = 0.0
	support.rotation.z = PI / 2.0
	print("KAJA_GODOT_PASS: GLB loaded, pivots found, toon materials applied, aim rotations checked")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.22
	cam.position = Vector3(3, 2.7, 6)
	add_child(cam)
	cam.look_at(Vector3(0.31, 0.83, 0))
	cam.current = true
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	ground.material_override = Art.toon(Color(0.40, 0.39, 0.38), Color.BLACK, 0, false)
	ground.position.y = -0.002
	add_child(ground)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await get_tree().create_timer(2).timeout
			get_viewport().get_texture().get_image().save_png(arg.substr(7))
			get_tree().quit()
