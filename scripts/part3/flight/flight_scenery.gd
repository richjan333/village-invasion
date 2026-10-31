class_name FlightScenery
extends Node3D
# What the plane flies over (grey box): recycled ground tiles with field strips and trees, cloud banks in the middle section,
# the cloud sea and the mothership with its landing deck at the end, the beam columns, and a far silhouette of the ship
# that grows as the flight goes on. Only TILES ground tiles exist at a time; they are rebuilt when the camera moves on.

const TILE := 160.0
const TILES := 4
const STEP := 4.0
const Z_FAR := -70.0
const Z_NEAR := 10.0
const SHIP_X := 5450.0
const SHIP_Z := -300.0
const SHIP_R := 285.0

var _tiles: Array[MeshInstance3D] = []
var _tile_index: Array[int] = []
var _tree_mm: Array[MultiMeshInstance3D] = []
var _ground_mat: StandardMaterial3D
var _beams: Array[Dictionary] = []
var _far_ship: Node3D

func build() -> void:
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.vertex_color_use_as_albedo = true
	_ground_mat.vertex_color_is_srgb = true
	_ground_mat.roughness = 1.0
	var tree_mesh := _tree_mesh()
	for i in TILES:
		var mi := MeshInstance3D.new()
		mi.material_override = _ground_mat
		add_child(mi)
		_tiles.append(mi)
		_tile_index.append(-999)
		var mm := MultiMeshInstance3D.new()
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = tree_mesh
		mm.multimesh = m
		add_child(mm)
		_tree_mm.append(mm)
	_build_cloud_banks()
	_build_cloud_sea()
	_build_ship()
	_build_beams()
	_far_ship = Node3D.new()
	add_child(_far_ship)
	var disc := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 60.0
	c.bottom_radius = 48.0
	c.height = 8.0
	disc.mesh = c
	disc.material_override = _flat(Color(0.32, 0.34, 0.4), 0.0)
	_far_ship.add_child(disc)

func update(cam: Vector3, clock: float) -> void:
	var first := int(floor((cam.x - TILE * 0.75) / TILE))
	for k in range(first, first + TILES):
		if k in _tile_index:
			continue
		var slot := 0
		for i in TILES:
			if _tile_index[i] < first or _tile_index[i] >= first + TILES:
				slot = i
				break
		_fill_tile(slot, k)
	for b in _beams:
		_show_beam(b, FlightRoute.beam_state(b.def, clock))
	# Far silhouette: rides with the camera, closer and bigger with progress, gone once the real ship is in view.
	var p := clampf(cam.x / FlightRoute.SECTIONS[2].x0, 0.0, 1.0)
	_far_ship.visible = cam.x < FlightRoute.SECTIONS[2].x0 + 300.0
	_far_ship.position = Vector3(cam.x + lerpf(900.0, 420.0, p), lerpf(260.0, 150.0, p), -1400.0)
	_far_ship.scale = Vector3.ONE * lerpf(0.7, 1.6, p)

func _fill_tile(slot: int, k: int) -> void:
	_tile_index[slot] = k
	var x0 := k * TILE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [Z_NEAR, 2.0, -8.0, -22.0, -40.0, Z_FAR]
	var n := int(TILE / STEP)
	for i in n:
		var xa := x0 + i * STEP
		var xb := xa + STEP
		for r in rows.size() - 1:
			var za: float = rows[r]
			var zb: float = rows[r + 1]
			var col := _field_color(xa, r)
			st.set_color(col)
			var a := Vector3(xa, FlightRoute.ground(xa) + _bump(xa, za), za)
			var b := Vector3(xb, FlightRoute.ground(xb) + _bump(xb, za), za)
			var c := Vector3(xb, FlightRoute.ground(xb) + _bump(xb, zb), zb)
			var d := Vector3(xa, FlightRoute.ground(xa) + _bump(xa, zb), zb)
			st.add_vertex(a)      # clockwise seen from above = Godot's front face
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(c)
	st.generate_normals()
	_tiles[slot].mesh = st.commit()
	# Trees: tree lines along field edges and a wood in every third tile (seeded by the tile index, same every time).
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var xs: Array[Transform3D] = []
	var wood := posmod(k, 3) == 1
	var count := 46 if wood else 14
	for i in count:
		var x := x0 + rng.randf() * TILE
		var z := rng.randf_range(-60.0, -14.0) if wood else (-16.0 if rng.randf() < 0.5 else -34.0) + rng.randf_range(-1.5, 1.5)
		var s := rng.randf_range(0.8, 1.4)
		xs.append(Transform3D(Basis.from_scale(Vector3(s, s * rng.randf_range(0.9, 1.3), s)), Vector3(x, FlightRoute.ground(x) + _bump(x, z), z)))
	var mm := _tree_mm[slot].multimesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])

