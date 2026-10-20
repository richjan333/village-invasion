extends Node3D
# Check and render a Tripo neighbour (pre-posed with its gun) driven through the real Npc API.
var failures: Array[String] = []
var shot_dir := ""
var model_name := "villager_cap"
const HEIGHTS := {"villager_cap": 1.72, "villager_m3": 1.75, "villager_scarf": 1.55, "villager_f2": 1.63, "villager_f3": 1.67, "villager_old": 1.59}

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shotdir="):
			shot_dir = arg.trim_prefix("--shotdir=")
		elif arg.begins_with("--model="):
			model_name = arg.trim_prefix("--model=")
	Env.build(self)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	ground.mesh = plane
	ground.material_override = Art.toon(Color("686568"), Color.BLACK, 0.0, false)
	add_child(ground)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.1, 4.8)
	add_child(camera)
	camera.look_at(Vector3(0.1, 0.9, 0))
	camera.fov = 34
	camera.current = true
	var npc := Npc.new()
	npc.setup(model_name, model_name != "villager_old", "stand", 1)
	add_child(npc)
	npc.set_physics_process(false)
	var model: Node3D = npc.get_child(0)
	check(model.has_meta("tripo_character"), "Generated body not selected by Art.model")
	if not model.has_meta("tripo_character"):
		get_tree().quit(1)
		return
	for pivot in ["Upper", "LegL", "LegR", "GunPivot", "ArmB"]:
		check(model.get_node_or_null(pivot) != null, "Missing pivot " + pivot)
	var upper := model.get_node("Upper") as Node3D
	var gun := model.get_node("GunPivot") as Node3D
	var leg_l := model.get_node("LegL") as Node3D
	var leg_r := model.get_node("LegR") as Node3D
	check(Rig.knee_skeleton(leg_l) != null and Rig.knee_skeleton(leg_r) != null, "Legs have no knee skeleton")
	var box := AABB()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		box = box.merge(model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()) if box.size != Vector3.ZERO else model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
	check(absf(box.size.y - float(HEIGHTS.get(model_name, 1.7))) < 0.05 and absf(box.position.y) < 0.03, "Height or feet position off: %s" % box)
	await snapshot("stand")
	gun.rotation.z = 0.5
	await get_tree().process_frame
	await get_tree().process_frame
	check(absf(upper.rotation.z) > 0.05, "Aim does not tilt the torso")
	await snapshot("aim_up")
	gun.rotation.z = -1.15
	await get_tree().process_frame
	await snapshot("reload_down")
	gun.rotation.z = 0.0
	leg_l.rotation.z = 0.5
	Rig.set_knee(leg_l, 0.9)
	leg_r.rotation.z = -0.5
	await get_tree().process_frame
	await snapshot("walk")
	leg_l.rotation.z = 0.0
	leg_r.rotation.z = 0.0
	Rig.set_knee(leg_l, 0.0)
	camera.position = Vector3(3.6, 1.4, 3.2)
	camera.look_at(Vector3(0.1, 0.9, 0))
	await snapshot("three_quarter")
	camera.position = Vector3(-3.4, 1.4, -3.4)
	camera.look_at(Vector3(0.1, 0.9, 0))
	await snapshot("far_side")
	camera.position = Vector3(4.8, 1.2, 0.2)
	camera.look_at(Vector3(0.0, 0.9, 0))
	await snapshot("front")
	print("VILLAGER_TRIPO_TEST ", "PASS" if failures.is_empty() else "FAIL")
	get_tree().quit(0 if failures.is_empty() else 1)

func snapshot(label: String) -> void:
	if shot_dir.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(shot_dir)
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(label + ".png"))
