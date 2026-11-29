class_name MallMission
extends Node
# Optional side mission of part 1 (docs/PLAN_obchodak_interier.md): Obchodní dům Lhota (x ~ 737) is closed "for stocktaking", but its loudspeakers on the street
# howl. At the front door [E] "vstoupit do obchoďáku" fades Kája into MallInterior (a stage off the map, z -400), the cutaway side view of the street camera
# follows him through the rooms (hall + self-service, electronics + toys, the plant room), in each one the shutters come down and the aliens come one after
# another from the far end (like MilanRescue: never more than MAX_ALIVE at once, a heavy only on a clear field). In the plant room [E] at the radio exchange
# switches the howling siren off: full health, the way out, the quest ends. Dying inside does not end the game: the death hook of Player fades out and
# puts Kája back at the start of the room (checkpoint = the room he is in), its waves begin again.
# Nothing counts as a neighbour (Game.npcs_*). Skipped for free when the hero walks on (the prompt disappears with distance).

const ID_ENTER := "mall_enter"
const ID_EXIT := "mall_exit"
const ID_HEAL := "mall_heal"
const ID_SIREN := "mall_siren"
const DOOR_X := 737.0          # the middle of the shop front (DepartmentStore: x 722..752)
const PROMPT_M := 30.0         # the prompt is there when the hero is this close to the door
const CALL_M := 34.0           # the loudspeaker calls once when the hero comes this close
const GIVE_UP_X := 790.0       # the hero walked past without going in: the prompt stays only while he is near, the quest stays open
const MAX_ALIVE := 3
const SPAWN_GAP := 2.4
const HEAL_AMOUNT := 40
const HEAL_AFTER := 3          # the first-aid station stands in the corridor after this room

enum S { WAIT, CALLED, INSIDE, DONE }
enum R { ENTER, FIGHT, CLEAR }

var level: Level
var player: Player
var cam: Camera3D
var spawner: Spawner
var hud: Hud
var state := S.WAIT
var rstate := R.ENTER
var room := 0
var wave := 0
var interior: MallInterior
var entry_pos := Vector3.ZERO
var no_fight := false          # dev: --mall-view walks the rooms without fights

var _busy := false
var _spawn_cd := 0.0
var _pack: Array = []
var _spawner_was := false
var _heal_used := false
var _entrance_explained := false
var _clock := 0.0
var _saved_yaw := 1.4
var _suns: Array = []         # the directional lights switched off while the hero is inside (the stage has no roof of its own in the camera's view)

func setup(level_: Level, player_: Player, cam_: Camera3D, spawner_: Spawner, hud_: Hud) -> void:
	level = level_
	player = player_
	cam = cam_
	spawner = spawner_
	hud = hud_
	player.death_hook = _on_player_death

func _process(delta: float) -> void:
	if player == null or (state == S.DONE and not interior_active()):
		return
	_clock += delta
	if interior_active():
		_inside_step(delta)
		return
	var dx := player.global_position.x - DOOR_X
	if state == S.WAIT and Game.state == Game.State.PLAY and absf(dx) < CALL_M and not player.dead and player.global_position.y < 3.0 \
			and player.global_position.x > 600.0 and player.global_position.z > -3.0:
		state = S.CALLED
		# C4 (playtest): a person to save, not just a noise - the manager is shut in the back room and the howl draws the aliens to him
		Game.say("REPRODUKTORY OBCHODNÍHO DOMU: …krrr… tady Pospíšil, vedoucí. Jsem zavřený v zázemí u ústředny…", 4.0)
		get_tree().create_timer(4.2).timeout.connect(func(): Game.say("REPRODUKTORY OBCHODNÍHO DOMU: …[pískot]… ten pískot je táhne k nám!!!", 3.4))
		_objective("Vedlejší: vedoucí Pospíšil je zavřený v obchoďáku (volitelné)")
	if state == S.CALLED and not _busy:
		if not _entrance_explained and absf(dx) < 6.0 and Game.state == Game.State.PLAY and not player.dead and player.global_position.y < 3.0 and player.global_position.z > -3.0:
			_entrance_explained = true
			Game.say("Kája: Ten pískot svolává vetřelce k panu Pospíšilovi. Musím se k ústředně dostat dřív než oni.", 4.5)
			_objective("Vedlejší: probij se k ústředně v zázemí obchoďáku a vypni pískot")
		# C1: walking on past the shop (the side job is optional) gives back the main objective; coming back offers the side job again
		if absf(dx) > 55.0 and _side_shown:
			_side_shown = false
			_objective("Dojdi na konec obce – na ÚV")
		elif absf(dx) < PROMPT_M and not _side_shown:
			_side_shown = true
			_objective("Vedlejší: probij se k ústředně v zázemí obchoďáku a vypni pískot" if _entrance_explained else "Vedlejší: vedoucí Pospíšil je zavřený v obchoďáku (volitelné)")
		var want := absf(dx) < PROMPT_M and Game.state == Game.State.PLAY
		var has := _has_prompt(ID_ENTER)
		if want and not has:
			level.add_interactable(ID_ENTER, DOOR_X, 0.0, 2.6, "vstoupit do obchoďáku")
		elif not want and has:
			level.remove_interactable(ID_ENTER)

