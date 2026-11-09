class_name BackStreet
extends Node
# The compulsory last stretch of part 1 before the square: the main street is blocked by a barricade beside the playground (x ~ 846, the terrain is flat
# from 765 to 1008), a cross street leads away from it, turns into a second "main street" behind the village that runs east, and a lane at its end leads to the
# rear alley of the square. All of it is IN the map (the camera never leaves it), built from the level's own street generator (Level._side_street) in wrappers:
#   leg 1  the cross street, straight at x = CX (z 0 .. -73)                    camera swung 80 degrees round Kája (like the Milan side street)
#   leg 2  the back street along x at z = PZ, 130 m east                         camera turned back to the side view, looking down ~27 degrees
#   leg 3  the lane north at x = LX to the rear alley between the culture house and the Committee building; Kája fades into the square there.
# The hero uses the arena controls of the square (free WASD that follow the camera, mouse aim on the ground). Houses between the camera and the street are
# hidden or left out. Aliens come in waves (arena mode); the spawner is off. Everything is existing models; only invisible floors and walls are added.

const CX := 846.0             # the cross street's axis: the lawn between the second estate (ends at 841) and the playground / villas (flat terrain, no scaffold)
const PZ := -73.0             # the back street's axis (z)
const LX := 940.75            # the lane to the square's rear alley between the culture house and the Committee building
const LANE_END_Z := -46.0     # Kája fades into the square when he reaches this depth
const SQ_ENTRY := Vector3(940.75, 0.05, -28.4)      # just in front of the rear alley, on the square (the buildings stand from z -30.6 back)
const A_X := CX - 14.0        # the two wrappers of the back street (each is one 70 m street): their start, running +x
const B_X := CX + 56.0
const HIDE_X := Vector2(3.3, 17.0)
const HIDE_Z := Vector2(-70.0, 1.5)
const TURN_S := 1.6

enum S { IDLE, LEG1, LEG2, LEG3, DONE }

static var bot_dir := Vector2.ZERO      # world direction (x, z) the autoplay bot walks in while no alien is near: along the route
var _last_state := -1

var level: Level
var player: Player
var cam: Camera3D
var spawner: Spawner
var hud: Hud
var state := S.IDLE
var built := false
var _w1: Node3D
var _wa: Node3D
var _wb: Node3D
var _wc: Node3D
var _colliders: Array = []
var _blockers: Array = []
var _hidden: Array = []
var _spawner_was := false
var _busy := false
var _waves_done := {}
var _pack: Array = []

func setup(level_: Level, player_: Player, cam_: Camera3D, spawner_: Spawner, hud_: Hud) -> void:
	level = level_
	player = player_
	cam = cam_
	spawner = spawner_
	hud = hud_
	_barricade()

func _process(_delta: float) -> void:
	if player == null or player.dead or Game.state != Game.State.PLAY or Game.part2:
		return
	var x := player.global_position.x
	bot_dir = Vector2.ZERO
	if state == S.LEG1:
		bot_dir = Vector2(0.0, -1.0)
	elif state == S.LEG2:
		bot_dir = Vector2(1.0, 0.0)
	elif state == S.LEG3:      # first to the lane's axis, then up the lane
		bot_dir = Vector2(clampf(LX - x, -1.0, 1.0), 1.0 if absf(x - LX) < 1.5 or player.global_position.z > PZ + 6.0 else 0.0)
	if state != _last_state:
		_last_state = state
		printerr("BACKSTREET state ", state, " at x=", x, " z=", player.global_position.z)
	match state:
		S.IDLE:
			if x > CX - 90.0 and x < CX + 7.0 and not built:
				_build()
			if built and x > CX - 1.5 and x < CX + 7.0 and absf(player.global_position.z) < 3.0 and not player.locked and not _busy:      # (only when Kája really walks up to the barricade; tests and dev starts beyond it are left alone)
				_enter_leg1()
		S.LEG1:
			if not _busy and player.global_position.z < -20.0 and not _waves_done.has("a"):
				_waves_done["a"] = true
				_spawn_pack(["runner", "runner", "runner"], Vector3(CX, 0.1, -66.0), Vector3(0.0, 0.0, -2.6))
			if not _busy and player.global_position.z < PZ + 4.0:
				_to_leg2()
		S.LEG2:
			_leg2_waves(x)
			if x > LX - 5.0 and player.global_position.z < PZ + 5.0:
				state = S.LEG3
				Game.say("KÁJA: Ulička k náměstí! Tudy se dostanu k ÚV zezadu.", 3.0)
				_objective("Projdi uličkou k zadnímu vchodu na náměstí")
		S.LEG3:
			if not _busy and player.global_position.z > LANE_END_Z and x > LX - 4.0:
				_handoff()

