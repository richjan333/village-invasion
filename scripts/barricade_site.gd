class_name BarricadeSite
extends Node3D
# A barricade the neighbours build during the first minute: they carry junk (bikes, beams, planks,
# wire mesh, a wheelbarrow, a garden gnome...) from the nearest house to the spot and pile it up.

const BOTTOM := ["bike", "barrow", "wire", "tire", "mattress", "door"]
const TOP := ["bucket", "chair", "pot", "plates", "radio", "boxes"]
const FLAT := ["beam", "ladder", "door", "planks", "mattress"]
const SCALE := {"bike": 0.85, "beam": 0.9, "planks": 0.9, "wire": 1.0, "tire": 1.0, "barrow": 0.9, "ladder": 0.95, "door": 0.9,
	"mattress": 0.9, "bucket": 1.0, "gnome": 1.0, "chair": 1.0}
# pile slots: x offset, layer height, z offset (0 = on the pavement, 1.5 = out on the road: the pile blocks the street, review wish "wider")
const SLOTS := [Vector3(-1.8, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(-0.3, 0.0, 0.0), Vector3(0.4, 0.0, 0.0), Vector3(1.1, 0.0, 0.0), Vector3(1.8, 0.0, 0.0),
	Vector3(-1.4, 0.55, 0.0), Vector3(-0.5, 0.6, 0.0), Vector3(0.4, 0.6, 0.0), Vector3(1.3, 0.55, 0.0), Vector3(-0.9, 1.05, 0.0), Vector3(0.5, 1.05, 0.0),
	Vector3(-1.6, 0.0, 1.5), Vector3(-0.55, 0.0, 1.5), Vector3(0.55, 0.0, 1.5), Vector3(1.6, 0.0, 1.5), Vector3(-0.5, 0.55, 1.5), Vector3(0.5, 0.55, 1.5)]
const HALF_COVER := 2.4      # the hero is covered within this distance of the pile's middle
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
var _active_by_door := {}
var _rng := RandomNumberGenerator.new()
var hp := 90
var cover := Vector2.ZERO        # the x range this barricade covers (set by the level)
var broken := false
var stage := 0                   # 0 intact, 1 warped, 2 pieces fallen, 3 smoking (last stand)
var _pieces: Array = []          # the piece lying in each slot (null until it is put there)
var _placed := 0
var _warned := false
var _smoke_t := 0.0
var warnings_said := 0
const STAGE_AT := [0.66, 0.38, 0.18]      # remaining hp fraction at which stages 1..3 start
const MAX_HP := 90
const WARN := ["Drží to naposled!", "Střílejí jako diví, schovejte se!", "Ještě jednu salvu a je po nás!", "Kdo má prkno, ať ho sem hodí!"]
const DEFENDER_LINES := ["Na déšť by tu chtělo střechu.", "Svačinu jsem nechal na druhé frontě.", "Tchyně střílí přesněji.", "Zítra to bude lepší. Prý.", "Kdo má čaj, má velení.", "Tohle v branné výchově nebylo.", "Hlavně mi nesahejte na řízek.", "Až bude klid, opravím plot.", "Zákop dobrej, jen táhne na záda.", "Dneska máme přesčas i s invazí.",
	"Mám tu ještě pytel brambor, kdyby došly náboje.", "Kdyby tohle viděl předseda, dá nám odznak.", "Ta věc mi sežrala tašku z Pramenu!",
	"Kájo, pozdravuj mámu!", "Na rohu mají ještě dvě lahve sodovky, kdyby něco.", "Hlavně ať nejde elektrika, dneska dávají Návštěvníky.",
	"Za barikádou je to jako na chalupě, jen víc střílí.", "Já to říkal, že ta světla nad lesem nejsou letadla."]
# C1: one shared rhythm for every barricade (each had its own 12 s timer, so neighbouring piles talked over each other)
# and a shuffled deck, so no line comes back before the others were said (the same two lines four times in 40 s).
static var _deck: Array = []
static var _last_line_ms := -100000
static var _last_defender_line_ms := -12000

func setup(l: Level, x: float, seed_v: int) -> void:
	level = l
	site_x = x
	add_to_group("barricade_site")
	_rng.seed = seed_v
	_pieces.resize(SLOTS.size())
	start_t = _rng.randf_range(1.0, 4.0)
	# C1: each pile has its own few kinds of junk (every pile used to hold all six bottom kinds and looked like the last one)
	var b := _pick(BOTTOM, 4)      # bulky things below (beams and ladders lying flat made a low pile of sticks that did not read as cover)
	var t := _pick(TOP + ["gnome"], 3)
	var top_index := 0
	for i in SLOTS.size():
		if SLOTS[i].y < 0.3:
			_kinds.append(b[i % b.size()])
		elif SLOTS[i].y < 0.8 and i % 2 == 0:
			_kinds.append(b[i % b.size()])
		else:
			_kinds.append(t[top_index % t.size()])
			top_index += 1

# n different items of `from` in a seeded random order.
func _pick(from: Array, n: int) -> Array:
	var pool := from.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, n)

