class_name AlienRig
extends RefCounted
# Procedural animation of a skinned alien (the runner from tools/rig_alien_runner.py): the bones follow the cartoon Locomotion
# (stride phase, thigh swing, knee flex, lean, squash) and add what rigid parts could not do - a spine that twists with the stride,
# arms that swing and swipe, a head that stays level and looks around, a jaw that snarls and a tail that trails behind the body.
# Every rotation is given about an axis of the model (X forward, Y up, Z lateral: + Z rotation swings a hanging limb forward)
# and applied on top of the bone's rest pose, so the code does not depend on how the bones are rolled.
# Usage: AlienRig.attach(model) after Locomotion; each frame update(delta, loco) after loco.update(); strike() / flinch() on events.

var skel: Skeleton3D
var _idx := {}            # bone name -> index
var _rest := {}           # index -> rest rotation (Quaternion)
var _rest_basis := {}     # index -> global rest basis in model space (for the axis conversion)
var _to_skel := Basis()   # model space -> skeleton space
var _acc := {}            # index -> extra rotation this frame
var _t := randf() * 10.0
var _strike_t := -1.0     # seconds since the swipe started (-1: none)
var _strike_side := 1     # 1 = right claw, 0 = left
var _flinch := 0.0
var _snarl := 0.0
var _snarl_cd := randf_range(1.5, 4.0)
var _tail_v := 0.0        # tail spring: lags behind the body's vertical motion
var _tail_y := 0.0
var _prev_body_y := 0.0
var look := 0.0           # -1..1 the head turns towards the target (set by the owner)

const BONES := ["Hips", "Spine1", "Spine2", "Spine3", "Neck", "Head", "Jaw", "Shoulder.L", "Shoulder.R", "UpperArm.L", "UpperArm.R",
	"ForeArm.L", "ForeArm.R", "Hand.L", "Hand.R", "Thigh.L", "Thigh.R", "Shin.L", "Shin.R", "Foot.L", "Foot.R", "Tail1", "Tail2", "Tail3", "Tail4"]
const SIDES := ["L", "R"]
const STRIKE_T := 0.42

static func attach(model: Node3D) -> AlienRig:
	var s := model.find_children("*", "Skeleton3D", true, false)
	if s.is_empty():
		return null
	var r := AlienRig.new()
	r.skel = s[0] as Skeleton3D
	r._setup(model)
	return r

func _bone_names() -> Array:
	return BONES

func _setup(model: Node3D) -> void:
	for n in _bone_names():
		var i := skel.find_bone(n)
		if i < 0:
			i = skel.find_bone(n.replace(".", "_"))
		if i >= 0:
			_idx[n] = i
			_rest[i] = skel.get_bone_rest(i).basis.get_rotation_quaternion()
			_rest_basis[i] = skel.get_bone_global_rest(i).basis.orthonormalized()
	# the skeleton may sit under a rotated armature node from the glTF import: carry model axes into its space
	var m := Transform3D()
	var n: Node = skel
	while n != null and n != model:
		if n is Node3D:
			m = (n as Node3D).transform * m
		n = n.get_parent()
	_to_skel = m.basis.orthonormalized().inverse()

func has_bone(n: String) -> bool:
	return _idx.has(n)

# Adds a rotation of `angle` about the model-space `axis` to the bone (relative to its parent, as seen at rest).
func _rot(bone: String, axis: Vector3, angle: float) -> void:
	if not _idx.has(bone) or absf(angle) < 0.00001:
		return
	var i: int = _idx[bone]
	var a := (_to_skel * axis).normalized()
	var rb: Basis = _rest_basis[i]
	var local_axis := (rb.inverse() * a).normalized()
	var q := Quaternion(local_axis, angle)
	_acc[i] = (_acc[i] as Quaternion) * q if _acc.has(i) else q

func strike(right := true) -> void:
	_strike_t = 0.0
	_strike_side = 1 if right else 0
	_snarl = 1.0

