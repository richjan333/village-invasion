class_name Part4Story
extends Node
# Part 4 "Talíř" (docs/DESIGN_part3_talir.md §3.7–3.10) inside the main scene: after the flight lands on the saucer's back Main starts here.
# Deck → corridors (fights through Part2Director with this part's own encounter list) → laboratory (the beam gun "Paprskomet") → the reactor tower
# (three floors, the way leads over the top: stairs climbed with [E] like the airfield's tower, runners follow, nothing spawns on the floors) → cow hall
# (a test lift, the panel that unlocks the bridge door) → bridge (the commander, Part4Boss) → the helm, which hands over to
# the landing scene (scenes/part4_landing.tscn: the saucer sets the cows down in the farm's pen; there is a temporary ending, see Part4Landing).
# The ship is built under Part4World at the route-x offset of frame B (local x = route x, 5000..5770). Dev: `--start=talir|chodba|laborator|reaktor|sklad|strojovna|mustek|pristani`.

signal landing_started

const LANDING_SCENE := "res://scenes/part4_landing.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"
# Places for --start= (route x). "pristani" skips the ship and plays the landing minigame.
const SPOTS := {"talir": 5004.0, "chodba": 5070.0, "laborator": 5156.0, "reaktor": 5304.0, "sklad": 5406.0, "strojovna": 5510.0, "mustek": 5660.0}
const ENCS := [
	{"x": 5026.0, "label": "Vetřelci hlídají palubu!", "tag": "deck", "waves": [[["runner", 2, "R"]], [["runner", 1, "R"], ["drone", 1, "R"]]]},
	{"x": 5088.0, "tag": "cor_a1", "waves": [[["runner", 2, "R"], ["drone", 1, "R"]], [["heavy", 1, "R"]]]},
	{"x": 5122.0, "tag": "cor_a2", "waves": [[["runner", 3, "both"]], [["drone", 2, "R"], ["runner", 1, "R"]]]},
	{"x": 5192.0, "label": "Poplach! Paprskomet zmizel z držáku.", "tag": "lab", "waves": [[["runner", 2, "both"], ["heavy", 1, "R"]], [["runner", 2, "R"], ["drone", 2, "R"]]]},
	{"x": 5256.0, "tag": "cor_b", "waves": [[["drone", 2, "R"], ["runner", 2, "R"]], [["heavy", 2, "R"]]]},
	{"x": 5400.0, "tag": "hall_a", "label": "Hala dobytka je hlídaná!", "waves": [[["runner", 2, "both"], ["drone", 2, "R"]], [["heavy", 1, "R"], ["runner", 2, "both"]]]},
	{"x": 5470.0, "tag": "hall_b", "waves": [[["drone", 3, "both"], ["runner", 1, "R"]]]},
	# the engine room (corridor C, 2026-11-09): three fights between the cow hall and the bridge
	{"x": 5530.0, "label": "Strojovna! Pohon je hlídaný.", "tag": "eng_a", "waves": [[["runner", 3, "both"], ["drone", 1, "R"]], [["heavy", 1, "R"], ["runner", 2, "R"]]]},
	{"x": 5578.0, "tag": "eng_b", "waves": [[["drone", 2, "both"], ["runner", 1, "R"]], [["heavy", 1, "R"], ["drone", 1, "R"]]]},
	{"x": 5624.0, "tag": "eng_c", "waves": [[["runner", 3, "both"], ["drone", 2, "R"]], [["heavy", 2, "R"]]]},
]

static var pending := ""      # set by the flight scene: the next Main starts part 4 at this spot
static var active := false    # part 4 is running: Part2EnvController paints the ship's light

