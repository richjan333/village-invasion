extends SceneTree

const MODELS := ["villager_cap", "villager_m3", "villager_old", "milan", "villager_scarf", "villager_f2", "villager_f3"]

func _initialize() -> void:
	var art = load("res://scripts/art.gd")
	if not art.can_instantiate():
		fail("Art script does not compile")
		return
	for name in MODELS:
		var model = art.model(name, false)
		if model == null:
			fail("Cannot import " + name)
			return
		for path in ["LegL", "LegR", "Head"]:
			if model.get_node_or_null(path) == null:
				fail("Missing " + name + "/" + path)
				return
		var head = model.get_node("Head") as Node3D
		if head.position.y < 0.9 or head.position.y > 1.4 or head.get_child_count() < 2:
			fail("Head and accessories do not share a neck pivot: " + name)
			return
		var face = head.get_node_or_null("Face") as MeshInstance3D
		if face == null:
			fail("Missing sculpted face " + name)
			return
		var colors = face.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if colors == null or colors.size() == 0:
			fail("Missing face vertex colors " + name)
			return
		var original = head.transform
		head.rotation.y = 0.3
		head.rotation.z = -0.08
		head.transform = original
		var rest = model.get_node_or_null("RestArm") as Node3D
		var gun = model.get_node_or_null("GunPivot") as Node3D
		if rest:
			if gun == null or rest.visible or not gun.visible:
				fail("Invalid armed presentation " + name)
				return
			for part in ["barrel", "stock"]:
				if gun.find_child(part, true, false) == null:
					fail("Missing weapon control " + name + "/" + part)
					return
			art.set_civilian_pose(model, true)
			if not rest.visible or gun.visible or not model.get_node("ArmB").visible:
				fail("Civilian is missing an arm " + name)
				return
			art.merge_static(model, [rest, model.get_node("ArmB"), model.get_node("LegL"), model.get_node("LegR"), gun])
			if rest.get_child_count() == 0:
				fail("Crowd merge removed civilian arm " + name)
				return
			art.set_civilian_pose(model, false)
			if rest.visible or not gun.visible:
				fail("Cannot restore armed presentation " + name)
				return
		print("VILLAGER_PASS ", name, ": import, face colors, head pivot, limbs and presentations")
		model.free()
	quit(0)

func fail(message: String) -> void:
	push_error(message)
	quit(1)