var _side_shown := true      # the side job's objective is on the HUD (set by the call)

func interior_active() -> bool:
	return interior != null and state == S.INSIDE

func _has_prompt(id: String) -> bool:
	for it in level.interactables:
		if it.id == id:
			return true
	return false

func _objective(text: String) -> void:
	if hud:
		hud.set_objective(text)

func _prompt(id: String, x: float, z: float, text: String, half := 2.2) -> void:
	level.add_interactable(id, x, 0.0, half, text)
	var it: Dictionary = level.interactables.back()
	it["z"] = z
	(it.label as Label3D).position.z = z + 0.9
	(it.label as Label3D).position.y = 2.6

func interact(it: Dictionary) -> bool:
	match it.get("id", ""):
		ID_ENTER:
			if state == S.CALLED and not _busy:
				_enter()
			return true
		ID_EXIT:
			if interior_active() and not _busy and rstate != R.FIGHT:
				_exit(false)
			return true
		ID_HEAL:
			if interior_active() and not _busy and not _heal_used:
				_heal_used = true
				player.heal(HEAL_AMOUNT)
				Sfx.play("pickup", -4.0)
				Game.say("První pomoc: obvaz a čaj s rumem. (+%d zdraví)" % HEAL_AMOUNT, 2.8)
				level.remove_interactable(ID_HEAL)
			return true
		ID_SIREN:
			if interior_active() and not _busy and room == MallInterior.ROOMS.size() - 1 and rstate == R.CLEAR:
				_finish()
			return true
	return false

# ------------------------------------------------------------------ in and out

func _fade(from: float, to: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(a: float): cam.call("_set_fade", a), from, to, secs)
	await tw.finished

func _enter() -> void:
	_busy = true
	level.remove_interactable(ID_ENTER)
	player.locked = true
	player.velocity = Vector3.ZERO
	await _fade(0.0, 1.0, 0.45)
	entry_pos = player.global_position
	entry_pos.x = DOOR_X
	_spawner_was = spawner.active
	spawner.active = false
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Node).queue_free()
	if interior == null:
		interior = MallInterior.build(level)
	interior.visible = true
	_suns_off(true)
	state = S.INSIDE
	room = 0
	_heal_used = false
	_begin_room(true)
	_saved_yaw = float(cam.get("street_yaw"))
	player.set_meta("hud_x", DOOR_X)
	Game.zone_changed.emit("OBCHODNÍ DŮM LHOTA")
	player.street_mode = true
	player.set_arena(true)
	player.arena_aim = Vector3(1, 0, 0)
	player.arena_min = Vector2(MallInterior.OX - 3.0, MallInterior.CZ - MallInterior.HALF_D - 1.0)
	player.arena_max = Vector2(MallInterior.stage_x1() + 3.0, MallInterior.CZ + MallInterior.HALF_D + 1.0)
	player.global_position = Vector3(MallInterior.room_x0(0) + 3.0, 0.05, MallInterior.CZ)
	player.velocity = Vector3.ZERO
	cam.set("street_yaw", 0.0)
	cam.set("street_t", 1.0)
	cam.call("snap")
	_objective("Vedlejší: probij se k ústředně v zázemí obchoďáku a vypni pískot")
	Sfx.play("siren", -16.0, 1.4)
	await _fade(1.0, 0.0, 0.5)
	player.locked = false
	_prompt(ID_EXIT, MallInterior.room_x0(0) + 0.9, MallInterior.CZ, "odejít z obchoďáku", 1.6)
	Game.say("KÁJA: Dovnitř. WASD – pohyb, myš – míření. Pískot jde odněkud ze zázemí.", 3.8)
	_busy = false

