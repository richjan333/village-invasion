class_name HeroHighlight
extends Node3D
# Enhances the hero's visibility: rim light and shadow blob.
# Attached to Player._model after it's fully built and styled.

var _hero: Node3D          # the player model
var _shadow_blob: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _blob_scale_at_ground := 0.75    # size when on ground
var _blob_scale_in_air := 0.2       # shrinks to this when in air
var _player: Player = null

func _ready() -> void:
	_hero = get_parent()
	if _hero == null:
		queue_free()
		return
	_player = _hero.get_parent() as Player
	if _player == null:
		queue_free()
		return

	# Enhance rim light on hero's materials (duplicate to avoid touching shared mats)
	_brighten_hero_rim(_hero)

	# Create shadow blob under feet
	_create_shadow_blob()

func _brighten_hero_rim(n: Node) -> void:
	"""Walk the hero's mesh tree and enhance rim light on all toon materials."""
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m is ShaderMaterial:
				var sm := m as ShaderMaterial
				if sm.shader != null and "toon" in sm.shader.resource_path:
					# This is a toon-shaded surface; enhance the rim
					var dup := sm.duplicate() as ShaderMaterial
					# Increase rim strength for better hero visibility
					dup.set_shader_parameter("rim", 0.55)  # was 0.32 for outlined characters
					mi.set_surface_override_material(s, dup)

	for c in n.get_children():
		_brighten_hero_rim(c)

func _create_shadow_blob() -> void:
	"""Create a soft shadow blob under the hero's feet."""
	# Unshaded material with transparent gradient
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = load("res://shaders/hero_shadow.gdshader")
	_shadow_mat.render_priority = -1
	_shadow_mat.set_shader_parameter("alpha", 1.0)

	# Plane mesh (flat quad)
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(_blob_scale_at_ground * 2.0, _blob_scale_at_ground * 2.0)

	_shadow_blob = MeshInstance3D.new()
	_shadow_blob.name = "ShadowBlob"
	_shadow_blob.mesh = mesh
	_shadow_blob.set_surface_override_material(0, _shadow_mat)
	_shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow_blob.position.y = 0.01  # just above ground
	_shadow_blob.position.z = -0.15  # slightly behind the hero
	add_child(_shadow_blob)

func _physics_process(delta: float) -> void:
	if _player == null or _shadow_blob == null:
		return

	# Keep shadow blob at hero's ground position
	var hero_pos = global_position
	_shadow_blob.global_position = Vector3(hero_pos.x, 0.01, hero_pos.z - 0.15)

	# Scale and fade based on whether hero is airborne
	var on_floor = _player.is_on_floor()
	var target_scale = _blob_scale_at_ground if on_floor else _blob_scale_in_air
	var current_scale = _shadow_blob.scale.x
	_shadow_blob.scale.x = move_toward(current_scale, target_scale, delta * 2.0)
	_shadow_blob.scale.z = _shadow_blob.scale.x

	# Also adjust opacity: fully opaque on ground, fades in air
	var target_alpha = 1.0 if on_floor else 0.3
	var current_alpha = float(_shadow_mat.get_shader_parameter("alpha"))
	var new_alpha = move_toward(current_alpha, target_alpha, delta * 2.0)
	_shadow_mat.set_shader_parameter("alpha", new_alpha)
