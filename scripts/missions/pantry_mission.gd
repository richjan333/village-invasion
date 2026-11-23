class_name PantryMission
extends Node3D
# Side mission „Komora“ (NeighborMissions, giver at GIVER_X): something rustles in the neighbour's shed. Kája opens the door, a runner leaps
# out and three alien eggs roll onto the pavement. They pulse faster and faster and hatch into runners after HATCH_T seconds unless shot.
#  stage: IDLE -> DOOR (go to the shed) -> EGGS (shoot them before they hatch) -> DONE

enum Stage { IDLE, DOOR, EGGS, DONE }

const GIVER_X := 110.0
const SHED_X := 117.5
const HATCH_T := 10.0
const ID_DOOR := "pantry_door"

var owner_missions: Node
var level: Level
var stage := Stage.IDLE
var _door: Node3D
var _eggs: Array[Node3D] = []
var _enemies: Array[Enemy] = []
var _t := 0.0
var _glow: OmniLight3D

func build() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("6f5236")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("3f2e1f")
	var roof := StandardMaterial3D.new()
	roof.albedo_color = Color("5a3a32")
	# a small plank shed by the garden fence, door facing the street
	_box(Vector3(SHED_X, 1.1, -2.4), Vector3(2.4, 2.2, 1.8), wood)
	_box(Vector3(SHED_X, 2.3, -2.4), Vector3(2.7, 0.14, 2.1), roof).rotation.x = 0.08
	for k in 5:
		_box(Vector3(SHED_X - 1.0 + k * 0.5, 1.1, -1.49), Vector3(0.04, 2.15, 0.02), dark)
	_door = Node3D.new()
	_door.position = Vector3(SHED_X - 0.45, 0.0, -1.47)      # hinge on the left
	add_child(_door)
	var leaf := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.9, 1.8, 0.05)
	leaf.mesh = lb
	leaf.material_override = dark
	leaf.position = Vector3(0.45, 0.9, 0.0)
	_door.add_child(leaf)
	_glow = OmniLight3D.new()      # a sick green glow inside, only once the door is open
	_glow.light_color = Color(0.4, 1.0, 0.5)
	_glow.light_energy = 0.0
	_glow.omni_range = 3.5
	_glow.position = Vector3(SHED_X, 1.0, -2.0)
	add_child(_glow)

