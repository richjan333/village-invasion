class_name UvScene
extends Node
"""The Central Committee cutaway: a compact in-engine briefing with a projected slide show. Directed like a little film: Kája comes in through the
side door and lays the flintlock on the table himself, the camera cuts between the speakers (medium shots, a two-shot on Kája, the slides over the
officials' heads, a slow push-in while a shot holds, a shake at the blast), he walks up for the carbine, looks it over and leaves by the same door."""

const LINES := [
	["ROZHLAS", "Plán je splněn na sto deset procent. Opakuji: na sto deset procent."],
	["KÁJA", "Soudruzi, venku jsou vetřelci!"],
	["PŘEDSEDA", "Kájo, nemáme čas. Zítra je plenární schůze."],
	["TAJEMNÍK", "Vetřelci jsou vedeni jako zvýšená návštěvnost."],
	["ZAPISOVATELKA", "Do zápisu: kulturní výměna se zahraničím probíhá plánovaně."],
	["PŘEDSEDA", "Soudruhu, krávy zmizely. Všechny. A my nevíme kam."],
	["TAJEMNÍK", "Oficiálně jsou na zahraniční stáži."],
	["TAJEMNÍK", "Podle pětiletého plánu jsou krávy strategická surovina."],
	["ZAPISOVATELKA", "A bez nich nesplníme plán na sto deset procent."],
	["KÁJA", "A to mám jako… já?"],
	["PŘEDSEDA", "Máte flintu a oči. My máme jen razítka."],
	["TAJEMNÍK", "Najdete JZD a zjistíte, co se s kravami stalo."],
	["PŘEDSEDA", "Jděte. Za mléko!"],
]
const SLIDES := [
	["PLÁN VÝROBY MLÉKA", "110 % PLÁNU\n\n      ╲\n       ╲\n        ╲____ 0"],
	["MAPA OKRESU", "JZD RUDÝ ŘÍJEN\n       ● LHOTA"],
	["STAV HOSPODÁŘSTVÍ", "KRÁVY: 0 KS\nHLÁŠENÍ KRAV: 100 %"],
	["STRATEGICKÁ SUROVINA", "Bez krav není mléko.\nBez mléka není máslo.\nBez másla není socialismus."],
]

var player: Player
var cam: Camera3D
var hud: Hud
var _skip := false
var _had_gun := true
var _gun_on_table: Node3D
var _old_position := Vector3.ZERO
var _old_arena := false
var _room: Node3D
var _screen: Label3D
var _cam: Camera3D
var _old_cam: Camera3D
var _room_light: OmniLight3D
var _chandelier: Node3D
var _window_fx: Array[Dictionary] = []
var _window_gain := 1.0
var _window_flash := 0.0
var _swing := 0.0
var _clock := 0.0
var _dust: CPUParticles3D
var _committee: UvCommittee
var _stamp_mark: MeshInstance3D
var _door: Node3D
var _loudspeaker: Node3D
var _second_hand: Node3D
var _beam: StandardMaterial3D
var _projecting := 0.0
var _slide_flash := 0.0
var _rattle: Array[Node3D] = []           # tea glasses and the teapot: they jump at the blast
var _curtains: Array[Node3D] = []
# the camera: a named shot is re-aimed every frame (it follows Kája and a rising chairman), eased or cut, with a slow push-in and a shake
var _shot := "establish"
var _shot_age := 0.0
var _shot_rate := 2.0
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 40.0
var _shake := 0.0
# the hero in the room: walks by tweens (the walk cycle runs on script_speed), turns toward whoever has the word
var _hero_tweens: Array[Tween] = []
var _hero_follow := true
var _hero_yaw := 0.0
var _released := false
const ROOM_ORIGIN := Vector3(0.0, -200.0, 0.0)      # the briefing room hangs far below the village: no facade can cover it
const HERO_Y := 0.15
const OUTSIDE := Vector3(-8.6, HERO_Y, 2.4)        # behind the side door
const SPOT := Vector3(-3.5, HERO_Y, 2.8)           # where Kája stands before the table
const GUN_SPOT := Vector3(-3.05, HERO_Y, 0.9)      # at the table edge, in front of the secretary's papers
const CARBINE_X := -2.2
const LOUDSPEAKER := Vector3(-6.2, 4.4, -4.3)

