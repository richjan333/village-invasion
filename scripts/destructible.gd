class_name Destructible
extends RefCounted
# Breakable cover on the square: sandbag walls, planters and car wrecks take damage from the hero's pellets and the aliens' bolts, show it in stages
# (shake, sag, chips) and finally collapse into rubble that no longer blocks movement or shots. The aliens' navigation is re-baked after a collapse.
# The collider stays a plain Solid; hp and the visual nodes live in its metadata, so the baked scenery needs no changes.

const STAGES := [0.66, 0.33]
static var _level: Level
static var _rebake_pending := false

static func setup(L: Level) -> void:
	_level = L
	var solids := L.find_children("*", "Solid", true, false)
	# Explicit roots prevent facade/paving details near a cover from being removed.
	# They are generated in both scenery modes, then paired with baked Solids by X/Z.
	var visuals := L.get_tree().get_nodes_in_group("square_cover_visual")
	for t in Square.COVER:
		var at := Vector3(t[1], 0.0, t[2])
		var so: Solid = null
		for s in solids:
			var sp := (s as Solid).global_position
			if absf(sp.x - at.x) < 0.1 and absf(sp.z - at.z) < 0.1 and sp.y > 0.0:
				so = s as Solid
				break
		if so == null:
			push_error("Missing square cover collider at %s" % at)
			continue
		var vis: Array[Node3D] = []
		for v in visuals:
			var vp: Vector3 = v.global_position
			if absf(vp.x - at.x) < 0.1 and absf(vp.z - at.z) < 0.1:
				vis.append(v)
		if vis.size() != 1:
			push_error("Expected one visual root for cover at %s, found %d" % [at, vis.size()])
		so.set_meta("hp", t[3])
		so.set_meta("max_hp", t[3])
		so.set_meta("kind", t[0])
		so.set_meta("vis", vis)
		so.set_meta("stage", 0)
		for v in vis:
			if not v.has_meta("original_scale"):
				v.set_meta("original_scale", v.scale)

# True if the collider is breakable cover (so the caller skips its own "spark on a wall" effect).
static func is_cover(collider: Object) -> bool:
	return is_instance_valid(collider) and collider.has_meta("hp")

static func hit(collider: Object, pos: Vector3, dmg: int) -> bool:
	if not is_cover(collider) or not is_instance_valid(collider):
		return false
	var so := collider as Solid
	var hp: int = so.get_meta("hp") - dmg
	so.set_meta("hp", hp)
	var vis: Array = so.get_meta("vis")
	var kind: String = so.get_meta("kind")
	Fx.burst(pos, Color(0.7, 0.62, 0.45) if kind != "wreck" else Color(1.0, 0.85, 0.5), 4, 2.5, 0.05, 0.35)
	for v in vis:
		if is_instance_valid(v):
			var node3d := v as Node3D
			var tw := node3d.create_tween()
			var base: Vector3 = node3d.get_meta("original_scale", node3d.scale)
			tw.tween_property(node3d, "scale", base * Vector3(1.04, 0.95, 1.04), 0.04)
			tw.tween_property(node3d, "scale", base, 0.12)
	if hp <= 0:
		_collapse(so, pos)
		return true
	var frac := float(hp) / float(so.get_meta("max_hp"))
	var stage: int = so.get_meta("stage")
	if stage < STAGES.size() and frac <= STAGES[stage]:
		so.set_meta("stage", stage + 1)
		Fx.debris(pos + Vector3(0, 0.4, 0), 1.0)
		for v in vis:
			if is_instance_valid(v):
				var n := v as Node3D
				n.position.y -= 0.06 * (stage + 1)      # sinks and leans a little with every stage
				n.rotation.z += randf_range(-0.07, 0.07)
				n.rotation.x += randf_range(-0.05, 0.05)
		if kind == "wreck":
			Fx.burst(so.global_position + Vector3(0, 1.0, 0), Color(0.2, 0.2, 0.22), 6, 1.0, 0.18, 1.2, -0.8)      # smoke from under the bonnet
	return true

static func _collapse(so: Solid, _pos: Vector3) -> void:
	var kind: String = so.get_meta("kind")
	var at := so.global_position
	var size := so.size
	so.collision_layer = 0
	for c in so.get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
	for v in so.get_meta("vis"):
		if is_instance_valid(v):
			(v as Node3D).queue_free()
	if _level:
		match kind:
			"bags":
				_burst_bags(at, size, so.rotation.y)
			"planter":
				_burst_planter(at, size)
			_:
				_burn_out(at, size, so.rotation.y)
	so.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	so.remove_meta("hp")
	_schedule_rebake()

