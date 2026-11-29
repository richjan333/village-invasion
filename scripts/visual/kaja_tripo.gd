extends Node
# Bridges the existing procedural pivots to Tripo's skinned humanoid.
# The original hero GLB remains the source of the two interchangeable weapons.
const BODY_SCENE: PackedScene = preload("res://assets/tripo/kaja_rig.glb")
const SKIN_SHADER: Shader = preload("res://shaders/visual/tripo_character.gdshader")
var model: Node3D
var skeleton: Skeleton3D
var to_model := Transform3D.IDENTITY
var legs: Array = []
var arms: Array = []
var driven: Array[int] = []
var spine: Array[int] = []      # Spine_0, Spine_1, chest (Tripo calls it Head_0: the clavicles hang on it)
var neck: Array[int] = []       # Head_1 (neck), Head_2 (head)
var clavicles: Array[int] = []
var gun_base := Vector3.ZERO
var _near_rest := Vector3.ZERO
var reload_prop := false

static func attach(root: Node3D) -> void:
	var body := BODY_SCENE.instantiate() as Node3D
	if body == null:
		return
	# Keep gameplay controls, replacing all original character geometry.
	for child in root.get_children():
		if child.name in ["LegL", "LegR", "ArmB"]:
			for part in child.get_children():
				part.free()
		elif child.name == "GunPivot":
			for part in child.get_children():
				if part.name != "WeaponSocket":
					part.free()
			var socket := child.get_node("WeaponSocket")
			for name_of_hand in ["Flintlock/HandNear", "Flintlock/HandSupport", "CarbineHands/CarbineHandNear", "CarbineHands/CarbineHandSupport"]:
				var hand := socket.get_node_or_null(name_of_hand)
				if hand:
					hand.free()
			# Bring the stock to the near shoulder while keeping the support grip reachable.
			(child as Node3D).position.z = 0.14
			(child as Node3D).position.x = -0.01
		else:
			child.free()
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.set_meta("tripo_body", true)
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if source:
				var material := ShaderMaterial.new()
				material.shader = SKIN_SHADER
				material.set_shader_parameter("albedo_tex", source.albedo_texture)
				material.set_shader_parameter("base_color", source.albedo_color)
				material.set_shader_parameter("normal_tex", source.normal_texture)
				material.set_shader_parameter("use_normal", source.normal_enabled and source.normal_texture != null)
				material.set_shader_parameter("roughness_tex", source.roughness_texture)
				material.set_shader_parameter("use_roughness", source.roughness_texture != null)
				material.set_shader_parameter("roughness_value", source.roughness)
				# Tripo models must be matte: the baked ORM map made the skin metallic (metal 1.0), so no metal and a high roughness floor (the rim light stays)
				material.set_shader_parameter("metallic_value", 0.0)
				material.set_shader_parameter("use_metallic", false)
				material.set_shader_parameter("min_roughness", 0.75)
				material.set_shader_parameter("specular_amount", 0.2)
				mesh.set_surface_override_material(surface, material)
	body.name = "TripoBody"
	root.add_child(body)
	for pname in ["LegL", "LegR"]:
		var proxy := root.get_node(pname) as Node3D
		var knee := Skeleton3D.new()
		knee.name = "KneeControl"
		knee.add_bone("thigh")
		knee.add_bone("shin")
		knee.set_bone_parent(1, 0)
		proxy.add_child(knee)
		proxy.set_meta("knee_skel", knee)
	var driver := load("res://scripts/visual/kaja_tripo.gd").new() as Node
	driver.name = "TripoPose"
	root.add_child(driver)
	root.set_meta("tripo_character", true)

