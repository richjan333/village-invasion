extends RefCounted
# Local interior finish. Runs before grouping so it cannot restyle the village,
# characters or Claude's dynamically created telephone light.
static var bevel_cache := {}

static func apply(level: Level, first_child: int) -> void:
	for node in level.get_children().slice(first_child):
		if node is Block:
			var block := node as Block
			if block.get_meta("house_wood", false):
				block.material_override = Art.visual.material(block.color, 0.82, 0.0, 1)
				block.mesh = beveled_box(block.size)
			elif block.look == Block.Look.PATTERN:
				# Preserve every motif and its UV scale, but reduce competing contrasts.
				var midpoint := block.color.lerp(block.color_b, 0.5)
				block.set_pattern(block.color.lerp(midpoint, 0.22), block.color_b.lerp(midpoint, 0.22), block.pat_mode, block.pat_cell, block.pat_use_xz, block.pat_origin, block.pat_extent, block.pat_seed)
		elif node is OmniLight3D:
			node.light_energy *= 0.8
	# Cold morning spill against the warm practical lamps. No global world changes.
	for pos in [Vector3(-12.5, 2.9, -0.8), Vector3(-7.0, Level.F2 + 2.8, -0.8)]:
		var fill := OmniLight3D.new()
		fill.position = pos
		fill.light_color = Color("b5cce0")
		fill.light_energy = 0.38
		fill.omni_range = 5.5
		level.add_child(fill)
	# A low-cost contact shadow light for the hall and furniture.
	var key := OmniLight3D.new()
	key.position = Vector3(-2.5, 3.65, 1.6)
	key.light_color = Color("ffdbac")
	key.light_energy = 0.55
	key.omni_range = 5.0
	key.shadow_enabled = true
	level.add_child(key)
	# Deep window surrounds: layered timber, a projecting sill and side curtains.
	for x in [level.win_x]:
		for side in [-1.0, 1.0]:
			var jamb := level._box(Vector3(x + side * 0.91, 2.75, -1.34), Vector3(0.1, 1.65, 0.18), Color("d8ccb4"))
			jamb.mesh = beveled_box(jamb.size)
		var sill := level._box(Vector3(x, 1.86, -1.23), Vector3(2.15, 0.09, 0.42), Color("c8b79a"))
		sill.mesh = beveled_box(sill.size)
		sill.material_override = Art.visual.material(sill.color, 0.82, 0.0, 1)
	# Door parts remain independent children of the hinge, including the handle.
	for child in level.door_pivot.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			var size: Vector3 = child.mesh.size
			child.mesh = beveled_box(size)
			if child.name != "":
				var handle := size.y < 0.1
				child.material_override = Art.visual.material(Color("a68b50") if handle else Color("79553b"), 0.27 if handle else 0.82, 0.8 if handle else 0.0, 6 if handle else 1)

# Chamfered boxes: six faces, twelve edge strips and eight triangular corners.
# Meshes are cached by dimensions; this only changes selected interior visuals.
static func beveled_box(size: Vector3) -> ArrayMesh:
	if bevel_cache.has(size):
		return bevel_cache[size]
	var h := size * 0.5
	var b := minf(0.012, minf(size.x, minf(size.y, size.z)) * 0.2)
	var inset := h - Vector3.ONE * b
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for sign_ in [-1.0, 1.0]:
			var points: Array[Vector3] = []
			for pair in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
				var point := Vector3.ZERO
				point[axis] = h[axis] * sign_
				point[u] = inset[u] * pair.x
				point[v] = inset[v] * pair.y
				points.append(point)
			var normal := Vector3.ZERO
			normal[axis] = sign_
			_face(st, points, normal)
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var points: Array[Vector3] = []
				for pair in [Vector2(-1,0), Vector2(1,0), Vector2(1,1), Vector2(-1,1)]:
					var point := Vector3.ZERO
					point[axis] = inset[axis] * pair.x
					point[u] = (h[u] if pair.y == 0 else inset[u]) * su
					point[v] = (inset[v] if pair.y == 0 else h[v]) * sv
					points.append(point)
				var normal := Vector3.ZERO
				normal[u] = su
				normal[v] = sv
				_face(st, points, normal.normalized())
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var signs := Vector3(sx, sy, sz)
				var points: Array[Vector3] = []
				for axis in 3:
					var point := inset * signs
					point[axis] = h[axis] * signs[axis]
					points.append(point)
				_face(st, points, signs.normalized())
	var mesh := st.commit()
	bevel_cache[size] = mesh
	return mesh

static func _face(st: SurfaceTool, points: Array[Vector3], normal: Vector3) -> void:
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0:
		points.reverse() # Godot front faces use clockwise winding.
	for i in range(1, points.size() - 1):
		for point in [points[0], points[i], points[i + 1]]:
			st.set_normal(normal)
			st.add_vertex(point)
