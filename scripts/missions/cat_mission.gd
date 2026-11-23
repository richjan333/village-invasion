class_name CatMission
extends Node3D
# Side mission „Micka“ in the family-house street (NeighborMissions, giver at GIVER_X).
# The cat ran off when the shooting started. Kája follows its mewing along the street, it bolts from behind the bins
# up onto the roof of a lean-to shed, he climbs after it over a stack of crates, carries it on his shoulder back to
# the lady while two runners come out of the side street, and gets a full heal and a word of thanks.
#  stage: IDLE (not taken) -> SEARCH (behind the bins) -> ROOF (on the shed) -> CARRY (on the shoulder) -> DONE

enum Stage { IDLE, SEARCH, BOLT, ROOF, CARRY, DONE }

const GIVER_X := 265.0
const BINS_X := 299.0         # first hiding place: behind the bins on the pavement
const SHED_X0 := 314.5        # lean-to shed roof, a platform over the pavement
const SHED_X1 := 320.5
const ROOF_Y := 2.1
const CRATES_X := 312.6       # the step up: a stack of crates 1.0 m high
const CAT_ROOF_X := 319.4
const SIDE_STREET_X := 330.3  # the ambush comes out of this side street
const FUR := Color("a4764d")
const BELLY := Color("e8d0ad")
const PAW := Color("eee0ce")
const ID_ROOF := "cat_grab"
const ID_RETURN := "cat_return"

var owner_missions: Node      # NeighborMissions: objective / finish helpers
var level: Level
var stage := Stage.IDLE
var cat: MeshInstance3D
var _meow_cd := 1.5
var _hint_cd := 0.0
var _ambush: Array[Enemy] = []

func build() -> void:
	cat = MeshInstance3D.new()
	cat.name = "Micka"
	cat.mesh = Animals.cat_sit(FUR, BELLY, PAW)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	cat.material_override = mat
	cat.scale = Vector3.ONE * 1.25
	cat.position = Vector3(BINS_X + 0.55, 0.0, -0.55)
	cat.rotation.y = PI      # peeks out towards the street the hero comes from
	cat.visible = false      # only once the lady has asked: before that she is out of sight in the garden
	add_child(cat)
	_bins()
	_shed()

# Two dustbins on the pavement with the cat crouched in the gap behind them.
func _bins() -> void:
	for i in 2:
		var bin := Art.model("trash_bin")
		if bin == null:
			continue
		bin.position = Vector3(BINS_X + i * 0.75, 0.0, -0.95)
		bin.rotation.y = randf_range(-0.2, 0.2)
		add_child(bin)

