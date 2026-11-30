class_name Spawner
extends Node
# Endless horde: robots spawn just outside the screen, ahead of and behind the
# hero, with pressure that grows by zone. Stopped when the level ends.

var active := false
var player: Player
var level: Level
var camera: Camera3D
var _cd := 1.0
var _spawned := 0

# zone index -> [max alive, interval, weights runner/heavy/drone]
const TUNING := [
	{"max": 0, "interval": 99.0, "w": [0, 0, 0]},
	{"max": 5, "interval": 2.8, "w": [70, 5, 25]},
	{"max": 6, "interval": 2.3, "w": [50, 18, 32]},
	{"max": 7, "interval": 2.2, "w": [48, 18, 34]},
	{"max": 7, "interval": 2.2, "w": [46, 20, 34]},
	{"max": 8, "interval": 2.0, "w": [44, 20, 36]},
	{"max": 8, "interval": 1.9, "w": [42, 22, 36]},
	{"max": 0, "interval": 99.0, "w": [0, 0, 0]},      # the square: Arena spawns its own waves
	{"max": 0, "interval": 99.0, "w": [0, 0, 0]},      # part 2 zones (estate, industry, fields, forest, JZD): Part2Director spawns encounters
	{"max": 0, "interval": 99.0, "w": [0, 0, 0]},
	{"max": 0, "interval": 99.0, "w": [0, 0, 0]},
	{"max": 0, "interval": 99.0, "w": [0, 0, 0]},
	{"max": 0, "interval": 99.0, "w": [0, 0, 0]},
]
# Scripted ambushes: crossing one of these x positions drops a pack on both sides.
const WAVES := [34.0, 70.0, 105.0, 130.0, 160.0, 190.0, 220.0, 250.0, 280.0, 310.0,         # the suburb
	350.0, 385.0, 420.0, 455.0, 490.0, 525.0, 560.0, 595.0, 630.0, 665.0,                      # the three estates
	700.0, 735.0, 770.0, 795.0, 823.0, 855.0, 885.0]     # old square, shops, estate II, the edge of the village (the real square, Arena, spawns its own waves)
var _next_wave := 0

func _physics_process(delta: float) -> void:
	if not active or player == null or player.dead or Game.state != Game.State.PLAY or Game.resting:
		return
	_cull()
	if _next_wave < WAVES.size() and player.global_position.x >= WAVES[_next_wave]:
		while _next_wave < WAVES.size() and player.global_position.x >= WAVES[_next_wave]:
			_next_wave += 1          # several thresholds passed at once (checkpoint, teleport): one ambush only
		_wave()
	_cd -= delta
	if _cd > 0.0:
		return
	var z := _tuning_zone()
	var tune: Dictionary = TUNING[z]
	var d := Settings.difficulty()
	_cd = tune.interval * Settings.PRESSURE_INTERVAL[d] * randf_range(0.8, 1.2)
	var cap := 0 if int(tune.max) <= 0 else maxi(2, int(tune.max) + Settings.PRESSURE_MAX[d])      # zero-cap zones (house, square) stay without spawns
	if get_tree().get_nodes_in_group("enemy").size() >= cap:
		return
	_spawn(tune)

# The suburb is one long zone; its second half is tuned like the next one so the pressure still grows along it.
func _tuning_zone() -> int:
	var z := level.zone_at(player.global_position.x)
	var px := player.global_position.x
	if z == 1 and px > 165.0:
		return 2
	if z == 2 and px > Level.ES_START + Level.ES_LEN * 0.5:
		return 3        # the second half of the estates is tuned like the square
	return z

const MAX_HEAVIES := 2      # at most two heavy aliens alive at once (never three side by side)

func _alive_heavies() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Enemy and (e as Enemy).kind == "heavy":
			n += 1
	return n

func _cull() -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e and absf(e.global_position.x - player.global_position.x) > 42.0:
			e.remove_from_group("enemy")
			e.queue_free()

# Half of the visible width at the hero's plane, so aliens appear off-screen on any aspect ratio (21:9 included).
func _half_w() -> float:
	if camera == null:
		return 12.0
	var vp := camera.get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	return camera.global_position.z * tan(deg_to_rad(camera.fov * 0.5)) * aspect

