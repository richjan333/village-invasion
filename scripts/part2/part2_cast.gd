class_name Part2Cast
extends Node
# The living cast of part 2: the witnesses and gags the zone builders only place as baked props. Built once per run by Main.begin_part2().
#   - estate: the granny beats the alien like a carpet, then carries it home; the balcony witness (Hubáček) gestures when he talks;
#   - industry: the alien without a pass paces in front of the barrier, the guard stops him, searches his pockets ...; the watchman stamps papers;
#   - forest: the hunter Hajný on his stand covers the hero with a rifle and tells him what he saw from the stand;
#   - farm: the milkmaid Boženka, Kája's aunt, shoots at the aliens from her window, greets him, worries about him and cheers him on.
# Every witness who is quoted in a caption (the "Name: text" lines of the zones) talks and gestures at that moment.

const HUNTER_STAND_NODE := "HajnyOnStand"      # the visual branch puts the hunting stand's node here (route position, FrameB local); see docs/CLAUDE_VISUAL_HANDOFF.md
const HUNTER_FALLBACK := Vector3(1665.8, 0.75, -2.8)      # the old stump, where the static hunter sat
const BOZENKA_AT := Vector3(1816.0, 0.0, -3.65)
const SPEAKERS := {"Hubáček": "hubacek", "Novotný": "novotny", "Vrátný Novotný": "novotny", "Vrátný": "guard", "Elektrikář Kuba": "kuba", "Hajný": "hunter", "Boženka": "bozenka", "Teta Boženka": "bozenka"}
# Teta Boženka: what she calls to her nephew from the hatch (idle, after he gets hurt, after one of her own hits).
const AUNT_IDLE := [
	"Kájo, vzal sis čepici? V noci je tu zima.",
	"Ty jsi mi vyrostl! Posledně jsi byl takovejhle.",
	"Mamince vyřiď, že jí pošlu tvaroh. Jestli mi zbude nějaká kráva.",
	"Neběhej mi tu s tou flintou po dvoře! …No dobře, běhej.",
	"Až tohle skončí, uvařím ti knedlíky. Ty se mnou nehádej.",
]
const AUNT_HURT := ["Kájo! Opatrně, co bych řekla tvý mámě?!", "Kryj se, ty trdlo! Za ty pytle!", "Jau! To bych mu nedarovala, Kájo!"]
const AUNT_HIT := ["Mám ho! Vidíš, Kájo, teta to ještě umí!", "A máš to! Tohle je za Stračenu!", "Trefa! Ty krávy mi vrátíš, potvoro!"]

var player: Player
var director: Part2Director
var evidence: Part2Evidence
var actors := {}                  # role -> StageActor
var hunter_fire: StageShooter
var bozenka_fire: StageShooter
var pepa_fire: StageShooter
var _pepa_greeted := false
var erased_hunter := 0            # triangles of the baked hunter removed (0 once the builder no longer bakes him)
var erased_bozenka := 0
var _hunter_greeted := false
var _bozenka_greeted := false
var _gate_running := false
var _granny_started := false
var _ambient_t := 4.0
var _jzd_entered := false
var _aunt_t := 6.0
var _aunt_hurt_cd := 0.0
var _last_health := -1
var _hubacek_wave_cd := 0.0
var _mysterious: StageActor
var _mysterious_seen := false
var _fanda: Node

func setup(p: Player, d: Part2Director, e: Part2Evidence) -> void:
	player = p
	director = d
	evidence = e
	for a in get_tree().get_nodes_in_group("stage_actor"):
		var actor := a as StageActor
		if actor and actor.role != "":
			actors[actor.role] = actor
	var fanda_actor := actors.get("fanda") as StageActor
	_fanda = Part2.root.find_child("FandaDrunk", true, false) if Part2.root else null
	if fanda_actor and evidence and evidence.level:
		evidence.level.add_interactable("fanda_drunk", fanda_actor.global_position.x, fanda_actor.global_position.y, 1.8, "Promluvit s Frantou")
	for role in ["guard", "novotny"]:
		if actors.has(role):
			(actors[role] as StageActor).give_pistol()
	_bind_lives()
	_make_mysterious()
	_make_hunter()
	if evidence and evidence.level:
		evidence.level.add_interactable("hunter_talk", Part2.world_x(1664.0), 0.0, 1.8, "Promluvit s hajným")
	_make_pepa()
	_make_field_birds()
	_make_bozenka()
	if not Game.caption.is_connected(_on_caption):
		Game.caption.connect(_on_caption)
	if director and not director.cleared.is_connected(_on_cleared):
		director.cleared.connect(_on_cleared)

