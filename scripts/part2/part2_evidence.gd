class_name Part2Evidence
extends Node
# The clues of part 2: a trace stands in the world from the start (a prop with a slow pulsing light), and E examines it only once the fight around it is over.
# Examining takes about a second (a short focus, one line by Kája, one entry in the folder "ZÁPISNÍK"); nothing stops the hero for a cutscene.
# Data per zone: Zone*.evidence() -> {"id", "x", "y", "prop", "text" (folder entry), "line" (Kája), "next" (new objective)}.

signal collected(id: String, count: int)

var level: Level
var player: Player
var hud: Hud
var director: Part2Director
var cam: Camera3D
var found: Array[String] = []
var _clues: Array = []
var _layer: CanvasLayer
var _folder: Label
var _journal: Label            # the whole folder, shown while Tab is held
var _clock := 0.0
var _teased := {}              # clue id -> true once Kája has commented on it from afar
var _first_hint_done := false
var _folder_tw: Tween
var _guide: Part2Guide        # the big arrow toward the next clue while it is off screen (no reading needed)
var _next_ping := 0.0

# What the examine prompt says per clue, and what Kája notices when he first comes near it (one line, once): the oddity is pointed out
# before the player has to guess that the glowing prop is something to examine with E.
# The objective strip of part 2: the way on comes first, the clues are a bonus (each one gives ammo or health), not a duty.
static func objective(n: int) -> String:
	return "Po stopě krav k JZD  ·  stopy do zápisníku %d/3 (nepovinné)" % n

const PROMPTS := {"d1": "Prohlédnout konev", "d2": "Přečíst kontrolní list", "d3": "Prohlédnout spálený kruh"}
const TEASERS := {
	"d1": "Kája: Plná konev leží na střeše promáčknuté shora.",
	"d2": "Kája: Tady je Kubův kontrolní list odběru.",
	"d3": "Kája: Tady je spálený kruh se stopami dovnitř.",
}

func setup(l: Level, p: Player, h: Hud, d: Part2Director, c: Camera3D) -> void:
	level = l
	player = p
	hud = h
	director = d
	cam = c
	_clues = Part2.evidence()
	for c2 in _clues:
		var cl: Dictionary = c2
		level.add_interactable("clue_" + String(cl.id), Part2.world_x(float(cl.x)), float(cl.get("y", 0.0)), 1.8, String(PROMPTS.get(String(cl.id), "Prohlédnout")))
		(level.interactables.back().label as Label3D).pixel_size = 0.01      # the "[E]" prompt big enough to read from a stride away
		# a bobbing gold "?" over the oddity: seen from far away, it says "look at this" before the [E] prompt appears
		var mark := Label3D.new()
		mark.name = "ClueMark_" + String(cl.id)
		mark.text = "?"
		mark.font_size = 96
		mark.pixel_size = 0.016
		mark.outline_size = 14
		mark.modulate = Color(1.0, 0.86, 0.4)
		mark.outline_modulate = Color(0.25, 0.12, 0.0)
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = true
		mark.position = Vector3(Part2.world_x(float(cl.x)), float(cl.get("y", 0.0)) + 4.6, 1.2)
		level.add_child(mark)
		cl["mark"] = mark
		var glow := OmniLight3D.new()
		glow.name = "ClueGlow_" + String(cl.id)
		glow.light_color = Color(1.0, 0.85, 0.5)
		glow.light_energy = 1.2
		glow.omni_range = 6.0
		glow.shadow_enabled = false
		glow.position = Vector3(Part2.world_x(float(cl.x)), float(cl.get("y", 0.0)) + 1.0, 1.2)
		level.add_child(glow)
		cl["glow"] = glow
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	_guide = Part2Guide.new()
	_guide.cam = cam
	_guide.visible = false
	_layer.add_child(_guide)
	var amber_box := Color(0.1, 0.07, 0.02, 0.8)      # the folder is a note of the case: amber like the objective strip, not teal
	var amber_rim := Color(1.0, 0.75, 0.3, 0.9)
	_folder = HudStyle.strip(Label.new(), 24, Color("ffe9a8"), amber_box, amber_rim)
	_folder.position = Vector2(24, 196)
	_layer.add_child(_folder)
	_journal = HudStyle.strip(Label.new(), 22, Color("ffe9a8"), amber_box, amber_rim)
	_journal.position = Vector2(24, 262)
	_journal.visible = false
	_layer.add_child(_journal)
	_refresh_folder()

func total() -> int:
	return _clues.size()

func _locked() -> bool:
	return director != null and director.is_fighting()

func _process(delta: float) -> void:
	if level == null or not Game.part2:
		return
	_clock += delta
	for c in _clues:
		var cl: Dictionary = c
		var g := cl.get("glow") as OmniLight3D
		var done: bool = String(cl.id) in found
		if g and is_instance_valid(g):
			g.light_energy = 0.0 if done else (0.25 if _locked() else 1.0 + sin(_clock * 2.2) * 0.35)
		var mark := cl.get("mark") as Label3D
		if mark and is_instance_valid(mark):
			var dx := absf(player.global_position.x - Part2.world_x(float(cl.x)))
			mark.visible = not done and not _locked() and dx < 70.0
			mark.position.y = float(cl.get("y", 0.0)) + 4.6 + sin(_clock * 2.6) * 0.2
			mark.scale = Vector3.ONE * (1.0 + sin(_clock * 4.0) * 0.08)
		for it in level.interactables:
			if it.id == "clue_" + String(cl.id):
				(it.label as Label3D).text = "[E] " + String(PROMPTS.get(String(cl.id), "Prohlédnout")) if not _locked() else "(nejdřív boj)"
		_tease(cl, done)
	var in_part2 := not Game.part3      # parts 3-4 (the airfield, the ship) have no clues to find: the folder only stood at 0/3
	_folder.visible = Game.state == Game.State.PLAY and in_part2
	_update_guide(delta)
	_journal.visible = Game.state == Game.State.PLAY and in_part2 and Input.is_key_pressed(KEY_TAB)
	if _journal.visible:
		_journal.text = _journal_text()
		_journal.position.y = _folder.position.y + _folder.size.y + 8.0

