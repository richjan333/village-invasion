class_name HeroUpperBody
extends RefCounted
# The hero's upper body on top of Locomotion: spine, chest, neck and head poses plus the gun's sway, bob and recoil.
# Locomotion moves the legs and tilts the whole model; this adds what makes the body feel alive and heavy:
#  - idle: breathing in the chest and shoulders, a slowly drifting gun, now and then a glance at the camera
#  - walk / run: shoulders counter-swing the steps, the chest dips on each footfall, the head stays level, the gun bobs;
#    running leans the chest into the run and swings the shoulders harder
#  - aim: the chest bends toward the aim (back when aiming high, hunched when aiming low), the head follows further
#  - shoot: the gun slides back into the shoulder and the muzzle climbs on a spring, the chest and head jerk back, the shoulders shrug
# Output (radians, metres in model space - +X forward, +Y up, +Z toward the camera) is read by the Tripo pose driver; the legacy
# procedural hero only uses the gun offsets.

# Recoil per weapon: slide = how far the gun is shoved back (m), rise = muzzle climb (rad), chest = how far the chest is knocked back (rad),
# k / damp = spring stiffness and damping (a heavy flintlock rocks back slowly, the carbine snaps back)
const RECOIL := {
	"flintlock": {"slide": 0.09, "rise": 0.42, "chest": 0.2, "head": 0.15, "shrug": 0.035, "k": 260.0, "damp": 17.0},
	"e58": {"slide": 0.05, "rise": 0.17, "chest": 0.05, "head": 0.04, "shrug": 0.012, "k": 520.0, "damp": 26.0},
	"pistol": {"slide": 0.035, "rise": 0.2, "chest": 0.03, "head": 0.03, "shrug": 0.008, "k": 560.0, "damp": 27.0},
}

# pose output
var spine_pitch := 0.0     # whole spine, + leans back
var spine_twist := 0.0     # shoulders around the vertical, + turns the chest toward the camera
var spine_roll := 0.0      # chest side bend, toward the planted foot
var head_pitch := 0.0      # neck + head on top of the spine, + looks up
var head_twist := 0.0      # + toward the camera
var shrug := 0.0           # shoulders up (m)
var gun_offset := Vector3.ZERO     # added to the gun pivot's rest position (model space)
var gun_slide := 0.0       # along the gun's own axis, - shoves it back into the shoulder
var gun_angle := 0.0       # added to the gun pivot's aim rotation (muzzle climb, sway, step bob)
var arm_swing := 1.0       # civilian arm swing gain (the Player multiplies its swing by this)
var elbow := 0.0           # civilian elbow bend 0..1
var reload_p := -1.0       # progress of the current reload 0..1 (-1 = not reloading), set by the Player
var reload_k := 0.0        # how far into the reload pose the body is (smoothed 0..1)
var reload_kind := "mag"    # "shells" (break-action shotgun), "mag" (carbine), "pistol" - set by the Player

var _t := randf() * 10.0
var _idle := 0.0           # seconds standing still
var _glance := 0.0         # 0..1 how far the head is turned to the camera
var _glance_next := 3.0
var _glance_left := 0.0
var _rec := 0.0            # recoil spring (0 rest, 1 = full kick)
var _rec_v := 0.0
var _rec_w: Dictionary = RECOIL.flintlock
var _aim_s := 0.0          # smoothed aim pitch for the body (the gun itself follows the aim exactly)
var _run_s := 0.0
var _step := 0.0           # footfall impulse spring
var _step_v := 0.0

func fire(weapon: String) -> void:
	_rec_w = RECOIL.get(weapon, RECOIL.flintlock)
	_rec += 0.35                # the kick is instant, the spring only brings the gun back
	_rec_v += 18.0 if weapon == "flintlock" else 24.0
	_idle = 0.0
	_glance_left = 0.0