# A lean-to woodshed against the garden fence: back wall, two posts and a sheet-metal roof the hero can stand on.
# The roof reaches over the pavement (z up to +0.6) so it is a platform in the hero's plane; he walks underneath (1.5 m tall).
func _shed() -> void:
	var wood := Art.shiny(Color("7a5434"), 0.0, 0.85)
	var dark := Art.shiny(Color("4f3622"), 0.0, 0.9)
	var tin := Art.shiny(Color("8e3b2e"), 0.35, 0.55)
	var w := SHED_X1 - SHED_X0
	var cx := (SHED_X0 + SHED_X1) * 0.5
	_box(Vector3(w, ROOF_Y - 0.05, 0.12), Vector3(cx, (ROOF_Y - 0.05) * 0.5, -1.75), wood)      # back wall of planks
	for k in 7:      # dark gaps between the planks
		_box(Vector3(0.03, ROOF_Y - 0.1, 0.02), Vector3(SHED_X0 + 0.45 + k * (w - 0.9) / 6.0, (ROOF_Y - 0.1) * 0.5, -1.68), dark)
	for x in [SHED_X0 + 0.12, SHED_X1 - 0.12]:
		_box(Vector3(0.14, ROOF_Y, 0.14), Vector3(x, ROOF_Y * 0.5, 0.45), dark)      # front posts at the kerb side
	_box(Vector3(w, 0.1, 0.14), Vector3(cx, ROOF_Y - 0.08, 0.45), dark)      # beam under the roof edge
	var stack := Node3D.new()      # firewood stacked under the roof
	add_child(stack)
	for r in 3:
		for k in int(w / 0.32):
			var log_mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.13
			cyl.bottom_radius = 0.13
			cyl.height = 0.9
			log_mi.mesh = cyl
			log_mi.material_override = wood if (k + r) % 3 else dark
			log_mi.rotation.x = PI * 0.5
			log_mi.position = Vector3(SHED_X0 + 0.3 + k * 0.32 + (r % 2) * 0.16, 0.14 + r * 0.24, -1.2)
			stack.add_child(log_mi)
	# the roof: a corrugated sheet sloping slightly to the street, with its collider as a flat slab
	var roof := StaticBody3D.new()
	roof.name = "ShedRoof"
	roof.collision_layer = 1
	roof.collision_mask = 0
	add_child(roof)
	var slab := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w + 0.3, 0.12, 2.6)
	slab.shape = shape
	slab.position = Vector3(cx, ROOF_Y - 0.06, -0.6)
	roof.add_child(slab)
	for k in int((w + 0.3) / 0.18):      # the ribs of the corrugated sheet
		var rib := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.1, 0.06, 2.7)
		rib.mesh = b
		rib.material_override = tin
		rib.position = Vector3(SHED_X0 - 0.15 + 0.09 + k * 0.18, ROOF_Y + 0.02, -0.6)
		rib.rotation.x = -0.06
		add_child(rib)
	_box(Vector3(w + 0.3, 0.05, 2.7), Vector3(cx, ROOF_Y - 0.01, -0.6), tin).rotation.x = -0.06
	# the crates: the step up to the roof (1.0 m: the hero jumps about 1.3 m)
	var crates := StaticBody3D.new()
	crates.collision_layer = 1
	crates.collision_mask = 0
	add_child(crates)
	var cshape := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.0, 1.0, 1.0)
	cshape.shape = cbox
	cshape.position = Vector3(CRATES_X, 0.5, -0.1)
	crates.add_child(cshape)
	for k in 2:
		var crate := Art.model("crate")
		if crate:
			crates.add_child(crate)
			_fit_height(crate, 0.5)
			crate.position = Vector3(CRATES_X + (0.04 if k else -0.03), k * 0.5, -0.1)
			crate.rotation.y = 0.08 if k else -0.05

func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

# Scale a model so it is `h` metres tall, standing on its own origin.
func _fit_height(model: Node3D, h: float) -> void:
	var box := AABB()
	var found := false
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var a := model.global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
		box = a if not found else box.merge(a)
		found = true
	if found and box.size.y > 0.01:
		model.scale = Vector3.ONE * (h / box.size.y)

# Called by NeighborMissions when the hero talks to the lady.
func start() -> void:
	stage = Stage.SEARCH
	cat.visible = true
	Game.say("Paní: Kájo! Micka mi utekla, jak začala ta střelba. Slyšíš ji? Mňouká někde dál po ulici!", 4.5)
	_objective()

func _objective() -> void:
	var pl := Game.player as Node3D
	var arrow := ""
	if pl:
		var dx := _target_x() - pl.global_position.x
		arrow = "  →" if dx > 4.0 else ("  ←" if dx < -4.0 else "")
	match stage:
		Stage.SEARCH, Stage.BOLT:
			owner_missions._objective("Vedlejší: najdi Micku – poslouchej mňoukání" + arrow)
		Stage.ROOF:
			owner_missions._objective("Vedlejší: Micka je na střeše kůlny – vylez po bednách" + arrow)
		Stage.CARRY:
			owner_missions._objective("Vedlejší: odnes Micku paní" + arrow)

func _target_x() -> float:
	match stage:
		Stage.SEARCH:
			return BINS_X
		Stage.BOLT, Stage.ROOF:
			return CAT_ROOF_X
		Stage.CARRY:
			return GIVER_X
	return GIVER_X

func _process(delta: float) -> void:
	if stage == Stage.IDLE or stage == Stage.DONE or Game.state != Game.State.PLAY:
		return
	var pl := Game.player as Player
	if pl == null:
		return
	_hint_cd -= delta
	if _hint_cd <= 0.0:
		_hint_cd = 0.5
		_objective()      # keeps the arrow pointing the right way
	match stage:
		Stage.SEARCH:
			_mew(delta, BINS_X + 0.55)
			if absf(pl.global_position.x - BINS_X) < 4.0:
				_bolt()
		Stage.ROOF:
			_mew(delta, CAT_ROOF_X)
			cat.rotation.y = PI if pl.global_position.x < CAT_ROOF_X else 0.0      # watches the hero climb
		Stage.CARRY:
			if absf(pl.global_position.x - GIVER_X) < 1.6:
				_prompt(ID_RETURN, GIVER_X, 0.0)

