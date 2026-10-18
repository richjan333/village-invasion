extends RefCounted
# Presentation only; dialogue and character motion remain owned by UvScene.
static func apply(room: Node3D) -> void:
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var original := mi.material_override as StandardMaterial3D
		if original == null or original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: continue
		var color := original.albedo_color
		if mi.mesh is BoxMesh:
			var size: Vector3 = mi.mesh.size
			# A few mm of chamfer catch a highlight on suits, furniture and trims.
			mi.mesh = preload("res://scripts/house_polish.gd").beveled_box(size)
			var wood := color.r > color.g * 1.12 and color.g > color.b * 1.1
			mi.material_override = Art.visual.material(color, .82 if wood else .9, 0, 1 if wood else 5)
		elif mi.mesh is SphereMesh:
			mi.material_override = Art.visual.material(color, .64, 0, 6)

	for official in room.get_children():
		if not official is Node3D or absf(official.position.z + 1.75) > .02 or official.get_child_count() < 10: continue
		# Ear/nose/eye whites make the existing expressive heads readable in close-up.
		for x in [-.265, .265]:
			_detail(official, Vector3(x,1.93,0), Vector3(.065,.09,.05), Color("c79d7d"))
		_detail(official, Vector3(0,1.90,.28), Vector3(.06,.08,.075), Color("d0a888"))
		for x in [-.1,.1]:
			_detail(official, Vector3(x,1.93,.271), Vector3(.052,.035,.022), Color("e5ddd0"))
			_detail(official, Vector3(x,1.93,.29), Vector3(.023,.027,.012), Color("302b28"))
		_detail(official, Vector3(0,1.79,.235), Vector3(.08,.018,.024), Color("765047"))

static func _detail(parent: Node3D, pos: Vector3, radii: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	mi.mesh = sphere
	mi.position = pos
	mi.scale = radii
	mi.material_override = Art.visual.material(color,.65,0,6)
	parent.add_child(mi)