func _objective(text: String) -> void:
	if hud:
		hud.set_objective(text)

# ------------------------------------------------------------------ the barricade on the main street

func _barricade() -> void:
	var wall := Solid.make(Vector3(CX + 6.6, 3.0, 1.0), Vector3(1.0, 6.0, 8.0))      # hero and aliens do not pass
	level.add_child(wall)
	_blockers.append(wall)
	for spec in [["car_wartburg", CX + 8.4, 2.15, 78.0], ["car_teal", CX + 11.0, 2.9, -12.0]]:
		var c := level._prop(spec[0], Vector3(spec[1], 0.0, spec[2]), 1.0)
		if c:
			c.rotation_degrees.y = spec[3]
	level._crate(CX + 6.0, 0.9)
	level._crate(CX + 9.5, 0.6)
	level._prop("barrel", Vector3(CX + 7.2, 0, 0.9))

# ------------------------------------------------------------------ the three streets, built once from Level._side_street()

func _wrap(parent: Node3D, rng: RandomNumberGenerator, keep_sky: bool, drop_near: bool) -> void:
	var n0 := level.get_child_count()
	var a0 := level._street_actors.size()
	var s0 := level.side_streets.size()
	level._side_street(0.0, rng)
	var decor: Array = []      # the looped scene and the dashing aliens are only a backdrop
	while level._street_actors.size() > a0:
		decor.append(level._street_actors.pop_back().node)
	while level.side_streets.size() > s0:
		level.side_streets.pop_back()
	var made: Array = []
	for i in range(n0, level.get_child_count()):
		made.append(level.get_child(i))
	for n in made:
		level.remove_child(n)
		if n is SideStreetLife or decor.has(n):
			n.queue_free()
			continue
		var nd := n as Node3D
		if nd != null and nd.position.z < -66.0 and String(n.get_meta("art_model", "")).begins_with("pine"):
			nd.queue_free()      # the wall of trees at the end of the street
			continue
		if nd != null and not keep_sky and nd.position.y > 8.0 and absf(nd.position.z + 34.0) < 0.1:
			nd.queue_free()      # the saucer and its beam
			continue
		if nd != null and drop_near and nd.position.x > Level.SIDE_OUT - 0.4:
			nd.queue_free()      # the near side (toward the camera) is left out
			continue
		parent.add_child(n)

func _build() -> void:
	built = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 812
	_w1 = Node3D.new()
	_w1.name = "BackStreetCross"
	_w1.position = Vector3(CX, 0.0, 0.0)
	level.add_child(_w1)
	_wrap(_w1, rng, true, false)
	SideStreetPolish.dress_local(level, _w1, [-1.0, 1.0], 812)
	_wa = Node3D.new()
	_wa.name = "BackStreetA"
	_wa.position = Vector3(A_X, 0.0, PZ)
	_wa.rotation_degrees.y = -90.0
	level.add_child(_wa)
	_wrap(_wa, rng, false, true)
	SideStreetPolish.dress_local(level, _wa, [-1.0], 813)
	SideStreetPolish.lawn(level, _wa, 0.0, 1.0, true)      # the near side (toward the camera) is left bare otherwise
	_wb = Node3D.new()
	_wb.name = "BackStreetB"
	_wb.position = Vector3(B_X, 0.0, PZ)
	_wb.rotation_degrees.y = -90.0
	level.add_child(_wb)
	_wrap(_wb, rng, false, true)
	SideStreetPolish.dress_local(level, _wb, [-1.0], 814)
	SideStreetPolish.lawn(level, _wb, 0.0, 1.0, true)
	_wc = Node3D.new()
	_wc.name = "BackStreetLane"
	_wc.position = Vector3(LX, 0.0, PZ)
	_wc.rotation_degrees.y = 180.0
	level.add_child(_wc)
	_wrap(_wc, rng, false, false)
	SideStreetPolish.dress_local(level, _wc, [-1.0, 1.0], 815)
	for n in _wb.get_children():      # the back street ends at the lane
		var nb := n as Node3D
		if nb != null and nb.position.z < -(LX + 8.0 - B_X):
			nb.queue_free()
	for n in _wc.get_children():      # the lane stops before the square's back row
		var nd := n as Node3D
		if nd != null and PZ - nd.position.z * 1.0 > LANE_END_Z + 2.0:
			nd.queue_free()
	_connector()

