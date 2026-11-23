class_name UvCommittee
extends RefCounted
# The three officials of the briefing (UvScene) come alive: they stand up to receive the hero and sit down, look at whoever speaks (the chairman at first
# looks at his papers and turns the pages, as if nothing happened), turn over their shoulders to the slides, flinch at the blast and stare at the window
# (the chairman adjusts his tie), stamp the registration, push the carbine across the table and the chairman stands for the last order. They talk with
# their mouths and their hands, blink, breathe, lean in when they speak and push their chairs back when they rise. Pure motion on named pivots, so a
# better model of the officials only has to keep them (a Tripo model sets root meta "tripo_official": its pivots then sit at the standing height): every official root has "Body" (hips), "Head" (child of Body), "ArmL" and "ArmR" (shoulder pivots,
# children of the root). Optional: "Chair" (slides back when standing), "ArmR/Stamp" (shown while stamping), "Paper" (typewriter carriage),
# meshes under Head with meta uv_part = "eye" (blink) / "mouth" (talk).
#
# Contract: arm pivots point +z (forward along the table) at rest, rotation.x < 0 raises the hand, > 0 lowers it; the root faces +z (the camera).

class Official extends RefCounted:
	var kind := ""
	var root: Node3D
	var body: Node3D
	var head: Node3D
	var arm_l: Node3D
	var arm_r: Node3D
	var chair: Node3D
	var paper: Node3D
	var stamp: Node3D
	var x := 0.0
	var stand := 0.0          # 0 sitting .. 1 standing
	var stand_prev := 0.0
	var rise_lean := 0.0      # anticipation: the body tips forward while getting up / sitting down
	var yaw_body := 0.0
	var yaw_head := 0.0
	var pitch_head := 0.0
	var gl := 0.0             # arm goals (gestures), added to the idle motion
	var gr := 0.0
	var sl := 0.0             # sideways arm goals (reaching left / right), rotation.y
	var sr := 0.0
	var flinch := 0.0
	var talking := false
	var talk := 0.0           # 0 .. 1 eased: mouth, hand beats and lean
	var typing := 0.0         # 0 .. 1: hands on the keys / pen on paper
	var blink_in := 2.0       # seconds until the next blink
	var blink := 0.0          # 0 open .. 1 shut
	var tilt := 0.0           # listening head tilt
	var parts := false        # eyes / mouth looked up (the finish pass adds them after register)
	var eyes: Array[Node3D] = []
	var mouths: Array[Node3D] = []
	var rise := 0.55          # how far the hips rise from seated to standing (Tripo officials: legs stay straight, the rise is small)
	var body_y := 0.75        # seated hip pivot height above the root
	var arm_y := 1.07         # seated shoulder pivot height above the root

const BODY_Y := 0.75           # hip pivot height above the root (seated)
const STAND_RISE := 0.55
const TRIPO_RISE := 0.28       # Tripo officials: Body / ArmL / ArmR pivots sit at their STANDING height in the model, seated is this much lower
const ARM_Y := 1.07            # shoulder pivot height above the root (hands on the table)
const WINDOW := Vector3(-7.5, 2.6, -0.6)      # the blast flashes through this window (room space)

var scene: Node
var room: Node3D
var hero: Node3D
var officials := {}            # kind -> Official
var speaker := ""
var mode := "hero"             # "hero": everybody looks at the speaker / the hero, "screen": over the shoulder at the slides
var chair_looks_down := true   # the chairman reads his papers until it is serious
var page: Node3D               # the chairman's loose page (hinged on its edge): he turns it now and then while he reads
var clock := 0.0
var startle := 0.0            # after the blast everybody stares at the window for a moment
var _page_in := 2.2
var _page_side := 1.0

func _init(owner_scene: Node, room_node: Node3D) -> void:
	scene = owner_scene
	room = room_node