func _process(delta: float) -> void:
	_defender_chatter()
	if stage >= 3 and not broken:
		_smoke_t -= delta
		if _smoke_t <= 0.0:
			_smoke_t = 0.45
			Fx.burst(Vector3(site_x + _rng.randf_range(-0.8, 0.8), 1.0, 0.95), Color(0.45, 0.42, 0.4), 3, 0.8, 0.14, 1.1, -1.5)
	if complete or started or Game.state != Game.State.PLAY or Game.phase >= 2:
		return
	var pl := Game.player as Node3D
	if Game.time >= start_t and pl and absf(pl.global_position.x - site_x) < 90.0:
		started = true
		for i in BUILDERS:
			_builder(i)

func _defender_chatter() -> void:
	if not complete or broken or Game.state != Game.State.PLAY or Game.part2:
		return
	var now := Time.get_ticks_msec()
	if now - _last_defender_line_ms < 12000 or now - _last_line_ms < 7000:
		return
	var player := Game.player as Node3D
	if not is_instance_valid(player):
		return
	for node in get_tree().get_nodes_in_group("npc"):
		var npc := node as Npc
		if npc and npc.protected and not npc.dead and absf(npc.global_position.x - site_x) <= 2.0 and npc.global_position.distance_to(player.global_position) <= 8.0:
			_last_defender_line_ms = now
			_last_line_ms = now
			if _deck.is_empty():
				_deck = DEFENDER_LINES.duplicate()
				_deck.shuffle()
			Game.say("Obránce: " + String(_deck.pop_back()), 2.8)
			return

# ------------------------------------------------------------------ pieces

func _slot_pos(slot: int) -> Vector3:
	var s: Vector3 = SLOTS[slot]
	return Vector3(site_x + s.x, s.y, 0.95 + s.z + _rng.randf_range(-0.1, 0.1))

func _make_piece(kind: String) -> Node3D:
	var m: Node3D
	if kind in ["pot", "plates", "radio", "boxes"]:
		m = Node3D.new()
		match kind:
			"pot":
				_piece_cylinder(m, 0.23, 0.27, Vector3(0, 0.14, 0), Color("777d80"))
				_piece_box(m, Vector3(0.65, 0.05, 0.08), Vector3(0, 0.19, 0), Color("55595a"))
			"plates":
				for i in 4:
					_piece_cylinder(m, 0.25, 0.04, Vector3(0, 0.02 + i * 0.04, 0), Color("e7dfc9"))
			"radio":
				_piece_box(m, Vector3(0.55, 0.32, 0.22), Vector3(0, 0.16, 0), Color("674b36"))
				_piece_box(m, Vector3(0.35, 0.16, 0.02), Vector3(0, 0.17, 0.12), Color("c3b58e"))
			"boxes":
				_piece_box(m, Vector3(0.5, 0.35, 0.4), Vector3(0, 0.175, 0), Color("a78252"))
				_piece_box(m, Vector3(0.38, 0.26, 0.32), Vector3(0.04, 0.48, 0), Color("c09b69"))
	else:
		m = Art.model("junk_" + kind)
	if m == null:
		m = Node3D.new()
	m.scale = Vector3.ONE * SCALE.get(kind, 1.0)
	return m

