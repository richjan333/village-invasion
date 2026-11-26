class_name FlightScenery
extends Node3D
# What the plane flies over (grey box): recycled ground tiles with field strips and trees, cloud banks in the middle section,
# the cloud sea and the mothership with its landing deck at the end, the beam columns, and a far silhouette of the ship
# that grows as the flight goes on. Only TILES ground tiles exist at a time; they are rebuilt when the camera moves on.
# Detail pass (2026-11-05): villages with a church, farmsteads, haystacks, power line poles, ponds and a smoking house on the
# tiles; flocks of birds that the plane overtakes; far cloud layers in the middle; the Tripo mothership as the far silhouette and
# over the grey hull, with patrol saucers circling it.

const TILE := 160.0
const TILES := 4
const STEP := 4.0
const Z_FAR := -70.0
const Z_NEAR := 10.0
const Z_VERGE := 34.0
const SHIP_X := 5450.0
const SHIP_Z := -300.0
const SHIP_R := 285.0

var _tiles: Array[MeshInstance3D] = []
var _tile_index: Array[int] = []
var _tree_mm: Array[MultiMeshInstance3D] = []
var _ground_mat: StandardMaterial3D
var _beams: Array[Dictionary] = []
var _far_ship: Node3D
var _wands: Array[MeshInstance3D] = []      # the deck marshallers' lit wands, waving the plane in
var _house_mm: Array[MultiMeshInstance3D] = []
var _stack_mm: Array[MultiMeshInstance3D] = []
var _pole_mm: Array[MultiMeshInstance3D] = []
var _church_mm: Array[MultiMeshInstance3D] = []
var _smoke: Array[CPUParticles3D] = []
var _birds: MultiMeshInstance3D
var _patrol: Array[Node3D] = []
var _details: FlightDetails
var _sky: FlightSky
var _ship_dressing: FlightShip
var _lifts: Array[Dictionary] = []      # far abduction beams over the fields: {"x", "cows": [Node3D], "top": float}
const LIFTS := [[620.0, -190.0], [1240.0, -230.0], [1660.0, -170.0]]      # route x, z: saucers pulling cows up, far behind the flight plane
const FLOCKS := [[260.0, -18.0, 12.0], [640.0, -28.0, 16.0], [1060.0, -15.0, 10.0], [1420.0, -32.0, 18.0], [1760.0, -20.0, 14.0],
	[2350.0, -24.0, 6.0], [3000.0, -30.0, 10.0]]      # route x, z, height over the cruise line
const FLOCK_N := 9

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
		_house_mm.append(_slot_mm(_house_mesh()))
		_stack_mm.append(_slot_mm(_stack_mesh()))
		_pole_mm.append(_slot_mm(_pole_mesh()))
		_church_mm.append(_slot_mm(_church_mesh()))
		_smoke.append(_smoke_column())
	_details = FlightDetails.new()
	_details.name = "FlightDetails"
	add_child(_details)
	_details.build(TILES)
	_build_birds()
	_sky = FlightSky.new()
	_sky.name = "FlightSky"
	add_child(_sky)
	_sky.build()
	_build_cloud_sea()
	_build_ship()
	_ship_dressing = FlightShip.new()
	_ship_dressing.name = "ShipDressing"
	add_child(_ship_dressing)
	_ship_dressing.build()
	_build_beams()
	_build_lifts()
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
	var far_model := _fit_model("mothership", 120.0)      # the Tripo ship over the grey disc; the disc stays as the fallback
	if far_model:
		disc.visible = false
		_far_ship.add_child(far_model)

