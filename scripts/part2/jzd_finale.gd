class_name JzdFinale
extends Node3D
## Owns finite reinforcements; never delegates boss waves to Part2Director.
signal started

enum State { WAIT, REVEAL, FIGHT, PAUSE, RESCUE, DONE }
const TRIGGER_X := 1834.0
const ENEMY_CAP := 6
const WAVES := [["runner", "runner", "drone"], ["runner", "runner", "heavy"], ["runner", "runner", "drone", "drone"]]

class Hull extends StaticBody3D:
	func take_damage(_amount: int, _kind := "") -> void:
		AbductionBeam.deflect(global_position + Vector3(0, 0, 1))

var state := State.WAIT
var stage := -1
var nodes: Array[AbductionBeam] = []
var spawned_kinds: Array[String] = []
var rescued := 0
var player: Player
var director: Part2Director
var spawner: Spawner
var hud: Hud
var camera: Camera3D
var evidence: Part2Evidence
var saucer: Node3D
var gate: Node3D
var cows: Array[Node3D] = []
var _queue: Array = []
var _timer := 0.0
var _reveal_tween: Tween
var _cow_tween: Tween
var _hull: Hull
var _covers: Array[Vector2] = []

func setup(p: Player, d: Part2Director, s: Spawner, h: Hud, c: Camera3D, e: Part2Evidence) -> void:
	player = p
	director = d
	spawner = s
	hud = h
	camera = c
	evidence = e
	var k := Part2Kit.new(self)
	for i in 3:
		var marker := Part2.root.get_node("FrameB").get_node("BeamNode%d" % (i + 1)) as Node3D
		var beam := AbductionBeam.new()
		add_child(beam)
		beam.global_position = Vector3(marker.global_position.x, 0, 0)
		beam.setup(p, marker.global_position)
		beam.set_vulnerable(false)
		nodes.append(beam)
	# A readable, edge-on transport saucer (nine simple meshes, no huge mothership).
	saucer = Node3D.new()
	saucer.position = Vector3(1850, 10.5, -1.0)
	add_child(saucer)
	var sk := Part2Kit.new(saucer)
	sk.cyl(Vector3.ZERO, 5.3, 0.65, Color("526979"), false)
	var dome := sk.cyl(Vector3(0, 0.7, 0), 2.7, 1.1, Color("88aaa9"), false)
	(dome.mesh as CylinderMesh).top_radius = 1.2
	sk.cyl(Vector3(0, -0.45, 0), 2, 0.22, Color("81ffe0"), false, Color("50e8d5"), 1.5)
	for x in [-4, -2, 0, 2, 4]:
		sk.box(Vector3(x, 0, 4.1), Vector3(0.5, 0.14, 0.15), Color("b6ffde"), Color("72ffd8"), 1.5)
	Art.merge_static(saucer, [])
	_hull = Hull.new()
	_hull.collision_layer = 4
	_hull.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(10.6, 2.0, 3.5)
	cs.shape = shape
	_hull.add_child(cs)
	saucer.add_child(_hull)
	# Cage is scenery, with no layer-4 target on cows or bars.
	gate = Node3D.new()
	gate.position = Vector3(1850, 0, -3.0)
	add_child(gate)
	var gk := Part2Kit.new(gate)
	for x in range(-5, 6):
		gk.cyl(Vector3(x, 1.8, 0), 0.045, 3.6, Color("adb9a9"), false)
	for y in [0.2, 3.6]:
		gk.box(Vector3(0, y, 0), Vector3(10.6, 0.12, 0.12), Color("adb9a9"))
	Art.merge_static(gate, [])
	for i in 3:
		var cow := k.prop("cow2" if i == 1 else "cow", Vector3(1847 + i * 3, 0, -4.6), 0.9, 0, false)
		if cow:
			Art.merge_static(cow, [])
			cows.append(cow)
	k.label("POSLEDNÍ SVOZ\nZnič zářící uzel. Ostatní chrání štít.", Vector3(1840, 4.2, -1), 58, 0.004, Color("c0ffdf"))
	# Real cover in the hero's firing plane, with two approaches per node.
	for x in [1841, 1858, 1872, 1888, 1902, 1918]:
		k.box(Vector3(x, 0.55, 1.5), Vector3(3, 1.1, 0.8), Color("a3aaa0"))
		k.solid(Vector3(x, 0.55, 1.5), Vector3(3, 1.1, 0.8))
		var span := Vector2(Part2.world_x(x - 1.5), Part2.world_x(x + 1.5))      # Game.covers are in world x
		if not Game.covers.has(span):
			Game.covers.append(span)
			_covers.append(span)

