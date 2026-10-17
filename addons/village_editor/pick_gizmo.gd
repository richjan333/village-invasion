@tool
extends EditorNode3DGizmoPlugin
# Makes the scenery nodes clickable in the 3D view. A Prop (house, tree, fence ...), StreetSign, NeighbourSpot, BarricadeSpot or Underground draws its
# model as children that are not part of the saved scene, and the editor only picks geometry of the edited scene: a click went through the house
# and selected the pavement / lawn Block under it. This gizmo gives each such node an invisible click box the size of its model.

func _get_gizmo_name() -> String:
	return "VillagePick"

func _has_gizmo(node: Node3D) -> bool:
	return node is Prop or node is StreetSign or node is NeighbourSpot or node is BarricadeSpot or node is Underground

func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	var node := gizmo.get_node_3d()
	if node == null or not node.is_inside_tree():
		return
	var box := _local_bounds(node)
	if box.size == Vector3.ZERO:
		box = AABB(Vector3(-0.3, 0, -0.3), Vector3(0.6, 1.0, 0.6))      # nothing drawn (yet): a small box at the origin
	var tm := TriangleMesh.new()
	if tm.create_from_faces(_box_faces(box)):
		gizmo.add_collision_triangles(tm)

# The bounds of everything the node draws, in the node's own space (so the box moves, turns and scales with it).
func _local_bounds(node: Node3D) -> AABB:
	var inv := node.global_transform.affine_inverse()
	var out := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			if c.owner != null and c != node:      # a saved child (not drawn by the node itself): not part of this node's look
				continue
			stack.append(c)
			if c is VisualInstance3D and (c as VisualInstance3D).visible:
				var vi := c as VisualInstance3D
				var b: AABB = (inv * vi.global_transform) * vi.get_aabb()
				if b.size.length() > 500.0:
					continue
				out = b if first else out.merge(b)
				first = false
	return out

func _box_faces(b: AABB) -> PackedVector3Array:
	var p := b.position
	var e := b.end
	var v := [Vector3(p.x, p.y, p.z), Vector3(e.x, p.y, p.z), Vector3(e.x, e.y, p.z), Vector3(p.x, e.y, p.z),
		Vector3(p.x, p.y, e.z), Vector3(e.x, p.y, e.z), Vector3(e.x, e.y, e.z), Vector3(p.x, e.y, e.z)]
	var quads := [[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0]]
	var f := PackedVector3Array()
	for q in quads:
		f.append_array([v[q[0]], v[q[1]], v[q[2]], v[q[0]], v[q[2]], v[q[3]]])
	return f
