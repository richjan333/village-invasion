class_name Locomotion
extends RefCounted
# Cartoon locomotion (rubber-hose style) for the two-legged characters: a pose-based walk / run cycle with bent knees, hips that settle onto the support foot,
# a forward lean on springs (lags when starting, overshoots when stopping), squash and stretch on take-off and landing, breathing and weight shift when idle.
# Pure code on the model's pivots: LegL / LegR (hip, with the knee bones from Rig), ArmL / ArmR (swing) - ArmB / GunPivot stay with the owner.
# Usage: update(delta, speed, on_floor, vel_y, crouch, accel); then apply(). A negative speed walks backwards (the feet cycle the other way).

# amplitude (thigh swing, rad), knee (max flexion), cpm (cycles per metre), bob (extra hop, m), lean (rad at top speed), arm (arm swing factor), squash (landing strength)
# optional: gait (cadence and stride both grow with the square root of the speed instead of a fixed stride: short quick steps when slow), acc_lean (extra lean
# per unit of acceleration: into the push when speeding up, back when braking), brake (the braking pose: lead foot planted ahead, back knee bent), push (knee dip when setting off)
const STYLES := {
	"hero":    {"amp": 0.85, "knee": 1.35, "cpm": 0.46, "bob": 0.03, "lean": 0.11, "arm": 0.0, "squash": 0.3, "top": 4.6, "damp": 17.0, "stretch": 2.5,
				"gait": true, "acc_lean": 0.13, "brake": 1.0, "push": 1.0},
	"villager": {"amp": 0.8, "knee": 1.3, "cpm": 0.5, "bob": 0.04, "lean": 0.12, "arm": 0.6, "squash": 0.4, "top": 3.5, "damp": 15.0, "stretch": 3.0},
	"stroll":  {"amp": 0.62, "knee": 0.95, "cpm": 0.5, "bob": 0.03, "lean": 0.08, "arm": 0.7, "squash": 0.3, "top": 2.2, "damp": 15.0, "stretch": 3.0, "gait": true, "acc_lean": 0.1},
	"panic":   {"amp": 1.0, "knee": 1.7, "cpm": 0.44, "bob": 0.07, "lean": 0.24, "arm": 1.15, "squash": 0.8, "top": 4.4, "damp": 15.0, "stretch": 3.0, "gait": true, "acc_lean": 0.12, "push": 1.0},
	"carrier": {"amp": 0.5, "knee": 0.95, "cpm": 0.55, "bob": 0.02, "lean": -0.05, "arm": 0.0, "squash": 0.4, "top": 1.6, "damp": 15.0, "stretch": 3.0},
	"hauler":  {"amp": 0.36, "knee": 0.85, "cpm": 0.62, "bob": 0.035, "lean": 0.0, "arm": 0.0, "squash": 0.4, "top": 2.0, "damp": 15.0, "stretch": 3.0},
	"runner":  {"amp": 1.15, "knee": 1.9, "cpm": 0.42, "bob": 0.09, "lean": 0.30, "arm": 0.9, "squash": 1.1, "top": 4.2},
	# the skinned runner (AlienRig): shorter swing, less bob and lean, no squash - the bones carry the motion, the body stays firm
	"runner_rig": {"amp": 0.82, "knee": 1.25, "cpm": 0.42, "bob": 0.03, "lean": 0.18, "arm": 0.9, "squash": 0.0, "top": 4.2, "stretch": 0.0},
	"heavy_rig": {"amp": 0.5, "knee": 0.8, "cpm": 0.7, "bob": 0.06, "lean": 0.05, "arm": 0.3, "squash": 0.0, "top": 1.5, "stretch": 0.0},
	"heavy":   {"amp": 0.6, "knee": 0.9, "cpm": 0.7, "bob": 0.12, "lean": 0.06, "arm": 0.35, "squash": 1.4, "top": 1.5},
}

var model: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var style: Dictionary
var phase := randf()
var leg_len := 0.66

# pose output (read by apply())
var thigh := [0.0, 0.0]
var flex := [0.0, 0.0]
var body_y := 0.0
var lean := 0.0
var squash := 0.0          # >0 squashed, <0 stretched
var step_side := -1        # 0 / 1 for one update after a foot lands, else -1 (dust, sound)