func _ready() -> void:
	model = get_parent() as Node3D
	# Imported glTF roots vary; find the actual Skeleton3D by type.
	for node in model.get_node("TripoBody").find_children("*", "Skeleton3D", true, false):
		skeleton = node as Skeleton3D
		break
	if skeleton == null:
		push_error("Tripo Kaja is missing a skeleton")
		set_process(false)
		return
	var cursor: Node = skeleton
	while cursor != model:
		if cursor is Node3D:
			to_model = (cursor as Node3D).transform * to_model
		cursor = cursor.get_parent()
	for side in ["Left", "Right"]:
		var thigh := _bone(side + "UpLeg")
		var shin := _bone(side + "Leg")
		var upper := _bone(side + "Arm")
		var lower := _bone(side + "ForeArm")
		var hand := _bone(side + "Hand")
		if mini(mini(thigh, shin), mini(upper, mini(lower, hand))) < 0:
			push_error("Tripo Kaja has an unsupported humanoid skeleton")
			set_process(false)
			return
		legs.append({"thigh": thigh, "shin": shin, "z": (to_model * skeleton.get_bone_global_rest(thigh).origin).z})
		var fingers: Array[int] = []
		_collect_fingers(hand, fingers)
		arms.append({"upper": upper, "lower": lower, "hand": hand, "fingers": fingers, "z": (to_model * skeleton.get_bone_global_rest(upper).origin).z})
		driven.append_array(fingers)
		driven.append_array([thigh, shin, upper, lower, hand])
	legs.sort_custom(func(a, b): return a.z > b.z)
	arms.sort_custom(func(a, b): return a.z > b.z)
	# The upper body (HeroUpperBody) bends these; a rig without them keeps a rigid torso.
	for label in ["spine_0", "spine_1", "head_0"]:
		var b := _named(label)
		if b >= 0:
			spine.append(b)
	for label in ["head_1", "head_2"]:
		var b := _named(label)
		if b >= 0:
			neck.append(b)
	for arm in arms:
		var c := skeleton.get_bone_parent(arm.upper)
		if c >= 0 and not c in spine:
			clavicles.append(c)
	driven.append_array(spine)
	driven.append_array(neck)
	driven.append_array(clavicles)
	gun_base = (model.get_node("GunPivot") as Node3D).position
	_near_rest = to_model * skeleton.get_bone_global_rest(arms[0].upper).origin
	process_priority = 50
	pose()

func _bone(suffix: String) -> int:
	# Rig v2 returns Tripo limb names even when spec=mixamo is requested.
	var aliases := {"LeftUpLeg": "1_Left_Limb_0", "RightUpLeg": "1_Right_Limb_0", "LeftLeg": "1_Left_Limb_1", "RightLeg": "1_Right_Limb_1", "LeftArm": "0_Left_Limb_0", "RightArm": "0_Right_Limb_0", "LeftForeArm": "0_Left_Limb_1", "RightForeArm": "0_Right_Limb_1", "LeftHand": "0_Left_Limb_2", "RightHand": "0_Right_Limb_2"}
	for i in skeleton.get_bone_count():
		var label := String(skeleton.get_bone_name(i)).to_lower()
		if label.ends_with(suffix.to_lower()) or label.ends_with(String(aliases[suffix]).to_lower()):
			return i
	return -1

func _named(suffix: String) -> int:
	for i in skeleton.get_bone_count():
		if String(skeleton.get_bone_name(i)).to_lower().ends_with(suffix):
			return i
	return -1

func _process(_delta: float) -> void:
	pose()

