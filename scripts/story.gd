class_name Story
extends Node
# The opening: a title card, then the phone rings in the dark house - uncle Milan wakes Kája and sends him to the window. He looks out, searches
# the house (three floors) for grandad's flintlock, leaves through the front door onto the street and Milan runs past once more.

signal gun_found
signal door_opened
signal finished

const YAW_TO_CAMERA := -90.0     # model yaw (degrees) that makes the hero face the camera (+X maps to +Z; +90 = back to the camera, walking into the scene)
const NEED := 3        # searched spots before the loft stairs unfold (C1: 4 made the search drag)
const LOFT := ["skis", "mannequin", "bike", "carpet", "bundle"]

const PROMPTS := {
	"window": "Podívat se z okna", "stairs_up": "Jít nahoru", "stairs_down": "Jít dolů",
	"bed": "Prohlédnout postel", "wardrobe": "Prohledat skříň", "amp": "Prozkoumat kombo", "desk": "Prohledat stůl",
	"fridge": "Otevřít lednici", "kitchen": "Prohledat linku", "sofa": "Prohledat gauč",
	"wallunit": "Prohledat sektor", "sofa_cs": "Prohledat sedačku", "bunkbed": "Prohledat palandu",
	"kidsdesk": "Prohledat stůl", "coatrack": "Prohledat kabáty", "phone": "Prozkoumat telefon",
	"skis": "Prohlédnout lyže", "mannequin": "Prohlédnout pannu", "bike": "Prohlédnout kolo", "carpet": "Prohlédnout koberec",
	"bundle": "Rozbalit svazek", "hatch_up": "Vyjít na půdu", "hatch_down": "Sejít dolů",
	"radio": "Zapnout rádio", "television": "Zapnout televizor", "calendar": "Prohlédnout kalendář",
}

const JOKES := {
	"bed": "Pod postelí jen prach, ponožky z Tatranu a rozečtený Čtyřlístek. Flinta nikde.",
	"wardrobe": "Skříň? Pár manšestráků a svetr od babičky. Flinta by tu udusila.",
	"amp": "Kombo Tesla. Slyšel jsem o zpětné vazbě, ale brokovnice v tom fakt není.",
	"desk": "Pájka, tranzistor a cínová pára. Prach tu je, ale střelný ne.",
	"fridge": "V lednici lahváč, salám a půlka okurky. Flinta by se tam ani se salámem nevešla.",
	"kitchen": "Mouka, krupice, Vegeta. Dědovu brokovnici by Vegeta nenasolila.",
	"sofa": "Mezi polštáři drobky, mince a pivní tácek. Ani náznak střelného prachu.",
	"wallunit": "Sektorový nábytek! Křišťálové skleničky na zlatou svatbu a Rudé právo. Flinta ani náhodou.",
	"sofa_cs": "Gauč se zlatým prošíváním. Za polštářem kuřecí kost. Brokovnice? Ne.",
	"bunkbed": "Palanda: plyšový Míša a hokejky. Brokovnice by mě vyděsila víc než strašidla.",
	"kidsdesk": "Merkur a rozestavěný jeřáb. Žádný dědův arzenál.",
	"coatrack": "Kabáty a čepice. Z kapsy vypadla jen zmuchlaná jízdenka MHD.",
	"phone": "Telefon na dvojlince, paní Nováková zase drží linku. Flinta tu není.",
	"skis": "Dřevěné lyže Sofia. Na vetřelce nic, na úprk ze Spartakiády tak akorát.",
	"mannequin": "Krejčovská panna. Chvíli jsem se jí lekl. Brokovnici nedrží.",
	"bike": "Favorit s košíkem. Na brokovnici moc úzký, na ujíždění před roboty ideální.",
	"carpet": "Smotaný koberec. Jen koberec. Až příliš koberec.",
}

var level: Level
var player: Player
var cam: Camera3D
var hud: Hud
var stage := "ring"       # ring (the phone rings), wake (look out of the window), search, gun, exit, done
var _ring_light: OmniLight3D
var searched := {}
var looked := false
var thought := false      # after NEED searched spots Kája thinks of the loft (not earlier)
var _busy := false
var phone: Node3D         # PhoneProp: base, handset and cord on the hall table

func setup(l: Level, p: Player, c: Camera3D, h: Hud) -> void:
	level = l
	player = p
	cam = c
	hud = h
	phone = (load("res://scripts/phone_prop.gd") as GDScript).install(level, Vector3(-3.7, 0.0, -1.2))
	for id in PROMPTS:
		for it in level.interactables:
			if it.id == id:
				(it.label as Label3D).text = "[E] " + PROMPTS[id]

func skip() -> void:
	if stage == "ring" or _cine:
		_abort_film()
	stage = "done"
	level.bed_solid.collision_layer = 1
	player.set_pajamas(false)
	player.slung = false
	level.clear_interactables(["home"])
	level.door_pivot.rotation_degrees.y = 80.0
	level.milan.visible = false
	_forget_milan()
	level.swap_to_exterior(false)
	_clear_marks()
	hud._stats_panel.visible = true
	finished.emit()

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

# A line of the phone call: Enter / Space / A cut it short (C1: ~25 s of talk could not be hurried).
var _talk := false
var _next_line := false

func _line(sec: float) -> void:
	_next_line = false
	var until := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < until and not _next_line and not _aborted:
		await get_tree().process_frame
	_next_line = false

func _input(e: InputEvent) -> void:
	if not _talk:
		return
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or GameInput.is_joy_confirm(e):
		_next_line = true
		get_viewport().set_input_as_handled()

# A dev skip (--skipintro, F5, tests) while the wake-up film runs: stop its tweens, otherwise they keep dragging Kája back to the bed / the phone.
func _abort_film() -> void:
	_aborted = true
	_skip_cine = true
	_cine = false
	for t in _cine_tweens:
		if t.is_valid():
			t.kill()
	_cine_tweens.clear()
	for n in [_zzz, _ring_light]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(_duvet):
		_duvet.visible = false      # the film code still holds it (tweens), so it is hidden, not freed
	if _breath:
		_breath.kill()
	Sfx.stop_loop("phone")
	_reset_mech()
	player.set_lying(false)
	player._model.rotation = Vector3.ZERO
	player.script_speed = 0.0
	_cine_camera(false)

# ------------------------------------------------------------------ opening