# the stretch between the cross street's end (z -70) and the back street's near pavement
func _connector() -> void:
	var asphalt := Color(0.3, 0.29, 0.33)
	var zc := (-69.0 + PZ) / 2.0
	level._box(Vector3(CX, 0.016, zc), Vector3(Level.SIDE_HALF * 2.0, 0.012, absf(-69.0 - PZ) + 1.0), asphalt)
	for sgn in [-1.0, 1.0]:
		var pw: float = Level.SIDE_OUT - Level.SIDE_HALF - 0.2
		var pave: Block = level._box(Vector3(CX + sgn * (Level.SIDE_HALF + 0.2 + pw / 2.0), 0.015, zc), Vector3(pw, 0.03, absf(-69.0 - PZ) + 1.0), Color(0.7, 0.69, 0.66))
		pave.set_pattern(Color(0.80, 0.78, 0.74), Color(0.70, 0.68, 0.66), 9, 1.2, false, Vector2.ZERO, Vector2.ONE)

func _build_colliders() -> void:
	var zlo := PZ - 3.9
	var zhi := PZ + 3.9
	var lane_end := LANE_END_Z + 5.0      # the lane runs from the back street (z -69) north to here; Kája is taken into the square at LANE_END_Z
	var add := func(c: Vector3, size: Vector3):
		var s := Solid.make(c, size)
		level.add_child(s)
		_colliders.append(s)
	# floors: the cross street, the back street, the lane
	add.call(Vector3(CX, -0.4, (2.6 + zlo) / 2.0), Vector3(7.6, 0.86, 2.6 - zlo))
	add.call(Vector3((A_X + LX + 4.0) / 2.0, -0.4, PZ), Vector3(LX + 4.0 - A_X, 0.86, 7.8))
	add.call(Vector3(LX, -0.4, (zhi + lane_end) / 2.0), Vector3(7.6, 0.86, lane_end - zhi))
	# walls: cross street sides, back street far / near sides (with the openings), lane sides, west end, lane end
	var wh := 4.0
	for sgn in [-1.0, 1.0]:
		add.call(Vector3(CX + sgn * 3.4, 2.0, (2.4 + zhi) / 2.0), Vector3(0.8, wh, 2.4 - zhi))
	add.call(Vector3((A_X + LX + 4.0) / 2.0, 2.0, zlo - 0.4), Vector3(LX + 4.0 - A_X, wh, 0.8))
	add.call(Vector3((A_X + CX - 3.4) / 2.0, 2.0, zhi + 0.4), Vector3(CX - 3.4 - A_X, wh, 0.8))
	add.call(Vector3((CX + 3.4 + LX - 3.4) / 2.0, 2.0, zhi + 0.4), Vector3(LX - 3.4 - CX - 3.4, wh, 0.8))
	add.call(Vector3(LX + 4.4, 2.0, PZ), Vector3(0.8, wh, 8.0))
	add.call(Vector3(A_X - 0.4, 2.0, PZ), Vector3(0.8, wh, 8.0))
	for sgn in [-1.0, 1.0]:
		add.call(Vector3(LX + sgn * 3.4, 2.0, (zhi + lane_end) / 2.0), Vector3(0.8, wh, lane_end - zhi))
	add.call(Vector3(LX, 2.0, lane_end), Vector3(7.6, wh, 0.8))

# ------------------------------------------------------------------ the walk

func _set_t(t: float) -> void:
	cam.set("street_t", t)

func _set_yaw(y: float) -> void:
	cam.set("street_yaw", y)

