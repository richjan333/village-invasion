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
	{"max": 5, "interval": 2.6, "w": [70, 0, 30]},
	{"max": 7, "interval": 2.1, "w": [50, 15, 35]},
	{"max": 9, "interval": 1.7, "w": [45, 22, 33]},
]

func _physics_process(delta: float) -> void:
	if not active or player == null or player.dead or Game.state != Game.State.PLAY:
		return
	_cull()
	_cd -= delta
	if _cd > 0.0:
		return
	var z := level.zone_at(player.global_position.x)
	var tune: Dictionary = TUNING[z]
	_cd = tune.interval * randf_range(0.8, 1.2)
	if get_tree().get_nodes_in_group("enemy").size() >= tune.max:
		return
	_spawn(tune)

func _cull() -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e and absf(e.global_position.x - player.global_position.x) > 42.0:
			e.remove_from_group("enemy")
			e.queue_free()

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

func _spawn(tune: Dictionary) -> void:
	var kind := _pick(tune.w)
	var cx := camera.global_position.x if camera else player.global_position.x
	var ahead := randf() < 0.68
	var x := cx + (randf_range(11.5, 16.0) if ahead else -randf_range(11.5, 14.0))
	x = clampf(x, Game.level_min_x + 3.0, Game.level_max_x - 2.0)
	# stay off-screen even when clamped against a level edge
	if absf(x - cx) < 9.5:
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
