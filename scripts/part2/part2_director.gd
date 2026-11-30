class_name Part2Director
extends Node
# Runs the fights of part 2. Every zone lists its encounters (Zone*.encounters()): {"x", "waves": [[kind, count, side], ...], "label"}. When the hero
# crosses x the fight starts: the waves are spawned one after another just off screen, and when the last alien is down the fight is cleared
# (the clue of the zone can then be examined, see Part2Evidence). Kinds: runner, heavy, drone, rider, burrower. side: "R" (ahead), "L" (behind), "both".
# An encounter may also carry "y_min" (the hero must be at least that high) and "room" {"y", "x0", "x1"}: a fight inside a building floor, where the
# aliens beam in at the far end of the room instead of walking in from off screen.

signal started(enc: Dictionary)
signal cleared(enc: Dictionary)

const SPAWN_GAP := 0.7
const WAVE_GAP := 2.5

var player: Player
var spawner: Spawner          # only borrowed for its floor-aware spawn helper
var _encs: Array = []
var _next := 0
var active := {}              # the running encounter, {} when calm
var _queue: Array = []        # [kind, side] still to spawn in the running wave
var _waves: Array = []        # waves of the running encounter not yet started
var _cd := 0.0
var done_ids: Array = []

func setup(p: Player, s: Spawner) -> void:
	player = p
	spawner = s
	_encs = Part2.encounters()
	_next = 0
	active = {}
	for i in _encs.size():
		(_encs[i] as Dictionary)["id"] = "enc%d" % i

# The hero was put down at route x (a loaded save, F5, a story spot): the fights behind him count as done, so that a later death
# (Part2Checkpoints._recover starts the list again from the first fight not done) does not replay them all.
func skip_to(x: float) -> void:
	while _next < _encs.size() and float(_encs[_next].x) < x:
		var id: String = String(_encs[_next].get("id", ""))
		if id != "" and not id in done_ids:
			done_ids.append(id)
		_next += 1

func is_fighting() -> bool:
	return not active.is_empty()

# True while the hero stands before an encounter whose trigger is near (the clue should not be examined in the middle of a fight, nor right before one).
func fight_ahead(distance := 14.0) -> bool:
	return _next < _encs.size() and absf(_encs[_next].x - Part2.route_x(player.global_position.x)) < distance and false

func _physics_process(delta: float) -> void:
	if player == null or not Game.part2 or Game.state != Game.State.PLAY or player.dead or (player.locked and not player.riding):
		return
	if active.is_empty():
		if _next < _encs.size() and Part2.route_x(player.global_position.x) >= float(_encs[_next].x) \
				and player.global_position.y >= float(_encs[_next].get("y_min", -99.0)):
			_start(_encs[_next])
			_next += 1
		return
	_cd -= delta
	if _cd > 0.0:
		return
	if not _queue.is_empty():
		var e: Array = _queue.pop_back()
		_spawn(e[0], e[1])
		_cd = SPAWN_GAP
	elif get_tree().get_nodes_in_group("enemy").is_empty():
		if _waves.is_empty():
			_finish()
		else:
			_load_wave(_waves.pop_front())
			_cd = WAVE_GAP

func _start(enc: Dictionary) -> void:
	active = enc
	_waves = (enc.get("waves", []) as Array).duplicate()
	_queue.clear()
	if enc.has("label") and enc.label != "":
		Game.say(String(enc.label), 2.4)
	Sfx.play("siren", -14.0, 1.4)
	started.emit(enc)
	if _waves.is_empty():
		_finish()
	else:
		_load_wave(_waves.pop_front())
		_cd = 0.6

func _load_wave(wave: Array) -> void:
	# a wave is a list of [kind, count, side]
	_queue.clear()
	for g in wave:
		var n: int = Settings.enemy_group(String(g[0]), int(g[1]))      # difficulty: one fewer / one more per group
		var side: String = g[2] if g.size() > 2 else "R"
		for i in n:
			_queue.append([g[0], side if side != "both" else ("R" if i % 2 == 0 else "L")])
	_queue.shuffle()

func _finish() -> void:
	var enc := active
	active = {}
	done_ids.append(enc.get("id", ""))
	Game.say("Čisto.", 1.6)
	cleared.emit(enc)

# Kinds that are not in Enemy.KINDS yet (rider, burrower before the enemy branch is merged) fall back to something that exists.
const FALLBACK := {"rider": "runner", "burrower": "drone"}

func _spawn(kind: String, side: String) -> void:
	if not Enemy.KINDS.has(kind):
		kind = FALLBACK.get(kind, "runner")
	if active.has("room"):
		_spawn_in_room(kind, side, active.room)
		return
	var cam := spawner.camera
	var cx := cam.global_position.x if cam else player.global_position.x
	var hw := spawner._half_w()
	var dir := 1.0 if side == "R" else -1.0
	var x := cx + dir * (hw + randf_range(2.0, 6.0))
	spawner._spawn_at(kind, x)

# Inside a building floor: the alien beams in at the end of the room on `side` of the hero (the other end when the hero stands there).
func _spawn_in_room(kind: String, side: String, room: Dictionary) -> void:
	var hx := Part2.route_x(player.global_position.x)
	var x: float = float(room.x1) if side == "R" else float(room.x0)
	if absf(x - hx) < 5.0:
		x = float(room.x0) if x > hx else float(room.x1)
	var y: float = float(room.y) + 0.05
	var e := Enemy.new()
	e.setup(kind)
	e.position = Vector3(Part2.world_x(x), y, 0.0)
	spawner.get_parent().add_child(e)
	Fx.burst(e.position + Vector3(0, 1.0, 0), Color(0.35, 1.0, 0.95), 14, 3.0, 0.07, 0.6, -1.0)
	Sfx.play("zap", -8.0, 1.2)
