class_name MilanRescue
extends Node
# Optional side quest of part 1: uncle Milan is cornered at the mouth of the second side street (x ~ 165) and shouts for help. When Kája comes near,
# three aliens come at the hero (two from the front, one from behind). After the last one falls, [E] "zachránit strejdu" sends Milan running home and
# gives Kája a bandage from the cupboard: full health. Nothing is new here: Milan is the existing Tripo body, the aliens are the normal runners, and the
# quest is skipped for free when the hero walks on (Milan then gets home on his own). No score, no counting as a neighbour (Game.npcs_*).

const ID := "milan_rescue"
const GX := 164.7             # the mouth of the second side street (Level._is_side_gap)
const TRIGGER_M := 22.0       # Kája this close: the ambush starts
const GIVE_UP_M := 38.0       # the hero walked this far past Milan without saving him
const PACK := ["runner", "runner", "heavy"]

enum S { WAIT, AMBUSH, SAVE, DONE }

var level: Level
var player: Player
var spawner: Spawner
var hud: Hud
var milan: Npc
var state := S.WAIT
var _pack: Array = []
var _tw: Tween
var _clock := 0.0
var _flail_t := 0.0

func setup(level_: Level, player_: Player, spawner_: Spawner, hud_: Hud, x := GX) -> void:
	hud = hud_
	level = level_
	player = player_
	spawner = spawner_
	milan = Npc.new()
	milan.setup("milan", false, "stand", -1)
	milan.protected = true            # the aliens go for Kája, never for Milan
	milan.position = Vector3(x + 1.7, 0.0, 0.25)
	milan.name = "MilanRescue"
	level.add_child(milan)
	Game.npcs_total -= 1               # part of the story, not of the citizens' count
	Game.npcs_alive -= 1

func _process(delta: float) -> void:
	if state == S.DONE or player == null or not is_instance_valid(milan):
		return
	_clock += delta
	var dx := player.global_position.x - milan.position.x
	if state == S.WAIT:
		_cower(delta, 1.0)
		if Game.state == Game.State.PLAY and absf(dx) < TRIGGER_M and not player.dead:
			_begin()
	elif state == S.AMBUSH:
		_cower(delta, 1.0)
		if _pack_down():
			_open_rescue()
	elif state == S.SAVE:
		_cower(delta, 0.4)
	if state != S.DONE and dx > GIVE_UP_M:
		_give_up()

# Milan waves his arms and flinches now and then.
func _cower(delta: float, k: float) -> void:
	_flail_t -= delta
	milan.gesture_l = -2.2 + sin(_clock * 7.0) * 0.5 * k
	milan.gesture_r = 2.2 - sin(_clock * 7.0 + 1.2) * 0.5 * k
	if _flail_t <= 0.0:
		_flail_t = randf_range(0.9, 1.7)
		milan._kick_v += (12.0 if randf() < 0.5 else -12.0) * k

func _begin() -> void:
	state = S.AMBUSH
	Game.say("STRÝC MILAN: Kájo!!! Sem! Ti oni po mně jdou! Zastřel je, já se jim neubráním!", 4.2)
	milan.say("Pomoc!!!", 2.4)
	if hud:
		hud.set_objective("Vedlejší: zachraň strejdu Milana (volitelné)")
	var cx := player.global_position.x
	var hw: float = spawner._half_w() + 2.5
	for i in PACK.size():
		var side := 1.0 if i < 2 else -1.0
		_spawn(PACK[i], cx + side * (hw + (i % 2) * 2.4))

func _spawn(kind: String, x: float) -> void:
	x = clampf(x, Game.level_min_x + 3.0, Game.level_max_x - 2.0)
	var e := Enemy.new()
	e.setup(kind)
	e.position = Vector3(x, 0.05, 0.0)
	level.add_child(e)
	_pack.append(e)