func play(p: Player, camera: Camera3D, overlay: Hud) -> void:
	player = p
	cam = camera
	hud = overlay
	_skip = false
	hud.set_cinema(true)
	_old_position = player.global_position
	_old_arena = player.arena
	player.locked = true
	player.velocity = Vector3.ZERO
	player.set_arena(false)
	_build_room()
	_old_cam = cam
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_frame("establish", true)
	_cam.current = true
	_had_gun = player.has_gun
	player.facing = 1
	player.global_position = _room.to_global(OUTSIDE)
	_committee.hero = player
	_committee.speak("")
	# Kája comes in through the side door; the camera drifts in from the establishing shot, the officials rise to receive him
	_open_door(true)
	_frame("wide", false, 0.9)
	get_tree().create_timer(0.7).timeout.connect(func(): if not _skip: _committee.rise_all())
	await _walk(SPOT, 2.3)
	get_tree().create_timer(0.2).timeout.connect(func(): _open_door(false))
	# "the weapon on the table, please": he walks up and lays the flintlock down himself, the secretary stamps it registered
	_stamp_mark = _box(_room, Vector3(0.3, 0.012, 0.08), Vector3(-3.0, 1.09, 0.3), Color("a42626"))      # the ZAREGISTROVÁNO stamp
	_stamp_mark.visible = false      # it appears when the secretary stamps it
	if not _skip:
		_say("TAJEMNÍK", "Zbraň prosím na stůl, soudruhu. Zaregistrujeme ji.", 3.0)
		_committee.raise("secretary", 0.9, false, -0.9, -0.4)      # an open palm toward the table
		await _pause(1.3)
	_frame("table")
	await _walk(GUN_SPOT, 1.1)
	await _lay_down_flintlock()
	await _walk(SPOT, 1.4, true)
	if not _skip:
		_frame("secretary")
		_committee.slam("secretary")      # the stamp comes down
		await _pause(0.6)
		if is_instance_valid(_stamp_mark):
			_stamp_mark.visible = true
			_shake = 0.25
		await _pause(0.7)
		_committee.sit_down()
		_frame("wide", false, 1.6)
		await _pause(0.7)
	for i in LINES.size():
		if _skip:
			break
		if i == 4:
			get_tree().create_timer(1.8).timeout.connect(_boom)
		if i == 5:
			_set_projection(true)
			_set_slide(0)
		elif i == 6: _set_slide(1)
		elif i == 7: _set_slide(2)
		elif i == 10: _set_slide(3)
		var line: Array = LINES[i]
		_cue(i, String(line[0]))
		Game.say("%s: %s" % [line[0], line[1]], 3.5)
		await _pause(3.45)
	# "Za mléko!" is answered at once by the writer: "And for the butter" (before the weapon changes hands)
	if not _skip:
		_committee.speak("writer")
		_frame("writer")
		_committee.raise("writer", 1.2, true, -1.5, 0.2)      # a raised pen: "and for the butter"
		Game.say("ZAPISOVATELKA: A za máslo.", 2.2)
		await _pause(2.0)
		_committee.speak("")
	# the hand-over: the flintlock stays registered on the table, the Committee issues its own carbine "Evidence 58" (8 rounds, statistically)
	if not _skip:
		_set_projection(false)
		_committee.chair_looks_down = false
		var carbine := _model("carbine_e58", Vector3(3.0, 1.095, 0.1), -0.25)
		if carbine:
			_frame("writer")
			_committee.push("writer", carbine, CARBINE_X, 3.2)      # the carbine is pushed across the table to the hero
		_take_carbine(carbine)      # runs alongside the dialogue
		var handover := [["KÁJA", "A dědovu flintu?"], ["TAJEMNÍK", "Ta už je v evidenci. Nemůžeme s ní teď hýbat."], ["PŘEDSEDA", "Dostanete služební. Osm ran."],
				["ZAPISOVATELKA", "Dvě jsou vyhrazené pro kontrolní orgán."], ["KÁJA", "Takže šest?"], ["PŘEDSEDA", "Osm. Statisticky."]]
		for j in handover.size():
			if _skip:
				break
			var line: Array = handover[j]
			var kind := _kind_of(String(line[0]))
			_committee.speak(kind)
			if j == 0:
				_frame("table")      # the carbine slides into the picture while he asks about the flintlock
				_hero_point(1.2, 1.4)
			elif j == 2:
				_frame("chair")
			elif j == 3:
				_frame("table")      # he walks up and takes it
			elif j == 4:
				_frame("kaja")
			elif j == 5:
				_frame("chair")
				_committee.raise("chair", 1.3, false, -1.15)      # one finger up: "statistically"
			elif kind != "kaja":
				_frame(kind)
			if j == 1:
				_committee.raise("secretary", 0.8, true, -0.7, -0.5)
			Game.say("%s: %s" % [line[0], line[1]], 3.0)
			await _pause(2.9)
		if is_instance_valid(carbine):
			carbine.queue_free()
	if not player.has_gun or player.weapon_id != "e58":
		player.set_gun(true)
		player.equip_weapon("e58")
	if not _skip:
		# Kája leaves by the side door, the Committee already back at its papers
		_committee.speak("")
		_committee.chair_looks_down = true
		_frame("wide", false, 2.5)
		_open_door(true)
		_walk(OUTSIDE, 2.8)
		await _pause(2.3)
	if is_instance_valid(hud):
		await hud.card_in("1. část – KONEC", "2. část: Kam zmizely krávy?", "", 0.5, 1.6)
	_release_hero()
	_cam.current = false
	_old_cam.current = true
	player.set_gun(true)
	player.equip_weapon("e58")      # also when the briefing is skipped
	player.set_arena(_old_arena)
	player.locked = false
	var main := get_parent()
	if main and main.has_method("begin_part2"):      # under the black card: build the road, put the hero at its start
		main.begin_part2()
	else:
		player.global_position = Vector3(Square.DOOR.x + 5.0, 0.05, Square.DOOR.z - 8.0)
		cam.snap()
	_room.queue_free()
	if is_instance_valid(hud):
		await hud.card_out(0.6)
		hud.set_cinema(false)
		hud.set_objective(Part2Evidence.objective(0))
		Game.say("Tajemník: Tady máš zápisník, Kájo. Co cestou uvidíš divného, zapiš. Nemusíš najít všechno, hlavně dojdi do JZD.", 5.0)
		hud.show_hint("Jdi doprava ▶ a hledej svítící ?  ·  u něj stiskni E", 9.0)
	queue_free()

func _say(who: String, text: String, seconds: float) -> void:
	var kind := _kind_of(who)
	_committee.speak(kind)
	_frame("kaja" if kind == "kaja" else kind)
	Game.say("%s: %s" % [who, text], seconds)

# the officials' body language for line i (spoken by `who`): the slides pull their eyes over the shoulder, the loudspeaker over their heads;
# the camera cuts to the speaker, the slides or Kája
func _cue(i: int, who: String) -> void:
	var kind := _kind_of(who)
	var on_screen: bool = i in [6, 7, 10]
	_committee.speak(kind, "screen" if on_screen else "hero")
	if on_screen:
		_frame("screen")
	elif kind == "radio":
		_frame("radio")
	else:
		_frame(kind)
	if i >= 5:
		_committee.chair_looks_down = false      # "Soudruhu, krávy zmizely": the chairman looks up for the first time
	if i == 1:
		_hero_gesture(Vector2(1.1, 0.9), 1.3)      # "venku jsou vetřelci!": both hands out, a step of urgency
		if player._loco:
			player._loco.lunge(0.8)
	elif i == 3:
		_committee.raise("secretary", 1.0)      # "zvýšená návštěvnost", explained with a hand
	elif i == 5:
		_committee.raise("chair", 1.4, true, -0.8)
	elif on_screen:
		_committee.raise("secretary", 1.0, false, -1.6, 0.55)      # he clicks the projector over / points up at the slide
	elif i == 8:
		_hero_gesture(Vector2(0.55, 0.35), 1.6)      # "A to mám jako… já?": a helpless shrug
		if player._loco:
			player._loco.recoil(0.6)
	elif i == 9:
		_committee.slam("chair")      # "razítka"
	elif i == 11:
		_committee.stand_up("chair")      # "Jděte. Za mléko!": the chairman rises and points to the door
		_committee.raise("chair", 2.2, true, -0.9, -0.9)

func _kind_of(who: String) -> String:
	match who:
		"PŘEDSEDA": return "chair"
		"TAJEMNÍK": return "secretary"
		"ZAPISOVATELKA": return "writer"
		"ROZHLAS": return "radio"
	return "kaja"

func _input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or GameInput.is_joy_confirm(event):
		_skip = true

func _pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _skip:
		await get_tree().process_frame

# a slide change: the projector clacks, the picture blinks out and comes back
func _set_slide(index: int) -> void:
	var data: Array = SLIDES[index]
	_screen.text = "%s\n\n%s" % [data[0], data[1]]
	_screen.modulate = Color(0.83, 0.94, 0.72) if index < 3 else Color(1.0, 0.86, 0.48)
	if _projecting > 0.05:
		_slide_flash = 1.0
		Sfx.play("reload", -16.0, 1.6)

# ------------------------------------------------------------------ the hero's part

