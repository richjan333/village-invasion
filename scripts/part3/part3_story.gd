class_name Part3Story
extends Node
# Part 3 "Čmelák" on foot (docs/DESIGN_part3_talir.md §3.1–3.4): the talk with aunt Boženka after the last collection, one minute on the
# Zetor until it sinks in the mud, the forest and the fields on foot, the airfield, the control tower with the operator who guards the top,
# the drawer with the hangar key, the hangar and boarding the Čmelák. The flight itself is its own scene (scenes/part3_flight.tscn).
# The route is the part-2 route continued (Part2.ZONES zetor, les3, pole3, letiste); fights come from those zones through Part2Director.

signal boarded

const ZETOR_X := 1956.0       # the Zetor waits just outside the farm's back gate
const FLIGHT_SCENE := "res://scenes/part3_flight.tscn"
# Places for --start= / F5 (route x on the ground; "vez" and "hangar" are in front of the tower's doorway and in front of the hangar).
const SPOTS := {"bozenka": 1820.0, "zetor": 1952.0, "les3": 2244.0, "pole3": 2424.0, "letiste": 2594.0, "vez": 2646.0, "hangar": 2726.0}

var main: Node
var player: Player
var hud: Hud
var cam: Camera3D
var level: Level
var director: Part2Director
var checkpoints: Part2Checkpoints
var zetor: ZetorRide
var dogs: P3Dogs
var operator: StageActor
var operator_fire: StageShooter
var talked := false            # the operator has let Kája through
var has_key := false
var hangar_open := false
var warning_shots := 0
var stay_in_scene := false     # tests: boarding does not switch to the flight scene
var _warn_t := 2.0
var _aiming := false
var _busy := false

func setup(m: Node) -> void:
	name = "Part3Story"
	main = m
	player = m.player
	hud = m.hud
	cam = m.cam
	level = m.level
	director = m.director
	checkpoints = m.checkpoints

# Opens the road behind the farm and starts part 3 at `spot` (see SPOTS). "bozenka" plays the talk first.
func begin(spot := "bozenka") -> void:
	Game.part3 = true
	Part2.part3_open = true
	Part2.set_frame_b(true)
	cam.turn_finished = true
	var finale = main.get_node_or_null("Part2Setpieces")
	var continuing: bool = spot == "bozenka" and finale != null and finale.finale != null and finale.finale.state == JzdFinale.State.DONE
	_close_finale(spot != "bozenka")
	if Game.state != Game.State.PLAY:
		Game.set_state(Game.State.PLAY)
	hud.card_out(0.6)
	player.dead = false
	player.locked = false
	player.invulnerable = false
	player.heal(Player.MAX_HEALTH)
	player.equip_weapon("e58")
	cam.focus_active = false
	cam.distance = 15.0
	director.set_physics_process(spot != "bozenka")
	main.spawner.active = false
	_make_operator()
	_make_zetor(spot)
	if spot == "bozenka" and dogs == null:
		dogs = P3Dogs.new()
		Part2.root.get_node("FrameB").add_child(dogs)
	if not has_key:
		level.add_interactable("p3_hangar", Part2.world_x(ZoneLetiste.HANGAR_DOOR_X), 0.0, 1.8, "Hangár")
	_make_tower_stairs()
	var x := float(SPOTS.get(spot, SPOTS.bozenka))
	if not continuing:
		player.global_position = Vector3(Part2.world_x(x), 0.05 + (ZoneLetiste.height_at(x) if spot == "vez" else 0.0), 0.0)
	player.velocity = Vector3.ZERO
	checkpoints.last_position = Vector3(Part2.world_x(maxf(x, ZETOR_X)), 0.05, 0.0)
	checkpoints.last_id = "part3"
	director.skip_to(x)      # fights behind the starting point are skipped (and stay done after a death)
	(cam as Node).call("snap")
	match spot:
		"bozenka":
			_talk_bozenka()
		"zetor":
			hud.set_objective("Nasedni na Zetor (E) a jeď k letišti za lesem.")
		"les3", "pole3", "letiste":
			hud.set_objective("Pěšky přes les a pole k letišti JZD.")
		"vez":
			hud.set_objective("Vylez na řídicí věž. Operátor ví, kde jsou klíče od hangáru.")
		"hangar":
			_give_key(false)
			hud.set_objective("Odemkni hangár (E) a nasedni do Čmeláka.")
	# Dev shots: --p3ride drives the Zetor on its own, --p3open opens the hangar right away.
	var args := OS.get_cmdline_user_args()
	if "--p3ride" in args and zetor.state == ZetorRide.State.PARKED:
		interact({"id": "p3_zetor"})
		zetor.bot_throttle = 1.0
	if "--p3open" in args and has_key:
		_open_hangar()

