class_name NeighborMissions
extends Node3D

const IDS := ["neighbor_aliens", "neighbor_box", "neighbor_cat"]
const DELIVERY := "neighbor_delivery"
const BOX_PICK := "neighbor_box_pick"
const BOX_SLOW := 0.7      # the hero walks at 70 % with the box in both hands
var _box_held := false
var _ambushed := false
var level: Level
var people: Array[Npc] = []
var marks: Dictionary = {}
var states := [0, 0, 0] # available, active, done
var enemies: Array[Enemy] = []
var cat_mission: CatMission
var pantry_mission: PantryMission
var _call_cd := [0.0, 0.0, 0.0]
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
	pantry_mission = PantryMission.new()
	pantry_mission.name = "PantryMission"
	pantry_mission.owner_missions = self
	pantry_mission.level = level
	add_child(pantry_mission)
	pantry_mission.build()
	cat_mission = CatMission.new()
	cat_mission.name = "CatMission"
	cat_mission.owner_missions = self
	cat_mission.level = level
	add_child(cat_mission)
	cat_mission.build()

func _marker(id: String, pos: Vector3) -> void:
	var mark := Label3D.new()
	mark.text = "!"
	mark.font_size = 120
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
			_call_out(i, delta)
	if states[2] == 1 and cat_mission.stage == CatMission.Stage.DONE:
		states[2] = 2
	if states[1] == 1:
		_prompt(DELIVERY, destination)
		_box_tick()
	if states[0] == 1 and pantry_mission.stage == PantryMission.Stage.DONE:
		states[0] = 2
	if done_timer > 0.0:
		done_timer -= delta
		if done_timer <= 0.0:
			_restore_objective()

const CALLS := ["Soused: Hej, mladej! Pojď sem, potřebuju pomoct!", "Soused: Kájo! Na chvilku, prosím tě!", "Paní: Kájo! Kájo, pomoz mi, prosím!"]

# A giver who still has a job waves the hero over: the marker pulses and once he is near, the neighbour calls out to him.
func _call_out(i: int, delta: float) -> void:
	var mark := marks.get(IDS[i]) as Label3D
	if mark:
		mark.scale = Vector3.ONE * (1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.006))
	var pl := Game.player as Node3D
	if pl == null:
		return
	_call_cd[i] -= delta
	var d := absf(pl.global_position.x - people[i].position.x)
	if d < 16.0 and d > 2.5 and _call_cd[i] <= 0.0:
		_call_cd[i] = 14.0
		Game.say(CALLS[i], 2.8)

# --- the box: carried in both hands (no shooting, slower), put down with E to fight, picked up again with E
func _make_box() -> void:
	carried = Node3D.new()
	carried.name = "NailBox"
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 0.38, 0.42)
	mi.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("9a7148")
	mi.material_override = material
	carried.add_child(mi)
	for i in 2:      # two dark slats and a stencilled lid
		var slat := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.62, 0.05, 0.44)
		slat.mesh = sb
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("5e4530")
		slat.material_override = sm
		slat.position.y = -0.1 + i * 0.2
		carried.add_child(slat)
	var label := Label3D.new()
	label.text = "HŘEBÍKY"
	label.font_size = 40
	label.pixel_size = 0.004
	label.modulate = Color("2a1d12")
	label.outline_size = 0
	label.position = Vector3(0, 0.0, 0.215)
	carried.add_child(label)

func _pick_box() -> void:
	var player := Game.player as Player
	if player == null or carried == null:
		return
	if carried.get_parent():
		carried.get_parent().remove_child(carried)
	player.add_child(carried)
	carried.position = Vector3(0.3, 1.0, 0.25)      # held in front of the chest
	carried.rotation = Vector3.ZERO
	player.slung = true
	player.carry_slow = BOX_SLOW
	_box_held = true
	_objective("Vedlejší: odnes bednu k barikádě (E ji položí, s ní nestřílíš)")

func _put_box(drop: bool) -> void:
	var player := Game.player as Player
	if player:
		player.slung = false
		player.carry_slow = 1.0
	_box_held = false
	if not drop or carried == null:
		return
	var at := player.global_position + Vector3(0.6 * (1.0 if player.velocity.x >= 0.0 else -1.0), 0.0, 0.35)
	player.remove_child(carried)
	add_child(carried)
	carried.global_position = Vector3(at.x, at.y + 0.19, 0.35)
	level.add_interactable(BOX_PICK, at.x, at.y, 1.0, "zvednout bednu")
	_objective("Vedlejší: zvedni bednu (E) a odnes ji k barikádě")

# Halfway there, two runners come out of the next side street: fight with the box down, or run for it.
func _box_tick() -> void:
	var player := Game.player as Node3D
	if _ambushed or player == null or not _box_held:
		return
	if player.global_position.x < lerpf(190.0, destination, 0.45):
		return
	_ambushed = true
	var street := INF
	for sx in level.side_streets:
		if sx > player.global_position.x and sx - player.global_position.x < absf(street - player.global_position.x):
			street = sx
	if is_inf(street):
		street = player.global_position.x + 18.0
	for k in 2:
		var e := Enemy.new()
		e.setup("runner")
		e.position = Vector3(street, 0.1, 0.0)
		e.emerge_from(16.0 + k * 7.0)
		level.add_child(e)
	Game.say("Soused (z dálky): Pozor, jdou po tobě! Polož to a střílej!", 3.0)

