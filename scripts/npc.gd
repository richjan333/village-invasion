class_name Npc
extends StaticBody3D
# Villager. Never moves: armed ones pop out of a window / from behind a
# barricade, fire at robots in range and duck again; unarmed ones just hide.

const WINDOW_YAW_CENTER := -PI / 2.0 # model +X faces out through the window (+Z)
const WINDOW_YAW_LIMIT := PI / 4.0
const WINDOW_SCALE := 1.25 # neighbours look through the frame bigger than at street scale, so head and weapon read from the street
const BALCONY_SCALE := 1.2
const RANGE := 15.0
const MAX_HEALTH := 30
# weapon: [ammo, damage, seconds between shots, reload seconds, barrel scale, barrel x, stock scale, stock x]
const WEAPONS := {
	"pistol": [6, 4, 0.42, 1.0, 0.4, 0.13, 0.5, 0.35],
	"shotgun": [2, 7, 0.55, 1.5, 1.0, 0.33, 1.0, 0.45],      # break-action: snaps open to reload
	"rifle": [4, 9, 0.8, 2.0, 1.3, 0.43, 1.2, 0.5],
}
const IDLE_DUCK := 0.35         # neighbours hunker down but always stay visible
const MAX_DUCK := 0.6
const HIT_DUCK := 0.3           # only hittable while popped up (below this)
const BUBBLE_RANGE := 9.0
const LINES := [
	"Schovej se, ty blázne, zastřelí tě!",
	"Běž do krytu, Franto, rychle!",
	"Dolů! Dolů, říkám, ať tě nezasáhnou!",
	"Do baráku, než tě sundají!",
	"Lehni si za ty pytle, ty troubo!",
	"Neblbni, nestůj tam jak tvrdej Y!",
	"Pozor, nahoře je ta létající potvora!",
	"Zalez, já to tady jistím!",
	"Za barikádu, honem, ať tě nemusím zachraňovat!",
	"Sbal se do bezpečí, manželka ti už chystá oběd!",
]
static var bubbles_open := 0
static var _deck: Array = []
const BUBBLE_PX := 0.0068      # world-space shout bubbles are ambient chatter: smaller than the HUD dialogue

var model_name := "villager_cap"
var armed := true
var mode := "cover"   # "window" (pops in/out of view) or "cover" (ducks behind a barricade)
var health := MAX_HEALTH
var dead := false
var facing := 1
var dormant := false
var protected := false          # behind a barricade: shots splash into the cover instead
var weapon := "shotgun"        # pistol / shotgun (break-action) / rifle
var style := "reactive"         # up: always aims skyward, straight: always level, reactive: raises the gun when robots approach
var _talker := true
var _lean := 0.0
var _pitch := 0.0
var _window_hip := Vector3(0, .7, 0)
var _window_wall_z := -.35 # facade relative to the window marker; panel blocks override this
var _window_body_points := PackedVector3Array()
var _window_exposure := .35
var _window_exposure_v := 0.0
var _window_yaw_v := 0.0
var _window_yaw := 0.0
var _window_turning := false
var _window_right_yaw := WINDOW_YAW_CENTER + WINDOW_YAW_LIMIT
var _window_left_yaw := WINDOW_YAW_CENTER - WINDOW_YAW_LIMIT
var _window_weapon_points := PackedVector3Array()
var _window_gun_z := 0.0
var _window_arm_z := 0.0
var _window_hand := Vector3(0, -.6, 0)
var _head: Node3D
var gesture_l := 0.0            # scripted arm angles (rad, ArmL / ArmR rotation.z) used while standing still, e.g. Milan waving
var gesture_r := 0.0
var _last_pos := Vector3.ZERO
var _have_x := false
var _rig: HumanRig               # skinned neighbour (default; --no-rig-villager for the rigid parts): bones instead of rigid parts
var _rig_ik: TwoBoneIK3D        # skinned armed neighbour: both hands on the gun
var _rig_hip_y := 0.8
var _loco_idle: Locomotion       # standing neighbours shift their weight (legs only; the rest is driven here)
var _look_t := randf() * 20.0
var _look_goal := 0.0
var _look := 0.0
var _threat := false
var _ammo := 2
var _max_ammo := 2
var _dmg := 7
var _interval := 0.55
var _reload_time := 1.5
var _reload_t := 0.0
var _ejected := false
var _hinge: Node3D
var _arm_b: Node3D               # support arm: follows the gun pivot like the hero's (ArmB = gun angle + PI/2)
var _bubbled := false
var _duck_depth := 0.5
var _base := 0.0                # lifts neighbours behind a barricade so head and shoulders show above it
var _bubble_node: Node3D
var _bubble_tw: Tween

var _gun_jump := 0.0
var _applied_jump := 0.0
var _kick := 0.0                 # recoil / flinch of the body, a decaying spring (rad)
var _kick_v := 0.0
var _breath := randf() * 6.0
var _model: Node3D
var _gun_pivot: Node3D
var _state := "idle"
var _timer := randf_range(0.2, 1.5)
var _shots_left := 0
var _target: Enemy = null
var _scan_in := randf() * 0.4
var _aim_dir := Vector2.RIGHT
var _scale_k := 1.0
var _duck := 0.0   # 0 = up, 1 = fully hidden