func _walk(to: Vector3, seconds: float, backwards := false) -> void:
	if _skip or _released:
		return
	var from := _room.to_local(player.global_position)
	var d := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if d.length() < 0.01:
		return
	var dir := -d if backwards else d
	_hero_follow = false
	_hero_yaw = atan2(-dir.z, dir.x)
	player.script_speed = (-1.0 if backwards else 1.0) * d.length() / seconds
	var tw := create_tween()
	_hero_tweens.append(tw)
	tw.tween_property(player, "global_position", _room.to_global(Vector3(to.x, HERO_Y, to.z)), seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _pause(seconds)
	if _released:
		return
	player.script_speed = 0.0
	_hero_follow = true

# he holds the flintlock out over the table and lets go: the gun lands on the cloth, the hands are empty
func _lay_down_flintlock() -> void:
	if _skip or _released:
		return
	_hero_follow = false
	_hero_yaw = PI * 0.5      # facing the table
	if _had_gun and player.has_gun:
		var tw := create_tween()
		_hero_tweens.append(tw)
		tw.tween_property(player._gun_pivot, "rotation:z", -0.7, 0.45).set_trans(Tween.TRANS_SINE)
		await _pause(0.5)
		player.set_gun(false)
	if _released:
		return
	_gun_on_table = _model("flintlock", Vector3(-3.0, 1.45, 0.5), 0.2, 0.0, 1.2)
	_box(_room, Vector3(0.42, 0.01, 0.28), Vector3(-3.0, 1.075, 0.1), Color("e7e0c8"))      # the registration card under it
	if _gun_on_table:
		var drop := create_tween().set_parallel(true)
		drop.tween_property(_gun_on_table, "position", Vector3(-3.0, 1.1, 0.1), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		drop.tween_property(_gun_on_table, "rotation:z", 0.0, 0.25).from(-0.25)
		drop.chain().tween_callback(func(): Sfx.play("hit", -14.0, 1.4))
	_hero_gesture(Vector2(0.9, 0.7), 0.6)      # the hands follow it down, then come back
	await _pause(0.9)
	if player._gun_pivot:
		player._gun_pivot.rotation.z = 0.0

# The hand-over, alongside the dialogue: he points at the flintlock, waits, walks up to the carbine as it stops, takes it, looks it over, and steps back.
func _take_carbine(carbine: Node3D) -> void:
	await _pause(8.6)
	if _skip or _released:
		return
	_frame("table")
	await _walk(Vector3(CARBINE_X - 0.1, HERO_Y, 0.85), 1.2)
	if _skip or _released:
		return
	_hero_follow = false
	_hero_yaw = PI * 0.5
	_hero_gesture(Vector2(1.25, 1.1), 0.5)      # reaching over the table
	await _pause(0.5)
	if _skip or _released:
		return
	if is_instance_valid(carbine):
		carbine.visible = false
	player.set_gun(true)
	player.equip_weapon("e58")
	Sfx.play("reload", -10.0, 1.0)
	# he lifts it and looks it over, the bolt clacks, then holds it at port
	var tw := create_tween()
	_hero_tweens.append(tw)
	tw.tween_property(player._gun_pivot, "rotation:z", 0.75, 0.45).from(-0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_callback(func(): if is_instance_valid(player): player._kick_gun())
	tw.tween_property(player._gun_pivot, "rotation:z", 0.35, 0.5).set_trans(Tween.TRANS_SINE)
	await _pause(1.6)
	await _walk(Vector3(-3.2, HERO_Y, 2.5), 1.3, true)
	if _skip or _released:
		return
	var low := create_tween()
	_hero_tweens.append(low)
	low.tween_property(player._gun_pivot, "rotation:z", -0.25, 0.5).set_trans(Tween.TRANS_SINE)

# extra swing of the unarmed hero's near (x) and far (y) arm, eased out and back after `hold` seconds
func _hero_gesture(arms: Vector2, hold: float) -> void:
	if _skip or _released:
		return
	var tw := create_tween()
	_hero_tweens.append(tw)
	tw.tween_property(player, "cutscene_arms", arms, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold)
	tw.tween_property(player, "cutscene_arms", Vector2.ZERO, 0.4).set_trans(Tween.TRANS_SINE)

# points with the near arm (toward the flintlock on the table)
func _hero_point(swing: float, hold: float) -> void:
	_hero_gesture(Vector2(swing, 0.0), hold)

# Back to the player: no tween may move the hero after this, the model faces the way of the game again.
func _release_hero() -> void:
	_released = true
	for tw in _hero_tweens:
		if tw and tw.is_valid():
			tw.kill()
	_hero_tweens.clear()
	player.script_speed = 0.0
	player.cutscene_arms = Vector2.ZERO
	player.facing = 1
	if player._model:
		player._model.rotation.y = 0.0
	if player._gun_pivot:
		player._gun_pivot.rotation.z = 0.0

# where Kája looks: at the speaker, the slides, the loudspeaker or, after the blast, the window
func _hero_focus() -> Vector3:
	if _committee.startle > 0.0:
		return UvCommittee.WINDOW
	if _committee.mode == "screen":
		return Vector3(0.0, 0.0, -4.25)
	if _committee.speaker == "radio":
		return LOUDSPEAKER
	var o = _committee.officials.get(_committee.speaker)
	if o:
		return o.root.position
	return Vector3(0.0, 0.0, -1.75)

func _update_hero(delta: float) -> void:
	if _released or not is_instance_valid(player) or player._model == null:
		return
	if _hero_follow:
		var h := _room.to_local(player.global_position)
		var f := _hero_focus()
		_hero_yaw = atan2(-(f.z - h.z), f.x - h.x)
	player._model.rotation.y = lerp_angle(player._model.rotation.y, _hero_yaw, minf(delta * 7.0, 1.0))

func _open_door(open: bool) -> void:
	if not is_instance_valid(_door):
		return
	if open:
		Sfx.play("door")
	var tw := create_tween()
	tw.tween_property(_door, "rotation:y", 1.45 if open else 0.0, 0.6 if open else 0.8).set_trans(Tween.TRANS_BACK if open else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

# ------------------------------------------------------------------ the camera

# `cut`: jump there at once; otherwise ease toward it at `rate` (higher = faster). Between two officials the camera pans instead of cutting.
func _frame(shot: String, cut := false, rate := 0.0) -> void:
	if shot == _shot and not cut:
		return
	var pan: bool = (_shot in ["chair", "secretary", "writer"]) and (shot in ["chair", "secretary", "writer"])
	_shot = shot
	_shot_age = 0.0
	_shot_rate = rate if rate > 0.0 else (3.2 if pan else 0.0)
	if cut or _shot_rate == 0.0:
		var t := _shot_target(shot)
		_cam_pos = t[0]
		_cam_look = t[1]
		_cam_fov = t[2]
		_apply_camera()

func _shot_target(shot: String) -> Array:
	var h := _room.to_local(player.global_position) if is_instance_valid(player) else SPOT
	match shot:
		"establish":
			return [Vector3(0.0, 4.4, 21.0), Vector3(0.0, 2.2, -0.8), 40.0]
		"wide":
			return [Vector3(0.0, 2.9, 15.0), Vector3(0.0, 2.3, -0.8), 40.0]
		"kaja":      # a two-shot: Kája in the foreground, the officials behind him
			return [Vector3(h.x + 2.7, 2.1, h.z + 5.6), Vector3(h.x + 0.9, 1.3, h.z - 1.2), 34.0]
		"table":     # over the table edge: Kája, the gun, the secretary
			return [Vector3(h.x + 2.4, 2.4, h.z + 3.8), Vector3(h.x + 0.5, 1.15, h.z - 1.4), 36.0]
		"screen":    # the slides over the officials' heads
			return [Vector3(0.7, 2.9, 3.4), Vector3(0.0, 3.5, -4.2), 38.0]
		"radio":     # wide, tilted up at the loudspeaker
			return [Vector3(-2.0, 2.2, 11.0), Vector3(-2.8, 3.3, -3.0), 38.0]
	var o = _committee.officials.get(shot)
	if o:
		var x: float = o.x
		var st: float = o.stand
		var off := 1.2 if x == 0.0 else (0.8 if x < 0.0 else -0.8)      # the chairman from the side, past the projector
		return [Vector3(x * 0.5 + off, 2.45 + 0.35 * st, 5.4), Vector3(x, 1.7 + 0.5 * st, -1.75), 33.0]
	return _shot_target("wide")

func _update_camera(delta: float) -> void:
	_shot_age += delta
	var t := _shot_target(_shot)
	var pos: Vector3 = t[0]
	var look: Vector3 = t[1]
	# a held shot creeps in, and the hand-held camera breathes a little
	pos += (look - pos).normalized() * minf(_shot_age * 0.07, 0.6)
	pos += Vector3(sin(_clock * 0.37) * 0.05, sin(_clock * 0.53) * 0.035, 0.0)
	var k := 1.0 - exp(-(_shot_rate if _shot_rate > 0.0 else 8.0) * delta)      # a cut shot follows its subject tightly
	_cam_pos = _cam_pos.lerp(pos, k)
	_cam_look = _cam_look.lerp(look, k)
	_cam_fov = lerpf(_cam_fov, float(t[2]), k)
	_shake = move_toward(_shake, 0.0, delta * 1.5)
	_apply_camera()

func _apply_camera() -> void:
	if not is_instance_valid(_cam):
		return
	var jitter := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.12
	_cam.global_position = _room.to_global(_cam_pos + jitter)
	_cam.look_at(_room.to_global(_cam_look + jitter * 0.5))
	_cam.fov = _cam_fov

func _mat(color: Color, rough := 0.86) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.position = at
	mesh.material_override = _mat(color)
	parent.add_child(mesh)
	return mesh

func _build_room() -> void:
	_room = Node3D.new()
	_room.name = "UvBriefingRoom"
	_room.position = ROOM_ORIGIN
	add_child(_room)
	_box(_room, Vector3(15, 0.25, 9), Vector3(0, 0.0, 0), Color("675d46"))
	_box(_room, Vector3(15, 5, 0.22), Vector3(0, 2.5, -4.5), Color("a99b75"))
	_build_windows()
	_box(_room, Vector3(80, 40, 0.2), Vector3(0, 2.5, -9.0), Color("0c0a09"))      # the room is a cutaway: dark void behind it, not the village sky
	_box(_room, Vector3(80, 0.2, 40), Vector3(0, -3.0, 10.0), Color("0c0a09"))
	_box(_room, Vector3(15, 0.22, 9), Vector3(0, 5, 0), Color("554c3d"))
	_committee = UvCommittee.new(self, _room)
	_furnish()
	# projected slide screen, framed like a ministry presentation board
	_box(_room, Vector3(5.1, 2.3, 0.18), Vector3(0, 3.8, -4.25), Color("302d25"))
	_screen = Label3D.new()
	_screen.position = Vector3(0, 3.8, -4.13)
	_screen.width = 430
	_screen.pixel_size = 0.01
	_screen.font_size = 32
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen.modulate = Color("dce9c7")
	_screen.outline_size = 8
	_screen.outline_modulate = Color(0.04, 0.05, 0.03, 1)
	_room.add_child(_screen)
	_set_slide(0)
	if _model("uv_projector", Vector3(0, FLOOR_Y, 1.6)) == null:
		_box(_room, Vector3(0.3, 0.45, 0.35), Vector3(0, 1.6, 1.6), Color("35332e"))
	_beam = _projector_beam()
	_build_loudspeaker()
	_room_light = OmniLight3D.new()
	_room_light.position = Vector3(0, 3.4, 1.4)
	_room_light.light_color = Color("ffe8ae")
	_room_light.light_energy = 0.7
	_room_light.omni_range = 9.0
	_room.add_child(_room_light)
	_build_dust()
	_decorate_wall()
	_details()
	preload("res://scripts/visual/uv_finish.gd").apply(_room)

# ---- windows: one in each side wall, light falls in slanted and lands on the floor and the table

func _build_windows() -> void:
	for side in [-1.0, 1.0]:
		var wx: float = side * 7.5
		var wall := Color("837b62")
		_box(_room, Vector3(0.22, 5.0, 2.7), Vector3(wx, 2.5, -3.15), wall)      # opening: z -1.8..0.6, y 1.45..3.85
		if side < 0.0:
			_build_door(wx, wall)
		else:
			_box(_room, Vector3(0.22, 5.0, 3.9), Vector3(wx, 2.5, 2.55), wall)
		_box(_room, Vector3(0.22, 1.45, 2.4), Vector3(wx, 0.725, -0.6), wall)
		_box(_room, Vector3(0.22, 1.15, 2.4), Vector3(wx, 4.425, -0.6), wall)
		var win := Node3D.new()
		win.position = Vector3(wx, 0.0, -0.6)
		win.rotation.y = -side * PI * 0.5          # local +Z points into the room
		_room.add_child(win)
		var frame := Color("c0b69d")
		for x in [-1.2, 1.2]:
			_box(win, Vector3(0.12, 2.52, 0.18), Vector3(x, 2.65, 0.0), frame)
		for y in [1.45, 3.85]:
			_box(win, Vector3(2.52, 0.12, 0.18), Vector3(0, y, 0.0), frame)
		_box(win, Vector3(0.08, 2.4, 0.1), Vector3(0, 2.65, 0.02), frame)
		_box(win, Vector3(2.4, 0.08, 0.1), Vector3(0, 2.65, 0.02), frame)
		_box(win, Vector3(2.7, 0.1, 0.45), Vector3(0, 1.43, 0.22), frame)        # sill
		for x in [-1.45, 1.45]:                                                   # curtains
			_curtains.append(_box(win, Vector3(0.4, 2.7, 0.1), Vector3(x, 2.65, 0.28), Color("6b2b2b") if side < 0 else Color("56603a")))
		var col := Color("f0ae78") if side < 0 else Color("7f9cc4")
		var pane := _box(win, Vector3(2.28, 2.28, 0.03), Vector3(0, 2.65, -0.06), col)
		var pane_mat := pane.material_override as StandardMaterial3D
		pane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spot := SpotLight3D.new()
		spot.position = Vector3(0, 3.0, 0.2)
		spot.basis = Basis.looking_at(Vector3(0, -0.55, 1).normalized(), Vector3.UP)
		spot.spot_range = 8.0
		spot.spot_angle = 32.0
		spot.light_color = col
		win.add_child(spot)
		var beam := _shaft(win)
		_window_fx.append({"light": spot, "beam": beam, "pane": pane_mat, "color": col, "energy": 2.4 if side < 0 else 0.9})

func _shaft(parent: Node3D) -> StandardMaterial3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1.1, 3.75, 0.1), Vector3(1.1, 3.75, 0.1), Vector3(1.6, 0.15, 5.4), Vector3(-1.6, 0.15, 5.4),
		Vector3(-1.1, 1.55, 0.1), Vector3(1.1, 1.55, 0.1)])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0),
		Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.14)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 2, 4, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mat

