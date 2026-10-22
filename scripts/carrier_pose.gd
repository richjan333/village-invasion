class_name CarrierPose
extends RefCounted
# Read hand positions from the imported skin surfaces, rather than assuming
# every villager shares the same reach or that an object's origin is a grip.
var model: Node3D
var junk: Node3D
var kind: String
var arms: Array[Dictionary] = []
var grips: Array[Vector3] = []
var holding := true
var hold_amount := 1.0
var released_targets := {}
var wheel: Node3D
var upper: Node3D
var junk_base := Vector3.ZERO
var _sway := 0.0
var motion := 1.0      # 0 turns the torso motion off (test viewer)
func _init(body: Node3D, load_: Node3D, type_: String) -> void:
	model = body
	junk = load_
	kind = type_
	for name_ in ["GunPivot", "ArmB", "ArmL", "ArmR"]:
		var arm := model.get_node_or_null(name_) as Node3D
		if arm == null: continue
		var points := PackedVector3Array()
		for mesh: MeshInstance3D in arm.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(surface)
				if material == null or not "skin" in material.resource_name.to_lower(): continue
				var local := arm.global_transform.affine_inverse() * mesh.global_transform
				for vertex in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]: points.append(local * vertex)
		if points.is_empty(): continue
		var bounds := AABB(points[0], Vector3.ZERO)
		for point in points: bounds = bounds.expand(point)
		arms.append({"node": arm, "hand": bounds.get_center(), "side": signf(arm.position.z)})
	upper = model.get_node_or_null("Upper") as Node3D
	_configure_load()
	junk_base = junk.position
func _configure_load() -> void:
	var shoulder := 0.0
	for arm in arms: shoulder += arm.node.position.y
	shoulder /= maxf(1, arms.size())
	var center := Vector3(.48, shoulder-.20, 0)
	if model.has_meta("carry_anchor"):      # pre-posed Tripo body: hands (and so the load) are where the mesh puts them
		center = model.get_meta("carry_anchor")
	var a := Vector3(-.30, .02, 0)
	var b := Vector3(.30, .02, 0)
	junk.rotation = Vector3(0, PI/2, 0)
	match kind:
		"door", "mattress":
			junk.rotation = Vector3(0,0,PI/2)
			a = Vector3(0,.04,-.28); b = Vector3(0,.04,.28)
		"bike":
			a = Vector3(-.20,.84,0); b = Vector3(.42,.82,0)
		"wire":
			junk.rotation = Vector3.ZERO
			a = Vector3(-.25,.16,-.28); b = Vector3(-.25,.16,.28)
		"tire":
			a = Vector3(-.22,.14,0); b = Vector3(.22,.14,0)
		"ladder":
			a = Vector3(-.30,.03,-.22); b = Vector3(.30,.03,-.22)
		"chair":
			a = Vector3(-.15,.43,-.18); b = Vector3(.15,.43,-.18)
		"gnome":
			junk.rotation = Vector3.ZERO
			a = Vector3(0,.04,-.10); b = Vector3(0,.04,.10)
		"bucket":
			junk.rotation = Vector3.ZERO
			a = Vector3(0,.62,0); b = a
			if not model.has_meta("carry_anchor"): center = Vector3(.38,shoulder-.27,.28)      # tucked Tripo body: the bucket hangs from the clasped fists
		"barrow":
			junk.rotation = Vector3(0,0,-.42)
			a = Vector3(-.98,.62,-.25); b = Vector3(-.98,.62,.25)
			center = Vector3(.45,.76,0)
			wheel = junk.find_child("wheel",true,false) as Node3D
	junk.position = center - junk.basis * (a+b)*.5
	grips.assign([a,b])
	for arm in arms:
		arm["grip"] = 0 if ((junk.transform*a).z > (junk.transform*b).z) == (arm.side > 0) else 1
