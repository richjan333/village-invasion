class_name Part2Evidence
extends Node
# The clues of part 2: a trace stands in the world from the start (a prop with a slow pulsing light), and E examines it only once the fight around it is over.
# Examining takes about a second (a short focus, one line by Kája, one entry in the folder "TAJNÉ – MLÉKO"); nothing stops the hero for a cutscene.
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
var _clock := 0.0

func setup(l: Level, p: Player, h: Hud, d: Part2Director, c: Camera3D) -> void:
	level = l
	player = p
	hud = h
	director = d
	cam = c
	_clues = Part2.evidence()
	for c2 in _clues:
		var cl: Dictionary = c2
		level.add_interactable("clue_" + String(cl.id), Part2.world_x(float(cl.x)), float(cl.get("y", 0.0)), 1.8, "Prohlédnout")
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
	_folder = Label.new()
	_folder.add_theme_font_size_override("font_size", 20)
	_folder.add_theme_color_override("font_color", Color("ffe9a8"))
	_folder.add_theme_color_override("font_outline_color", Color("252c33"))
	_folder.add_theme_constant_override("outline_size", 5)
	_folder.position = Vector2(24, 200)
	_layer.add_child(_folder)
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
		if g and is_instance_valid(g):
			var done: bool = String(cl.id) in found
			g.light_energy = 0.0 if done else (0.25 if _locked() else 1.0 + sin(_clock * 2.2) * 0.35)
		for it in level.interactables:
			if it.id == "clue_" + String(cl.id):
				(it.label as Label3D).text = "[E] Prohlédnout" if not _locked() else "(nejdřív boj)"
	_folder.visible = Game.state == Game.State.PLAY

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
	if hud and cl.has("next"):
		hud.set_objective(String(cl.next))
	_refresh_folder()
	collected.emit(String(cl.id), found.size())

func _refresh_folder() -> void:
	var dots := "%d/%d" % [found.size(), _clues.size()]      # the HUD font has no round bullets
	var last := ""
	for c in _clues:
		if String(c.id) in found:
			last = "\n" + String(c.get("text", ""))
	_folder.text = "TAJNÉ – MLÉKO  %s%s" % [dots, last]
