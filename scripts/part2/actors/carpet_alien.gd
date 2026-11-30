class_name CarpetAlien
extends Node3D
# The alien the old man of the estate beats like a carpet (Part2Cast._granny_gag, 2026-11-30 Rich: „gag s vyklepáním vetřelce přeanimuj“).
# The skinned runner (runner_rig + AlienRig's bone helpers) is draped over the rack's bar like a rug: belly on the bar, the torso, the head and
# the arms hanging down in front, the legs and the tail down behind. It sways on the bar, looks round, and every blow (whack()) swings it, squashes
# it, flails its arms, jerks the tail and beats a puff of dust out of it. fall() slides it off into a heap on the ground (it twitches, the head
# lolls), drag() turns it onto its back with the tail towards the old man, who pulls it home along the ground.
# The node is called "runner…" (behavior_tests and Part2Cast find it by that name).

enum { HANG, FALL, HEAP, DRAG }

var rig: AlienRig
var model: Node3D
var state := HANG
var _t := 0.0
var _swing := 0.0          # pendulum angle about the bar (radians)
var _swing_v := 0.0
var _flail := 0.0          # 1 right after a blow, decays
var _squash := 0.0
var _dust := 0.0           # how much dust is left in it (each blow beats out less)
var _look := 0.0
var _look_goal := 0.0
var _look_t := 1.0
var _fall_t := 0.0
var _hip_h := 0.9          # hip height of the model at rest (set from the skeleton)
var bar := Vector3.ZERO    # the bar's point the hips lie on (parent space)

static func make(parent: Node3D, bar_point: Vector3) -> CarpetAlien:
	var c := CarpetAlien.new()
	c.name = "runner_carpet"
	c.bar = bar_point
	parent.add_child(c)
	return c

func _ready() -> void:
	model = Art.model("runner_rig", false)
	if model == null:
		model = Art.model("runner", false)
	if model == null:
		return
	add_child(model)
	model.scale = Vector3.ONE * 0.8
	rig = AlienRig.attach(model)
	if rig != null and rig.has_bone("Hips"):
		var i: int = rig._idx["Hips"]
		_hip_h = absf(_skel_to_model(rig.skel.get_bone_global_rest(i).origin).y) * 0.8
	_dust = 1.0
	rotation.y = -PI * 0.5      # faces +z: the head hangs down towards the camera
	_place_on_bar()

func _skel_to_model(p: Vector3) -> Vector3:
	var m := Transform3D()
	var n: Node = rig.skel
	while n != null and n != model:
		if n is Node3D:
			m = (n as Node3D).transform * m
		n = n.get_parent()
	return m * p

func _place_on_bar() -> void:
	# the hips on the bar: the model's origin (its feet at rest) hangs below the bar by the hip height
	position = bar + Vector3(0.0, -_hip_h + 0.12, 0.0)

# ------------------------------------------------------------ events
func whack(strength := 1.0) -> void:
	if state != HANG:
		return
	_swing_v += -2.6 * strength      # the beater comes from the old man's side: the alien swings away from him
	_flail = 1.0
	_squash = 0.18 * strength
	var at := global_position + Vector3(0.0, _hip_h - 0.1, 0.0)
	Fx.burst(at + Vector3(0.0, 0.0, 0.3), Color(0.78, 0.72, 0.6), int(6 + 14 * _dust), 2.2 + 1.5 * _dust, 0.14, 0.8, -0.4)      # the dust beaten out
	_dust = maxf(0.15, _dust - 0.2)

func fall() -> void:
	state = FALL
	_fall_t = 0.0

# Onto its back, tail first towards the one who pulls (dir: -1 = he walks to -x).
func drag_pose() -> void:
	state = DRAG
	top_level = true      # it follows the old man's hand itself (_step_drag) but stays his child node

# ------------------------------------------------------------ per frame
func _process(delta: float) -> void:
	_t += delta
	if rig == null:      # a rigid runner (--legacy-props, no rigged asset): the same motion of the whole body, no bones
		match state:
			HANG:
				_swing_v += (-_swing * 22.0 - _swing_v * 2.2) * delta
				_swing += _swing_v * delta
				transform = _hang_xform(bar + Vector3(0, 0.1, 0), PITCH + _swing)
			FALL:
				_fall_t += delta
				var k := clampf(_fall_t / 0.55, 0.0, 1.0)
				transform = _hang_xform((bar + Vector3(0, 0.1, 0)).lerp(Vector3(bar.x, 0.22, bar.z + 0.6), k * k), lerpf(PITCH, -1.57, k))
				if k >= 1.0:
					state = HEAP
			DRAG:
				_step_drag(delta)
		return
	rig._acc.clear()
	match state:
		HANG:
			_step_hang(delta)
		FALL:
			_step_fall(delta)
		HEAP:
			_step_heap(delta)
		DRAG:
			_step_drag(delta)
	for i in rig._rest:
		var q: Quaternion = rig._rest[i]
		if rig._acc.has(i):
			q = q * (rig._acc[i] as Quaternion)
		rig.skel.set_bone_pose_rotation(i, q)

const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const PITCH := -2.55       # the body tipped over the bar about the hips: the head hangs down in front (towards the camera)
const THIGH := 2.25        # the legs bent back down behind the bar

var _pitch := PITCH
var _thigh := THIGH
var _last_hand := Vector3.ZERO
var _travel := Vector3(-1, 0, 0)

# The model hangs from its hips at `hip` (parent space), tipped by `pitch` about the bar and swung by `swing`.
func _hang_xform(hip: Vector3, pitch: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), hip) * Transform3D(Basis(Vector3(0, 0, 1), pitch), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, Vector3(0.0, -_hip_h, 0.0))