# A mew every couple of seconds from where the cat is, louder as the hero comes closer (Sfx pans and fades by x).
func _mew(delta: float, x: float) -> void:
	_meow_cd -= delta
	if _meow_cd > 0.0:
		return
	_meow_cd = randf_range(1.8, 2.8)
	Sfx.play_at("meow", x, -3.0, randf_range(0.92, 1.1))
	var tw := create_tween()      # the cat's head bobs as it mews
	tw.tween_property(cat, "scale", Vector3(1.25, 1.36, 1.25), 0.12)
	tw.tween_property(cat, "scale", Vector3.ONE * 1.25, 0.25)

# The cat hisses and runs from the bins along the pavement, leaps onto the crates and up onto the shed roof.
func _bolt() -> void:
	stage = Stage.BOLT
	Sfx.play_at("hiss", cat.global_position.x, -2.0)
	Game.say("Paní (z dálky): Micko! Micinko!", 2.0)
	cat.mesh = Animals.cat_walk(FUR, BELLY, PAW)
	cat.rotation.y = 0.0
	var tw := create_tween()
	tw.tween_property(cat, "position", Vector3(CRATES_X - 0.4, 0.0, -0.1), 1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cat, "position", Vector3(CRATES_X, 1.0, -0.1), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cat, "position", Vector3(SHED_X0 + 0.6, ROOF_Y + 0.05, -0.4), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cat, "position", Vector3(CAT_ROOF_X, ROOF_Y + 0.05, -0.4), 0.8)
	tw.tween_callback(func():
		cat.mesh = Animals.cat_sit(FUR, BELLY, PAW)
		stage = Stage.ROOF
		_meow_cd = 0.6
		_prompt(ID_ROOF, CAT_ROOF_X, ROOF_Y)
		_objective())

func _prompt(id: String, x: float, y: float) -> void:
	for it in level.interactables:
		if it.id == id:
			return
	level.add_interactable(id, x, y, 1.2)

# Returns true when the E press was the cat mission's.
func interact(near: Dictionary) -> bool:
	var id: String = near.get("id", "")
	if id == ID_ROOF and stage == Stage.ROOF:
		level.remove_interactable(ID_ROOF)
		_pick_up()
		return true
	if id == ID_RETURN and stage == Stage.CARRY:
		level.remove_interactable(ID_RETURN)
		_hand_over()
		return true
	return false

# Micka goes up on the hero's shoulder (he can still shoot), and two runners come out of the side street.
func _pick_up() -> void:
	stage = Stage.CARRY
	var pl := Game.player as Player
	Sfx.play_at("meow", pl.global_position.x, -1.0, 1.15)
	Game.say("Kája: Mám tě, Micko. Drž se.", 2.5)
	var model := pl.get("_model") as Node3D
	var holder: Node3D = model if model else pl
	cat.reparent(holder, false)
	cat.mesh = Animals.cat_sit(FUR, BELLY, PAW)
	cat.position = Vector3(-0.12, 1.32, -0.18)      # on the shoulder, behind the head
	cat.rotation = Vector3.ZERO
	cat.scale = Vector3.ONE * 0.9
	_objective()
	for k in 2:
		var e := Enemy.new()
		e.setup("runner")
		e.position = Vector3(SIDE_STREET_X, 0.1, 0.0)
		e.emerge_from(18.0 + k * 6.0)
		level.add_child(e)
		_ambush.append(e)
	Game.say("Vetřelci jdou po kočce! Ubraň ji!", 2.5)

func _hand_over() -> void:
	stage = Stage.DONE
	cat.reparent(self, true)
	var tw := create_tween()
	tw.tween_property(cat, "global_position", Vector3(GIVER_X + 0.4, 0.95, -1.2), 0.4)
	tw.tween_callback(func(): cat.visible = false)
	var pl := Game.player as Player
	if pl:
		pl.heal(100)
	owner_missions._finish("Paní: Ty jsi poklad, Kájo! Na, buchty na cestu – to tě postaví na nohy.")

