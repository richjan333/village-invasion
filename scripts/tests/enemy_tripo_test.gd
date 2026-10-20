extends Node3D
# Tripo aliens through the real Enemy class: build, move a little, die.
var failures: Array[String] = []
var shot_dir := ""

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shotdir="):
			shot_dir = arg.trim_prefix("--shotdir=")
	Env.build(self)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = Art.toon(Color("686568"), Color.BLACK, 0.0, false)
	add_child(ground)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.4, 12)
	add_child(camera)
	camera.look_at(Vector3(0, 1.0, 0))
	camera.fov = 40
	camera.current = true
	var kinds := ["runner", "heavy", "drone", "rider", "burrower"]
	var list: Array[Enemy] = []
	for i in kinds.size():
		var e := Enemy.new()
		e.setup(kinds[i])
		e.position = Vector3(-6.0 + 3.0 * i, 0.0 if kinds[i] != "drone" else 1.5, 0)
		add_child(e)
		e.set_physics_process(false)
		list.append(e)
	await get_tree().process_frame
	for e in list:
		var model := e.get_child(e.get_child_count() - 1)
		check(e._model != null and e._model.get_child_count() > 0, "%s has no model" % e.kind)
		check(not (e.kind in ["runner", "heavy"]) or (e._leg_l != null and e._leg_r != null), "%s has no leg pivots" % e.kind)
		check(e.kind != "drone" or e._spin != null, "drone has no rotor pivot")
		check(e.kind != "rider" or e._model.find_child("Wheel", true, false) != null, "rider has no Wheel pivot")
		check(e.kind != "burrower" or e._model.find_child("Drill", true, false) != null, "burrower has no Drill pivot")
	await snapshot("stand")
	# walk: swing the legs the way Locomotion does
	for e in list:
		if e._leg_l:
			e._leg_l.rotation.z = 0.6
			e._leg_r.rotation.z = -0.6
			if e.kind != "heavy":
				Rig.set_knee(e._leg_l, 0.9)
		if e._spin:
			e._spin.rotation.y = 1.0
		var wheel := e._model.find_child("Wheel", true, false) as Node3D
		if wheel:
			wheel.rotation.z = 1.2
		var drill := e._model.find_child("Drill", true, false) as Node3D
		if drill:
			drill.rotation.y = 1.0
	await snapshot("walk")
	print("ENEMY_TRIPO_TEST ", "PASS" if failures.is_empty() else "FAIL")
	get_tree().quit(0 if failures.is_empty() else 1)

func snapshot(label: String) -> void:
	if shot_dir == "":
		return
	DirAccess.make_dir_recursive_absolute(shot_dir)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(label + ".png"))