func apply(delta: float, loco: Locomotion, speed: float, bend := 0.0) -> void:
	loco.update(delta, speed, true, 0, bend*.62)
	if bend > 0:
		for side in 2:
			loco.thigh[side] = lerpf(loco.thigh[side],1.15,bend)
			loco.flex[side] = lerpf(loco.flex[side],2.30,bend)
		loco.body_y = lerpf(loco.body_y,loco.leg_len*(cos(1.15)-1.0),bend)
	loco.apply(1.0)
	# Bend at the hips, not at the ankles; the walking solver owns the knees.
	var hip := Vector3(0,loco.leg_len,0)
	var torso_angle := loco.lean + bend*.95
	for leg in [loco.leg_l,loco.leg_r]:
		if leg: leg.rotation.z += torso_angle
	var basis_ := Basis(Vector3.BACK, -torso_angle)
	model.transform = Transform3D(basis_, Vector3(0,loco.body_y,0)+hip-basis_*hip)
	hold_amount = move_toward(hold_amount, 1.0 if holding else 0.0, delta*4.0)
	_body_motion(delta, loco.phase, speed, bend)
	if kind == "barrow" and holding and is_instance_valid(junk) and bend == 0:
		# The wheel stays on the pavement while the hands/body absorb steps.
		var bottom := INF
		var mesh := wheel as MeshInstance3D
		if mesh:
			for corner in 8: bottom = minf(bottom, (mesh.global_transform * mesh.get_aabb().get_endpoint(corner)).y)
			junk.global_position.y -= bottom
		if wheel and speed > 0: wheel.rotate_z(-delta*speed/.137)
	pose_arms(loco.phase, speed)
# The body is one rigid mesh with moving legs, so the life comes from the torso: it twists against the stride, rolls onto the leg that carries the weight
# and the load bobs a little behind the steps. It fades in with the speed, so a standing neighbour stays calm.
func _body_motion(delta: float, phase: float, speed: float, bend: float) -> void:
	_sway = move_toward(_sway, clampf(speed/1.6, 0.0, 1.0)*(1.0-bend)*motion, delta*5.0)
	if upper:
		var loaded := holding and is_instance_valid(junk)
		var twist := sin(TAU*phase)*(.06 if loaded else .16)*_sway
		var roll := cos(TAU*phase)*(.06 if loaded else .08)*_sway
		var pitch := (-.05 if loaded else .10)*_sway      # leaning back under the weight, forward when jogging empty
		upper.basis = Basis.from_euler(Vector3(roll, twist, pitch))
	if holding and is_instance_valid(junk) and kind != "barrow" and bend == 0:
		junk.position = junk_base + Vector3(0, sin(TAU*phase*2.0)*.014*_sway, cos(TAU*phase)*.012*_sway)

func pose_arms(phase: float, speed: float) -> void:
	for arm in arms:
		var node: Node3D = arm.node
		var hand: Vector3 = arm.hand
		var swing := sin(TAU*phase + (0.0 if arm.side > 0 else PI)) * .14 * minf(speed/2.2, 1.0)
		var rest := node.position + Vector3(.04+swing,-hand.length()*.98,arm.side*.025)
		var target := rest
		if not holding and released_targets.has(node): target = rest.lerp(released_targets[node],hold_amount)
		if is_instance_valid(junk) and hold_amount > 0 and not (kind == "bucket" and arm.side < 0):
			var grip := junk.transform * grips[arm.grip]
			target = rest.lerp(grip, hold_amount)
		var reach := target-node.position
		var align := Basis(Quaternion(hand.normalized(),Vector3.RIGHT))
		var stretch := align.inverse()*Basis.from_scale(Vector3(reach.length()/hand.length(),1,1))*align
		node.basis = Basis(Quaternion(hand.normalized(),reach.normalized()))*stretch

func release() -> void:
	if not holding: return
	for arm in arms:
		var node: Node3D = arm.node
		released_targets[node] = node.transform * (arm.hand as Vector3)
	holding = false
	junk = null
