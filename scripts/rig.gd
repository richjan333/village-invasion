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

# The same trick for a rigid arm that points along +z from its shoulder pivot (the Committee officials, N1 in the playtest: "no elbows"):
# a 2-bone skeleton (upper arm at the pivot, forearm at the elbow), weights blended along z around the elbow. Returns true when it did.
static func split_arm(piv: Node3D, elbow_frac := 0.48, blend_frac := 0.16) -> bool:
	if piv == null or piv.has_meta("elbow_skel"):
		return false
	var meshes: Array = []
	for c in piv.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:      # the baked arm; boxes (a pen) just ride on the forearm
			meshes.append(c)
	if meshes.is_empty():
		return false
	var hi := -1e9
	for mi in meshes:
		var box := (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		hi = maxf(hi, box.end.z)
	if hi < 0.2:
		return false
	var elbow_z := hi * elbow_frac
	var skel := Skeleton3D.new()
	skel.name = "ElbowSkel"
	skel.add_bone("upper")
	skel.add_bone("fore")
	skel.set_bone_parent(1, 0)
	skel.set_bone_rest(0, Transform3D.IDENTITY)
	skel.set_bone_rest(1, Transform3D(Basis(), Vector3(0, 0, elbow_z)))
	skel.reset_bone_poses()
	piv.add_child(skel)
	var skin := skel.create_skin_from_rest_transforms()
	for mi in meshes:
		var m := mi as MeshInstance3D
		var overrides: Array = []
		for s in m.mesh.get_surface_count():
			overrides.append(m.get_surface_override_material(s))
		var ck := "arm|%d|%.3f" % [m.mesh.get_instance_id(), elbow_z]
		if not _cache.has(ck):
			_cache[ck] = _weighted_z(m.mesh, m.transform, elbow_z, hi * blend_frac)
		m.mesh = _cache[ck]
		for s in overrides.size():
			m.set_surface_override_material(s, overrides[s])
		var t := m.transform
		m.reparent(skel, false)
		m.transform = t
		m.skin = skin
		m.skeleton = NodePath("..")
	# whatever else hangs on the arm (the hand marker, a stamp, a pen) moves with the forearm
	var fore := BoneAttachment3D.new()
	fore.name = "Forearm"
	fore.bone_name = "fore"
	skel.add_child(fore)
	for c in piv.get_children():
		if c != skel and c is Node3D:
			c.reparent(fore, true)
	piv.set_meta("elbow_skel", skel)
	return true

static func _weighted_z(src: Mesh, xf: Transform3D, elbow_z: float, blend: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(verts.size() * 4)
		weights.resize(verts.size() * 4)
		for i in verts.size():
			var z := (xf * verts[i]).z
			var w := clampf((z - (elbow_z - blend)) / (2.0 * blend), 0.0, 1.0)
			bones[i * 4] = 0
			bones[i * 4 + 1] = 1
			weights[i * 4] = 1.0 - w
			weights[i * 4 + 1] = w
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arrays, [], {}, 0)
		out.surface_set_material(s, src.surface_get_material(s))
	return out

# Bend the elbow by `flex` radians (positive: the forearm lifts, like a real elbow).
static func set_elbow(arm_pivot: Node3D, flex: float) -> void:
	if arm_pivot == null or not arm_pivot.has_meta("elbow_skel"):
		return
	(arm_pivot.get_meta("elbow_skel") as Skeleton3D).set_bone_pose_rotation(1, Quaternion(Vector3(1, 0, 0), -flex))