func setup(model: String, is_armed: bool, post_mode: String, face := 1) -> void:
	model_name = model
	armed = is_armed
	mode = post_mode
	facing = face

func _ready() -> void:
	add_to_group("npc")
	collision_layer = 8
	collision_mask = 0
	Game.npcs_total += 1
	Game.npcs_alive += 1
	var rig_name := model_name + "_rig"
	var rig_mode := mode == "stand" or (armed and mode in ["window", "cover"])
	if rig_mode and not "--no-rig-villager" in OS.get_cmdline_user_args() and Art.TRIPO_PROPS.has(rig_name) and ResourceLoader.exists(Art.TRIPO_PROPS[rig_name]):
		_model = Art.model(rig_name)      # skinned (tools/rig_villager.py): HumanRig moves it
		_rig = HumanRig.attach_human(_model) if _model else null
		if _rig and model_name == "milan":      # Milan's body is modelled standing with the arms down
			_rig.arm_down = 0.0
			_rig.elbow_down = 0.0
	else:
		_model = Art.model(model_name, true, true)
	if _model == null:
		_model = Node3D.new()
	add_child(_model)
	_model.scale.x = float(facing)
	if mode == "cover" and position.y > 2.0:      # balcony neighbours: larger behind the railing so the head and the gun read from the street
		_scale_k = BALCONY_SCALE
		_model.scale = Vector3(float(facing), 1.0, 1.0) * _scale_k
	_gun_pivot = _model.get_node_or_null("GunPivot") as Node3D
	if _rig:
		if armed and mode != "stand":
			_rig_gun()
		_loco_idle = Locomotion.new(_model, "villager")      # the skinned body breathes and shifts its weight in every mode
	_arm_b = _model.get_node_or_null("ArmB") as Node3D
	_head = _model.get_node_or_null("Head") as Node3D
	if not armed and not _rig:
		Art.set_civilian_pose(_model, true)
	if mode == "stand":
		_loco_idle = Locomotion.new(_model, "panic" if model_name == "milan" else "villager")
	if mode == "window":
		var stick := _model.find_child("Walking_stick", true, false) as Node3D
		if stick: stick.hide() # leave walking props inside, not hanging through the sill
		# Use this character's hips; the villagers have different proportions.
		var hips := 0.0
		var legs := 0
		for name_ in ["LegL", "LegR"]:
			var leg := _model.get_node_or_null(name_) as Node3D
			if leg:
				hips += leg.position.y
				legs += 1
				leg.hide()
		if legs > 0: _window_hip.y = hips / legs
		if _rig:
			_window_hip.y = _rig_hip_y
			for side in ["L", "R"]:      # one skinned mesh: the legs fold away into the hips (they used to be separate nodes, hidden)
				var ti := _rig.skel.find_bone("Thigh." + side)
				if ti < 0:
					ti = _rig.skel.find_bone("Thigh_" + side)
				if ti >= 0:
					_rig.skel.set_bone_pose_scale(ti, Vector3.ONE * 0.001)
		# Cache conservative torso mesh bounds, including belly/belt: hip anchoring alone
		# says nothing about the flesh below the sill during a turn.
		for part in _model.get_children():
			if not part is MeshInstance3D: continue
			var bounds: AABB = part.get_aabb()
			var corners := PackedVector3Array()
			var bottom := INF
			var top := -INF
			for corner in 8:
				var point: Vector3 = part.transform * bounds.get_endpoint(corner)
				corners.append(point)
				bottom = minf(bottom, point.y)
				top = maxf(top, point.y)
			if bottom < _window_hip.y + .15 and top > _window_hip.y - .2:
				_window_body_points.append_array(corners)
		if _model.has_meta("waist_box"):      # pre-posed Tripo body: the belly slab measured from its torso mesh
			_window_body_points.append_array(_model.get_meta("waist_box"))
		_base = .08 - _window_hip.y
		_duck_depth = .24
		_window_yaw = WINDOW_YAW_CENTER + WINDOW_YAW_LIMIT * float(facing)
		if _gun_pivot: _window_gun_z = _gun_pivot.position.z
		if _arm_b:
			_window_arm_z = _arm_b.position.z
			var hand := _arm_b.find_child("Support_hand", true, false) as MeshInstance3D
			if hand: _window_hand = hand.transform * hand.get_aabb().get_center()
	var wr := randf()
	weapon = "pistol" if wr < 0.3 else ("rifle" if wr < 0.55 else "shotgun")
	var sr := randf()
	style = "up" if sr < 0.06 else ("straight" if sr < 0.16 else "reactive")
	_talker = randf() < 0.4
	var w: Array = WEAPONS[weapon]
	_max_ammo = w[0]
	_ammo = _max_ammo
	_dmg = w[1]
	_interval = w[2]
	_reload_time = w[3]
	if _gun_pivot and not _rig:
		var barrel := _gun_pivot.find_child("barrel", true, false) as Node3D
		var stock := _gun_pivot.find_child("stock", true, false) as Node3D
		if stock:
			stock.scale.x = w[6]
			stock.position.x = w[7]
		if barrel:
			_hinge = Node3D.new()
			_hinge.position = Vector3(0.62, 0, 0.0)
			_gun_pivot.add_child(_hinge)
			barrel.reparent(_hinge, true)
			barrel.scale.x = w[4]
			barrel.position.x = w[5]
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.8, 1.5, 0.8)
	cs.shape = b
	cs.position.y = 0.75
	add_child(cs)
	if mode == "window" and _gun_pivot:
		# Keep the same shoulder and hands throughout the sweep.
		_gun_pivot.position.z = _window_gun_z * .65
		if _arm_b: _arm_b.position.z = _window_arm_z * .35
		for mesh: MeshInstance3D in _gun_pivot.find_children("*", "MeshInstance3D", true, false):
			var local := _model.global_transform.affine_inverse() * mesh.global_transform
			for corner in 8:
				_window_weapon_points.append(local * mesh.get_aabb().get_endpoint(corner))
		if _model.has_meta("weapon_points"):      # the gun is part of the Tripo torso mesh
			_window_weapon_points.append_array(_model.get_meta("weapon_points"))
		_window_right_yaw = _window_frame_yaw(1)
		_window_left_yaw = _window_frame_yaw(-1)
		_window_yaw = _window_right_yaw if facing > 0 else _window_left_yaw
	_set_duck(0.0 if mode == "stand" else IDLE_DUCK)
	if mode == "window": _window_pose(0.0, 1.0)

