extends Node3D
# The telephone on the hall table in Kája's house: a base with a dial, a handset on the cradle and a curly cord. The Tripo phone table has its own
# phone baked into the mesh (handset and all), so `install()` cuts that phone off the table top and puts this one in its place. While Kája talks the
# handset is lifted off the cradle (`pick_up`) and the cord follows it from the base to his ear; `hang_up` puts it back.
# (Loaded by path, no class_name: Story and Level use `load("res://scripts/phone_prop.gd")`.)

const TABLE_TOP := 0.652      # the Tripo table top ends here (model space, metres)
const CORD_SEGMENTS := 18

var handset: Node3D
var _base: Node3D
var _cord: Array[MeshInstance3D] = []
var _held := false
var _ringing := false
var _clock := 0.0
var _jack := Vector3(0.1, 0.07, 0.06)      # where the cord leaves the base (local)
var _cradle_pos := Vector3(0.0, 0.16, 0.0)

# Finds the baked phone table near `at`, cuts its phone off and returns the new phone standing on it (or null when the table is not there).
static func install(level: Node3D, at: Vector3) -> Node3D:
	var table: Node3D = null
	for n in level.find_children("*", "Node3D", true, false):
		if n.has_meta("art_model") and n.get_meta("art_model") == "phonetable" and absf((n as Node3D).global_position.x - at.x) < 0.6 and absf((n as Node3D).global_position.z - at.z) < 0.6:
			table = n
			break
	if table == null:
		return null
	var cut := false
	var meshes: Array = table.find_children("*", "MeshInstance3D", true, false)
	if table is MeshInstance3D:      # (the Art.model root can be the mesh node itself)
		meshes.append(table)
	for mi: MeshInstance3D in meshes:
		cut = _cut_phone(mi) or cut
	if not cut:
		return null
	var phone: Node3D = (load("res://scripts/phone_prop.gd") as GDScript).new()
	phone.name = "Phone"
	table.add_child(phone)
	phone.position = Vector3(0.0, TABLE_TOP, 0.0)
	phone.build()
	return phone

# Drops every triangle above the table top. The arrays are copied into a new mesh, the shared glTF mesh (also used by the Committee scene) stays intact.
static func _cut_phone(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return false
	var aabb := mi.mesh.get_aabb()
	if absf(aabb.size.y - 0.86) > 0.08 or absf(aabb.size.x - 0.62) > 0.1:
		return false
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			return false
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			var c := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
			if c.y < TABLE_TOP:
				keep.append(idx[i])
				keep.append(idx[i + 1])
				keep.append(idx[i + 2])
		arr[Mesh.ARRAY_INDEX] = keep
		var mat := mi.mesh.surface_get_material(s)
		out.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(s), arr)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	var overrides: Array = []
	for s in mi.mesh.get_surface_count():
		overrides.append(mi.get_surface_override_material(s))
	mi.mesh = out
	for s in overrides.size():
		mi.set_surface_override_material(s, overrides[s])
	return true

func _mat(c: Color) -> Material:
	return Art.toon(c)