# speed = signed speed along the facing, aim = aim pitch (rad, + up), armed = holding a gun
func update(delta: float, loco: Locomotion, speed: float, aim: float, armed: bool, on_floor: bool) -> void:
	_t += delta
	var top: float = float(loco.style.get("top", 4.6))
	var sn := clampf(absf(speed) / top, 0.0, 1.3)
	var moving := on_floor and absf(speed) > 0.35
	_run_s = lerpf(_run_s, smoothstep(0.55, 0.95, sn) if moving else 0.0, minf(delta * 6.0, 1.0))
	var still := 1.0 - clampf(sn * 4.0, 0.0, 1.0)
	# recoil spring: kicked by fire(), settles with a little overshoot
	_rec_v += (-_rec * float(_rec_w.k) - _rec_v * float(_rec_w.damp)) * delta
	_rec += _rec_v * delta
	var rec := maxf(_rec, -0.25)
	# a footfall: a short dip the chest and gun ride through
	if loco.step_side >= 0 and moving:
		_step_v -= 2.4 + 3.0 * _run_s
	_step_v += (-_step * 220.0 - _step_v * 16.0) * delta
	_step += _step_v * delta
	# idle clock and the occasional glance at the camera
	if moving or not on_floor or still < 0.9:
		_idle = 0.0
		_glance_left = 0.0
	else:
		_idle += delta
	if _idle > _glance_next and _glance_left <= 0.0:
		_glance_left = 1.4
		_glance_next = _idle + randf_range(5.0, 8.0)
	_glance_left -= delta
	_glance = lerpf(_glance, 1.0 if _glance_left > 0.0 else 0.0, minf(delta * 5.0, 1.0))
	_aim_s = lerpf(_aim_s, clampf(aim, -1.1, 1.3) if armed else 0.0, minf(delta * 14.0, 1.0))
	var phase := TAU * loco.phase
	var breath := sin(_t * TAU * 0.27)
	var gait := clampf(sn * 1.5, 0.0, 1.0) if moving else 0.0
	# spine: aim, run lean, breathing, step dip, recoil; landing squash folds the chest forward
	spine_pitch = 0.24 * _aim_s - 0.13 * _run_s * float(speed >= 0.0) + 0.022 * breath * still
	spine_pitch += 0.6 * _step - float(_rec_w.chest) * rec - 0.3 * maxf(loco.squash, 0.0)
	# shoulders counter the hips: free arms swing the chest more than arms locked on a gun
	spine_twist = -sin(phase) * gait * (0.07 if armed else 0.15) * (1.0 + 0.6 * _run_s)
	spine_roll = sin(phase) * gait * 0.035
	# head: stays level against the lean and the chest, follows the aim further, jerks with a shot, glances at the camera
	head_pitch = -0.75 * (spine_pitch + loco.lean) + 0.22 * _aim_s - float(_rec_w.head) * rec * 0.6
	head_twist = 0.75 * _glance - 0.6 * spine_twist
	shrug = 0.008 * breath * still + float(_rec_w.shrug) * maxf(rec, 0.0) + 0.012 * _run_s * absf(sin(phase))
	# gun: slides back with the recoil, bobs with the steps (a little less than the body, the arms soak it up), drifts when idle
	var drift := (0.014 * sin(_t * 0.9) + 0.007 * sin(_t * 2.3 + 1.0)) * still
	gun_angle = float(_rec_w.rise) * rec + drift + 0.03 * _step + 0.035 * sin(phase * 2.0) * gait * _run_s
	gun_slide = -float(_rec_w.slide) * rec
	# aiming high the gun is pushed forward a little, off the face
	var high := smoothstep(0.5, 1.25, _aim_s)
	gun_offset = Vector3(0.07 * high, 0.005 * breath * still + 0.25 * _step - 0.012 * gait * cos(phase * 2.0) + 0.03 * high, 0.0)
	# reload: the gun tips muzzle-up so the magazine well faces the free hand, the chest leans in and the head looks at the work
	var want := 0.0
	if reload_p >= 0.0:
		want = smoothstep(0.0, 0.12, reload_p) * (1.0 - smoothstep(0.88, 1.0, reload_p))
	reload_k = lerpf(reload_k, want, minf(delta * 18.0, 1.0))
	if reload_k > 0.001:
		# C1 (Rich: animations want detail): the gun comes down off the shoulder to the work, it is not reloaded at the aim
		match reload_kind:
			"shells":      # break-action: the gun drops to the hip and the barrels tip down, the breech open toward the free hand
				gun_angle -= 0.55 * reload_k
				gun_offset += Vector3(0.04, -0.2, 0.0) * reload_k
				spine_pitch -= 0.3 * reload_k
				head_pitch -= 0.25 * reload_k
			"pistol":      # down to the chest, the grip turned to the other hand
				gun_angle -= 0.25 * reload_k
				gun_offset += Vector3(-0.05, -0.16, 0.0) * reload_k
				spine_pitch -= 0.2 * reload_k
				head_pitch -= 0.3 * reload_k
			_:      # carbine: lowered to the chest, muzzle up a little so the magazine well faces the free hand
				gun_angle += 0.22 * reload_k
				gun_offset += Vector3(0.0, -0.14, 0.0) * reload_k
				spine_pitch -= 0.25 * reload_k
				head_pitch -= 0.22 * reload_k
	arm_swing = 1.0 + 0.6 * _run_s
	elbow = clampf(gait * 0.6 + 0.4 * _run_s, 0.0, 1.0)
