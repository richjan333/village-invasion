class_name MilanRescue
extends Node
# Optional side quest of part 1: uncle Milan is cornered deep in the second side street (x ~ 165). From the main street Kája hears him call; at the mouth
# [E] "odbočit do uličky" turns the game into the top-down arena mode of the square (free WASD, mouse aim, camera looking down) inside the street.
# Two waves of aliens come at Kája from the far end of the street; when they are down, [E] at Milan sends him home and heals Kája. Walking back to the
# mouth returns to the side view on the main street. Everything is existing: the Tripo Milan, the normal runners and heavies, the street and its houses and
# cars (only invisible floor and wall colliders are added). The decorative street scene and aliens are hidden while Kája is inside. Skipped for free when the
# hero walks on; no score, nothing counts as a neighbour (Game.npcs_*).

const ID_ENTER := "milan_street"
const ID_SAVE := "milan_rescue"
const GX := 164.7             # the mouth of the second side street (Level._is_side_gap)
const CALL_M := 22.0          # Kája this close: Milan calls for help
const GIVE_UP_M := 38.0       # the hero walked this far past the mouth without going in
const MILAN_Z := -36.0
const END_Z := -64.0
const HALF_W := 2.9           # hero limits across the street (the garden walls stand at 3.4)
const WAVES := [["runner", "runner", "runner"], ["heavy", "runner", "runner"]]

enum S { WAIT, CALLED, INSIDE, SAVE, DONE }

var level: Level
var player: Player
var cam: Camera3D
var spawner: Spawner
var hud: Hud
var milan: Npc
var state := S.WAIT
var inside := false
var wave := 0
var _pack: Array = []
var _colliders: Array = []
var _hidden: Array = []
var _spawner_was := false
var _clock := 0.0
var _flail_t := 0.0
var _busy := false

func setup(level_: Level, player_: Player, cam_: Camera3D, spawner_: Spawner, hud_: Hud, x := GX) -> void:
	level = level_
	player = player_
	cam = cam_
	spawner = spawner_
	hud = hud_
	milan = Npc.new()
	milan.setup("milan", false, "stand", -1)
	milan.protected = true            # the aliens go for Kája, never for Milan
	milan.position = Vector3(x + 2.3, 0.0, MILAN_Z)
	milan.name = "MilanRescue"
	level.add_child(milan)
	Game.npcs_total -= 1               # part of the story, not of the citizens' count
	Game.npcs_alive -= 1

func _process(delta: float) -> void:
	if player == null or (state == S.DONE and not inside):
		return
	_clock += delta
	if inside:
		_inside_step()
	if not is_instance_valid(milan) or state == S.DONE:
		return
	var dx := player.global_position.x - GX
	if state == S.WAIT and Game.state == Game.State.PLAY and absf(dx) < CALL_M and not player.dead:
		state = S.CALLED
		Game.say("STRÝC MILAN (z uličky): Kájo!!! Sem do uličky! Zahnali mě k plotu a ti zrůdy jsou všude! Pomoz mi!", 4.6)
		milan.say("Pomoc!!!", 2.6)
		_objective("Vedlejší: zachraň strejdu Milana v boční uličce (volitelné)")
	if state == S.CALLED and not inside and not _has_prompt(ID_ENTER):      # (the story clears all prompts when the intro ends, so it is added here)
		level.add_interactable(ID_ENTER, GX, 0.0, 2.3, "odbočit do uličky")
	if state == S.CALLED or state == S.INSIDE or state == S.SAVE:
		_cower(delta, 0.4 if state == S.SAVE else 1.0)
	if not inside and state != S.WAIT and dx > GIVE_UP_M:
		_give_up()

# Milan waves his arms and flinches now and then.
func _cower(delta: float, k: float) -> void:
	_flail_t -= delta
	milan.gesture_l = -2.2 + sin(_clock * 7.0) * 0.5 * k
	milan.gesture_r = 2.2 - sin(_clock * 7.0 + 1.2) * 0.5 * k
	if _flail_t <= 0.0:
		_flail_t = randf_range(0.9, 1.7)
		milan._kick_v += (12.0 if randf() < 0.5 else -12.0) * k

func _has_prompt(id: String) -> bool:
	for it in level.interactables:
		if it.id == id:
			return true
	return false

func _objective(text: String) -> void:
	if hud:
		hud.set_objective(text)

# ------------------------------------------------------------------ entering and leaving the street

# Called by Main when an [E] prompt is used; returns true when it was ours.
func interact(it: Dictionary) -> bool:
	match it.get("id", ""):
		ID_ENTER:
			if state != S.DONE and not inside and not _busy:
				_enter()
			return true
		ID_SAVE:
			if state == S.SAVE and not _busy:
				_rescue()
			return true
	return false