# Folded over the bar, limp: the legs bent down behind, the arms dangling towards the ground, the tail hanging.
func _drape(sway: float, flail: float, thigh: float) -> void:
	for s in ["L", "R"]:
		var sg := 1.0 if s == "L" else -1.0
		rig._rot("Thigh." + s, Z, thigh + 0.06 * sin(_t * 1.3 + sg))
		rig._rot("Shin." + s, Z, -0.25)
		# the arms: over the head in body terms = down to the ground; they swing behind the sway and fly out at a blow
		rig._rot("UpperArm." + s, Z, 2.55 + sway * 0.9 + flail * 0.7 * sin(_t * 28.0 + sg))
		rig._rot("UpperArm." + s, X, sg * (0.2 + flail * 0.8))
		rig._rot("ForeArm." + s, Z, 0.25 + flail * 0.4)
	for b in ["Spine1", "Spine2", "Spine3"]:
		rig._rot(b, Z, -0.12)
	rig._rot("Neck", Z, 0.35 - 0.4 * flail)      # the head hangs, jerks up at a blow
	rig._rot("Head", Z, 0.25)
	rig._rot("Head", Y, _look)
	rig._rot("Jaw", Z, 0.15 + 0.35 * flail)
	for i in 4:      # the tail droops, lagging the sway
		rig._rot("Tail%d" % (i + 1), Z, 0.45 + sway * 0.5 + flail * 0.35 * sin(_t * 24.0 - i))      # (negative curled it up like a scorpion)

func _step_hang(delta: float) -> void:
	# a pendulum about the bar with some damping, a breeze keeps it from ever stopping
	var breeze := 0.05 * sin(_t * 0.9) + 0.025 * sin(_t * 2.3)
	_swing_v += (-(_swing - breeze) * 22.0 - _swing_v * 2.2) * delta
	_swing += _swing_v * delta
	_flail = maxf(0.0, _flail - delta * 2.2)
	_squash = lerpf(_squash, 0.0, minf(delta * 10.0, 1.0))
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = randf_range(1.2, 3.0)
		_look_goal = randf_range(-0.5, 0.5)
	_look = lerpf(_look, _look_goal, minf(delta * 3.0, 1.0))
	transform = _hang_xform(bar + Vector3(0, 0.1, 0), PITCH + _swing)
	model.scale = Vector3(0.8 * (1.0 + _squash * 0.6), 0.8 * (1.0 - _squash), 0.8 * (1.0 + _squash * 0.6))
	_drape(_swing, _flail, THIGH)

func _step_fall(delta: float) -> void:
	_fall_t += delta
	var k := clampf(_fall_t / 0.55, 0.0, 1.0)
	# slides off towards the camera and flops onto its belly: the hips drop to the ground, the body levels out, the legs straighten
	var ground := Vector3(bar.x, 0.22, bar.z + 0.6)
	var hip := (bar + Vector3(0, 0.1, 0)).lerp(ground, k * k)
	_pitch = lerpf(PITCH + _swing, -1.57, k)
	_thigh = lerpf(THIGH, 0.35, k)
	transform = _hang_xform(hip, _pitch)
	_drape(0.0, 0.5 * (1.0 - k), _thigh)
	if k >= 1.0:
		state = HEAP
		_t = 0.0
		Fx.burst(global_position + Vector3(0, 0.2, 0.2), Color(0.75, 0.68, 0.55), 16, 2.6, 0.14, 0.9, 1.0)
		Game.shake.emit(0.2)
		Sfx.play_at("hit", global_position.x, -9.0, 0.5)
		model.scale = Vector3(0.8 * 1.15, 0.8 * 0.8, 0.8 * 1.15)      # a squash as it lands

func _step_heap(delta: float) -> void:
	model.scale = model.scale.lerp(Vector3.ONE * 0.8, minf(delta * 8.0, 1.0))
	# flat on its belly, arms out in front, a leg twitching now and then, the head rolling
	_drape(0.0, 0.0, _thigh)
	var tw := maxf(0.0, sin(_t * 9.0)) if fmod(_t, 2.2) < 0.45 else 0.0
	rig._rot("Shin.L", Z, -0.6 * tw)
	rig._rot("Head", Y, 0.3 * sin(_t * 0.8))

# Pulled along on its back by the tail (the old man's hand is the parent): head trailing, arms dragging over the head.
func _step_drag(delta: float) -> void:
	var hand := (get_parent() as Node3D).global_position
	var mv := hand - _last_hand
	mv.y = 0.0
	if _last_hand != Vector3.ZERO and mv.length() > 0.001:
		_travel = _travel.lerp(mv.normalized(), minf(delta * 6.0, 1.0)).normalized()
	_last_hand = hand
	var bx := Vector3.UP                      # the belly faces the sky
	var by := -_travel                        # the head trails behind
	var bz := bx.cross(by)
	var hip := hand - _travel * 1.15 + Vector3(0, 0.22 + 0.03 * absf(sin(_t * 9.0)), 0)
	global_transform = Transform3D(Basis(bx, by, bz), hip - by * _hip_h)
	if rig == null:
		return
	for s in ["L", "R"]:
		rig._rot("UpperArm." + s, Z, 2.7 + 0.12 * sin(_t * 9.0))
		rig._rot("ForeArm." + s, Z, 0.2)
		rig._rot("Thigh." + s, Z, 0.15)
	rig._rot("Head", Z, -0.2 + 0.12 * sin(_t * 9.0))
	rig._rot("Jaw", Z, 0.45)