var main: Node
var player: Player
var hud: Hud
var cam: Camera3D
var level: Level
var director: Part2Director
var checkpoints: Part2Checkpoints
var spawner: Spawner
var world: Node3D
var boss: Part4Boss
var primer: AlienPrimer      # side quest „Slabikář“: pages of the stolen primer teach the crew's script
var has_beam := false
var cow_tested := false
var hall_open := false
var airlock_open := false
var boss_started := false
var boss_done := false
var landing := false
var stay_in_scene := false      # tests: the helm does not switch the scene
var _busy := false
var _intro_seen := false
var _clock := 0.0
var _room := -1
const ROOMS := [[5000.0, "MATEŘSKÁ LOĎ – PŘISTÁVACÍ PALUBA"], [5060.0, "CHODBA A"], [5150.0, "LABORATOŘ"], [5232.0, "CHODBA B"], [5300.0, "REAKTOROVÁ VĚŽ"],
	[5400.0, "HALA DOBYTKA"], [5502.0, "STROJOVNA"], [5634.0, "CHODBA K MŮSTKU"], [5670.0, "MŮSTEK"]]

static func env_preset() -> Dictionary:
	var p := Part2EnvController.preset("letiste")
	p.merge({
		# the ship floats in a sea of clouds under the dusk sky the flight ended in (FlightLevel._dusk_tick): low orange sun, no stars, thick cloud cover
		"sun_rotation": Vector3(-24, -20, 0), "sun_color": Color("ffb27a"), "sun_energy": 0.85,
		"fill_rotation": Vector3(-20, 150, 0), "fill_color": Color("b49cff"), "fill_energy": 0.3,
		"shadow_opacity": 0.7, "ambient_light_color": Color("a39cc4"), "ambient_light_energy": 0.9,
		"fog_light_color": Color("e3a58f"), "fog_density": 0.0004,
		"top_color": Color(0.27, 0.3, 0.6), "mid_color": Color(0.82, 0.46, 0.52), "horizon_color": Color(1.0, 0.6, 0.38), "ground_color": Color(0.95, 0.66, 0.55),
		"glow_color": Color(1.0, 0.72, 0.45), "sun_disc_color": Color(1.0, 0.92, 0.78), "sun_amount": 0.8, "sun_direction": Vector3(0.5, 0.1, -1.0),
		"night_amount": 0.0, "star_amount": 0.0,
		"cloud_amount": 0.9, "hill_amount": 0.0, "glow_intensity": 0.3,
	}, true)
	return p

func setup(m: Node) -> void:
	name = "Part4Story"
	main = m
	player = m.player
	hud = m.hud
	cam = m.cam
	level = m.level
	director = m.director
	checkpoints = m.checkpoints
	spawner = m.spawner

# Opens the ship and starts part 4 at `spot` (see SPOTS). "talir" plays the arrival first.
func begin(spot := "talir") -> void:
	print("PART4 begin at ", spot)
	active = true
	Game.part3 = true
	Part2.part3_open = true
	Part2.set_frame_b(true)
	cam.turn_finished = true
	if Game.state != Game.State.PLAY:
		Game.set_state(Game.State.PLAY)
	hud.card_out(0.6)
	_close_finale()
	_build_world()
	if main.evidence != null and is_instance_valid(main.evidence._folder):
		main.evidence._folder.visible = false      # the clue folder belongs to the road
	if is_instance_valid(Part2.root):
		Part2.root.visible = false      # the farm and the road are far behind: no need to draw them
	Game.level_min_x = Part2.world_x(Part4Build.X0) - 1.0
	Game.level_max_x = Part2.world_x(Part4Build.X1) + 1.0
	player.dead = false
	player.locked = false
	player.invulnerable = false
	player.heal(Player.MAX_HEALTH)
	player.equip_weapon("e58")
	cam.focus_active = false
	cam.distance = 15.0
	main.spawner.active = false
	var x := float(SPOTS.get(spot, SPOTS.talir))
	has_beam = x > Part4Build.WEAPON_X + 6.0
	if has_beam:
		player.give_weapon("beam")
		player.switch_weapon()      # the beam gun was picked up after the carbine: the carbine stays in hand
		if "--p4beam" in OS.get_cmdline_user_args():      # dev shots: keep the beam gun in hand
			player.equip_weapon("beam")
	_setup_director(x)
	_add_interactables(x)
	if x > Part4Build.AIRLOCK_X:
		airlock_open = true
		Part4Build.set_door(Part4Build.airlock_doors, Part4Build.airlock_solid, true, false)
	player.global_position = Vector3(Part2.world_x(x), 0.05, 0.0)
	player.velocity = Vector3.ZERO
	checkpoints.last_position = player.global_position
	checkpoints.last_id = "part4"
	cam.call("snap")
	if not checkpoints.revived.is_connected(_on_revived):
		checkpoints.revived.connect(_on_revived)
	match spot:
		"talir":
			_arrival()
		"chodba":
			hud.set_objective("Probij se lodí ke skladu krav.")
		"laborator":
			hud.set_objective("V laboratoři je zbraň z lodi. Vezmi si ji (E).")
		"reaktor":
			hud.set_objective("Reaktorová věž: dole je to zapečetěné, cesta vede přes patra (E u schodů).")
		"sklad":
			hud.set_objective("Najdi cestu z haly krav na můstek.")
		"strojovna":
			_open_hall(false)
			hud.set_objective("Strojovna: prostřílej se k můstku.")
			checkpoints.last_position = Vector3(Part2.world_x(Part4Build.HALL_X1 + 8.0), 0.05, 0.0)
		"mustek":
			_open_hall(false)
			hud.set_objective("Na můstek!")
			checkpoints.last_position = Vector3(Part2.world_x(5654.0), 0.05, 0.0)