func register(kind: String, root: Node3D) -> void:
	var o := Official.new()
	o.kind = kind
	o.root = root
	o.x = root.position.x
	o.body = root.get_node("Body") as Node3D
	o.head = o.body.get_node("Head") as Node3D
	o.arm_l = root.get_node("ArmL") as Node3D
	o.arm_r = root.get_node("ArmR") as Node3D
	o.chair = root.get_node_or_null("Chair") as Node3D
	o.paper = root.get_node_or_null("Paper") as Node3D
	o.stamp = o.arm_r.get_node_or_null("Stamp") as Node3D
	if o.stamp:
		o.stamp.visible = false
	if root.has_meta("tripo_official"):
		o.rise = TRIPO_RISE
		o.body_y = o.body.position.y - TRIPO_RISE
		o.arm_y = o.arm_l.position.y - TRIPO_RISE
	o.blink_in = 1.0 + absf(o.x) * 0.3 + randf() * 2.0
	if root.has_meta("tripo_official") and not "--no-uv-elbows" in OS.get_cmdline_user_args():
		Rig.split_arm(o.arm_l)      # N1 (playtest): the baked arms get an elbow (after the Stamp lookup: it moves onto the forearm)
		Rig.split_arm(o.arm_r)
	officials[kind] = o

func rise_all() -> void:
	var tw := _tween().set_parallel(true)
	var i := 0
	for o: Official in officials.values():
		# a ragged rise: the chairman last and slowest
		var late := 0.45 if o.kind == "chair" else 0.12 * i
		tw.tween_property(o, "stand", 1.0, 0.8 if o.kind == "chair" else 0.6).set_delay(late).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	Sfx.play("rummage", -10.0, 0.8)

func stand_all(on: bool) -> void:
	for o: Official in officials.values():
		o.stand = 1.0 if on else 0.0

# ------------------------------------------------------------------ the per-frame motion

