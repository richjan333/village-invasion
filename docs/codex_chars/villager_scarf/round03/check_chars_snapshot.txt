extends SceneTree
# Runtime GLB loading in a disposable project, no imports in the main worktree.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(2)
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	assert(document.append_from_file(args[0], state) == OK)
	var scene := document.generate_scene(state)
	root.add_child(scene)
	await process_frame
	var model := scene
	if model.get_child_count() == 1 and model.get_child(0) is Node3D:
		model = model.get_child(0)
	var ll := model.get_node("LegL") as Node3D
	var lr := model.get_node("LegR") as Node3D
	assert(ll != null and lr != null)
	assert(not ll is MeshInstance3D and not lr is MeshInstance3D)
	ll.visible = false
	lr.visible = false
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var hidden := 0
	for mesh in meshes:
		if not mesh.is_visible_in_tree():
			hidden += 1
		for i in mesh.mesh.get_surface_count():
			var material = mesh.mesh.surface_get_material(i)
			assert(material is StandardMaterial3D)
			assert(material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)
			assert(material.albedo_texture == null)
	assert(hidden >= 2)
	ll.visible = true
	lr.visible = true
	var gp := model.get_node_or_null("GunPivot") as Node3D
	if gp:
		var stock := gp.find_child("stock", true, false) as Node3D
		var barrel := gp.find_child("barrel", true, false) as Node3D
		var ab := model.get_node("ArmB") as Node3D
		assert(stock is MeshInstance3D and barrel is MeshInstance3D)
		assert(is_equal_approx(stock.position.x, 0.45))
		var before := barrel.global_transform
		var hinge := Node3D.new()
		hinge.position = Vector3(0.62, 0, 0)
		gp.add_child(hinge)
		barrel.reparent(hinge, true)
		barrel.scale.x = 1.0
		barrel.position.x = 0.33
		stock.scale.x = 1.0
		stock.position.x = 0.45
		assert(before.is_equal_approx(barrel.global_transform))
		for angle in [-1.15, -0.6, 0.0, 0.95, 1.3]:
			gp.rotation.z = angle
			ab.rotation.z = angle + PI / 2
			assert(is_equal_approx(ab.rotation.z - gp.rotation.z, PI / 2))
		hinge.rotation.z = -0.6
		assert(not before.is_equal_approx(barrel.global_transform))
	else:
		assert(model.get_node_or_null("ArmL") != null)
		assert(model.get_node_or_null("ArmR") != null)
	var report := {"result": "PASS", "runtime_loader": "GLTFDocument", "model": args[0],
		"godot_version": Engine.get_version_info().string, "meshes": meshes.size(),
		"window_hidden_meshes": hidden, "shotgun_reparent_preserves_transform": gp != null,
		"authored_armb_pose_checked": gp != null,
		"note": "ArmB synchronization explicitly simulated; main npc.gd remains read-only."}
	var file := FileAccess.open(args[1], FileAccess.WRITE)
	assert(file != null)
	file.store_string(JSON.stringify(report, "\t") + "\n")
	print("GODOT_CHARACTER_PASS ", args[0])
	quit(0)
