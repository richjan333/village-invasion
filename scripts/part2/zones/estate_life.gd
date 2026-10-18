extends Node3D
# Local lifecycle shared by the two owned zones. No combat NPCs, Level writes,
# checkpoint logic or ambient spawns: figures are protected scenery only.
var cover_ranges: Array[Vector2] = []
var remarks: Array = []
var gag_x := 0.0
var gag: Callable
var _said := {}
var _gag_done := false
var _wait := 0.0

static func chunk(parent: Part2Kit, title: String) -> Part2Kit:
	var group := Node3D.new()
	group.name = title
	parent.root.add_child(group)
	return Part2Kit.new(group)

# Staged characters the zone builders place as props (a witness on a balcony, the guard at a gate ...) would be baked into the chunk and stand there for
# good. finish() swaps each of them for a live StageActor (same model, place and turn) that stays out of the merge; Part2Cast gives it its routine.
# The role is found by model and position (the builders never name their props).
const ROLES := [
	{"model": "villager_old", "x": 1074.0, "role": "granny"},
	{"model": "villager_m3", "x": 1102.0, "role": "hubacek"},
	{"model": "villager_cap", "x": 1173.2, "role": "guard"},
	{"model": "villager_m3", "x": 1238.0, "role": "kuba"},
	{"model": "villager_cap", "x": 1288.0, "role": "novotny"},
]

static func _model_of(n: Node) -> String:
	var best := ""
	for m in Art.CHAR_MODELS:
		if String(n.name).begins_with(m) and m.length() > best.length():
			best = m
	return best

static func _unbake(k: Part2Kit) -> Array:
	var actors: Array = []
	for n in k.root.get_children():
		if n is StageActor or not (n is Node3D):
			continue
		var m := _model_of(n)
		if m == "":
			continue
		var node := n as Node3D
		var role := ""
		for r in ROLES:
			if r.model == m and absf(float(r.x) - node.position.x) < 1.5:
				role = r.role
		var a := StageActor.create(k.root, m, node.position, node.rotation_degrees.y, role)
		a.scale = node.scale
		k.root.remove_child(node)
		node.queue_free()
		actors.append(a)
	return actors

static func finish(k: Part2Kit, keep: Array = [], shadows := false) -> void:
	keep = keep.duplicate()
	keep.append_array(_unbake(k))
	Art.merge_static(k.root, keep)
	var merged := k.root.get_node_or_null("Merged") as MeshInstance3D
	if merged and not shadows:
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func beam(k: Part2Kit, a: Vector3, b: Vector3, width: float, col: Color) -> Block:
	var part := k.box((a + b) * 0.5, Vector3(width, a.distance_to(b), width), col)
	# Box Y axis follows the segment, including horizontal and diagonal braces.
	var direction := (b - a).normalized()
	part.quaternion = Quaternion(Vector3.UP, direction)
	return part

static func bench(k: Part2Kit, x: float, z: float) -> void:
	for side in [-0.8, 0.8]:
		k.box(Vector3(x + side, 0.3, z), Vector3(0.12, 0.6, 0.55), Color("56616f"))
	for slat in 3:
		k.box(Vector3(x, 0.62, z + (slat - 1) * 0.19), Vector3(2.1, 0.1, 0.15), Color("976b52"))
	k.box(Vector3(x, 1.03, z - 0.28), Vector3(2.1, 0.38, 0.09), Color("976b52"))

static func cover(k: Part2Kit, life: Node3D, x: float, model := "sandbags") -> void:
	# Foreground cover stops projectiles, while the entire z=0 lane stays open
	# for the player, heavy and rider. C uses the existing Game cover registry.
	k.prop(model, Vector3(x, 0, 1.65), 0.8, 0, false, false)
	k.solid(Vector3(x, 0.47, 1.65), Vector3(2.4, 0.94, 0.65))
	life.cover_ranges.append(Vector2(x - 1.15, x + 1.15))
	k.label("[C]", Vector3(x, 1.34, 1.7), 48, 0.004, Color("93c7ba"))

func _ready() -> void:
	call_deferred("_register_covers")

func _register_covers() -> void:
	for span in cover_ranges:
		if not Game.covers.has(span):
			Game.covers.append(span)

func _exit_tree() -> void:
	for span in cover_ranges:
		Game.covers.erase(span)

func _process(delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or not is_instance_valid(Game.player):
		return
	_wait = maxf(0.0, _wait - delta)
	var px: float = Game.player.global_position.x
	if not _gag_done and gag.is_valid() and absf(px - gag_x) < 13.0:
		_gag_done = true
		gag.call()
	if _wait > 0 or not get_tree().get_nodes_in_group("enemy").is_empty():
		return
	for i in remarks.size():
		var entry: Dictionary = remarks[i]
		if not _said.has(i) and absf(px - float(entry.x)) < float(entry.get("range", 7.0)):
			_said[i] = true
			Game.say(String(entry.text), 4.5)
			_wait = 5.0
			break
