extends SceneTree

func _initialize() -> void:
	var finish = load("res://scripts/house_polish.gd")
	for size in [Vector3(0.055, 0.92, 0.055), Vector3(0.32, 2.55, 0.12), Vector3(0.255, 0.036, 1.14)]:
		var mesh: ArrayMesh = finish.beveled_box(size)
		assert(mesh == finish.beveled_box(size), "bevel mesh should be shared")
		assert(mesh.get_aabb().size.is_equal_approx(size), "bevel must preserve dimensions")
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		assert(vertices.size() == 132, "all 26 chamfer faces must be present")
		for i in range(0, vertices.size(), 3):
			var cross_ := (vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i])
			assert(cross_.length() > 0.0000001, "no degenerate faces")
			assert(cross_.dot(normals[i]) < 0.0, "clockwise outward faces")
			assert(vertices[i].dot(normals[i]) > 0.0, "outward lighting normals")
	print("HOUSE FINISH PASS")
	quit()
