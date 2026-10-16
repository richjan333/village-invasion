class_name ChaseGag
extends Node3D
# A running gag on the square: a pair crosses the paving along the navigation mesh, the second runner trailing the first on its exact track (a conga train).
#   "train":  a frightened citizen runs, an alien is right behind him, as if on a string.
#   "granny": an alien runs for his life, a granny with a rake chases him and shouts.
# Pure decoration: no collisions, not in the "enemy" or "crowd" group, so waves, bullets and the crowd logic ignore them.

const CITIZENS := ["villager_cap", "villager_scarf", "villager_m3", "villager_f2", "villager_f3"]
const CITIZEN_LINES := ["Pomóóóc!", "Za mnou je to zelený!", "Nejezte mě!", "Kam utíkáte, soudruzi?!"]
const GRANNY_LINES := ["Já ti dám vetřelce!", "Táhni z našeho náměstí!", "Zelenej fracku, vrať se!", "Ještě tě sedřu hráběmi!"]

var kind := "train"
var _lead: Node3D
var _tail: Node3D
var _lead_loco: Locomotion
var _tail_loco: Locomotion
var _lead_speed := 5.4
var _lag := 0.8
var _path := PackedVector3Array()
var _i := 1
var _trail: Array = []          # [time, position] breadcrumbs of the leader
var _clock := 0.0
var _lead_done := false
var _say_in := 0.8
var _rake: Node3D

static func spawn(parent: Node, which: String) -> ChaseGag:
	var g := ChaseGag.new()
	g.kind = which
	parent.add_child(g)
	return g

# where the leader will be after `seconds` (dev: put the camera there)
func point_after(seconds: float) -> Vector3:
	if _path.is_empty():
		return global_position
	var left := _lead_speed * seconds
	for i in range(1, _path.size()):
		var seg := _path[i].distance_to(_path[i - 1])
		if left <= seg:
			return _path[i - 1].lerp(_path[i], left / maxf(seg, 0.001))
		left -= seg
	return _path[_path.size() - 1]

func _ready() -> void:
	add_to_group("chase_gag")
	_path = _route()
	if _path.size() < 2:
		queue_free()
		return
	var lead_model: String = "runner" if kind == "granny" else CITIZENS[randi() % CITIZENS.size()]
	var tail_model: String = "villager_old" if kind == "granny" else "runner"
	_lead = _make(lead_model)
	_tail = _make(tail_model)
	_lead_loco = Locomotion.new(_lead.get_child(0), "runner" if kind == "granny" else "villager")
	_tail_loco = Locomotion.new(_tail.get_child(0), "villager" if kind == "granny" else "runner")
	if kind == "granny":
		_lead_speed = 5.6
		_lag = 1.15
		_rake = _make_rake()
		_tail.add_child(_rake)
	else:
		_lead_speed = 5.2
		_lag = 0.75
	var start := Vector3(_path[0].x, 0.0, _path[0].z)
	if OS.get_environment("GAGDEBUG") == "slow":
		_lead_speed = 1.6      # dev: slow motion for screenshots
		_lag = 1.0
	_lead.global_position = start
	_tail.global_position = start
	_trail.append([0.0, start])

func _make(model_name: String) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	var m := Art.model(model_name, false)
	if m == null:
		m = Node3D.new()
	var gp := m.get_node_or_null("GunPivot") as Node3D
	if gp:
		gp.visible = false
	var keep: Array = []
	for n in ["ArmL", "ArmR", "ArmB", "LegL", "LegR", "Cannon", "Spin"]:
		keep.append(m.get_node_or_null(n))
	keep.append(gp)
	Art.merge_static(m, keep)
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(m)
	return holder

# a long pole with a row of tines, held out in front of the granny
func _make_rake() -> Node3D:
	var root := Node3D.new()
	var rake := Node3D.new()
	rake.position = Vector3(0.35, 1.1, 0.0)
	rake.rotation.z = 0.5
	root.add_child(rake)
	var wood := Color("8a6a3c")
	var iron := Color("55585c")
	var pole := Block.box(Vector3(0.6, 0.0, 0.0), Vector3(1.8, 0.07, 0.07), wood)
	rake.add_child(pole)
	var head := Block.box(Vector3(1.5, 0.0, 0.0), Vector3(0.08, 0.08, 0.7), iron)
	rake.add_child(head)
	for i in 5:
		rake.add_child(Block.box(Vector3(1.62, 0.0, -0.28 + i * 0.14), Vector3(0.22, 0.04, 0.04), iron))
	return root