func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func build() -> void:
	var cream := _mat(Color(0.88, 0.83, 0.68))
	var dark := _mat(Color(0.12, 0.11, 0.12))
	var cord_mat := _mat(Color(0.14, 0.13, 0.14))
	_base = Node3D.new()
	add_child(_base)
	# the body: a low wedge (wide box, a tilted face with the dial) with two cradle prongs on the top
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.1, 0.24)
	_part(_base, bm, cream, Vector3(0, 0.05, 0))
	var wm := BoxMesh.new()
	wm.size = Vector3(0.30, 0.07, 0.2)
	_part(_base, wm, cream, Vector3(0, 0.115, -0.01), Vector3(-0.18, 0, 0))
	var dial := CylinderMesh.new()
	dial.top_radius = 0.075
	dial.bottom_radius = 0.075
	dial.height = 0.012
	_part(_base, dial, dark, Vector3(0, 0.14, 0.045), Vector3(PI / 2.0 - 0.45, 0, 0))
	var dial_in := CylinderMesh.new()
	dial_in.top_radius = 0.05
	dial_in.bottom_radius = 0.05
	dial_in.height = 0.014
	_part(_base, dial_in, cream, Vector3(0, 0.1415, 0.0455), Vector3(PI / 2.0 - 0.45, 0, 0))
	for sx in [-0.12, 0.12]:
		var prong := BoxMesh.new()
		prong.size = Vector3(0.035, 0.08, 0.05)
		_part(_base, prong, cream, Vector3(sx, 0.17, -0.05), Vector3(0, 0, -sx * 0.9))
	# the handset: a bar along X with an ear cup and a mouth cup at the ends, lying in the prongs
	handset = Node3D.new()
	add_child(handset)
	var bar := CapsuleMesh.new()
	bar.radius = 0.022
	bar.height = 0.3
	_part(handset, bar, dark, Vector3.ZERO, Vector3(0, 0, PI / 2.0))
	for sx in [-0.14, 0.14]:
		var cup := CylinderMesh.new()
		cup.top_radius = 0.045
		cup.bottom_radius = 0.04
		cup.height = 0.06
		_part(handset, cup, dark, Vector3(sx, -0.015, 0))
	_set_cradle()
	for k in CORD_SEGMENTS:
		var seg := CylinderMesh.new()
		seg.top_radius = 0.007
		seg.bottom_radius = 0.007
		seg.height = 1.0
		_cord.append(_part(self, seg, cord_mat, Vector3.ZERO))
	set_process(true)

func _set_cradle() -> void:
	if handset.get_parent() != self:
		handset.get_parent().remove_child(handset)
		add_child(handset)
	handset.position = _cradle_pos
	handset.rotation = Vector3.ZERO

func set_ringing(on: bool) -> void:
	_ringing = on

# The handset goes into Kája's hand (`holder` is a node of his model): story.gd places it on the hand every frame.
func pick_up(holder: Node3D) -> void:
	_held = true
	_ringing = false
	handset.get_parent().remove_child(handset)
	holder.add_child(handset)
	handset.rotation = Vector3(0, 0, PI / 2.0 + 0.12)      # standing up: the ear cup on top, the mouth cup at the chin

func hang_up() -> void:
	_held = false
	_set_cradle()

func _process(delta: float) -> void:
	_clock += delta
	if not _held:
		handset.rotation.z = (sin(_clock * 55.0) * 0.045 if _ringing and fmod(_clock, 1.4) < 0.5 else 0.0)
		handset.position = _cradle_pos + Vector3(0, absf(handset.rotation.z) * 0.3, 0)
	# the cord: from the jack on the base to the handset (its lower end when it is in a hand), sagging in the middle
	var a := _jack
	var b: Vector3
	if _held:
		b = to_local(handset.global_transform * Vector3(-0.12, -0.03, 0.0))
	else:
		b = handset.position + Vector3(-0.1, -0.02, 0.0)
	var dist := a.distance_to(b)
	var sag := maxf(0.04, 0.55 - dist * 0.25) if _held else 0.05
	var prev := a
	for k in CORD_SEGMENTS:
		var t := float(k + 1) / float(CORD_SEGMENTS)
		var p := a.lerp(b, t) + Vector3(0, -sag * sin(t * PI), 0.0)
		var seg := _cord[k]
		var d := p - prev
		var len := d.length()
		if len < 0.0001:
			seg.visible = false
		else:
			seg.visible = true
			seg.position = (p + prev) * 0.5
			seg.scale = Vector3(1, len, 1)
			var up := d / len
			var axis := Vector3.UP.cross(up)
			seg.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)) * Basis.from_scale(Vector3(1, len, 1)) if axis.length() > 0.0001 else Basis.from_scale(Vector3(1, len, 1))
		prev = p
