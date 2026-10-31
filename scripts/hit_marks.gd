class_name HitMarks
extends RefCounted
# Bullet marks on walls and cover. Persistent decals, kept in a small ring buffer.

const MAX_MARKS := 80
const SMALL_SIZE := 0.14
const BIG_SIZE := 0.3

static var _mesh: SphereMesh                 # shared, built once
static var _mats: Array[StandardMaterial3D] = []   # shared tint variants, built once
static var _marks: Array[MeshInstance3D] = []

# Shared mesh; the mark size is set per instance by scaling.
static func _shared_mesh() -> SphereMesh:
	if _mesh == null:
		_mesh = SphereMesh.new()      # a flattened sphere reads as a round chip
		_mesh.radius = SMALL_SIZE / 2.0
		_mesh.height = SMALL_SIZE
		_mesh.radial_segments = 10
		_mesh.rings = 4
	return _mesh

# A handful of ready-made dark tints so every mark gets a random shade for free.
static func _shared_mat() -> StandardMaterial3D:
	if _mats.is_empty():
		for i in 5:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(randf_range(0.05, 0.16), randf_range(0.04, 0.12), randf_range(0.03, 0.1), 0.85)
			_mats.append(m)
	return _mats[randi() % _mats.size()]

static var _tints := {}
static func _tint_mat(c: Color) -> StandardMaterial3D:
	if not _tints.has(c):
		var m := _shared_mat().duplicate() as StandardMaterial3D
		m.albedo_color = c
		_tints[c] = m
	return _tints[c]

# Basis that lies flat on the surface: quad faces +Z, so Z follows the normal.
static func _surface_basis(normal: Vector3) -> Basis:
	var n := normal.normalized()
	if n.length() < 0.01:
		n = Vector3.UP
	var up := Vector3.UP
	if absf(n.dot(up)) > 0.99:          # normal parallel to UP: pick another helper axis
		up = Vector3.RIGHT
	var b := Basis()
	b.z = n
	b.x = up.cross(n).normalized()
	b.y = n.cross(b.x).normalized()
	return Basis(n, randf() * TAU) * b    # random spin around the normal

static func add(pos: Vector3, normal: Vector3, big := false, tint := Color(0, 0, 0, 0), scale_k := 1.0) -> void:
	var root := Fx._root()
	if root == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _shared_mesh()
	mi.material_override = _shared_mat() if tint.a == 0.0 else _tint_mat(tint)          # random dark tint per mark, or a given one (plaster)
	var s := (BIG_SIZE / SMALL_SIZE if big else 1.0) * scale_k
	mi.scale = Vector3(s * randf_range(0.85, 1.15), s * randf_range(0.85, 1.15), 0.25)   # slightly irregular
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_transform = Transform3D(_surface_basis(normal), pos + normal.normalized() * 0.02)
	_marks.append(mi)
	while _marks.size() > MAX_MARKS:
		var old: MeshInstance3D = _marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	Fx.burst(pos, Color(0.6, 0.58, 0.55), 3, 1.2, 0.05, 0.4, 2.0)

# Small random shove and tilt, used to shake cover plates when they are hit.
static func crack_up(node: Node3D, amount: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.position += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.02 * amount
	node.rotation.x += randf_range(-0.03, 0.03) * amount
	node.rotation.z += randf_range(-0.03, 0.03) * amount