func _physics_process(delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or player.dead:
		return
	advance(delta)

func advance(delta: float) -> void:
	match state:
		State.WAIT:
			if Part2.route_x(player.global_position.x) >= TRIGGER_X and not director.is_fighting() and _alive() == 0:
				start()
		State.REVEAL:
			_timer -= delta
			if _timer <= 0:
				_begin_stage(0)
		State.FIGHT:
			_timer -= delta
			if not _queue.is_empty() and _timer <= 0 and _alive() < ENEMY_CAP:
				_spawn_next()
			if nodes[stage].hp <= 0 and _queue.is_empty() and _alive() == 0:
				if stage == 2:
					rescue()
				else:
					state = State.PAUSE
					_timer = 5.0
					hud.set_objective("Uzel zničen. Pět sekund klidu — přesuň se doprava.")
		State.PAUSE:
			_timer -= delta
			if _timer <= 0:
				_begin_stage(stage + 1)

func _alive() -> int:
	return get_tree().get_nodes_in_group("enemy").size()

func start() -> void:
	started.emit()
	state = State.REVEAL
	director.set_physics_process(false)
	spawner.active = false
	_timer = 11.0
	camera.distance = 21.0
	hud.set_objective("Poslední svoz: tři krávy stoupají! Znič napájecí uzly.")
	Game.say("Boženka: Já to říkám od jara!", 4)
	# Live abduction has no failure timer. The cows remain recoverable forever.
	_cow_tween = create_tween().set_parallel(true)
	for cow in cows:
		_cow_tween.tween_property(cow, "position:y", 2.8, 7).set_trans(Tween.TRANS_SINE)
	nodes[0].start()

func _begin_stage(index: int) -> void:
	stage = index
	state = State.FIGHT
	_queue = WAVES[index].duplicate()
	_timer = 0.7
	for i in nodes.size():
		nodes[i].set_vulnerable(i == stage)
	nodes[stage].start()
	hud.set_objective("Poslední svoz: uzel %d/3 — tři zásahy. Vyčisti doprovod." % (stage + 1))
	Game.say("Doprovod přilétá zprava i zleva!", 2.5)
	_reveal_tween = create_tween()
	_reveal_tween.tween_property(saucer, "position:x", nodes[stage].position.x, 1.2)
	# Within each stage the next ground target is sampled in REST only.
	nodes[stage].phase_changed.connect(_beam_phase.bind(nodes[stage]))

func _beam_phase(phase: int, beam: AbductionBeam) -> void:
	if phase == AbductionBeam.Phase.WARNING:
		if _reveal_tween:
			_reveal_tween.kill()
		_reveal_tween = create_tween()
		_reveal_tween.tween_property(saucer, "position:x", beam.position.x, AbductionBeam.WARNING_TIME)
	if phase == AbductionBeam.Phase.REST:
		beam.target_x = clampf(player.global_position.x, beam.node_visual.global_position.x - 10, beam.node_visual.global_position.x + 10)

func _spawn_next() -> void:
	var kind: String = _queue.front()
	var side := 1.0 if spawned_kinds.size() % 2 == 0 else -1.0
	var cx: float = spawner.camera.global_position.x
	var before := spawner._spawned
	spawner._spawn_at(kind, cx + side * (spawner._half_w() + 3.5))
	if spawner._spawned == before:
		spawner._spawn_at(kind, cx - side * (spawner._half_w() + 3.5))
	if spawner._spawned > before:
		spawned_kinds.append(kind)
		_queue.pop_front()
	_timer = 0.9 # retry a blocked/off-floor spawn; never silently lose a reinforcement

func rescue() -> void:
	state = State.RESCUE
	if _cow_tween:
		_cow_tween.kill()
	for beam in nodes:
		if beam.hp > 0:
			beam.shutdown()
	_hull.set_deferred("collision_layer", 0)
	player.invulnerable = true
	camera.focus_active = true
	camera.focus_pos = Vector2(Part2.world_x(1850.0), 4.3)
	camera.focus_dist = 22
	var tw := create_tween()
	var distant_ship := Part2.root.get_node_or_null("FrameB/JzdDistantShip") as Node3D
	if distant_ship:
		distant_ship.visible = true
		distant_ship.position.y = -3.0
		create_tween().tween_property(distant_ship, "position:y", 0.0, 7.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(gate, "position:y", 4.5, 1.5)
	for cow in cows:
		tw.parallel().tween_property(cow, "position:y", 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		rescued = cows.size()
		Game.say("Kája: Oni je… odvážejí.", 3.4))
	for i in cows.size():
		tw.parallel().tween_property(cows[i], "position", Vector3(1824 - i * 2, 0, -1.8 - i * 0.7), 5.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(saucer, "position", Vector3(1880, 40, -48), 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_departure_signal()
		Game.say("Boženka: Tři? Ráno jich bylo osmdesát.\nKája: Krávy unášejí mimozemšťané.", 4.0))
	tw.tween_interval(4.2)
	tw.tween_callback(func(): Game.say("Boženka: No jo, ale proč zrovna krávy?", 3.0))
	tw.tween_interval(3.0)
	tw.tween_callback(_finish)

func _departure_signal() -> void:
	Sfx.play("p2_signal", -13, 1.0, 0)
	# Odpovědi ze tří míst nad dvorem. Hlasitost je pod střelbou i titulky.
	for i in 3:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = preload("res://assets/audio/p2_moo.wav")
		voice.position = Vector3(1830 + i * 24, 12 + i * 3, -17)
		voice.volume_db = -9.0
		voice.unit_size = 35.0
		voice.max_distance = 160.0
		voice.pitch_scale = 0.86 + i * 0.12
		add_child(voice)
		voice.finished.connect(voice.queue_free)
		var cue := create_tween()
		cue.tween_interval(0.65 + i * 0.7)
		cue.tween_callback(voice.play)

func _finish() -> void:
	state = State.DONE
	camera.focus_active = false
	# Record the eyewitness evidence only after the actual rescue.
	if not "d5" in evidence.found:
		for clue in evidence._clues:
			if clue.id == "d5":
				evidence._collect(clue)
	Game.set_state(Game.State.WIN)
	Sfx.play("win", -8)
	# Covers the generic part-one win screen without changing shared Hud.
	var count := evidence.found.size()
	hud.card_in("2. část – KONEC", "Krávy nalezeny. Většina mimo katastr.",
		"Zachráněny 3 krávy. TAJNÉ – MLÉKO: %d/5\nKája: Krávy unášejí mimozemšťané.\n\n%s\n\nProč zrovna krávy?\nPokračování příště.  ·  Enter – hrát znovu" % [count, report_for_count(count)], 0.9, 7.0)

static func report_for_count(count: int) -> String:
	if count <= 2:
		return "Zpráva ÚV: Dobytek vyslán na zahraniční stáž. Plán splněn."
	if count < 5:
		return "Zpráva ÚV: Zaznamenán mimořádný pohyb dobytka směrem vzhůru.\nPříčina vyšetřována."
	return "Zpráva ÚV: Dobytek odvezen mimozemskou technikou.\nPředseda: Tohle nemůžeme zapsat.  Tajemník: Pak ji upravíme.\nZapisovatelka: …Už jsem to napsala.\nKája: Příště jedu za stádem."

func _exit_tree() -> void:
	for span in _covers:
		Game.covers.erase(span)