func update(cam: Vector3, clock: float) -> void:
	for i in _wands.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		_wands[i].rotation_degrees.z = -side * (35.0 + 30.0 * sin(clock * 4.0 + float(i / 2) * 1.3))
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
	_update_birds(cam, clock)
	_details.update(cam, clock)
	_sky.update(cam, clock)
	_ship_dressing.update(cam, clock)
	for l in _lifts:
		var near := absf(float(l.x) - cam.x) < 520.0
		(l.root as Node3D).visible = near
		if near:
			for i in (l.cows as Array).size():
				var c: Node3D = l.cows[i]
				var t := fposmod(clock * 0.07 + i / 3.0, 1.0)
				c.position.y = lerpf(0.0, float(l.top) - 6.0, t)
				c.rotation.y = clock * 0.6 + i
				c.scale = Vector3.ONE * 4.0 * (1.0 - 0.6 * t)
	for i in _patrol.size():      # patrol saucers circle the mothership far behind the flight plane
		var a := clock * 0.12 + i * TAU / _patrol.size()
		_patrol[i].position = Vector3(SHIP_X - 260.0 + cos(a) * 420.0, FlightRoute.DECK_Y + 30.0 + 18.0 * sin(a * 2.0 + i), SHIP_Z + 180.0 + sin(a) * 140.0)
	# Far silhouette: rides with the camera, closer and bigger with progress, gone once the real ship is in view.
	var p := clampf(cam.x / FlightRoute.SECTIONS[2].x0, 0.0, 1.0)
	_far_ship.visible = cam.x < 4950.0      # (it vanished at 3900 and the ship section showed only clouds until the deck)
	_far_ship.position = Vector3(cam.x + lerpf(900.0, 420.0, p), lerpf(260.0, 150.0, p), -1400.0)
	_far_ship.scale = Vector3.ONE * lerpf(0.7, 1.6, p)
	if cam.x > FlightRoute.SECTIONS[2].x0:      # over the sea it closes in on the real ship's place and size, sliding off to the right as it should
		var t := smoothstep(FlightRoute.SECTIONS[2].x0, 4950.0, cam.x)
		_far_ship.position = _far_ship.position.lerp(Vector3(SHIP_X, FlightRoute.DECK_Y - 8.0, SHIP_Z), t * t)
		_far_ship.scale = Vector3.ONE * lerpf(1.6, SHIP_R * 2.0 / 120.0, t * t)

func _fill_tile(slot: int, k: int) -> void:
	_tile_index[slot] = k
	var x0 := k * TILE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [Z_VERGE, Z_NEAR, 2.0, -8.0, -22.0, -40.0, Z_FAR]      # a grass verge in front of the field road (the road was the edge of the world at the frame's foot)
	var n := int(TILE / STEP)
	for i in n:
		var xa := x0 + i * STEP
		var xb := xa + STEP
		for rv in rows.size() - 1:
			var za: float = rows[rv]
			var zb: float = rows[rv + 1]
			if rv == 0:
				for s in 3:      # the verge: three mown bands
					var z0 := lerpf(za, zb, s / 3.0)
					var z1 := lerpf(za, zb, (s + 1) / 3.0)
					st.set_color(Color(0.44, 0.56, 0.26).lightened(0.05 * s) if posmod(int(floor(xa / 12.0)), 2) == 0 else Color(0.42, 0.54, 0.25).lightened(0.05 * s))
					var va := Vector3(xa, FlightRoute.ground(xa), z0)
					var vb := Vector3(xb, FlightRoute.ground(xb), z0)
					var vc := Vector3(xb, FlightRoute.ground(xb), z1)
					var vd := Vector3(xa, FlightRoute.ground(xa), z1)
					for v in [va, vc, vb, va, vd, vc]:
						st.add_vertex(v)
				continue
			var r := rv - 1
			# Crop rows: every field strip is cut into 2-4 m bands that alternate in tone; every other field has its rows across the flight.
			var field := int(floor(xa / 44.0))
			var across := r > 0 and posmod(field, 2) == 1
			var sub := 5 if r == 0 else (1 if across else maxi(1, int(round((za - zb) / (2.2 + 0.4 * r)))))      # the road: verge, rut, grass crown, rut, verge
			for s in sub:
				var z0 := lerpf(za, zb, float(s) / sub)
				var z1 := lerpf(za, zb, float(s + 1) / sub)
				var col := _field_color(xa, r)
				if r == 0:
					col = [Color(0.43, 0.55, 0.26), Color(0.5, 0.42, 0.3), Color(0.47, 0.56, 0.29), Color(0.48, 0.4, 0.29), Color(0.41, 0.53, 0.25)][s]
				if r > 0:
					var odd := (posmod(int(floor(xa / STEP)), 2) if across else s % 2) == 1
					col = col.darkened(0.07) if odd else col.lightened(0.04)
				st.set_color(col)
				var a := Vector3(xa, FlightRoute.ground(xa) + _bump(xa, z0), z0)
				var b := Vector3(xb, FlightRoute.ground(xb) + _bump(xb, z0), z0)
				var c := Vector3(xb, FlightRoute.ground(xb) + _bump(xb, z1), z1)
				var d := Vector3(xa, FlightRoute.ground(xa) + _bump(xa, z1), z1)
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
		if _wet(x, z):
			continue
		xs.append(Transform3D(Basis.from_scale(Vector3(s, s * rng.randf_range(0.9, 1.3), s)), Vector3(x, FlightRoute.ground(x) + _bump(x, z), z)))
	var mm := _tree_mm[slot].multimesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	_fill_extras(slot, k, x0, rng)
	_details.fill_tile(slot, k, x0)