func _piece_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_piece_mesh(parent, mesh, pos, color)

func _piece_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	_piece_mesh(parent, mesh, pos, color)

func _piece_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	part.material_override = material
	parent.add_child(part)

func _pile_rotation(kind: String, layer := 0.0) -> Vector3:
	var roll := _rng.randf_range(10.0, 35.0) * (1.0 if _rng.randf() < 0.5 else -1.0) if kind in FLAT else _rng.randf_range(-8.0, 8.0)
	if layer >= .8 and kind in FLAT: roll *= .25
	return Vector3(0, _rng.randf_range(-18.0, 18.0), roll)

func _remember(piece: Node3D, slot: int, p: Vector3, rot: Vector3) -> void:
	_pieces[slot] = piece
	piece.set_meta("rest_pos", p)
	piece.set_meta("rest_rot", rot)

func _place(piece: Node3D, slot: int, kind: String) -> void:
	var p := _slot_pos(slot)
	if piece.get_parent():
		piece.reparent(self, true)
	else:
		add_child(piece)
	var rot := _pile_rotation(kind,SLOTS[slot].y)
	p = _support_position(piece,p,rot)
	piece.global_position = p
	piece.rotation_degrees = rot
	Fx.burst(p + Vector3(0, 0.2, 0), Color(0.7, 0.62, 0.45), 5, 2.0, 0.08, 0.5, 6.0)

# ------------------------------------------------------------------ builders

# Walking speeds (m/s), 20 % up on the first version: a neighbour with a load in both arms hurries, the way back is a jog. Heavy / long things (beam, door, mattress, ladder) are slower still.
const CARRY_SPEED := 2.9
const HEAVY_SPEED := 2.4
const EMPTY_SPEED := 4.4
const HOME_SPEED := 5.2
const HEAVY := ["beam", "door", "mattress", "ladder", "barrow"]
const GUN_PARTS := ["barrel", "stock", "Lock_plate_detail", "Shotgun_receiver_and_trigger"]
const BUILDERS := 6

func _make_carrier(kind: String, model_name := "") -> Node3D:
	var c := Node3D.new()
	var base_name: String = model_name if model_name != "" else CARRIERS[_rng.randi() % CARRIERS.size()]
	# the "tuck" body walks with elbows bent and the load against the belly; the older "carry" body (arms straight out) is only a fallback
	var model: Node3D = null
	var rig: HumanRig = null
	if not "--no-rig-villager" in OS.get_cmdline_user_args() and Art.TRIPO_PROPS.has(base_name + "_rig") and kind != "barrow":
		model = Art.model(base_name + "_rig")      # skinned: walks for real with the load in its hands (RigCarrierPose)
		rig = HumanRig.attach_human(model) if model else null
		if rig == null:
			model = null
	for suffix in ["_tuck", "_carry"]:
		if model == null and Art.has_tripo_carrier(base_name + suffix):
			model = Art.model(base_name + suffix)
			model.set_meta("tucked", suffix == "_tuck")
	if model == null:
		model = Art.model(base_name)
	if model == null:
		model = Node3D.new()
	c.add_child(model)
	c.set_meta("model", model)
	c.set_meta("loco", Locomotion.new(model, "hauler" if model.has_meta("tucked") else "carrier"))      # proper steps, bent knees, a lean back under the weight
	c.set_meta("kind", kind)
	# the load is a child of the model (it turns with him) held at the hands: both arms are raised to it, the gun parts are hidden
	var junk := _make_piece(kind)
	junk.scale *= 0.8
	model.add_child(junk)
	c.set_meta("junk", junk)
	_hide_carrier_props(model)
	level.add_child(c)
	var pose: CarrierPose = RigCarrierPose.new(model, junk, kind, rig) if rig else CarrierPose.new(model,junk,kind)
	c.set_meta("pose",pose)
	pose.apply(0.0,c.get_meta("loco"),0.0)
	_carriers.append(c)
	return c

