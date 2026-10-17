class_name DeathFx
extends RefCounted
# Shared flat decals; nodes belong to the level so a restart frees their tweens.
const LIMIT := 24
static var _materials: Dictionary = {}
static var _meshes: Dictionary = {}

static func stain(root: Node, pos: Vector3, kind: String) -> MeshInstance3D:
	var decals := root.get_tree().get_nodes_in_group("death_decal")
	var decal: MeshInstance3D
	if decals.size() >= LIMIT:
		decal = decals[0] as MeshInstance3D
		for candidate in decals:
			var candidate_stamp: int = (candidate as Node3D).get_meta("stamp") if (candidate as Node3D).has_meta("stamp") else 0
			var decal_stamp: int = decal.get_meta("stamp") if decal.has_meta("stamp") else 0
			if candidate_stamp < decal_stamp:
				decal = candidate as MeshInstance3D
	else:
		decal = MeshInstance3D.new()
		decal.add_to_group("death_decal")
		root.add_child(decal)
	var key := "drone" if kind == "drone" else ("heavy" if kind == "heavy" else "runner")
	if not _materials.has(key):
		var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
				var alpha := clampf(1.0 - d, 0.0, 1.0) * clampf((1.0 - d) * 5.0, 0.0, 1.0)
				image.set_pixel(x, y, Color(1, 1, 1, alpha))
		var texture := ImageTexture.create_from_image(image)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = texture
		mat.albedo_color = Color(0.025, 0.025, 0.03, 0.88) if key == "drone" else (Color(0.12, 0.72, 0.82, 0.9) if key == "heavy" else Color(0.65, 0.08, 0.52, 0.9))
		_materials[key] = mat
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE
		mesh.material = mat
		_meshes[key] = mesh
	decal.mesh = _meshes[key]
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	decal.set_meta("stamp", Time.get_ticks_msec())
	decal.global_position = pos
	decal.rotation = Vector3(-PI / 2.0, 0, 0)
	decal.scale = Vector3.ZERO
	decal.visible = true
	var previous: Tween = decal.get_meta("fade_tween") if decal.has_meta("fade_tween") else null
	if previous and previous.is_running():
		previous.kill()
	var tween := decal.create_tween()
	decal.set_meta("fade_tween", tween)
	tween.tween_property(decal, "scale", Vector3(2.2, 2.2, 1), 0.35)
	tween.tween_interval(5.0)
	tween.tween_property(decal, "scale", Vector3.ZERO, 0.7)
	tween.tween_callback(func(): decal.visible = false)
	return decal
