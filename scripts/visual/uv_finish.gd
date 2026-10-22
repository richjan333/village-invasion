extends RefCounted
# Presentation only; named body/head/arm pivots are owned by UvCommittee.
static func apply(room: Node3D) -> void:
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var original := mi.material_override as StandardMaterial3D
		if original == null or original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or original.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: continue
		var color := original.albedo_color
		var owner_ := mi.get_parent()
		var official := false
		var ancestor := owner_
		while ancestor != null and ancestor != room:
			if String(ancestor.name).begins_with("Official_"): official = true
			ancestor = ancestor.get_parent()
		if mi.mesh is BoxMesh:
			var size: Vector3 = mi.mesh.size
			var wood := color.r > color.g * 1.12 and color.g > color.b * 1.1
			var kind := 5 if official else (1 if wood else 0)
			var metal := 0.0
			var rough := .9 if official else .85
			if official and color.r > .65 and color.r > color.g*1.1 and color.b > .4 and color.b < .65:
				kind = 6
				rough = .64
			elif not official and size.x >= 9 and size.z >= 7 and size.y < .3:
				kind = 1 # timber floor and ceiling
			elif not official and color.r > .6 and color.g > color.r*.7 and color.b < .4 and size.length() < 2:
				kind = 6
				metal = .6
				rough = .35
			elif not official and size.z < .15 and size.y > 2 and size.x < .6:
				kind = 5 # curtains
			# Round the actual suit silhouette, preserving every animation pivot.
			if official and String(owner_.name) == "Body" and size.x > .5 and size.y > .5 and size.z > .25:
				var torso := SphereMesh.new()
				torso.radius = .5
				torso.height = 1.0
				torso.radial_segments = 20
				torso.rings = 12
				mi.mesh = torso
				mi.scale = size
			elif official and String(owner_.name) in ["ArmL", "ArmR"] and size.z > .5:
				var sleeve := CapsuleMesh.new()
				sleeve.radius = size.y * .5
				sleeve.height = size.z
				sleeve.radial_segments = 12
				sleeve.rings = 6
				mi.mesh = sleeve
				mi.rotation.x += PI / 2
				mi.scale.x = size.x / size.y
			else:
				mi.mesh = preload("res://scripts/house_polish.gd").beveled_box(size)
			mi.material_override = Art.visual.material(color, rough, metal, kind)
		elif mi.mesh is SphereMesh:
			mi.material_override = Art.visual.material(color, .64, 0, 6)
	for official in room.get_children():
		if not official is Node3D or absf(official.position.z + 1.75) > .02 or official.has_meta("tripo_official"): continue
		var head := official.find_child("Head", true, false) as Node3D
		if head == null and official.get_child_count() < 10: continue
		var parent: Node3D = head if head != null else official
		var offset := Vector3(0,1.65,0) if head != null else Vector3.ZERO
		# Attach details to the moving head, rather than leaving floating features.
		for x in [-.265, .265]:
			_detail(parent, Vector3(x,1.93,0)-offset, Vector3(.065,.09,.05), Color("c79d7d"))
		_detail(parent, Vector3(0,1.90,.28)-offset, Vector3(.06,.08,.075), Color("d0a888"))
		for x in [-.1,.1]:
			_detail(parent, Vector3(x,1.93,.271)-offset, Vector3(.052,.035,.022), Color("e5ddd0")).set_meta("uv_part", "eye")
			_detail(parent, Vector3(x,1.93,.29)-offset, Vector3(.023,.027,.012), Color("302b28")).set_meta("uv_part", "eye")
		_detail(parent, Vector3(0,1.79,.235)-offset, Vector3(.08,.018,.024), Color("765047")).set_meta("uv_part", "mouth")      # UvCommittee blinks the eyes and opens the mouth

static func _detail(parent: Node3D, pos: Vector3, radii: Vector3, color: Color) -> MeshInstance3D:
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
	return mi
