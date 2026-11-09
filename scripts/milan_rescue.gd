class_name MilanRescue
extends Node
# Optional side quest of part 1: uncle Milan is cornered deep in the second side street (x ~ 165). From the main street Kája hears him call; at the mouth
# [E] "odbočit do uličky" turns the view like the junction on the meadow in part 2: the camera orbits 90 degrees round Kája, the screen fades through black
# and the game goes on in the normal side view with the side street running to the right (the same street, built a second time from the existing houses,
# cars and lamps, turned onto the game's x axis far off the level - so shooting, aliens and the camera work exactly as on the main street).
# Two waves of aliens come from the far end; after them [E] at Milan sends him home and heals Kája. Walking back to the mouth (left) turns the view back.
# Nothing new is drawn: only an invisible floor and end walls, and a lawn under the copy. Skipped for free when the hero walks on; no score, nothing
# counts as a neighbour (Game.npcs_*).

const ID_ENTER := "milan_street"
const ID_SAVE := "milan_rescue"
const GX := 164.7             # the mouth of the second side street (Level._is_side_gap)
const FX := 3000.0            # x of the street copy: far behind the whole level
const CALL_M := 22.0          # Kája this close: Milan calls for help
const GIVE_UP_M := 38.0       # the hero walked this far past the mouth without going in
const MILAN_D := 36.0         # Milan stands this far into the street
const END_D := 66.0
const ENTRY_D := 3.0          # where Kája arrives in the copy
const EXIT_D := 1.6           # walking left of this returns to the main street
const TURN_S := 1.8
const CAM_DIST := 12.0       # closer than the main street (15), a bit higher, looking down a little and turned slightly toward the street
const CAM_HEIGHT := 5.0
const CAM_PITCH := -7.0
const CAM_YAW := -0.35        # radians: the camera stands a little behind Kája (toward the mouth) and looks up the street
const WAVES := [["runner", "runner", "runner"], ["heavy", "runner", "runner"]]

# x on the main street for display and zones: inside the street copy (far behind the level) Kája is still at the mouth of the street.
static func main_x(x: float) -> float:
	return GX if x > Level.MAX_X + 50.0 else x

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
var frame: Node3D
var _pack: Array = []
var _colliders: Array = []
var _spawner_was := false
var _bounds := Vector2.ZERO
var _milan_home := Vector3.ZERO
var _clock := 0.0
var _flail_t := 0.0
var _busy := false
var _flat := Vector2(FX - 6.0, FX + 80.0)
var _cam_saved := Vector2.ZERO

func setup(level_: Level, player_: Player, cam_: Camera3D, spawner_: Spawner, hud_: Hud, x := GX) -> void:
	level = level_
	player = player_
	cam = cam_
	spawner = spawner_
	hud = hud_
	milan = Npc.new()
	milan.setup("milan", false, "stand", -1)
	milan.protected = true            # the aliens go for Kája, never for Milan
	_milan_home = Vector3(x + 2.3, 0.0, -36.0)
	milan.position = _milan_home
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
	if state == S.CALLED and not inside and not _busy and not _has_prompt(ID_ENTER):      # (the story clears all prompts when the intro ends, so it is added here)
		level.add_interactable(ID_ENTER, GX, 0.0, 2.3, "odbočit do uličky")
	if state == S.CALLED or state == S.INSIDE or state == S.SAVE:
		_cower(delta, 0.4 if state == S.SAVE else 1.0)
	if not inside and not _busy and state != S.WAIT and dx > GIVE_UP_M:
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

func _fade(a: float) -> void:
	cam.call("_set_fade", a)