# The arrow points at the nearest clue ahead not yet examined (clues are optional: skipped ones are forgotten, nothing blocks the road), but not during fights, deaths or cutscenes.
func _update_guide(delta: float) -> void:
	var target = null
	var best := 1e9
	for c in _clues:
		if String(c.id) in found:
			continue
		var tx := Part2.world_x(float(c.x))
		var d := tx - player.global_position.x
		if d < -6.0:      # the clues are optional: one the hero has walked past is never pointed back to
			continue
		if d < best:
			best = d
			target = Vector3(tx, float(c.get("y", 0.0)) + 1.5, 1.2)
	var ok := Game.state == Game.State.PLAY and not _locked() and not player.dead and not player.locked and get_tree().get_nodes_in_group("enemy").is_empty()
	_guide.update(target, ok, delta)
	# close to the clue: a soft repeating ping says "this is it, press E"
	_next_ping -= delta
	if target != null and ok and best < 7.0 and _next_ping <= 0.0:
		_next_ping = 3.0
		Sfx.play("pickup", -14.0, 1.8)

# Kája comments once on a clue he comes near (not during a fight): the oddity is named, the first one also explains the key.
func _tease(cl: Dictionary, done: bool) -> void:
	var id := String(cl.id)
	if done or _teased.has(id) or not TEASERS.has(id) or _locked() or Game.state != Game.State.PLAY or player.dead:
		return
	if not get_tree().get_nodes_in_group("enemy").is_empty():
		return
	if absf(player.global_position.x - Part2.world_x(float(cl.x))) > 11.0:
		return
	_teased[id] = true
	Game.say(String(TEASERS[id]), 4.0)
	if not _first_hint_done and hud:
		_first_hint_done = true
		hud.show_hint("E – prohlédnout (svítí ?)", 9.0)

# The whole folder: found entries in full, the others as blanks that name where to look (the zone).
func _journal_text() -> String:
	var lines := ["ZÁPISNÍK  %d/%d" % [found.size(), _clues.size()]]
	for c in _clues:
		if String(c.id) in found:
			lines.append(String(c.get("text", "")))
		else:
			lines.append("%s – ??? (%s)" % [String(c.id).to_upper(), _zone_name(String(c.get("zone", "")))])
	return "\n".join(lines)

func _zone_name(id: String) -> String:
	return String({"estate": "sídliště", "industry": "průmyslová zóna", "fields": "pole", "forest": "les", "jzd": "JZD Rudý říjen"}.get(id, "dál na trase"))

# Called by Main when E is pressed next to an interactable "clue_*".
func interact(it: Dictionary) -> bool:
	if not String(it.get("id", "")).begins_with("clue_"):
		return false
	var id := String(it.id).substr(5)
	if id in found:
		return true
	if _locked():
		Game.say("Teď není čas na stopy, Kájo!", 1.8)
		return true
	for c in _clues:
		if String(c.id) == id:
			_collect(c)
	return true

func _collect(cl: Dictionary) -> void:
	found.append(String(cl.id))
	Sfx.play("pickup", -6.0)
	if cam and "focus_active" in cam:
		cam.focus_active = true
		cam.focus_pos = Vector2(Part2.world_x(float(cl.x)), float(cl.get("y", 0.0)) + 1.6)
		cam.focus_dist = 9.0
		get_tree().create_timer(1.1).timeout.connect(func(): cam.focus_active = false)
	Game.say(String(cl.get("line", "")), 4.0)
	if player:
		if player.ammo < player.max_ammo:
			var added := mini(3, player.max_ammo - player.ammo)
			player.ammo += added
			player.ammo_changed.emit(player.ammo, player.max_ammo, player.reloading)
			if hud:
				hud._note.visible = true
				hud.show_caption("+%d náboje" % added, 3.0)
		else:
			player.heal(10)
			if hud:
				hud._note.visible = true
				hud.show_caption("+10 zdraví", 3.0)
		if found.size() == 3:
			player.heal(Player.MAX_HEALTH)
			player.ammo = player.max_ammo
			player.ammo_changed.emit(player.ammo, player.max_ammo, player.reloading)
	if hud:
		hud.set_objective(Part2Evidence.objective(found.size()))
	_refresh_folder()
	if _folder_tw:
		_folder_tw.kill()
	_folder.modulate = Color(1.6, 1.4, 0.8)      # the folder flashes: the find is written down
	_folder_tw = _folder.create_tween()
	_folder_tw.tween_property(_folder, "modulate", Color.WHITE, 1.2)
	if found.size() == 1 and hud:
		hud.show_hint("Zapsáno! Jdi dál doprava ▶ k dalšímu ?  (Tab = zápisník)", 7.0)
	collected.emit(String(cl.id), found.size())

func _refresh_folder() -> void:
	var dots := "%d/%d" % [found.size(), _clues.size()]      # the HUD font has no round bullets
	_folder.text = "ZÁPISNÍK  %s" % dots