func _box(pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

func start() -> void:
	stage = Stage.DOOR
	Game.say("Soused: Něco mi šramotí v kůlně a svítí to tam zeleně! Mrkni na to, Kájo, já tam nejdu.", 4.0)
	level.add_interactable(ID_DOOR, SHED_X, 0.0, 1.2, "otevřít kůlnu")
	owner_missions._objective("Vedlejší: otevři sousedovu kůlnu")

func interact(near: Dictionary) -> bool:
	if near.get("id", "") == ID_DOOR and stage == Stage.DOOR:
		level.remove_interactable(ID_DOOR)
		_open()
		return true
	return false

func _open() -> void:
	stage = Stage.EGGS
	_t = 0.0
	Sfx.play_at("door", SHED_X, -4.0)
	create_tween().tween_property(_door, "rotation:y", -1.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_glow, "light_energy", 1.6, 0.4)
	var e := Enemy.new()      # the one that was inside leaps out at once
	e.setup("runner")
	e.position = Vector3(SHED_X + 1.2, 0.1, 0.0)
	level.add_child(e)
	_enemies.append(e)
	for i in 3:
		var egg := PantryEgg.new()
		egg.mission = self
		add_child(egg)
		egg.global_position = Vector3(SHED_X, 0.3, -1.4)
		var to := Vector3(SHED_X - 2.2 + i * 2.4, 0.28, 0.0)
		var tw := egg.create_tween()
		tw.tween_property(egg, "global_position", to, 0.6 + i * 0.15).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_eggs.append(egg)
	Game.say("Kája: Vajíčka! Musím je rozstřelit, než se vylíhnou!", 3.0)
	_objective_eggs()

func _objective_eggs() -> void:
	var left := 0
	for egg in _eggs:
		if is_instance_valid(egg):
			left += 1
	owner_missions._objective("Vedlejší: rozstřel vajíčka (%d) – líhnou se za %d s" % [left, maxi(0, ceili(HATCH_T - _t))])

func _process(delta: float) -> void:
	if stage != Stage.EGGS or Game.state != Game.State.PLAY:
		return
	_t += delta
	var left := 0
	for egg in _eggs:
		if is_instance_valid(egg):
			left += 1
			(egg as PantryEgg).pulse(_t / HATCH_T)
	if _t >= HATCH_T:
		for egg in _eggs:
			if is_instance_valid(egg):
				_hatch(egg)
		_eggs.clear()
		left = 0
	if int(_t * 4.0) != int((_t - delta) * 4.0):
		_objective_eggs()
	var alive := false
	for e in _enemies:
		if is_instance_valid(e) and not e.dead:
			alive = true
	if left == 0 and not alive:
		stage = Stage.DONE
		create_tween().tween_property(_glow, "light_energy", 0.0, 0.6)
		var player := Game.player as Player
		if player:
			player.heal(100)
		owner_missions._finish("Soused: Ty jo, Kájo! Já bych se tam neodvážil. Na, ať máš sílu – a díky!")

func _hatch(egg: Node3D) -> void:
	Fx.burst(egg.global_position, Color(0.4, 1.0, 0.5), 12, 3.0, 0.06, 0.4)
	var e := Enemy.new()
	e.setup("runner")
	e.position = Vector3(egg.global_position.x, 0.1, 0.0)
	level.add_child(e)
	_enemies.append(e)
	egg.queue_free()

func egg_destroyed(egg: Node3D) -> void:
	_eggs.erase(egg)
	_objective_eggs()

# Dev: `-- --skipintro --nospawn --god --pantrytest`: asks the neighbour, opens the shed, checks the eggs and the runner, shoots two eggs
# (take_damage), lets the third hatch, kills what came out and checks the mission ends. Prints PANTRYTEST OK / FAIL and quits.
static func dev_test(main: Node) -> void:
	var tree := main.get_tree()
	var fails: Array[String] = []
	var level: Level = main.get("level")
	var nm = level.get_node_or_null("NeighborMissions")
	var pl := Game.player as Player
	await tree.create_timer(1.0).timeout
	var pm: PantryMission = nm.pantry_mission
	pl.global_position = Vector3(GIVER_X, 0.2, 0.0)
	await tree.create_timer(0.3).timeout
	nm.interact({"id": "neighbor_aliens"})
	if pm.stage != Stage.DOOR:
		fails.append("not sent to the shed (stage %s)" % Stage.keys()[pm.stage])
	pl.global_position = Vector3(SHED_X, 0.2, 0.0)
	await tree.create_timer(0.4).timeout
	var near := level.nearest_interactable()
	if near.get("id", "") != ID_DOOR:
		fails.append("no door prompt (nearest %s)" % near.get("id", "-"))
	nm.interact(near)
	await tree.create_timer(1.2).timeout
	if pm._eggs.size() != 3:
		fails.append("%d eggs, not 3" % pm._eggs.size())
	if pm._enemies.size() != 1:
		fails.append("%d runners out of the shed, not 1" % pm._enemies.size())
	for egg in pm._eggs:
		if absf(egg.global_position.z) > 0.05:
			fails.append("an egg is off the hero's plane (z %.2f): shots would miss it" % egg.global_position.z)
	for i in 2:
		(pm._eggs[0] as PantryEgg).take_damage(99)
	await tree.create_timer(HATCH_T).timeout
	if pm._enemies.size() != 2:
		fails.append("the last egg did not hatch (%d runners)" % pm._enemies.size())
	for e in pm._enemies:
		if is_instance_valid(e) and not e.dead:
			e.take_damage(9999)
	await tree.create_timer(0.6).timeout
	if pm.stage != Stage.DONE or nm.states[0] != 2:
		fails.append("mission not done (stage %s, state %d)" % [Stage.keys()[pm.stage], nm.states[0]])
	if fails.is_empty():
		print("PANTRYTEST OK")
	else:
		for f in fails:
			print("PANTRYTEST FAIL: ", f)
	tree.quit(0 if fails.is_empty() else 1)