# Hide props, not the hands/sleeves that are part of the same gun rig.
func _hide_carrier_props(model: Node3D) -> void:
	for name_ in GUN_PARTS + ["Walking_stick"]:
		var part := model.find_child(name_,true,false) as Node3D
		if part: part.hide()

func _walk(c: Node3D, to: Vector3, speed: float) -> void:
	if not is_instance_valid(c):
		return
	var from := c.position
	var dist := from.distance_to(to)
	if dist < 0.05: return
	var direction := (to-from).normalized()
	var yaw := atan2(-direction.z,direction.x)
	var loco := c.get_meta("loco") as Locomotion
	var pose := c.get_meta("pose") as CarrierPose
	var tw := c.create_tween()
	c.set_meta("tw",tw)
	if not c.has_meta("heading"):
		c.rotation.y = yaw
		c.set_meta("heading",true)
	else:
		var initial := c.rotation.y
		var angle := absf(wrapf(yaw-initial,-PI,PI))
		if angle > .04:
			tw.tween_method(func(t: float):
				c.rotation.y = lerp_angle(initial,yaw,smoothstep(0,1,t))
				pose.apply(get_process_delta_time(),loco,0.0),0.0,1.0,.22+angle*.14)
	var ramp := minf(.22,dist/speed*.35)
	var duration := dist/speed+ramp
	tw.tween_method(func(elapsed: float):
		var traveled := speed*(elapsed-ramp*.5)
		if elapsed < ramp: traveled = .5*speed*elapsed*elapsed/ramp
		elif elapsed > duration-ramp:
			var remaining := duration-elapsed
			traveled = dist-.5*speed*remaining*remaining/ramp
		c.position = from+direction*traveled
		var current_speed := speed*minf(1.0,minf(elapsed/ramp,(duration-elapsed)/ramp))
		pose.apply(get_process_delta_time(),loco,maxf(0,current_speed)),0.0,duration,duration)
	await tw.finished
	pose.apply(0.0,loco,0.0)

func _carry_speed(kind: String) -> float:
	return HEAVY_SPEED if kind in HEAVY else CARRY_SPEED

func _builder(idx: int) -> void:
	await get_tree().create_timer(idx * 0.9).timeout
	while not complete and not _stopped and _next < SLOTS.size():
		var door_x := level.nearest_door(site_x)
		while not complete and not _stopped and int(_active_by_door.get(door_x, 0)) >= 2:
			await get_tree().process_frame
		if complete or _stopped or _next >= SLOTS.size():
			return
		_active_by_door[door_x] = int(_active_by_door.get(door_x, 0)) + 1
		var slot := _next
		_next += 1
		var kind := _kinds[slot]
		var door_z := level.door_z(door_x)
		var c := _make_carrier(kind)
		c.position = Vector3(door_x, 0.0, door_z)       # out of the front door, down the garden path, through the gate
		c.set_meta("slot", slot)
		var v := _carry_speed(kind)
		var sx: float = SLOTS[slot].x
		var stand := Vector3(site_x + sx - 0.45 * (1.0 if sx >= 0.0 else -1.0), 0.0, 0.6 + SLOTS[slot].z * 0.9)
		await _heave(c)
		for leg in [Vector3(door_x, 0.0, 0.6), Vector3(stand.x, 0.0, 0.6), stand]:
			await _walk(c, leg, v)
			if _stopped:
				_dismiss(c)
				_release_door(door_x)
				return
		await _put_down(c, slot, kind)
		if _stopped:
			_dismiss(c)
			_release_door(door_x)
			return
		for leg in [Vector3(stand.x, 0.0, 0.6), Vector3(door_x, 0.0, 0.6), Vector3(door_x, 0.0, door_z)]:
			await _walk(c, leg, EMPTY_SPEED)
			if _stopped:
				_dismiss(c)
				_release_door(door_x)
				return
		_dismiss(c)
		_release_door(door_x)

