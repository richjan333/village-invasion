class_name BarricadeSite
extends Node3D
# A barricade the neighbours build during the first minute: they carry junk (bikes, beams, planks,
# wire mesh, a wheelbarrow, a garden gnome...) from the nearest house to the spot and pile it up.

const BOTTOM := ["bike", "barrow", "wire", "tire", "mattress", "door"]
const TOP := ["bucket", "gnome", "chair", "planks", "beam", "ladder"]
const FLAT := ["beam", "ladder", "door", "planks", "mattress"]
const SCALE := {"bike": 0.85, "beam": 0.9, "planks": 0.9, "wire": 1.0, "tire": 1.0, "barrow": 0.9, "ladder": 0.95, "door": 0.9,
	"mattress": 0.9, "bucket": 1.0, "gnome": 1.0, "chair": 1.0}
# pile slots: x offset and layer height
const SLOTS := [Vector2(-1.0, 0.0), Vector2(-0.35, 0.0), Vector2(0.35, 0.0), Vector2(1.0, 0.0), Vector2(-0.65, 0.55),
	Vector2(0.0, 0.6), Vector2(0.65, 0.55), Vector2(-0.25, 1.05), Vector2(0.4, 1.05)]
const CARRIERS := ["villager_cap", "villager_scarf", "villager_old", "villager_m3", "villager_f2", "villager_f3"]
const WALK_SPEED := 3.2

var level: Level
var site_x := 0.0
var start_t := 5.0
var started := false
var complete := false
var _kinds: Array[String] = []
var _next := 0
var _stopped := false
var _carriers: Array = []
var _rng := RandomNumberGenerator.new()
var hp := 90
var cover := Vector2.ZERO        # the x range this barricade covers (set by the level)
var broken := false

func setup(l: Level, x: float, seed_v: int) -> void:
	level = l
	site_x = x
	add_to_group("barricade_site")
	_rng.seed = seed_v
	start_t = _rng.randf_range(3.0, 22.0)
	var b := BOTTOM.duplicate()
	b.shuffle()
	var t := TOP.duplicate()
	t.shuffle()
	for i in SLOTS.size():
		if i < 4:
			_kinds.append(b[i])
		elif i < 7:
			_kinds.append(b[(i) % b.size()] if i % 2 == 0 else t[i % t.size()])
		else:
			_kinds.append(t[i % t.size()])

func _process(_delta: float) -> void:
	if complete or started or Game.state != Game.State.PLAY or Game.phase >= 2:
		return
	var pl := Game.player as Node3D
	if Game.time >= start_t and pl and absf(pl.global_position.x - site_x) < 90.0:
		started = true
		for i in _rng.randi_range(2, 3):
			_builder(i)

# ------------------------------------------------------------------ pieces

func _slot_pos(slot: int) -> Vector3:
	var s: Vector2 = SLOTS[slot]
	return Vector3(site_x + s.x, s.y, 0.95 + _rng.randf_range(-0.1, 0.1))

func _make_piece(kind: String) -> Node3D:
	var m := Art.model("junk_" + kind)
	if m == null:
		m = Node3D.new()
	m.scale = Vector3.ONE * SCALE.get(kind, 1.0)
	return m

func _pile_rotation(kind: String) -> Vector3:
	var roll := _rng.randf_range(10.0, 35.0) * (1.0 if _rng.randf() < 0.5 else -1.0) if kind in FLAT else _rng.randf_range(-8.0, 8.0)
	return Vector3(0, _rng.randf_range(-18.0, 18.0), roll)

func _place(piece: Node3D, slot: int, kind: String) -> void:
	var p := _slot_pos(slot)
	if piece.get_parent():
		piece.reparent(self, true)
	else:
		add_child(piece)
	piece.global_position = p
	piece.rotation_degrees = _pile_rotation(kind)
	Fx.burst(p + Vector3(0, 0.2, 0), Color(0.7, 0.62, 0.45), 5, 2.0, 0.08, 0.5, 6.0)

# ------------------------------------------------------------------ builders

func _make_carrier(kind: String) -> Node3D:
	var c := Node3D.new()
	var model := Art.model(CARRIERS[_rng.randi() % CARRIERS.size()])
	if model == null:
		model = Node3D.new()
	var gp := model.get_node_or_null("GunPivot") as Node3D
	if gp:
		gp.visible = false
	c.add_child(model)
	c.set_meta("model", model)
	c.set_meta("loco", Locomotion.new(model, "villager"))      # proper steps, bent knees, a little lean
	var junk := _make_piece(kind)
	junk.scale *= 0.8
	junk.position = Vector3(0.45, 1.05, 0)
	c.add_child(junk)
	c.set_meta("junk", junk)
	level.add_child(c)
	_carriers.append(c)
	return c

func _walk(c: Node3D, to: Vector3) -> void:
	if not is_instance_valid(c):
		return
	var from := c.position
	var dist := from.distance_to(to)
	if dist < 0.05:
		return
	var dur := dist / WALK_SPEED
	var model := c.get_meta("model") as Node3D
	var dir := signf(to.x - from.x)
	if absf(to.x - from.x) > 0.1:
		model.scale.x = dir
		var junk: Node3D = c.get_meta("junk") as Node3D if c.has_meta("junk") else null
		if is_instance_valid(junk):
			junk.position.x = 0.45 * dir
	var loco := c.get_meta("loco") as Locomotion
	var face := dir if absf(to.x - from.x) > 0.1 else signf(model.scale.x)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(c):
			return
		c.position = from.lerp(to, t)
		loco.update(get_physics_process_delta_time(), WALK_SPEED, true, 0.0)
		loco.apply(signf(face)), 0.0, 1.0, dur)
	await tw.finished