func pose() -> void:
	for bone in driven:
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
	for c in clavicles:
		skeleton.set_bone_pose_position(c, skeleton.get_bone_rest(c).origin)
	for i in 2:
		var proxy := model.get_node("LegL" if i == 0 else "LegR") as Node3D
		var knee := Rig.knee_skeleton(proxy)
		_rotate_model_axis(legs[i].thigh, proxy.rotation.z)
		if knee:
			var q := knee.get_bone_pose_rotation(1)
			_rotate_model_axis(legs[i].shin, q.get_euler().z)
	var gun := model.get_node("GunPivot") as Node3D
	var civilian := model.get_node_or_null("CivilianNearArm") as Node3D
	var up: HeroUpperBody = model.get_meta("upper_body") if model.has_meta("upper_body") else null
	if up and not spine.is_empty():
		_pose_upper(up)
		# the gun stock rides on the near shoulder: where the chest moved it, the gun goes too; recoil slides it along its own axis
		var near_now := to_model * skeleton.get_bone_global_pose(arms[0].upper).origin
		gun.position = gun_base + (near_now - _near_rest) + gun.basis.x.normalized() * up.gun_slide + up.gun_offset
	for i in 2:
		var arm: Dictionary = arms[i]
		var shoulder := to_model * skeleton.get_bone_global_rest(arm.upper).origin
		var target: Vector3
		var pl_s := Game.player as Player
		var slung_now := pl_s != null and pl_s._model == model and pl_s.slung      # C1 (Rich: "drží v domě flintu divně"): over the shoulder the hands let go of it
		if gun.visible and not slung_now:
			var e58 := gun.get_node_or_null("WeaponSocket/Carbine") as Node3D
			var carbine := e58 != null and e58.visible
			var pistol := gun.get_node_or_null("WeaponSocket/Pistol") as Node3D
			var grip := Vector3(0.29 if carbine else 0.14, -0.10 if carbine else -0.055, 0.065) if i == 0 else Vector3(0.32, -0.055, -0.12)
			if pistol != null and pistol.visible:      # held in both hands around the grip
				grip = Vector3(0.2, -0.12, 0.05) if i == 0 else Vector3(0.23, -0.13, -0.055)
			target = gun.transform * grip
			if i == 1 and up and up.reload_p >= 0.0 and up.reload_k > 0.001:
				target = target.lerp(_reload_hand(up.reload_p, gun, grip, carbine, pistol != null and pistol.visible), up.reload_k)
				reload_prop = true
		else:
			var swing := civilian.rotation.z if i == 0 and civilian else (model.get_node("ArmB") as Node3D).rotation.z
			var bend := up.elbow if up else 0.0
			shoulder = to_model * skeleton.get_bone_global_pose(arm.upper).origin
			bend *= 0.35 + 0.65 * clampf(swing / 0.45, 0.0, 1.0)      # the forearm folds up as the arm swings forward
			var reach := _arm_length(arm) * to_model.basis.get_scale().x * (0.94 - 0.2 * bend)
			# a chubby lad: the arms hang a touch behind and outside the belly, so the swing reads from the side
			target = shoulder + Basis(Vector3(0, 0, 1), swing - 0.12) * Vector3(0.12 * bend, -reach, 0) + Vector3(0, 0, 0.05 if i == 0 else -0.05)
			var pl_ear := Game.player as Player
			if i == 0 and pl_ear and pl_ear._model == model and pl_ear.cutscene_ear > 0.001 and not neck.is_empty():
				# C1 (Rich: "telefon drží divně"): the hand at the ear on the near side of the head, elbow out, not the arm swung up over the head
				var head := to_model * skeleton.get_bone_global_pose(neck[neck.size() - 1]).origin
				var ear := head + Vector3(0.0, 0.07, 0.13)      # beside the ear (the head bone sits at the base of the skull, the face is +x)
				target = target.lerp(ear, pl_ear.cutscene_ear)
		arm["target"] = target
		if slung_now and i == 0:      # the near hand holds the strap at the chest
			var strap := to_model * skeleton.get_bone_global_pose(arms[0].upper).origin + Vector3(0.1, -0.2, 0.06)
			target = target.lerp(strap, 0.8)
		_solve_arm(arm, to_model.affine_inverse() * target, i == 0, not gun.visible or slung_now)
		if reload_prop and i == 1:      # the fresh magazine rides in the hand that was actually reached, not at the (maybe too far) goal
			reload_prop = false
			var pl := Game.player
			if pl:
				pl.reload_hand = to_model * skeleton.get_bone_global_pose(arm.hand).origin
				pl.reload_hand_basis = gun.basis
		if gun.visible:
			_grip_hand(arm, i == 0, gun.basis)

