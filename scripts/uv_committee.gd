class_name UvCommittee
extends RefCounted
# The three officials of the briefing (UvScene) come alive: they stand up to receive the hero and sit down, look at whoever speaks (the chairman at first
# looks at his papers, as if nothing happened), turn over their shoulders to the slides, flinch at the blast (the chairman adjusts his tie), stamp the
# registration, push the carbine across the table and the chairman stands for the last order. Pure motion on named pivots, so a better model of the
# officials only has to keep them: every official root has "Body" (hips), "Head" (child of Body), "ArmL" and "ArmR" (shoulder pivots, children of the root).
#
# Contract: arm pivots point +z (forward along the table) at rest, rotation.x < 0 raises the hand, > 0 lowers it; the root faces +z (the camera).

class Official extends RefCounted:
	var kind := ""
	var root: Node3D
	var body: Node3D
	var head: Node3D
	var arm_l: Node3D
	var arm_r: Node3D
	var x := 0.0
	var stand := 0.0          # 0 sitting .. 1 standing
	var yaw_body := 0.0
	var yaw_head := 0.0
	var pitch_head := 0.0
	var gl := 0.0             # arm goals (gestures), added to the idle motion
	var gr := 0.0
	var flinch := 0.0
	var talking := false
	var typing := 0.0         # 0 .. 1: hands on the keys / pen on paper

const BODY_Y := 0.75           # hip pivot height above the root (seated)
const STAND_RISE := 0.55
const ARM_Y := 1.07            # shoulder pivot height above the root (hands on the table)

var scene: Node
var room: Node3D
var hero: Node3D
var officials := {}            # kind -> Official
var speaker := ""
var mode := "hero"             # "hero": everybody looks at the speaker / the hero, "screen": over the shoulder at the slides
var chair_looks_down := true   # the chairman reads his papers until it is serious
var clock := 0.0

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
	officials[kind] = o

func rise_all() -> void:
	var tw := _tween().set_parallel(true)
	for o: Official in officials.values():
		tw.tween_property(o, "stand", 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Sfx.play("rummage", -10.0, 0.8)

func stand_all(on: bool) -> void:
	for o: Official in officials.values():
		o.stand = 1.0 if on else 0.0

# ------------------------------------------------------------------ the per-frame motion

func process(delta: float) -> void:
	clock += delta
	var k := minf(delta * 5.0, 1.0)
	var hero_local := room.to_local(hero.global_position) if hero else Vector3(-3.4, 0.15, 3.2)
	for o: Official in officials.values():
		var look := _gaze(o, hero_local)
		o.yaw_body = clampf(look.x * 0.35, -0.55, 0.55)
		o.yaw_head = clampf(look.x - o.yaw_body, -1.25, 1.25)
		o.pitch_head = look.y
		var speaking: bool = o.kind == speaker
		o.body.position.y = BODY_Y + STAND_RISE * o.stand
		o.body.rotation.y = lerpf(o.body.rotation.y, o.yaw_body, k)
		o.body.rotation.z = sin(clock * 34.0) * 0.09 * o.flinch + sin(clock * 0.9 + o.x) * 0.012
		o.body.scale.y = 1.0 + 0.008 * sin(clock * 2.1 + o.x)
		o.head.rotation.y = lerpf(o.head.rotation.y, o.yaw_head, k)
		var nod := (sin(clock * 6.5) * 0.05 + 0.03) if speaking else 0.0
		o.head.rotation.x = lerpf(o.head.rotation.x, o.pitch_head + nod, k)
		o.flinch = move_toward(o.flinch, 0.0, delta * 1.6)
		# arms: rest on the table (seated) or hang (standing), plus gesture goal and the idle motion (typing / writing / tapping)
		var rest := 1.3 * o.stand
		var idle_l := 0.0
		var idle_r := 0.0
		if o.typing > 0.0:
			idle_l = sin(clock * 21.0 + o.x) * 0.05 * o.typing
			idle_r = sin(clock * 17.0 + 1.7) * 0.05 * o.typing
		else:
			idle_l = sin(clock * 1.3 + o.x) * 0.012
			idle_r = sin(clock * 1.1 + o.x * 2.0) * 0.012
		var arm_y := ARM_Y + STAND_RISE * o.stand
		o.arm_l.position.y = arm_y
		o.arm_r.position.y = arm_y
		o.arm_l.rotation.x = lerpf(o.arm_l.rotation.x, rest + o.gl + idle_l, minf(delta * 12.0, 1.0))
		o.arm_r.rotation.x = lerpf(o.arm_r.rotation.x, rest + o.gr + idle_r, minf(delta * 12.0, 1.0))

# Where official `o` looks: x = yaw (rad, relative to the room's +z), y = head pitch (+ down).
func _gaze(o: Official, hero_local: Vector3) -> Vector2:
	var pos := o.root.position
	if mode == "screen":
		return Vector2(_yaw_to(o, Vector3(0.0, 0.0, -4.25)), -0.12)
	if speaker == "radio":
		return Vector2(0.0, -0.35)      # the loudspeaker is over their heads
	if o.kind == "chair" and chair_looks_down and speaker != "chair":
		return Vector2(0.0, 0.5)      # papers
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
	for o: Official in officials.values():
		o.flinch = 0.0 if o.kind == "chair" else 1.0
	# the chairman, unmoved, straightens his tie
	var c := officials.get("chair") as Official
	if c:
		var tw := _tween()
		tw.tween_interval(0.5)
		tw.tween_property(c, "gr", -1.35, 0.35)
		tw.tween_interval(0.7)
		tw.tween_property(c, "gr", 0.0, 0.35)

# The hand comes down on the table with a thump (a stamp, a fist).
func slam(kind: String, left := false) -> void:
	var o := officials.get(kind) as Official
	if o == null:
		return
	var prop := "gl" if left else "gr"
	var tw := _tween()
	tw.tween_property(o, prop, -1.1, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(o, prop, 0.18, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Sfx.play("hit", -8.0, 0.6))
	tw.tween_property(o, prop, 0.0, 0.25)
	await tw.finished

# One hand up and held (pointing at the screen, at the door, "one moment"), then lowered.
func raise(kind: String, hold := 1.4, left := false, angle := -1.35) -> void:
	var o := officials.get(kind) as Official
	if o == null:
		return
	var prop := "gl" if left else "gr"
	var tw := _tween()
	tw.tween_property(o, prop, angle, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(hold)
	tw.tween_property(o, prop, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	await tw.finished

func stand_up(kind: String) -> void:
	var o := officials.get(kind) as Official
	if o:
		var tw := _tween()
		tw.tween_property(o, "stand", 1.0, 0.6).set_trans(Tween.TRANS_SINE)

# The official slides a thing along the table (the carbine) toward the hero: the arm pushes, the thing follows.
func push(kind: String, thing: Node3D, to_x: float, seconds := 1.4) -> void:
	var o := officials.get(kind) as Official
	if o == null or not is_instance_valid(thing):
		return
	var tw := _tween().set_parallel(true)
	tw.tween_property(o, "gl", -0.2, 0.3)
	tw.tween_property(thing, "position:x", to_x, seconds).set_delay(0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(o, "gl", 0.0, 0.4)
	await tw.finished
