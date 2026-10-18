extends SceneTree

const REQUIRED := {
	"runner": ["LegL", "LegR", "ArmL", "ArmR"],
	"heavy": ["LegL", "LegR", "ArmL", "ArmR", "Cannon"],
	"drone": ["Spin"],
	"rider": ["Wheel", "Eye"],
	"burrower": ["Drill", "Eye"],
}

func _initialize() -> void:
	var art = load("res://scripts/art.gd")
	for name in REQUIRED:
		var model = art.model(name, false)
		if model == null:
			fail("Cannot load " + name)
			return
		for label in REQUIRED[name]:
			var node = model.find_child(label, true, false)
			if node == null:
				fail("Missing animated node " + name + "/" + label)
				return
			var before = node.transform
			for angle in [-0.35, 0.0, 0.35]:
				node.rotation.z = angle
				node.transform = before
		if not check_meshes(model):
			return
		print("ALIEN_PASS ", name, ": imports, restyles, animation nodes present")
		model.free()
	quit(0)

func check_meshes(node: Node) -> bool:
	if node is MeshInstance3D:
		var mesh_node = node as MeshInstance3D
		if mesh_node.mesh == null:
			fail("Empty mesh " + str(node.name))
			return false
		for s in mesh_node.mesh.get_surface_count():
			if mesh_node.get_surface_override_material(s) == null:
				fail("Missing game material " + str(node.name))
				return false
			var mat = mesh_node.get_surface_override_material(s) as ShaderMaterial
			var src = mesh_node.mesh.surface_get_material(s) as StandardMaterial3D
			if src and src.resource_name.begins_with("invader_") and mat:
				var col = mat.get_shader_parameter("albedo")
				if col is Color and not col.is_equal_approx(src.albedo_color):
					fail("Palette was recolored: " + src.resource_name)
					return false
	for child in node.get_children():
		if not check_meshes(child): return false
	return true

func fail(message: String) -> void:
	push_error(message)
	quit(1)