# The farm's finale stays as it ended; a jump past it (dev / F5) closes it so it does not start behind the hero.
func _close_finale(hide_it: bool) -> void:
	var sp := main.get_node_or_null("Part2Setpieces")
	if sp == null or sp.finale == null:
		return
	var f: JzdFinale = sp.finale
	if f.state != JzdFinale.State.DONE:
		f.state = JzdFinale.State.DONE
		f.set_physics_process(false)
		if hide_it:
			f.visible = false

# ------------------------------------------------------------------------------------------------ Boženka

func _talk_bozenka() -> void:
	_busy = true
	player.locked = true
	hud.set_cinema(true)      # a conversation, not play: no panels, no objective of the night before
	hud.set_objective("")
	player.turn_to(-1, 0.2)
	cam.focus_active = true
	cam.focus_pos = Vector2(Part2.world_x(Part2Cast.BOZENKA_AT.x + 2.7), 1.8)
	cam.focus_dist = 11.0
	await hud.card_in("3. část – Čmelák", "Po posledním svozu", "Tři krávy jsou doma. Osmdesát jich chybí.", 0.6, 3.0, 0.35)
	await hud.card_out(0.8)
	var lines := [
		["Teta Boženka: Ten talíř odvedl ostatní krávy nahoru, nad mraky. Na letišti za lesem maj Čmeláka, ten se tam vyškrábe.", 5.5],
		["Kája: Teto, já neumím lítat.", 2.4],
		["Teta Boženka: Zetor taky neumíš, a jezdíš. Stojí za zadní bránou, klíček je v zapalování.", 4.0],
	]
	for l in lines:
		Game.say(String(l[0]), float(l[1]))
		await get_tree().create_timer(float(l[1]) + 0.35).timeout
	cam.focus_active = false
	# Insert only after the conversation; the regular Part 3 encounters follow these.
	var exit_encounters := [
		{"id": "p3_exit_1", "x": 1855.0, "waves": [[["runner", 2, "R"]]], "label": "Ještě jsou na dvoře!"},
		{"id": "p3_exit_2", "x": 1892.0, "waves": [[["runner", 2, "R"], ["drone", 1, "both"]]], "label": "Další u cesty!"},
		{"id": "p3_exit_3", "x": 1930.0, "waves": [[["drone", 1, "R"], ["runner", 1, "R"]]], "label": "Pozor u brány!"},
	]
	exit_encounters.reverse()
	for enc in exit_encounters:
		if enc.id not in director.done_ids and not director._encs.any(func(e): return e.id == enc.id):
			director._encs.insert(director._next, enc)
	director.set_physics_process(true)
	player.locked = false
	_busy = false
	hud.set_cinema(false)
	hud.set_objective("Nasedni na Zetor (E) za zadní bránou dvora a jeď k letišti za lesem.")
	if dogs:
		dogs.start()

# ------------------------------------------------------------------------------------------------ Zetor

func _make_zetor(spot: String) -> void:
	if zetor:
		return
	zetor = ZetorRide.new()
	Part2.root.get_node("FrameB").add_child(zetor)
	if spot in ["bozenka", "zetor"]:
		zetor.setup(player, ZETOR_X)
		level.add_interactable("p3_zetor", Part2.world_x(ZETOR_X), 0.0, 2.2, "Nasednout na Zetor")
	else:
		zetor.setup(player, ZoneZetor.MUD_X0 + 6.5)      # already stuck where it gave up
		zetor.state = ZetorRide.State.DONE
		zetor._sink = -0.35
		zetor._suspend(0.0)
	zetor.stuck_for_good.connect(_after_mud)

