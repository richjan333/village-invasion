extends SceneTree

func _initialize() -> void:
	var packed = load("res://hero.glb") as PackedScene
	assert(packed != null, "GLB import failed")
	var instance = packed.instantiate()
	var model = instance.get_child(0) if instance.get_child_count() == 1 else instance
	for path in ["LegL", "LegR", "ArmB", "GunPivot", "GunPivot/WeaponSocket", "GunPivot/WeaponSocket/Flintlock", "GunPivot/WeaponSocket/CarbineHands", "Hair"]:
		assert(model.get_node_or_null(path) != null, "Missing gameplay node: " + path)
	print("KAJA_IMPORT_PASS: GLB loads and all gameplay pivots are present")
	instance.free()
	quit(0)