# The farm's finale would start by itself (the hero is "past" its trigger in route x): close it like Part3Story does.
func _close_finale() -> void:
	var sp := main.get_node_or_null("Part2Setpieces")
	if sp == null or sp.finale == null:
		return
	var f: JzdFinale = sp.finale
	if f.state != JzdFinale.State.DONE:
		f.state = JzdFinale.State.DONE
		f.set_physics_process(false)
		f.visible = false

func _build_world() -> void:
	if is_instance_valid(world):
		return
	world = Node3D.new()
	world.name = "Part4World"
	world.position.x = Part2.FRAME_B_X + Part2.FIELD_EXTRA + Part2.P3_EXTRA      # route x >= 2400 is FIELD_EXTRA + P3_EXTRA metres further on (Part2.world_x)
	main.add_child(world)
	Part4Build.build(Part2Kit.new(world))
	boss = Part4Boss.new()
	world.add_child(boss)
	boss.setup(player, spawner)
	boss.defeated.connect(_boss_defeated)
	primer = AlienPrimer.new()
	world.add_child(primer)
	primer.setup(self)

func _setup_director(x: float) -> void:
	var list: Array = []
	for i in ENCS.size():
		var d: Dictionary = (ENCS[i] as Dictionary).duplicate(true)
		d["id"] = "p4_%d" % i
		d["zone"] = "talir"
		list.append(d)
	director._encs = list
	director._next = 0
	director.done_ids.clear()
	director.active = {}
	director._queue.clear()
	director._waves.clear()
	if not director.cleared.is_connected(_on_cleared):
		director.cleared.connect(_on_cleared)
	director.set_physics_process(true)
	while director._next < director._encs.size() and float(director._encs[director._next].x) < x:
		director.done_ids.append(director._encs[director._next].id)      # fights behind the starting point are skipped
		director._next += 1

func _add_interactables(x: float) -> void:
	if not has_beam:
		level.add_interactable("p4_weapon", Part2.world_x(Part4Build.WEAPON_X), 0.0, 2.2, "Vzít zbraň z vitríny")
	for i in Part4Build.HEAL_XS.size():
		level.add_interactable("p4_heal%d" % i, Part2.world_x(Part4Build.HEAL_XS[i]), 0.0, 1.6, "Ošetřovna – 3 s")
	for i in ShipTower.FLIGHTS.size():
		var f: Array = ShipTower.FLIGHTS[i]
		level.add_interactable("p4_up%d" % i, Part2.world_x(f[0]), f[1], 0.9, "Jít nahoru")
		level.add_interactable("p4_down%d" % i, Part2.world_x(f[2]), f[3], 0.9, "Jít dolů")
	primer.add_interactables(level)
	level.add_interactable("p4_cow", Part2.world_x(Part4Build.COW_PANEL_X), 0.0, 1.6, "Panel bublin")
	level.add_interactable("p4_door", Part2.world_x(Part4Build.DOOR_PANEL_X), 0.0, 1.6, "Panel můstku")
	if x > Part4Build.COW_PANEL_X + 6.0:
		cow_tested = true
		level.remove_interactable("p4_cow")