# The skinned neighbour's gun: the old hunting gun in a GunPivot by the right shoulder (the aim code turns it), the hands put on its grip
# and fore-end by a TwoBoneIK3D per arm, elbows down and out.
func _rig_gun() -> void:
	var skel := _rig.skel
	var to_model := _model.global_transform.affine_inverse() * skel.global_transform
	var bone_at := func(n: String) -> Vector3:
		var i := skel.find_bone(n)
		if i < 0:
			i = skel.find_bone(n.replace(".", "_"))
		return to_model * skel.get_bone_global_rest(i).origin if i >= 0 else Vector3.ZERO
	var sh_r: Vector3 = bone_at.call("UpperArm.R")
	var sh_l: Vector3 = bone_at.call("UpperArm.L")
	_rig_hip_y = (bone_at.call("Hips") as Vector3).y
	_gun_pivot = Node3D.new()
	_gun_pivot.name = "GunPivot"
	_gun_pivot.position = Vector3(sh_r.x + 0.1, sh_r.y + 0.03, lerpf(sh_r.z, sh_l.z, 0.4))
	_model.add_child(_gun_pivot)
	var gun := Art.model("flintlock")
	if gun == null:
		return
	gun.scale = Vector3.ONE * 0.8
	gun.position = Vector3(0.4, 0.0, 0.0)      # the butt (x -0.5 on the model) at the shoulder
	_gun_pivot.add_child(gun)
	var grip_r := Node3D.new()
	grip_r.position = Vector3(-0.3, -0.06, 0.0)      # behind the hammer
	gun.add_child(grip_r)
	var grip_l := Node3D.new()
	grip_l.position = Vector3(0.05, -0.05, 0.0)      # the fore-end
	gun.add_child(grip_l)
	var poles := []
	for k in 2:
		var pole := Node3D.new()
		var side := sh_r if k == 1 else sh_l
		pole.position = Vector3(side.x - 0.1, side.y - 0.45, side.z * 2.0)
		_model.add_child(pole)
		poles.append(pole)
	_rig_ik = TwoBoneIK3D.new()
	_rig_ik.name = "HandsOnGun"
	skel.add_child(_rig_ik)
	_rig_ik.set_setting_count(2)
	for k in 2:
		var s: String = ["L", "R"][k]
		for part in [["root", "UpperArm."], ["middle", "ForeArm."], ["end", "Hand."]]:
			var i := skel.find_bone(String(part[1]) + s)
			if i < 0:
				i = skel.find_bone(String(part[1]) + "_" + s)
			_rig_ik.call("set_%s_bone" % part[0], k, i)
		_rig_ik.set_target_node(k, _rig_ik.get_path_to(grip_l if k == 0 else grip_r))
		_rig_ik.set_pole_node(k, _rig_ik.get_path_to(poles[k]))

func can_be_hit() -> bool:
	return not dead and not dormant and not protected and _duck < HIT_DUCK and (mode != "window" or _window_exposure > .6)

# Waiting for phase 2: invisible, untargetable and idle.
func make_protected() -> void:
	protected = true
	_base = 0.5
	_set_duck(_duck)

# The cover collapsed: drop the gun, run along the street to the nearest front door and vanish into the house.
var fleeing := false