func _glow(c: Color) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	return m

func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 36
	_dust.lifetime = 7.0
	_dust.preprocess = 7.0
	_dust.position = Vector3(0, 2.4, 1.5)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(6.0, 1.6, 2.5)
	_dust.gravity = Vector3(0.0, -0.03, 0.0)
	_dust.initial_velocity_min = 0.02
	_dust.initial_velocity_max = 0.08
	_dust.direction = Vector3(1, 0.2, 0)
	_dust.spread = 180.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.0
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.92, 0.75, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	_dust.mesh = q
	_room.add_child(_dust)

# the projector is on: the daylight is pulled down so the screen reads
func _set_projection(on: bool) -> void:
	create_tween().tween_property(self, "_window_gain", 0.3 if on else 1.0, 0.7)
	create_tween().tween_property(self, "_projecting", 1.0 if on else 0.0, 0.5)
	Sfx.play("reload", -14.0, 0.8)

# an explosion in the square: a blue flash through both windows, a bang and the chandelier swings
func _boom() -> void:
	if _skip or not is_instance_valid(_room):
		return
	_window_flash = 1.0
	_swing = 1.0
	Sfx.play("explode", -8.0, 0.8)
	_committee.flinch_all()
	_shake = 1.0
	if is_instance_valid(player) and player._loco:
		player._loco.flinch(1.0)