# Dev: `-- --skipintro --nospawn --god --cattest` walks the whole mission headless: the lady, the bins, the bolt, standing on the
# crates and on the roof, the pick-up, the ambush and the hand-over. Prints CATTEST OK / CATTEST FAIL and quits.
static func dev_test(main: Node) -> void:
	var tree := main.get_tree()
	var fails: Array[String] = []
	var pl := Game.player as Player
	var level: Level = main.get("level")
	var nm := level.get_node_or_null("NeighborMissions")
	await tree.create_timer(1.0).timeout
	if nm == null:
		print("CATTEST FAIL: no NeighborMissions"); tree.quit(1); return
	var cm: CatMission = nm.cat_mission
	var wait := func(sec: float) -> void:
		await tree.create_timer(sec).timeout
	pl.global_position = Vector3(GIVER_X, 0.2, 0.0)
	await wait.call(0.4)
	nm.interact({"id": "neighbor_cat"})
	if cm.stage != Stage.SEARCH:
		fails.append("stage after asking is %s, not SEARCH" % Stage.keys()[cm.stage])
	pl.global_position = Vector3(BINS_X - 3.0, 0.2, 0.0)
	await wait.call(3.2)
	if cm.stage != Stage.ROOF:
		fails.append("the cat did not reach the roof (stage %s)" % Stage.keys()[cm.stage])
	if cm.cat.global_position.y < ROOF_Y - 0.1:
		fails.append("cat at y %.2f, not on the roof" % cm.cat.global_position.y)
	# physical footholds: the crates and the roof carry the hero
	for spot in [[CRATES_X, 1.0, "crates"], [SHED_X0 + 1.0, ROOF_Y, "roof"]]:
		pl.global_position = Vector3(spot[0], spot[1] + 0.3, 0.0)
		pl.velocity = Vector3.ZERO
		await wait.call(0.8)
		if absf(pl.global_position.y - spot[1]) > 0.15 or not pl.is_on_floor():
			fails.append("hero does not stand on the %s (y %.2f, floor %s)" % [spot[2], pl.global_position.y, pl.is_on_floor()])
	# walking under the roof is free (the hero is 1.5 m tall, the roof slab starts at 2.04 m)
	pl.global_position = Vector3(SHED_X0 + 2.0, 0.1, 0.0)
	await wait.call(0.5)
	if pl.global_position.y > 0.3:
		fails.append("hero stuck on/in the shed at street level (y %.2f)" % pl.global_position.y)
	# the prompt only shows on the roof
	pl.global_position = Vector3(CAT_ROOF_X, 0.1, 0.0)
	await wait.call(0.3)
	if level.nearest_interactable().get("id", "") == ID_ROOF:
		fails.append("the roof prompt reaches down to the street")
	pl.global_position = Vector3(CAT_ROOF_X, ROOF_Y + 0.1, 0.0)
	await wait.call(0.5)
	var near := level.nearest_interactable()
	if near.get("id", "") != ID_ROOF:
		fails.append("no cat prompt on the roof (nearest %s)" % near.get("id", "-"))
	nm.interact(near)
	if cm.stage != Stage.CARRY:
		fails.append("pick-up failed (stage %s)" % Stage.keys()[cm.stage])
	if cm._ambush.size() != 2:
		fails.append("ambush has %d runners" % cm._ambush.size())
	pl.global_position = Vector3(GIVER_X, 0.2, 0.0)
	await wait.call(0.8)
	near = level.nearest_interactable()
	if near.get("id", "") != ID_RETURN:
		fails.append("no hand-over prompt at the lady (nearest %s)" % near.get("id", "-"))
	nm.interact(near)
	await wait.call(0.6)
	if cm.stage != Stage.DONE or nm.states[2] != 2:
		fails.append("mission not done (stage %s, state %d)" % [Stage.keys()[cm.stage], nm.states[2]])
	if fails.is_empty():
		print("CATTEST OK")
	else:
		for f in fails:
			print("CATTEST FAIL: ", f)
	tree.quit(0 if fails.is_empty() else 1)