func flee_to_house(door_x: float, door_z: float) -> void:
	if dead or fleeing or dormant:
		return
	fleeing = true
	protected = false
	remove_from_group("npc")
	collision_layer = 0
	set_physics_process(false)
	if _gun_pivot:
		_gun_pivot.visible = false
	if _arm_b:
		_arm_b.visible = false
	if _rig_ik:
		_rig_ik.active = false      # the gun is dropped: the hands are free to swing
	if not _rig:
		Art.set_civilian_pose(_model, true)
	else:
		for side in ["L", "R"]:      # a window neighbour gets his legs back to run
			var ti := _rig.skel.find_bone("Thigh." + side)
			if ti >= 0:
				_rig.skel.set_bone_pose_scale(ti, Vector3.ONE)
		if _loco_idle == null:
			_loco_idle = Locomotion.new(_model, "panic")
		_rig.carry = 0.0
	say("Do baráku!", 1.6)
	var dir := signf(door_x - global_position.x)
	_model.scale = Vector3(dir if dir != 0.0 else float(facing), 1.0, 1.0) * _scale_k
	_model.rotation.z = 0.0
	_model.position = Vector3.ZERO
	var legl := _model.get_node_or_null("LegL") as Node3D
	var legr := _model.get_node_or_null("LegR") as Node3D
	var run_to := Vector3(door_x, global_position.y, 0.6)
	var at_door := Vector3(door_x, global_position.y, door_z)
	var d1 := global_position.distance_to(run_to)
	var dur := (d1 + run_to.distance_to(at_door)) / 5.5
	var from := global_position
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var along := t * (d1 + run_to.distance_to(at_door))
		global_position = from.lerp(run_to, along / maxf(d1, 0.01)) if along < d1 else run_to.lerp(at_door, (along - d1) / maxf(run_to.distance_to(at_door), 0.01))
		var sw := sin(t * dur * 16.0) * 0.9
		if legl: legl.rotation.z = sw
		if legr: legr.rotation.z = -sw
		if _rig and _loco_idle:      # the skinned body runs for real (physics process is off while fleeing)
			var d := get_process_delta_time()
			_loco_idle.update(d, 5.5, true, 0.0)
			_rig.update(d, _loco_idle)
		_model.position.y = absf(cos(t * dur * 16.0)) * 0.08
		_model.rotation.z = -0.12 * dir, 0.0, 1.0, dur)
	# C1: in through the door, not gone in a puff - he slips in (shrinks into the doorway) and the door bangs shut
	tw.tween_property(_model, "scale", _model.scale * Vector3(1.0, 1.0, 0.2), 0.18)
	tw.parallel().tween_property(self, "global_position:z", door_z - 0.6, 0.18)
	tw.tween_callback(func():
		visible = false
		Sfx.play_at("door", global_position.x, -8.0, randf_range(0.9, 1.1)))

func set_dormant(on: bool) -> void:
	dormant = on
	visible = not on
	set_physics_process(not on)
	collision_layer = 0 if on else 8
	if on:
		remove_from_group("npc")
	else:
		add_to_group("npc")

func _set_duck(v: float) -> void:
	_duck = v
	_model.position.y = _base - _duck_depth * v

func _physics_process(delta: float) -> void:
	if dead:
		return
	if mode == "stand":
		_breath += delta
		_model.scale = Vector3(float(facing), 1.0 + 0.012 * sin(_breath * 2.2), 1.0)
		_kick_v += (-_kick * 220.0 - _kick_v * 14.0) * delta
		_kick += _kick_v * delta
		_model.rotation.z = -_kick * facing + 0.02 * sin(_breath * 1.1)      # a slow sway on the spot
		_life(delta)
		return
	_timer -= delta
	_scan_in -= delta
	if _scan_in <= 0.0:
		_scan_in = 0.3
		_target = _find_target()
	var threatened := _target != null
	_threat = threatened
	if armed:
		_armed_logic(delta, threatened)
	else:
		_civilian_logic(delta, threatened)
	if _gun_pivot:
		_gun_pivot.rotation.z -= _applied_jump
		if _state == "reload":
			_animate_reload()
		else:
			_gun_pivot.rotation.z = lerp_angle(_gun_pivot.rotation.z, _pose_angle(), clampf(delta * 12.0, 0.0, 1.0))
			if _hinge:
				_hinge.rotation.z = lerpf(_hinge.rotation.z, 0.0, delta * 18.0)
		if _arm_b and _gun_pivot.visible and mode != "window":
			_arm_b.rotation.z = lerp_angle(_arm_b.rotation.z, _gun_pivot.rotation.z + PI / 2.0, clampf(delta * 16.0, 0.0, 1.0))
	_kick_v += (-_kick * 220.0 - _kick_v * 14.0) * delta
	_kick += _kick_v * delta
	_gun_jump = lerpf(_gun_jump, 0.0, minf(delta * 10.0, 1.0))
	if _gun_pivot:
		_gun_pivot.rotation.z += _gun_jump
		_applied_jump = _gun_jump
	_breath += delta
	var wob := 1.0 + 0.012 * sin(_breath * 2.2)
	_model.scale = Vector3(float(facing), wob, 1.0) * _scale_k
	if mode == "window":
		_window_pose(delta, wob)
	else:
		_model.rotation.z = -_kick * facing
	_life(delta)
	_bubble_check()

