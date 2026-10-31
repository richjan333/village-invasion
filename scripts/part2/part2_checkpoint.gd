class_name Part2Checkpoints
extends Node
# Run-local saves: evidence and completed encounters live through respawns.
signal activated(id: String)
signal revived

# "line" / "react": Kája's speech over the still picture in assets/rest/<id>.jpg
const CHECKPOINTS := [
	{"id": "estate", "x": 1148.0, "name": "v kočárkárně", "line": "KÁJA: Obvázat koleno a jedu dál. Mezi kočárky mě nikdo nehledá.", "react": "KÁJA: Drží to. Jdeme dál!"},
	{"id": "industry", "x": 1328.0, "name": "v ošetřovně", "line": "KÁJA: Jód, vata a kus gázy. Ošetřovna jak z učebnice.", "react": "KÁJA: Pálí to, ale funguje."},
	{"id": "fields", "x": 1528.0, "name": "v polní boudě", "line": "KÁJA: Termoska s čajem a lékárnička. Polní bouda je záchrana.", "react": "KÁJA: Čaj z termosky je nejlepší lék."},
	{"id": "forest", "x": 1708.0, "name": "v lesnickém přístřešku", "line": "KÁJA: Gáza na loket, hrnek čaje a chvilka klidu pod stromy.", "react": "KÁJA: Les léčí. A čaj taky."},
	{"id": "jzd", "x": 1744.0, "name": "na vrátnici", "line": "KÁJA: Obvaz na zápěstí a čaj z konvice, než půjdu dál.", "react": "KÁJA: Dobré. Vrátnice je dneska přístav."},
	{"id": "les3", "x": 2408.0, "name": "v hájovně", "line": "KÁJA: Hajný tu má lékárničku i čaj. Ráno po svozu se hodí obojí.", "react": "KÁJA: Tak. Letiště je kousek."},      # part 3: the huts are built by their zones (door at z ≈ -3)
	{"id": "pole3", "x": 2578.0, "name": "v kůlně u letiště", "line": "KÁJA: Obvaz, voda z kanystru a minutu klidu mezi pytli hnojiva.", "react": "KÁJA: Voní to tu jako postřik. Hodí se."},
	{"id": "letiste", "x": 2718.0, "name": "v dílně u hangáru", "line": "KÁJA: Mechanikova lékárnička a hrnek kafe. Pak hurá do vzduchu.", "react": "KÁJA: Tak, Čmeláku. Teď ty."},
]
var last_position := Part2.START
var last_id := "start"
var busy := false
var respawns := 0
var player: Player
var hud: Hud
var director: Part2Director
var cam: Camera3D
var level: Level
var _doors := {}      # checkpoint id -> door hinge that swings open when the hero walks in

func setup(l: Level, p: Player, h: Hud, d: Part2Director, c: Camera3D) -> void:
	name = "Part2Checkpoints"
	level = l
	player = p
	hud = h
	director = d
	cam = c
	var kit := Part2Kit.new(Part2.root)
	for cp in CHECKPOINTS:
		level.add_interactable("rest_" + cp.id, Part2.world_x(cp.x), 0.0, 1.8, "Odpočinout – 5 s")
		kit.label("ODPOČÍVADLO", Vector3(Part2.world_x(cp.x), 3.5, -1.8), 48, 0.004, Color("b5dfbe"))
		# The fields had no shelter staging; add it here without editing the zone.
		if cp.id == "fields":
			kit.box(Vector3(Part2.world_x(cp.x), 1.4, -4.4), Vector3(4.5, 2.8, 2.5), Color("655e47"))
			kit.box(Vector3(Part2.world_x(cp.x), 2.9, -4.4), Vector3(5.0, 0.2, 3), Color("414e51"))
			kit.box(Vector3(Part2.world_x(cp.x), 1.1, -3.13), Vector3(1.1, 2.2, 0.04), Color("141a1a"))      # the dark inside behind the door
			var hinge := Node3D.new()
			hinge.name = "BoudaDvere"
			hinge.position = Vector3(Part2.world_x(cp.x) - 0.55, 0, -3.1)
			Part2.root.add_child(hinge)
			Part2Kit.new(hinge).box(Vector3(0.55, 1.1, 0), Vector3(1.1, 2.2, 0.08), Color("293a3c"))
			_doors[cp.id] = hinge
			kit.box(Vector3(Part2.world_x(cp.x), 2.35, -3.0), Vector3(0.3, 0.14, 0.2), Color("ffd28a"), Color("ffc46a"), 2.0)      # a lamp over the door, so the hut reads at dusk
			kit.light(Vector3(Part2.world_x(cp.x), 2.2, -2.4), Color("ffc27a"), 1.4, 6.0)
			kit.label("POLNÍ BOUDA", Vector3(Part2.world_x(cp.x), 2.5, -3.08), 48, 0.0035)
	Game.state_changed.connect(_on_state)