# A thrown piece: flies on a parabola from `from` with horizontal velocity `vel` and vertical speed `vy`, spins, and lies where it lands.
static var _settle_pending := {}

static func _settle_piece(n: Node3D) -> void:
	if not is_instance_valid(_level): return
	var name_ := "SettledDebris_%d_%d" % [floori(n.global_position.x / 16), floori(n.global_position.z / 16)]
	var batch := _level.get_node_or_null(name_) as Node3D
	if batch == null:
		batch = Node3D.new()
		batch.name = name_
		_level.add_child(batch)
	n.reparent(batch)
	if _settle_pending.has(name_): return
	_settle_pending[name_] = true
	_level.get_tree().create_timer(.25).timeout.connect(func():
		_settle_pending.erase(name_)
		if is_instance_valid(batch):
			Art.merge_static(batch, [])
			for mesh: MeshInstance3D in batch.find_children("*", "MeshInstance3D", true, false):
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mesh.visibility_range_end = 70)

static func throw_piece(n: Node3D, from: Vector3, vel: Vector3, vy: float, rest_y: float, spin: Vector3) -> void:
	var g := 14.0
	var dur := (vy + sqrt(vy * vy + 2.0 * g * maxf(from.y - rest_y, 0.0))) / g
	n.position = from
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rot0 := n.rotation
	var tw := n.create_tween()
	tw.tween_method(func(t: float):
		var tt := t * dur
		n.position = Vector3(from.x + vel.x * tt, from.y + vy * tt - 0.5 * g * tt * tt, from.z + vel.z * tt)
		n.rotation = rot0 + spin * t, 0.0, 1.0, dur)
	tw.tween_callback(func():
		n.position.y = rest_y
		if n.get_meta("impact_dust", false):
			Fx.burst(n.global_position, Color(0.72, 0.62, 0.42), 4, 1.0, 0.06, 0.3, 5.0)
		_settle_piece(n))

static func _sand() -> Color:
	return [Color(0.78, 0.66, 0.4), Color(0.7, 0.58, 0.34), Color(0.82, 0.72, 0.48), Color(0.62, 0.52, 0.32)][randi() % 4]

# Sandbags: the wall bursts into single bags that fly apart and stay lying around, with sand spilled between them.
static func _burst_bags(at: Vector3, size: Vector3, yaw: float) -> void:
	Fx.burst(at + Vector3(0, 0.7, 0), Color(0.78, 0.68, 0.45), 18, 4.0, 0.2, 1.0, 3.0)
	Fx.burst(at + Vector3(0, 0.5, 0), Color(0.62, 0.52, 0.32), 10, 3.0, 0.1, 0.8, 8.0)
	Game.add_shake(0.14)
	Sfx.play_at("bag_break", at.x, -2.5, 0.9)
	var basis := Basis(Vector3.UP, yaw)
	for i in 14:
		var local := Vector3(randf_range(-size.x * 0.4, size.x * 0.4), randf_range(0.2, 1.2), randf_range(-size.z * 0.3, size.z * 0.3))
		var bag := Block.cyl(Vector3.ZERO, 0.2, 0.6, _sand(), true)
		bag.scale = Vector3(1.0, 1.0, randf_range(0.8, 1.1))
		bag.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		_level.add_child(bag)
		bag.set_meta("impact_dust", i == 0)
		var out := basis * Vector3(local.x, 0.0, local.z).normalized() * randf_range(1.5, 3.8)
		throw_piece(bag, at + basis * local, out, randf_range(2.5, 5.5), 0.2, Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)))
	for i in 3:      # the torn ones: a bag lying flat with the sand run out of it
		var torn := Block.box(at + basis * Vector3(randf_range(-1.4, 1.4), 0.04, randf_range(-0.7, 0.7)), Vector3(0.7, 0.07, 0.45), Color(0.66, 0.55, 0.34))
		torn.rotation.y = randf() * TAU
		_level.add_child(torn)
		_settle_piece(torn)
	var spill := Block.cyl(at + Vector3(0, 0.02, 0), 1.3, 0.04, Color(0.74, 0.64, 0.42), false)
	spill.scale = Vector3(1.0, 1.0, 0.55)
	spill.rotation.y = yaw
	_level.add_child(spill)
	_settle_piece(spill)