func flinch(strength := 1.0) -> void:
	_flinch = maxf(_flinch, strength)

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
	var bob := cos(TAU * ph * 2.0)
	var idle := 1.0 - clampf(sn * 3.0, 0.0, 1.0)
	# --- legs: the cycle from Locomotion; the digitigrade shin folds back, the foot stays flat
	for k in 2:
		var s: String = SIDES[k]
		var th: float = loco.thigh[k]
		var fl: float = loco.flex[k]
		_rot("Thigh." + s, Z, th * 0.85 + 0.25 * loco.windup)
		_rot("Shin." + s, Z, -fl * 0.75)
		_rot("Foot." + s, Z, fl * 0.55 - th * 0.35)
	# --- body: hips roll with the stride, the chest counter-twists, the spine pumps with the bob; flinch throws it back
	_flinch = move_toward(_flinch, 0.0, delta * 3.2)
	var fk := sin(minf(_flinch, 1.0) * PI * 0.5)
	# the spine stays nearly rigid (three bent bones read as rubber): a small hip yaw / roll with the stride, a little chest counter-twist,
	# breathing when idle; the flinch is one stiff tilt of the chest
	_rot("Hips", Y, 0.04 * stride * sn)
	_rot("Hips", X, 0.02 * stride * sn)
	_rot("Spine2", Z, 0.02 * sin(_t * 2.2) * idle + 0.12 * fk - 0.08 * loco.windup)
	_rot("Spine3", Y, -0.04 * stride * sn)
	_rot("Spine3", Z, 0.08 * fk)
	# --- arms: swing against the legs, forearms bent more when running; a claw swipe when striking
	var swipe := [0.0, 0.0]
	if _strike_t >= 0.0:
		_strike_t += delta
		var u := _strike_t / STRIKE_T
		# wind back (0..0.35), slash forward and down (0.35..0.6), recover
		var w := -1.0 * smoothstep(0.0, 0.35, u) + 2.6 * smoothstep(0.3, 0.55, u) - 1.6 * smoothstep(0.6, 1.0, u)
		swipe[_strike_side] = w
		swipe[1 - _strike_side] = -0.3 * w
		if u >= 1.0:
			_strike_t = -1.0
	for k in 2:
		var s: String = SIDES[k]
		var other: float = loco.thigh[1 - k]
		_rot("Shoulder." + s, Z, 0.08 * stride * sn * (1.0 if k == 0 else -1.0))
		_rot("UpperArm." + s, Z, -other * 0.45 * sn + swipe[k] * 0.9 - 0.2 * fk + 0.04 * sin(_t * 1.7 + k) * idle - 0.3 * loco.windup)
		_rot("ForeArm." + s, Z, 0.2 * sn + 0.12 * maxf(0.0, -other) + swipe[k] * 0.6 + 0.03 * sin(_t * 2.1 + k) * idle)
		_rot("Hand." + s, Z, 0.15 * sin(_t * 3.0 + k) * idle - swipe[k] * 0.4)
	# --- head: holds level against the lean and the bob, looks around when idle, turns to the target
	var lean: float = loco.lean
	_rot("Neck", Z, lean * 0.6 + 0.02 * bob * sn - 0.1 * fk)
	_rot("Neck", Y, 0.3 * look + 0.25 * sin(_t * 0.6) * idle)
	_rot("Head", Z, 0.04 * sin(_t * 1.1) * idle - 0.1 * fk)
	_rot("Head", X, 0.06 * sin(_t * 0.8) * idle + 0.05 * fk)
	# --- jaw: a snarl now and then, wide open with the swipe and the flinch
	_snarl_cd -= delta
	if _snarl_cd <= 0.0:
		_snarl_cd = randf_range(2.5, 6.0)
		_snarl = 0.8
	_snarl = move_toward(_snarl, 0.0, delta * 1.6)
	_rot("Jaw", Z, -(0.06 + 0.45 * sin(minf(_snarl, 1.0) * PI * 0.5) + 0.3 * fk + 0.1 * sn * maxf(0.0, bob)))
	# --- tail: side sway trailing the stride down the chain, lifts with speed, lags behind the body's bob on a spring
	var dy: float = (loco.body_y - _prev_body_y) / maxf(delta, 0.001)
	_prev_body_y = loco.body_y
	_tail_v += (-_tail_y * 160.0 - _tail_v * 14.0 - dy * 3.0) * delta
	_tail_y += _tail_v * delta
	for i in 4:
		var bone := "Tail%d" % (i + 1)
		var lag := float(i) * 0.7
		var amp := 0.04 + 0.06 * sn + 0.05 * idle
		_rot(bone, Y, amp * sin(TAU * ph - lag) * (0.6 + 0.4 * sn) + 0.08 * sin(_t * 1.3 - lag) * idle)
		_rot(bone, Z, (0.1 * sn - 0.15 * fk) * (1.0 if i == 0 else 0.5) + clampf(_tail_y, -0.4, 0.4) * (0.4 + 0.25 * i) + 0.05 * sin(_t * 1.9 - lag) * idle)
	# --- write the poses
	for i in _rest:
		var q: Quaternion = _rest[i]
		if _acc.has(i):
			q = q * (_acc[i] as Quaternion)
		skel.set_bone_pose_rotation(i, q)

# The bones of a dead alien go back to rest (the ragdoll takes over from the physical bones).
func reset() -> void:
	for i in _rest:
		skel.set_bone_pose_rotation(i, _rest[i])