func _after_mud() -> void:
	cam.distance = 15.0
	checkpoints.last_position = Vector3(Part2.world_x(zetor.position.x + 3.2), 0.05, 0.0)
	hud.set_objective("Pěšky přes les a pole k letišti JZD.")
	hud.show_hint("Zetor zůstal v bahně. Dál po svých.", 5.0)

# ------------------------------------------------------------------------------------------------ the tower

func _make_operator() -> void:
	if operator:
		return
	var fb := Part2.root.get_node("FrameB")
	operator = StageActor.create(fb, "uv_official_operator", Vector3(ZoneLetiste.OPERATOR_X, ZoneLetiste.CAB_Y, -0.6), 0.0, "operator")
	operator.face(-1.0)
	operator.give_rifle("carbine_e58", 1.1)
	operator_fire = StageShooter.attach(operator, {"range_x": 30.0, "range_y": 16.0, "damage": 10, "accuracy": 0.7, "interval": 2.3,
		"telegraph": 0.6, "mag": 4, "reload_time": 2.6, "reload_line": "Přebíjím! Nikdo nahoru nepůjde!"})

func _physics_process(delta: float) -> void:
	if not Game.part3 or Game.state != Game.State.PLAY or player.dead:
		return
	var x := Part2.route_x(player.global_position.x)
	# In the radio room, under the cab, the operator fires warning shots down the stairwell at anything that climbs, Kája included: crouch behind the cabinet.
	var y := player.global_position.y
	if not talked and x > ZoneLetiste.TOWER_X0 and x < ZoneLetiste.XR and y > ZoneLetiste.FLOOR_Y[2] - 0.5 and y < ZoneLetiste.CAB_Y - 0.5 and not player.locked:
		_warn_t -= delta
		if _warn_t <= 0.0 and not _aiming:
			_warning_shot()
	if not talked and not _busy and x >= ZoneLetiste.CAB_X0 and y > ZoneLetiste.CAB_Y - 0.5:
		_talk_operator()

func _warning_shot() -> void:
	_aiming = true
	operator.face(-1.0)
	var lines := ["Operátor: Stát! Ani krok!", "Operátor: Kdo tam leze?!", "Operátor: Další krok a střílím!"]
	operator.say(String(lines[randi() % lines.size()]).trim_prefix("Operátor: "), 1.6)
	operator.aim_at(player.global_position + Vector3(0, 1.2, 0))
	await get_tree().create_timer(0.9).timeout
	if not is_instance_valid(player) or talked:
		_aiming = false
		return
	var safe := player.crouching or player.in_cover
	var from := operator.global_position + Vector3(0, 1.4, 0)
	var to := player.global_position + Vector3(randf_range(-0.6, 0.6), 2.6 if safe else 1.1, 0.4)
	_tracer(from, to)
	Sfx.play("shot", -6.0, 1.1)
	if not safe:
		player.take_damage(8)
		if randf() < 0.5:
			Game.say("Kája: Nestřílejte, jsem člověk!", 1.8)
	warning_shots += 1
	_warn_t = randf_range(2.6, 3.6)
	_aiming = false

func _tracer(a: Vector3, b: Vector3) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(a.distance_to(b), 0.05, 0.05)
	m.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	m.material_override = mat
	get_tree().current_scene.add_child(m)
	m.global_position = (a + b) * 0.5
	m.look_at_from_position(m.global_position, b, Vector3.UP)
	m.rotate_object_local(Vector3.UP, PI / 2.0)
	var tw := m.create_tween()
	tw.tween_interval(0.08)
	tw.tween_callback(m.queue_free)