func interact(it: Dictionary) -> bool:
	var id := String(it.get("id", ""))
	if not id.begins_with("rest_"):
		return false
	for cp in CHECKPOINTS:
		if id == "rest_" + cp.id:
			if busy or Game.state != Game.State.PLAY or player.dead or player.locked:
				return true
			if absf(player.global_position.x - Part2.world_x(cp.x)) > 1.8 or absf(player.global_position.y) > 0.3:
				return true
			if director.is_fighting():
				Game.say("Nejdřív vyčisti okolí odpočívadla.", 2.0)
				return true
			_rest(cp)
	return true

func _rest(cp: Dictionary) -> void:
	busy = true
	Game.resting = true
	player.locked = true
	player.velocity = Vector3.ZERO
	player.invulnerable = true
	# Freeze the director as well: walking past a trigger must not spawn a wave inside rest.
	director.set_physics_process(false)
	await _walk_in(cp)
	var need := Player.MAX_HEALTH - player.health
	var heal := create_tween()
	for i in 8:
		heal.tween_interval(0.5)
		heal.tween_callback(func(): player.heal(ceili(need / 8.0)))
	await hud.show_rest(5, cp.name, "", cp.line, player, cp.id, cp.react)
	if player.dead or Game.state != Game.State.PLAY:
		return
	player.heal(Player.MAX_HEALTH)
	player.equip_weapon(player.weapon_id)
	last_position = Vector3(Part2.world_x(cp.x), 0.05, 0)
	last_id = cp.id
	await _walk_out(cp)
	player.locked = false
	Game.resting = false
	busy = false
	director.set_physics_process(true)
	Game.say("Odpočívadlo uloženo. Zdraví i zásobník doplněny.", 2.5)
	activated.emit(last_id)

# Playtest: the rest screen used to cut in while the hero still stood on the road. Now he walks up to the door, turns his back to the camera,
# the door (the field hut has a real one) swings open and he steps in; after the rest he comes out facing the camera and turns back to the road.
const DOOR_Z := -2.75
func _walk_in(cp: Dictionary) -> void:
	var door_x := Part2.world_x(cp.x)
	var dx := door_x - player.global_position.x
	if absf(dx) > 0.05:
		player.turn_to(1 if dx > 0.0 else -1, 0.2)
		player.script_speed = 2.2
		await _tween(player, "global_position:x", door_x, absf(dx) / 2.2)
	player.turn_to(1, 0.15)
	player.script_speed = 0.0
	await _tween(player._model, "rotation:y", PI / 2.0, 0.3)      # back to the camera, facing the door
	_swing(cp, true)
	player.script_speed = 1.6
	await _tween(player, "global_position:z", DOOR_Z, 0.8)
	player.script_speed = 0.0
	player.set_inside(true)
	_swing(cp, false)
	await get_tree().create_timer(0.3).timeout

func _walk_out(cp: Dictionary) -> void:
	_swing(cp, true)
	await get_tree().create_timer(0.25).timeout
	player.set_inside(false)
	player._model.rotation.y = -PI / 2.0      # facing the camera in the doorway
	player.script_speed = 1.6
	await _tween(player, "global_position:z", 0.0, 0.75)
	player.script_speed = 0.0
	_swing(cp, false)
	await _tween(player._model, "rotation:y", 0.0, 0.3)
	player.global_position.z = 0.0

func _swing(cp: Dictionary, open: bool) -> void:
	var hinge: Node3D = _doors.get(cp.id)
	if hinge and is_instance_valid(hinge):
		create_tween().tween_property(hinge, "rotation:y", deg_to_rad(-105.0) if open else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		Sfx.play("door", -6.0, 1.15 if open else 0.95)

func _tween(obj: Object, prop: String, to: Variant, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(obj, prop, to, maxf(secs, 0.01)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func _on_state(state: int) -> void:
	if state != Game.State.LOSE or not Game.part2 or busy:
		return
	_recover()

func _recover() -> void:
	busy = true
	director.set_physics_process(false)
	await get_tree().create_timer(1.8).timeout
	# Adapter for the existing director API; keep stable IDs, discard only completed
	# entries. Any unfinished fight behind the save starts again on arrival.
	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.queue_free()
	for bolt in get_tree().get_nodes_in_group("projectile"):
		bolt.queue_free()
	director.active = {}
	director._queue.clear()
	director._waves.clear()
	director._cd = 0.0
	director._encs = director._encs.filter(func(enc): return enc.id not in director.done_ids)
	director._next = 0
	await get_tree().physics_frame
	Game.resting = false
	player.respawn(last_position)
	cam.focus_active = false
	cam.snap()
	respawns += 1
	busy = false
	Game.set_state(Game.State.PLAY)
	director.set_physics_process(true)
	revived.emit()