# Withdraw before changing sides; keep the hips anchored to the actual sill.
# The turn is a real rotation, not a one-frame mirrored silhouette.
func _window_pose(delta: float, breath: float) -> void:
	var desired_yaw := _window_right_yaw if facing > 0 else _window_left_yaw
	_window_turning = absf(_window_yaw - desired_yaw) > .025
	var exposure := 1.0 if _state == "peek" else (.35 if _state == "idle" else .05)
	if _window_turning:
		exposure = .05
		if _window_exposure < .24:
			var turn_offset := _window_yaw - desired_yaw
			var turn_step := (_window_yaw_v + 6.0 * turn_offset) * delta
			var turn_decay := exp(-6.0 * delta)
			_window_yaw = desired_yaw + (turn_offset + turn_step) * turn_decay
			_window_yaw_v = (_window_yaw_v - 6.0 * turn_step) * turn_decay
	else:
		_window_yaw = desired_yaw
		_window_yaw_v = 0.0
	# Critically damped motion starts and stops softly, including interrupted peeks.
	var rate := 11.0 if exposure > _window_exposure else 14.0
	var offset := _window_exposure - exposure
	var step := (_window_exposure_v + rate * offset) * delta
	var decay := exp(-rate * delta)
	_window_exposure = exposure + (offset + step) * decay
	_window_exposure_v = (_window_exposure_v - rate * step) * decay
	_pitch = lerpf(.02, .10, _window_exposure)
	var roll := clampf(-_kick, -.045, .045)
	var basis_ := Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.UP, _window_yaw) * Basis(Vector3.BACK, roll)
	basis_ = basis_.scaled_local(Vector3(1, breath, 1)) * WINDOW_SCALE
	# The rifle stays in its authored hands: no side swap, no independent yaw.
	if _gun_pivot: _gun_pivot.rotation.y = 0.0
	if _arm_b and _gun_pivot:
		var reach := .5
		var grip := _gun_pivot.transform * Vector3(reach, -.04, 0)
		var to_grip := grip - _arm_b.position
		var hand_pose := Quaternion(_window_hand.normalized(), to_grip.normalized())
		_arm_b.quaternion = _arm_b.quaternion.slerp(hand_pose, 1.0 - exp(-14.0 * delta))
	var anchor := Vector3(0, .08 - _duck_depth * _duck, lerpf(-.40, -.14, _window_exposure))
	# Below the opening, every torso vertex must remain behind the inner
	# facade. Check edge/sill intersections too, not just vertex endpoints.
	var front := _window_body_front(basis_, anchor.y)
	if front != -INF:
		anchor.z = minf(anchor.z, _window_wall_z - .06 - front)
	_model.transform = Transform3D(basis_, anchor - basis_ * _window_hip)

func _window_frame_yaw(direction: int) -> float:
	# Bound the whole held assembly, including barrel and stock, by the
	# inner jambs. Leave room for recoil; rotation belongs to the body only.
	var low := 0.0
	var high := WINDOW_YAW_LIMIT
	for iteration in 12:
		var angle := (low + high) * .5
		var yaw_basis := Basis(Vector3.UP, WINDOW_YAW_CENTER + angle * direction)
		var fits := true
		for point in _window_weapon_points:
			if absf((yaw_basis * (point - _window_hip)).x) * WINDOW_SCALE > .53:
				fits = false
				break
		if fits: low = angle
		else: high = angle
	return WINDOW_YAW_CENTER + low * direction

func _window_body_front(body_basis: Basis, hip_y: float) -> float:
	# Reserve 14 cm above the sill too, avoiding a depth jump as the waist
	# clears the opening. Clip conservative mesh bounds; include crossings:
	# an edge can cut the wall even when neither endpoint lies inside it.
	var front := -INF
	for start in range(0, _window_body_points.size(), 8):
		var corners := PackedVector3Array()
		for i in 8:
			var point := body_basis * (_window_body_points[start+i] - _window_hip)
			point.y += hip_y
			corners.append(point)
			if point.y <= .18: front = maxf(front, point.z)
		for i in 8:
			for j in range(i+1, 8):
				var a := corners[i]
				var b := corners[j]
				if (a.y < .18 and b.y > .18) or (b.y < .18 and a.y > .18):
					front = maxf(front, a.lerp(b, (.18-a.y)/(b.y-a.y)).z)
	return front

func _window_ready() -> bool:
	var desired_yaw := _window_right_yaw if facing > 0 else _window_left_yaw
	return absf(_window_yaw - desired_yaw) < .025 and _window_exposure > .88 and (_gun_pivot == null or absf(_gun_pivot.rotation.y) < .05)