func _talk_operator() -> void:
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	player.turn_to(1, 0.2)
	operator.face(-1.0)
	operator.aim_at(player.global_position + Vector3(0, 1.2, 0))
	cam.focus_active = true
	cam.focus_pos = Vector2(Part2.world_x(ZoneLetiste.CAB_X0 + 5.0), ZoneLetiste.CAB_Y + 1.8)
	cam.focus_dist = 11.0
	var lines := [
		["Operátor: Ruce vzhůru! Ty jsi jeden z nich. Převlečenej.", 3.4, true],
		["Kája: Jsem Kája z vesnice. Od tety Boženky z JZD.", 3.0, false],
		["Operátor: To by řekl každej vetřelec. Občanku!", 2.8, true],
		["Kája: …Mám jenom průkaz knihovny.", 2.4, false],
		["Operátor: Hm. Fotka sedí. Vetřelci do knihovny nechoděj.", 3.2, true],
		["Kája: Potřebuju Čmeláka. Odvezli nám krávy do toho talíře nahoře.", 3.6, false],
		["Operátor: Klíče od letadla visej v hangáru na hřebíku.", 2.8, true],
		["Operátor: Klíč od hangáru je v šuplíku. A šuplík se zamyká… klíčem z hangáru.", 4.0, true],
		["Kája: To je předpis?", 1.8, false],
		["Operátor: Je to socialistická jistota. Šuplík je tamhle. Já držím věž.", 3.4, true],
	]
	for l in lines:
		Game.say(String(l[0]), float(l[1]))
		if bool(l[2]):
			operator.say(String(l[0]).trim_prefix("Operátor: "), float(l[1]))
		await get_tree().create_timer(float(l[1]) + 0.3).timeout
	operator.face(1.0)      # back to guarding the far side
	cam.focus_active = false
	player.locked = false
	talked = true
	_busy = false
	level.add_interactable("p3_drawer", Part2.world_x(ZoneLetiste.DRAWER_X), ZoneLetiste.CAB_Y, 2.0, "Rozbít šuplík")
	hud.set_objective("Rozbij šuplík (E) a vezmi klíč od hangáru.")

func _give_key(with_scene := true) -> void:
	has_key = true
	level.remove_interactable("p3_drawer")
	if with_scene:
		Sfx.play("hit", -4.0, 0.8)
		Game.add_shake(0.3)
		Game.say("Kája: Pažbou. Taky socialistická jistota.", 2.6)
		var d := ZoneLetiste.drawer
		if d:
			var tw := d.create_tween()
			tw.tween_property(d, "rotation:z", -0.08, 0.06)
			tw.tween_property(d, "rotation:z", 0.0, 0.2)
	talked = true
	_open_cab_door()
	if not hangar_open:
		level.remove_interactable("p3_hangar")
		level.add_interactable("p3_hangar", Part2.world_x(ZoneLetiste.HANGAR_DOOR_X), 0.0, 1.8, "Odemknout hangár")
	hud.set_objective("Klíč od hangáru mám. Dolů k hangáru!")

func _open_cab_door() -> void:
	pass      # the cab's side door stays shut: there is nothing outside it any more, Kája goes back down the stairs

# The flights inside the tower (ZoneLetiste.FLIGHTS) are climbed like the stairs of Kája's house: [E] at the foot, a scripted walk with the stepping gait
# into the back of the room, up the flight and out again. Aliens do not stop him: the runners of the apron run up after him (_runners_follow).
func _make_tower_stairs() -> void:
	for i in ZoneLetiste.FLIGHTS.size():
		var f: Array = ZoneLetiste.FLIGHTS[i]
		level.add_interactable("p3_up%d" % i, Part2.world_x(f[0]), f[1], 0.9, "Jít nahoru")
		level.add_interactable("p3_down%d" % i, Part2.world_x(f[2]), f[3], 0.9, "Jít dolů")

func _climb_tower(i: int, up: bool) -> void:
	if _busy or player.locked:
		return
	_busy = true
	var f: Array = ZoneLetiste.FLIGHTS[i]
	var foot := Vector3(Part2.world_x(f[0]), f[1] + 0.05, 0.0)
	var top := Vector3(Part2.world_x(f[2]), f[3] + 0.05, 0.0)
	var a := foot if up else top
	var b := top if up else foot
	var za := Vector3(a.x, a.y, ZoneLetiste.STAIR_Z)
	var zb := Vector3(b.x, b.y, ZoneLetiste.STAIR_Z)
	player.locked = true
	player.velocity = Vector3.ZERO
	player.script_speed = 3.0
	var chasers := _runners_near(a)
	await main.story._walk_route([a, za, zb, b], {2: ZoneLetiste.STEPS}, 3.6)
	player.script_speed = 0.0
	player.velocity = Vector3.ZERO
	player.locked = false
	_busy = false
	_runners_follow(chasers, a, b)

