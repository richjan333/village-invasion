extends Node3D
# Functional and visual check of the generated hero through the real Player API.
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
	plane.size = Vector2(30, 30)
	ground.mesh = plane
	ground.material_override = Art.toon(Color("686568"), Color.BLACK, 0.0, false)
	add_child(ground)
	var camera := Camera3D.new()
	camera.position = Vector3(3.0, 1.8, 3.6)
	add_child(camera)
	camera.look_at(Vector3(0.18, 0.95, 0))
	camera.fov = 34
	camera.current = true
	var player := Player.new()
	add_child(player)
	player.set_physics_process(false)
	var model := player.get_node("HeroCodex") as Node3D
	check(model != null and model.has_meta("tripo_character"), "Generated body not selected by Art.model")
	if model == null or not model.has_meta("tripo_character"):
		get_tree().quit(1)
		return
	var driver := model.get_node("TripoPose")
	check(driver.skeleton != null and driver.driven.size() >= 10, "Humanoid bone mapping incomplete")
	if driver.driven.size() < 10:
		get_tree().quit(1)
		return
	var body := model.get_node("TripoBody")
	check(body.find_children("*", "MeshInstance3D", true, false).size() == 1, "Expected one skinned Tripo body")
	check(model.get_node_or_null("Static_body_head_details") == null, "Original body still visible")
	check(model.get_node_or_null("GunPivot/WeaponSocket/Flintlock/HandNear") == null, "Old hands were not removed")
	for limb in driver.legs:
		var bone: int = limb.thigh
		var delta_pose: Quaternion = driver.skeleton.get_bone_rest(bone).basis.get_rotation_quaternion().inverse() * driver.skeleton.get_bone_pose_rotation(bone)
		check(delta_pose.get_angle() < 0.01, "Neutral stance changes the thigh bind pose")
	var neutral_arm: Quaternion = driver.skeleton.get_bone_pose_rotation(driver.arms[0].upper)
	check_grips(driver)
	await snapshot("armed")
	var camera_pose := camera.transform
	camera.position = Vector3(2.8, 1.8, -3.7)
	camera.look_at(Vector3(0.18, 1.0, 0))
	await snapshot("armed_far")
	camera.position = Vector3(4.6, 1.7, 0.7)
	camera.look_at(Vector3(0.18, 1.0, 0))
	await snapshot("armed_front")
	camera.transform = camera_pose
	var leg := model.get_node("LegL") as Node3D
	leg.rotation.z = 0.65
	Rig.set_knee(leg, 0.9)
	driver.pose()
	var thigh: int = driver.legs[0].thigh
	check((driver.skeleton.get_bone_rest(thigh).basis.get_rotation_quaternion().inverse() * driver.skeleton.get_bone_pose_rotation(thigh)).get_angle() > 0.5, "Walk does not drive generated thigh")
	var shin: int = driver.legs[0].shin
	check((driver.skeleton.get_bone_rest(shin).basis.get_rotation_quaternion().inverse() * driver.skeleton.get_bone_pose_rotation(shin)).get_angle() > 0.7, "Knee flexion does not reach generated skeleton")
	await snapshot("walk")
	leg.rotation.z = 0.0
	Rig.set_knee(leg, 0.0)
	var gun := model.get_node("GunPivot") as Node3D
	gun.rotation.z = 0.45
	driver.pose()
	check((neutral_arm.inverse() * driver.skeleton.get_bone_pose_rotation(driver.arms[0].upper)).get_angle() > 0.05, "Aim does not pose arm")
	check_grips(driver)
	await snapshot("aim")
	player.set_gun(false)
	driver.pose()
	check(not gun.visible and model.get_node("CivilianNearArm").visible, "Civilian mode fails")
	for arm in driver.arms:
		for finger in arm.fingers:
			var rotation: Quaternion = driver.skeleton.get_bone_pose_rotation(finger)
			var rest_rotation: Quaternion = driver.skeleton.get_bone_rest(finger).basis.get_rotation_quaternion()
			check((rest_rotation.inverse() * rotation).get_angle() < 0.01, "Civilian fingers stay clenched")
	await snapshot("civilian")
	player.set_gun(true)
	player.equip_weapon("e58")
	gun.rotation.z = 0.0
	driver.pose()
	check(gun.get_node("WeaponSocket/Carbine").visible, "Carbine is missing")
	check(not gun.get_node("WeaponSocket/Flintlock").visible, "Both weapons are visible")
	check_grips(driver)
	await snapshot("carbine")
	player.equip_weapon("flintlock")
	check(gun.get_node("WeaponSocket/Flintlock").visible, "Cannot switch back to flintlock")
	Art.set_flash(model, 1.0)
	Art.set_flash(model, 0.0)
	print("KAJA_TRIPO_TEST ", "PASS" if failures.is_empty() else "FAIL", ": skinned body, bone mapping, walk, knee, aim, grip reach, finger curl and release, civilian, weapons, hit flash")
	get_tree().quit(0 if failures.is_empty() else 1)

func snapshot(label: String) -> void:
	if shot_dir.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(shot_dir)
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(label + ".png"))

func check_grips(driver: Node) -> void:
	for arm in driver.arms:
		var wrist: Vector3 = driver.to_model * driver.skeleton.get_bone_global_pose(arm.hand).origin
		check(wrist.distance_to(arm.target) < 0.015, "Weapon grip lies beyond arm reach")
		check(not arm.fingers.is_empty(), "Hand has no finger bones")
		for finger in arm.fingers:
			var delta_rotation: Quaternion = driver.skeleton.get_bone_rest(finger).basis.get_rotation_quaternion().inverse() * driver.skeleton.get_bone_pose_rotation(finger)
			check(delta_rotation.get_angle() > 0.4, "Weapon fingers remain open in T-pose")