func _enter_leg1() -> void:
	_busy = true
	state = S.LEG1
	_objective("Hlavní ulice je zatarasená – jdi zadní uličkou")
	Game.say("KÁJA: Hlavní ulice je zatarasená! Musím oklikou, tudy mezi domy.", 3.4)
	_spawner_was = spawner.active
	spawner.active = false
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Node).queue_free()
	_hide_real(true)
	_leg1_near(true)
	_build_colliders()      # (only now: the walls of the cross street would stand across the main street, so the hero could not reach the barricade)
	player.street_mode = true
	player.locked = true
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(CX, player.global_position.y, 0.4)
	player.set_arena(true)
	player.arena_aim = Vector3(0, 0, -1)
	player.arena_min = Vector2(A_X - 1.0, PZ - 3.5)
	player.arena_max = Vector2(LX + 4.0, 2.4)
	_set_yaw(1.4)
	var tw := create_tween()
	tw.tween_method(_set_t, 0.0, 1.0, TURN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	player.locked = false
	_busy = false

# the corner: the camera swings from along the cross street to the side view of the back street
func _to_leg2() -> void:
	_busy = true
	state = S.LEG2
	_objective("Zadní ulice vede k náměstí – dojdi až na její konec")
	_hide_end_street()
	var tw := create_tween()
	tw.tween_method(_set_yaw, 1.4, 0.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_hide_real(false)
	for n in _w1.get_children():      # the far end of the cross street would stand between the camera and the back street
		var nd := n as Node3D
		if nd != null and nd.position.z < -45.0 and not (nd is Block and (nd as Block).size.y < 0.1):
			nd.visible = false
	_busy = false

func _leg2_waves(x: float) -> void:
	var plan := [["b", CX + 20.0, ["runner", "runner", "runner"]], ["c", CX + 55.0, ["heavy", "runner", "runner"]], ["d", CX + 90.0, ["runner", "runner", "runner", "heavy"]]]
	for p in plan:
		if x > p[1] and not _waves_done.has(p[0]):
			_waves_done[p[0]] = true
			_spawn_pack(p[2], Vector3(minf(x + 26.0, LX + 1.0), 0.1, PZ), Vector3(2.4, 0.0, 0.0))

func _spawn_pack(kinds: Array, at: Vector3, step: Vector3) -> void:
	for i in kinds.size():
		var e := Enemy.new()
		e.arena = true
		e.setup(kinds[i])
		e.position = at + step * float(i)
		level.add_child(e)
		_pack.append(e)

# Kája fades into the square through the rear alley: the street camera lets go, the square's arena begins.
func _handoff() -> void:
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	for e in _pack:
		if is_instance_valid(e):
			e.queue_free()
	_pack.clear()
	var tw := create_tween()
	tw.tween_method(func(a: float): cam.call("_set_fade", a), 0.0, 1.0, 0.4)
	await tw.finished
	state = S.DONE
	player.street_mode = false
	player.arena_min = Vector2(-1e9, -1e9)
	player.arena_max = Vector2(1e9, 1e9)
	cam.set("street_t", 0.0)
	cam.view_yaw = 0.0
	player.global_position = SQ_ENTRY
	player.velocity = Vector3.ZERO
	player.set_arena(true)
	cam.snap()
	player.reset_physics_interpolation()
	_free_colliders()
	spawner.active = false      # the square runs its own waves (Arena)
	var back := create_tween()
	back.tween_method(func(a: float): cam.call("_set_fade", a), 1.0, 0.0, 0.5)
	await back.finished
	player.locked = false
	_busy = false

func _free_colliders() -> void:
	for c in _colliders:
		if is_instance_valid(c):
			c.queue_free()
	_colliders.clear()

# ------------------------------------------------------------------ cutaway while the camera looks along the cross street

func _leg1_near(on: bool) -> void:
	if _w1 == null:
		return
	for n in _w1.get_children():
		var nd := n as Node3D
		if nd != null and nd.position.x > Level.SIDE_OUT - 0.25 and nd.position.z < -8.0 and not (nd is Block and (nd as Block).size.y < 0.1):      # (the lawn stays)
			nd.visible = not on

func _hide_real(on: bool) -> void:
	if on:
		_hidden.clear()
		for n in level.find_children("*", "Prop", true, false):
			if _in_zone(n as Node3D):
				_hidden.append(n)
		for n in level.find_children("*", "Block", true, false):
			var b := n as Block
			if _in_zone(b) and b.global_position.y + b.size.y * 0.5 > 0.3:
				_hidden.append(b)
		for n in get_tree().get_nodes_in_group("npc"):
			if _in_zone(n as Node3D):
				_hidden.append(n)
		for n in _hidden:
			if is_instance_valid(n):
				(n as Node3D).visible = false
		for n in level.find_children("*", "VisualInstance3D", true, false):
			if (n is MeshInstance3D or n is Label3D) and (n as Node3D).is_visible_in_tree() and (n as Node3D).global_position.y > 1.0 and _in_zone(n as Node3D):
				_hidden.append(n)
	for n in _hidden:
		if is_instance_valid(n):
			(n as Node3D).visible = not on
			if n is Npc:
				n.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if not on:
		_hidden.clear()

# The end of the village's last real side street (x 897.5, it runs to z -70) crosses the back street: its houses and trees would stand between the camera and the hero.
func _hide_end_street() -> void:
	var box := Rect2(878.0, -72.0, 42.0, 28.0)      # x, z, width, depth
	var behind := Rect2(832.0, -100.0, 125.0, 40.0)      # the skyline slabs and hills of the backdrop that stand on the back street's line
	var list: Array = []
	for n in level.find_children("*", "Prop", true, false):
		list.append(n)
	for n in level.find_children("*", "Block", true, false):
		var b := n as Block
		if b.global_position.y + b.size.y * 0.5 > 0.3:
			list.append(b)
	for n in level.find_children("*", "VisualInstance3D", true, false):
		if (n is MeshInstance3D or n is Label3D) and (n as Node3D).global_position.y > 1.0 and not (n is Block):
			list.append(n)
	for n in list:
		var nd := n as Node3D
		if nd == null or not nd.is_inside_tree() or not nd.is_visible_in_tree() or nd.name.begins_with("BackStreet") or _wrapped(nd):
			continue
		var g := nd.global_position
		if (box.has_point(Vector2(g.x, g.z)) and g.z < -45.0) or behind.has_point(Vector2(g.x, g.z)):
			nd.visible = false

func _wrapped(n: Node) -> bool:
	for w in [_w1, _wa, _wb, _wc]:
		if w != null and w.is_ancestor_of(n):
			return true
	return false

func _in_zone(n: Node3D) -> bool:
	if n == null or not n.is_inside_tree() or _w1 != null and _w1.is_ancestor_of(n) or n.name.begins_with("BackStreet"):
		return false
	var g := n.global_position
	if absf(g.x - CX) < 3.7 and g.z > -14.0 and g.z < 1.0 and g.y < 40.0:
		return true      # whatever stands in the cross street's mouth (the playground, the fence along the frontage)
	return g.x - CX > HIDE_X.x and g.x - CX < HIDE_X.y and g.z > HIDE_Z.x and g.z < HIDE_Z.y and g.y < 40.0

# Dev: --backstreet-test=<dir> (with --skipintro --god --infammo --nospawn): walks the whole route by teleporting between the legs, screenshots into <dir>,
# prints BACKTEST and quits.
func dev_test(out: String) -> void:
	var fails: Array[String] = []
	var shot := func(shot_name: String): get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
	await get_tree().create_timer(1.0).timeout
	player.locked = false
	player.god = true
	player.global_position = Vector3(CX - 8.0, 1.05, 0.0)
	await get_tree().create_timer(2.5).timeout
	if not built:
		fails.append("street not built")
	player.global_position = Vector3(CX - 0.5, 0.05, 0.0)
	await get_tree().create_timer(0.7).timeout
	shot.call("1_turn")
	await get_tree().create_timer(2.0).timeout
	if state != S.LEG1 or not player.arena:
		fails.append("not in leg 1 (state %d)" % state)
	shot.call("2_cross")
	player.global_position = Vector3(CX, 0.05, -30.0)
	await get_tree().create_timer(2.0).timeout
	shot.call("3_cross_mid")
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).take_damage(9999, "test")
	player.global_position = Vector3(CX, 0.05, PZ + 3.0)
	await get_tree().create_timer(3.5).timeout
	if state != S.LEG2:
		fails.append("not in leg 2 (state %d)" % state)
	shot.call("4_corner")
	player.global_position = Vector3(CX + 40.0, 0.05, PZ)
	await get_tree().create_timer(2.5).timeout
	shot.call("5_back_street")
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).take_damage(9999, "test")
	player.global_position = Vector3(CX + 100.0, 0.05, PZ)
	await get_tree().create_timer(2.5).timeout
	shot.call("6_back_street_far")
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).take_damage(9999, "test")
	player.global_position = Vector3(LX, 0.05, PZ)
	await get_tree().create_timer(1.0).timeout
	if state != S.LEG3:
		fails.append("not in leg 3 (state %d)" % state)
	player.global_position = Vector3(LX, 0.05, PZ + 14.0)
	await get_tree().create_timer(1.5).timeout
	shot.call("7_lane")
	player.global_position = Vector3(LX, 0.05, LANE_END_Z + 1.0)
	await get_tree().create_timer(3.0).timeout
	if state != S.DONE:
		fails.append("no handoff to the square (state %d)" % state)
	shot.call("8_square")
	print("BACKTEST ", "OK" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