func begin() -> void:
	player.locked = true
	player.set_gun(false)
	player.set_pajamas(true)
	player.set_lying(true)
	_bed_pose(PI / 2.0)
	level.set_void(true)
	level.siren_light.light_energy = 0.0      # the siren is not wailing yet: the first sound of the game is the telephone
	hud.show_hint("", 0.1)
	stage = "ring"
	_cine = true
	_skip_cine = false
	_aborted = false
	level.bed_solid.collision_layer = 0      # Kája lies in the bed during the film
	_cine_camera(true)
	_make_duvet()
	_make_zzz()
	if not "--skipcard" in OS.get_cmdline_user_args():
		await hud.card_in("Lhota", "11. května 1984, 6:47", "Kája ještě spí. Rádio hlásí cvičný poplach. Nad vesnicí se snášejí stříbrné talíře a strejda Milan už ví, že to cvičení není.", 0.8, 4.6)
	if _aborted:
		return
	Sfx.start_loop("phone", -3.0)
	if phone != null:
		phone.set_ringing(true)
	_start_ring_light()
	hud.card_out(1.2)
	await _wake_up()
	if _aborted:
		return
	await _walk_to_phone()
	if _aborted:
		return
	_cine = false
	var ear := create_tween()
	ear.tween_property(player, "cutscene_ear", 1.0, 0.4)      # the hand goes up to the ear with the receiver
	_make_handset()
	await _answer_phone()
	create_tween().tween_property(player, "cutscene_ear", 0.0, 0.4)
	_drop_handset()
	var step_back := create_tween()
	step_back.tween_property(player, "global_position:z", 0.0, 0.5)      # off the table, back into the lane of the house
	_cine_camera(false)
	hud.show_hint("A/D – chůze   MEZERNÍK – skok   E – použít", 7.0)

# ------------------------------------------------------------------ the wake-up film: close on the bed, phone rings, Kája throws the duvet off and walks to it
# Kája's hip joint rests at BED_HIP on the mattress; the body is turned about it from lying on his back to sitting up (the legs keep pointing along the bed).
const BED_HIP := Vector2(-12.25, 0.93)
const BED_HIP_TRIPO := Vector2(-12.25, 0.52)      # the Tripo bed (assets/tripo/story/bed.glb) has its own duvet and a lower mattress: Kája lies in it, the film's duvet is not built
const HIP_LOCAL := Vector2(-0.04, 0.653)      # LegL / LegR pivot in the hero's model space
const PHONE_STAND := Vector3(-4.35, 0.05, -0.55)      # beside the phone table (at x -3.7, z -1.2), a step off the lane
var _cine := false
var _skip_cine := false
var _aborted := false         # a dev skip cut the wake-up film short: begin() must stop at its next step
var _follow := false          # the camera keeps Kája in frame while he walks
var _duvet: Node3D
var _zzz: Label3D
var _breath: Tween
var _cine_tweens: Array[Tween] = []

func _mk() -> Tween:
	var tw := create_tween()
	_cine_tweens.append(tw)
	return tw

# Enter / Space (or a test) skips the rest of the film: Kája is at the phone at once.
func skip_cine() -> void:
	if _cine:
		_skip_cine = true

func _cwait(sec: float) -> void:
	var t := 0.0
	while t < sec and not _skip_cine:
		await get_tree().process_frame
		t += get_process_delta_time()

func _ctween(tw: Tween) -> void:
	while tw.is_running() and not _skip_cine:
		await get_tree().process_frame
	if _skip_cine:
		tw.kill()

func _cine_camera(on: bool) -> void:
	hud._panel.visible = not on
	hud._stats_panel.visible = false      # C1: kills / neighbours / "-4 m" mean nothing inside the house; back on the street (_exit_house)
	var at := cam.attributes as CameraAttributesPractical
	if at:
		at.dof_blur_near_enabled = not on      # the close-up is nearer than the usual near-blur limit
	cam.focus_active = on
	if on:
		cam.focus_pos = Vector2(-12.3, 1.25)
		cam.focus_dist = 3.3
		_follow = false
	else:
		_follow = false

# body angle a: PI/2 = lying on the back (head to the left), 0 = sitting up with the legs stretched out along the bed
func _bed_pose(a: float) -> void:
	var off := HIP_LOCAL.rotated(a)
	var hip := BED_HIP_TRIPO if Art.has_tripo("bed") else BED_HIP
	player.global_position = Vector3(hip.x - off.x, hip.y - off.y, 0.0)
	player._model.rotation.z = a
	player._leg_l.rotation.z = PI / 2.0 - a
	player._leg_r.rotation.z = PI / 2.0 - a

# Get-up body mechanics on top of _bed_pose: the spine curls forward and the knees draw up while he sits up, the near arm props him on the mattress,
# then on the edge of the bed he leans over his knees and unfolds as the feet reach the floor. k: 0 lying .. 1 sitting up; u: 0 sitting .. 1 standing.
func _sit_mech(k: float) -> void:
	var curl := sin(k * PI) * 0.55 + k * 0.12          # crunches forward through the middle of the rise, settles slightly hunched
	player._upper.spine_pitch = -curl
	player._upper.head_pitch = 0.35 * (1.0 - k) - 0.2 * sin(k * PI)
	Rig.set_knee(player._leg_l, 0.75 * sin(k * PI) + 0.1 * k)
	Rig.set_knee(player._leg_r, 0.6 * sin(k * PI) + 0.1 * k)
	player.cutscene_arms = Vector2(-1.0 * sin(k * PI), -0.7 * sin(k * PI))      # the arms push off the mattress behind him

func _stand_mech(u: float) -> void:
	var lean := sin(u * PI) * 0.5                        # nose over the knees at the moment the weight comes onto the feet
	player._upper.spine_pitch = -0.12 * (1.0 - u) - lean
	player._upper.head_pitch = -0.15 * sin(u * PI)
	Rig.set_knee(player._leg_l, 0.1 + 0.7 * sin(u * PI) * (1.0 - u))
	Rig.set_knee(player._leg_r, 0.1 + 0.7 * sin(u * PI) * (1.0 - u))
	player.cutscene_arms = Vector2(0.9 * sin(u * PI), 0.9 * sin(u * PI))      # hands on the knees, then swing free