func _exit(done: bool) -> void:
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	await _fade(0.0, 1.0, 0.45)
	_clear_enemies()
	level.remove_interactable(ID_EXIT)
	level.remove_interactable(ID_HEAL)
	level.remove_interactable(ID_SIREN)
	state = S.DONE if done else S.CALLED
	player.remove_meta("hud_x")
	Game.zone_changed.emit(Level.ZONES[level.zone_at(DOOR_X)].name)
	cam.set("street_t", 0.0)
	cam.set("street_yaw", _saved_yaw)
	cam.set("view_yaw", 0.0)
	player.street_mode = false
	player.set_arena(false)
	player.arena_min = Vector2(-1e9, -1e9)
	player.arena_max = Vector2(1e9, 1e9)
	player.global_position = entry_pos
	player.global_position.z = 0.0
	player.global_position.y = 0.05
	player.velocity = Vector3.ZERO
	_suns_off(false)
	if interior:
		interior.visible = false
		for i in interior.shutters.size():
			interior.set_shutter(i, true, false)
	spawner.active = _spawner_was
	cam.call("snap")
	if done:
		_objective("Dojdi na konec obce – na ÚV")
	else:
		_objective("Vedlejší: zjisti, co řve v obchodním domě (volitelné)")
	await _fade(1.0, 0.0, 0.5)
	player.locked = false
	_busy = false

func _finish() -> void:
	_busy = true
	level.remove_interactable(ID_SIREN)
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("pickup", -4.0)
	Game.say("Kája vytáhl zástrčku z ústředny. Pískot utichl.", 2.6)
	await get_tree().create_timer(2.8).timeout
	Game.say("Pospíšil: Chlapče, ty jsi mě zachránil! Vem si aspoň tu rohlíkovou přepážku.", 4.0)
	await get_tree().create_timer(4.2).timeout
	player.heal(Player.MAX_HEALTH)
	Game.say("Zdraví doplněno. Obchoďák je tichý. Jdi dál k ÚV.", 3.0)
	await get_tree().create_timer(1.4).timeout
	_busy = false
	_exit(true)

# The sun (and the sky flash) would shine into the roofless stage and cast hard shadows of the lamps: while the hero is inside they are off, the rooms are lit by
# their own lamps and the ambient light.
func _suns_off(on: bool) -> void:
	if on:
		_suns.clear()
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			if (l as DirectionalLight3D).visible:
				_suns.append(l)
				(l as DirectionalLight3D).visible = false
	else:
		for l in _suns:
			if is_instance_valid(l):
				(l as DirectionalLight3D).visible = true
		_suns.clear()

# ------------------------------------------------------------------ rooms and fights

func _room_data() -> Dictionary:
	return MallInterior.ROOMS[room]

func _begin_room(first: bool) -> void:
	rstate = R.ENTER
	wave = 0
	_pack.clear()
	if interior:
		interior.set_active_room(room)
		for i in interior.shutters.size():
			interior.set_shutter(i, true, false)

func _alive_count() -> int:
	var n := 0
	for e in _pack:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n

func _clear_enemies() -> void:
	_pack.clear()
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Node).queue_free()

func _inside_step(delta: float) -> void:
	if _busy:
		return
	var px := player.global_position.x
	var x0 := MallInterior.room_x0(room)
	var x1 := MallInterior.room_x1(room)
	var queue: Array = _room_data().queue
	match rstate:
		R.ENTER:
			# the hero walks in; the fight starts when he is a few metres into the room (the first one after he has seen the shop)
			if not no_fight and px > x0 + (9.0 if room == 0 else 4.0):
				rstate = R.FIGHT
				wave = 0
				_spawn_cd = 1.2
				if room > 0:
					interior.set_shutter(room - 1, false)
				if room < interior.shutters.size():
					interior.set_shutter(room, false)
				Sfx.play("siren", -18.0, 1.5)
				_say_room_intro()
			elif no_fight and px > x1 + 2.0 and room < MallInterior.ROOMS.size() - 1:
				_next_room()
		R.FIGHT:
			_spawn_cd -= delta
			if wave < queue.size() and _spawn_cd <= 0.0:
				var heavy: bool = queue[wave] == "heavy"
				if _alive_count() < (1 if heavy else MAX_ALIVE):
					_spawn_one(String(queue[wave]), x1)
					_spawn_cd = SPAWN_GAP
			elif wave >= queue.size() and _alive_count() == 0:
				_room_clear()
		R.CLEAR:
			if room < MallInterior.ROOMS.size() - 1 and px > x1 + MallInterior.GAP + 2.0:
				_next_room()

