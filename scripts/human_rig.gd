class_name HumanRig
extends AlienRig
# Procedural animation of a skinned neighbour (tools/rig_villager.py, rest pose = the Tripo "carry" body with the arms bent forward).
# It rides the same Locomotion as before (thigh swing, knee flex, lean) and adds what the rigid parts could not: arms that hang and swing
# from the shoulder with a bending elbow, hips and chest that counter-rotate with the stride, a head that looks around, breathing,
# and the scripted gestures (gesture_l / gesture_r: raise an arm, e.g. waving). Rotations are about model axes (AlienRig._rot).

const HUMAN_BONES := ["Hips", "Spine1", "Spine2", "Spine3", "Neck", "Head", "Shoulder.L", "Shoulder.R", "UpperArm.L", "UpperArm.R",
	"ForeArm.L", "ForeArm.R", "Hand.L", "Hand.R", "Thigh.L", "Thigh.R", "Shin.L", "Shin.R", "Foot.L", "Foot.R"]
# the rest pose holds the arms out in front: these bring them down to hang by the sides (rad about the lateral axis)
const ARM_DOWN := -1.05
const ELBOW_DOWN := -0.75

var head_look := 0.0      # -1..1 turn of the head (the Npc's _look)
var gesture := [0.0, 0.0] # extra raise of the left / right arm (Npc.gesture_l / gesture_r, rad; + forward and up)
var carry := 0.0          # 0..1 arms back out in front (the rest pose) for holding something
var arm_down := ARM_DOWN  # how far the rest pose's arms must turn to hang (0 for a body modelled with the arms already down, like Milan)
var elbow_down := ELBOW_DOWN

static func attach_human(model: Node3D) -> HumanRig:
	var s := model.find_children("*", "Skeleton3D", true, false)
	if s.is_empty():
		return null
	var r := HumanRig.new()
	r.skel = s[0] as Skeleton3D
	r._setup(model)
	return r

func _bone_names() -> Array:
	return HUMAN_BONES

func update(delta: float, loco: Locomotion) -> void:
	if skel == null:
		return
	_t += delta
	_acc.clear()
	var top: float = float(loco.style.top)
	var sn := clampf(absf(loco._speed_s) / top, 0.0, 1.3)
	var ph: float = loco.phase
	var Z := Vector3(0, 0, 1)
	var Y := Vector3(0, 1, 0)
	var X := Vector3(1, 0, 0)
	var stride := sin(TAU * ph)
	var idle := 1.0 - clampf(sn * 3.0, 0.0, 1.0)
	_flinch = move_toward(_flinch, 0.0, delta * 3.0)
	var fk := sin(minf(_flinch, 1.0) * PI * 0.5)
	# legs from the cycle; the foot keeps flat
	for k in 2:
		var s: String = SIDES[k]
		var th: float = loco.thigh[k]
		var fl: float = loco.flex[k]
		# the carry rest pose stands with bent knees: straighten them (+0.28 on the shin) so the walk's own flex does not double it
		_rot("Thigh." + s, Z, th - 0.1)
		_rot("Shin." + s, Z, -fl * 0.85 + 0.28)
		_rot("Foot." + s, Z, fl * 0.6 - th * 0.6 - 0.18)
	# hips and chest counter-rotate with the stride, a little breathing in the chest
	_rot("Hips", Y, 0.08 * stride * sn)
	_rot("Spine1", Z, 0.1 - 0.06 * sn)      # the rest pose leans in to carry: stand up straighter, lean in again when running
	_rot("Spine2", Y, -0.12 * stride * sn)
	_rot("Spine2", Z, 0.025 * sin(_t * 2.2) * idle - 0.15 * fk)
	_rot("Spine3", Z, 0.015 * sin(_t * 2.2 - 0.5) * idle)
	# arms: hang by the sides (unless carrying), swing against the opposite leg, the elbow bends more as he runs
	var down := 1.0 - carry
	for k in 2:
		var s: String = SIDES[k]
		var other: float = loco.thigh[1 - k]
		var swing := -other * float(loco.style.arm) * 0.8
		_rot("UpperArm." + s, Z, arm_down * down + swing + float(gesture[k]) + 0.03 * sin(_t * 1.6 + k) * idle - 0.25 * fk)
		_rot("ForeArm." + s, Z, elbow_down * down + (0.35 + 0.5 * sn) * down * (1.0 if sn > 0.05 else 0.4) + 0.4 * float(gesture[k]) * 0.5)
		_rot("Hand." + s, Z, 0.1 * sin(_t * 2.0 + k) * idle)
	# head: looks where the Npc looks, glances when idle, steadies against the lean
	_rot("Neck", Y, 0.45 * head_look)
	_rot("Neck", Z, loco.lean * 0.5 + 0.12 * fk)
	_rot("Head", Z, 0.03 * sin(_t * 0.9))
	_rot("Head", X, 0.04 * sin(_t * 0.7) * idle)
	for i in _rest:
		var q: Quaternion = _rest[i]
		if _acc.has(i):
			q = q * (_acc[i] as Quaternion)
		skel.set_bone_pose_rotation(i, q)
