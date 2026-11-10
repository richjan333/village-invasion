class_name MilanRescue
extends Node
# Optional side quest of part 1: uncle Milan is cornered deep in the second side street (x ~ 165). From the main street Kája hears him call; at the mouth
# [E] "odbočit do uličky" turns the view on the spot, like the junction on the meadow in part 2: the camera swings ~80 degrees round Kája and rises to look
# down at about 27 degrees, and Kája walks into the REAL side street (the arena controls of the square: free WASD that follow the camera, mouse aim on the
# ground). The camera never leaves the map. The houses between the camera and the street (the right-hand side) are hidden while Kája is inside, like a cutaway.
# Two waves of aliens come from the far end; after them [E] at Milan sends him home and heals Kája. Walking back to the mouth turns the view back.
# Everything is existing (Tripo Milan, normal runners and heavies, the level's street, houses, cars); only an invisible floor and walls are added.
# Skipped for free when the hero walks on; no score, nothing counts as a neighbour (Game.npcs_*).

const ID_ENTER := "milan_street"
const ID_SAVE := "milan_rescue"
const GX := 164.7             # the mouth of the second side street (Level._is_side_gap)
const CALL_M := 22.0          # Kája this close: Milan calls for help
const GIVE_UP_M := 38.0       # the hero walked this far past the mouth without going in
const MILAN_Z := -36.0
const END_Z := -64.0
const HALF_W := 2.9           # hero limits across the street (the garden walls stand at 3.4)
const TURN_S := 1.6
const HIDE_X := Vector2(3.3, 17.0)      # hidden houses: this far right of the street axis ...
const HIDE_Z := Vector2(-70.0, 1.5)    # ... and between these depths (includes the main street's right-hand front house at the mouth)
# The aliens come one after another from the far end of the alley (never more than SPAWN_MAX_ALIVE at once): six small ones, then two big ones; only
# when all eight are down Milan can be saved.
const QUEUE := ["runner", "runner", "runner", "runner", "runner", "runner", "heavy", "heavy"]
const SPAWN_MAX_ALIVE := 3
const SPAWN_GAP := 2.6        # seconds between two arrivals

enum S { WAIT, CALLED, INSIDE, SAVE, DONE }

var level: Level
var player: Player
var cam: Camera3D
var spawner: Spawner
var hud: Hud
var milan: Npc
var state := S.WAIT
var inside := false
var wave := 0      # how many of QUEUE have come
var _spawn_cd := 0.0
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
	if not "--nobackstreet" in OS.get_cmdline_user_args():      # the compulsory back street before the square
		var bs := BackStreet.new()
		bs.name = "BackStreet"
		add_child(bs)
		bs.setup(level, player, cam, spawner, hud)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--backstreet-test="):
				bs.dev_test.call_deferred(a.substr(18))

func _process(delta: float) -> void:
	if player == null or (state == S.DONE and not inside):
		return
	_clock += delta
	if inside:
		_inside_step()
		_backdrop_fight(delta)
	if not is_instance_valid(milan) or state == S.DONE:
		return
	var dx := player.global_position.x - GX
	if state == S.WAIT and Game.state == Game.State.PLAY and absf(dx) < CALL_M and not player.dead:
		state = S.CALLED
		Game.say("STRÝC MILAN (z uličky): Kájo!!! Sem do uličky! Zahnali mě k plotu a ti zrůdy jsou všude! Pomoz mi!", 4.6)
		milan.say("Pomoc!!!", 2.6)
		_objective("Vedlejší: zachraň strejdu Milana v boční uličce (volitelné)")
	if state == S.CALLED and not inside and not _busy and not _has_prompt(ID_ENTER):      # (the story clears all prompts when the intro ends, so it is added here)
		level.add_interactable(ID_ENTER, GX, 0.0, 2.3, "odbočit do uličky")
	if state == S.CALLED or state == S.INSIDE or state == S.SAVE:
		_cower(delta, 0.4 if state == S.SAVE else 1.0)
	if not inside and not _busy and state != S.WAIT and dx > GIVE_UP_M:
		_give_up()