func _process(delta: float) -> void:
	if _room == null or not is_instance_valid(_room) or _room.is_queued_for_deletion():
		return
	_clock += delta
	if _committee:
		_committee.process(delta)
	_window_flash = move_toward(_window_flash, 0.0, delta * 3.0)
	_swing = move_toward(_swing, 0.0, delta * 0.35)
	var blue := Color("9ecaff")
	for fx in _window_fx:
		var base: Color = fx["color"]
		var c := base.lerp(blue, _window_flash)
		var l := fx["light"] as SpotLight3D
		l.light_color = c
		l.light_energy = float(fx["energy"]) * _window_gain + 3.0 * _window_flash
		(fx["beam"] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, _window_gain * 0.8 + _window_flash * 0.4)
		(fx["pane"] as StandardMaterial3D).albedo_color = c
	if is_instance_valid(_room_light):
		_room_light.light_energy = lerpf(0.15, 0.7, _window_gain) + 0.6 * _window_flash
	if is_instance_valid(_chandelier):
		_chandelier.rotation.z = sin(_clock * 3.0) * deg_to_rad(4.0) * _swing
		_chandelier.rotation.x = sin(_clock * 2.3 + 1.0) * deg_to_rad(2.5) * _swing
	_animate_room(delta)
	_update_hero(delta)
	_update_camera(delta)

# the small life of the room: the projector beam flickers, the slide blinks on a change, the loudspeaker throbs while it talks, the clock ticks,
# the glasses jump and the curtains sway at the blast
func _animate_room(delta: float) -> void:
	_slide_flash = move_toward(_slide_flash, 0.0, delta * 4.0)
	var flicker := 0.92 + 0.08 * sin(_clock * 47.0) * sin(_clock * 13.0)
	if _beam:
		_beam.albedo_color = Color(1.0, 0.97, 0.85, _projecting * flicker * (1.0 - 0.8 * _slide_flash))
	if is_instance_valid(_screen):
		var a := 1.0 - 0.85 * _slide_flash * (0.5 + 0.5 * sin(_clock * 60.0))
		_screen.modulate.a = a
	if is_instance_valid(_loudspeaker):
		var talking: bool = _committee != null and _committee.speaker == "radio"
		var throb := (0.04 * absf(sin(_clock * 23.0) * sin(_clock * 5.0))) if talking else 0.0
		_loudspeaker.scale = Vector3(1.0 + throb, 1.0 + throb, 1.0 + throb * 2.0)
	if is_instance_valid(_second_hand):
		_second_hand.rotation.z = -floorf(_clock + 17.0) * TAU / 60.0
	var jolt := _window_flash * _window_flash
	for n in _rattle:
		if is_instance_valid(n):
			var base: Vector3 = n.get_meta("rest")
			n.position = base + Vector3(randf_range(-0.01, 0.01), absf(randf_range(0.0, 0.05)), randf_range(-0.01, 0.01)) * jolt
	for i in _curtains.size():
		var c := _curtains[i]
		if is_instance_valid(c):
			c.rotation.y = sin(_clock * 2.4 + i) * 0.25 * _swing

# ---- furniture and people: the project's own models, grounded on the floor by their bounding box

const FLOOR_Y := 0.125
const SEAT_RAISE := 0.3      # how much higher the Tripo officials sit behind the table than their rig puts them (see UvCommittee.TRIPO_RISE)
const UV_NAMES := {"phonetable": "uv_phone", "trash_bin": "uv_trashbin", "crt": "uv_crt", "radio": "uv_radio", "bookshelf": "uv_bookshelf", "coatrack": "uv_coatrack", "plant": "uv_plant", "floorlamp": "uv_floorlamp"}      # Tripo versions come already sized

func _aabb(n: Node3D, inv: Transform3D, out: Array) -> void:
	if n is MeshInstance3D:
		var box := (n as MeshInstance3D).get_aabb()
		var t: Transform3D = inv * (n as MeshInstance3D).global_transform
		for i in 8:
			var p: Vector3 = t * box.get_endpoint(i)
			out[0] = out[0].min(p)
			out[1] = out[1].max(p)
	for c in n.get_children():
		if c is Node3D:
			_aabb(c, inv, out)

# model standing on the floor (or `y` above it); `height` > 0 rescales it to that height
func _model(name: String, at: Vector3, ry := 0.0, height := 0.0, scale_f := 1.0, parent: Node3D = null) -> Node3D:
	var m: Node3D = null
	if (UV_NAMES.has(name) or Art.UV_PROPS.has(name)) and not "--legacy-uv" in OS.get_cmdline_user_args():
		m = Art.model(UV_NAMES.get(name, name), false)
		if m != null and UV_NAMES.has(name):
			height = 0.0
			scale_f = 1.0
	if m == null:
		m = Art.model(name, false)
	if m == null:
		return null
	var holder := Node3D.new()
	holder.add_child(m)
	(parent if parent else _room).add_child(holder)
	var out := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_aabb(m, m.global_transform.affine_inverse(), out)
	var size: Vector3 = out[1] - out[0]
	var k := (height / size.y) if height > 0.0 else scale_f
	m.scale = Vector3.ONE * k
	m.position = Vector3(-(out[0].x + out[1].x) * 0.5 * k, -out[0].y * k, -(out[0].z + out[1].z) * 0.5 * k)
	holder.position = at
	holder.rotation.y = ry
	return holder

