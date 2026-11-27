class_name RigCarrierPose
extends CarrierPose
# CarrierPose for a skinned villager (default; --no-rig-villager for the rigid parts): the rig's rest pose IS the carry pose (arms out in front, hands cupped), so
# the load sits at the hands of the skeleton and HumanRig walks the body - real steps, a twisting chest, the head looking ahead -
# instead of a rigid body with legs. Putting down: the whole body bends at the hips as before; releasing lowers the arms (carry -> 0).

var rig: HumanRig

func _init(body: Node3D, load_: Node3D, type_: String, rig_: HumanRig) -> void:
	rig = rig_
	var skel := rig.skel
	var to_model := body.global_transform.affine_inverse() * skel.global_transform if body.is_inside_tree() else skel.transform
	var hands := Vector3.ZERO
	var found := 0
	for side in ["L", "R"]:
		var i := skel.find_bone("Hand." + side)
		if i >= 0:
			hands += to_model * skel.get_bone_global_rest(i).origin
			found += 1
	if found > 0:
		body.set_meta("carry_anchor", hands / float(found) + Vector3(0.08, 0.06, 0.0))      # the load rests on the palms, a little ahead of the wrists
	super(body, load_, type_)

func apply(delta: float, loco: Locomotion, speed: float, bend := 0.0) -> void:
	loco.update(delta, speed, true, 0, bend * .62)
	hold_amount = move_toward(hold_amount, 1.0 if holding else 0.0, delta * 4.0)
	rig.carry = hold_amount
	rig.update(delta, loco)
	# bend at the hips to put the load down: the whole body tips about the hip height, the knees give a little
	var hip_y := 0.85
	var torso_angle := bend * .75
	var basis_ := Basis(Vector3.BACK, -torso_angle)
	var hip := Vector3(0, hip_y, 0)
	model.transform = Transform3D(basis_, Vector3(0, loco.body_y - bend * 0.18, 0) + hip - basis_ * hip)
	if holding and is_instance_valid(junk) and kind != "barrow" and bend == 0:
		var sway := clampf(speed / 1.6, 0.0, 1.0)
		junk.position = junk_base + Vector3(0, sin(TAU * loco.phase * 2.0) * .014 * sway, cos(TAU * loco.phase) * .012 * sway)

func pose_arms(_phase: float, _speed: float) -> void:
	pass      # the skeleton holds the load in its rest pose; release() lowers the arms through rig.carry