func process(delta: float) -> void:
	clock += delta
	startle = maxf(startle - delta, 0.0)
	var k := minf(delta * 5.0, 1.0)
	var hero_local := room.to_local(hero.global_position) if is_instance_valid(hero) else Vector3(-3.4, 0.15, 3.2)
	for o: Official in officials.values():
		if not o.parts:
			_find_parts(o)
		var look := _gaze(o, hero_local)
		o.yaw_body = clampf(look.x * 0.35, -0.55, 0.55)
		o.yaw_head = clampf(look.x - o.yaw_body, -1.25, 1.25)
		o.pitch_head = look.y
		o.talk = move_toward(o.talk, 1.0 if o.talking else 0.0, delta * 4.0)
		# getting up / sitting down: the body tips forward against the motion (anticipation), the chair slides back
		var stand_v := (o.stand - o.stand_prev) / maxf(delta, 0.001)
		o.stand_prev = o.stand
		o.rise_lean = lerpf(o.rise_lean, clampf(absf(stand_v) * 0.22, 0.0, 0.4), minf(delta * 10.0, 1.0))
		var breathe := sin(clock * 1.9 + o.x * 1.7)
		o.body.position.y = o.body_y + o.rise * o.stand - 0.1 * o.flinch * (1.0 - o.stand) + 0.006 * breathe
		o.body.rotation.y = lerpf(o.body.rotation.y, o.yaw_body, k)
		o.body.rotation.x = o.rise_lean + 0.1 * o.talk + 0.05 * o.flinch * sin(clock * 22.0)
		o.body.rotation.z = sin(clock * 34.0) * 0.09 * o.flinch + sin(clock * 0.9 + o.x) * 0.012
		o.body.scale = Vector3(1.0 + 0.01 * breathe, 1.0 + 0.008 * breathe, 1.0 + 0.012 * breathe)
		if o.chair:
			o.chair.position.z = lerpf(o.chair.position.z, -0.32 * o.stand, minf(delta * 8.0, 1.0))
			o.chair.rotation.y = 0.12 * o.stand * (1.0 if o.x <= 0.0 else -1.0)
		# head: yaw toward the gaze target, a nod while speaking, a tilt while listening, a twitch at the blast
		o.head.rotation.y = lerpf(o.head.rotation.y, o.yaw_head, minf(delta * (12.0 if startle > 0.0 else 5.0), 1.0))
		var nod := (sin(clock * 6.5 + o.x) * 0.06 + sin(clock * 2.3) * 0.03 + 0.03) * o.talk
		o.head.rotation.x = lerpf(o.head.rotation.x, o.pitch_head + nod, k)
		var tilt_goal := 0.0 if o.talking else 0.1 * sin(clock * 0.37 + o.x * 2.0)
		o.tilt = lerpf(o.tilt, tilt_goal, minf(delta * 2.0, 1.0))
		o.head.rotation.z = o.tilt + sin(clock * 41.0) * 0.06 * o.flinch
		o.flinch = move_toward(o.flinch, 0.0, delta * 1.6)
		_face(o, delta)
		# arms: rest on the table (seated) or hang (standing), plus gesture goal and the idle motion (typing / writing / hand beats)
		# The baked Tripo arms are rigid; lower them toward the lap when idle.
		# Keep the table pose for writing and stamping so their props still reach it.
		var rest_l := lerpf(0.96 * (1.0 - o.typing), 1.3, o.stand)
		var working_r := o.typing if o.kind == "secretary" or o.kind == "writer" else 0.0
		var rest_r := lerpf(0.96 * (1.0 - working_r), 1.3, o.stand)
		var idle_l := sin(clock * 1.3 + o.x) * 0.012
		var idle_r := sin(clock * 1.1 + o.x * 2.0) * 0.012
		var side_r := 0.0
		if o.typing > 0.0 and o.stand < 0.5:
			if o.kind == "writer":
				# writing: the pen hand scribbles in little loops and travels along the line
				idle_r = sin(clock * 9.0) * 0.06 * o.typing - 0.05 * o.typing
				side_r = cos(clock * 9.0) * 0.08 * o.typing + sin(clock * 0.7) * 0.12 * o.typing
			else:
				# typing: alternate hands with an uneven rhythm, a pause now and then (reading the dictation)
				var burst := clampf(sin(clock * 0.9 + o.x) * 3.0 + 1.5, 0.0, 1.0)
				idle_l = absf(sin(clock * 19.0 + o.x)) * -0.09 * o.typing * burst
				idle_r = absf(sin(clock * 17.0 + 1.7)) * -0.09 * o.typing * burst
				if o.paper:
					o.paper.position.x = 0.12 - fmod(clock * 0.06, 0.24)      # the carriage creeps left and returns
		# hand beats: the speaker emphasises the syllables with the free hand
		var beat := (-0.28 - 0.22 * absf(sin(clock * 3.6 + o.x)) - 0.12 * absf(sin(clock * 7.9))) * o.talk
		if o.kind == "chair":
			idle_r += beat
		else:
			idle_l += beat
		var arm_y := o.arm_y + o.rise * o.stand
		var lk := minf(delta * 12.0, 1.0)
		o.arm_l.position.y = arm_y
		o.arm_r.position.y = arm_y
		o.arm_l.rotation.x = lerpf(o.arm_l.rotation.x, rest_l + o.gl + idle_l + 0.25 * o.flinch, lk)
		o.arm_r.rotation.x = lerpf(o.arm_r.rotation.x, rest_r + o.gr + idle_r + 0.25 * o.flinch, lk)
		o.arm_l.rotation.y = lerpf(o.arm_l.rotation.y, o.sl, lk)
		o.arm_r.rotation.y = lerpf(o.arm_r.rotation.y, o.sr + side_r, lk)
		# elbows: lowered toward the lap the upper arm hangs and the forearm stays out along the table; raised, the forearm lifts further
		for arm in [o.arm_l, o.arm_r]:
			var rx: float = arm.rotation.x
			Rig.set_elbow(arm, maxf(rx, 0.0) * 0.45 + maxf(-rx, 0.0) * 0.45)
	_turn_pages(delta)