func _enter() -> void:
	_busy = true
	state = S.INSIDE
	level.remove_interactable(ID_ENTER)
	_objective("Vedlejší: zachraň strejdu Milana (volitelné)")
	_spawner_was = spawner.active
	spawner.active = false
	for n in get_tree().get_nodes_in_group("enemy"):      # whatever followed the hero from the main street
		(n as Node).queue_free()
	_hide_decor(true)
	_build_colliders()
	player.street_mode = true
	player.locked = true
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(GX, 0.05, 0.4)
	player.set_arena(true)
	player.arena_aim = Vector3(0, 0, -1)
	player.arena_min = Vector2(GX - HALF_W, END_Z + 3.0)
	player.arena_max = Vector2(GX + HALF_W, 2.4)
	cam.street_arena = true
	cam.arena_dist = 22.0
	inside = true
	wave = 0
	await get_tree().create_timer(1.1).timeout
	player.locked = false
	Game.say("KÁJA: Dobře, jdu dovnitř! WASD – pohyb, myš – míření. Strejdo, držím se!", 3.4)
	_busy = false
	_next_wave()

func _next_wave() -> void:
	if wave >= WAVES.size():
		return
	_pack.clear()
	var kinds: Array = WAVES[wave]
	wave += 1
	for i in kinds.size():
		var e := Enemy.new()
		e.arena = true
		e.setup(kinds[i])
		e.position = Vector3(GX + (-1.0 if i % 2 == 0 else 1.0) * 0.9, 0.1, END_Z + 1.5 - i * 2.8)
		level.add_child(e)
		_pack.append(e)
	Game.say("Vlna %d/%d – vetřelci jdou od konce uličky!" % [wave, WAVES.size()], 2.4)

func _pack_down() -> bool:
	for e in _pack:
		if is_instance_valid(e) and not e.dead:
			return false
	return true

func _inside_step() -> void:
	if state == S.INSIDE and not _pack.is_empty() and _pack_down():
		if wave < WAVES.size():
			player.heal(20)
			_next_wave()
		else:
			state = S.SAVE
			_pack.clear()
			Game.say("STRÝC MILAN: Jsou pryč?! Kájo, ty jsi hrdina! Pojď sem!", 3.4)
			_objective("Doběhni ke strejdovi Milanovi")
			var it := _prompt(ID_SAVE, MILAN_Z, "zachránit strejdu")
			it.x = milan.position.x
	if player.global_position.z > 1.3 and not _busy and not player.locked:
		_leave()

func _prompt(id: String, z: float, text: String) -> Dictionary:
	level.add_interactable(id, GX, 0.0, 2.6, text)
	var it: Dictionary = level.interactables.back()
	it["z"] = z
	(it.label as Label3D).position.z = z + 0.9
	return it

func _leave() -> void:
	inside = false
	player.street_mode = false
	player.set_arena(false)
	player.arena_min = Vector2(-1e9, -1e9)
	player.arena_max = Vector2(1e9, 1e9)
	player.global_position.z = 0.0
	player.velocity = Vector3.ZERO
	cam.street_arena = false
	cam.arena_dist = 31.0
	_pack.clear()
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Node).queue_free()
	_hide_decor(false)
	_free_colliders()
	spawner.active = _spawner_was
	if state == S.SAVE:
		level.remove_interactable(ID_SAVE)
	if state == S.DONE:
		_objective("Dojdi na konec obce – na ÚV")
		return
	# left before saving him: the fight restarts (waves from the beginning) the next time
	state = S.CALLED
	Game.say("KÁJA: Strejdo, vydrž, hned se vrátím!", 2.6)
	_objective("Vedlejší: zachraň strejdu Milana v boční uličce (volitelné)")

# ------------------------------------------------------------------ the rescue

func _rescue() -> void:
	_busy = true
	state = S.DONE
	level.remove_interactable(ID_SAVE)
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("pickup", -4.0)
	milan.say("Děkuju, Kájo!", 2.2)
	Game.say("STRÝC MILAN: Kájo, ty jsi mi zachránil kůži! Vezmi si aspoň obvaz od tetky. A běž dál, ať se to tu konečně vyřeší!", 4.8)
	milan.gesture_l = -1.0
	milan.gesture_r = 0.2
	await get_tree().create_timer(2.6).timeout
	player.heal(Player.MAX_HEALTH)
	Game.say("Zdraví doplněno. Strejda Milan utíká domů. Vrať se na hlavní ulici.", 3.2)
	player.locked = false
	_objective("Vrať se na hlavní ulici (k ústí uličky)")
	_run_home()
	_busy = false