func _release_door(door_x: float) -> void:
	_active_by_door[door_x] = maxi(int(_active_by_door.get(door_x, 1)) - 1, 0)

# At the door he hoists the load: a quick crouch, then he straightens with it before setting off.
func _heave(c: Node3D) -> void:
	var pose := c.get_meta("pose") as CarrierPose
	var loco := c.get_meta("loco") as Locomotion
	var tw := c.create_tween()
	c.set_meta("tw",tw)
	tw.tween_method(func(t: float):
		pose.apply(get_process_delta_time(),loco,0.0,.45*sin(PI*t)*(1.0-.4*t)),0.0,1.0,.35)
	await tw.finished
	pose.apply(0.0,loco,0.0)

# The carrier stoops, the load leaves his hands and is set on the pile; his arms drop and he straightens up.
func _put_down(c: Node3D, slot: int, kind: String) -> void:
	var junk := c.get_meta("junk") as Node3D
	var pose := c.get_meta("pose") as CarrierPose
	var loco := c.get_meta("loco") as Locomotion
	var to := _slot_pos(slot)
	var rot := _pile_rotation(kind,SLOTS[slot].y)
	to = _support_position(junk,to,rot)
	var end := Transform3D(Basis.from_euler(rot*PI/180.0).scaled(junk.scale),to)
	var contact := end*((pose.grips[0]+pose.grips[1])*.5)
	var towards := Vector3(contact.x-c.position.x,0,contact.z-c.position.z).normalized()
	if towards.length_squared() < .1: towards = c.basis*Vector3.RIGHT
	var reach_distance := .44
	for arm in pose.arms: reach_distance = minf(reach_distance,(arm.hand as Vector3).length()*1.05)
	var stand := Vector3(contact.x,0,contact.z)-towards*reach_distance
	var initial_pos := c.position
	var adjustment := stand.distance_to(initial_pos)
	var approach_time := maxf(.32,adjustment/(_carry_speed(kind)*.6))
	var facing_yaw := atan2(-towards.z,towards.x)
	var initial_yaw := c.rotation.y
	var bend_amount := clampf((1.0-contact.y)/.75,0,1)
	var tw := c.create_tween()
	c.set_meta("tw",tw)
	tw.tween_method(func(t: float):
		c.rotation.y = lerp_angle(initial_yaw,facing_yaw,smoothstep(0,1,t))
		c.position = initial_pos.lerp(stand,smoothstep(0,1,t))
		pose.apply(get_process_delta_time(),loco,adjustment*6*t*(1-t)/approach_time),0.0,1.0,approach_time)
	await tw.finished
	if _stopped or not is_instance_valid(junk): return
	var start := junk.global_transform
	var lower := c.create_tween()
	c.set_meta("tw",lower)
	lower.tween_method(func(t: float):
		var eased := smoothstep(0,1,t)
		pose.apply(get_process_delta_time(),loco,0.0,eased*bend_amount)
		junk.global_transform = start.interpolate_with(end,eased)
		pose.pose_arms(loco.phase,0.0),0.0,1.0,.55)
	await lower.finished
	if _stopped or not is_instance_valid(junk): return
	# Keep the grip all the way to contact. Release only after the load rests.
	pose.release()
	c.remove_meta("junk")
	c.set_meta("slot", -1)
	junk.reparent(self,true)
	junk.global_transform = end
	_remember(junk,slot,to,rot)
	Sfx.play_at("rummage",site_x,-6.0,.8)
	Fx.burst(to+Vector3(0,.2,0),Color(.7,.62,.45),5,2.0,.08,.5,6.0)
	_placed += 1
	_check_complete()
	loco.style = Locomotion.STYLES["villager"]
	var up := c.create_tween()
	c.set_meta("tw",up)
	up.tween_method(func(t: float):
		pose.apply(get_process_delta_time(),loco,0.0,bend_amount*(1.0-smoothstep(0,1,t))),0.0,1.0,.45)
	await up.finished