static func _bump(x: float, z: float) -> float:
	return 0.0 if z > -3.0 else (0.8 * sin(x * 0.05 + z * 0.13) + 0.004 * -z * 6.0)

static func _wet(x: float, z: float) -> bool:      # inside a fish pond (row 3 of the tile, see _field_color)
	return z < -20.0 and z > -42.0 and posmod(int(floor(x / 44.0)), 11) == 4

static func _field_color(x: float, row: int) -> Color:
	var cols := [Color(0.42, 0.55, 0.24), Color(0.62, 0.6, 0.3), Color(0.35, 0.47, 0.2), Color(0.52, 0.4, 0.26), Color(0.48, 0.6, 0.3)]
	var i := posmod(int(floor(x / 44.0)) * 3 + row * 2, cols.size())
	if row == 3 and posmod(int(floor(x / 44.0)), 11) == 4:
		return Color(0.32, 0.46, 0.55)      # a fish pond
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

# ------------------------------------------------------------ detail pass: villages, stacks, poles, smoke, birds, patrols

func _slot_mm(mesh: Mesh) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	mi.multimesh = m
	add_child(mi)
	return mi

static func _fill(mi: MultiMeshInstance3D, xs: Array[Transform3D]) -> void:
	mi.multimesh.instance_count = xs.size()
	for i in xs.size():
		mi.multimesh.set_instance_transform(i, xs[i])

static func _at(x: float, z: float, s: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(x, FlightRoute.ground(x) + _bump(x, z), z))

# Every fourth tile has a village (houses round a church), the others a farmstead or two; haystacks in the fields, a power line.
func _fill_extras(slot: int, k: int, x0: float, rng: RandomNumberGenerator) -> void:
	var houses: Array[Transform3D] = []
	var stacks: Array[Transform3D] = []
	var poles: Array[Transform3D] = []
	var church: Array[Transform3D] = []
	var village := posmod(k, 4) == 2
	if village:
		var vx := x0 + rng.randf_range(40.0, 110.0)
		church.append(_at(vx, -44.0, 1.0))
		for i in rng.randi_range(10, 15):
			var hx := vx + rng.randf_range(-38.0, 38.0)
			var hz := rng.randf_range(-58.0, -26.0)
			if absf(hx - vx) < 6.0 and absf(hz + 44.0) < 6.0:
				continue
			if not _wet(hx, hz):
				houses.append(_at(hx, hz, rng.randf_range(0.85, 1.2), [0.0, PI * 0.5][rng.randi() % 2]))
	else:
		for f in rng.randi_range(1, 2):
			var fx := x0 + rng.randf_range(10.0, TILE - 10.0)
			var fz := rng.randf_range(-55.0, -30.0)
			for i in 3:
				if not _wet(fx + i * 7.5, fz - (i % 2) * 5.0):
					houses.append(_at(fx + i * 7.5, fz - (i % 2) * 5.0, rng.randf_range(0.9, 1.3), PI * 0.5 * (i % 2)))
	for i in 10:
		var sx := x0 + rng.randf() * TILE
		var sz := rng.randf_range(-40.0, -10.0)
		if not _wet(sx, sz):
			stacks.append(_at(sx, sz, rng.randf_range(0.8, 1.2)))
	var px := x0
	while px < x0 + TILE:
		poles.append(_at(px, -47.0, 1.0))
		px += 40.0
	_fill(_house_mm[slot], houses)
	_fill(_stack_mm[slot], stacks)
	_fill(_pole_mm[slot], poles)
	_fill(_church_mm[slot], church)
	# One house in the village burns after the night's raid: a smoke column leaning with the wind.
	var sm := _smoke[slot]
	sm.emitting = village and x0 < FlightRoute.SECTIONS[1].x1 and not houses.is_empty()
	if sm.emitting:
		sm.position = houses[0].origin + Vector3(0, 4.0, 0)
		sm.restart()