# From one entry across a point near the hero to another entry, all on the baked mesh.
func _route() -> PackedVector3Array:
	var hero0 := Game.player as Node3D
	if OS.get_environment("GAGDEBUG") == "slow" and hero0:      # dev: a straight line in front of the hero
		return PackedVector3Array([hero0.global_position + Vector3(-5, 0, 4), hero0.global_position + Vector3(7, 0, 4)])
	var map := get_world_3d().navigation_map
	var a: Vector3 = Square.SPAWNS[randi() % Square.SPAWNS.size()]
	var b := a
	for k in 8:
		var c: Vector3 = Square.SPAWNS[randi() % Square.SPAWNS.size()]
		if c.distance_to(a) > 30.0:
			b = c
			break
	var hero := Game.player as Node3D
	var mid := Vector3((Square.X0 + Square.X1) * 0.5, 0.0, -20.0)
	var best := 1e9
	for k in 10:
		var pt := NavigationServer3D.map_get_random_point(map, 1, true)
		if pt.x < Square.X0 + 3.0 or pt.x > Square.X1 - 3.0 or pt.z < Square.ZB + 8.0 or pt.z > Square.ZF - 3.0:
			continue
		var d := absf(pt.distance_to(hero.global_position) - 9.0) if hero else 0.0      # close enough to be seen, not on top of him
		if d < best:
			best = d
			mid = pt
	var p1 := NavigationServer3D.map_get_path(map, a, mid, true)
	var p2 := NavigationServer3D.map_get_path(map, mid, b, true)
	if p1.size() < 2 or p2.size() < 2:
		return PackedVector3Array()
	p1.append_array(p2.slice(1))
	return p1

func finish() -> void:
	queue_free()

func _physics_process(delta: float) -> void:
	if _lead == null:
		return
	_clock += delta
	var before_l := _lead.global_position
	var before_t := _tail.global_position
	if not _lead_done:
		var to := _path[_i] - _lead.global_position
		to.y = 0.0
		var step := _lead_speed * delta
		if to.length() <= step:
			_lead.global_position = Vector3(_path[_i].x, 0.0, _path[_i].z)
			_i += 1
			if _i >= _path.size():
				_lead_done = true
		else:
			_lead.global_position += to.normalized() * step
	_lead.global_position.y = 0.0
	_trail.append([_clock, _lead.global_position])
	# the tail runs exactly where the leader was `_lag` seconds ago
	var want: Vector3 = _trail[0][1]
	while _trail.size() > 1 and float(_trail[1][0]) <= _clock - _lag:
		_trail.pop_front()
		want = _trail[0][1]
	_tail.global_position = Vector3(want.x, 0.0, want.z)
	_animate(_lead, _lead_loco, before_l, delta, true)
	_animate(_tail, _tail_loco, before_t, delta, false)
	_say_in -= delta
	if _say_in <= 0.0:
		_say_in = randf_range(2.5, 4.0)
		var talker := _tail if kind == "granny" else _lead
		_shout(talker, GRANNY_LINES[randi() % GRANNY_LINES.size()] if kind == "granny" else CITIZEN_LINES[randi() % CITIZEN_LINES.size()])
	if _lead_done and _tail.global_position.distance_to(_lead.global_position) < 0.3:
		queue_free()

func _animate(holder: Node3D, loco: Locomotion, before: Vector3, delta: float, is_lead: bool) -> void:
	var move := holder.global_position - before
	move.y = 0.0
	var speed := move.length() / maxf(delta, 0.0001)
	var m := holder.get_child(0) as Node3D
	if move.length() > 0.001:
		m.rotation.y = lerp_angle(m.rotation.y, atan2(-move.z, move.x), minf(delta * 10.0, 1.0))
	loco.update(delta, speed, true, 0.0)
	loco.apply(1.0)
	var arm := m.get_node_or_null("ArmB") as Node3D
	if arm and (kind == "train" and is_lead):
		arm.rotation.z = 2.4 + sin(_clock * 11.0) * 0.5          # the citizen waves his one arm in the air
	if kind == "granny" and not is_lead and _rake:
		_rake.rotation.y = m.rotation.y
		_rake.get_child(0).rotation.z = 0.5 + sin(_clock * 9.0) * 0.35          # the rake is brandished

func _shout(who: Node3D, text: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.006
	l.outline_size = 10
	l.modulate = Color(1.0, 0.95, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 2.4, 0)
	who.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", 2.9, 1.5)
	tw.tween_callback(l.queue_free)