# Concrete planter: slabs and lumps of concrete fly out, soil and a green tuft stay on the ground.
static func _burst_planter(at: Vector3, size: Vector3) -> void:
	Fx.burst(at + Vector3(0, 0.8, 0), Color(0.62, 0.6, 0.57), 16, 4.0, 0.2, 1.0, 3.0)
	Fx.burst(at + Vector3(0, 1.0, 0), Color(0.35, 0.25, 0.15), 10, 3.5, 0.1, 0.8, 8.0)
	Game.add_shake(0.14)
	Sfx.play_at("hit", at.x, -3.0, 0.5)
	for i in 10:
		var d := randf_range(0.18, 0.5)
		var chunk := Block.box(Vector3.ZERO, Vector3(d, d * randf_range(0.5, 1.0), d * randf_range(0.6, 1.3)), Color(0.6, 0.58, 0.55) if i % 3 else Color(0.5, 0.48, 0.46))
		chunk.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		_level.add_child(chunk)
		chunk.set_meta("impact_dust", i == 0)
		var ang := randf() * TAU
		throw_piece(chunk, at + Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 1.4), randf_range(-0.4, 0.4)), Vector3(cos(ang), 0, sin(ang)) * randf_range(1.5, 3.5), randf_range(2.5, 5.0), d * 0.3, Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)))
	var soil := Block.cyl(at + Vector3(0, 0.02, 0), 1.2, 0.05, Color(0.3, 0.22, 0.14), false)
	soil.scale = Vector3(1.0, 1.0, 0.6)
	_level.add_child(soil)
	_settle_piece(soil)
	for k in 3:
		var tuft := Block.box(at + Vector3(randf_range(-0.9, 0.9), 0.1, randf_range(-0.5, 0.5)), Vector3(0.35, 0.2, 0.3), Color(0.3, 0.5, 0.26))
		tuft.rotation.y = randf() * TAU
		_level.add_child(tuft)
		_settle_piece(tuft)
	var base := Block.box(at + Vector3(0, 0.12, 0), Vector3(size.x * 0.8, 0.24, size.z * 0.8), Color(0.55, 0.53, 0.5))      # the broken plinth
	base.rotation = Vector3(randf_range(-0.05, 0.05), randf() * 0.2, randf_range(-0.05, 0.05))
	_level.add_child(base)
	_settle_piece(base)

# Car wreck: explodes and stays as a black burnt-out shell on its rims that smokes for a while.
static func _burn_out(at: Vector3, size: Vector3, yaw: float) -> void:
	Fx.explosion(at + Vector3(0, 0.6, 0), Color(1.0, 0.45, 0.15), 1.3)
	Game.add_shake(0.3)
	var hull := Node3D.new()
	hull.position = at
	hull.rotation.y = yaw
	_level.add_child(hull)
	var char := Color(0.1, 0.09, 0.1)
	hull.add_child(Block.box(Vector3(0, 0.42, 0), Vector3(size.x * 0.78, 0.5, size.z * 0.75), char))
	var roof := Block.box(Vector3(-0.1, 0.85, 0), Vector3(size.x * 0.4, 0.34, size.z * 0.68), Color(0.16, 0.14, 0.14))
	roof.rotation.z = 0.06
	hull.add_child(roof)
	for wx in [-1.2, 1.2]:
		for wz in [-0.85, 0.85]:
			hull.add_child(Block.cyl(Vector3(wx, 0.28, wz), 0.28, 0.2, Color(0.05, 0.05, 0.05), false))
	var rust := Block.box(Vector3(0.7, 0.7, 0.2), Vector3(0.8, 0.06, 0.6), Color(0.35, 0.18, 0.1))      # the bonnet blown open
	rust.rotation.z = -0.6
	hull.add_child(rust)
	_settle_piece(hull)
	var tw := hull.create_tween()
	tw.set_loops(5)
	tw.tween_callback(func(): Fx.burst(at + Vector3(0, 0.9, 0), Color(0.3, 0.3, 0.33), 4, 1.2, 0.22, 1.5, -1.4))
	tw.tween_interval(0.9)

static func _schedule_rebake() -> void:
	if _rebake_pending or not is_instance_valid(_level):
		return
	_rebake_pending = true
	await _level.get_tree().create_timer(0.3).timeout      # several pieces collapsing together are baked once
	_rebake_pending = false
	if is_instance_valid(_level) and _level.is_inside_tree():
		Square.rebake_nav(_level)