var windup := 0.0          # 0..1 set by the owner before an attack: leans back, knees bend (anticipation)
var _lean_v := 0.0
var _squash_v := 0.0
var _was_floor := true
var _speed_s := 0.0
var _idle_t := randf() * 10.0
var _air := 0.0
var _prev_vy := 0.0
var _acc_s := 0.0          # smoothed acceleration along the facing (m/s²)
var brake := 0.0           # 0..1 how much of the braking pose is blended in
var _brake_lead := 0       # the leg planted ahead while braking
var _was_moving := false

func _init(m: Node3D, kind: String) -> void:
	model = m
	style = STYLES.get(kind, STYLES["villager"])
	leg_l = m.get_node_or_null("LegL") as Node3D
	leg_r = m.get_node_or_null("LegR") as Node3D
	arm_l = m.get_node_or_null("ArmL") as Node3D
	arm_r = m.get_node_or_null("ArmR") as Node3D
	if leg_l:
		leg_len = leg_l.position.y

# Impulses on the springs (the cartoon 'juice'): a gun kick, a hit, a lunge forward.
func recoil(strength := 1.0) -> void:
	_lean_v -= 3.2 * strength
	_squash_v += 4.0 * strength

func flinch(strength := 1.0) -> void:
	_lean_v -= 5.5 * strength
	_squash_v += 7.0 * strength

func lunge(strength := 1.0) -> void:
	_lean_v += 7.0 * strength
	_squash_v -= 5.0 * strength