func _say_room_intro() -> void:
	match String(_room_data().id):
		"hall":
			Game.say("Rolety sjely dolů! Z uliček mezi regály se ozývá cupitání.", 3.2)
		"textil":
			Game.say("Mezi věšáky se něco pohnulo. Figuríny se dívají na Káju.", 3.2)
		"elektro":
			Game.say("Televize se samy zapnuly. Mezi regály se pohybuje něco velkého.", 3.2)
		"sport":
			Game.say("Míče se kutálejí samy. Ze stropu ťukají drony.", 3.2)
		"sklad":
			Game.say("Nákladní výtah zaskřípal a z šachty se hrnou vetřelci!", 3.2)
		"machine":
			Game.say("Strojovna hučí a syčí. A něco tu na tebe čeká.", 3.2)

func _spawn_one(kind: String, x1: float) -> void:
	var e := Enemy.new()
	e.arena = true
	e.setup(kind)
	var z := MallInterior.CZ + (-1.0 if wave % 2 == 0 else 1.0) * 1.8
	e.position = Vector3(_spawn_x(x1, z), 0.1 if kind != "drone" else 1.6, z)      # C1: just past the frame's edge, not 30 m off at the room's far end
	level.add_child(e)
	_pack.append(e)
	wave += 1

# The first x right of the hero that the camera does not see (+1.5 m), never past the room's end.
func _spawn_x(x1: float, z: float) -> float:
	var cam3 := get_viewport().get_camera_3d()
	var w := get_viewport().get_visible_rect().size.x
	var x := player.global_position.x + 6.0
	while cam3 != null and x < x1 - 1.8:
		var p := Vector3(x, 1.0, z)
		if not cam3.is_position_behind(p) and cam3.unproject_position(p).x > w:
			return minf(x + 1.5, x1 - 1.8)
		x += 1.0
	return x1 - 1.8

func _room_clear() -> void:
	rstate = R.CLEAR
	_pack.clear()
	if room > 0:
		interior.set_shutter(room - 1, true)
	var last := room == MallInterior.ROOMS.size() - 1
	if not last:
		interior.set_shutter(room, true)
		Game.say("Je klid. Roleta se zvedá, jdi dál.", 2.4)
		if room == HEAL_AFTER and not _heal_used:
			var cx := MallInterior.room_x1(room) + MallInterior.GAP * 0.5
			_prompt(ID_HEAL, cx, MallInterior.CZ - 2.0, "obvázat se (první pomoc)", 2.4)
	else:
		Game.say("Strojovna je čistá. Ústředna je v tom skleněném boxu vpravo.", 3.4)
		_objective("Vypni sirénu na rozhlasové ústředně")
		var px := MallInterior.room_x1(room) - 3.0
		_prompt(ID_SIREN, px, MallInterior.CZ - 3.4, "vypnout sirénu", 3.0)

func _next_room() -> void:
	room += 1
	_begin_room(false)
	if room == HEAL_AFTER + 1:
		level.remove_interactable(ID_HEAL)

# ------------------------------------------------------------------ death

func _on_player_death() -> bool:
	if not interior_active() or _busy:
		return false
	_revive.call_deferred()
	return true

func _revive() -> void:
	_busy = true
	player.locked = true
	Sfx.play("lose", -6.0)
	Game.say("Kája se probral na zemi v obchoďáku. Zkus to znovu.", 2.6)
	await _fade(0.0, 1.0, 0.6)
	_clear_enemies()
	level.remove_interactable(ID_SIREN)
	level.remove_interactable(ID_HEAL)
	player.heal(Player.MAX_HEALTH)
	# the checkpoint is the room the hero is in; a room he had already cleared counts as passed (he starts the next one, or stays in the cleared plant room)
	var last := MallInterior.ROOMS.size() - 1
	var was_clear := rstate == R.CLEAR
	if was_clear and room < last:
		room += 1
	var x0 := MallInterior.room_x0(room)
	player.respawn(Vector3(x0 + (3.0 if room == 0 else 2.5), 0.05, MallInterior.CZ))
	player.set_arena(true)
	player.street_mode = true
	player.locked = true
	_begin_room(false)
	if was_clear and room == last:
		rstate = R.CLEAR
		_prompt(ID_SIREN, MallInterior.room_x1(room) - 3.0, MallInterior.CZ - 3.4, "vypnout sirénu", 3.0)
	cam.call("snap")
	await _fade(1.0, 0.0, 0.5)
	player.locked = false
	_busy = false