static var _glb_cache := {}

# The first mesh of a Tripo GLB (textured, origin at its base) for a MultiMesh; null when the file is missing (the grey-box meshes below stay as the fallback).
static func _glb_mesh(path: String) -> Mesh:
	if _glb_cache.has(path):
		return _glb_cache[path]
	var mesh: Mesh = null
	if ResourceLoader.exists(path):
		var inst := (load(path) as PackedScene).instantiate()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null:
				mesh = mi.mesh
				break
		inst.free()
	_glb_cache[path] = mesh
	return mesh

static func _house_mesh() -> Mesh:
	var tripo := _glb_mesh("res://assets/tripo/story/farmhouse.glb")
	if tripo:
		return tripo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walls := BoxMesh.new()
	walls.size = Vector3(6.0, 3.4, 5.0)
	_add_colored(st, walls, Vector3(0, 1.7, 0), Color(0.9, 0.86, 0.76))
	var roof := PrismMesh.new()
	roof.size = Vector3(6.8, 2.4, 5.6)
	_add_colored(st, roof, Vector3(0, 4.6, 0), Color(0.62, 0.26, 0.18))
	var door := BoxMesh.new()
	door.size = Vector3(1.0, 1.9, 0.1)
	_add_colored(st, door, Vector3(-1.4, 0.95, 2.52), Color(0.36, 0.26, 0.18))
	var win := BoxMesh.new()
	win.size = Vector3(1.0, 0.9, 0.1)
	_add_colored(st, win, Vector3(1.3, 1.9, 2.52), Color(0.25, 0.32, 0.38))
	return _commit(st)

static func _church_mesh() -> Mesh:
	var tripo := _glb_mesh("res://assets/tripo/story/church.glb")
	if tripo:
		return tripo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nave := BoxMesh.new()
	nave.size = Vector3(14.0, 6.0, 7.0)
	_add_colored(st, nave, Vector3(4.0, 3.0, 0), Color(0.93, 0.9, 0.8))
	var roof := PrismMesh.new()
	roof.size = Vector3(14.6, 3.6, 7.6)
	_add_colored(st, roof, Vector3(4.0, 7.8, 0), Color(0.45, 0.24, 0.18))
	var tower := BoxMesh.new()
	tower.size = Vector3(3.6, 15.0, 3.6)
	_add_colored(st, tower, Vector3(-4.6, 7.5, 0), Color(0.95, 0.92, 0.82))
	var spire := CylinderMesh.new()
	spire.top_radius = 0.0
	spire.bottom_radius = 2.4
	spire.height = 7.0
	spire.radial_segments = 8
	_add_colored(st, spire, Vector3(-4.6, 18.5, 0), Color(0.3, 0.42, 0.36))
	return _commit(st)

static func _stack_mesh() -> Mesh:
	var tripo := _glb_mesh("res://assets/tripo/story/haystack.glb")
	if tripo:
		return tripo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 1.7
	c.height = 2.8
	c.radial_segments = 8
	_add_colored(st, c, Vector3(0, 1.4, 0), Color(0.78, 0.66, 0.36))
	return _commit(st)