# Small signs of life: the head glances around (and follows the hero when he is near), standing ones shift their weight from foot to foot.
func _life(delta: float) -> void:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = randf_range(1.5, 4.5)
		_look_goal = randf_range(-0.6, 0.6)
		var pl := Game.player as Node3D
		if pl and absf(pl.global_position.x - global_position.x) < 8.0 and randf() < 0.6:
			_look_goal = clampf((pl.global_position.x - global_position.x) * float(facing) * 0.25, -0.7, 0.7)
	_look = lerpf(_look, _look_goal, minf(delta * 3.0, 1.0))
	if _head:
		_head.rotation.y = _look
		_head.rotation.z = sin(_breath * 0.9) * 0.03
	if _loco_idle:
		# a scripted stroll or run (tweened position) is turned into real steps: speed along the facing drives the walk cycle
		var spd := 0.0
		var fwd := global_transform.basis.x * float(facing)      # the way he faces (a scripted walk into the depth turns the whole node)
		if _have_x and delta > 0.0:
			spd = (global_position - _last_pos).dot(fwd) / delta
		_last_pos = global_position
		_have_x = true
		var accel := (spd - _loco_idle._speed_s) / maxf(delta, 0.001)
		_loco_idle.update(delta, spd, true, 0.0, 0.0, clampf(accel, -20.0, 20.0))
		if _rig:
			_rig.head_look = _look / 0.7
			_rig.gesture = [gesture_l, gesture_r]
			_rig.carry = 1.0 if _rig_ik else 0.0      # aiming: the arms stay out front, the IK puts the hands on the gun
			_rig.update(delta, _loco_idle)
			if mode == "stand":      # window and cover place the whole model themselves
				_model.position.y = _loco_idle.body_y
				_model.rotation.z += -_loco_idle.lean * float(facing) * clampf(absf(spd) / 3.0, 0.0, 1.0)
			return
		var ll := _model.get_node_or_null("LegL") as Node3D
		var lr := _model.get_node_or_null("LegR") as Node3D
		if ll:
			ll.rotation.z = _loco_idle.thigh[0]
			Rig.set_knee(ll, _loco_idle.flex[0])
		if lr:
			lr.rotation.z = _loco_idle.thigh[1]
			Rig.set_knee(lr, _loco_idle.flex[1])
		var running := clampf(absf(spd) / 3.0, 0.0, 1.0)
		var al := _model.get_node_or_null("ArmL") as Node3D
		var ar := _model.get_node_or_null("ArmR") as Node3D
		var k: float = float(_loco_idle.style.arm)
		if al:
			al.rotation.z = lerpf(al.rotation.z, -_loco_idle.thigh[0] * k, minf(delta * 20.0, 1.0)) if running > 0.05 else lerpf(al.rotation.z, gesture_l, minf(delta * 8.0, 1.0))
		if ar:
			ar.rotation.z = lerpf(ar.rotation.z, -_loco_idle.thigh[1] * k, minf(delta * 20.0, 1.0)) if running > 0.05 else lerpf(ar.rotation.z, gesture_r, minf(delta * 8.0, 1.0))
		_model.position.y = _loco_idle.body_y
		_model.rotation.z += -_loco_idle.lean * float(facing) * running

# --- speech bubble: shouted once when the hero comes near
func _bubble_check() -> void:
	if _bubbled or mode == "stand" or Game.state != Game.State.PLAY or bubbles_open >= 2:
		return
	if not _talker:
		_bubbled = true
		return
	var pl := Game.player as Node3D
	if pl == null:
		return
	if absf(pl.global_position.x - global_position.x) < BUBBLE_RANGE and absf(pl.global_position.y - global_position.y) < 3.5:
		_bubbled = true
		if _deck.is_empty():      # C1: a shuffled deck, no line twice before the others
			_deck = LINES.duplicate()
			_deck.shuffle()
		say(String(_deck.pop_back()))

func _close_bubble() -> void:
	if is_instance_valid(_bubble_node):
		if _bubble_tw:
			_bubble_tw.kill()
		bubbles_open = maxi(bubbles_open - 1, 0)
		_bubble_node.queue_free()
	_bubble_node = null

func say(text: String, seconds := 3.6) -> void:
	_close_bubble()      # one bubble per neighbour, so the open counter always matches
	bubbles_open += 1
	var root := Node3D.new()
	root.position = Vector3(0, 2.5, 0.35)
	add_child(root)
	_bubble_node = root
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	quad.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.98, 0.9, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mat.render_priority = 10
	quad.material_override = mat
	root.add_child(quad)
	var tail := MeshInstance3D.new()
	var tm := QuadMesh.new()
	tm.size = Vector2(0.2, 0.2)
	tail.mesh = tm
	tail.material_override = mat
	root.add_child(tail)
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = BUBBLE_PX
	l.width = 360.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	l.no_depth_test = true
	l.render_priority = 11
	l.modulate = Color(0.1, 0.06, 0.04)
	l.outline_size = 0
	root.add_child(l)
	var px := ThemeDB.fallback_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, 360.0, 40)
	var sz := Vector2(minf(px.x, 360.0), px.y) * BUBBLE_PX
	qm.size = Vector2(sz.x + 0.3, sz.y + 0.2)
	tail.position = Vector3(0, -(sz.y + 0.2) / 2.0 - 0.02, 0)
	tail.rotation_degrees.z = 45.0
	root.scale = Vector3.ONE * 0.2
	var tw := create_tween()
	_bubble_tw = tw
	tw.tween_property(root, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds)
	tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(func():
		bubbles_open = maxi(bubbles_open - 1, 0)
		_bubble_node = null
		root.queue_free())