func _builder(idx: int) -> void:
	await get_tree().create_timer(idx * 2.2).timeout
	while not complete and not _stopped and _next < SLOTS.size():
		var slot := _next
		_next += 1
		var kind := _kinds[slot]
		var door_x := level.nearest_door(site_x)
		var door_z := level.door_z(door_x)
		var c := _make_carrier(kind)
		c.position = Vector3(door_x, 0.0, door_z)       # out of the front door, down the garden path, through the gate
		await _walk(c, Vector3(door_x, 0.0, 0.6))
		if _stopped or not is_instance_valid(c):
			return
		await _walk(c, Vector3(site_x + SLOTS[slot].x * 0.6, 0.0, 0.6))
		if _stopped or not is_instance_valid(c):
			return
		var junk := c.get_meta("junk") as Node3D
		c.remove_meta("junk")
		var from := junk.global_position
		junk.reparent(self, true)
		var to := _slot_pos(slot)
		var rot := _pile_rotation(kind)
		var tw := create_tween()
		tw.tween_property(junk, "global_position", to, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(junk, "rotation_degrees", rot, 0.3)
		Sfx.play_at("rummage", site_x, -6.0, 0.8)
		await tw.finished
		Fx.burst(to + Vector3(0, 0.2, 0), Color(0.7, 0.62, 0.45), 5, 2.0, 0.08, 0.5, 6.0)
		await _walk(c, Vector3(site_x + SLOTS[slot].x * 0.6, 0.0, 0.6))
		await _walk(c, Vector3(door_x, 0.0, 0.6))
		await _walk(c, Vector3(door_x, 0.0, door_z))
		if is_instance_valid(c):
			_carriers.erase(c)
			c.queue_free()
		if slot == SLOTS.size() - 1 or _next >= SLOTS.size():
			pass
	if _next >= SLOTS.size() and not complete:
		complete = true
		level.activate_cover_at(site_x)      # a finished barricade is cover straight away, not only after the first minute

# Phase 2 arrives: whatever is still missing is stacked up at once.
func finish(instant := false) -> void:
	_stopped = true
	complete = true
	level.activate_cover_at(site_x)
	for c in _carriers:
		if is_instance_valid(c):
			c.queue_free()
	_carriers.clear()
	var pl := Game.player as Node3D
	var near := pl != null and absf(pl.global_position.x - site_x) < 60.0 and not instant
	for slot in range(_next if started else 0, SLOTS.size()):
		var kind := _kinds[slot]
		var piece := _make_piece(kind)
		add_child(piece)
		var p := _slot_pos(slot)
		piece.global_position = p
		piece.rotation_degrees = _pile_rotation(kind)
		if near:
			var base := piece.scale
			piece.scale = base * 0.05
			var tw := create_tween()
			tw.tween_interval(_rng.randf_range(0.0, 1.5))
			tw.tween_property(piece, "scale", base, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_next = SLOTS.size()

# ------------------------------------------------------------------ damage

# An alien bolt landed in the finished barricade.
func take_hit(dmg: int) -> void:
	if broken or not complete:
		return
	hp -= dmg
	for c in get_children():
		if c is Node3D:
			var n := c as Node3D
			var tw := n.create_tween()
			tw.tween_property(n, "position:x", n.position.x + randf_range(-0.04, 0.04), 0.04)
			tw.tween_property(n, "position:x", n.position.x, 0.1)
	if hp <= 0:
		_collapse()

# The pile bursts apart, the cover is gone and the neighbours behind it run for their houses.
func _collapse() -> void:
	broken = true
	Fx.debris(Vector3(site_x, 0.8, 0.9), 1.0)
	Fx.debris(Vector3(site_x, 0.8, 0.9), -1.0)
	Fx.burst(Vector3(site_x, 0.6, 0.9), Color(0.7, 0.62, 0.45), 16, 4.0, 0.2, 0.9, 3.0)
	Game.add_shake(0.2)
	Sfx.play_at("barricade_break", site_x, -2.0, 0.8)
	for c in get_children():
		if c is Node3D:
			var n := c as Node3D
			var ang := randf() * TAU
			Destructible.throw_piece(n, n.position, Vector3(cos(ang) * randf_range(1.0, 3.0), 0, sin(ang) * 0.5), randf_range(2.0, 4.5), 0.12, Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)))
	if cover != Vector2.ZERO:
		Game.covers.erase(cover)
		level._pending_covers.erase(cover)
		for m in level._cover_marks.duplicate():
			if absf(float(m.mid) - site_x) < 0.6:
				(m.node as Node3D).visible = false
				level._cover_marks.erase(m)
		var pl := Game.player as Player
		if pl:
			pl.lose_cover(cover)
	var door_x := level.nearest_door(site_x)
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as Npc
		if npc and npc.protected and npc.global_position.x >= site_x - 2.0 and npc.global_position.x <= site_x + 2.0:
			npc.flee_to_house(door_x, level.door_z(door_x))