# ------------------------------------------------------------------------------------------------ the story

func _arrival() -> void:
	_busy = true
	player.locked = true
	hud.set_objective("")
	await hud.card_in("4. část – Talíř", "Hřbet mateřské lodi", "Čmelák stojí na přistávací ploše. Někde pod podlahou je osmdesát krav.", 0.6, 3.4)
	await hud.card_out(0.9)
	var lines := [
		["Kája: Tak. Dole samé mraky, nahoře večerní obloha a přede mnou vchod. Normální sobota.", 3.6],
		["Kája: Čmeláku, nikam nelétej. Vrátím se i s kravama.", 3.0],
	]
	if not AlienPrimer.page_done(0):      # a nudge towards the side quest „Slabikář“ (the book on the crate a few metres ahead)
		lines.append(["Kája: Na té bedně vpředu leží něco jako sešit. Červený… to snad není slabikář?", 3.2])
	for l in lines:
		Game.say(String(l[0]), float(l[1]))
		await get_tree().create_timer(float(l[1]) + 0.3).timeout
	player.locked = false
	_busy = false
	hud.set_objective("Probij se do lodi a najdi sklad krav.")

func _on_cleared(enc: Dictionary) -> void:
	match String(enc.get("tag", "")):
		"deck":
			hud.set_objective("Dovnitř. Někde je sklad krav.")
		"lab":
			if not has_beam:
				hud.set_objective("V laboratoři se válí zbraň z lodi. Vezmi si ji (E).")
		"cor_b":
			hud.set_objective("Reaktorová věž: dole je to zapečetěné, cesta vede přes patra (E u schodů).")
			checkpoints.last_position = Vector3(Part2.world_x(Part4Build.TOWER_X0 + 2.0), 0.05, 0.0)
		"hall_a":
			hud.set_objective("Najdi cestu z haly krav na můstek (panel na konci haly).")
			checkpoints.last_position = Vector3(Part2.world_x(Part4Build.HALL_X0 + 2.0), 0.05, 0.0)
		"eng_a":
			hud.set_objective("Pokračuj strojovnou k můstku.")
			checkpoints.last_position = Vector3(Part2.world_x(5540.0), 0.05, 0.0)
		"eng_b":
			checkpoints.last_position = Vector3(Part2.world_x(5588.0), 0.05, 0.0)
		"eng_c":
			hud.set_objective("Na můstek!")
			checkpoints.last_position = Vector3(Part2.world_x(5636.0), 0.05, 0.0)

func _open_hall(animate: bool) -> void:
	hall_open = true
	level.remove_interactable("p4_door")
	Part4Build.set_door(Part4Build.hall_doors, Part4Build.hall_solid, true, animate)
	if is_instance_valid(Part4Build.door_panel_lamp):
		Part4Build.door_panel_lamp.queue_free()
	if animate:
		Sfx.play("door", -4.0, 0.7)
		Game.say("Dveře na můstek jsou odemčené.", 2.6)
		Game.say("Kája: Tak a teď si promluvíme s tím, kdo to tu vede.", 3.0)
	hud.set_objective("Na můstek!")
	checkpoints.last_position = Vector3(Part2.world_x(Part4Build.HALL_X1 + 8.0), 0.05, 0.0)

func _weapon_pickup() -> void:
	has_beam = true
	level.remove_interactable("p4_weapon")
	Sfx.play("reload", -2.0, 0.6)
	player.give_weapon("beam")
	if is_instance_valid(Part4Build.weapon_prop):
		Part4Build.weapon_prop.visible = false
	Game.say("Kája: Nějaký vesmírný fén. Aspoň že má páčku.", 3.0)
	hud.show_hint("Paprskomet zvedne vetřelce do vzduchu a pustí ho. Q nebo kolečko myši přepíná zbraně.", 8.0)
	hud.set_objective("Pokračuj lodí ke skladu krav.")

