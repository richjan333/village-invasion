extends RefCounted
# Authored damage increases along the family-house street.
const FENCES := {116.4: -25.0, 280.0: -48.0, 295.8: -65.0, 299.8: -78.0}
const HOUSES := [282.0, 295.8]

static func apply(level: Level) -> void:
	if "--no-housedamage" in OS.get_cmdline_user_args():
		return
	var candidates: Array = []
	if is_instance_valid(level._scene_root) and level._scene_root.is_inside_tree():
		for n in Level.scenery_nodes(level._scene_root):
			if n is Prop and n.model == "fence_wire":
				candidates.append(n)
	else:
		for e in level._scenery:
			if e.model == "fence_wire" and is_instance_valid(e.node):
				candidates.append(e.node)
	for n: Node3D in candidates:
		for x: float in FENCES:
			if absf(n.global_position.x - x) < 0.08 and absf(n.global_position.z + 0.7) < 0.08:
				n.rotation_degrees.x = FENCES[x]
				n.set_meta("static_house_damage", true)
	var root := Node3D.new()
	root.name = "HouseStaticDamage"
	level.add_child(root)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.035, 0.027, 0.023, 0.35)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for h in level._houses:
		var hx: float = h[1]
		if not HOUSES.any(func(x): return absf(x - hx) < 0.08):
			continue
		var sign_x := -1.0 if h[3] else 1.0
		for offset in [-1.9, 0.0]:
			var patch := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(1.25, 0.48)
			patch.mesh = quad
			patch.material_override = mat
			patch.position = Vector3(hx + offset * sign_x, 2.75, -1.29 - level._sb(hx))
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(patch)
