class_name BakedEraser
extends RefCounted
# The zone builders bake their props into one merged mesh per chunk, so a character that is meant to move cannot be taken out of it afterwards.
# Until the builder itself leaves the static prop out (see docs/CLAUDE_VISUAL_HANDOFF.md), the live StageActor that takes his place erases the baked
# triangles inside the box he stands in: every triangle whose three corners lie inside `box` (world space) is dropped from every "Merged" mesh under
# `root`. Returns how many triangles went; 0 when the builder no longer bakes him, so the call is harmless after the real fix.

static func erase(root: Node, box: AABB) -> int:
	var removed := 0
	for found in root.find_children("Merged", "MeshInstance3D", true, false):
		var mi := found as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.is_inside_tree():
			continue
		var xf := mi.global_transform
		if not (xf * mi.mesh.get_aabb()).intersects(box):
			continue
		var src: Mesh = mi.mesh
		var out := ArrayMesh.new()
		var changed := false
		for s in src.get_surface_count():
			var arrays := src.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			var count: int = (index as PackedInt32Array).size() if index != null else verts.size()
			var kept := PackedInt32Array()
			var tris := 0
			for t in range(0, count - 2, 3):
				var ids: Array[int] = []
				for k in 3:
					ids.append((index as PackedInt32Array)[t + k] if index != null else t + k)
				if box.has_point(xf * verts[ids[0]]) and box.has_point(xf * verts[ids[1]]) and box.has_point(xf * verts[ids[2]]):
					tris += 1
					continue
				kept.append_array(PackedInt32Array(ids))
			if tris > 0:
				changed = true
				removed += tris
				if kept.is_empty():
					kept = PackedInt32Array([0, 0, 0])      # a surface must keep an index: one degenerate triangle (the override materials are by surface number)
				arrays[Mesh.ARRAY_INDEX] = kept
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arrays)
			out.surface_set_material(s, src.surface_get_material(s))
		if changed:
			mi.mesh = out
	return removed
