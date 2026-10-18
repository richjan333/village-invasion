class_name Story
extends Node
# The opening: a title card, then the phone rings in the dark house - uncle Milan wakes Kája and sends him to the window. He looks out, searches
# the house (three floors) for grandad's flintlock, leaves through the front door onto the street and Milan runs past once more.

signal gun_found
signal door_opened
signal finished

const YAW_TO_CAMERA := -90.0     # model yaw (degrees) that makes the hero face the camera (+X maps to +Z; +90 = back to the camera, walking into the scene)
const NEED := 4        # searched spots before the loft ladder unfolds
const LOFT := ["skis", "mannequin", "bike", "carpet", "trunk"]

const PROMPTS := {
	"window": "Podívat se z okna", "stairs_up": "Jít nahoru", "stairs_down": "Jít dolů",
	"bed": "Prohlédnout postel", "wardrobe": "Prohledat skříň", "amp": "Prozkoumat kombo", "desk": "Prohledat stůl",
	"fridge": "Otevřít lednici", "kitchen": "Prohledat linku", "sofa": "Prohledat gauč",
	"wallunit": "Prohledat sektor", "sofa_cs": "Prohledat sedačku", "bunkbed": "Prohledat palandu",
	"kidsdesk": "Prohledat stůl", "coatrack": "Prohledat kabáty", "phone": "Prozkoumat telefon",
	"skis": "Prohlédnout lyže", "mannequin": "Prohlédnout pannu", "bike": "Prohlédnout kolo", "carpet": "Prohlédnout koberec",
	"trunk": "Otevřít truhlu", "hatch_up": "Vylézt na půdu", "hatch_down": "Slézt dolů",
	"radio": "Zapnout rádio", "television": "Zapnout televizor", "calendar": "Prohlédnout kalendář",
}

const JOKES := {
	"bed": "Pod postelí jen prach, ponožky z Tatranu a rozečtený Čtyřlístek. Flinta nikde.",
	"wardrobe": "Skříň? Pár manšestráků a svetr od babičky. Flinta by tu udusila.",
	"amp": "Kombo Tesla. Slyšel jsem o zpětné vazbě, ale brokovnice v tom fakt není.",
	"desk": "Pájka, tranzistor a cínová pára. Prach tu je, ale střelný ne.",
	"fridge": "V lednici lahváč, salám a půlka okurky. Flinta by se tam ani se salámem nevešla.",
	"kitchen": "Mouka, krupice, Vegeta. Dědovu brokovnici by Vegeta nenasolila.",
	"sofa": "Mezi polštáři drobky, mince a pivní tácek. Ani náznak střelného prachu.",
	"wallunit": "Sektorový nábytek! Křišťálové skleničky na zlatou svatbu a Rudé právo. Flinta ani náhodou.",
	"sofa_cs": "Gauč se zlatým prošíváním. Za polštářem kuřecí kost. Brokovnice? Ne.",
	"bunkbed": "Palanda: plyšový Míša a hokejky. Brokovnice by mě vyděsila víc než strašidla.",
	"kidsdesk": "Merkur a rozestavěný jeřáb. Žádný dědův arzenál.",
	"coatrack": "Kabáty a čepice. Z kapsy vypadla jen zmuchlaná jízdenka MHD.",
	"phone": "Telefon na dvojlince, paní Nováková zase drží linku. Flinta tu není.",
	"skis": "Dřevěné lyže Sofia. Na vetřelce nic, na úprk ze Spartakiády tak akorát.",
	"mannequin": "Krejčovská panna. Chvíli jsem se jí lekl. Brokovnici nedrží.",
	"bike": "Favorit s košíkem. Na brokovnici moc úzký, na ujíždění před roboty ideální.",
	"carpet": "Smotaný koberec. Jen koberec. Až příliš koberec.",
}

var level: Level
var player: Player
var cam: Camera3D
var hud: Hud
var stage := "ring"       # ring (the phone rings), wake (look out of the window), search, gun, exit, done
var _ring_light: OmniLight3D
var searched := {}
var looked := false
var _busy := false

func setup(l: Level, p: Player, c: Camera3D, h: Hud) -> void:
	level = l
	player = p
	cam = c
	hud = h
	for id in PROMPTS:
		for it in level.interactables:
			if it.id == id:
				(it.label as Label3D).text = "[E] " + PROMPTS[id]
				(it.label as Label3D).font_size = 42
				(it.label as Label3D).pixel_size = 0.0048