# Runners close to the foot of a flight chase Kája up (or down) it; heavies and drones stay where they are.
func _runners_near(at: Vector3) -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e and not e.dead and e.kind == "runner" and absf(e.global_position.x - at.x) < 9.0 and absf(e.global_position.y - at.y) < 2.2 and out.size() < 3:
			out.append(e)
	return out

func _runners_follow(runners: Array, from: Vector3, to: Vector3) -> void:
	var i := 0
	for e: Enemy in runners:
		if not is_instance_valid(e) or e.dead:
			continue
		get_tree().create_timer(0.6 + 0.5 * i).timeout.connect(_send_up.bind(e, from, to))
		i += 1

func _send_up(e: Enemy, from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	e.set_physics_process(false)
	e.velocity = Vector3.ZERO
	var tw := e.create_tween()
	tw.tween_property(e, "global_position", Vector3(from.x, from.y + 0.1, 0.0), 0.15)
	tw.tween_property(e, "global_position", Vector3(to.x - signf(to.x - from.x) * 0.8, to.y + 0.3, 0.0), maxf(0.9, from.distance_to(to) / 6.0))
	tw.tween_callback(func() -> void:
		if is_instance_valid(e):
			e.velocity = Vector3.ZERO
			e.set_physics_process(true))

# ------------------------------------------------------------------------------------------------ the hangar

func _open_hangar() -> void:
	hangar_open = true
	level.remove_interactable("p3_hangar")
	Sfx.play("door", -4.0, 0.6)
	Game.say("Kája: Hangár jedna. A v něm…", 2.4)
	var mid := (ZoneLetiste.HANGAR_X0 + ZoneLetiste.HANGAR_X1) * 0.5
	var w := ZoneLetiste.HANGAR_X1 - ZoneLetiste.HANGAR_X0
	for door in ZoneLetiste.hangar_doors:
		var side := signf(door.position.x - mid)
		door.create_tween().tween_property(door, "position:x", mid + side * w * 0.75 - side * 1.0, 3.0).set_trans(Tween.TRANS_SINE)
	if ZoneLetiste.lock_label:
		ZoneLetiste.lock_label.visible = false
	await get_tree().create_timer(2.6).timeout
	Game.say("Kája: …Čmelák. Žlutej jak kanárek.", 2.6)
	level.add_interactable("p3_board", Part2.world_x(ZoneLetiste.PLANE_X), 0.0, 2.4, "Nasednout do Čmeláka")
	hud.set_objective("Nasedni do Čmeláka (E).")

func _board() -> void:
	_busy = true
	level.remove_interactable("p3_board")
	player.locked = true
	player.invulnerable = true
	player.velocity = Vector3.ZERO
	main.spawner.active = false
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	Game.say("Operátor (vysílačka): Věž Čmelákovi. Povolení ke vzletu nemáte.", 3.4)
	await get_tree().create_timer(3.6).timeout
	Game.say("Operátor (vysílačka): …Ale letíte. Hodně štěstí, knihovníku.", 3.2)
	await hud.fade_black(1.0, 2.6)
	boarded.emit()
	if not stay_in_scene:
		Loading.go_to_scene(FLIGHT_SCENE, "let")

# Main forwards [E] here first; true = handled.
func interact(it: Dictionary) -> bool:
	match String(it.get("id", "")):
		"p3_zetor":
			if zetor and zetor.state == ZetorRide.State.PARKED:
				level.remove_interactable("p3_zetor")
				zetor.mount()
				hud.set_objective("Jeď k letišti. Vpravo plyn, vlevo brzda.")
				hud.show_hint("Šipka vpravo (D) = plyn, vlevo (A) = brzda. Zetor reaguje s půlvteřinovým zpožděním.", 6.0)
				cam.distance = 18.0
			return true
		"p3_drawer":
			if not has_key:
				_give_key()
			return true
		"p3_hangar":
			if not has_key:
				Game.say("Kája: Zamčeno. Klíč má prý operátor nahoře na věži.", 2.6)
			elif not hangar_open:
				_open_hangar()
			return true
		"p3_board":
			if hangar_open and not _busy:
				_board()
			return true
	var id := String(it.get("id", ""))
	if id.begins_with("p3_up") or id.begins_with("p3_down"):
		_climb_tower(int(id.right(1)), id.begins_with("p3_up"))
		return true
	return false