static func _bump(x: float, z: float) -> float:
	return 0.0 if z > -3.0 else (0.8 * sin(x * 0.05 + z * 0.13) + 0.004 * -z * 6.0)

static func _field_color(x: float, row: int) -> Color:
	var cols := [Color(0.42, 0.55, 0.24), Color(0.62, 0.6, 0.3), Color(0.35, 0.47, 0.2), Color(0.52, 0.4, 0.26), Color(0.48, 0.6, 0.3)]
	var i := posmod(int(floor(x / 44.0)) * 3 + row * 2, cols.size())
	return cols[i] if row > 0 else Color(0.5, 0.44, 0.32)   # the front strip is a field road

static func _tree_mesh() -> Mesh:
	var st := SurfaceTool.new()
	var crown := SphereMesh.new()
	crown.radius = 2.2
	crown.height = 4.6
	crown.radial_segments = 8
	crown.rings = 4
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.25
	trunk.bottom_radius = 0.35
	trunk.height = 2.4
	trunk.radial_segments = 6
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_colored(st, crown, Vector3(0, 4.0, 0), Color(0.24, 0.4, 0.18))
	_add_colored(st, trunk, Vector3(0, 1.2, 0), Color(0.35, 0.25, 0.16))
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh

# Copies a primitive mesh into the tool with one vertex colour (append_from would keep the primitive's missing colours).
static func _add_colored(st: SurfaceTool, mesh: PrimitiveMesh, at: Vector3, c: Color) -> void:
	var arr := mesh.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	st.set_color(c)
	for i in idx:
		st.add_vertex(verts[i] + at)

# Middle section: big soft cloud banks, some in the flight plane (they hide what is behind them).
func _build_cloud_banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mat := _flat(Color(0.93, 0.94, 0.96, 0.55), 0.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var x := 1750.0
	while x < 3700.0:
		var c := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		c.mesh = s
		c.material_override = mat
		var r := rng.randf_range(7.0, 16.0)
		var z := rng.randf_range(-40.0, 4.0) if rng.randf() < 0.7 else rng.randf_range(-6.0, 6.0)
		c.position = Vector3(x, FlightRoute.cruise_y(x) + rng.randf_range(-16.0, 16.0), z)
		c.scale = Vector3(r * 2.2, r * 0.7, r)
		add_child(c)
		x += rng.randf_range(18.0, 45.0)

func _build_cloud_sea() -> void:
	var sea := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(3200.0, 1400.0)
	sea.mesh = p
	sea.material_override = _flat(Color(0.95, 0.95, 0.97), 0.0)
	sea.position = Vector3(4750.0, FlightRoute.CLOUD_DECK_Y - 1.0, -600.0)
	add_child(sea)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var puffs := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 10
	s.rings = 5
	mm.mesh = s
	mm.instance_count = 420
	for i in mm.instance_count:
		var x := rng.randf_range(3250.0, 6300.0)
		var z := rng.randf_range(-260.0, 6.0)
		var r := rng.randf_range(5.0, 14.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r * 1.8, r * 0.45, r)), Vector3(x, FlightRoute.CLOUD_DECK_Y - r * 0.2, z)))
	puffs.multimesh = mm
	puffs.material_override = _flat(Color(0.97, 0.97, 0.99), 0.0)
	add_child(puffs)

