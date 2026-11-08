extends Node
# Tripo neighbour that already holds its weapon: the torso, head, arms and gun are one rigid part ("Upper") and only the legs move.
# The NPC pivots keep working: LegL / LegR walk and flex their knees (Rig), and the gun pitch the NPC computes tilts the torso a little.
const SKIN_SHADER: Shader = preload("res://shaders/visual/tripo_character.gdshader")
const CARRY_BACK := 0.30   # load centre behind the fingertips (hands are staggered along the load)
const CARRY_BACK_TUCK := 0.10   # tucked pose: the fists clasp the load, so its centre is almost at the fingertips
const TILT := 0.35      # how much of the NPC gun angle the whole torso follows (the gun cannot move separately)
var model: Node3D
var upper: Node3D
var gun: Node3D

# PBR skin shader on every mesh (also used for Tripo props such as cars).
static func apply_skin(root: Node3D) -> void:
	var nodes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		nodes.append(root)      # single-mesh props (trees, the ship) are unwrapped down to the mesh itself
	for node in nodes:
		var mesh := node as MeshInstance3D
		mesh.set_meta("tripo_body", true)
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if source:
				var material := ShaderMaterial.new()
				material.shader = SKIN_SHADER
				material.set_shader_parameter("albedo_tex", source.albedo_texture)
				material.set_shader_parameter("base_color", source.albedo_color)
				material.set_shader_parameter("normal_tex", source.normal_texture)
				material.set_shader_parameter("use_normal", source.normal_enabled and source.normal_texture != null)
				material.set_shader_parameter("roughness_tex", source.roughness_texture)
				material.set_shader_parameter("use_roughness", source.roughness_texture != null)
				material.set_shader_parameter("roughness_value", source.roughness)
				# Tripo bakes come with glossy ORM maps (Rich: Tripo models must be matte): no metal, high floor roughness, a dull highlight.
				material.set_shader_parameter("metallic_value", 0.0)
				material.set_shader_parameter("use_metallic", false)
				material.set_shader_parameter("min_roughness", 0.8)
				material.set_shader_parameter("specular_amount", 0.18)
				material.set_shader_parameter("rim_amount", 0.08)
				mesh.set_surface_override_material(surface, material)

# Metal props (Art.METAL_TRIPO: vehicles, robots, machines, steel drums): the baked metal map decides per texel, metal keeps its shine, the rest of the skin stays matte.
static func shine(root: Node3D) -> void:
	var nodes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		nodes.append(root)
	for node in nodes:
		var mesh := node as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			var material := mesh.get_surface_override_material(surface) as ShaderMaterial
			if source == null or material == null or source.metallic_texture == null:
				continue
			material.set_shader_parameter("metallic_tex", source.metallic_texture)
			material.set_shader_parameter("use_metallic", true)
			material.set_shader_parameter("metallic_value", 1.0)
			material.set_shader_parameter("metal_min_roughness", 0.28)
			material.set_shader_parameter("specular_amount", 0.5)

# Prepare a freshly instantiated pre-posed Tripo neighbour: PBR skin shader, measured window points, driver node.
static func prepare(root: Node3D) -> void:
	apply_skin(root)
	_measure_window_points(root)
	var driver := load("res://scripts/visual/villager_tripo.gd").new() as Node
	driver.name = "TripoPose"
	root.add_child(driver)
	root.set_meta("tripo_character", true)

# The gun is part of the torso mesh, so npc.gd cannot find a barrel to measure for the window frame: measure it here (model space).
# muzzle = the most forward vertex; weapon_points = small box around it; waist_box = corners of the belly slab just above the hips.
static func _measure_window_points(root: Node3D) -> void:
	var upper := root.get_node_or_null("Upper") as Node3D
	var torso := upper.get_node_or_null("Torso") as MeshInstance3D if upper else null
	if torso == null:
		return
	var to_model := upper.transform * torso.transform
	var hip_y := upper.position.y
	var muzzle := Vector3(-INF, 0, 0)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for surface in torso.mesh.get_surface_count():
		var verts: PackedVector3Array = torso.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p := to_model * v
			if p.x > muzzle.x:
				muzzle = p
			if p.y >= hip_y and p.y <= hip_y + 0.3:
				lo = lo.min(p)
				hi = hi.max(p)
	root.set_meta("muzzle", muzzle)
	var points := PackedVector3Array()
	for d in [Vector3(0, 0.05, 0), Vector3(0, -0.05, 0), Vector3(0, 0, 0.05), Vector3(0, 0, -0.05)]:
		points.append(muzzle + d)
	root.set_meta("weapon_points", points)
	# A rounded belly fills an ellipse, not its bounding box: pull the box corners in (0.707 is exact for an ellipse at 45 degrees).
	var centre := (lo + hi) * 0.5
	var half := (hi - lo) * 0.5
	var corners := PackedVector3Array()
	for i in 8:
		corners.append(Vector3(centre.x + (half.x if i & 1 else -half.x) * 0.8, hi.y if i & 2 else lo.y, centre.z + (half.z if i & 4 else -half.z) * 0.8))
	root.set_meta("waist_box", corners)

# Carrying pose: the load goes between the open hands. The hands are the most forward part of the mesh; the load centre sits a hand-length behind
# the fingertips, at their height (model space, stored as meta "carry_anchor").
static func measure_carry(root: Node3D, tucked := false) -> void:
	var upper := root.get_node_or_null("Upper") as Node3D
	var torso := upper.get_node_or_null("Torso") as MeshInstance3D if upper else null
	if torso == null:
		return
	var to_model := upper.transform * torso.transform
	var tip := Vector3(-INF, 0, 0)
	for surface in torso.mesh.get_surface_count():
		for v in (torso.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var p := to_model * v
			if p.x > tip.x:
				tip = p
	root.set_meta("carry_anchor", Vector3(tip.x - (CARRY_BACK_TUCK if tucked else CARRY_BACK), tip.y - 0.02, 0.0))

func _ready() -> void:
	model = get_parent() as Node3D
	upper = model.get_node_or_null("Upper") as Node3D
	gun = model.get_node_or_null("GunPivot") as Node3D
	process_priority = 50

func _process(_delta: float) -> void:
	if upper and gun:
		upper.rotation.z = gun.rotation.z * TILT