# ------------------------------------------------------------------ dev

# Dev: what is on screen in the x/z box: mesh instances, triangles, MultiMesh instances (for the density comparison of docs/PLAN_obchodak_interier.md, point 5).
func _probe(x0: float, x1: float, z0: float, z1: float) -> Dictionary:
	var objs := 0
	var tris := 0
	var cache := {}
	for mi: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var c := mi.global_position
		var bb := mi.global_transform * mi.get_aabb()
		c = bb.get_center()
		if c.x < x0 or c.x > x1 or c.z < z0 or c.z > z1 or c.y < -1.0 or c.y > 12.0:
			continue
		objs += 1
		var m := mi.mesh
		if not cache.has(m):
			var t := 0
			for sidx in m.get_surface_count():
				var arr := m.surface_get_arrays(sidx)
				if arr.is_empty():
					continue
				var idx = arr[Mesh.ARRAY_INDEX]
				t += (idx.size() if idx != null and idx.size() > 0 else arr[Mesh.ARRAY_VERTEX].size()) / 3
			cache[m] = t
		tris += int(cache[m])
	return {"objs": objs, "tris": tris}

# Dev: --mall-view=<dir> (with --skipintro --god --nospawn): walks the three positions of every room without fights, screenshots into <dir>, quits.
func dev_view(out: String) -> void:
	no_fight = true
	await get_tree().create_timer(1.0).timeout
	player.locked = false
	player.god = true
	player.global_position = Vector3(DOOR_X, 1.05, 0.0)
	state = S.CALLED
	var dens: Array[String] = []
	for bx in [120.0, 300.0, 450.0, 600.0, 700.0, 780.0]:      # the street of part 1 for comparison: a 36 m window round the hero (the length of a room)
		player.global_position = Vector3(bx, 1.05, 0.0)
		await get_tree().create_timer(1.6).timeout
		var sfps := Engine.get_frames_per_second()
		var pr := _probe(bx - 18.0, bx + 18.0, -40.0, 14.0)
		dens.append("STREET x=%d fps=%d objs=%d tris=%d per100m: objs=%d tris=%d draws=%d" % [bx, sfps, pr.objs, pr.tris, pr.objs * 100 / 36, pr.tris * 100 / 36, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	player.global_position = Vector3(DOOR_X, 1.05, 0.0)
	await get_tree().create_timer(0.5).timeout
	interact({"id": ID_ENTER})
	await get_tree().create_timer(3.0).timeout
	var shot := func(shot_name: String): get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
	for i in MallInterior.ROOMS.size():
		var x0 := MallInterior.room_x0(i)
		var x1 := MallInterior.room_x1(i)
		for k in 3:
			var x := lerpf(x0 + 5.0, x1 - 5.0, k / 2.0)
			player.global_position = Vector3(x, 0.05, MallInterior.CZ)
			room = i
			interior.set_active_room(i)
			await get_tree().create_timer(1.3).timeout
			var rfps := 0
			if k == 1:
				await get_tree().create_timer(2.0).timeout
				rfps = int(Engine.get_frames_per_second())
			shot.call("room%d_%s_%d" % [i + 1, MallInterior.ROOMS[i].id, k + 1])
			if k == 1:
				var pr := _probe(x0, x1, MallInterior.CZ - 8.0, MallInterior.CZ + 8.0)
				var ln := x1 - x0
				dens.append("ROOM %s len=%d items=%d (per 100 m: %d) objs=%d tris=%d per100m: objs=%d tris=%d draws=%d fps=%d" % [MallInterior.ROOMS[i].id, ln, interior.item_counts[i], interior.item_counts[i] * 100 / ln, pr.objs, pr.tris, pr.objs * 100 / ln, pr.tris * 100 / ln, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rfps])
		if i < MallInterior.ROOMS.size() - 1:      # the corridor to the next room
			player.global_position = Vector3(x1 + MallInterior.GAP * 0.5, 0.05, MallInterior.CZ)
			await get_tree().create_timer(1.3).timeout
			shot.call("room%d_corridor" % (i + 1))
	var f := FileAccess.open("%s/density.txt" % out, FileAccess.WRITE)
	for ln in dens:
		print(ln)
		f.store_line(ln)
	f.close()
	print("MALLVIEW done")
	get_tree().quit(0)

# Dev: --mall-test=<dir> (with --skipintro --infammo): plays the mission by itself (kills everything that spawns), tests the death hook, screenshots, prints MALLTEST.
func dev_test(out: String) -> void:
	var fails: Array[String] = []
	var shot := func(shot_name: String): get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
	await get_tree().create_timer(1.0).timeout
	player.locked = false
	player.global_position = Vector3(DOOR_X - 8.0, 1.05, 0.0)
	await get_tree().create_timer(1.5).timeout
	if state != S.CALLED:
		fails.append("the loudspeaker did not call (state %d)" % state)
	player.global_position.x = DOOR_X
	await get_tree().create_timer(0.4).timeout
	var near := level.nearest_interactable()
	if near.get("id", "") != ID_ENTER:
		fails.append("no enter prompt at the door")
	elif not interact(near):
		fails.append("enter refused")
	await get_tree().create_timer(2.5).timeout
	if not interior_active() or not player.arena:
		fails.append("not inside")
	shot.call("1_inside")
	player.god = true
	var x1_last := 0.0
	for i in MallInterior.ROOMS.size():
		player.global_position = Vector3(MallInterior.room_x0(i) + 11.0, 0.05, MallInterior.CZ)
		await get_tree().create_timer(2.5).timeout
		if rstate != R.FIGHT:
			fails.append("room %d: no fight started (rstate %d)" % [i, rstate])
		shot.call("2_room%d_fight" % (i + 1))
		if i == 1:      # death hook: kill the hero in the middle of the second fight
			player.god = false
			player.health = 1
			player.take_damage(50, "test") if player.has_method("take_damage") else null
			await get_tree().create_timer(3.0).timeout
			if player.dead or Game.state != Game.State.PLAY:
				fails.append("death hook failed (dead %s state %d)" % [str(player.dead), Game.state])
			if absf(player.global_position.x - (MallInterior.room_x0(1) + 2.5)) > 3.0:
				fails.append("revived at x %.1f" % player.global_position.x)
			shot.call("3_revived")
			player.god = true
			player.global_position = Vector3(MallInterior.room_x0(i) + 11.0, 0.05, MallInterior.CZ)
			await get_tree().create_timer(1.5).timeout      # (the revived room starts over: the fight begins again)
		var guard := 0
		while rstate == R.FIGHT and guard < 80:
			guard += 1
			for e in get_tree().get_nodes_in_group("enemy"):
				if is_instance_valid(e) and not e.dead:
					(e as Enemy).take_damage(9999, "test")
			await get_tree().create_timer(1.0).timeout
		if rstate != R.CLEAR:
			fails.append("room %d: not cleared (rstate %d, wave %d)" % [i, rstate, wave])
		x1_last = MallInterior.room_x1(i)
	var near2 := level.nearest_interactable()
	player.global_position = Vector3(MallInterior.room_x1(MallInterior.ROOMS.size() - 1) - 3.0, 0.05, MallInterior.CZ - 2.5)
	await get_tree().create_timer(0.8).timeout
	near2 = level.nearest_interactable()
	shot.call("4_siren_prompt")
	if near2.get("id", "") != ID_SIREN:
		fails.append("no siren prompt (%s)" % str(near2.get("id", "")))
	elif not interact(near2):
		fails.append("siren refused")
	await get_tree().create_timer(9.0).timeout
	if interior_active() or state != S.DONE:
		fails.append("did not leave (state %d)" % state)
	if absf(player.global_position.x - DOOR_X) > 1.0 or absf(player.global_position.z) > 0.2:
		fails.append("back at %s" % str(player.global_position))
	if player.street_mode or player.arena or float(cam.get("street_t")) != 0.0:
		fails.append("camera/arena not restored")
	shot.call("5_back")
	print("MALLTEST ", "OK" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