# The fight goes on in the background while Kája is in the alley: harmless bolts whizz along the garden fences on both sides (never across the street), and
# something explodes now and then far down the alley. (damage 0, outside the walls: nothing here can hit the hero)
var _bg_cd := 0.0
var _bg_boom := 3.0

func _backdrop_fight(delta: float) -> void:
	_bg_cd -= delta
	_bg_boom -= delta
	if _bg_cd <= 0.0:
		_bg_cd = randf_range(0.35, 0.9)
		var side := -1.0      # only along the far side's gardens: on the camera's side the glow of the bolts washed over the foreground
		var toward_far := randf() < 0.5
		var pj := Projectile.new()
		pj.velocity = Vector3(0.0, randf_range(-0.1, 0.2), -13.0 if toward_far else 13.0)
		pj.damage = 0
		pj.life = 2.2
		if randf() < 0.45:
			pj.color = Color(0.3, 0.95, 1.0)
		level.add_child(pj)
		pj.global_position = Vector3(GX + side * randf_range(4.2, 6.0), randf_range(0.9, 2.2), randf_range(-20.0, -50.0))
	if _bg_boom <= 0.0:
		_bg_boom = randf_range(4.0, 8.0)
		Fx.explosion(Vector3(GX + randf_range(-5.5, 5.5), 0.5, randf_range(-52.0, -66.0)))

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

# ------------------------------------------------------------------ the turn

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