func _pack_down() -> bool:
	for e in _pack:
		if is_instance_valid(e) and not e.dead:
			return false
	return true

func _open_rescue() -> void:
	state = S.SAVE
	Game.say("STRÝC MILAN: Jsou pryč?! Kájo, ty jsi hrdina! Pojď sem, ať ti poděkuju!", 3.6)
	level.add_interactable(ID, milan.position.x, 0.0, 2.4, "zachránit strejdu")

# Called by Main when the [E] prompt is used; returns true when it was ours.
func interact(it: Dictionary) -> bool:
	if it.get("id", "") != ID or state != S.SAVE:
		return false
	state = S.DONE
	level.remove_interactable(ID)
	_rescue()
	return true

func _rescue() -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("pickup", -4.0)
	milan.say("Děkuju, Kájo!", 2.2)
	Game.say("STRÝC MILAN: Kájo, ty jsi mi zachránil kůži! Vezmi si aspoň obvaz od tetky. A běž dál, ať se to tu konečně vyřeší!", 4.8)
	milan.gesture_l = -1.0
	milan.gesture_r = 0.2
	await get_tree().create_timer(2.6).timeout
	player.heal(Player.MAX_HEALTH)
	Game.say("Zdraví doplněno. Strejda Milan utíká domů.", 3.0)
	player.locked = false
	if hud:
		hud.set_objective("Dojdi na konec obce – na ÚV")
	_run_home()

func _run_home() -> void:
	milan.facing = 1
	milan.gesture_l = 0.0
	milan.gesture_r = 0.0
	_tw = create_tween()
	_tw.tween_property(milan, "position:x", milan.position.x + 40.0, 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(milan.queue_free)

# The hero walked on without saving him: he slips home on his own, the quest quietly ends.
func _give_up() -> void:
	state = S.DONE
	level.remove_interactable(ID)
	if hud and Game.state == Game.State.PLAY:
		hud.set_objective("Dojdi na konec obce – na ÚV")
	if is_instance_valid(milan):
		milan.queue_free()

# Dev: --milan-test=<dir> (with --skipintro --infammo): plays the whole quest by itself, screenshots into <dir>, prints MILANTEST and quits.
func dev_test(out: String) -> void:
	var fails: Array[String] = []
	await get_tree().create_timer(1.0).timeout
	player.locked = false
	player.global_position = Vector3(GX - 6.0, 1.05, 0.0)
	await get_tree().create_timer(2.0).timeout
	if state != S.AMBUSH or _pack.size() != PACK.size():
		fails.append("ambush did not start (state %d, pack %d)" % [state, _pack.size()])
	await get_tree().create_timer(1.5).timeout
	get_viewport().get_texture().get_image().save_png("%s/1_ambush.png" % out)
	for e in _pack:
		if is_instance_valid(e):
			e.take_damage(9999, "test")
	await get_tree().create_timer(3.5).timeout
	if state != S.SAVE:
		fails.append("rescue not offered after the pack fell (state %d)" % state)
	if level.nearest_interactable().get("id", "") != ID:
		player.global_position.x = milan.position.x - 1.0
		await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png("%s/2_prompt.png" % out)
	player.take_damage(60) if not player.god else null
	var before := player.health
	var near := level.nearest_interactable()
	if near.get("id", "") != ID:
		fails.append("no [E] prompt at Milan")
	elif not interact(near):
		fails.append("interact refused")
	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_png("%s/3_thanks.png" % out)
	await get_tree().create_timer(1.65).timeout
	if player.health < Player.MAX_HEALTH - 6:      # (other aliens may already have scratched the hero)
		fails.append("health not restored (%d -> %d)" % [before, player.health])
	if state != S.DONE:
		fails.append("state not DONE")
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("%s/4_run_home.png" % out)
	await get_tree().create_timer(5.5).timeout
	if is_instance_valid(milan):
		fails.append("Milan did not leave")
	print("MILANTEST ", "OK" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
