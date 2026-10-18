extends SceneTree
func _initialize() -> void:
	var inst = load("res://assets/pine.glb").instantiate()
	for child in inst.find_children("*","MeshInstance3D",true,false):
		for i in child.mesh.get_surface_count():
			var m = child.mesh.surface_get_material(i)
			print("AUDIT ",child.name," ",m.resource_name," ",m.albedo_color," texture=",m.albedo_texture)
	inst.free()
	quit()
