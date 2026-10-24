class_name FenceDamage
extends RefCounted
# Stray alien bolts (the ones that miss the hero fly on into the gardens) chew up the garden fences: three hits wobble, sag and finally topple a fence piece.
# The fence pieces are Props of the loaded scenery tagged in the group "fence_piece" (see Level._load_scenery); they have no colliders, so the bolt is tested by position.

const MAX_HP := 3
const Z_BAND := 0.45      # a bolt within this distance of the fence plane (z of the piece) hits it

static func tag(root: Node) -> int:
	var n := 0
	for c in Level.scenery_nodes(root):
		if c is Prop and (c as Prop).model.begins_with("fence"):
			c.add_to_group("fence_piece")
			c.set_meta("hp", MAX_HP)
			n += 1
	return n

# True when the bolt at `pos` struck a fence piece (the caller removes the bolt).
static func hit(tree: SceneTree, pos: Vector3, dmg: int) -> bool:
	if pos.y > 1.5 or pos.y < 0.0:
		return false
	for f in tree.get_nodes_in_group("fence_piece"):
		var p := f as Node3D
		if p == null or not p.visible or p.get_meta("hp", 0) <= 0:
			continue
		var half := 1.0 * p.scale.x
		if absf(pos.x - p.global_position.x) > half or absf(pos.z - p.global_position.z) > Z_BAND:
			continue
		var hp: int = int(p.get_meta("hp")) - maxi(1, dmg / 8)
		p.set_meta("hp", hp)
		Fx.burst(pos, Color(0.78, 0.7, 0.55), 6, 2.0, 0.06, 0.4)
		_react(p, hp)
		return true
	return false

static func _react(p: Node3D, hp: int) -> void:
	var tw := p.create_tween()
	var rot0 := p.rotation
	if hp > 0:
		var lean := 0.07 * float(MAX_HP - hp)
		tw.tween_property(p, "rotation:z", rot0.z + lean * 1.8, 0.05)
		tw.tween_property(p, "rotation:z", rot0.z + lean, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	Fx.debris(p.global_position + Vector3(0, 0.5, 0), 1.0)
	tw.tween_property(p, "rotation:z", rot0.z + 1.45, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(p, "position:y", p.position.y - 0.12, 0.35)
	tw.tween_callback(func(): Fx.burst(p.global_position + Vector3(0, 0.15, 0), Color(0.6, 0.55, 0.45), 8, 1.8, 0.1, 0.6, -0.4))