# The mothership: a huge disc in the cloud sea, a dome, rim lights, and a landing deck that reaches the flight plane.
func _build_ship() -> void:
	var ship := Node3D.new()
	ship.name = "Mothership"
	ship.position = Vector3(SHIP_X, FlightRoute.DECK_Y - 16.0, SHIP_Z)
	add_child(ship)
	var hull := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = SHIP_R
	c.bottom_radius = SHIP_R * 0.8
	c.height = 30.0
	c.radial_segments = 64
	hull.mesh = c
	hull.material_override = _flat(Color(0.5, 0.53, 0.58), 0.0)
	ship.add_child(hull)
	var dome := MeshInstance3D.new()
	var d := SphereMesh.new()
	d.radius = 110.0
	d.height = 80.0
	dome.mesh = d
	dome.position.y = 15.0
	dome.material_override = _flat(Color(0.36, 0.5, 0.56), 0.0)
	ship.add_child(dome)
	var lights := _flat(Color(0.3, 1.0, 0.85), 3.0)
	for i in 48:
		var a := TAU * i / 48.0
		FlightPlane._box(ship, Vector3(cos(a) * (SHIP_R + 0.5), 0.0, sin(a) * (SHIP_R + 0.5)), Vector3(4.0, 2.0, 4.0), lights)
	# The deck (in the flight plane, z = 0) with edge lights and a touchdown zone.
	var deck := Node3D.new()
	deck.name = "Deck"
	add_child(deck)
	var deck_len := FlightRoute.DECK_X1 - FlightRoute.DECK_X0
	var top := FlightRoute.DECK_Y
	FlightPlane._box(deck, Vector3(FlightRoute.DECK_X0 + deck_len * 0.5, top - 2.0, -12.0), Vector3(deck_len, 4.0, 36.0), _flat(Color(0.42, 0.45, 0.5), 0.0))
	FlightPlane._box(deck, Vector3(FlightRoute.DECK_X0 + 60.0, top + 0.02, 0.0), Vector3(90.0, 0.05, 6.0), _flat(Color(0.95, 0.85, 0.2), 0.6))
	var edge := _flat(Color(1.0, 0.55, 0.15), 3.0)
	var x := FlightRoute.DECK_X0
	while x <= FlightRoute.DECK_X1:
		FlightPlane._box(deck, Vector3(x, top + 0.3, 5.0), Vector3(0.6, 0.6, 0.6), edge)
		x += 20.0

func _build_beams() -> void:
	for b in FlightRoute.BEAMS:
		var root := Node3D.new()
		root.position = Vector3(float(b.x), FlightRoute.CLOUD_DECK_Y, 0.0)
		add_child(root)
		var col := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		col.mesh = c
		var mat := _flat(Color(0.35, 1.0, 0.9, 0.5), 2.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		col.material_override = mat
		root.add_child(col)
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = FlightRoute.BEAM_WIDTH * 0.5
		t.outer_radius = FlightRoute.BEAM_WIDTH * 0.5 + 0.6
		ring.mesh = t
		ring.position.y = 0.5
		ring.material_override = _flat(Color(0.35, 1.0, 0.9), 2.0)
		root.add_child(ring)
		_beams.append({"def": b, "col": col, "mat": mat})

func _show_beam(b: Dictionary, state: int) -> void:
	var col: MeshInstance3D = b.col
	var mat: StandardMaterial3D = b.mat
	col.visible = state != 0
	var h := 70.0
	var r := 0.5 if state == 1 else FlightRoute.BEAM_WIDTH * 0.5
	col.scale = Vector3(r, h, r)
	col.position.y = h * 0.5
	mat.albedo_color.a = 0.28 if state == 1 else 0.6

static func _flat(c: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(c.r, c.g, c.b)
		m.emission_energy_multiplier = glow
	return m