# ------------------------------------------------------------------ the lives of the estate and the gate (their one-shot gags are taken over here)

func _lives() -> Dictionary:
	var out := {}
	if Part2.root == null:
		return out
	for n in Part2.root.find_children("*", "Node3D", true, false):
		if n.name == "EstateLife" or n.name == "NoPassGag":
			out[String(n.name)] = n
	return out

func _bind_lives() -> void:
	var lives := _lives()
	if lives.has("EstateLife"):
		(lives["EstateLife"] as Node).set("gag", Callable(self, "_granny_gag"))
	if lives.has("NoPassGag"):
		_swap_gate_alien(lives["NoPassGag"])
		(lives["NoPassGag"] as Node).set("gag", Callable(self, "_gate_gag"))

# --- the granny (the old man of the estate): beats the alien draped over the rack like a carpet, lets it fall, then drags it home by the tail
# (2026-11-30, Rich: „gag s vyklepáním vetřelce přeanimuj“): a proper wind-up with the whole body, the beater over the shoulder, whacks with a pause
# to look at the dust, a last two-handed blow that knocks it off the bar, and the walk home pulling it along the ground (CarpetAlien does the alien).

func _granny_gag() -> void:
	if _granny_started:
		return
	_granny_started = true
	var granny := actors.get("granny") as StageActor
	var life: Node = _lives().get("EstateLife")
	if granny == null or life == null:
		return
	var alien: CarpetAlien = null
	var beater: Node3D = null
	for c in life.get_children():
		if c is CarpetAlien:
			alien = c
		elif c is Block:
			beater = c
	granny.busy = true
	granny.face(1.0)
	granny.rotation.y = 0.0
	if beater:
		beater.reparent(granny.model, false)
		beater.position = Vector3(0.55, 1.45, 0.05)
		beater.rotation = Vector3(0.0, 0.0, 0.5)
	if _dev_gag_cam():
		await get_tree().create_timer(0.1).timeout
	granny.say("Já ti dám zvýšenou návštěvnost!", 2.4)
	await _beat_pause(1.0)
	var blows := [[1.0, 0.0], [1.0, 0.0], [1.1, 0.9], [1.0, 0.0], [1.6, 0.0]]      # [strength, pause after]
	for i in blows.size():
		if not is_instance_valid(granny):
			return
		var strength: float = blows[i][0]
		var last := i == blows.size() - 1
		# wind-up: both arms over the head, the beater back over the shoulder, leaning back
		granny.set_arms(2.9 if last else 2.6, 2.9 if last else 1.6)
		var up := create_tween().set_parallel(true)
		if beater:
			up.tween_property(beater, "rotation:z", 1.6 if last else 1.3, 0.3 if last else 0.24).set_trans(Tween.TRANS_SINE)
		up.tween_property(granny, "rotation:z", 0.14 if last else 0.08, 0.26)
		await get_tree().create_timer(0.42 if last else 0.28).timeout
		# the whack: arms down hard, lean in, the beater snaps forward
		granny.set_arms(1.2, 1.2 if last else 0.6)
		var down := create_tween().set_parallel(true)
		if beater:
			down.tween_property(beater, "rotation:z", -0.45, 0.08).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		down.tween_property(granny, "rotation:z", -0.12 if last else -0.08, 0.08)
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(alien):
			alien.whack(strength)
			Sfx.play_at("hit", alien.global_position.x, -5.0 if last else -7.0, 0.6 + 0.08 * i)
			if last:
				Game.shake.emit(0.35)
		# recoil: the beater bounces back a little, the body settles
		var back := create_tween().set_parallel(true)
		if beater:
			back.tween_property(beater, "rotation:z", 0.1, 0.16).set_trans(Tween.TRANS_BACK)
		back.tween_property(granny, "rotation:z", 0.0, 0.25)
		await get_tree().create_timer(0.22).timeout
		if float(blows[i][1]) > 0.0:      # a pause: he waves the dust away and looks at his work
			granny.set_arms(1.0, 0.4)
			granny.say("Pfuj. Prachu jak z kanapy po babičce.", 2.0)
			await _beat_pause(float(blows[i][1]) + 1.1)
		if last and is_instance_valid(alien):
			await get_tree().create_timer(0.35).timeout
			alien.fall()
	granny.rest_arms()
	if beater:
		create_tween().tween_property(beater, "rotation:z", 0.2, 0.3)
	await get_tree().create_timer(1.2).timeout
	if not is_instance_valid(granny):
		return
	granny.say("Vyklepáno.", 1.6)
	await get_tree().create_timer(1.4).timeout
	if not is_instance_valid(granny):
		return
	# he walks round the rack, picks the alien up by the tail and pulls it home along the ground behind him
	await granny.walk_to(Vector3(1075.2, 0.0, -4.6), 1.0)
	if is_instance_valid(alien) and is_instance_valid(granny):
		granny.face(-1.0)
		granny.set_arms(0.5, 0.0)
		alien.reparent(granny.model, true)
		alien.drag_pose()      # on its back behind him, the tail in his hand (CarpetAlien._step_drag follows him)
		if beater:
			beater.visible = false
	await get_tree().create_timer(0.6).timeout
	await granny.walk_to(Vector3(1070.0, 0.0, -8.5), 0.9)
	await granny.walk_to(Vector3(1067.5, 0.0, -12.2), 0.9)
	if is_instance_valid(granny):
		granny.queue_free()      # through the door; the alien goes with him (it is his child node)
	actors.erase("granny")

