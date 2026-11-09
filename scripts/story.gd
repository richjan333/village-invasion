class_name Story
extends Node
# The opening: a title card, then the phone rings in the dark house - uncle Milan wakes Kája and sends him to the window. He looks out, searches
# the house (three floors) for grandad's flintlock, leaves through the front door onto the street and Milan runs past once more.

signal gun_found
signal door_opened
signal finished

const YAW_TO_CAMERA := -90.0     # model yaw (degrees) that makes the hero face the camera (+X maps to +Z; +90 = back to the camera, walking into the scene)
const NEED := 4        # searched spots before the loft stairs unfold
const LOFT := ["skis", "mannequin", "bike", "carpet", "trunk"]

const PROMPTS := {
	"window": "Podívat se z okna", "stairs_up": "Jít nahoru", "stairs_down": "Jít dolů",
	"bed": "Prohlédnout postel", "wardrobe": "Prohledat skříň", "amp": "Prozkoumat kombo", "desk": "Prohledat stůl",
	"fridge": "Otevřít lednici", "kitchen": "Prohledat linku", "sofa": "Prohledat gauč",
	"wallunit": "Prohledat sektor", "sofa_cs": "Prohledat sedačku", "bunkbed": "Prohledat palandu",
	"kidsdesk": "Prohledat stůl", "coatrack": "Prohledat kabáty", "phone": "Prozkoumat telefon",
	"skis": "Prohlédnout lyže", "mannequin": "Prohlédnout pannu", "bike": "Prohlédnout kolo", "carpet": "Prohlédnout koberec",
	"trunk": "Otevřít truhlu", "hatch_up": "Vyjít na půdu", "hatch_down": "Sejít dolů",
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
var _busy := false

func setup(l: Level, p: Player, c: Camera3D, h: Hud) -> void:
	level = l
	player = p
	cam = c
	hud = h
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
	level.clear_interactables(["home"])
	level.door_pivot.rotation_degrees.y = 80.0
	level.milan.visible = false
	_forget_milan()
	level.swap_to_exterior(false)
	finished.emit()

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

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
		await hud.card_in("Lhota", "11. května 1984, 6:47", "Kája ještě spí. Z rádia hlásí cvičný poplach. Nad vesnicí se ale snáší stříbrné talíře a strejda Milan to pochopil jako první.", 0.8, 3.6)
	if _aborted:
		return
	Sfx.start_loop("phone", -3.0)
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
	ear.tween_property(player, "cutscene_arms:x", 2.9, 0.4)      # the hand goes up to the receiver
	_make_handset()
	await _answer_phone()
	create_tween().tween_property(player, "cutscene_arms:x", 0.0, 0.4)
	_drop_handset()
	_cine_camera(false)
	hud.show_hint("A/D – chůze   MEZERNÍK – skok   E – použít", 7.0)

# ------------------------------------------------------------------ the wake-up film: close on the bed, phone rings, Kája throws the duvet off and walks to it
# Kája's hip joint rests at BED_HIP on the mattress; the body is turned about it from lying on his back to sitting up (the legs keep pointing along the bed).
const BED_HIP := Vector2(-12.25, 0.93)
const BED_HIP_TRIPO := Vector2(-12.25, 0.74)      # the Tripo bed (assets/tripo/story/bed.glb) has its own duvet and a lower mattress: Kája lies in it, the film's duvet is not built
const HIP_LOCAL := Vector2(-0.04, 0.653)      # LegL / LegR pivot in the hero's model space
const PHONE_STAND := Vector3(-4.5, 0.05, 0.0)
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
	hud._stats_panel.visible = not on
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

# The receiver in Kája's raised hand while he talks (a bakelite handle with the ear and mouth cups).
var _handset: Node3D

func _make_handset() -> void:
	_handset = Node3D.new()
	var black := Art.toon(Color(0.08, 0.08, 0.09))
	var bar := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.028
	bm.height = 0.24
	bar.mesh = bm
	bar.material_override = black
	bar.rotation.x = PI / 2.0
	_handset.add_child(bar)
	for z in [-0.11, 0.11]:
		var cup := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.045
		cm.height = 0.05
		cup.mesh = cm
		cup.material_override = black
		cup.position = Vector3(0, 0.025, z)
		_handset.add_child(cup)
	player._model.add_child(_handset)

func _drop_handset() -> void:
	if is_instance_valid(_handset):
		_handset.queue_free()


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
	floor_walk.tween_property(player, "global_position:z", 0.0, 1.2)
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
	stage = "wake"
	Game.say("KÁJA: Haló…? Kdo se opovažuje budit pracujícího člověka?", 3.0)
	await _wait(3.2)
	Game.say("STRÝC MILAN (telefon): Kájo! Konečně! Už deset minut ti to zvoním! Vstávej a podívej se z okna!", 4.2)
	await _wait(4.4)
	Game.say("KÁJA: Z okna? Strejdo, vždyť je teprve čtvrt na sedm…", 3.0)
	await _wait(3.2)
	Game.say("PANÍ NOVÁKOVÁ (na lince): Pane Milane, neblázněte, v rádiu říkali cvičný poplach.", 3.6)
	await _wait(3.8)
	Game.say("STRÝC MILAN (telefon): Paní Nováková, odložte to! Kájo, běž do kuchyně a koukni z okna! Něco je nad vesnicí! Honem!", 4.6)
	await _wait(4.8)
	Sfx.play("pickup", -6.0, 0.8)
	create_tween().tween_property(level.siren_light, "light_energy", 1.1, 2.0)
	Game.say("Rozhlas: Občané, zachovejte klid! Toto není cvičení.", 3.4)
	await _wait(3.4)
	Game.say("KÁJA: Tak to cvičení není… Musím se podívat z okna v kuchyni.", 3.2)
	hud.set_objective("Podívej se z okna v kuchyni (E)")
	_set_phone_prompt(PROMPTS["phone"])
	player.locked = false

# ------------------------------------------------------------------ [E]

func _process(_delta: float) -> void:
	if is_instance_valid(_handset):
		var pose := player._model.get_node_or_null("TripoPose")
		if pose and pose.arms[0].has("target"):
			_handset.position = pose.arms[0].target + Vector3(0.05, 0.02, 0.0)      # the near hand, which the pose driver puts at the ear
			_handset.rotation = Vector3(0.0, 0.0, -0.25)
	if _cine and (Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_SPACE)):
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
		"radio": await _home_detail("KÁJA: Hlášení skončilo. Aspoň na chvíli je klid.", true)
		"television": await _home_detail("KÁJA: Zkouška vysílání. Obraz nikde.")
		"calendar": await _home_detail("KÁJA: Jedenáctého května. A já mám dneska jít na praxi…")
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
		"trunk": await _open_trunk()
		"home": await _enter_home(it)
		_: await _search(it.id)
	_busy = false