func skip() -> void:
	stage = "done"
	level.clear_interactables(["home"])
	level.door_pivot.rotation_degrees.y = 80.0
	level.milan.visible = false
	_forget_milan()
	level.swap_to_exterior(false)
	finished.emit()

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

# ------------------------------------------------------------------ opening

func begin() -> void:
	player.locked = true
	player.set_gun(false)
	player.set_lying(true)
	level.set_void(true)
	level.siren_light.light_energy = 0.0      # the siren is not wailing yet: the first sound of the game is the telephone
	hud.show_hint("", 0.1)
	stage = "ring"
	await hud.card_in("Lhota", "11. května 1984, 6:47", "Kája ještě spí. Z rádia hlásí cvičný poplach. Nad vesnicí se ale snáší stříbrné talíře a strejda Milan to pochopil jako první.", 0.8, 3.6)
	Sfx.start_loop("phone", -3.0)
	_start_ring_light()
	hud.card_out(1.2)
	await _wait(3.2)
	Game.say("KÁJA: Mmmh… kdo to u všech všudy zvoní v šest ráno…", 2.8)
	await _wait(3.0)
	player.stand_up(0.7)
	var tw := create_tween()
	tw.tween_property(player, "position", Vector3(-10.6, 0.05, 0), 0.7)
	await tw.finished
	player.locked = false
	hud.show_hint("A/D – chůze   MEZERNÍK – skok   E – použít", 7.0)
	hud.set_objective("Zvedni telefon v chodbě nahoře (E)")
	_set_phone_prompt("Zvednout telefon")

# a warm light pulsing on the phone table in time with the bell, so the way to the ringing phone can be found in the dark
func _start_ring_light() -> void:
	_ring_light = OmniLight3D.new()
	_ring_light.position = Vector3(-0.95, Level.F2 + 1.2, 0.7)
	_ring_light.light_color = Color(1.0, 0.75, 0.4)
	_ring_light.omni_range = 4.5
	_ring_light.light_energy = 0.0
	level.add_child(_ring_light)
	var tw := _ring_light.create_tween().set_loops()
	tw.tween_property(_ring_light, "light_energy", 2.2, 0.08)
	tw.tween_interval(1.34)
	tw.tween_property(_ring_light, "light_energy", 0.0, 0.08)
	tw.tween_interval(2.1)

func _set_phone_prompt(text: String) -> void:
	for it in level.interactables:
		if it.id == "phone":
			(it.label as Label3D).text = "[E] " + text

# Kája picks up: uncle Milan on the party line sends him to the kitchen window; the siren swells under the call.
func _answer_phone() -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.stop_loop("phone")
	if is_instance_valid(_ring_light):
		_ring_light.queue_free()
	Sfx.play("pickup", -6.0, 1.5)
	hud.set_objective("")
	stage = "wake"
	Game.say("KÁJA: Haló…? Kdo se opovažuje budit pracujícího člověka?", 3.0)
	await _wait(3.2)
	Game.say("STRÝC MILAN (telefon): Kájo! Konečně! Už deset minut ti to zvoním! Vstávej a podívej se z okna!", 4.2)
	Sfx.start_loop("siren", -30.0)
	create_tween().tween_method(func(v: float): Sfx.set_loop_volume("siren", v), -30.0, -12.0, 6.0)
	await _wait(4.4)
	Game.say("KÁJA: Z okna? Strejdo, vždyť je teprve čtvrt na sedm…", 3.0)
	await _wait(3.2)
	Game.say("PANÍ NOVÁKOVÁ (na lince): Pane Milane, neblázněte, v rádiu říkali cvičný poplach.", 3.6)
	await _wait(3.8)
	Game.say("STRÝC MILAN (telefon): Paní Nováková, odložte to! Kájo, běž do kuchyně a koukni z okna! Něco je nad vesnicí! Honem!", 4.6)
	await _wait(4.8)
	Sfx.play("pickup", -6.0, 0.8)
	create_tween().tween_property(level.siren_light, "light_energy", 1.1, 2.0)
	Game.say("Rozhlas: Občané, zachovejte klid! Toto není cvičení.", 3.4)
	await _wait(3.4)
	Game.say("KÁJA: Tak to cvičení není… Musím se podívat z okna v kuchyni.", 3.2)
	hud.set_objective("Podívej se z okna v kuchyni (E)")
	_set_phone_prompt(PROMPTS["phone"])
	player.locked = false

# ------------------------------------------------------------------ [E]

func _process(_delta: float) -> void:
	if stage == "gun" and not player.locked and not player.dead and player.global_position.y < 1.0 and player.global_position.x > -1.9:
		_exit_house()