static func _pole_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := BoxMesh.new()
	p.size = Vector3(0.35, 10.0, 0.35)
	_add_colored(st, p, Vector3(0, 5.0, 0), Color(0.42, 0.34, 0.26))
	var bar := BoxMesh.new()
	bar.size = Vector3(0.25, 0.25, 3.2)
	_add_colored(st, bar, Vector3(0, 9.4, 0), Color(0.42, 0.34, 0.26))
	var wire := BoxMesh.new()      # the wire to the next pole (40 m)
	wire.size = Vector3(40.0, 0.06, 0.06)
	for z in [-1.3, 1.3]:
		_add_colored(st, wire, Vector3(20.0, 9.1, z), Color(0.2, 0.2, 0.2))
	return _commit(st)

static func _commit(st: SurfaceTool) -> Mesh:
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh

func _smoke_column() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.direction = Vector3(0.15, 1, 0)
	p.spread = 14.0
	p.initial_velocity_min = 2.6
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0.55, -0.05, 0)
	p.damping_min = 0.1
	p.damping_max = 0.2
	p.angle_min = -180
	p.angle_max = 180
	p.scale_amount_min = 2.2
	p.scale_amount_max = 3.6
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = curve
	var quad := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = RouteLife._puff()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	p.mesh = quad
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.1, 1.0])
	ramp.colors = PackedColorArray([Color(0.22, 0.21, 0.22, 0.0), Color(0.26, 0.25, 0.26, 0.55), Color(0.55, 0.55, 0.58, 0.0)])
	p.color_ramp = ramp
	p.emitting = false
	add_child(p)
	return p

# Flocks the plane overtakes: each flies on slowly from its own spot, wings beating; only the near ones are drawn.
func _build_birds() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := BoxMesh.new()
	body.size = Vector3(0.5, 0.14, 0.14)
	_add_colored(st, body, Vector3.ZERO, Color(0.12, 0.12, 0.13))
	var wing := BoxMesh.new()
	wing.size = Vector3(0.22, 0.03, 0.55)
	for z in [-0.3, 0.3]:
		_add_colored(st, wing, Vector3(-0.02, 0.04, z), Color(0.15, 0.15, 0.16))
	_birds = _slot_mm(_commit(st))
	_birds.multimesh.instance_count = FLOCKS.size() * FLOCK_N

func _update_birds(cam: Vector3, clock: float) -> void:
	var mm := _birds.multimesh
	for f in FLOCKS.size():
		var fl: Array = FLOCKS[f]
		var head := Vector3(float(fl[0]) + clock * 9.0, FlightRoute.cruise_y(float(fl[0])) + float(fl[2]), float(fl[1]))
		var near := absf(head.x - cam.x) < 160.0
		for i in FLOCK_N:
			var j := f * FLOCK_N + i
			if not near:
				mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
				continue
			var side := 1.0 if i % 2 else -1.0
			var rank := float((i + 1) / 2)
			var p := head + Vector3(-rank * 1.6, sin(clock * 1.3 + i) * 0.3, side * rank * 1.3)
			var beat := 0.35 + 0.65 * absf(sin(clock * 9.0 + i * 0.7))
			mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3(1.4, 1.4 * beat, 1.4 + 0.6 * beat)), p))

# A model from Art, scaled to `width` metres across (its widest horizontal extent), centred on its own origin.
static func _fit_model(model: String, width: float) -> Node3D:
	var n := Art.model(model, false)
	if n == null:
		return null
	var box := AABB()
	var first := true
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)      # a single-mesh model is unwrapped down to the mesh itself
	for mi: MeshInstance3D in meshes:
		var b := mi.get_aabb() if mi == n else mi.transform * mi.get_aabb()
		var p := mi.get_parent()
		while mi != n and p != n and p is Node3D:
			b = (p as Node3D).transform * b
			p = p.get_parent()
		box = b if first else box.merge(b)
		first = false
	var w := maxf(box.size.x, box.size.z)
	if w > 0.0:
		n.scale = Vector3.ONE * (width / w)
		n.position = -box.get_center() * n.scale.x
	return n

