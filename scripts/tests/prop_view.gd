extends Node3D
# Quick look at any Tripo prop through Art.model: godot --path . scenes/tests/prop_view.tscn -- --model=car_teal --shotdir=DIR
var model_name := "car_teal"
var shot_dir := ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shotdir="):
			shot_dir = arg.trim_prefix("--shotdir=")
		elif arg.begins_with("--model="):
			model_name = arg.trim_prefix("--model=")
	Env.build(self)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = Art.toon(Color("686568"), Color.BLACK, 0.0, false)
	add_child(ground)
	var model := Art.model(model_name, true, true)
	add_child(model)
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		var b: AABB = model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	print("PROP_VIEW ", model_name, " size ", box.size, " min ", box.position)
	var reach := maxf(box.size.x, box.size.y) * 1.5 + 2.0
	var centre := box.get_center()
	var camera := Camera3D.new()
	camera.fov = 34
	add_child(camera)
	camera.current = true
	for view in [["side", Vector3(0, 0.2, 1)], ["front34", Vector3(1, 0.35, 0.8)], ["back34", Vector3(-1, 0.35, 0.8)]]:
		camera.position = centre + (view[1] as Vector3).normalized() * reach * 1.6
		camera.look_at(centre)
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		if shot_dir != "":
			DirAccess.make_dir_recursive_absolute(shot_dir)
			get_viewport().get_texture().get_image().save_png(shot_dir.path_join("%s_%s.png" % [model_name, view[0]]))
	get_tree().quit()