func _pick(w: Array) -> String:
	var total := 0
	for v in w:
		total += v
	var r := randi() % maxi(total, 1)
	var names := ["runner", "heavy", "drone"]
	for i in w.size():
		if r < w[i]:
			return names[i]
		r -= w[i]
	return "runner"

func _wave() -> void:
	var z := _tuning_zone()
	var tune: Dictionary = TUNING[z]
	var alive := get_tree().get_nodes_in_group("enemy").size()
	var n := maxi(1, mini(2 + z + (1 if _next_wave > 6 else 0) + Settings.PRESSURE_AMBUSH[Settings.difficulty()], 8 if Settings.difficulty() == 2 else 7))
	n = mini(n, tune.max + 3 - alive)   # an ambush may overshoot the zone cap by three, not pile up on a crowd
	if n <= 0:
		return
	Game.say("Rozhlas hlásí další vlnu!", 2.0)
	var cx := camera.global_position.x if camera else player.global_position.x
	var heavies := _alive_heavies()
	var heavy_sides := {}      # side -> true once a heavy stands on it: never a row of heavies on one side
	for i in n:
		var side := 1.0 if i % 2 == 0 else -1.0
		var x := cx + side * (_half_w() + 2.0 + (i / 2) * 1.8)
		var kind := _pick(tune.w)
		if kind == "heavy" and (heavies >= MAX_HEAVIES or heavy_sides.has(side)):
			kind = "runner"
		if kind == "heavy":
			heavies += 1
			heavy_sides[side] = true
		if kind != "drone" and randf() < 0.5:      # part of the ambush runs out of the side streets
			var sx := _side_street_x(cx, _half_w())
			if not is_nan(sx) and _spawn_from_side_street(kind, sx):
				continue
		_spawn_at(kind, x)

func _spawn(tune: Dictionary) -> void:
	var cx := camera.global_position.x if camera else player.global_position.x
	var ahead := randf() < 0.68
	var hw := _half_w()
	var x := cx + (randf_range(hw + 2.0, hw + 7.0) if ahead else -randf_range(hw + 2.0, hw + 4.5))
	var kind := _pick(tune.w)
	if kind == "heavy" and _alive_heavies() >= MAX_HEAVIES:
		kind = "runner"
	if kind != "drone" and randf() < 0.4:      # often from a side street instead of from the edge of the screen
		var sx := _side_street_x(cx, hw)
		if not is_nan(sx) and _spawn_from_side_street(kind, sx):
			return
	_spawn_at(kind, x)

# x of a side street (a mouth between two family houses, see Level.side_streets) from which an alien can run out onto the main street, or NAN.
func _side_street_x(cx: float, hw: float) -> float:
	if level == null or "side_streets" not in level:
		return NAN
	var px := player.global_position.x
	var found: Array[float] = []
	for sx: float in level.side_streets:
		if sx > cx - hw - 14.0 and sx < cx + hw + 26.0 and absf(sx - px) > 7.0:
			found.append(sx)
	return found[randi() % found.size()] if not found.is_empty() else NAN

func _spawn_from_side_street(kind: String, sx: float) -> bool:
	var space := player.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(sx, 14.0, 0), Vector3(sx, -2.0, 0), 1))
	if hit.is_empty():
		return false
	var e := Enemy.new()
	e.setup(kind)
	e.position = Vector3(sx, hit.position.y + 0.05, 0)
	e.emerge_from(randf_range(22.0, 30.0))
	get_parent().add_child(e)
	_spawned += 1
	return true

func _spawn_at(kind: String, x: float) -> void:
	var cx := camera.global_position.x if camera else player.global_position.x
	x = clampf(x, Game.level_min_x + 3.0, Game.level_max_x - 2.0)
	# stay off-screen even when clamped against a level edge
	if absf(x - cx) < _half_w() + 0.5:
		return
	# find the floor under the spawn point
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 14.0, 0), Vector3(x, -2.0, 0), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var e := Enemy.new()
	e.setup(kind)
	var y: float = hit.position.y + 0.05
	if kind == "drone":
		y = hit.position.y + 5.0
	e.position = Vector3(x, y, 0)
	get_parent().add_child(e)
	_spawned += 1