func _reset_mech() -> void:
	player._upper.spine_pitch = 0.0
	player._upper.head_pitch = 0.0
	player.cutscene_arms = Vector2.ZERO
	Rig.set_knee(player._leg_l, 0.0)
	Rig.set_knee(player._leg_r, 0.0)

func _make_duvet() -> void:
	_duvet = Node3D.new()
	var cover := Art.fabric("pat|stripes|#e7a3ae|#f4d9b8|#f4d9b8|0|0.07,0,0,0")
	var plain := Art.toon(Color(0.9, 0.62, 0.68))
	# a puffy quilt: a fat body with three cross-ridges of stuffing and a folded-down turn-over at the top edge
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 1.0
	cap.height = 4.0
	cap.radial_segments = 24
	cap.rings = 8
	body.mesh = cap
	body.material_override = cover
	body.rotation.z = PI / 2.0
	body.scale = Vector3(0.17, 0.46, 0.52)      # after the quarter turn: x = length (4 * .46), y = thickness, z = width
	_duvet.add_child(body)
	for k in 3:
		var ridge := MeshInstance3D.new()
		var rc := CapsuleMesh.new()
		rc.radius = 0.05
		rc.height = 0.95
		ridge.mesh = rc
		ridge.material_override = plain
		ridge.rotation.x = PI / 2.0
		ridge.position = Vector3(-0.55 + 0.55 * k, 0.12, 0.0)
		_duvet.add_child(ridge)
	var turn := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.18, 0.05, 0.98)
	turn.mesh = tb
	turn.material_override = Art.toon(Color(0.97, 0.94, 0.88))
	turn.position = Vector3(-0.82, 0.12, 0.0)
	turn.rotation.z = 0.12
	_duvet.add_child(turn)
	_duvet.scale = Vector3(1.0, 1.0, 1.0)
	_duvet.position = Vector3(-12.0, 1.02, 0.0)
	level.interior.add_child(_duvet)
	_duvet.visible = not Art.has_tripo("bed")      # the Tripo bed carries its own duvet
	_breath = create_tween().set_loops()
	_breath.tween_property(_duvet, "scale:y", 1.06, 1.3).set_trans(Tween.TRANS_SINE)
	_breath.tween_property(_duvet, "scale:y", 1.0, 1.5).set_trans(Tween.TRANS_SINE)

# The receiver in Kája's raised hand while he talks: the handset of the phone on the table (PhoneProp) goes up to his ear, the cord stretches after it.
var _handset: Node3D

var _handset_from := Vector3.ZERO      # where the handset was (model space) when he picked it up: it travels to the ear instead of jumping there
var _handset_t := 0.0

func _make_handset() -> void:
	if phone == null:
		return
	var was: Vector3 = phone.handset.global_position
	phone.pick_up(player._model)
	_handset = phone.handset
	_handset_from = player._model.to_local(was)
	_handset_t = 0.0

func _drop_handset() -> void:
	if phone == null:
		_handset = null
		return
	var hs: Node3D = phone.handset
	_handset = null
	if is_instance_valid(hs) and hs.is_inside_tree():      # the hand brings it down onto the cradle, then it is put back
		var tw := create_tween()
		tw.tween_property(hs, "global_position", phone.to_global(phone._cradle_pos), 0.35).set_trans(Tween.TRANS_SINE)
		await tw.finished
	phone.hang_up()

func _make_zzz() -> void:
	_zzz = Label3D.new()
	_zzz.text = "Z z z"
	_zzz.font_size = 64
	_zzz.pixel_size = 0.006
	_zzz.modulate = Color(0.85, 0.9, 1.0)
	_zzz.outline_modulate = Color(0.1, 0.15, 0.3)
	_zzz.outline_size = 12
	_zzz.shaded = false
	_zzz.position = Vector3(-13.2, 1.9, 0.4)
	level.interior.add_child(_zzz)
	var tw := _zzz.create_tween().set_loops()
	tw.tween_property(_zzz, "position:y", 2.05, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_zzz, "position:y", 1.9, 1.2).set_trans(Tween.TRANS_SINE)

func _tween_method(from: float, to: float, dur: float, f: Callable, trans := Tween.TRANS_SINE, ease := Tween.EASE_IN_OUT) -> Tween:
	var tw := _mk()
	tw.tween_method(f, from, to, dur).set_trans(trans).set_ease(ease)
	return tw