# The support hand while reloading, in model space: fore-end -> magazine well -> pulls the old magazine -> belt -> well (slap) -> bolt -> fore-end.
# Keyframes in the gun's space (G) follow the tipped gun, the belt (M) is fixed on the hero's hip. Beats match Player.RELOAD_BEATS.
func _reload_hand(p: float, gun: Node3D, grip: Vector3, carbine: bool, pistol: bool) -> Vector3:
	var well := Vector3(0.36, -0.14, -0.1) if carbine else (Vector3(0.2, -0.17, -0.08) if pistol else Vector3(0.3, -0.07, -0.1))
	var pulled := well + Vector3(0.03, -0.2, 0.0)
	var bolt := Vector3(0.3, 0.05, -0.1) if carbine else (Vector3(0.12, 0.05, -0.08) if pistol else Vector3(0.34, 0.0, -0.1))
	var belt := Vector3(0.27, 0.76, 0.1)      # the pouch on the hip (the arm is short and the hero chubby: the hand gets as far as the reach allows)
	var gt := gun.transform
	var key: Array = [
		[0.00, gt * grip],
		[0.14, gt * well],
		[0.24, gt * well],
		[0.34, gt * pulled],
		[0.44, belt + Vector3(0.08, 0.16, 0.0)],
		[0.54, belt],
		[0.64, gt * pulled],
		[0.70, gt * well],
		[0.74, gt * (well + Vector3(0.0, 0.03, 0.0))],
		[0.80, gt * bolt],
		[0.86, gt * (bolt + Vector3(-0.08, 0.0, 0.0))],
		[0.90, gt * bolt],
		[1.00, gt * grip],
	]
	for k in range(1, key.size()):
		if p <= float(key[k][0]):
			var a: Array = key[k - 1]
			var b: Array = key[k]
			var u := (p - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001)
			return (a[1] as Vector3).lerp(b[1], smoothstep(0.0, 1.0, u))
	return gt * grip

# Spine, chest, neck and head from HeroUpperBody; each joint takes its share of the bend so the back curves instead of hinging.
func _pose_upper(up: HeroUpperBody) -> void:
	var share := [0.38, 0.32, 0.30]
	for k in spine.size():
		var s: float = share[mini(k, 2)]
		_rotate_posed(spine[k], Vector3(0, 0, 1), up.spine_pitch * s)
		_rotate_posed(spine[k], Vector3(0, 1, 0), up.spine_twist * s)
		_rotate_posed(spine[k], Vector3(1, 0, 0), up.spine_roll * s)
	for k in neck.size():
		_rotate_posed(neck[k], Vector3(0, 0, 1), up.head_pitch * 0.5)
		_rotate_posed(neck[k], Vector3(0, 1, 0), up.head_twist * 0.5)
	for c in clavicles:
		var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(c)).basis
		var lift := parent.inverse() * (to_model.basis.inverse() * Vector3(0, up.shrug, 0))
		skeleton.set_bone_pose_position(c, skeleton.get_bone_rest(c).origin + lift)

# Rotates a bone about a model-space axis through its current (posed) frame, so stacked joints add up.
func _rotate_posed(bone: int, axis: Vector3, angle: float) -> void:
	if absf(angle) < 1e-5:
		return
	var g := skeleton.get_bone_global_pose(bone).basis
	var a := (to_model.basis.inverse() * axis).normalized()
	var desired := Basis(a, angle) * g
	var p := skeleton.get_bone_parent(bone)
	var parent := skeleton.get_bone_global_pose(p).basis if p >= 0 else Basis.IDENTITY
	skeleton.set_bone_pose_rotation(bone, (parent.inverse() * desired).orthonormalized().get_rotation_quaternion())

func _rotate_model_axis(bone: int, angle: float) -> void:
	var rest := skeleton.get_bone_global_rest(bone)
	var axis := rest.basis.inverse() * to_model.basis.inverse() * Vector3(0, 0, 1)
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * Quaternion(axis.normalized(), angle))

func _arm_length(arm: Dictionary) -> float:
	var a := skeleton.get_bone_global_rest(arm.upper).origin
	var b := skeleton.get_bone_global_rest(arm.lower).origin
	var c := skeleton.get_bone_global_rest(arm.hand).origin
	return a.distance_to(b) + b.distance_to(c)

