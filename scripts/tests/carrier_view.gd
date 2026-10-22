extends Node3D
# Side-on contact sheet of a barricade carrier: godot --path . scenes/tests/carrier_view.tscn -- --model=villager_cap --kind=beam --speed=1.6 --shotdir=DIR
var model_name := "villager_cap"
var kind := "beam"
var speed := 1.62
var shot_dir := ""
var frames_to_shoot := [2, 4]
var still := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shotdir="): shot_dir = arg.trim_prefix("--shotdir=")
		elif arg.begins_with("--model="): model_name = arg.trim_prefix("--model=")
		elif arg == "--still": still = true
		elif arg.begins_with("--kind="): kind = arg.trim_prefix("--kind=")
		elif arg.begins_with("--speed="): speed = float(arg.trim_prefix("--speed="))
	Env.build(self)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = Art.toon(Color("686568"), Color.BLACK, 0.0, false)
	add_child(ground)
	var site := BarricadeSite.new()
	var c := Node3D.new()
	add_child(c)
	var model := Art.model(model_name + "_tuck")
	c.add_child(model)
	var junk := site._make_piece(kind)
	junk.scale *= 0.8
	model.add_child(junk)
	site._hide_carrier_props(model)
	var loco := Locomotion.new(model, "hauler")
	var pose := CarrierPose.new(model, junk, kind)
	if still: pose.motion = 0.0
	var camera := Camera3D.new()
	camera.fov = 30
	add_child(camera)
	camera.current = true
	var t := 0.0
	var shot := 0
	for frame in 150:
		pose.apply(1.0 / 60, loco, speed)
		t += 1.0 / 60
		c.position.x = speed * t
		camera.position = Vector3(c.position.x + 1.0, 1.0, 6.5)
		camera.look_at(Vector3(c.position.x + 1.0, 0.9, 0))
		if frame >= 30 and frame % 15 == 0 and shot in frames_to_shoot:
			await RenderingServer.frame_post_draw
			if shot_dir != "":
				get_viewport().get_texture().get_image().save_png("%s/%s-%s-%02d.png" % [shot_dir, model_name, kind, shot])
		if frame >= 30 and frame % 15 == 0: shot += 1
	get_tree().quit()
