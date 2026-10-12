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
	var visuals: Array[Node3D] = []
	for c in L.find_children("*", "Node3D", true, false):
		if c is Solid or c is Light3D or c is NavigationRegion3D:
			continue
		if c.get_parent() == L or (c.get_parent() != null and c.get_parent().name == "Scenery"):
			visuals.append(c as Node3D)
	for t in Square.COVER:
		var at := Vector3(t[1], 0.0, t[2])
		var so: Solid = null
		for s in solids:
			var sp := (s as Solid).global_position
			if absf(sp.x - at.x) < 0.1 and absf(sp.z - at.z) < 0.1 and sp.y > 0.0:
				so = s as Solid
				break
		if so == null:
			continue
		var vis: Array[Node3D] = []
		for v in visuals:
			var vp := v.global_position
			if absf(vp.x - at.x) < 0.1 and absf(vp.z - at.z) < 0.1:
				vis.append(v)
		so.set_meta("hp", t[3])
		so.set_meta("max_hp", t[3])
		so.set_meta("kind", t[0])
		so.set_meta("vis", vis)
		so.set_meta("stage", 0)

# True if the collider is breakable cover (so the caller skips its own "spark on a wall" effect).
static func is_cover(collider: Object) -> bool:
	return collider != null and collider.has_meta("hp")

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
			var tw := (v as Node3D).create_tween()
			var base: Vector3 = (v as Node3D).scale
			tw.tween_property(v, "scale", base * Vector3(1.04, 0.95, 1.04), 0.04)
			tw.tween_property(v, "scale", base, 0.12)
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

static func _collapse(so: Solid, pos: Vector3) -> void:
	var kind: String = so.get_meta("kind")
	var at := so.global_position
	var size := so.size
	if kind == "wreck":
		Fx.explosion(at + Vector3(0, 0.6, 0), Color(1.0, 0.45, 0.15), 1.1)
		Game.add_shake(0.3)
	else:
		Fx.debris(at + Vector3(0, 0.5, 0), 1.0)
		Fx.debris(at + Vector3(0, 0.5, 0), -1.0)
		Game.add_shake(0.12)
	so.collision_layer = 0
	for c in so.get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", true)
	for v in so.get_meta("vis"):
		if is_instance_valid(v):
			var n := v as Node3D
			var tw := n.create_tween()      # the pieces drop into the paving and vanish; the rubble stays
			tw.tween_property(n, "position:y", n.position.y - 2.5, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(n, "rotation:z", n.rotation.z + randf_range(-0.4, 0.4), 0.5)
			tw.tween_callback(n.queue_free)
	if _level:
		var rubble_col := Color(0.30, 0.27, 0.25) if kind != "wreck" else Color(0.12, 0.11, 0.12)
		var rb := Block.box(Vector3(at.x, 0.1, at.z), Vector3(size.x * 0.9, 0.2, size.z * 1.1), rubble_col)
		_level.add_child(rb)
	so.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	so.remove_meta("hp")
	_schedule_rebake()

static func _schedule_rebake() -> void:
	if _rebake_pending or _level == null:
		return
	_rebake_pending = true
	await _level.get_tree().create_timer(0.3).timeout      # several pieces collapsing together are baked once
	_rebake_pending = false
	Square.rebake_nav(_level)