func _wake_up() -> void:
	# the phone rings over the sleeping boy; he grumbles and turns
	await _cwait(2.3)
	var stir := _tween_method(0.0, 1.0, 0.9, func(k: float): _bed_pose(PI / 2.0 + sin(k * TAU) * 0.05))
	Game.say("KÁJA: Mmmh… kdo to u všech všudy zvoní v šest ráno…", 2.8)
	await _ctween(stir)
	await _cwait(1.4)
	# he fights the duvet off and sits up: the duvet bunches at his feet, the arm swings
	Sfx.play("rummage", -9.0, 0.8)
	if is_instance_valid(_zzz):
		_zzz.queue_free()
	if _breath:
		_breath.kill()
	var throw := _mk().set_parallel(true)
	throw.tween_property(_duvet, "position", Vector3(-11.5, 0.95, 0.15), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	throw.tween_property(_duvet, "scale", Vector3(0.5, 0.5, 0.8), 0.9).set_trans(Tween.TRANS_SINE)
	throw.tween_property(player, "cutscene_arms:y", 2.4, 0.35).set_trans(Tween.TRANS_SINE)
	var sit := _tween_method(PI / 2.0, 0.12, 1.1, func(a: float):
		_bed_pose(a)
		_sit_mech(1.0 - (a - 0.12) / (PI / 2.0 - 0.12)), Tween.TRANS_BACK)
	await _ctween(sit)
	var arm_down := _mk()
	arm_down.tween_property(player, "cutscene_arms:y", 0.4, 0.5)
	Game.say("KÁJA: Už jdu, už jdu… furt to cinká!", 2.4)
	await _cwait(1.5)
	# the duvet slides off the foot of the bed; he swings the legs down and drops to the floor, facing us, then turns toward the stairs
	var slide := _mk().set_parallel(true)
	slide.tween_property(_duvet, "position", Vector3(-10.95, 0.05, 0.55), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	slide.tween_property(_duvet, "scale", Vector3(0.55, 0.2, 0.8), 0.55)
	slide.tween_property(_duvet, "rotation:z", -0.1, 0.55)
	var legs := _tween_method(0.0, 1.0, 0.5, func(u: float):
		_bed_pose(0.12 * (1.0 - u))
		player._leg_l.rotation.z = (PI / 2.0 - 0.12 * (1.0 - u)) * (1.0 - u)      # the legs swing down from the knees-out sitting pose
		player._leg_r.rotation.z = player._leg_l.rotation.z
		_stand_mech(u))
	var turn := _mk()
	turn.tween_property(player._model, "rotation:y", -PI / 2.0, 0.5)
	await _ctween(legs)
	_reset_mech()
	player.set_lying(false)
	player.facing = 1
	var drop := _mk().set_parallel(true)
	drop.tween_property(player, "global_position:y", 0.05, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(player, "global_position:z", 0.9, 0.5)
	await _ctween(drop)
	Sfx.play("jump", -14.0)
	await _cwait(0.5)

func _walk_to_phone() -> void:
	if _aborted:
		return
	if _skip_cine:
		_arrive_at_phone()
		return
	_follow = true
	cam.focus_dist = 4.2
	player.facing = 1
	var yaw := _mk()
	yaw.tween_property(player._model, "rotation:y", 0.0, 0.3)
	player.script_speed = 3.0
	# along the bedroom and the kitchen straight to the phone on the ground floor
	var floor_walk := _mk().set_parallel(true)
	floor_walk.tween_property(player, "global_position:x", PHONE_STAND.x, 3.6)
	floor_walk.tween_property(player, "global_position:z", PHONE_STAND.z, 1.2)
	await _ctween(floor_walk)
	if _skip_cine:
		_arrive_at_phone()
		return
	player.script_speed = 0.0
	await _cwait(0.3)
	_arrive_at_phone()

# Final state of the film (also the skip target): Kája stands at the phone in his pyjamas with the duvet on the floor.
func _arrive_at_phone() -> void:
	_skip_cine = false
	level.bed_solid.collision_layer = 1
	for t in _cine_tweens:
		if t.is_valid():
			t.kill()
	_cine_tweens.clear()
	if is_instance_valid(_zzz):
		_zzz.queue_free()
	if _breath:
		_breath.kill()
	if is_instance_valid(_duvet):
		_duvet.position = Vector3(-10.95, 0.05, 0.55)
		_duvet.scale = Vector3(0.55, 0.2, 0.8)
		_duvet.rotation.z = -0.1
	player.set_lying(false)
	_reset_mech()
	player._model.rotation = Vector3.ZERO
	player.cutscene_arms = Vector2.ZERO
	player.script_speed = 0.0
	player.facing = 1
	player.global_position = PHONE_STAND
	_follow = true
	cam.focus_dist = 4.2

# a warm light pulsing on the phone table in time with the bell, so the way to the ringing phone can be found in the dark
func _start_ring_light() -> void:
	_ring_light = OmniLight3D.new()
	_ring_light.position = Vector3(-3.7, 1.4, 0.7)
	_ring_light.light_color = Color(1.0, 0.75, 0.4)
	_ring_light.omni_range = 4.5
	_ring_light.light_energy = 0.0
	level.add_child(_ring_light)
	var tw := _ring_light.create_tween().set_loops()
	tw.tween_property(_ring_light, "light_energy", 2.2, 0.08)
	tw.tween_interval(1.34)
	tw.tween_property(_ring_light, "light_energy", 0.0, 0.08)
	tw.tween_interval(2.1)

func _set_phone_prompt(text: String) -> void:
	for it in level.interactables:
		if it.id == "phone":
			(it.label as Label3D).text = "[E] " + text

# Kája picks up: uncle Milan on the party line sends him to the kitchen window. (No siren wail at the start: the owner removed it.)
func _answer_phone() -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.stop_loop("phone")
	if is_instance_valid(_ring_light):
		_ring_light.queue_free()
	Sfx.play("pickup", -6.0, 1.5)
	hud.set_objective("")
	stage = "search"      # the window is only an option now: the story goes on with the search for the flintlock
	_talk = true
	hud.show_hint("Enter / mezerník / A – další replika", 6.0)
	Game.say("KÁJA: Haló…? Kdo se opovažuje budit pracujícího člověka?", 3.0)
	await _line(3.2)
	Game.say("STRÝC MILAN (telefon): Kájo! Konečně! Už deset minut ti to zvoním! Vstávej a podívej se z okna!", 4.2)
	await _line(4.4)
	Game.say("KÁJA: Z okna? Strejdo, vždyť ještě není ani sedm…", 3.0)
	await _line(3.2)
	Game.say("PANÍ NOVÁKOVÁ (na lince): Pane Milane, neblázněte, v rádiu říkali cvičný poplach.", 3.6)
	await _line(3.8)
	Game.say("STRÝC MILAN (telefon): Paní Nováková, odložte to! Kájo, běž do kuchyně a koukni z okna! Něco je nad vesnicí! Honem!", 4.6)
	await _line(4.8)
	Sfx.play("pickup", -6.0, 0.8)
	create_tween().tween_property(level.siren_light, "light_energy", 1.1, 2.0)
	Game.say("Rozhlas: Občané, zachovejte klid! Toto není cvičení.", 3.4)
	await _line(3.4)
	Game.say("KÁJA: Tak to cvičení není… Potřebuju dědovu flintu. A z okna v kuchyni se můžu taky podívat.", 4.0)
	_talk = false
	_set_phone_prompt(PROMPTS["phone"])
	player.locked = false
	_show_search_marks()
	_flyover_later()
	hud.show_hint("Najdi flintu – prohledej dům (E). Z okna v kuchyni se můžeš podívat, ale nemusíš.", 8.0)
	_update_objective()

# ------------------------------------------------------------------ [E]

func _process(_delta: float) -> void:
	if _handset != null and is_instance_valid(_handset):
		var pose := player._model.get_node_or_null("TripoPose")
		var at := Vector3(0.1, 1.25, 0.12)      # without the Tripo rig: beside the head
		if pose and not pose.arms.is_empty() and pose.arms[0].has("target"):
			# the near hand's goal, which the pose driver puts at the ear (cutscene_ear): the handset sits in the palm, a hair toward the camera
			at = pose.arms[0].target + Vector3(0.0, -0.01, 0.04)
		_handset_t += _delta
		_handset.position = _handset_from.lerp(at, smoothstep(0.0, 0.4, _handset_t))
	if _cine and (Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_SPACE) or GameInput.joy_confirm()):
		_skip_cine = true
	if _follow:
		cam.focus_pos = Vector2(minf(player.global_position.x, -1.5), player.global_position.y + 1.0)      # at the phone the frame stops short of the house's end wall
	if stage == "gun" and not player.locked and not player.dead and player.global_position.y < 1.0 and player.global_position.x > -1.9:
		_exit_house()

func interact(it: Dictionary) -> void:
	if it.is_empty() or _busy or player.locked:
		return
	if stage == "ring" and not (it.id in ["phone", "stairs_up", "stairs_down"]):
		Game.say("KÁJA: Nejdřív zvednu ten telefon, jinak nepřestane…", 2.6)
		return
	_busy = true
	match it.id:
		"radio": await _home_detail("KÁJA: Hlášení skončilo. Aspoň na chvíli je klid.", true, "radio")
		"television": await _home_detail("KÁJA: Zkouška vysílání. Obraz nikde.", false, "television")
		"calendar": await _home_detail("KÁJA: Jedenáctého května. A já mám dneska jít na praxi…", false, "calendar")
		"window": await _look_out()
		"phone":
			if stage == "ring":
				await _answer_phone()
			else:
				await _search(it.id)
		"stairs_up": await _climb(Vector3(-0.9, Level.F2 + 0.05, 0), -1)
		"stairs_down": await _climb(Vector3(-1.2, 0.05, 0), 1)
		"hatch_up": await _climb_loft(true)
		"hatch_down": await _climb_loft(false)
		"bundle": await _open_bundle()
		"home": await _enter_home(it)
		_: await _search(it.id)
	_busy = false

func _home_detail(line: String, quiet_siren := false, id := "") -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	var posed := await _go_to_spot(id)
	if quiet_siren:
		Sfx.stop_loop("siren")
		level.siren_light.light_energy = 0.0
	Game.say(line, 2.8)
	if posed:
		await _rummage(String(SEARCH_POSE[id][2]), 1.2 if id == "radio" else 2.0)
		await _wait(0.4)
		await _leave_spot()
	else:
		await _wait(2.8)
	player.locked = false

# The feet land on discrete treads (`steps` per flight) instead of sliding up a ramp. Tread i covers the i-th n-th of the way and its top is (i + 1) risers above
# the foot of the flight, so going up the height changes one tread ahead of the horizontal position (the feet stand ON the tread, not inside it); going down
# the height changes when the feet pass the edge of the tread.
func _stair_step(a: Vector3, b: Vector3, t: float, steps := 13) -> void:
	var n := float(steps)
	var up := b.y > a.y
	var stepped := 1.0
	if t < 1.0:
		# the body rises (or drops) onto the next tread during the first third of each tread, then stays level on it: no hard jump per step
		var f := t * n
		var lift := smoothstep(0.0, 0.33, f - floorf(f))
		stepped = (floorf(f) + lift) / n if up else (floorf(f) - 1.0 + lift) / n
		stepped = clampf(stepped, 0.0, 1.0)
	var p := a.lerp(b, t)
	p.y = lerpf(a.y, b.y, stepped)
	player.global_position = p
	player.velocity = Vector3.ZERO

const WALK_SPEED := 3.0
const STAIR_SPEED := 2.4      # horizontal metres per second on a flight

# Walks `route` (points with their own heights) from where Kája stands: he first walks to the foot of the stairs at walking pace (turning the way he walks),
# flights are climbed with the stepping gait at the pace of the stairs, a change of direction is a real turn - the body yaws toward / away from the camera
# when the way leads into the depth of the house, as on the stair landing.
func _walk_route(route: Array, flights: Dictionary, _dur := 0.0) -> void:
	var tw := create_tween()
	var face_now := player.facing
	var yawed := false
	var pts: Array = [player.global_position]
	pts.append_array(route)
	for k in range(1, pts.size()):
		var a: Vector3 = pts[k - 1]
		var b: Vector3 = pts[k]
		var dx := b.x - a.x
		var dz := b.z - a.z
		var is_flight: bool = flights.has(k - 1)      # (route index k-1 = pts index k)
		if absf(dx) > 0.05:
			var dir := 1 if dx > 0.0 else -1
			if dir != face_now:
				face_now = dir
				tw.tween_callback(player.turn_to.bind(dir))
				tw.tween_interval(0.3)
				yawed = false
		if absf(dz) > 0.05 and not is_flight:
			var phi := atan2(absf(dz), absf(dx))      # 0 = along the lane, 90 degrees = straight into / out of the depth of the house
			tw.tween_property(player._model, "rotation:y", -float(face_now) * signf(dz) * phi, 0.2).set_trans(Tween.TRANS_SINE)
			yawed = true
		elif yawed:
			tw.tween_property(player._model, "rotation:y", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
			yawed = false
		var horizontal := Vector2(dx, dz).length()
		if is_flight:
			var steps: int = flights[k - 1]
			tw.tween_callback(func(): player.stair_gait = true)
			tw.tween_method(func(t: float): _stair_step(a, b, t, steps), 0.0, 1.0, maxf(horizontal / STAIR_SPEED, 0.4))
			tw.tween_callback(func(): player.stair_gait = false)
		else:
			tw.tween_property(player, "global_position", b, maxf(horizontal / WALK_SPEED, 0.15))
	await tw.finished
	if yawed:
		player._model.rotation.y = 0.0
	player.stair_gait = false

func _climb(to: Vector3, face: int, dur := 1.6) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	player.turn_to(face)
	player.script_speed = 3.0
	if maxf(player.position.y, to.y) < Level.F3 - 0.3 and maxf(player.position.y, to.y) > Level.F2 - 0.2:
		var route := [Vector3(-0.9, 0.05, -0.95), Vector3(-3.9, Level.F2 / 2.0 + 0.05, -0.95), Vector3(-3.9, Level.F2 / 2.0 + 0.05, 1.1), Vector3(-0.9, Level.F2 + 0.05, 1.1)]
		var flights := {1: 13, 3: 13}
		if face > 0:
			route.reverse()
			flights = {1: 13, 3: 13}
		route.append(to)
		await _walk_route(route, flights, dur)
	else:
		var tw := create_tween()
		tw.tween_property(player, "global_position", to, dur).set_trans(Tween.TRANS_SINE)
		await tw.finished
	player.script_speed = 0.0
	player.velocity = Vector3.ZERO
	player.locked = false

# The folding stairs to the loft: one straight flight of 15 treads from the kids' room up through the attic floor.
func _climb_loft(up: bool) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	player.script_speed = 3.0
	var lo := Level.LOFT_BASE + Vector3(0.0, 0.05, 0.0)
	var hi := Level.LOFT_TOP + Vector3(0.0, 0.05, 0.0)
	# the stairs stand against the back wall: he steps from the lane to their foot, climbs, and steps back into the lane at the other end
	var route := [lo, hi, Vector3(hi.x + 0.45, hi.y, 0.0)] if up else [hi, lo, Vector3(lo.x - 0.45, lo.y, 0.0)]
	await _walk_route(route, {1: Level.LOFT_STEPS}, 2.4)
	player.script_speed = 0.0
	player.velocity = Vector3.ZERO
	player.locked = false

func _look_out() -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	await _go_to_spot("window")      # up to the sink, face the window, lean on the worktop and look out
	var lean := create_tween()
	lean.tween_property(player, "cutscene_lean", -0.22, 0.35).set_trans(Tween.TRANS_SINE)
	lean.parallel().tween_property(player, "cutscene_arms", Vector2(1.2, 1.1), 0.35).set_trans(Tween.TRANS_SINE)
	await lean.finished
	await hud.show_window_view(8.0)
	_clear_gesture()
	await _leave_spot()
	player.locked = false
	if looked:
		return
	looked = true
	Game.say("KÁJA: Takhle teda ne! Žádní imperialističtí zřízenci nebudou útočit na NÁS!", 4.4)

func _update_objective() -> void:
	if stage != "search":
		return
	if thought:
		hud.set_objective("Vyjdi po schodech na půdu – dědův svazek")
	else:
		hud.set_objective("Najdi dědovu flintu – prohledáno %d/%d" % [mini(searched.size(), NEED), NEED])

# How Kája searches each spot: [x he steps to (NAN = stay where he is, clamped to the reach of the spot), depth he steps to (- toward the back wall,
# + toward the camera), body: "low" (down on his haunches: under a bed, a bottom drawer), "bend" (bent over a sofa / a worktop), "mid" (hands in a drawer
# or a cupboard at chest height), "high" (reaching up to a shelf / a coat hook)].
const SEARCH_POSE := {
	"bed": [-12.2, 1.75, "low", 0.8, -1], "wardrobe": [-16.3, -0.4, "mid"], "amp": [-15.3, -0.5, "low"], "desk": [-10.45, -0.25, "mid"],
	"fridge": [-9.3, -0.4, "mid"], "kitchen": [-6.9, -0.4, "bend"], "sofa": [-2.8, 1.45, "bend"], "phone": [-3.95, -0.5, "mid"],
	"wallunit": [-15.1, -0.5, "high"], "sofa_cs": [-11.72, -0.2, "bend"], "bunkbed": [-9.7, -0.3, "low"], "kidsdesk": [-7.95, -0.2, "mid"],
	"coatrack": [-2.2, -0.3, "high"], "skis": [-16.3, -0.45, "mid"], "mannequin": [-10.3, -0.05, "mid"], "bike": [-8.55, -0.15, "low"],
	"carpet": [-2.6, -0.45, "low"], "bundle": [-12.45, -0.05, "low", 0.45],
	"calendar": [-8.1, -0.45, "look"], "radio": [-16.0, -0.5, "high"], "television": [-1.15, 1.55, "low"], "window": [NAN, -0.5, "look"],
}

# Kája steps up to the spot, turns to it (back to the camera for the back wall, face to the camera for the sofa / TV in front) and stays there turned.
func _go_to_spot(id: String) -> bool:
	if not SEARCH_POSE.has(id):
		return false
	var spec: Array = SEARCH_POSE[id]
	var p := player.global_position
	var it := {}
	for c in level.interactables:
		if c.id == id:
			it = c
	var tx: float = p.x if is_nan(float(spec[0])) else float(spec[0])
	if is_nan(float(spec[0])) and not it.is_empty():
		tx = clampf(p.x, float(it.x) - 0.4, float(it.x) + 0.4)
	var target := Vector3(tx, p.y, float(spec[1]))
	var dx := target.x - p.x
	if absf(dx) > 0.08:
		player.turn_to(1 if dx > 0.0 else -1, 0.22)
	player.script_speed = 3.0
	var tw := create_tween()
	tw.tween_property(player, "global_position", target, clampf(Vector2(dx, target.z - p.z).length() / 2.4, 0.15, 1.4)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.script_speed = 0.0
	var toward := float(spec[4]) if spec.size() > 4 else (-1.0 if target.z < 0.3 else 1.0)      # the back wall (-1) or the front of the room (+1)
	var yaw := float(player.facing) * (PI / 2.0) * (float(spec[3]) if spec.size() > 3 else 0.8) * -toward      # (not fully: a three-quarter view keeps his hands in sight)
	var turn := create_tween()
	turn.tween_property(player._model, "rotation:y", yaw, 0.28).set_trans(Tween.TRANS_SINE)
	await turn.finished
	return true

# The search itself: the body goes into the pose of the spot and the hands rummage (alternating), then he straightens up. dur in seconds.
func _rummage(kind: String, dur := 1.5) -> void:
	var squat := {"low": 0.85, "bend": 0.15, "mid": 0.0, "high": 0.0, "look": 0.0}.get(kind, 0.0) as float
	var lean := {"low": -0.45, "bend": -0.7, "mid": -0.18, "high": 0.08, "look": 0.0}.get(kind, 0.0) as float
	var head := {"low": -0.2, "bend": -0.25, "mid": -0.05, "high": 0.4, "look": 0.12}.get(kind, 0.0) as float
	var reach := {"low": 1.25, "bend": 1.35, "mid": 1.45, "high": 2.55, "look": 0.25}.get(kind, 0.0) as float
	var dig := 0.0 if kind == "look" else 0.35
	var tw := create_tween()
	tw.tween_method(func(u: float):
		var k := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.8, 1.0, u))      # into the pose, hold, back up
		var w := sin(u * TAU * 3.0)      # the hands take turns in the drawer
		player.cutscene_squat = squat * k
		player.cutscene_lean = lean * k
		player.cutscene_head = head * k + 0.06 * w * k
		player.cutscene_arms = Vector2(reach + dig * w, reach - dig * w) * k, 0.0, 1.0, dur)
	await tw.finished
	_clear_gesture()

func _clear_gesture() -> void:
	player.cutscene_squat = 0.0
	player.cutscene_lean = 0.0
	player.cutscene_head = 0.0
	player.cutscene_arms = Vector2.ZERO

# Back from the spot: he turns along the lane again and steps back into it.
func _leave_spot() -> void:
	var tw := create_tween()
	tw.tween_property(player._model, "rotation:y", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if absf(player.global_position.z) > 0.05:
		player.script_speed = 3.0
		var back := create_tween()
		back.tween_property(player, "global_position:z", 0.0, clampf(absf(player.global_position.z) / 2.4, 0.15, 0.5)).set_trans(Tween.TRANS_SINE)
		await back.finished
		player.script_speed = 0.0

func _search(id: String) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	var posed := await _go_to_spot(id)
	Sfx.play("rummage", -4.0)
	if posed:
		await _rummage(String(SEARCH_POSE[id][2]), 1.5)
	else:
		await _wait(0.9)
	var line: String = JOKES.get(id, "Tady flinta není.")
	Game.say("KÁJA: " + line, 4.2)
	if posed:
		await _leave_spot()
	player.locked = false
	if stage == "search" and not (id in LOFT) and not searched.has(id):
		searched[id] = true
		_clear_marks(id)
		_update_objective()
		if searched.size() >= NEED and not thought:
			_think_of_loft()

# ------------------------------------------------------------------ C1: where to search, and the saucer over the roof
var _marks := {}      # id -> Label3D "?" over a spot that can still be searched

func _show_search_marks() -> void:
	for it in level.interactables:
		var id := String(it.id)
		if not JOKES.has(id) or id in LOFT or searched.has(id) or _marks.has(id):
			continue
		var l := Label3D.new()
		l.text = "?"
		l.font_size = 96
		l.pixel_size = 0.008
		l.outline_size = 14
		l.modulate = Color(1.0, 0.85, 0.35)
		l.outline_modulate = Color(0.25, 0.12, 0.0)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.position = Vector3(float(it.x), float(it.y) + 1.9, 0.4)
		add_child(l)
		_marks[id] = l
		var bob := l.create_tween().set_loops()
		bob.tween_property(l, "position:y", l.position.y + 0.12, 0.7).set_trans(Tween.TRANS_SINE)
		bob.tween_property(l, "position:y", l.position.y, 0.7).set_trans(Tween.TRANS_SINE)

func _clear_marks(only := "") -> void:
	for id in _marks.keys():
		if only == "" or id == only:
			if is_instance_valid(_marks[id]):
				(_marks[id] as Node).queue_free()
			_marks.erase(id)

# A while into the search the saucer comes down low over the roof (HouseBackdrop.flyover): the searchlight sweeps the rooms, the house shakes.
func _flyover_later() -> void:
	await _wait(9.0)
	if stage != "search" or _aborted or level.house_backdrop == null or not is_instance_valid(level.house_backdrop):
		return
	Game.say("Rozhlas: …vzdušný prostor nad Lhotou… opakuji, nevycházejte…", 3.0)
	await _wait(1.5)
	level.house_backdrop.flyover()
	await _wait(2.0)
	if stage == "search":
		Game.say("KÁJA: Letí to přímo nad střechou! Rychle, flintu!", 3.2)

# Only after NEED searched spots does Kája remember that the old things live in the loft (the stairs to it have been there all along).
func _think_of_loft() -> void:
	await _wait(4.4)
	if thought or stage != "search":
		return
	thought = true
	_clear_marks()      # the rest of the house is beside the point now: the loft
	Game.say("KÁJA: Zbývá už jen půda. Děda tam vždycky něco schovával!", 3.6)
	_update_objective()

func _set_prompt(id: String) -> void:
	for it in level.interactables:
		if it.id == id:
			(it.label as Label3D).text = "[E] " + PROMPTS[id]

func _open_bundle() -> void:
	if not thought:
		Game.say("KÁJA: Nějaký svazek zabalený v dece. Nejdřív projdu dům, tohle počká.", 3.6)
		return
	player.locked = true
	player.velocity = Vector3.ZERO
	await _go_to_spot("bundle")
	# down on his haunches by the bundle: he tips it over onto the floor, unties it and the flintlock lies on the open blanket
	var down := create_tween().set_parallel(true)
	down.tween_property(player, "cutscene_squat", 0.85, 0.35).set_trans(Tween.TRANS_SINE)
	down.tween_property(player, "cutscene_lean", -0.4, 0.35).set_trans(Tween.TRANS_SINE)
	down.tween_property(player, "cutscene_head", -0.25, 0.35).set_trans(Tween.TRANS_SINE)
	down.tween_property(player, "cutscene_arms", Vector2(1.3, 1.2), 0.35).set_trans(Tween.TRANS_SINE)
	await down.finished
	Sfx.play("rummage", -4.0, 1.1)
	var wrap_pos := level.trunk_lid.position
	var tw := create_tween()
	tw.tween_property(level.trunk_lid, "rotation_degrees:z", -92.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(level.trunk_lid, "position", wrap_pos + Vector3(-0.1, 0.03, 0.35), 0.7)      # it falls along the floor in front of him (x -13.1 .. -11.65)
	tw.parallel().tween_property(player, "cutscene_arms", Vector2(1.6, 0.9), 0.35).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Sfx.play("door", -4.0, 1.3)
	var lying := Vector3(player.global_position.x, Level.F3 + 0.3, wrap_pos.z + 0.3)      # on the opened blanket in front of his knees (the blanket stays lying there)
	level.gun_node.position = lying
	level.gun_node.rotation = Vector3(0.0, 0.0, 0.0)
	level.gun_node.visible = true
	await _wait(0.6)
	# he takes it in both hands and stands up with it: the gun rises with his hands to the chest, then goes over the shoulder
	var lift := create_tween().set_parallel(true)
	var hands := player.global_position + Vector3(0.35 * float(player.facing), 1.15, 0.12)
	lift.tween_property(level.gun_node, "position", hands, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lift.tween_property(level.gun_node, "rotation:z", deg_to_rad(18.0), 0.7)
	lift.tween_property(player, "cutscene_squat", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	lift.tween_property(player, "cutscene_lean", 0.05, 0.7).set_trans(Tween.TRANS_SINE)
	lift.tween_property(player, "cutscene_head", 0.1, 0.7).set_trans(Tween.TRANS_SINE)
	lift.tween_property(player, "cutscene_arms", Vector2(1.5, 1.5), 0.7).set_trans(Tween.TRANS_SINE)
	await lift.finished
	await _wait(0.5)
	Sfx.play("pickup")
	level.gun_node.visible = false
	_clear_gesture()
	level.remove_interactable("bundle")
	stage = "gun"
	player.slung = true      # the rifle hangs on his shoulder while he walks through the house
	gun_found.emit()
	Game.say("KÁJA: Dědova brokovnice! Snad ji děda dobře vyčistil…", 4.2)
	await _leave_spot()
	player.locked = false
	level.clear_interactables(["home", "stairs_up", "stairs_down", "hatch_down"])
	hud.set_objective("Vyraz ven – dolů a ke dveřím")

# ------------------------------------------------------------------ leaving the house, uncle Milan

func _exit_house() -> void:
	stage = "exit"
	_clear_marks()
	player.locked = true
	player.velocity = Vector3.ZERO
	player.facing = 1
	hud.set_objective("")
	cam.focus_active = true
	cam.focus_pos = Vector2(0.4, 1.5)
	cam.focus_dist = 10.5
	await _wait(0.5)
	door_opened.emit()
	Sfx.play("door")
	var tw := create_tween()
	tw.tween_property(level.door_pivot, "rotation_degrees:y", 80.0, 1.1).set_trans(Tween.TRANS_SINE)
	await tw.finished
	# Kája walks out of the open door into the dusk: as he steps over the threshold the picture goes black, the cutaway house turns into its plain facade and the street fades up ...
	player.script_speed = 3.0
	player.facing = 1
	player.set_yaw(0.0)
	var outside := create_tween()
	outside.tween_property(player, "global_position", Vector3(2.4, 0.05, 0.0), 1.7)
	await _wait(0.9)
	await hud.fade_black(1.0, 0.45)
	player.set_pajamas(false)      # the day clothes are back on the street (under the black, like the house swap)
	level.set_void(false)
	level.swap_to_exterior(false)      # under the black the cutaway becomes the ordinary facade, so the street never shows the inside of the house
	Sfx.play_at("npc_shot", 16.0, -3.0)
	await hud.fade_black(0.0, 0.9)
	if outside.is_running():
		await outside.finished
	player.script_speed = 0.0
	await _wait(0.5)
	# The street scene with uncle Milan is skipped (MilanScene stays in the code, switched off): Kája walks straight on.
	_forget_milan()
	cam.focus_active = false
	hud._stats_panel.visible = true
	await _wait(0.4)
	player.slung = false
	player.locked = false
	stage = "done"
	finished.emit()

func _forget_milan() -> void:
	if level.milan and is_instance_valid(level.milan):
		level.milan.queue_free()

# ------------------------------------------------------------------ family houses: rest for five seconds and heal

# what the neighbour does about it: [line, treatment (see RestScene.KINDS)]
var _heal_deck: Array = []
const HEAL_LINES := [
	["Tak pojď, Kájo, nalijeme na to peroxid a bude to dobrý.", "peroxid"],
	["Sedni si, hochu, uvařím ti čaj s rumem.", "caj"],
	["Ukaž to koleno… panebože, na to dáme Alpu!", "alpa"],
	["Strejda má slivovici. Na dezinfekci, samozřejmě.", "slivovice"],
	["Namažu ti to heřmánkem a bude to jako nové.", "heřmánek"],
	["Ještě že mám doma ten obvaz od Červeného kříže.", "obvaz"],
	["Neboj, tohle spraví jód a hodina klidu.", "jod"],
	["Pojď dál, venku to stejně nikam neuteče… skoro.", "odpocinek"],
	["Chvilku odpočiň, Kájo, tady tě nikdo nenajde.", "odpocinek"],
	["Teta ti ohřála řízky. Najez se a jedeš dál.", "rizek"],
	["Řízek ještě voní, sněz ho, dokud je teplý.", "rizek"],
	["Otevři pusu, to je řízek, ne nějaký americký hamburger.", "rizek"],
	["Jen se hezky natáhni, já ti to koleno obvážu jak v nemocnici.", "obvaz"],
	["Stříkne to, zasyčí to a za chvíli budeš zase jako rybička.", "peroxid"],
	["Vypij to horký, v tom čaji je hlavně rum, ať se ti zahřejou nohy.", "caj"],
	["Tohle mi dával ještě dědeček na koně. Panáka a je to.", "slivovice"],
	["Alpa na záda, Alpa na kolena a jsi zase k světu.", "alpa"],
	["Heřmánek je od babičky, od něj ještě nikdo neumřel.", "heřmánek"],
	["Jód pálí, ale co nepálí, to nehojí. Drž se!", "jod"],
	["Zhasnu to rádio, ať si aspoň na chvíli zdřímneš.", "odpocinek"],
	["Lehni si na gauč, polštář je po tetě Mařce, je měkkej.", "odpocinek"],
	["Támhle jsou ti bramborový hranolky k řízku, jez!", "rizek"],
]

func _enter_home(it: Dictionary) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("door", -4.0)
	Game.resting = true
	player.set_inside(true)
	level.remove_interactable_at(it)
	if _heal_deck.is_empty():      # C1: each house tends Kája differently until all were used
		_heal_deck = HEAL_LINES.duplicate()
		_heal_deck.shuffle()
	var pick: Array = _heal_deck.pop_back()
	var need := Player.MAX_HEALTH - player.health
	var heal := create_tween()
	for i in 10:
		heal.tween_interval(0.5)
		heal.tween_callback(func(): player.heal(ceili(need / 10.0)))
	await hud.show_rest(6, "v domě", pick[1], "BABIČKA: " + pick[0], player)
	player.heal(Player.MAX_HEALTH)
	Sfx.play("door", -6.0, 1.2)
	Game.resting = false
	player.set_inside(false)
	player.locked = false
	Game.say("KÁJA: Uf, to zabralo. Jdeme dál!", 2.6)
