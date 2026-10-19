extends SceneTree
func _initialize() -> void:
	var errors: Array[String] = []
	for path in ["res://village_baked.tscn","res://forest_baked.tscn"]:
		var scene := load(path) as PackedScene
		if scene == null:
			errors.append("Missing scene: "+path)
			continue
		var inst := scene.instantiate()
		var cameras := inst.find_children("*","Camera3D",true,false)
		var meshes := inst.find_children("*","MeshInstance3D",true,false)
		var probes := inst.find_children("*","ReflectionProbe",true,false)
		if cameras.size() != 1: errors.append(path+": expected one camera")
		if meshes.size() < 20: errors.append(path+": missing geometry")
		if probes.size() != 1: errors.append(path+": expected local reflections")
		var textured_leaves := 0
		for node in inst.find_children("*","",true,false):
			if node.get_script() != null: errors.append(path+": unexpected runtime script on "+node.name)
			if node is CharacterBody3D: errors.append(path+": unexpected gameplay body")
		for mi in meshes:
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_surface_override_material(i) as ShaderMaterial
				if mat and mat.get_shader_parameter("alpha_leaves") == true:
					if mat.get_shader_parameter("foliage_tex") == null: errors.append(path+": foliage texture missing")
					textured_leaves += 1
		if textured_leaves == 0: errors.append(path+": needle textures not preserved")
		print("LAB_VERIFY ",path," meshes=",meshes.size()," needle_surfaces=",textured_leaves)
		inst.free()
	if errors.is_empty(): print("LAB_VERIFY PASS")
	else:
		for error in errors: push_error(error)
	quit(0 if errors.is_empty() else 1)