func _home_detail(line: String, quiet_siren := false) -> void:
	player.locked = true
	if quiet_siren:
		Sfx.stop_loop("siren")
		level.siren_light.light_energy = 0.0
	Game.say(line, 2.8)
	await _wait(2.8)
	player.locked = false

# The feet land on discrete treads (13 per flight) instead of sliding up a ramp.
func _stair_step(a: Vector3, b: Vector3, t: float, steps := 13) -> void:
	var n := float(steps)
	var stepped := floorf(t * n) / n if t < 1.0 else 1.0
	var p := a.lerp(b, t)
	p.y = lerpf(a.y, b.y, stepped)
	player.global_position = p
	player.velocity = Vector3.ZERO

# Walks `route` (points with their own heights) with the stepping gait: flights lift the knees, a change of direction is a real turn on the spot.
func _walk_route(route: Array, flights: Dictionary, dur: float) -> void:
	var tw := create_tween()
	var face_now := player.facing
	tw.tween_property(player, "global_position", route[0], 0.3)
	for k in range(1, route.size()):
		var a: Vector3 = route[k - 1]
		var b: Vector3 = route[k]
		var dx := b.x - a.x
		if absf(dx) > 0.05:
			var dir := 1 if dx > 0.0 else -1
			if dir != face_now:
				face_now = dir
				tw.tween_callback(player.turn_to.bind(dir))
		elif k > 1 and absf(b.z - a.z) > 0.05:
			pass
		if flights.has(k):
			tw.tween_callback(func(): player.stair_gait = true)
			var steps: int = flights[k]
			tw.tween_method(func(t: float): _stair_step(a, b, t, steps), 0.0, 1.0, dur * 0.7)
			tw.tween_callback(func(): player.stair_gait = false)
		else:
			tw.tween_property(player, "global_position", b, dur * 0.3)
	await tw.finished
	player.stair_gait = false