func _support_position(piece: Node3D, p: Vector3, rot: Vector3) -> Vector3:
	var basis_ := Basis.from_euler(rot*PI/180.0).scaled(piece.scale)
	var bottom := INF
	for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
		var local := piece.global_transform.affine_inverse()*mesh.global_transform
		for surface in mesh.mesh.get_surface_count():
			for vertex in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				bottom = minf(bottom,(basis_*(local*vertex)).y)
	if bottom != INF: p.y -= bottom
	return p

func _dismiss(c) -> void:      # untyped: the carrier may already have been freed by finish()
	if not is_instance_valid(c):
		return
	_carriers.erase(c)
	c.queue_free()

# Phase 2 starts while he is still on the street: he goes home at a jog and disappears indoors.
func _go_home(c: Node3D) -> void:
	(c.get_meta("loco") as Locomotion).style = Locomotion.STYLES["villager"]
	var door_x := level.nearest_door(site_x)
	var door_z := level.door_z(door_x)
	for leg in [Vector3(door_x, 0.0, 0.6), Vector3(door_x, 0.0, door_z)]:
		await _walk(c, leg, HOME_SPEED)
	_dismiss(c)

# Cover only once the last piece is really lying on the pile, not when the last slot is handed out.
func _check_complete() -> void:
	if not complete and _placed >= SLOTS.size():
		complete = true
		level.activate_cover_at(site_x)      # a finished barricade is cover straight away, not only after the first minute