func _set_t(t: float) -> void:
	cam.set("street_t", t)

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
	player.global_position = Vector3(GX, player.global_position.y, 0.4)
	player.set_arena(true)
	player.arena_aim = Vector3(0, 0, -1)
	player.arena_min = Vector2(GX - HALF_W, END_Z + 3.0)
	player.arena_max = Vector2(GX + HALF_W, 2.4)
	inside = true
	wave = 0
	_pack.clear()
	_spawn_cd = 1.5
	Sfx.play("siren", -18.0, 1.5)
	var tw := create_tween()
	tw.tween_method(_set_t, 0.0, 1.0, TURN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	player.locked = false
	Game.say("KÁJA: Dobře, jdu dovnitř! WASD – pohyb podle kamery, myš – míření. Strejdo, držím se!", 3.8)
	_busy = false

func _leave() -> void:
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	_pack.clear()
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Node).queue_free()
	var tw := create_tween()
	tw.tween_method(_set_t, 1.0, 0.0, TURN_S * 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	cam.view_yaw = 0.0
	inside = false
	player.street_mode = false
	player.set_arena(false)
	player.arena_min = Vector2(-1e9, -1e9)
	player.arena_max = Vector2(1e9, 1e9)
	player.global_position.z = 0.0
	player.velocity = Vector3.ZERO
	_hide_decor(false)
	_free_colliders()
	spawner.active = _spawner_was
	if state == S.SAVE:
		level.remove_interactable(ID_SAVE)
		state = S.CALLED
	player.locked = false
	_busy = false
	if state == S.DONE:
		_objective("Dojdi na konec obce – na ÚV")
		return
	# left before saving him: the fight restarts (waves from the beginning) the next time
	Game.say("KÁJA: Strejdo, vydrž, hned se vrátím!", 2.6)
	_objective("Vedlejší: zachraň strejdu Milana v boční uličce (volitelné)")

# ------------------------------------------------------------------ the fight and the rescue

func _spawn_one() -> void:
	var kind: String = QUEUE[wave]
	var e := Enemy.new()
	e.arena = true
	e.setup(kind)
	e.position = Vector3(GX + (-1.0 if wave % 2 == 0 else 1.0) * 0.9, 0.1, END_Z + 1.5)
	level.add_child(e)
	_pack.append(e)
	wave += 1
	if kind == "heavy" and wave == QUEUE.size() - 1:      # the first of the two big ones
		Game.say("Pozor, velcí! Drž odstup a střílej do nich, než se dostanou blízko!", 2.8)
	elif wave == 1:
		Game.say("Vetřelci jdou od konce uličky – jeden po druhém!", 2.4)

func _alive_count() -> int:
	var n := 0
	for e in _pack:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n

func _inside_step() -> void:
	if _busy:
		return
	if state == S.INSIDE:
		_spawn_cd -= get_process_delta_time()
		# the next one arrives while fewer than SPAWN_MAX_ALIVE are up (a heavy only when the field is clear, so he does not come with a crowd)
		if wave < QUEUE.size() and _spawn_cd <= 0.0:
			var heavy: bool = QUEUE[wave] == "heavy"
			if _alive_count() < (1 if heavy else SPAWN_MAX_ALIVE):
				_spawn_one()
				_spawn_cd = SPAWN_GAP
		elif wave >= QUEUE.size() and _alive_count() == 0:
			state = S.SAVE
			_pack.clear()
			Game.say("STRÝC MILAN: Jsou pryč?! Kájo, ty jsi hrdina! Pojď sem!", 3.4)
			_objective("Doběhni ke strejdovi Milanovi")
			level.add_interactable(ID_SAVE, GX, 0.0, 2.6, "zachránit strejdu")
			var it: Dictionary = level.interactables.back()
			it["z"] = MILAN_Z
			(it.label as Label3D).position.z = MILAN_Z + 0.9
			(it.label as Label3D).position.x = milan.position.x
	if player.global_position.z > 1.3 and not player.locked:
		_leave()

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
	Game.say("Zdraví doplněno. Strejda Milan utíká domů. Vrať se k ústí uličky.", 3.2)
	player.locked = false
	_objective("Vrať se k ústí uličky (zpět k hlavní ulici)")
	_run_home()
	_busy = false

func _run_home() -> void:
	# a real exit: Milan turns round, then walks off down the alley with the walk cycle (Npc turns the speed along his heading into steps), arms swinging
	milan.gesture_l = 0.0
	milan.gesture_r = 0.0
	var tw := create_tween()
	tw.tween_property(milan, "rotation_degrees:y", 90.0, 0.5).set_trans(Tween.TRANS_SINE)      # facing away from the camera, into the alley
	tw.tween_property(milan, "position:z", END_Z + 2.0, 9.0)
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

# Hidden while Kája is inside: the looped street scene (SideStreetLife) and the dashing aliens (only a backdrop), the saucer hanging over the street,
# and the houses (with their windows' neighbours and trees) on the camera's side that would stand between the camera and the street.
func _hide_decor(on: bool) -> void:
	if on:
		_hidden.clear()
		for n in level.get_children():
			if n is SideStreetLife and absf((n as SideStreetLife).gx - GX) < 1.0:
				_hidden.append(n)
			elif n is Node3D and absf((n as Node3D).position.x - GX) < 4.0 and absf((n as Node3D).position.z + 34.0) < 0.1 and (n as Node3D).position.y > 8.0:
				_hidden.append(n)      # the saucer and its beam
		for a in level._street_actors:
			var node: Node3D = a.node
			if is_instance_valid(node) and absf(node.position.x - GX) < Level.SIDE_OUT + 1.0:
				_hidden.append(node)
		for n in level.find_children("*", "Prop", true, false):
			if _in_hide_zone(n as Node3D):
				_hidden.append(n)
		for n in level.find_children("*", "Block", true, false):
			var b := n as Block
			if _in_hide_zone(b) and b.global_position.y + b.size.y * 0.5 > 0.3:      # everything standing up (house parts, balconies, walls), not the pavement and the road
				_hidden.append(b)
		var polish := level.get_node_or_null("SideStreetPolish")      # the fences, bushes and trees of the front gardens (plain model nodes, not Props)
		if polish:
			for n in polish.get_children():
				if _in_hide_zone(n as Node3D) and not (n is Block and (n as Block).size.y < 0.1) and not _keeps_standing(n):      # (the lawn and the fences stay)
					_hidden.append(n)
		for n in get_tree().get_nodes_in_group("npc"):
			if n != milan and _in_hide_zone(n as Node3D):
				_hidden.append(n)
		for n in _hidden:      # hide first, so that the loose parts below are only the ones the hidden houses did not take along (side walls, signs)
			if is_instance_valid(n):
				(n as Node3D).visible = false
		for n in level.find_children("*", "VisualInstance3D", true, false):
			if (n is MeshInstance3D or n is Label3D) and (n as Node3D).is_visible_in_tree() and (n as Node3D).global_position.y > 1.0 and _in_hide_zone(n as Node3D):
				_hidden.append(n)
	for n in _hidden:
		if is_instance_valid(n):
			(n as Node3D).visible = not on
			n.process_mode = Node.PROCESS_MODE_DISABLED if on and (n is SideStreetLife or n is Npc) else Node.PROCESS_MODE_INHERIT
	for train in ["Amb_railcar", "Amb_freight"]:      # (the far railway stops short of this alley, so the trains must not run through it)
		var t := get_tree().root.find_child(train, true, false) as Node3D
		if t:
			t.visible = not on
	if not on:
		_hidden.clear()

# The wire fences and gate pillars of the front gardens on the camera's side stay (Rich: leave the fences by the camera): they are low and the aliens'
# bolts and the camera see over them.
func _keeps_standing(n: Node) -> bool:
	var model := String(n.get_meta("art_model", ""))
	if model == "" and n is Prop:
		model = (n as Prop).model
	return model in ["fence_wire", "gate_pillar"]

func _in_hide_zone(n: Node3D) -> bool:
	if n == null or not n.is_inside_tree():
		return false
	var g := n.global_position
	return g.x - GX > HIDE_X.x and g.x - GX < HIDE_X.y and g.z > HIDE_Z.x and g.z < HIDE_Z.y and g.y < 40.0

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
	await get_tree().create_timer(0.8).timeout
	shot.call("2_turning")
	await get_tree().create_timer(1.6).timeout
	if not inside or not player.arena:
		fails.append("not inside the street")
	shot.call("3_inside")
	player.god = true
	player.global_position = Vector3(GX, 0.05, -12.0)
	await get_tree().create_timer(2.5).timeout
	shot.call("4_wave1")
	var guard := 0
	while state == S.INSIDE and guard < 60:
		guard += 1
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and not e.dead:
				(e as Enemy).take_damage(9999, "test")
		await get_tree().create_timer(1.0).timeout
		if guard == 6:
			shot.call("5_wave2")
	if state != S.SAVE:
		fails.append("rescue not offered (state %d, %d of %d aliens came)" % [state, wave, QUEUE.size()])
	player.global_position = Vector3(milan.position.x - 1.0, 0.05, MILAN_Z + 0.8)
	await get_tree().create_timer(1.0).timeout
	shot.call("6_prompt")
	near = level.nearest_interactable()
	if near.get("id", "") != ID_SAVE:
		fails.append("no rescue prompt at Milan (%s)" % str(near.get("id", "")))
	elif not interact(near):
		fails.append("rescue refused")
	await get_tree().create_timer(4.0).timeout
	shot.call("7_thanks")
	if state != S.DONE:
		fails.append("state not DONE")
	player.god = false
	player.global_position = Vector3(GX, 0.05, 1.8)
	await get_tree().create_timer(2.8).timeout
	if inside or player.arena or cam.view_yaw != 0.0:
		fails.append("did not return to the main street (yaw %f)" % cam.view_yaw)
	if absf(player.global_position.z) > 0.1:
		fails.append("hero z after return: %f" % player.global_position.z)
	shot.call("8_back")
	await get_tree().create_timer(12.0).timeout      # (he walks off down the alley in ~9.5 s)
	if is_instance_valid(milan):
		fails.append("Milan did not leave")
	print("MILANTEST ", "OK" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