func _heal(i: int) -> void:
	if _busy or director.is_fighting():
		Game.say("Nejdřív vyčisti okolí ošetřovny.", 2.0)
		return
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("reload", -6.0, 1.4)
	hud.show_hint("Ošetřovna lodi: štítek tvrdí, že obvaz je z lidské kůže. Kája nechce vědět, z čí.", 3.0)
	var need := Player.MAX_HEALTH - player.health
	var tw := create_tween()
	for k in 6:
		tw.tween_interval(0.5)
		tw.tween_callback(func(): player.heal(ceili(need / 6.0)))
	await tw.finished
	player.heal(Player.MAX_HEALTH)
	player.equip_weapon(player.weapon_id)
	checkpoints.last_position = Vector3(Part2.world_x(Part4Build.HEAL_XS[i]), 0.05, 0.0)
	player.locked = false
	_busy = false
	Game.say("Zdraví a zásobník doplněny. Místo uloženo.", 2.4)

func _cow_panel() -> void:
	if _busy:
		return
	if not has_beam:
		Game.say("Kája: Napřed se vrátím do laboratoře pro tu zbraň.", 2.6)
		return
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	player.turn_to(1, 0.2)
	level.remove_interactable("p4_cow")
	cam.focus_active = true
	cam.focus_pos = Vector2(Part2.world_x(Part4Build.COW_PANEL_X + 6.0), 3.0)
	cam.focus_dist = 14.0
	var lines := [
		["Kája: Osmdesát krav ve skleněných koulích. Tamta vedle žvýká.", 3.2],
		["Kája: Zkusím to paprskometem. Když ji zvednu, možná se ta bublina otevře…", 3.6],
	]
	for l in lines:
		Game.say(String(l[0]), float(l[1]))
		await get_tree().create_timer(float(l[1]) + 0.2).timeout
	var bubble := Part4Build.test_bubble
	if is_instance_valid(bubble):
		var muzzle := player.global_position + Vector3(0.9, 1.1, 0.0)
		Fx.tracer(muzzle, bubble.global_position, Color(0.35, 1.0, 0.95), 0.14, 0.5)
		Sfx.play("zap", -3.0, 0.6)
		var y0: float = bubble.position.y
		var tw := bubble.create_tween()
		tw.tween_property(bubble, "position:y", y0 + 5.5, 1.4).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(0.8)
		tw.tween_property(bubble, "position:y", y0, 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		await tw.finished
	var more := [
		["Kája: Zvedla se. A hned zase spadla. Bublina se nerozbila, dveře ven zůstaly zamčené.", 4.2],
		["Kája: Takhle je nosit nebudu. Osmdesát krav po jedné? To je na týden.", 3.4],
		["Kája: Dveře na můstek jde odemknout panelem na konci haly.", 3.4],
	]
	for l in more:
		Game.say(String(l[0]), float(l[1]))
		await get_tree().create_timer(float(l[1]) + 0.2).timeout
	cam.focus_active = false
	player.locked = false
	cow_tested = true
	_busy = false
	hud.set_objective("Odemkni panelem dveře na můstek (E u tyrkysového panelu na konci haly).")

func _door_panel() -> void:
	if _busy:
		return
	# the panel opens at once, whoever is in the hall: the doors never wait for the aliens
	Game.say("Kája: Panel odemkl dveře na můstek.", 2.4)
	_open_hall(true)

# The flights of the reactor tower, climbed like the stairs of the airfield's tower: [E] at the foot, a scripted walk into the back of the room,
# up the flight and out again. Aliens do not stop him; the runners near the foot run up (or down) after him.
func _climb_flight(i: int, up: bool) -> void:
	if _busy or player.locked:
		return
	_busy = true
	var f: Array = ShipTower.FLIGHTS[i]
	var foot := Vector3(Part2.world_x(f[0]), f[1] + 0.05, 0.0)
	var top := Vector3(Part2.world_x(f[2]), f[3] + 0.05, 0.0)
	var a := foot if up else top
	var b := top if up else foot
	var za := Vector3(a.x, a.y, ShipTower.STAIR_Z)
	var zb := Vector3(b.x, b.y, ShipTower.STAIR_Z)
	player.locked = true
	player.velocity = Vector3.ZERO
	player.script_speed = 3.0
	var chasers := _runners_near(a)
	await main.story._walk_route([a, za, zb, b], {2: ShipTower.STEPS}, 3.6)
	player.script_speed = 0.0
	player.velocity = Vector3.ZERO
	player.locked = false
	_busy = false
	for n in chasers.size():
		get_tree().create_timer(0.6 + 0.5 * n).timeout.connect(_send_runner.bind(chasers[n], a, b))

func _runners_near(at: Vector3) -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e and not e.dead and e.kind == "runner" and absf(e.global_position.x - at.x) < 9.0 and absf(e.global_position.y - at.y) < 2.2 and out.size() < 3:
			out.append(e)
	return out

func _send_runner(e: Enemy, from: Vector3, to: Vector3) -> void:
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

# ------------------------------------------------------------------------------------------------ the bridge

func _physics_process(delta: float) -> void:
	_clock += delta
	if not active or Game.state != Game.State.PLAY or player.dead:
		return
	for b in Part4Build.bubbles:
		if is_instance_valid(b) and b != Part4Build.test_bubble:
			b.position.y = float(b.get_meta("y0")) + sin(_clock * 0.9 + float(b.get_meta("phase"))) * 0.18
	if is_instance_valid(Part4Build.weapon_prop) and Part4Build.weapon_prop.visible:
		Part4Build.weapon_prop.rotation.y += delta * 1.2
	var x := Part2.route_x(player.global_position.x)
	var room := 0
	for i in ROOMS.size():
		if x >= float(ROOMS[i][0]):
			room = i
	main._zone = level.zone_at(x)      # Main must not announce the airfield's zone name over the ship's rooms
	if room != _room:
		_room = room
		Game.zone_changed.emit(String(ROOMS[room][1]))
	if not airlock_open and x >= Part4Build.AIRLOCK_X - 6.0:      # the airlock opens when Kája walks up to it, aliens or not
		airlock_open = true
		Sfx.play("door", -4.0, 0.7)
		Part4Build.set_door(Part4Build.airlock_doors, Part4Build.airlock_solid, true)
	if not boss_started and not boss_done and hall_open and x >= Part4Build.BRIDGE_X0 + 6.0 and not player.locked:
		_start_boss()

func _start_boss() -> void:
	boss_started = true
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	director.set_physics_process(false)
	Part4Build.set_door(Part4Build.bridge_doors, Part4Build.bridge_solid, false)
	Sfx.play("door", -4.0, 0.6)
	cam.focus_active = true
	cam.focus_pos = Vector2(Part2.world_x(Part4Build.BOSS_X - 12.0), 2.6)
	cam.focus_dist = 16.0
	if not _intro_seen:
		_intro_seen = true
		var lines := [
			["Velitel: Jak se opovažujete vstoupit bez formuláře B/7?", 3.2],
			["Kája: Přišel jsem pro krávy. Vrať je domů.", 2.6],
			["Velitel: Krávy jsou zapsané v evidenci této lodi. Žádost o vrácení bude vyřízena do… čtyř set let.", 4.4],
			["Kája: To nepočkám.", 1.6],
			["Velitel: Pak vás vyřídíme ihned. Razítkem.", 2.8],
		]
		if AlienScript.knows_all():      # the side quest „Slabikář“ is done: Kája can read the certificate on the wall
			lines.insert(4, ["Kája: Tady na zdi máš: „Zaměstnanec měsíce. Jediný kandidát.“ Umím číst, šéfe.", 3.6])
			lines.insert(5, ["Velitel: …Kdo vás to naučil?! To je služební písmo!", 2.8])
		for l in lines:
			Game.say(String(l[0]), float(l[1]))
			await get_tree().create_timer(float(l[1]) + 0.2).timeout
	cam.focus_active = false
	player.locked = false
	_busy = false
	director.set_physics_process(true)
	boss.start()
	hud.set_objective("Poraz velitele lodi. Až si zapne štít, použij paprskomet.")
	hud.show_hint("Velitel se kryje za stolem a zve posily. Štít zlomí jen zásah paprskometem (Q přepne zbraň).", 8.0)

func _on_revived() -> void:
	if boss_started and not boss_done:
		boss.reset_fight()
		boss_started = false
		Part4Build.set_door(Part4Build.bridge_doors, Part4Build.bridge_solid, true, false)
		director.set_physics_process(true)
		_busy = false

func _boss_defeated() -> void:
	boss_done = true
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	cam.focus_active = true
	cam.focus_pos = Vector2(Part2.world_x(boss.position.x - 3.0), 1.6)
	cam.focus_dist = 12.0
	var lines := [
		["Velitel: Vyřízeno… Jak nepříjemné.", 2.4],
		["Kája: Teď mi vysvětli, proč zrovna krávy.", 2.6],
		["Velitel: Vaše hlášení. Podle statistik jsou nejvýkonnější obyvatelé planety krávy.", 3.8],
		["Velitel: Dojnice Jarmila, plán splněn na sto čtyřicet procent.", 3.2],
		["Kája: …To jsou čísla z JZD. Těm nikdo nevěřil ani v JZD.", 3.4],
		["Velitel: My jsme je ověřit nemohli. Tak jsme unášeli elitu.", 3.2],
		["Kája: Dej mi ovládání lodi. Vracíme je domů.", 2.8],
		["Velitel: Páka vpravo… ale předem varuju. Řízení je trochu opožděné.", 3.8],
		["Kája: Jak moc?", 1.4],
		["Velitel: Jako traktor.", 1.8],
		["Kája: …Zetor. Výborně.", 2.2],
	]
	for l in lines:
		Game.say(String(l[0]), float(l[1]))
		await get_tree().create_timer(float(l[1]) + 0.2).timeout
	cam.focus_active = false
	player.locked = false
	_busy = false
	Part4Build.set_door(Part4Build.bridge_doors, Part4Build.bridge_solid, true)
	checkpoints.last_position = Vector3(Part2.world_x(Part4Build.HELM_X - 3.0), 0.05, 0.0)
	level.add_interactable("p4_helm", Part2.world_x(Part4Build.HELM_X), 0.0, 2.0, "Kormidlo")
	hud.set_objective("Sedni ke kormidlu (E) a vrať talíř s krávami do JZD.")

func _to_landing() -> void:
	if landing:
		return
	landing = true
	_busy = true
	level.remove_interactable("p4_helm")
	player.locked = true
	player.invulnerable = true
	player.velocity = Vector3.ZERO
	landing_started.emit()
	Game.say("Kája: Dobře. Plyn, brzda… a nesmí se na nic spoléhat.", 3.0)
	await get_tree().create_timer(2.2).timeout
	await hud.fade_black(1.0, 1.6)
	active = false
	if not stay_in_scene:
		Loading.go_to_scene(LANDING_SCENE, "pristani")

# Main forwards [E] here first; true = handled.
func interact(it: Dictionary) -> bool:
	var id := String(it.get("id", ""))
	if not id.begins_with("p4_"):
		return false
	if Game.state != Game.State.PLAY or player.dead or player.locked:
		return true
	match id:
		"p4_weapon":
			if not _busy:
				_weapon_pickup()
		"p4_cow":
			_cow_panel()
		"p4_door":
			_door_panel()
		"p4_helm":
			if boss_done and not _busy:
				_to_landing()
		_:
			if id.begins_with("p4_heal"):
				_heal(int(id.trim_prefix("p4_heal")))
			elif id.begins_with("p4_page"):
				primer.pick(int(id.trim_prefix("p4_page")))
			elif id.begins_with("p4_up") or id.begins_with("p4_down"):
				_climb_flight(int(id.right(1)), id.begins_with("p4_up"))
	return true