# eyes blink every few seconds (twice in a row now and then), the mouth opens on syllables
func _face(o: Official, delta: float) -> void:
	o.blink_in -= delta
	if o.blink_in <= 0.0:
		o.blink = 1.0
		o.blink_in = 0.25 if randf() < 0.2 else randf_range(2.2, 4.8)
	if startle > 1.4:
		o.blink = 0.0      # wide-eyed
	var shut := o.blink
	o.blink = move_toward(o.blink, 0.0, delta * 7.0)
	for e in o.eyes:
		var base: Vector3 = e.get_meta("uv_scale")
		e.scale = Vector3(base.x, base.y * (1.0 - 0.88 * shut), base.z)
	var open := 0.0
	if o.talking:
		open = clampf(absf(sin(clock * 11.0 + o.x) * sin(clock * 3.1 + o.x * 0.5)) * 1.4 + 0.15 * sin(clock * 23.0), 0.0, 1.0)
	if startle > 1.0:
		open = 0.8      # an "o" at the blast
	for m in o.mouths:
		var base: Vector3 = m.get_meta("uv_scale")
		m.scale = Vector3(base.x * (1.0 - 0.25 * open), base.y * (1.0 + 2.8 * open), base.z)

func _find_parts(o: Official) -> void:
	for mi: MeshInstance3D in o.head.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("uv_part") or mi.has_meta("uv_scale"):
			continue
		mi.set_meta("uv_scale", mi.scale)
		if mi.get_meta("uv_part") == "eye":
			o.eyes.append(mi)
		elif mi.get_meta("uv_part") == "mouth":
			o.mouths.append(mi)
	o.parts = not o.mouths.is_empty() or clock > 0.5