func _furnish() -> void:
	var wood := Color("5b3d27")
	# the long conference table: a proper body with a green cloth top and a dark front panel
	if _model("uv_table", Vector3(0, FLOOR_Y, -0.6)) == null:
		_box(_room, Vector3(7.8, 0.1, 1.7), Vector3(0, 1.02, -0.6), Color("174b3b"))
		_box(_room, Vector3(7.9, 0.07, 1.8), Vector3(0, 0.96, -0.6), wood)
		_box(_room, Vector3(7.5, 0.84, 0.08), Vector3(0, 0.55, 0.2), wood.darkened(0.2))
		for x in [-3.6, 3.6]:
			_box(_room, Vector3(0.12, 0.84, 1.5), Vector3(x, 0.55, -0.6), wood.darkened(0.2))
	# carpet runner, skirting boards, a dado band on the walls
	_box(_room, Vector3(3.0, 0.02, 7.6), Vector3(0, 0.14, 0.3), Color("7a2a28"))
	_box(_room, Vector3(2.6, 0.022, 7.2), Vector3(0, 0.145, 0.3), Color("9a4a3a"))
	_box(_room, Vector3(14.8, 0.3, 0.05), Vector3(0, 0.3, -4.37), Color("4b3a2a"))
	_box(_room, Vector3(14.8, 1.1, 0.04), Vector3(0, 0.7, -4.38), Color("5f6d5a"))     # green dado
	_box(_room, Vector3(0.05, 0.3, 8.8), Vector3(7.36, 0.3, 0), Color("4b3a2a"))
	_box(_room, Vector3(0.05, 0.3, 6.1), Vector3(-7.36, 0.3, -1.35), Color("4b3a2a"))      # the left one stops at the door
	_box(_room, Vector3(0.05, 0.3, 1.3), Vector3(-7.36, 0.3, 3.75), Color("4b3a2a"))
	# officials behind the table, facing the hero
	_official(0.0, "chair")
	_official(-2.6, "secretary")
	_official(2.6, "writer")
	# on the table: a lamp, a CRT, a phone, a teapot with glasses, stamps and papers
	_model("crt", Vector3(-1.4, 1.07, -0.9), 0.3, 0.5)
	_model("phonetable", Vector3(3.3, 1.07, -0.5), 0.0, 0.5)
	_model("radio", Vector3(-3.2, 1.07, -0.5), 0.2, 0.3)
	_box(_room, Vector3(1.6, 0.02, 0.5), Vector3(0.9, 1.08, -0.35), Color("e7e0c8"))
	_box(_room, Vector3(0.18, 0.1, 0.18), Vector3(1.9, 1.12, -0.3), Color("2c2a28"))
	_box(_room, Vector3(0.14, 0.16, 0.14), Vector3(-0.3, 1.14, -0.2), Color("c9c4b0"))
	# room dressing
	_model("bookshelf", Vector3(-6.7, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(-5.5, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(6.0, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("bookshelf", Vector3(4.8, FLOOR_Y, -3.9), 0.0, 2.2)
	_model("coatrack", Vector3(6.75, FLOOR_Y, -2.4), -PI / 2.0, 1.9)
	_model("plant", Vector3(-6.6, FLOOR_Y, 3.6), 0.0, 1.4)
	_model("floorlamp", Vector3(6.6, FLOOR_Y, 3.4), 0.0, 1.9)
	_model("trash_bin", Vector3(4.6, FLOOR_Y, -3.7), 0.0, 0.6)
	_chandelier = Node3D.new()
	_chandelier.position = Vector3(-3.7, 5.0, 0.8)
	_room.add_child(_chandelier)
	_box(_chandelier, Vector3(0.05, 0.8, 0.05), Vector3(0, -0.4, 0), Color("2a2822"))
	if _model("uv_chandelier", Vector3(0, -1.3, 0), 0.0, 0.0, 1.0, _chandelier) == null:
		_model("chandelier", Vector3(0, -1.3, 0), 0.0, 0.0, 2.0, _chandelier)

func _sphere(parent: Node3D, r: float, at: Vector3, color: Color, squash := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0 * squash
	mi.mesh = sp
	mi.material_override = _mat(color)
	mi.position = at
	parent.add_child(mi)
	return mi

# a seated official behind the table: suit torso, arms on the cloth, head with hair and glasses, a chair back behind
# a seated official behind the table: suit torso, arms on the cloth, head with hair and glasses, a chair back behind. The pivots are named for the
# animation (UvCommittee): "Body" (hips), "Head" (on the body), "ArmL" / "ArmR" (shoulders, on the root).
func _official(x: float, kind: String) -> void:
	var tripo := Art.model("uv_official_" + kind, false)
	if tripo == null:
		_official_boxes(x, kind)
		return
	var o := tripo
	o.name = "Official_" + kind
	o.position = Vector3(x, FLOOR_Y + SEAT_RAISE, -1.75)      # playtest: they sat too low, only heads above the table
	o.set_meta("tripo_official", true)
	_room.add_child(o)
	var chair := Node3D.new()
	chair.name = "Chair"            # slides back when the official stands up
	chair.position.y = -SEAT_RAISE      # the chair stays on the floor
	o.add_child(chair)
	var seat := _model("uv_chairseat", Vector3(0, 0.0, -0.34), 0.0, 0.0, 1.0, chair)
	if seat == null:
		_box(chair, Vector3(0.62, 1.2, 0.1), Vector3(0, 1.0, -0.45), Color("3a2c22"))
		_box(chair, Vector3(0.6, 0.08, 0.5), Vector3(0, 0.55, -0.2), Color("3a2c22"))
	var hand := o.get_node("ArmR/HandR") as Node3D
	if kind == "secretary":
		var stamp := Node3D.new()
		stamp.name = "Stamp"      # shown while he stamps
		o.get_node("ArmR").add_child(stamp)
		stamp.position = hand.position
		_box(stamp, Vector3(0.09, 0.16, 0.09), Vector3(0, 0.06, 0), Color("5a3a22"))
		_box(stamp, Vector3(0.16, 0.04, 0.12), Vector3(0, -0.03, 0), Color("7a2a28"))
		_model("uv_typewriter", Vector3(x, 0.95, -1.0))
	if kind == "writer":
		var desk_top := 0.95 - o.position.y
		_box(o, Vector3(0.44, 0.11, 0.34), Vector3(0.0, desk_top + 0.055, 0.62), Color("2a2a2c"))      # the table has no typewriter in front of her
		_box(o, Vector3(0.36, 0.04, 0.22), Vector3(0.0, desk_top + 0.12, 0.76), Color("3a3a3e"))      # keyboard slope
		_box(o, Vector3(0.4, 0.04, 0.26), Vector3(0.0, desk_top + 0.14, 0.56), Color("d8d2bd")).name = "Paper"      # paper in it: the carriage creeps while she types
		var pen := _box(o.get_node("ArmR"), Vector3(0.025, 0.025, 0.22), hand.position + Vector3(0.03, 0.0, 0.05), Color("1f2a3a"))      # the pen, pointing over the paper
		pen.rotation.x = 0.5
	_committee.register(kind, o)

func _official_boxes(x: float, kind: String) -> void:
	var o := Node3D.new()
	o.name = "Official_" + kind
	o.position = Vector3(x, FLOOR_Y, -1.75)
	_room.add_child(o)
	var suit := {"chair": Color("27333d"), "secretary": Color("5a5f5b"), "writer": Color("6b4a4a")}[kind] as Color
	var skin := Color("d6ad88")
	var hair := {"chair": Color("a7a39a"), "secretary": Color("3a2a22"), "writer": Color("6a3a22")}[kind] as Color
	var bulk := 1.25 if kind == "chair" else 1.0
	var body := Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, 0.75, 0)
	o.add_child(body)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.9, 0)      # the neck: 1.65 above the root
	body.add_child(head)
	var bp := Vector3(0, 0.75, 0)
	var hp := Vector3(0, 1.65, 0)
	var chair := Node3D.new()
	chair.name = "Chair"            # slides back when the official stands up
	o.add_child(chair)
	_box(chair, Vector3(0.62, 1.2, 0.1), Vector3(0, 1.0, -0.45), Color("3a2c22"))             # chair back
	_box(chair, Vector3(0.6, 0.08, 0.5), Vector3(0, 0.55, -0.2), Color("3a2c22"))             # seat, seen when he rises
	_box(body, Vector3(0.62 * bulk, 0.78, 0.38), Vector3(0, 1.1, 0) - bp, suit)               # torso
	_box(body, Vector3(0.78 * bulk, 0.18, 0.34), Vector3(0, 1.48, 0) - bp, suit)              # shoulders
	_box(body, Vector3(0.14, 0.22, 0.04), Vector3(0, 1.55, 0.18) - bp, Color("e9e4d4"))       # shirt collar
	if kind == "writer":
		_box(body, Vector3(0.16, 0.3, 0.02), Vector3(0.0, 1.3, 0.2) - bp, Color("e9e4d4"))    # blouse
	else:
		_box(body, Vector3(0.1, 0.55, 0.03), Vector3(0, 1.28, 0.2) - bp, Color("9c3431"))     # tie
	if kind == "chair":
		_box(body, Vector3(0.08, 0.08, 0.03), Vector3(-0.22, 1.35, 0.2) - bp, Color("d9b53a"))      # badge
	for side in [-1.0, 1.0]:
		# the arm pivot sits where the forearm starts, hands on the table; rotation.x < 0 raises the hand
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0.0 else "ArmR"
		arm.position = Vector3(side * 0.42 * bulk, 1.07, 0.03)
		o.add_child(arm)
		_box(arm, Vector3(0.18, 0.2, 0.7), Vector3(0, 0, 0.35), suit)                           # forearm
		_sphere(arm, 0.09, Vector3(0, 0, 0.73), skin)                                          # hand
		if side > 0.0 and kind == "secretary":
			var stamp := Node3D.new()
			stamp.name = "Stamp"      # shown while he stamps
			arm.add_child(stamp)
			_box(stamp, Vector3(0.09, 0.16, 0.09), Vector3(0, -0.02, 0.8), Color("5a3a22"))
			_box(stamp, Vector3(0.16, 0.04, 0.12), Vector3(0, -0.11, 0.8), Color("7a2a28"))
		if side > 0.0 and kind == "writer":
			var pen := _box(arm, Vector3(0.025, 0.025, 0.22), Vector3(0.03, 0.05, 0.78), Color("1f2a3a"))      # the pen, pointing over the paper
			pen.rotation.x = 0.5
	_box(body, Vector3(0.16, 0.12, 0.16), hp - bp, skin)                                       # neck
	_sphere(head, 0.27, Vector3(0, 1.92, 0) - hp, skin, 1.12)                                  # head
	_sphere(head, 0.285, Vector3(0, 2.0, -0.04) - hp, hair, 0.8)                               # hair
	for gx in [-0.1, 0.1]:
		var glass := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.045
		torus.outer_radius = 0.075
		glass.mesh = torus
		glass.rotation.x = PI / 2.0
		glass.position = Vector3(gx, 1.94, 0.25) - hp
		glass.material_override = _mat(Color("2b2a24"))
		if kind != "writer":
			head.add_child(glass)
		_sphere(head, 0.03, Vector3(gx, 1.93, 0.26) - hp, Color("1d1b18")).set_meta("uv_part", "eye")      # eyes (they blink)
	if kind == "secretary":
		_box(o, Vector3(0.3, 0.14, 0.34), Vector3(0, 0.2, 0.55), Color("1a1a1a"))              # typewriter is on the table; this is a footrest
	if kind == "writer":
		_sphere(head, 0.13, Vector3(0, 2.2, -0.12) - hp, hair)                                 # bun
	if kind == "secretary":
		_box(o, Vector3(0.5, 0.2, 0.4), Vector3(0.0, 1.17, 0.7), Color("2a2a2c"))              # typewriter body
		_box(o, Vector3(0.44, 0.04, 0.3), Vector3(0.0, 1.3, 0.62), Color("d8d2bd")).name = "Paper"      # paper in it: the carriage creeps while he types
	_committee.register(kind, o)

func _decorate_wall() -> void:
	# two flags on poles flanking the screen, tricolour pennants with the gold star
	for side in [-1.0, 1.0]:
		var fx: float = side * 3.3
		_box(_room, Vector3(0.07, 3.6, 0.07), Vector3(fx, 1.9, -4.0), Color("a8946a"))
		_sphere(_room, 0.09, Vector3(fx, 3.75, -4.0), Color("d9b53a"))
		var cloth := Node3D.new()
		cloth.position = Vector3(fx - side * 0.5, 3.1, -3.98)
		_room.add_child(cloth)
		_box(cloth, Vector3(0.9, 0.9, 0.04), Vector3.ZERO, Color("a42626"))
		_box(cloth, Vector3(0.9, 0.3, 0.045), Vector3(0, -0.3, 0), Color("22408a"))
		_box(cloth, Vector3(0.18, 0.18, 0.05), Vector3(-0.2, 0.2, 0), Color("e6c43a"))
	# the anonymous leader's portrait in a gilded frame (a silhouette, no real person) and a wall clock
	_box(_room, Vector3(1.5, 1.9, 0.1), Vector3(-5.5, 3.2, -4.3), Color("b08a35"))
	_box(_room, Vector3(1.3, 1.7, 0.06), Vector3(-5.5, 3.2, -4.25), Color("3a352c"))
	_sphere(_room, 0.28, Vector3(-5.5, 3.45, -4.2), Color("8d8a80"))
	_box(_room, Vector3(0.9, 0.7, 0.05), Vector3(-5.5, 2.85, -4.2), Color("8d8a80"))
	_box(_room, Vector3(0.18, 0.18, 0.04), Vector3(-5.5, 3.1, -4.15), Color("a42626"))
	if _model("uv_clock", Vector3(3.9, 3.81, -4.29)) == null:
		var clock := _sphere(_room, 0.38, Vector3(3.9, 4.2, -4.25), Color("e9e4d4"), 0.15)
		clock.rotation.x = PI / 2.0
	_box(_room, Vector3(0.04, 0.28, 0.02), Vector3(3.9, 4.28, -4.1), Color("201e1a"))
	_box(_room, Vector3(0.2, 0.04, 0.02), Vector3(3.98, 4.2, -4.1), Color("201e1a"))
	_second_hand = Node3D.new()      # ticks once a second
	_second_hand.position = Vector3(3.9, 4.2, -4.08)
	_room.add_child(_second_hand)
	_box(_second_hand, Vector3(0.015, 0.32, 0.01), Vector3(0, 0.12, 0), Color("a42626"))
	# a notice board with papers
	_box(_room, Vector3(1.6, 1.0, 0.06), Vector3(5.4, 3.5, -4.3), Color("6b4a2a"))
	for i in 5:
		_box(_room, Vector3(0.28, 0.36, 0.02), Vector3(4.8 + i * 0.3, 3.55 + (i % 2) * 0.12, -4.25), Color("e7e0c8") if i % 2 == 0 else Color("d9cfae"))

func _details() -> void:
	# ceiling beams, radiators under the windows, wall sconces and little things on the table
	for z in [-3.2, -0.4, 2.4]:
		_box(_room, Vector3(14.8, 0.2, 0.3), Vector3(0, 4.88, z), Color("4a3a2c"))
	for side in [-1.0, 1.0]:
		var rad := Node3D.new()
		rad.position = Vector3(side * 7.25, 0.75, -0.6)
		_room.add_child(rad)
		for i in 8:
			_box(rad, Vector3(0.1, 0.55, 0.07), Vector3(0, 0, -0.85 + i * 0.24), Color("d8d4c6"))
		_box(rad, Vector3(0.12, 0.06, 1.95), Vector3(0, 0.3, 0), Color("c4c0b2"))
	for x in [-1.9, 1.9]:
		_box(_room, Vector3(0.22, 0.4, 0.14), Vector3(x, 3.1, -4.3), Color("b9a35a"))
		var g := _box(_room, Vector3(0.18, 0.26, 0.1), Vector3(x, 3.4, -4.28), Color("ffe9a8"))
		g.material_override = _glow(Color("ffe9a8"))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# tea glasses in metal holders, a teapot, a stamp pad and a stack of folders
	for i in 3:
		var glass := Node3D.new()
		glass.position = Vector3(-0.6 + i * 0.25, 1.1, -0.05)
		glass.set_meta("rest", glass.position)
		_room.add_child(glass)
		_rattle.append(glass)
		_box(glass, Vector3(0.1, 0.14, 0.1), Vector3(0, 0.04, 0), Color("d79a4a"))
		_box(glass, Vector3(0.12, 0.05, 0.12), Vector3.ZERO, Color("9d9a92"))
	var pot := _sphere(_room, 0.16, Vector3(-1.2, 1.2, -0.15), Color("c9c4b0"))
	pot.set_meta("rest", pot.position)
	_rattle.append(pot)
	# the chairman's open folder: he turns its loose page while he pretends nothing is happening
	_box(_room, Vector3(0.44, 0.006, 0.3), Vector3(0, 1.073, -1.0), Color("6b4a2a"))
	_box(_room, Vector3(0.4, 0.006, 0.27), Vector3(0, 1.079, -1.0), Color("e7e0c8"))
	var page := Node3D.new()
	page.position = Vector3(0, 1.084, -1.0)
	_room.add_child(page)
	_box(page, Vector3(0.19, 0.004, 0.26), Vector3(0.1, 0.0, 0), Color("f1ebd8"))
	_committee.page = page
	_box(_room, Vector3(0.3, 0.06, 0.22), Vector3(2.35, 1.1, -0.1), Color("7a2a28"))
	_box(_room, Vector3(0.1, 0.12, 0.1), Vector3(2.35, 1.17, -0.1), Color("5a3a22"))
	for i in 4:
		_box(_room, Vector3(0.46, 0.04, 0.34), Vector3(-2.2, 1.09 + i * 0.045, -0.6), Color("b99a5a") if i % 2 == 0 else Color("8a7a5a"))
	# a rug-edge shadow and a worn patch in front of the table
	_box(_room, Vector3(2.2, 0.01, 1.0), Vector3(0, 0.15, 1.1), Color("6a2220"))

# ---- the side door Kája comes in by (left wall, opening z 1.7..3.1), with a strip of corridor floor behind it

func _build_door(wx: float, wall: Color) -> void:
	_box(_room, Vector3(0.22, 5.0, 1.1), Vector3(wx, 2.5, 1.15), wall)
	_box(_room, Vector3(0.22, 5.0, 1.4), Vector3(wx, 2.5, 3.8), wall)
	_box(_room, Vector3(0.22, 2.6, 1.4), Vector3(wx, 3.7, 2.4), wall)      # over the door: y 2.4..5.0
	var frame := Color("5b3d27")
	for z in [1.68, 3.12]:
		_box(_room, Vector3(0.3, 2.3, 0.08), Vector3(wx + 0.02, 1.27, z), frame)
	_box(_room, Vector3(0.3, 0.1, 1.52), Vector3(wx + 0.02, 2.42, 2.4), frame)
	_box(_room, Vector3(3.0, 0.25, 1.6), Vector3(wx - 1.6, 0.0, 2.4), Color("3a3329"))      # the corridor floor
	_door = Node3D.new()
	_door.position = Vector3(wx + 0.08, FLOOR_Y, 1.72)      # hinge; opens into the room
	_room.add_child(_door)
	if _model("uv_door", Vector3.ZERO, 0.0, 0.0, 1.0, _door) == null:
		_box(_door, Vector3(0.06, 2.22, 1.36), Vector3(0, 1.11, 0.68), Color("6a4a30"))
		_box(_door, Vector3(0.07, 0.9, 1.0), Vector3(0, 1.45, 0.68), Color("7a5a3c"))      # panel
		_sphere(_door, 0.04, Vector3(0.06, 1.0, 1.22), Color("c9a64a"))                      # handle

# the projector's light: a faint additive pyramid from the lens to the screen, faded in with the projection
func _projector_beam() -> StandardMaterial3D:
	var lens := Vector3(0, 1.0, 1.1)
	var c := [Vector3(-2.4, 2.75, -4.12), Vector3(2.4, 2.75, -4.12), Vector3(2.4, 4.85, -4.12), Vector3(-2.4, 4.85, -4.12)]
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in 4:
		verts.append_array([lens, c[i], c[(i + 1) % 4]])
		cols.append_array([Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(1.0, 0.97, 0.85, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(mi)
	return mat

# the ROZHLAS: a wall loudspeaker over the bookshelves, it throbs while it talks
func _build_loudspeaker() -> void:
	_loudspeaker = Node3D.new()
	_loudspeaker.position = LOUDSPEAKER
	_room.add_child(_loudspeaker)
	if _model("uv_loudspeaker", Vector3(0, -0.21, 0.2), 0.0, 0.0, 1.0, _loudspeaker) == null:
		_box(_loudspeaker, Vector3(0.62, 0.42, 0.22), Vector3.ZERO, Color("4a3e2c"))
		var grille := _sphere(_loudspeaker, 0.16, Vector3(0, 0, 0.1), Color("1d1b18"), 0.3)
		grille.rotation.x = PI / 2.0
	_box(_room, Vector3(0.03, 0.5, 0.03), LOUDSPEAKER + Vector3(0.0, 0.45, -0.05), Color("2a2822"))
