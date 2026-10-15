class_name HeroHighlight
extends Node3D
# Enhances the hero's visibility: rim light and shadow blob.
# Attached to Player._model after it's fully built and styled.

var _hero: Node3D          # the player model
var _shadow_blob: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _blob_scale_at_ground := Vector2(1.0, 0.6)    # size when on ground (ellipse)
var _player: Player = null
var _space_state: PhysicsDirectSpaceState3D = null

func _ready() -> void:
	_hero = get_parent()
	if _hero == null:
		queue_free()
		return
	_player = _hero.get_parent() as Player
	if _player == null:
		queue_free()
		return

	_space_state = _hero.get_world_3d().direct_space_state

	# Enhance rim light on hero's materials (duplicate to avoid touching shared mats)
	_brighten_hero_rim(_hero)

	# Create shadow blob under feet
	_create_shadow_blob()

func _brighten_hero_rim(n: Node) -> void:
	"""Walk the hero's mesh tree and enhance rim light on all materials."""
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			# Use get_active_material to get both mesh materials and overrides
			var m = mi.get_active_material(s)
			if m is Material:
				_enhance_material(mi, s, m)

	for c in n.get_children():
		_brighten_hero_rim(c)

func _enhance_material(mi: MeshInstance3D, surface: int, mat: Material) -> void:
	"""Enhance a material's rim or outline for visibility."""
	if not (mat is ShaderMaterial):
		return

	var sm := mat as ShaderMaterial
	if sm.shader == null:
		return

	var shader := sm.shader as Shader
	var uniform_names: PackedStringArray = []
	for uniform in shader.get_shader_uniform_list():
		uniform_names.append(uniform.name)

	# If shader has rim, increase it
	if "rim" in uniform_names:
		var dup := sm.duplicate() as ShaderMaterial
		dup.set_shader_parameter("rim", 0.55)  # enhance rim strength
		mi.set_surface_override_material(surface, dup)
	# If shader has no rim but has outline (next_pass), thicken the outline
	elif sm.next_pass is ShaderMaterial:
		var outline_mat := sm.next_pass as ShaderMaterial
		var outline_uniforms: PackedStringArray = []
		if outline_mat.shader:
			for uniform in outline_mat.shader.get_shader_uniform_list():
				outline_uniforms.append(uniform.name)

		if "width" in outline_uniforms:
			# Duplicate the main material and its outline
			var dup_main := sm.duplicate() as ShaderMaterial
			var dup_outline := outline_mat.duplicate() as ShaderMaterial
			# Thicken outline by 1.5x
			var current_width = dup_outline.get_shader_parameter("width") as float
			dup_outline.set_shader_parameter("width", current_width * 1.5)
			dup_main.next_pass = dup_outline
			mi.set_surface_override_material(surface, dup_main)

func _create_shadow_blob() -> void:
	"""Create a soft shadow blob under the hero's feet."""
	# Unshaded material with transparent gradient
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = load("res://shaders/hero_shadow.gdshader")
	_shadow_mat.render_priority = -1
	_shadow_mat.set_shader_parameter("alpha", 1.0)

	# Plane mesh (flat quad) - ellipse shape via scale
	var mesh = PlaneMesh.new()
	mesh.size = Vector2(1.0, 0.6)  # 1.0 x 0.6 m

	_shadow_blob = MeshInstance3D.new()
	_shadow_blob.name = "ShadowBlob"
	_shadow_blob.mesh = mesh
	_shadow_blob.set_surface_override_material(0, _shadow_mat)
	_shadow_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_blob)

func _physics_process(delta: float) -> void:
	if _player == null or _shadow_blob == null or _space_state == null:
		return

	# Raycast down from hero to find ground level
	var hero_pos = _player.global_position
	var ray_query = PhysicsRayQueryParameters3D.create(
		hero_pos + Vector3(0, 2.0, 0),  # start 2m above hero
		hero_pos + Vector3(0, -6.0, 0)  # go down to -4m below hero
	)
	ray_query.collision_mask = 1  # only hit layer 1
	ray_query.exclude = [_player.get_rid()]

	var result = _space_state.intersect_ray(ray_query)

	if result:
		# Place blob at hit surface + small offset
		var ground_y = result.position.y + 0.02
		_shadow_blob.global_position = Vector3(hero_pos.x, ground_y, hero_pos.z)
		_shadow_blob.visible = true

		# Scale and fade based on whether hero is airborne
		var on_floor = _player.is_on_floor()
		var target_scale = 1.0 if on_floor else 0.2
		var current_scale = _shadow_blob.scale.x
		_shadow_blob.scale.x = move_toward(current_scale, target_scale, delta * 2.0)
		_shadow_blob.scale.y = move_toward(_shadow_blob.scale.y, target_scale * 0.6, delta * 2.0)

		# Also adjust opacity
		var target_alpha = 1.0 if on_floor else 0.3
		var current_alpha = float(_shadow_mat.get_shader_parameter("alpha"))
		var new_alpha = move_toward(current_alpha, target_alpha, delta * 2.0)
		_shadow_mat.set_shader_parameter("alpha", new_alpha)
	else:
		# No ground hit, hide shadow
		_shadow_blob.visible = false