func _exit_tree() -> void:
	if is_instance_valid(_bubble_node):
		bubbles_open = maxi(bubbles_open - 1, 0)

# --- break-action reload: tilt the gun down, snap the barrel open, eject the shells, load, snap shut
func _animate_reload() -> void:
	var t := _reload_t
	var down := -.4 if mode == "window" else (-1.15 if weapon != "pistol" else -0.45)
	var open := -0.6 if weapon != "pistol" else 0.0
	if t < 0.3:
		var k := t / 0.3
		_gun_pivot.rotation.z = lerpf(_gun_pivot.rotation.z, down, 0.3)
		if _hinge:
			_hinge.rotation.z = lerpf(0.0, open, k)
	elif t < _reload_time - 0.25:
		_gun_pivot.rotation.z = down + sin(t * 14.0) * 0.04
		if _hinge:
			_hinge.rotation.z = open
		if not _ejected and t > 0.4:
			_ejected = true
			var at := _gun_pivot.global_position + Vector3(0.4 * facing, -0.2, 0)
			Fx.burst(at, Color(0.85, 0.2, 0.15), 4, 1.6, 0.045, 0.5)
			Fx.burst(at, Color(0.9, 0.75, 0.3), 3, 1.2, 0.035, 0.5)
			Sfx.play_at("rummage", global_position.x, -8.0, 1.6)
	else:
		var k := (t - (_reload_time - 0.25)) / 0.25
		_gun_pivot.rotation.z = lerpf(down, 0.0, clampf(k, 0.0, 1.0))
		if _hinge:
			_hinge.rotation.z = lerpf(open, 0.0, minf(k * 2.0, 1.0))

# Where the gun points: the style decides between always up, always level and "raise it when robots come".
func _pose_angle() -> float:
	if mode == "window" and (_state != "peek" or _window_turning):
		return .05
	var aimed := atan2(_aim_dir.y, absf(_aim_dir.x))
	match style:
		"up":
			return aimed if (_state == "peek" and _target and is_instance_valid(_target) and _target.kind == "drone") else 0.95
		"straight":
			return 0.0
	if _state == "peek":
		return aimed
	return 0.12 if _threat else -0.6

func _find_target() -> Enemy:
	# Finish aiming at a valid target rather than swapping sides every scan.
	if mode == "window" and is_instance_valid(_target) and not _target.dead and absf(_target.global_position.z - global_position.z) <= 30.0:
		var delta_ := _target.global_position - global_position
		if Vector2(delta_.x, delta_.y).length() < RANGE and absf(delta_.y) < 7 and _ray_clear(_target):
			return _target
	var best: Enemy = null
	var best_d := RANGE
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or absf(e.global_position.z - global_position.z) > 30.0:      # C1: the mall interior stands at the same x, 400 m off in z: the street's neighbours shot into it from off screen
			continue
		var dx := e.global_position.x - global_position.x
		var dy := e.global_position.y - global_position.y
		var d := Vector2(dx, dy).length()
		if d < best_d and absf(dy) < 7.0:
			if absf(dx) > 0.4 and not _ray_clear(e):
				continue
			best_d = d
			best = e
	return best

func _ray_clear(e: Enemy) -> bool:
	var from := global_position + Vector3(0, 1.1, 0)
	var to := Vector3(e.global_position.x, e.aim_point().y, global_position.z)
	if mode == "window":
		from = _window_muzzle() if _window_exposure > .8 else global_position + Vector3(0,.6,.8)
		to = e.aim_point() # sight leaves the opening towards the street, not along the wall
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _armed_logic(delta: float, threatened: bool) -> void:
	match _state:
		"idle":
			_set_duck(lerpf(_duck, IDLE_DUCK, delta * 6.0))
			if _ammo <= 0:
				_start_reload()
			elif threatened and _timer <= 0.0:
				_state = "peek"
				_timer = 0.35
				_shots_left = mini(_ammo, 3 if weapon == "pistol" else 2)
		"peek":
			_set_duck(lerpf(_duck, 0.0, delta * 14.0))
			if _target and is_instance_valid(_target) and not _target.dead:
				var d := _target.aim_point() - (global_position + Vector3(0, 1.1, 0))
				_aim_dir = Vector2(d.x, d.y).normalized()
				if absf(d.x) > 0.1:
					facing = 1 if d.x > 0.0 else -1
			if _timer <= 0.0:
				if _target and is_instance_valid(_target) and not _target.dead and _ammo > 0:
					if mode == "window" and not _window_ready():
						return
					if mode == "window" and not _ray_clear(_target):
						_target = null
						return
					_fire()
					_ammo -= 1
					_shots_left -= 1
					_timer = _interval
				else:
					_shots_left = 0
				if _shots_left <= 0 or _target == null or _ammo <= 0:
					_state = "duck"
					_timer = randf_range(0.7, 1.3)
		"duck":
			_set_duck(lerpf(_duck, MAX_DUCK, delta * 16.0))
			if _timer <= 0.0:
				_state = "idle"
				_timer = randf_range(0.1, 0.5)
		"reload":
			_set_duck(lerpf(_duck, 0.45, delta * 10.0))
			_reload_t += delta
			if _reload_t >= _reload_time:
				_ammo = _max_ammo
				_state = "idle"
				_timer = randf_range(0.1, 0.4)
				Sfx.play_at("reload", global_position.x, -9.0, 1.2)