# The chairman, reading, turns his loose page over from time to time.
func _turn_pages(delta: float) -> void:
	var c := officials.get("chair") as Official
	if c == null or not is_instance_valid(page):
		return
	_page_in -= delta
	if not chair_looks_down or speaker == "chair" or c.stand > 0.3 or _page_in > 0.0:
		return
	_page_in = randf_range(3.0, 4.5)
	_page_side = -_page_side
	var tw := _tween().set_parallel(true)
	tw.tween_property(c, "gl", -0.35, 0.25)
	tw.tween_property(c, "sl", 0.35 * _page_side, 0.25)
	tw.tween_property(page, "rotation:z", 0.0 if _page_side > 0.0 else PI, 0.55).set_delay(0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_property(c, "gl", 0.0, 0.3)
	tw.parallel().tween_property(c, "sl", 0.0, 0.3)

# Where official `o` looks: x = yaw (rad, relative to the room's +z), y = head pitch (+ down).
func _gaze(o: Official, hero_local: Vector3) -> Vector2:
	var pos := o.root.position
	if startle > 0.0:
		return Vector2(_yaw_to(o, WINDOW), -0.15)
	if mode == "screen":
		return Vector2(_yaw_to(o, Vector3(0.0, 0.0, -4.25)), -0.12)
	if speaker == "radio":
		return Vector2(0.0, -0.35)      # the loudspeaker is over their heads
	if o.kind == "chair" and chair_looks_down and speaker != "chair":
		return Vector2(sin(clock * 0.6) * 0.15, 0.5)      # reading the page line by line
	if o.kind == speaker:
		# the speaker mostly looks at the hero, now and then at the others
		if sin(clock * 0.8 + o.x) > 0.8:
			return Vector2(_yaw_to(o, Vector3(0.0, 0.0, pos.z)), 0.0)
		return Vector2(_yaw_to(o, hero_local), 0.05)
	if speaker == "kaja" or speaker == "":
		return Vector2(_yaw_to(o, hero_local), 0.0)
	var s := officials.get(speaker) as Official
	if s:
		return Vector2(_yaw_to(o, Vector3(s.x, 0.0, s.root.position.z)), 0.0)
	return Vector2(_yaw_to(o, hero_local), 0.0)

func _yaw_to(o: Official, p: Vector3) -> float:
	return atan2(p.x - o.x, p.z - o.root.position.z)

# ------------------------------------------------------------------ gestures (coroutines: await them or let them run)

func _tween() -> Tween:
	return scene.create_tween()

func _pause(seconds: float) -> void:
	await scene.get_tree().create_timer(seconds).timeout

func speak(kind: String, new_mode := "hero") -> void:
	speaker = kind
	mode = new_mode
	for o: Official in officials.values():
		o.talking = o.kind == kind
		o.typing = 0.0 if (o.talking or o.kind == "chair") else 1.0      # the others type / write while somebody else speaks

func sit_down() -> void:
	var tw := _tween().set_parallel(true)
	for o: Official in officials.values():
		tw.tween_property(o, "stand", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Sfx.play("rummage", -10.0, 0.7)

func flinch_all() -> void:
	startle = 1.8
	for o: Official in officials.values():
		o.flinch = 0.0 if o.kind == "chair" else 1.0
		o.blink = 0.0
	# the chairman, unmoved, straightens his tie
	var c := officials.get("chair") as Official
	if c:
		var tw := _tween()
		tw.tween_interval(0.5)
		tw.tween_property(c, "gr", -1.35, 0.35)
		tw.parallel().tween_property(c, "sr", -0.3, 0.35)
		tw.tween_property(c, "sr", -0.15, 0.18)
		tw.tween_property(c, "sr", -0.35, 0.18)
		tw.tween_interval(0.35)
		tw.tween_property(c, "gr", 0.0, 0.35)
		tw.parallel().tween_property(c, "sr", 0.0, 0.35)

# The hand comes down on the table with a thump (a stamp, a fist); a wind-up first, a little bounce after.
func slam(kind: String, left := false) -> void:
	var o := officials.get(kind) as Official
	if o == null:
		return
	var prop := "gl" if left else "gr"
	var stamp := o.stamp if not left else null
	if stamp:
		stamp.visible = true
	var tw := _tween()
	tw.tween_property(o, prop, -0.35, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(o, prop, -1.2, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(o, prop, 0.2, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Sfx.play("hit", -8.0, 0.6))
	tw.tween_property(o, prop, -0.12, 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(o, prop, 0.0, 0.25)
	if stamp:
		tw.tween_interval(0.3)
		tw.tween_callback(func(): stamp.visible = false)
	await tw.finished

# One hand up and held (pointing at the screen, at the door, "one moment"), then lowered. `side` swings the arm out (rotation.y).
func raise(kind: String, hold := 1.4, left := false, angle := -1.35, side := 0.0) -> void:
	var o := officials.get(kind) as Official
	if o == null:
		return
	var prop := "gl" if left else "gr"
	var sprop := "sl" if left else "sr"
	var tw := _tween()
	tw.tween_property(o, prop, angle, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(o, sprop, side, 0.4).set_trans(Tween.TRANS_SINE)
	# the raised hand is never quite still: a small shake on the emphasis
	tw.tween_property(o, prop, angle + 0.12, hold * 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(o, prop, angle, hold * 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(hold * 0.5)
	tw.tween_property(o, prop, 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(o, sprop, 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished

func stand_up(kind: String) -> void:
	var o := officials.get(kind) as Official
	if o:
		var tw := _tween()
		tw.tween_property(o, "stand", 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("rummage", -12.0, 0.6)

# The official slides a thing along the table (the carbine) toward the hero: the arm reaches, pushes, the thing follows and turns to a stop.
func push(kind: String, thing: Node3D, to_x: float, seconds := 1.4) -> void:
	var o := officials.get(kind) as Official
	if o == null or not is_instance_valid(thing):
		return
	var tw := _tween()
	tw.tween_property(o, "gl", -0.45, 0.25).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(o, "sl", -0.35, 0.25)
	tw.tween_property(o, "gl", 0.05, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(o, "sl", 0.45, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Sfx.play("rummage", -14.0, 1.3))
	tw.tween_property(thing, "position:x", to_x, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(thing, "rotation:y", thing.rotation.y + 0.5, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(o, "gl", 0.0, 0.4).set_delay(0.2)
	tw.parallel().tween_property(o, "sl", 0.0, 0.4).set_delay(0.2)
	await tw.finished