func _beat_pause(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

# Dev: `--gag-cam` frames the estate's carpet gag close (recordings of the animation).
func _dev_gag_cam() -> bool:
	if not "--gag-cam" in OS.get_cmdline_user_args():
		return false
	var main := get_tree().current_scene
	var cam = main.get("cam") if main else null
	if cam:
		cam.focus_active = true
		cam.focus_pos = Vector2(Part2.world_x(1075.0), 2.2)
		cam.focus_dist = 7.5
	return true

# --- the gate: the alien without a pass walks up to the barrier, the guard stops him, he searches his pockets and backs off, again and again

func _swap_gate_alien(life: Node) -> void:
	for c in life.get_children():
		if String(c.name).begins_with("runner"):
			var old := c as Node3D
			var a := StageActor.create(life, "runner", old.position, 0.0, "gate_alien")
			a.face(1.0)
			a.scale = old.scale
			life.remove_child(old)
			old.queue_free()
			actors["gate_alien"] = a
			return

func _gate_gag() -> void:
	if _gate_running:
		return
	_gate_running = true
	_gate_loop()

func _gate_loop() -> void:
	var alien := actors.get("gate_alien") as StageActor
	var guard := actors.get("guard") as StageActor
	if alien == null or guard == null:
		return
	var home := alien.position
	var rounds := 0
	while is_instance_valid(alien) and is_instance_valid(guard) and Game.part2:
		var near: bool = absf(player.global_position.x - home.x) < 40.0
		if not near:
			await get_tree().create_timer(1.0).timeout
			continue
		# up to the barrier
		await alien.walk_to(Vector3(home.x - 2.6, home.y, home.z), 1.3)
		guard.face(1.0)
		guard.set_arms(2.1, 0.0)      # stop, flat hand
		guard.say("Propustku!", 1.8)
		alien.glance_at_hero(1.0)
		await get_tree().create_timer(0.9).timeout
		await alien.shrug(0.9)
		await alien.pat_pockets(1.8)
		guard.say("Bez razítka ani krok!", 2.2)
		guard.set_arms(2.1, 2.1)
		await get_tree().create_timer(1.2).timeout
		guard.rest_arms()
		# and away from the barrier, backwards, still looking for the stamp
		await alien.walk_to(Vector3(home.x + 1.6, home.y, home.z), 1.0, true)
		await alien.pat_pockets(1.2)
		rounds += 1
		if rounds >= 2:
			# no stamp, no entry: he gives up and trudges off behind the halls
			alien.say("Tak příště.", 2.0)
			await alien.walk_to(Vector3(home.x + 6.0, home.y, home.z - 6.0), 1.2)
			await alien.leave(Vector3(home.x + 40.0, home.y, home.z - 6.0), 1.6)
			actors.erase("gate_alien")
			return
		await get_tree().create_timer(randf_range(2.5, 4.0)).timeout

# ------------------------------------------------------------------ the hunter (forest) and the milkmaid (farm)

func _frame_b() -> Node3D:
	return Part2.root.get_node_or_null("FrameB") as Node3D if Part2.root else null

# A separate first encounter; the hunter on the stand remains a witness.
func _make_mysterious() -> void:
	var fb := _frame_b()
	if fb == null:
		return
	_mysterious = StageActor.create(fb, "villager_old", Vector3(1579.0, 0.0, -3.0), 0.0, "mysterious")
	_mysterious.set_process(false)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("252b30")
	dark.roughness = 1.0
	for mesh in _mysterious.model.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = dark
	var hat := MeshInstance3D.new()
	var brim := CylinderMesh.new()
	brim.top_radius = 0.38
	brim.bottom_radius = 0.38
	brim.height = 0.08
	hat.mesh = brim
	hat.material_override = dark
	hat.position.y = 1.58
	_mysterious.add_child(hat)
	var crown := MeshInstance3D.new()
	var cap := CylinderMesh.new()
	cap.top_radius = 0.19
	cap.bottom_radius = 0.25
	cap.height = 0.32
	crown.mesh = cap
	crown.material_override = dark
	crown.position.y = 1.77
	_mysterious.add_child(crown)
	var lantern := OmniLight3D.new()
	lantern.position = Vector3(0.7, 1.7, 0.1)
	lantern.light_color = Color("e4bd81")
	lantern.light_energy = 0.7
	lantern.omni_range = 4.0
	_mysterious.add_child(lantern)

func _meet_mysterious() -> void:
	_mysterious_seen = true
	var man := _mysterious
	var target := player.global_position
	target.y = man.global_position.y
	if target.distance_to(man.global_position) > 0.01:
		man.look_at(target, Vector3.UP)
	var lines := ["Kdo nejde po cestě, tomu cesta ujde.", "Slyšíš ten les? Dneska mlčí.", "Oni sbírají. Ty ne. Zatím.", "Až uvidíš světlo mezi stromy, nechoď za ním."]
	man.say(lines[randi() % lines.size()], 3.0)
	await get_tree().create_timer(2.0).timeout
	if not is_instance_valid(man):
		return
	Fx.burst(man.global_position + Vector3(0, 0.7, 0), Color(0.55, 0.63, 0.65, 0.5), 18, 1.2, 0.12, 0.8, 0.5)
	var tw := create_tween().set_parallel(true)
	for geometry in man.find_children("*", "GeometryInstance3D", true, false):
		tw.tween_property(geometry, "transparency", 1.0, 1.0)
	await tw.finished
	if is_instance_valid(man):
		man.queue_free()

func _make_hunter() -> void:
	var fb := _frame_b()
	if fb == null:
		return
	var at := HUNTER_FALLBACK
	var marker := fb.find_child(HUNTER_STAND_NODE, true, false) as Node3D
	if marker:
		at = marker.position
		for g in marker.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visible = false      # the live hunter replaces whatever static figure the visual branch put on the stand
	var a := StageActor.create(fb, "villager_old", at, 0.0, "hunter")
	a.face(1.0)
	a.give_rifle("carbine_e58", 1.15)
	actors["hunter"] = a
	hunter_fire = StageShooter.attach(a, {"range_x": 26.0, "range_y": 9.0, "damage": 12, "accuracy": 0.75, "interval": 2.1, "telegraph": 0.55, "mag": 5, "reload_time": 2.8, "reload_line": "Přebíjím! Držte je!"})
	hunter_fire.fired.connect(func(_e, hit): if not hit and randf() < 0.5: a.say("Zatraceně, vedle!", 1.4))
	# Codex source builder keeps the stand figure separate; no mesh surgery.

func _make_pepa() -> void:
	var fb := _frame_b()
	if fb == null:
		return
	# Barn front is z=-7.5; the left half of its gate is open.
	var a := StageActor.create(fb, "villager_old", Vector3(1612.6 - Part2.FIELD_EXTRA, 0.52, -7.65), 0.0, "pepa")
	a.give_rifle("carbine_e58", 1.15)
	actors["pepa"] = a
	pepa_fire = StageShooter.attach(a, {"range_x": 22.0, "range_y": 8.0, "damage": 10, "accuracy": 0.7, "interval": 1.7, "telegraph": 0.5, "mag": 5, "reload_time": 2.5})
	pepa_fire.enabled = false

func _make_field_birds() -> void:
	var fb := _frame_b()
	if Part2.root == null or fb == null:
		return
	var bird_script = preload("res://scripts/part2/zones/fields_bird.gd")
	for i in 6:
		var bird = bird_script.new()
		var physical_x: float = [1377.0, 1391.0, 1405.0, 1494.0, 1515.0, 1537.0][i]
		bird.position = Vector3(physical_x if i < 3 else physical_x - Part2.FIELD_EXTRA, 2.8 + (i % 3) * 0.8, 0.0)
		bird.phase = float(i) * 1.7
		(Part2.root if i < 3 else fb).add_child(bird)

func _make_bozenka() -> void:
	var fb := _frame_b()
	if fb == null:
		return
	var a := StageActor.create(fb, "villager_scarf", BOZENKA_AT, -90.0, "bozenka")
	a.scale = Vector3.ONE * 0.98
	actors["bozenka"] = a
	bozenka_fire = StageShooter.attach(a, {"range_x": 22.0, "range_y": 8.0, "damage": 9, "accuracy": 0.7, "interval": 1.7, "telegraph": 0.5, "mag": 2, "reload_time": 1.5, "reload_line": "Zase prázdná!"})
	bozenka_fire.fired.connect(_bozenka_fired)
	# Static Bozenka was excluded at source by jzd_details.gd.

func _bozenka_fired(_e: Enemy, hit: bool) -> void:
	var b := actors.get("bozenka") as StageActor
	if b and hit and (bozenka_fire.hits == 1 or randf() < 0.35):
		b.say(AUNT_HIT[randi() % AUNT_HIT.size()], 2.4)

# ------------------------------------------------------------------ the witnesses talk (the captions of the zones name them)

func _on_caption(text: String, _seconds: float) -> void:
	var who := text.get_slice(":", 0)
	if not SPEAKERS.has(who):
		return
	var actor := actors.get(SPEAKERS[who]) as StageActor
	if actor == null or not is_instance_valid(actor):
		return
	actor.speaking = 3.2
	actor.glance_at_hero(2.0)
	if actor.role == "hubacek":
		actor.face(signf(player.global_position.x - actor.global_position.x))
		_hubacek_wave_cd = 3.8
		actor.wave(3.2, true)
	elif text.contains("doprava") or text.contains("→"):
		actor.point(1.0, 0.1, 1.6)
	elif text.contains("?") or text.contains("nechal"):
		actor.shrug(1.4)

func _on_cleared(enc: Dictionary) -> void:
	var h := actors.get("hunter") as StageActor
	if h and absf(float(enc.get("x", 0.0)) - 1688.0) < 30.0:
		h.say("Kájo, pojď pod posed! Něco ti musím říct!", 3.2)

# ------------------------------------------------------------------ per-frame: greetings, ambient gestures

func _process(delta: float) -> void:
	if player == null or not Game.part2 or Game.state != Game.State.PLAY:
		return
	if not _mysterious_seen and is_instance_valid(_mysterious) and player.global_position.distance_to(_mysterious.global_position) < 9.0:
		_meet_mysterious()
	var px := Part2.route_x(player.global_position.x)
	if player.locked:      # a cutscene (the farm's epilogue, a rest): no greeting talks over it
		return
	if Game.part3:      # the morning after (also Kapitoly → U tety Boženky): the part-2 greetings were said the night before
		_pepa_greeted = true
		_hunter_greeted = true
		_jzd_entered = true
		_bozenka_greeted = true
	var hub := actors.get("hubacek") as StageActor
	if hub and is_instance_valid(hub):
		_hubacek_wave_cd = maxf(0.0, _hubacek_wave_cd - delta)
		if absf(player.global_position.x - hub.global_position.x) < 12.0:
			hub.face(signf(player.global_position.x - hub.global_position.x))
			if _hubacek_wave_cd <= 0.0:
				_hubacek_wave_cd = 3.8
				hub.wave(3.2, true)
	var novotny := actors.get("novotny") as StageActor
	if novotny and is_instance_valid(novotny) and absf(player.global_position.x - novotny.global_position.x) < 12.0:
		novotny.face(signf(player.global_position.x - novotny.global_position.x))
	var pepa := actors.get("pepa") as StageActor
	if is_instance_valid(pepa) and is_instance_valid(pepa_fire):
		var nearby := player.global_position.distance_to(pepa.global_position) <= 22.0
		pepa_fire.enabled = nearby
		if nearby and not _pepa_greeted:
			_pepa_greeted = true
			Game.say("Pepa: Dneska je plný nebe! Držte se!", 3.5)
	var h := actors.get("hunter") as StageActor
	if h and not _hunter_greeted and absf(px - 1665.8) < 30.0:
		_hunter_greeted = true
		Game.say("Hajný: Kájo! Kryju tě odsud.\nCo leze z lesa, dostane z kulovnice.", 4.5)
	var b := actors.get("bozenka") as StageActor
	if not _jzd_entered and px >= 1736.0:
		_jzd_entered = true
		if px < 1800.0:      # only at the farm gate: parts 3-4 (a new Main after the flight, a loaded save) start past it
			Game.say("Kája: JZD Rudý říjen. Tady dojí teta Boženka… Teto?! Jsi tu?", 3.8)
	if b and not _bozenka_greeted and absf(px - 1814.6) < 22.0 and not (director and director.is_fighting()):
		_bozenka_greeted = true
		_aunt_meets_kaja(b)
	if b and _bozenka_greeted:
		_aunt(b, px, delta)
	_ambient_t -= delta
	if _ambient_t <= 0.0:
		_ambient_t = randf_range(5.0, 9.0)
		_ambient(px)

# Kája finds his aunt at her hatch: she waves him over, tells him where the cows went and sends him behind the cowshed, where the finale starts.
func _aunt_meets_kaja(b: StageActor) -> void:
	_aunt_t = 18.0      # no small talk over the greeting
	b.wave(1.6)
	b.glance_at_hero(4.0)
	Game.say("Teta Boženka: Kájo! Chlapče zlatý, ty jsi tu! Teta tu drží frontu sama.", 3.6)
	await get_tree().create_timer(3.8).timeout
	Game.say("Kája: Teto! Kde jsou krávy? Na ÚV říkali zahraniční stáž.", 3.4)
	await get_tree().create_timer(3.6).timeout
	if is_instance_valid(b):
		b.point(1.0, 0.7, 1.8)
	Game.say("Teta Boženka: Stáž, prd! Odvezli je nahoru, světlem! Za kravínem se zase rozsvítilo – běž, já tě odsud kryju!", 4.6)

# While Kája is around her yard she keeps an eye on him: a word now and then, a shout when he gets hurt.
func _aunt(b: StageActor, px: float, delta: float) -> void:
	_aunt_hurt_cd -= delta
	if _last_health >= 0 and player.health < _last_health and _aunt_hurt_cd <= 0.0 and absf(px - 1814.6) < 30.0:
		_aunt_hurt_cd = 6.0
		b.say(AUNT_HURT[randi() % AUNT_HURT.size()], 2.4)
		b.glance_at_hero(2.0)
	_last_health = player.health
	_aunt_t -= delta
	if _aunt_t > 0.0:
		return
	_aunt_t = randf_range(9.0, 14.0)
	if absf(px - 1814.6) < 14.0 and not (director and director.is_fighting()) and not player.locked:
		b.say(AUNT_IDLE[randi() % AUNT_IDLE.size()], 3.2)
		b.glance_at_hero(3.0)

# A small gesture of one nearby actor (no talking over a fight, nothing farther than a screen away).
func _ambient(px: float) -> void:
	if director and director.is_fighting():
		return
	var pool: Array[StageActor] = []
	for role in ["hubacek", "novotny", "kuba"]:
		var a := actors.get(role) as StageActor
		if a and is_instance_valid(a) and not a.busy and absf(Part2.route_x(a.global_position.x) - px) < 22.0:
			pool.append(a)
	if pool.is_empty():
		return
	var a: StageActor = pool[randi() % pool.size()]
	match a.role:
		"novotny":
			a.stamp(3)
		"hubacek":
			a.wave(3.2, true)
		"kuba":
			a.point(1.0, 0.6, 1.4)

func interact(it: Dictionary) -> bool:
	if String(it.get("id", "")) == "hunter_talk":
		Game.say("Hajný: Viděl jsem nad pasekou talíř, kužel světla a krávy, které stoupaly nahoru.", 5.0)
		return true
	if String(it.get("id", "")) != "fanda_drunk":
		return false
	if _fanda and is_instance_valid(_fanda):
		_fanda.call("interact")
	return true
