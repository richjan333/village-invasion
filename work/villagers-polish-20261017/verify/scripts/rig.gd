class_name Rig
extends RefCounted
# Two-segment legs without touching the models: every leg mesh (one piece: jeans + shoe) gets a tiny 2-bone skeleton (thigh at the hip pivot, shin at the knee) and
# smooth skin weights, so the knee can bend like a rubber hose. The bone poses are driven by Locomotion; the materials and outlines are untouched.

static var _cache := {}
const KNEE := 0.5          # knee height as a fraction of the way from the hip pivot down to the foot
const BLEND := 0.22        # half-height of the smooth zone around the knee, as a fraction of the leg length

# Adds the skeleton to LegL / LegR of a freshly loaded character (once). Returns true when it did.
static func split_legs(root: Node3D) -> bool:
	var did := false
	for pname in ["LegL", "LegR"]:
		var piv := root.get_node_or_null(pname) as Node3D
		if piv == null or piv.has_meta("knee_skel"):
			continue
		var meshes: Array = []
		for c in piv.get_children():
			if c is MeshInstance3D:
				meshes.append(c)
		if meshes.is_empty():
			continue
		var lo := 1e9
		for mi in meshes:
			lo = minf(lo, (mi as MeshInstance3D).get_aabb().position.y)
		var leg_len := -lo
		if leg_len < 0.2:
			continue
		var knee_y := -leg_len * KNEE
		var skel := Skeleton3D.new()
		skel.name = "KneeSkel"
		skel.add_bone("thigh")
		skel.add_bone("shin")
		skel.set_bone_parent(1, 0)
		skel.set_bone_rest(0, Transform3D.IDENTITY)
		skel.set_bone_rest(1, Transform3D(Basis(), Vector3(0, knee_y, 0)))
		skel.reset_bone_poses()
		piv.add_child(skel)
		var skin := skel.create_skin_from_rest_transforms()
		for mi in meshes:
			var m := mi as MeshInstance3D
			var overrides: Array = []
			for s in m.mesh.get_surface_count():
				overrides.append(m.get_surface_override_material(s))
			var ck := "%d|%.3f" % [m.mesh.get_instance_id(), knee_y]
			if not _cache.has(ck):
				_cache[ck] = _weighted(m.mesh, knee_y, leg_len * BLEND)       # the weighted copy is shared by every character made from the same model
			m.mesh = _cache[ck]
			for s in overrides.size():
				m.set_surface_override_material(s, overrides[s])
			m.reparent(skel, false)
			m.skin = skin
			m.skeleton = NodePath("..")
		piv.set_meta("knee_skel", skel)
		did = true
	return did

# A copy of the mesh with bone indices / weights: 0 = thigh above the knee, 1 = shin below, linear across the blend zone.
static func _weighted(src: Mesh, knee_y: float, blend: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(verts.size() * 4)
		weights.resize(verts.size() * 4)
		for i in verts.size():
			var w_shin := clampf((knee_y + blend - verts[i].y) / (2.0 * blend), 0.0, 1.0)
			bones[i * 4] = 0
			bones[i * 4 + 1] = 1
			weights[i * 4] = 1.0 - w_shin
			weights[i * 4 + 1] = w_shin
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arrays, [], {}, 0)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_surface_name(s) if src.has_method("surface_get_surface_name") else "")
	return out

static func knee_skeleton(leg_pivot: Node3D) -> Skeleton3D:
	return leg_pivot.get_meta("knee_skel") as Skeleton3D if (leg_pivot != null and leg_pivot.has_meta("knee_skel")) else null

# Bend the knee of a leg by `flex` radians (positive: the shin swings back, like a real knee).
static func set_knee(leg_pivot: Node3D, flex: float) -> void:
	var sk := knee_skeleton(leg_pivot)
	if sk:
		sk.set_bone_pose_rotation(1, Quaternion(Vector3(0, 0, 1), -flex))