# The delivered box: planks nailed across the barricade and more strength.
func _reinforce(x: float) -> void:
	for site in level.sites:
		if absf(site.site_x - x) < 0.5:
			site.hp += 90
			for i in 4:
				var plank := MeshInstance3D.new()
				var pb := BoxMesh.new()
				pb.size = Vector3(1.8, 0.16, 0.06)
				plank.mesh = pb
				var pm := StandardMaterial3D.new()
				pm.albedo_color = Color("b08a5a").darkened(randf_range(0.0, 0.25))
				plank.material_override = pm
				add_child(plank)
				plank.global_position = Vector3(x + randf_range(-0.6, 0.6), 0.5 + i * 0.32, 0.9)
				plank.rotation.z = randf_range(-0.35, 0.35)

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
			objective_text = "Vedlejší: odnes bednu k barikádě (E ji položí, s ní nestřílíš)" if _box_held else "Vedlejší: zvedni bednu (E) a odnes ji k barikádě"
			hud.set_objective(objective_text)
			return
		if states[0] == 1 and pantry_mission.stage != PantryMission.Stage.DONE:
			if pantry_mission.stage == PantryMission.Stage.EGGS:
				pantry_mission._objective_eggs()
			else:
				_objective("Vedlejší: otevři sousedovu kůlnu")
			return
		if states[2] == 1 and cat_mission.stage != CatMission.Stage.DONE:
			cat_mission._objective()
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
		pantry_mission.start()
		return true
	if states[0] == 1 and pantry_mission.interact(near):
		return true
	if id == IDS[1] and states[1] == 0:
		var best := INF
		for site in level.sites:
			if site.site_x > 190.0 and absf(site.site_x - 250.0) < best:
				best = absf(site.site_x - 250.0)
				destination = site.site_x
		if is_inf(best):
			Game.say("Soused: Zatím nevím, kam bednu odnést.", 3.0)
			return true
		states[1] = 1
		_remove(id)
		_marker(DELIVERY, Vector3(destination, 2.8, 0.0))
		_make_box()
		_pick_box()
		Game.say("Soused: Bedna hřebíků a skob na barikádu! Je těžká, vem ji oběma rukama – s ní nevystřelíš.", 4.0)
		return true
	if id == BOX_PICK and states[1] == 1 and not _box_held:
		level.remove_interactable(BOX_PICK)
		_pick_box()
		return true
	if id == DELIVERY and states[1] == 1 and _box_held:
		states[1] = 2
		_remove(id)
		_put_box(false)
		if is_instance_valid(carried):
			carried.queue_free()
		_reinforce(destination)
		_finish("Soused: Díky, Kájo! Teď ta barikáda vydrží dvakrát tolik.")
		return true
	if states[1] == 1 and _box_held and id != DELIVERY:      # E anywhere else: put the box down to fight
		_put_box(true)
		return true
	if id == IDS[2] and states[2] == 0:
		states[2] = 1
		_remove(id)
		cat_mission.start()
		return true
	if states[2] == 1 and cat_mission.interact(near):
		return true
	return false

# Dev: `-- --skipintro --nospawn --god --boxtest`: the box mission headless - take it (no shooting, slower), the ambush halfway, put it down,
# pick it up, deliver it (the barricade gets stronger). Prints BOXTEST OK / BOXTEST FAIL and quits.
static func dev_box_test(main: Node) -> void:
	var tree := main.get_tree()
	var fails: Array[String] = []
	var level: Level = main.get("level")
	var nm: NeighborMissions = level.get_node_or_null("NeighborMissions")
	var pl := Game.player as Player
	await tree.create_timer(1.0).timeout
	if nm == null:
		print("BOXTEST FAIL: no NeighborMissions"); tree.quit(1); return
	pl.global_position = Vector3(190.0, 0.2, 0.0)
	await tree.create_timer(0.3).timeout
	nm.interact({"id": IDS[1]})
	if nm.states[1] != 1 or not nm._box_held:
		fails.append("box not taken (state %d)" % nm.states[1])
	if not pl.slung or pl.carry_slow >= 1.0:
		fails.append("hero can still shoot / is not slowed (slung %s, slow %.2f)" % [pl.slung, pl.carry_slow])
	var site_hp := -1
	for site in level.sites:
		if absf(site.site_x - nm.destination) < 0.5:
			site_hp = site.hp
	pl.global_position = Vector3(lerpf(190.0, nm.destination, 0.5), 0.2, 0.0)
	await tree.create_timer(0.4).timeout
	if not nm._ambushed:
		fails.append("no ambush halfway")
	nm.interact({})
	if nm._box_held or pl.slung or pl.carry_slow < 1.0:
		fails.append("box not put down")
	await tree.create_timer(0.3).timeout
	var near := level.nearest_interactable()
	if near.get("id", "") != BOX_PICK:
		fails.append("no pick-up prompt by the box (nearest %s)" % near.get("id", "-"))
	nm.interact(near)
	if not nm._box_held:
		fails.append("box not picked up again")
	pl.global_position = Vector3(nm.destination, 0.2, 0.0)
	await tree.create_timer(0.4).timeout
	near = level.nearest_interactable()
	if near.get("id", "") != DELIVERY:
		fails.append("no delivery prompt at the barricade (nearest %s)" % near.get("id", "-"))
	nm.interact(near)
	if nm.states[1] != 2:
		fails.append("not delivered (state %d)" % nm.states[1])
	if pl.slung or pl.carry_slow < 1.0:
		fails.append("hero still carrying after the delivery")
	for site in level.sites:
		if absf(site.site_x - nm.destination) < 0.5 and site.hp <= site_hp:
			fails.append("barricade not reinforced (%d -> %d)" % [site_hp, site.hp])
	if fails.is_empty():
		print("BOXTEST OK")
	else:
		for f in fails:
			print("BOXTEST FAIL: ", f)
	tree.quit(0 if fails.is_empty() else 1)