func _climb(to: Vector3, face: int, dur := 1.6) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	player.turn_to(face)
	player.script_speed = 3.0
	if maxf(player.position.y, to.y) < Level.F3 - 0.3 and maxf(player.position.y, to.y) > Level.F2 - 0.2:
		var route := [Vector3(-0.9, 0.05, -0.95), Vector3(-3.9, Level.F2 / 2.0 + 0.05, -0.95), Vector3(-3.9, Level.F2 / 2.0 + 0.05, 0.3), Vector3(-0.9, Level.F2 + 0.05, 0.3)]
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
	var route := [lo, hi] if up else [hi, lo]
	await _walk_route(route, {1: Level.LOFT_STEPS}, 2.4)
	player.script_speed = 0.0
	player.velocity = Vector3.ZERO
	player.locked = false

func _look_out() -> void:
	player.locked = true
	await hud.show_window_view(8.0)
	player.locked = false
	if looked:
		return
	looked = true
	stage = "search"
	Game.say("KÁJA: Takhle teda ne! Žádní imperialističtí zřízenci nebudou útočit na NÁS!", 4.4)
	_after_look()

func _after_look() -> void:
	await _wait(4.6)
	hud.show_hint("Najdi flintu – prohledej dům (E). Nezapomeň na schody nahoru.", 7.0)
	_update_objective()

func _update_objective() -> void:
	if stage != "search":
		return
	if level.ladder.visible:
		hud.set_objective("Vyjdi po schodech na půdu – dědova truhla")
	else:
		hud.set_objective("Najdi dědovu flintu – prohledáno %d/%d" % [mini(searched.size(), NEED), NEED])

func _search(id: String) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("rummage", -4.0)
	await _wait(0.9)
	player.locked = false
	var line: String = JOKES.get(id, "Tady flinta není.")
	Game.say("KÁJA: " + line, 4.2)
	if stage == "search" and not (id in LOFT) and not searched.has(id):
		searched[id] = true
		_update_objective()
		if searched.size() >= NEED and not level.ladder.visible:
			_unfold_ladder()

func _unfold_ladder() -> void:
	await _wait(4.4)
	if level.ladder.visible:
		return
	Game.say("KÁJA: Zbývá už jen půda. Děda tam vždycky něco schovával!", 3.6)
	level.ladder.visible = true
	Sfx.play("door", -6.0, 1.2)
	level.add_interactable("hatch_up", Level.LOFT_BASE.x - 0.2, Level.F2, 0.7)
	level.add_interactable("hatch_down", Level.LOFT_TOP.x + 0.2, Level.F3, 0.7)
	_set_prompt("hatch_up")
	_set_prompt("hatch_down")
	_update_objective()

func _set_prompt(id: String) -> void:
	for it in level.interactables:
		if it.id == id:
			(it.label as Label3D).text = "[E] " + PROMPTS[id]

func _open_trunk() -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("door", -4.0, 1.3)
	var tw := create_tween()
	tw.tween_property(level.trunk_lid, "rotation_degrees:x", -105.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	level.gun_node.position = level.gun_pos
	level.gun_node.visible = true
	await _wait(0.9)
	Sfx.play("pickup")
	level.gun_node.visible = false
	level.remove_interactable("trunk")
	stage = "gun"
	gun_found.emit()
	Game.say("KÁJA: Dědova brokovnice! Snad ji děda dobře vyčistil…", 4.2)
	player.locked = false
	level.clear_interactables(["home", "stairs_up", "stairs_down", "hatch_down"])
	hud.set_objective("Vyraz ven – dolů a ke dveřím")

# ------------------------------------------------------------------ leaving the house, uncle Milan

func _exit_house() -> void:
	stage = "exit"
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
	await _wait(0.4)
	player.locked = false
	stage = "done"
	finished.emit()

func _forget_milan() -> void:
	if level.milan and is_instance_valid(level.milan):
		level.milan.queue_free()

# ------------------------------------------------------------------ family houses: rest for five seconds and heal

# what the neighbour does about it: [line, treatment (see RestScene.KINDS)]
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
	var pick: Array = HEAL_LINES[randi() % HEAL_LINES.size()]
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