# Far behind the fields the story goes on: saucers hang over the farmland and pull the last cows up their beams.
func _build_lifts() -> void:
	for lf in LIFTS:
		var x: float = lf[0]
		var z: float = lf[1]
		var root := Node3D.new()
		root.position = Vector3(x, FlightRoute.ground(x), z)
		add_child(root)
		var top := 95.0
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 6.0
		cm.bottom_radius = 13.0
		cm.height = top
		col.mesh = cm
		var mat := _flat(Color(0.45, 1.0, 0.9, 0.22), 1.2)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		col.material_override = mat
		col.position.y = top * 0.5
		root.add_child(col)
		var ship := Art.model("saucer_fighter", false)
		if ship == null:
			ship = Art.model("drone", false)
		if ship:
			ship.scale = Vector3.ONE * 9.0
			ship.position.y = top + 4.0
			root.add_child(ship)
		var cows: Array = []
		for i in 3:
			var cow := Art.model("cow" if i % 2 == 0 else "cow2", false)
			if cow == null:
				break
			root.add_child(cow)
			cows.append(cow)
		_lifts.append({"x": x, "root": root, "cows": cows, "top": top})

# Under the puffs of the sea (FlightSky._build_sea) a floor of cloud: it was one flat white plane, and from the climb its front edge showed as a
# hard cut across the fields. Now a grid with vertex colours - lit crests and blue-grey hollows in soft noise, warming toward dusk along the route -
# whose leading edge rolls down into the haze below, so the sea begins as a cloud bank, not a sheet.
func _build_cloud_sea() -> void:
	var x0 := 3420.0      # behind the front of the puff carpet (3250), which hides where the floor starts
	var x1 := 6350.0
	var z0 := -1300.0
	var z1 := 60.0
	var nx := 96
	var nz := 30
	var noise := FastNoiseLite.new()
	noise.seed = 707
	noise.frequency = 0.012
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	var cols: Array[Color] = []
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(x0, x1, float(i) / nx)
			var z := lerpf(z0, z1, float(j) / nz)
			var n := noise.get_noise_2d(x, z)
			var front := smoothstep(x0, x0 + 300.0, x)      # the bank rolls down at its leading edge
			var y := FlightRoute.CLOUD_DECK_Y - 2.5 + n * 3.0 - pow(1.0 - front, 1.5) * 90.0      # down into the ground (45 m left a sharp edge in the air)
			var dusk := smoothstep(3200.0, 5000.0, x)
			var lit := Color(0.9, 0.91, 0.94).lerp(Color(0.84, 0.54, 0.38), dusk)
			var hollow := Color(0.54, 0.6, 0.78).lerp(Color(0.36, 0.28, 0.48), dusk)
			pts.append(Vector3(x, y, z))
			cols.append(hollow.lerp(lit, clampf(0.5 + n * 1.4, 0.0, 1.0)))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for idx in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.set_color(cols[idx])
				st.add_vertex(pts[idx])
	var sea := MeshInstance3D.new()
	sea.name = "CloudSeaFloor"
	sea.mesh = st.commit()
	var m := _flat(Color.WHITE, 0.0)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true      # (read as linear, the mid tones came out near white and the floor washed the sea out)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # the vertex colours carry the light and shade of the cloud tops
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	sea.material_override = m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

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
	var tripo := _fit_model("mothership", SHIP_R * 2.0)      # the Tripo ship dresses the grey hull (the hull keeps the shape the flight needs)
	if tripo:
		tripo.position.y += 8.0
		ship.add_child(tripo)
		dome.visible = false
	for i in 6:
		var sau := Art.model("drone", false)
		if sau == null:
			break
		sau.scale = Vector3.ONE * 6.0
		add_child(sau)
		_patrol.append(sau)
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
	FlightPlane._box(deck, Vector3(FlightRoute.DECK_X0 + deck_len * 0.5, top - 2.0, -12.0), Vector3(deck_len, 4.0, 36.0), _flat(Color(0.23, 0.25, 0.3), 0.0))
	var rib := _flat(Color(0.12, 0.13, 0.16), 0.0)
	var glow := _flat(Color(0.3, 1.0, 0.85), 2.2)
	FlightPlane._box(deck, Vector3(FlightRoute.DECK_X0 + deck_len * 0.5, top - 0.25, 6.05), Vector3(deck_len, 0.25, 0.12), glow)      # a lit edge along the deck's front
	FlightPlane._box(deck, Vector3(FlightRoute.DECK_X0 + deck_len * 0.5, top - 3.6, 6.05), Vector3(deck_len, 0.2, 0.12), glow)
	# Under the deck a stepped-back hull going down into the cloud sea (the deck floated over it like a plank), with a row of lit portholes.
	FlightPlane._box(deck, Vector3(FlightRoute.DECK_X0 + deck_len * 0.5, top - 10.0, -12.0), Vector3(deck_len - 10.0, 12.0, 28.0), _flat(Color(0.2, 0.21, 0.26), 0.0))
	var port_warm := _flat(Color(1.0, 0.66, 0.36), 1.6)
	var port_cyan := _flat(Color(0.3, 1.0, 0.85), 1.6)
	var px := FlightRoute.DECK_X0 + 2.0
	var k := 0
	while px <= FlightRoute.DECK_X1 - 8.0:
		FlightPlane._box(deck, Vector3(px, top - 7.0, 2.06), Vector3(1.2, 0.8, 0.1), port_cyan if k % 4 == 3 else port_warm)
		px += 7.0
		k += 1
	var win := _flat(Color(0.95, 0.62, 0.34), 0.7)
	var rx := FlightRoute.DECK_X0
	while rx <= FlightRoute.DECK_X1:      # ribs on the deck's face, between them a band of lit windows (dark hatches read as holes at dusk)
		FlightPlane._box(deck, Vector3(rx, top - 2.0, 6.05), Vector3(0.7, 3.8, 0.2), rib)
		FlightPlane._box(deck, Vector3(rx + 10.0, top - 1.9, 6.04), Vector3(7.0, 2.2, 0.08), rib)
		for wi in 3:
			FlightPlane._box(deck, Vector3(rx + 8.0 + wi * 2.0, top - 1.9, 6.1), Vector3(1.3, 0.8, 0.06), win)
		rx += 20.0
	for li in 5:      # floodlights over the deck: pools of warm light the plane rolls through
		var o := OmniLight3D.new()
		o.position = Vector3(FlightRoute.DECK_X0 + 30.0 + li * 85.0, top + 9.0, -8.0)
		o.light_color = Color(1.0, 0.84, 0.62)
		o.light_energy = 2.0
		o.omni_range = 34.0
		o.shadow_enabled = false
		deck.add_child(o)
	# The ground crew: aliens at the back edge of the deck (out of the landing lane), two waving lit wands at the touchdown zone.
	var wand := _flat(Color(1.0, 0.45, 0.1), 4.0)
	for ci in 4:
		var crew := _fit_model("runner", 1.0)
		if crew == null:
			break
		var cx: float = FlightRoute.DECK_X0 + float([48.0, 70.0, 140.0, 300.0][ci])
		crew.position += Vector3(cx, top + 1.15, -27.5 + (ci % 2) * 0.8)
		crew.rotation_degrees.y = float([-20.0, 10.0, 30.0, -10.0][ci])
		deck.add_child(crew)
		if ci < 2:      # the marshallers' wands, held up in a V
			for side: float in [-1.0, 1.0]:
				var wd := FlightPlane._box(deck, Vector3(cx + side * 0.55, top + 2.6, -26.6), Vector3(0.14, 0.9, 0.14), wand)
				wd.rotation_degrees.z = -side * 30.0
				_wands.append(wd)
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