func interact(it: Dictionary) -> void:
	if it.is_empty() or _busy or player.locked:
		return
	if stage == "ring" and not (it.id in ["phone", "stairs_up", "stairs_down"]):
		Game.say("KÁJA: Nejdřív zvednu ten telefon, jinak nepřestane…", 2.6)
		return
	_busy = true
	match it.id:
		"radio": await _home_detail("KÁJA: Hlášení skončilo. Aspoň na chvíli je klid.", true)
		"television": await _home_detail("KÁJA: Zkouška vysílání. Obraz nikde.")
		"calendar": await _home_detail("KÁJA: Jedenáctého května. A já mám dneska jít na praxi…")
		"window": await _look_out()
		"phone":
			if stage == "ring":
				await _answer_phone()
			else:
				await _search(it.id)
		"stairs_up": await _climb(Vector3(-0.9, Level.F2 + 0.05, 0), -1)
		"stairs_down": await _climb(Vector3(-1.2, 0.05, 0), 1)
		"hatch_up": await _climb(Vector3(-1.5, Level.F3 + 0.05, 0), 1, 2.0)
		"hatch_down": await _climb(Vector3(-1.5, Level.F2 + 0.05, 0), -1, 2.0)
		"trunk": await _open_trunk()
		"home": await _enter_home(it)
		_: await _search(it.id)
	_busy = false

func _home_detail(line: String, quiet_siren := false) -> void:
	player.locked = true
	if quiet_siren:
		Sfx.stop_loop("siren")
		level.siren_light.light_energy = 0.0
	Game.say(line, 2.8)
	await _wait(2.8)
	player.locked = false

func _climb(to: Vector3, face: int, dur := 1.6) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	player.facing = face
	player.script_speed = 3.0
	var tw := create_tween()
	if maxf(player.position.y, to.y) < Level.F3 - 0.3 and maxf(player.position.y, to.y) > Level.F2 - 0.2:
		var route := [Vector3(-0.9, 0.05, -0.95), Vector3(-3.9, Level.F2 / 2.0 + 0.05, -0.95), Vector3(-3.9, Level.F2 / 2.0 + 0.05, 0.3), Vector3(-0.9, Level.F2 + 0.05, 0.3)]
		if face > 0:
			route.reverse()
		for point in route:
			tw.tween_property(player, "global_position", point, dur * 0.45)
		tw.tween_property(player, "global_position", to, 0.25)
	else:
		tw.tween_property(player, "global_position", to, dur).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.script_speed = 0.0
	player.velocity = Vector3.ZERO
	player.locked = false

func _look_out() -> void:
	player.locked = true
	await hud.show_window_view(8.0)
	player.locked = false
	if looked:
		return
	looked = true
	stage = "search"
	Game.say("KÁJA: Takhle teda ne! Žádní imperialističtí zřízenci nebudou útočit na NÁS!", 4.4)
	_after_look()

func _after_look() -> void:
	await _wait(4.6)
	hud.show_hint("Najdi flintu – prohledej dům (E). Nezapomeň na schody nahoru.", 7.0)
	_update_objective()

func _update_objective() -> void:
	if stage != "search":
		return
	if level.ladder.visible:
		hud.set_objective("Vylez po žebříku na půdu – dědova truhla")
	else:
		hud.set_objective("Najdi dědovu flintu – prohledáno %d/%d" % [mini(searched.size(), NEED), NEED])

func _search(id: String) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("rummage", -4.0)
	await _wait(0.9)
	player.locked = false
	var line: String = JOKES.get(id, "Tady flinta není.")
	Game.say("KÁJA: " + line, 4.2)
	if stage == "search" and not (id in LOFT) and not searched.has(id):
		searched[id] = true
		_update_objective()
		if searched.size() >= NEED and not level.ladder.visible:
			_unfold_ladder()

func _unfold_ladder() -> void:
	await _wait(4.4)
	if level.ladder.visible:
		return
	Game.say("KÁJA: Zbývá už jen půda. Děda tam vždycky něco schovával!", 3.6)
	level.ladder.visible = true
	Sfx.play("door", -6.0, 1.2)
	level.add_interactable("hatch_up", -1.5, Level.F2, 0.6)
	level.add_interactable("hatch_down", -1.5, Level.F3, 0.6)
	_set_prompt("hatch_up")
	_set_prompt("hatch_down")
	_update_objective()