func _enter() -> void:
	_busy = true
	state = S.INSIDE
	level.remove_interactable(ID_ENTER)
	_objective("Vedlejší: zachraň strejdu Milana (volitelné)")
	_spawner_was = spawner.active
	spawner.active = false
	for n in get_tree().get_nodes_in_group("enemy"):      # whatever followed the hero from the main street
		(n as Node).queue_free()
	_build_frame()
	player.locked = true
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(GX, player.global_position.y, 0.0)
	# the camera swings round Kája by 90 degrees (as at the junction in part 2), fading out at the end
	Sfx.play("siren", -18.0, 1.5)
	var tw := create_tween()
	tw.tween_property(cam, "view_yaw", PI * 0.5, TURN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(_fade, 0.0, 1.0, 0.45).set_delay(TURN_S - 0.45)
	await tw.finished
	_swap_in()
	await get_tree().create_timer(0.15).timeout
	var tw2 := create_tween()
	tw2.tween_method(_fade, 1.0, 0.0, 0.5)
	await tw2.finished
	player.locked = false
	Game.say("KÁJA: Ulička! Strejdo, držím se! Ať jdou vetřelci jen od konce ulice.", 3.6)
	_busy = false
	_next_wave()

# All in one frame: the hero, Milan, the bounds and the camera change together.
func _swap_in() -> void:
	inside = true
	_bounds = Vector2(Game.level_min_x, Game.level_max_x)
	Game.level_min_x = FX - 1.5
	Game.level_max_x = FX + END_D + 2.0
	Enemy.flat_ranges.append(_flat)
	player.global_position = Vector3(FX + ENTRY_D, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	player.facing = 1
	player.set_yaw(0.0)
	milan.position = Vector3(FX + MILAN_D, 0.0, 0.3)
	milan.facing = -1
	_cam_saved = Vector2(cam.distance, cam.height)
	cam.distance = CAM_DIST
	cam.height = CAM_HEIGHT
	cam.pitch_bias = CAM_PITCH
	cam.view_yaw = CAM_YAW
	cam.snap()
	player.reset_physics_interpolation()
	wave = 0

func _swap_out() -> void:
	inside = false
	Game.level_min_x = _bounds.x
	Game.level_max_x = _bounds.y
	Enemy.flat_ranges.erase(_flat)
	player.global_position = Vector3(GX, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	if is_instance_valid(milan) and state != S.DONE:
		milan.position = _milan_home
	cam.distance = _cam_saved.x
	cam.height = _cam_saved.y
	cam.pitch_bias = 0.0
	cam.view_yaw = PI * 0.5
	cam.snap()

func _leave() -> void:
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	var tw := create_tween()
	tw.tween_method(_fade, 0.0, 1.0, 0.4)
	await tw.finished
	_pack.clear()
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Node).queue_free()
	_swap_out()
	spawner.active = _spawner_was
	if state == S.SAVE:
		level.remove_interactable(ID_SAVE)
		state = S.CALLED
	var back := create_tween()
	back.tween_method(_fade, 1.0, 0.0, 0.4)
	back.parallel().tween_property(cam, "view_yaw", 0.0, TURN_S * 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await back.finished
	player.locked = false
	_busy = false
	if state == S.DONE:
		_objective("Dojdi na konec obce – na ÚV")
		return
	# left before saving him: the fight restarts (waves from the beginning) the next time
	Game.say("KÁJA: Strejdo, vydrž, hned se vrátím!", 2.6)
	_objective("Vedlejší: zachraň strejdu Milana v boční uličce (volitelné)")

# ------------------------------------------------------------------ the fight and the rescue

func _next_wave() -> void:
	if wave >= WAVES.size():
		return
	_pack.clear()
	var kinds: Array = WAVES[wave]
	wave += 1
	for i in kinds.size():
		var e := Enemy.new()
		e.setup(kinds[i])
		e.position = Vector3(FX + END_D - 2.0 - i * 2.6, 0.1, 0.0)
		level.add_child(e)
		_pack.append(e)
	Game.say("Vlna %d/%d – vetřelci jdou od konce uličky!" % [wave, WAVES.size()], 2.4)

func _pack_down() -> bool:
	for e in _pack:
		if is_instance_valid(e) and not e.dead:
			return false
	return true

func _inside_step() -> void:
	if _busy:
		return
	if state == S.INSIDE and not _pack.is_empty() and _pack_down():
		if wave < WAVES.size():
			player.heal(20)
			_next_wave()
		else:
			state = S.SAVE
			_pack.clear()
			Game.say("STRÝC MILAN: Jsou pryč?! Kájo, ty jsi hrdina! Pojď sem!", 3.4)
			_objective("Doběhni ke strejdovi Milanovi")
			level.add_interactable(ID_SAVE, milan.position.x, 0.0, 2.0, "zachránit strejdu")
	if player.global_position.x < FX + EXIT_D and not player.locked:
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
	Game.say("Zdraví doplněno. Strejda Milan utíká domů. Vrať se doleva na hlavní ulici.", 3.2)
	player.locked = false
	_objective("Vrať se doleva na hlavní ulici")
	_run_home()
	_busy = false

func _run_home() -> void:
	milan.facing = 1
	milan.gesture_l = 0.0
	milan.gesture_r = 0.0
	var tw := create_tween()
	tw.tween_property(milan, "position:x", FX + END_D + 1.0, 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(milan.queue_free)

# The hero walked on without going in: Milan slips home on his own, the quest quietly ends.
func _give_up() -> void:
	state = S.DONE
	level.remove_interactable(ID_ENTER)
	if Game.state == Game.State.PLAY:
		_objective("Dojdi na konec obce – na ÚV")
	if is_instance_valid(milan):
		milan.queue_free()

# ------------------------------------------------------------------ the street copy

# The same _side_street() the level used, built a second time at x = FX and turned a quarter turn so that its length runs along +x:
# local (x, z) -> (FX - z, x). The houses on the near (camera) side are hidden, like nothing stands between the main street and its camera.
func _build_frame() -> void:
	if frame != null:
		return
	frame = Node3D.new()
	frame.name = "MilanStreetFrame"
	level.add_child(frame)
	var street := Node3D.new()
	street.position = Vector3(FX, 0.0, 0.0)
	street.rotation_degrees.y = -90.0
	frame.add_child(street)
	var n0 := level.get_child_count()
	var a0 := level._street_actors.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 164
	level._side_street(0.0, rng)
	var decor: Array = []      # the looped scene and the dashing aliens of the copy are not wanted
	while level._street_actors.size() > a0:
		decor.append(level._street_actors.pop_back().node)
	var made: Array = []
	for i in range(n0, level.get_child_count()):
		made.append(level.get_child(i))
	for n in made:
		level.remove_child(n)
		if n is SideStreetLife or decor.has(n):
			n.queue_free()
			continue
		street.add_child(n)
		if n is Node3D and (n as Node3D).position.x > Level.SIDE_OUT - 0.25:
			(n as Node3D).visible = false
	for k in 16:      # a loose line of the level's own trees behind the far houses, so the back of the street is not an empty field
		var t := level._prop("pine" if k % 3 != 0 else "oak", Vector3(rng.randf_range(-22.0, -17.0), 0.0, -4.0 - k * 4.4), rng.randf_range(1.8, 2.8), false, false)
		if t:
			level.remove_child(t)
			street.add_child(t)
	# the ground as on the main street: lawn on top, the cut face in front (layers of brick, gravel, earth with stones and pipes) over a solid mass of earth
	var fz := Level.FACE_Z
	var lawn := Block.box(Vector3(FX + 40.0, -0.22, (fz - 105.0) / 2.0), Vector3(280.0, 0.4, fz + 105.0), Color(0.36, 0.45, 0.28))
	frame.add_child(lawn)
	frame.add_child(Block.box(Vector3(FX + 40.0, -7.7, (fz - 0.55 - 95.0) / 2.0), Vector3(280.0, 14.8, fz - 0.55 + 95.0), Color(0.2, 0.14, 0.11)))
	var ug := Underground.new()
	ug.x0 = FX - 100.0
	ug.x1 = FX + 180.0
	ug.seed_v = 11
	ug.face_z = fz
	frame.add_child(ug)
	_copy_backdrop()
	var floor_c := Solid.make(Vector3(FX + 40.0, -0.4, 0.0), Vector3(96.0, 0.86, 12.0))
	var wall_l := Solid.make(Vector3(FX - 2.0, 2.0, 0.0), Vector3(0.8, 4.0, 12.0))
	var wall_r := Solid.make(Vector3(FX + END_D + 3.0, 2.0, 0.0), Vector3(0.8, 4.0, 12.0))
	for c in [floor_c, wall_l, wall_r]:
		frame.add_child(c)
		_colliders.append(c)

# The skyline, the hills and the far haze layers of the main street, copied behind the street so that the picture matches the level.
func _copy_backdrop() -> void:
	var shift := Vector3(FX - GX, 0.0, 0.0)
	for n in level.find_children("*", "Prop", true, false):
		var p := n as Prop
		var g := p.global_position
		if p.is_inside_tree() and g.z < -45.0 and g.z > -75.0 and absf(g.x - GX) < 110.0 and not frame.is_ancestor_of(p):
			var np := Prop.new()
			np.model = p.model
			np.outline = p.outline
			np.shadow = p.shadow
			np.transform = Transform3D(p.global_transform.basis, g + shift)
			frame.add_child(np)
	for n in level.find_children("*", "Block", true, false):
		var b := n as Block
		var g := b.global_position
		if b.is_inside_tree() and g.z < -45.0 and g.z > -75.0 and absf(g.x - GX) < 110.0 and not frame.is_ancestor_of(b):
			var nb := b.duplicate() as Block
			frame.add_child(nb)
			nb.global_position = g + shift
	for n in level.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is QuadMesh and ((n as MeshInstance3D).mesh as QuadMesh).size.x > 800.0:
			var q := n.duplicate() as MeshInstance3D
			frame.add_child(q)
			q.position.x = FX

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
	await get_tree().create_timer(0.9).timeout
	shot.call("2_turning")
	await get_tree().create_timer(3.4).timeout
	if not inside or player.global_position.x < FX:
		fails.append("not inside the street (x %f)" % player.global_position.x)
	shot.call("3_inside")
	player.god = true
	await get_tree().create_timer(3.0).timeout
	shot.call("4_wave1")
	for w in WAVES.size():
		var guard := 0
		while state == S.INSIDE and guard < 20:
			guard += 1
			for e in get_tree().get_nodes_in_group("enemy"):
				if is_instance_valid(e) and not e.dead:
					(e as Enemy).take_damage(9999, "test")
			await get_tree().create_timer(1.0).timeout
		if w == 0:
			shot.call("5_wave2")
	if state != S.SAVE:
		fails.append("rescue not offered (state %d, wave %d)" % [state, wave])
	player.global_position = Vector3(milan.position.x - 1.3, 0.05, 0.0)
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
	player.global_position = Vector3(FX + EXIT_D - 0.5, 0.05, 0.0)
	await get_tree().create_timer(4.5).timeout
	if inside or absf(player.global_position.x - GX) > 1.0 or cam.view_yaw != 0.0:
		fails.append("did not return to the main street (x %f, yaw %f)" % [player.global_position.x, cam.view_yaw])
	if Game.level_max_x != _bounds.y:
		fails.append("level bounds not restored")
	shot.call("8_back")
	await get_tree().create_timer(5.0).timeout
	if is_instance_valid(milan):
		fails.append("Milan did not leave")
	print("MILANTEST ", "OK" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