func update(delta: float, speed: float, on_floor: bool, vel_y: float, crouch := 0.0, accel := 0.0) -> void:
	step_side = -1
	_idle_t += delta
	var top: float = style.top
	_speed_s = lerpf(_speed_s, speed, minf(delta * 12.0, 1.0))
	var dir := 1.0 if _speed_s >= 0.0 else -1.0       # -1: walking backwards
	var sn := clampf(absf(_speed_s) / top, 0.0, 1.4)
	var moving := on_floor and absf(speed) > 0.35
	_acc_s = lerpf(_acc_s, accel, minf(delta * 10.0, 1.0))
	var gait: bool = style.get("gait", false)
	# setting off: a little dip of the knees as the weight goes onto the front foot; stopping: the weight settles
	if moving and not _was_moving and absf(_speed_s) < 1.0:
		_squash_v += 2.2 * float(style.get("push", 0.0))
	elif _was_moving and not moving and on_floor:
		_squash_v += 1.6 * float(style.get("push", 0.0))
	_was_moving = moving
	# braking (decelerating against the motion while still fast): blend into the braking pose, the leg that is ahead stays planted
	var brake_goal := 0.0
	if on_floor and crouch < 0.5:
		var against := -_acc_s * dir
		brake_goal = clampf((against - 4.0) / 13.0, 0.0, 1.0) * clampf(sn * 3.0, 0.0, 1.0) * float(style.get("brake", 0.0))
	if brake < 0.05 and brake_goal > 0.05:
		_brake_lead = 0 if thigh[0] * dir >= thigh[1] * dir else 1
	brake = move_toward(brake, brake_goal, delta * (16.0 if brake_goal > brake else 4.0))
	# landing / take-off springs
	if on_floor and not _was_floor:
		_squash_v += clampf(-_prev_vy, 0.0, 14.0) * 5.0 * float(style.squash)
		_air = 0.0
	if not on_floor and _was_floor and vel_y > 1.0:
		_squash_v -= float(style.get("stretch", 9.0))      # a quick stretch as he leaves the ground
	_was_floor = on_floor
	_prev_vy = vel_y
	_squash_v += (-squash * 190.0 - _squash_v * (float(style.get("damp", 11.0)) + 5.0)) * delta
	squash += _squash_v * delta
	squash = clampf(squash, -0.5, 0.7)
	# lean on a spring: lags when starting, overshoots (backwards) when stopping
	# (walking backwards: a slight lean back instead of forward); plus the acceleration: into the push, back against the braking
	var lean_goal: float = float(style.lean) * clampf(sn, 0.0, 1.0) * (1.0 if dir > 0.0 else -0.35) * (1.0 if on_floor else 0.6) - 0.4 * windup
	if on_floor:
		lean_goal += float(style.get("acc_lean", 0.0)) * clampf(_acc_s / 16.0, -1.2, 1.0)
	_lean_v += ((lean_goal - lean) * 120.0 - _lean_v * float(style.get("damp", 11.0))) * delta
	lean += _lean_v * delta
	if on_floor:
		var cyc: float = float(style.cpm)
		if moving:
			var prev := phase
			# fixed stride: the cycle runs with the speed; gait: cadence ~ sqrt(speed), so a slow walk takes short quick steps instead of slow long ones
			var rate: float = absf(_speed_s) * cyc if not gait else top * cyc * sqrt(sn)
			rate *= 1.0 - 0.6 * brake            # the planted foot slides rather than stepping on
			phase = fposmod(phase + delta * rate * dir, 1.0)
			for side in 2:
				var p0 := fposmod(prev + 0.5 * side, 1.0)
				var p1 := fposmod(phase + 0.5 * side, 1.0)
				if (dir > 0.0 and p0 < 0.25 and p1 >= 0.25) or (dir < 0.0 and p1 < 0.25 and p0 >= 0.25):
					step_side = side
		else:
			phase = lerpf(phase, roundf(phase * 2.0) / 2.0, minf(delta * 6.0, 1.0))      # settle with the feet side by side
	var amp_f := smoothstep(0.0, 1.0, sn) if not gait else sqrt(sn) * smoothstep(0.0, 0.15, sn)
	var amp: float = float(style.amp) * amp_f * (1.0 if on_floor else 0.0)
	var knee_k: float = float(style.knee)
	for side in 2:
		var p := fposmod(phase + 0.5 * side, 1.0)
		var c := cos(TAU * p)
		if on_floor:
			thigh[side] = amp * sin(TAU * p)
			flex[side] = knee_k * pow(maxf(0.0, c), 1.3) * smoothstep(0.0, 0.8, sn) + 0.12 + 0.1 * sn
			# idle: a slow weight shift - one knee a little softer than the other
			var sway := sin(_idle_t * 1.3) * (1.0 - clampf(sn * 3.0, 0.0, 1.0))
			flex[side] += 0.06 * (sway if side == 0 else -sway)
		else:
			# in the air: front leg forward and bent, back leg trailing, more tucked when rising
			var tuck := clampf(0.5 + vel_y * 0.04, 0.2, 1.0)
			thigh[side] = (0.85 if side == 0 else -0.35) * tuck
			flex[side] = (1.2 if side == 0 else 0.7) * tuck + 0.2
		if brake > 0.0:
			# braking: the lead leg reaches ahead almost straight (heel digs in), the back leg stays planted with a soft knee; both reach the
			# ground at about the same hip height, so the body sinks a little into the brace instead of a foot kicking up
			var lead := side == _brake_lead
			thigh[side] = lerpf(thigh[side], (0.55 if lead else -0.3) * dir, brake)
			flex[side] = lerpf(flex[side], 0.1 if lead else 0.3, brake)
		# crouching: thighs forward, knees deeply bent
		var bend := clampf(crouch + 0.45 * windup, 0.0, 1.0)
		thigh[side] = lerpf(thigh[side], 0.9, bend)
		flex[side] = lerpf(flex[side], 1.7, bend)
	# hips: the lower the support foot would be, the lower the body (so the feet touch the ground), plus a little hop between steps
	var reach := 0.0
	var half := leg_len * 0.5
	for side in 2:
		reach = maxf(reach, half * cos(thigh[side]) + half * cos(thigh[side] - flex[side]))
	body_y = (reach - leg_len) if on_floor else 0.0
	if moving:
		body_y += float(style.bob) * sn * (0.5 + 0.5 * cos(TAU * phase * 2.0))
	else:
		body_y += 0.012 * sin(_idle_t * 2.2)                      # breathing

func apply(facing: float, crouch_scale := 1.0, drive_lean := true) -> void:
	if model == null:
		return
	if leg_l:
		leg_l.rotation.z = thigh[0]
		Rig.set_knee(leg_l, flex[0])
	if leg_r:
		leg_r.rotation.z = thigh[1]
		Rig.set_knee(leg_r, flex[1])
	var ak: float = float(style.arm)
	if arm_l:
		arm_l.rotation.z = -thigh[0] * ak
	if arm_r:
		arm_r.rotation.z = -thigh[1] * ak
	model.position.y = body_y
	model.scale = Vector3(facing * (1.0 + squash * 0.3), (1.0 - squash * 0.4) * crouch_scale, 1.0 + squash * 0.2)
	if drive_lean:
		model.rotation.z = -signf(facing) * lean