func _set_prompt(id: String) -> void:
	for it in level.interactables:
		if it.id == id:
			(it.label as Label3D).text = "[E] " + PROMPTS[id]
			(it.label as Label3D).font_size = 42
			(it.label as Label3D).pixel_size = 0.0048

func _open_trunk() -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("door", -4.0, 1.3)
	var tw := create_tween()
	tw.tween_property(level.trunk_lid, "rotation_degrees:x", -105.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	level.gun_node.position = level.gun_pos
	level.gun_node.visible = true
	await _wait(0.9)
	Sfx.play("pickup")
	level.gun_node.visible = false
	level.remove_interactable("trunk")
	stage = "gun"
	gun_found.emit()
	Game.say("KÁJA: Dědova brokovnice! Snad ji děda dobře vyčistil…", 4.2)
	player.locked = false
	level.clear_interactables(["home", "stairs_up", "stairs_down", "hatch_down"])
	hud.set_objective("Vyraz ven – dolů a ke dveřím")

# ------------------------------------------------------------------ leaving the house, uncle Milan

func _exit_house() -> void:
	stage = "exit"
	player.locked = true
	player.velocity = Vector3.ZERO
	player.facing = 1
	hud.set_objective("")
	cam.focus_active = true
	cam.focus_pos = Vector2(0.4, 1.5)
	cam.focus_dist = 10.5
	await _wait(0.5)
	door_opened.emit()
	Sfx.play("door")
	var tw := create_tween()
	tw.tween_property(level.door_pivot, "rotation_degrees:y", 80.0, 1.1).set_trans(Tween.TRANS_SINE)
	await tw.finished
	# Kája walks out of the open door into the dusk: as he steps over the threshold the picture goes black, the cutaway house turns into its plain facade and the street fades up ...
	player.script_speed = 3.0
	player.facing = 1
	player.set_yaw(0.0)
	var outside := create_tween()
	outside.tween_property(player, "global_position", Vector3(2.4, 0.05, 0.0), 1.7)
	await _wait(0.9)
	await hud.fade_black(1.0, 0.45)
	level.set_void(false)
	level.swap_to_exterior(false)      # under the black the cutaway becomes the ordinary facade, so the street never shows the inside of the house
	Sfx.play_at("npc_shot", 16.0, -3.0)
	await hud.fade_black(0.0, 0.9)
	if outside.is_running():
		await outside.finished
	player.script_speed = 0.0
	await _wait(0.5)
	# ... and uncle Milan, who has already phoned, runs by once more; the talk plays out on the street, close up. There is no cut afterwards: Kája walks on.
	var talk := MilanScene.new()
	add_child(talk)
	await talk.play(player, cam, level)
	_forget_milan()
	cam.focus_active = false
	await _wait(0.4)
	player.locked = false
	stage = "done"
	finished.emit()

func _forget_milan() -> void:
	if level.milan and is_instance_valid(level.milan):
		level.milan.queue_free()

# ------------------------------------------------------------------ family houses: rest for five seconds and heal

const HEAL_LINES := [
	"Tak pojď, Kájo, nalijeme na to peroxid a bude to dobrý.",
	"Sedni si, hochu, uvařím ti čaj s rumem.",
	"Ukaž to koleno… panebože, na to dáme Alpu!",
	"Strejda má slivovici. Na dezinfekci, samozřejmě.",
	"Namažu ti to heřmánkem a bude to jako nové.",
	"Ještě že mám doma ten obvaz od Červeného kříže.",
	"Neboj, tohle spraví jód a hodina klidu.",
	"Pojď dál, venku to stejně nikam neuteče… skoro.",
	"Chvilku odpočiň, Kájo, tady tě nikdo nenajde.",
	"Teta ti ohřála řízky. Najez se a jedeš dál.",
]

func _enter_home(it: Dictionary) -> void:
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("door", -4.0)
	Game.resting = true
	player.set_inside(true)
	level.remove_interactable_at(it)
	Game.say("SOUSEDKA: " + HEAL_LINES[randi() % HEAL_LINES.size()], 4.6)
	var need := Player.MAX_HEALTH - player.health
	var heal := create_tween()
	for i in 10:
		heal.tween_interval(0.5)
		heal.tween_callback(func(): player.heal(ceili(need / 10.0)))
	await hud.show_rest(5)
	player.heal(Player.MAX_HEALTH)
	Sfx.play("door", -6.0, 1.2)
	Game.resting = false
	player.set_inside(false)
	player.locked = false
	Game.say("KÁJA: Uf, to zabralo. Jdeme dál!", 2.6)