func _start_reload() -> void:
	_state = "reload"
	_reload_t = 0.0
	_ejected = false

func _civilian_logic(delta: float, threatened: bool) -> void:
	if threatened:
		_set_duck(lerpf(_duck, MAX_DUCK, delta * 8.0))
		if _timer <= 0.0:
			_timer = randf_range(3.0, 5.0)
			_state = "peek"
	else:
		_set_duck(lerpf(_duck, 0.15, delta * 4.0))
		_timer = 1.0
	if _state == "peek":
		_set_duck(lerpf(_duck, 0.1, delta * 10.0))
		if _timer < 2.6:
			_state = "idle"

func _window_muzzle() -> Vector3:
	if _model.has_meta("muzzle"):
		return _model.global_transform * _model.get_meta("muzzle")
	if _hinge:
		var barrel := _hinge.find_child("barrel", true, false) as MeshInstance3D
		if barrel:
			var bounds := barrel.get_aabb()
			return barrel.global_transform * Vector3(bounds.end.x, bounds.get_center().y, bounds.get_center().z)
	return _gun_pivot.global_position if _gun_pivot else global_position + Vector3(0,.6,.6)

func _fire() -> void:
	var from := global_position + Vector3(0, 1.1, 0)
	if _gun_pivot:
		from = _gun_pivot.global_position
	if mode == "window": from = _window_muzzle()
	var aim := _target.aim_point()
	aim.z = from.z
	var dir: Vector3
	var end: Vector3
	var muzzle: Vector3
	if style == "up" and _target.kind != "drone":
		# panicked shot into the sky: pretty, harmless
		dir = Vector3(facing * 0.45, 1.0, 0.0).normalized()
		end = from + dir * 7.0
	else:
		if style == "straight":
			aim.y = from.y
		var err := Vector3(randf_range(-0.55, 0.55), randf_range(-0.45, 0.45), 0.0)
		dir = ((aim + err) - from).normalized()
		end = from + dir * (RANGE + 3.0)
		# hit test against the target's circle
		var to_t := aim - from
		var along := to_t.dot(dir)
		var perp := (to_t - dir * along).length()
		if along > 0.0 and perp < 0.65 and is_instance_valid(_target):
			end = from + dir * along
			_target.take_damage(_dmg, "npc", self)
	muzzle = from if mode == "window" else from + dir * (0.7 if weapon == "pistol" else 1.0) * (_gun_pivot.scale.x if _gun_pivot else 1.0)
	# the aliens are drawn on the road: tracers lean toward it, and reach the target's drawn depth
	var zt: float = _target.visual_point().z if (_target and is_instance_valid(_target)) else from.z + 1.0
	end.z = from.z + (zt - from.z) * minf(1.0, (end - from).length() / maxf((aim - from).length(), 0.1))
	_kick_v -= 5.0
	_gun_jump = 0.4
	Fx.tracer(muzzle, end, Color(1.0, 0.9, 0.6), 0.035, 0.12)
	Fx.burst(muzzle, Color(0.9, 0.9, 0.95), 4, 1.2, 0.08, 0.5, -0.5)
	Sfx.play_at("npc_shot", global_position.x, -4.0, 1.25 if weapon == "pistol" else (0.85 if weapon == "rifle" else 1.0))

func take_damage(amount: int, _kind := "") -> void:
	if dead:
		return
	health -= amount
	_kick_v -= 9.0
	Fx.burst(global_position + Vector3(0, 0.9, 0), Color(1, 0.4, 0.3), 6, 3.0, 0.06, 0.3)
	if health <= 0:
		_die()
	elif armed and _state != "reload":
		_state = "duck"
		_timer = 1.0

func _die() -> void:
	dead = true
	remove_from_group("npc")
	Game.npcs_alive -= 1
	Sfx.play_at("hurt", global_position.x, -4.0, 1.2)
	Fx.burst(global_position + Vector3(0, 0.9, 0), Color(1, 0.6, 0.5), 12, 4.0, 0.08, 0.5)
	var tw := create_tween()
	tw.tween_property(_model, "rotation:z", -PI / 2.0, 0.4)
	tw.parallel().tween_property(_model, "scale", Vector3(0.01, 0.01, 0.01), 0.6)
	tw.tween_callback(func(): _model.visible = false)
	Game.say("Ztratili jsme souseda!", 1.8)