func _solve_arm(arm: Dictionary, target: Vector3, near: bool, free := false) -> void:
	var a := skeleton.get_bone_global_pose(arm.upper).origin
	var b := skeleton.get_bone_global_pose(arm.lower).origin
	var c := skeleton.get_bone_global_pose(arm.hand).origin
	var upper_len := a.distance_to(b)
	var lower_len := b.distance_to(c)
	var direction := (target - a).normalized()
	var distance := clampf(a.distance_to(target), absf(upper_len - lower_len) + 0.001, upper_len + lower_len - 0.001)
	var down := (to_model.basis.inverse() * Vector3(-0.1, -1, 1.5 if near else -1.0)).normalized()
	if free:
		down = (to_model.basis.inverse() * Vector3(-1.0, -0.2, 0.25 if near else -0.25)).normalized()      # hanging arms: elbows bend backwards
		var pl := Game.player as Player
		if near and pl and pl._model == model and pl.cutscene_ear > 0.001:      # the hand at the ear: the elbow out to the front and the side, not behind the back
			down = down.lerp((to_model.basis.inverse() * Vector3(0.5, -1.0, 0.5)).normalized(), pl.cutscene_ear).normalized()
	var bend := down - direction * down.dot(direction)
	if bend.length_squared() < 0.001:
		bend = to_model.basis.inverse() * Vector3(-1, 0, 0)
	bend = bend.normalized()
	var along := (upper_len * upper_len - lower_len * lower_len + distance * distance) / (2.0 * distance)
	var height := sqrt(maxf(upper_len * upper_len - along * along, 0.0))
	var elbow := a + direction * along + bend * height
	_aim_bone(arm.upper, arm.lower, elbow)
	_aim_bone(arm.lower, arm.hand, a + direction * distance)

func _aim_bone(bone: int, end: int, target: Vector3) -> void:
	var pose_now := skeleton.get_bone_global_pose(bone)
	var current := (skeleton.get_bone_global_pose(end).origin - pose_now.origin).normalized()
	var wanted := (target - pose_now.origin).normalized()
	var desired := Basis(Quaternion(current, wanted)) * pose_now.basis
	var parent := skeleton.get_bone_parent(bone)
	var parent_basis := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var local := parent_basis.inverse() * desired
	skeleton.set_bone_pose_rotation(bone, local.orthonormalized().get_rotation_quaternion())

func _collect_fingers(bone: int, result: Array[int]) -> void:
	for child in skeleton.get_bone_children(bone):
		result.append(child)
		_collect_fingers(child, result)

func _grip_hand(arm: Dictionary, near: bool, weapon_basis: Basis) -> void:
	# A full palm frame fixes wrist roll; pointing the fingers alone leaves it
	# unconstrained. The near palm faces the stock, the far palm cups its underside.
	var frame := to_model.basis.orthonormalized()
	var palm_frame := Basis(Vector3(1, 0, 0), PI / 2.0) if near else Basis(Vector3(1, 0, 0), PI)
	if near:
		palm_frame = Basis(Vector3(0, 0, 1), PI) * palm_frame
	var rest := skeleton.get_bone_global_rest(arm.hand)
	var desired := frame.inverse() * weapon_basis * palm_frame * frame * rest.basis
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(arm.hand)).basis
	skeleton.set_bone_pose_rotation(arm.hand, (parent.inverse() * desired).orthonormalized().get_rotation_quaternion())
	for finger in arm.fingers:
		var base: int = finger
		while skeleton.get_bone_parent(base) != arm.hand:
			base = skeleton.get_bone_parent(base)
		var root_offset := frame * (skeleton.get_bone_global_rest(base).origin - rest.origin)
		var thumb := root_offset.normalized().x > 0.65
		var axis := Vector3(0, -1 if near else 1, 0) if thumb else Vector3(1 if near else -1, 0, 0)
		var local_axis := skeleton.get_bone_global_rest(finger).basis.inverse() * frame.inverse() * axis
		var curl := 0.55 if thumb else (0.95 if base == finger else 0.85)
		var local_rest := skeleton.get_bone_rest(finger).basis.get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(finger, local_rest * Quaternion(local_axis.normalized(), curl))
