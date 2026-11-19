class_name NeighborMissions
extends Node3D

const IDS := ["neighbor_aliens", "neighbor_box", "neighbor_cat"]
const DELIVERY := "neighbor_delivery"
var level: Level
var people: Array[Npc] = []
var marks: Dictionary = {}
var states := [0, 0, 0] # available, active, done
var enemies: Array[Enemy] = []
var cat: MeshInstance3D
var carried: Node3D
var destination := 0.0
var saved_objective := ""
var objective_text := ""
var done_timer := 0.0

static func attach(l: Level) -> void:
	if "--no-neighbor-missions" in OS.get_cmdline_user_args():
		return
	var missions = load("res://scripts/neighbor_missions.gd").new()
	missions.name = "NeighborMissions"
	missions.level = l
	l.add_child(missions)
	missions.build()

func build() -> void:
	for i in 3:
		var npc := Npc.new()
		npc.setup(["villager_cap", "villager_m3", "villager_scarf"][i], false, "stand", 1)
		npc.protected = true
		npc.position = Vector3([110.0, 190.0, 265.0][i], 0.0, -1.4)
		add_child(npc)
		Game.npcs_total -= 1
		Game.npcs_alive -= 1
		people.append(npc)
		_marker(IDS[i], npc.position + Vector3(0, 2.5, 0))
	var tree := Art.model("fruit_tree", true)
	if tree:
		tree.position = Vector3(267.0, 0, -1.8)
		tree.scale = Vector3.ONE * 0.55
		add_child(tree)
	cat = MeshInstance3D.new()
	cat.mesh = Animals.cat_sit(Color("a4764d"), Color("e8d0ad"), Color("eee0ce"))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	cat.material_override = mat
	cat.position = Vector3(267.0, 2.0, -1.6)
	cat.scale = Vector3.ONE * 1.5
	add_child(cat)

func _marker(id: String, pos: Vector3) -> void:
	var mark := Label3D.new()
	mark.text = "?"
	mark.font_size = 72
	mark.pixel_size = 0.006
	mark.modulate = Color(1.0, 0.9, 0.3)
	mark.outline_size = 16
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.position = pos
	add_child(mark)
	marks[id] = mark

func _prompt(id: String, x: float) -> void:
	for it in level.interactables:
		if it.id == id:
			return
	level.add_interactable(id, x, 0.0, 1.7)

func _process(delta: float) -> void:
	if Game.part2 or Game.part3 or Game.state != Game.State.PLAY:
		return
	for i in 3:
		if states[i] == 0:
			_prompt(IDS[i], people[i].position.x)
	if states[1] == 1:
		_prompt(DELIVERY, destination)
	if states[0] == 1:
		var alive := false
		for e in enemies:
			if is_instance_valid(e) and not e.dead:
				alive = true
		if not alive:
			states[0] = 2
			_finish("Soused: Máš to u mě!")
	if done_timer > 0.0:
		done_timer -= delta
		if done_timer <= 0.0:
			_restore_objective()

func _hud() -> Hud:
	return level.get_parent().get("hud") as Hud

func _objective(text: String) -> void:
	var hud := _hud()
	if not hud:
		return
	if objective_text == "":
		saved_objective = hud._objective.text.trim_prefix("◆ ")
	objective_text = text
	done_timer = 0.0
	hud.set_objective(text)

func _restore_objective() -> void:
	var hud := _hud()
	if hud and hud._objective.text == "◆ " + objective_text:
		if states[1] == 1:
			objective_text = "Vedlejší: odnes krabici k barikádě"
			hud.set_objective(objective_text)
			return
		if states[0] == 1:
			objective_text = "Vedlejší: vyžeň vetřelce z komory"
			hud.set_objective(objective_text)
			return
		hud.set_objective(saved_objective)
	objective_text = ""

func _finish(line: String) -> void:
	var player := Game.player as Player
	if player:
		player.heal(10)
	Game.say(line, 3.0)
	_objective("Vedlejší: Hotovo")
	done_timer = 3.0

func _remove(id: String) -> void:
	level.remove_interactable(id)
	if marks.has(id):
		(marks[id] as Node).queue_free()
		marks.erase(id)

func interact(near: Dictionary) -> bool:
	var id: String = near.get("id", "")
	if id == IDS[0] and states[0] == 0:
		states[0] = 1
		_remove(id)
		Game.say("Soused: Zalezl mi do komory! Vyžeň ho, Kájo!", 3.5)
		_objective("Vedlejší: vyžeň vetřelce z komory")
		for x in [113.0, 115.0]:
			var e := Enemy.new()
			e.setup("runner")
			e.position = Vector3(x, 0.1, 0.0)
			level.add_child(e)
			enemies.append(e)
		return true
	if id == IDS[1] and states[1] == 0:
		var best := INF
		for site in level.sites:
			if site.site_x > 190.0 and absf(site.site_x - 250.0) < best:
				best = absf(site.site_x - 250.0)
				destination = site.site_x
		if is_inf(best):
			Game.say("Soused: Zatím nevím, kam krabici odnést.", 3.0)
			return true
		states[1] = 1
		_remove(id)
		_marker(DELIVERY, Vector3(destination, 2.8, 0.0))
		var player := Game.player as Player
		carried = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.55, 0.4, 0.4)
		(carried as MeshInstance3D).mesh = box
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("a7794e")
		(carried as MeshInstance3D).material_override = material
		player.add_child(carried)
		carried.position = Vector3(0, 2.2, 0)
		Game.say("Soused: Odnes tuhle krabici k barikádě!", 3.0)
		_objective("Vedlejší: odnes krabici k barikádě")
		return true
	if id == DELIVERY and states[1] == 1:
		states[1] = 2
		_remove(id)
		if is_instance_valid(carried): carried.queue_free()
		_finish("Soused: Díky, bude to držet.")
		return true
	if id == IDS[2] and states[2] == 0:
		states[2] = 2
		_remove(id)
		Game.say("Paní: Kočka se mi zasekla na stromě!", 2.5)
		_objective("Vedlejší: zachraň kočku ze stromu")
		var tw := create_tween()
		tw.tween_property(cat, "position", Vector3(268.0, 0.1, -1.3), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): cat.mesh = Animals.cat_walk(Color("a4764d"), Color("e8d0ad"), Color("eee0ce")))
		tw.tween_property(cat, "position", Vector3(275.0, 0.1, -1.3), 1.3)
		tw.tween_callback(cat.queue_free)
		tw.tween_callback(func(): _finish("Paní: Děkuju, Kájo!"))
		return true
	return false