func _run_home() -> void:
	milan.facing = -1
	milan.gesture_l = 0.0
	milan.gesture_r = 0.0
	var tw := create_tween()
	tw.tween_property(milan, "position", Vector3(GX + 2.3, 0.0, END_Z + 2.0), 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(milan.queue_free)

# The hero walked on without going in: Milan slips home on his own, the quest quietly ends.
func _give_up() -> void:
	state = S.DONE
	level.remove_interactable(ID_ENTER)
	if Game.state == Game.State.PLAY:
		_objective("Dojdi na konec obce – na ÚV")
	if is_instance_valid(milan):
		milan.queue_free()

# ------------------------------------------------------------------ the street itself: invisible floor and walls, decor off

func _build_colliders() -> void:
	if not _colliders.is_empty():
		return
	var zc := (2.6 + END_Z - 1.0) / 2.0
	var len := 2.6 - (END_Z - 1.0)
	_colliders.append(Solid.make(Vector3(GX, -0.4, zc), Vector3(7.4, 0.86, len)))        # the floor (top at y 0.03)
	for sgn in [-1.0, 1.0]:
		_colliders.append(Solid.make(Vector3(GX + sgn * (HALF_W + 0.5), 2.0, (-2.4 + END_Z - 1.0) / 2.0), Vector3(0.8, 4.0, -2.4 - (END_Z - 1.0))))
	_colliders.append(Solid.make(Vector3(GX, 2.0, END_Z - 1.0), Vector3(7.4, 4.0, 0.8)))
	for c in _colliders:
		level.add_child(c)

func _free_colliders() -> void:
	for c in _colliders:
		if is_instance_valid(c):
			c.queue_free()
	_colliders.clear()

# The looped street scene (SideStreetLife) and the dashing aliens of this street are only a backdrop: hidden while Kája really stands in the street.
func _hide_decor(on: bool) -> void:
	if on:
		_hidden.clear()
		for n in level.get_children():
			if n is SideStreetLife and absf((n as SideStreetLife).gx - GX) < 1.0:
				_hidden.append(n)
		for n in level.get_children():      # the saucer hanging over the street and its beam
			if n is Node3D and absf((n as Node3D).position.x - GX) < 4.0 and absf((n as Node3D).position.z + 34.0) < 0.1 and (n as Node3D).position.y > 8.0:
				_hidden.append(n)
		for a in level._street_actors:
			var node: Node3D = a.node
			if is_instance_valid(node) and absf(node.position.x - GX) < Level.SIDE_OUT + 1.0:
				_hidden.append(node)
	for n in _hidden:
		if is_instance_valid(n):
			(n as Node3D).visible = not on
			n.process_mode = Node.PROCESS_MODE_DISABLED if on and n is SideStreetLife else Node.PROCESS_MODE_INHERIT
	if not on:
		_hidden.clear()

# Dev: --milan-test=<dir> (with --skipintro --infammo): plays the whole quest by itself, screenshots into <dir>, prints MILANTEST and quits.
func dev_test(out: String) -> void:
	var fails: Array[String] = []
	var shot := func(shot_name: String): get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
	await get_tree().create_timer(1.0).timeout
	player.locked = false
	player.global_position = Vector3(GX - 6.0, 1.05, 0.0)
	await get_tree().create_timer(1.5).timeout
	if state != S.CALLED:
		fails.append("Milan did not call (state %d)" % state)
	player.global_position.x = GX
	await get_tree().create_timer(0.4).timeout
	shot.call("1_mouth")
	var near := level.nearest_interactable()
	if near.get("id", "") != ID_ENTER:
		fails.append("no enter prompt at the mouth")
	elif not interact(near):
		fails.append("enter refused")
	await get_tree().create_timer(3.5).timeout
	if not inside or not player.arena or not cam.street_arena:
		fails.append("not inside the street")
	shot.call("2_inside")
	player.god = true
	player.global_position = Vector3(GX, 0.05, -14.0)
	await get_tree().create_timer(2.5).timeout
	shot.call("3_wave1")
	for w in WAVES.size():
		var guard := 0
		while state == S.INSIDE and guard < 20:
			guard += 1
			for e in get_tree().get_nodes_in_group("enemy"):
				if is_instance_valid(e) and not e.dead:
					(e as Enemy).take_damage(9999, "test")
			await get_tree().create_timer(1.0).timeout
		if w == 0:
			shot.call("4_wave2")
	if state != S.SAVE:
		fails.append("rescue not offered (state %d, wave %d)" % [state, wave])
	player.global_position = Vector3(milan.position.x - 1.0, 0.05, MILAN_Z + 0.5)
	await get_tree().create_timer(0.5).timeout
	shot.call("5_prompt")
	near = level.nearest_interactable()
	if near.get("id", "") != ID_SAVE:
		fails.append("no rescue prompt at Milan (%s)" % str(near.get("id", "")))
	elif not interact(near):
		fails.append("rescue refused")
	await get_tree().create_timer(4.0).timeout
	shot.call("6_thanks")
	if state != S.DONE:
		fails.append("state not DONE")
	player.god = false
	player.global_position = Vector3(GX, 0.05, 1.8)
	await get_tree().create_timer(1.5).timeout
	if inside or player.arena or cam.street_arena:
		fails.append("did not return to the main street")
	if absf(player.global_position.z) > 0.1:
		fails.append("hero z after return: %f" % player.global_position.z)
	shot.call("7_back")
	await get_tree().create_timer(5.0).timeout
	if is_instance_valid(milan):
		fails.append("Milan did not leave")
	print("MILANTEST ", "OK" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
