class_name Locomotion
extends RefCounted
# Cartoon locomotion (rubber-hose style) for the two-legged characters: a pose-based walk / run cycle with bent knees, hips that settle onto the support foot,
# a forward lean on springs (lags when starting, overshoots when stopping), squash and stretch on take-off and landing, breathing and weight shift when idle.
# Pure code on the model's pivots: LegL / LegR (hip, with the knee bones from Rig), ArmL / ArmR (swing) - ArmB / GunPivot stay with the owner.
# Usage: update(delta, speed, on_floor, vel_y, facing, crouch); then apply().

# amplitude (thigh swing, rad), knee (max flexion), cpm (cycles per metre), bob (extra hop, m), lean (rad at top speed), arm (arm swing factor), squash (landing strength)
const STYLES := {
	"hero":    {"amp": 0.85, "knee": 1.35, "cpm": 0.46, "bob": 0.03, "lean": 0.11, "arm": 0.0, "squash": 0.3, "top": 4.6, "damp": 17.0, "stretch": 2.5},
	"villager": {"amp": 0.8, "knee": 1.3, "cpm": 0.5, "bob": 0.04, "lean": 0.12, "arm": 0.6, "squash": 0.4, "top": 3.5, "damp": 15.0, "stretch": 3.0},
	"runner":  {"amp": 1.15, "knee": 1.9, "cpm": 0.42, "bob": 0.09, "lean": 0.30, "arm": 0.9, "squash": 1.1, "top": 4.2},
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

func update(delta: float, speed: float, on_floor: bool, vel_y: float, crouch := 0.0) -> void:
	step_side = -1
	_idle_t += delta
	var top: float = style.top
	_speed_s = lerpf(_speed_s, speed, minf(delta * 12.0, 1.0))
	var sn := clampf(_speed_s / top, 0.0, 1.4)
	var moving := on_floor and speed > 0.35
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
	var lean_goal: float = float(style.lean) * clampf(sn, 0.0, 1.0) * (1.0 if on_floor else 0.6) - 0.4 * windup
	_lean_v += ((lean_goal - lean) * 120.0 - _lean_v * float(style.get("damp", 11.0))) * delta
	lean += _lean_v * delta
	if on_floor:
		var cyc: float = float(style.cpm)
		if moving:
			var prev := phase
			phase = fposmod(phase + delta * _speed_s * cyc, 1.0)
			for side in 2:
				var p0 := fposmod(prev + 0.5 * side, 1.0)
				var p1 := fposmod(phase + 0.5 * side, 1.0)
				if p0 < 0.25 and p1 >= 0.25:
					step_side = side
		else:
			phase = lerpf(phase, roundf(phase * 2.0) / 2.0, minf(delta * 6.0, 1.0))      # settle with the feet side by side
	var amp: float = float(style.amp) * smoothstep(0.0, 1.0, sn) * (1.0 if on_floor else 0.0)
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