# Phase 2 arrives: whatever is still missing is stacked up at once.
func finish(instant := false) -> void:
	_stopped = true
	complete = true
	level.activate_cover_at(site_x)
	var pl := Game.player as Node3D
	var near := pl != null and absf(pl.global_position.x - site_x) < 60.0 and not instant
	for c in _carriers.duplicate():
		if not is_instance_valid(c):
			continue
		var held: Node3D = c.get_meta("junk") if c.has_meta("junk") else null
		var slot: int = c.get_meta("slot", -1)
		if held and is_instance_valid(held) and slot >= 0 and _pieces[slot] == null:
			# the load he is holding goes onto the pile where it was meant to go
			c.remove_meta("junk")
			(c.get_meta("pose") as CarrierPose).release()
			held.reparent(self, true)
			var to := _slot_pos(slot)
			var rot := _pile_rotation(String(c.get_meta("kind", "bucket")),SLOTS[slot].y)
			to = _support_position(held,to,rot)
			_remember(held, slot, to, rot)
			if near:
				var t := create_tween()
				t.tween_property(held, "global_position", to, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				t.parallel().tween_property(held, "rotation_degrees", rot, 0.35)
			else:
				held.global_position = to
				held.rotation_degrees = rot
		if near:
			var walk_tw = c.get_meta("tw", null)
			if walk_tw is Tween:
				walk_tw.kill()      # the builder's own walk stops here (its coroutine ends with the carrier)
			(c.get_meta("pose") as CarrierPose).release()
			_go_home(c)
		else:
			c.queue_free()
	if not near:
		_carriers.clear()
	for slot in SLOTS.size():
		if _pieces[slot] != null:
			continue      # already lying there, or flying to its place
		var kind := _kinds[slot]
		var piece := _make_piece(kind)
		add_child(piece)
		var p := _slot_pos(slot)
		var rot := _pile_rotation(kind,SLOTS[slot].y)
		p = _support_position(piece,p,rot)
		piece.global_position = p
		piece.rotation_degrees = rot
		_remember(piece, slot, p, piece.rotation_degrees)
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
	if hp <= 0:
		_collapse()
		return
	var frac := float(hp) / MAX_HP
	while stage < STAGE_AT.size() and frac <= STAGE_AT[stage]:
		stage += 1
		_enter_stage(stage)
	for n in _pieces:
		if n is Node3D and is_instance_valid(n) and not n.has_meta("fallen"):
			_shake(n)

func _stop_tween(n: Node3D) -> void:
	if n.has_meta("tw"):
		var old = n.get_meta("tw")
		if old is Tween and old.is_valid():
			old.kill()

func _shake(n: Node3D) -> void:
	_stop_tween(n)
	var rest: Vector3 = n.get_meta("rest_pos")
	var tw: Tween = n.create_tween()
	n.set_meta("tw", tw)
	tw.tween_property(n, "global_position:x", rest.x + randf_range(-0.04, 0.04), 0.04)
	tw.tween_property(n, "global_position:x", rest.x, 0.1)

func _enter_stage(st: int) -> void:
	Sfx.play_at("barricade_break", site_x, -10.0 - st, 1.0 + 0.1 * st)
	Game.add_shake(0.05 * st)
	if st == 1:
		# warped: the pieces lean and slide out of their places
		for n in _pieces:
			if n is Node3D and is_instance_valid(n):
				_stop_tween(n)
				var rp: Vector3 = n.get_meta("rest_pos") + Vector3(randf_range(-0.1, 0.1), 0, 0)
				var rr: Vector3 = n.get_meta("rest_rot") + Vector3(0, 0, randf_range(8.0, 16.0) * (1.0 if randf() < 0.5 else -1.0))
				n.set_meta("rest_pos", rp)
				n.set_meta("rest_rot", rr)
				var tw: Tween = n.create_tween()
				n.set_meta("tw", tw)
				tw.tween_property(n, "global_position", rp, 0.3)
				tw.parallel().tween_property(n, "rotation_degrees", rr, 0.3)
	elif st == 2:
		# the upper pieces drop to the ground in front of the pile (no new nodes, just the existing ones move)
		var dropped := 0
		for slot in range(SLOTS.size() - 1, -1, -1):
			var n = _pieces[slot]
			if dropped >= 3 or not (n is Node3D) or not is_instance_valid(n) or SLOTS[slot].y < 0.5:
				continue
			dropped += 1
			_stop_tween(n)
			n.set_meta("fallen", true)
			var to := Vector3(n.global_position.x + randf_range(-0.5, 0.5), 0.12, 1.45 + randf_range(0.0, 0.5))
			var tw: Tween = n.create_tween()
			n.set_meta("tw", tw)
			tw.tween_property(n, "global_position", to, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(n, "rotation_degrees", Vector3(randf_range(-20, 20), randf_range(-90, 90), 80.0), 0.35)
			tw.tween_callback(func(): Fx.burst(to, Color(0.7, 0.62, 0.45), 4, 1.5, 0.08, 0.4, 6.0))
	else:
		_warn_neighbours()

# Last stand: a neighbour behind the pile shouts a warning, once per barricade.
func _warn_neighbours() -> void:
	if _warned:
		return
	_warned = true
	var near: Array = []
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as Npc
		if npc and npc.protected and absf(npc.global_position.x - site_x) <= 2.0:
			near.append(npc)
	if near.is_empty():
		return
	var lines := WARN.duplicate()
	lines.shuffle()
	lines.erase(WARN[0])
	lines = [WARN[0]] + lines.slice(0, 2)
	for i in lines.size():
		await get_tree().create_timer(i * 2.4).timeout
		var speaker = near[i % near.size()]
		if broken or not is_instance_valid(speaker) or speaker.dead:
			return
		speaker.say(lines[i], 2.2)
		warnings_said += 1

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
			_stop_tween(n)
			n.remove_meta("fallen")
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
