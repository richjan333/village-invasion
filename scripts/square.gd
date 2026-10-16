class_name Square
extends RefCounted
# The square (milestone 6): a big paved arena at the end of the village. Back row from the left: the brutalist culture house, the Central Committee
# building (ÚV, the goal of the first part) and the department store (closed). A rocket monument stands in the middle, panel blocks close the sides.
# Everything is a plain prop or box; colliders are solid boxes so enemy bolts stop at them: sandbags, planters, wrecks and the rocket are the cover.

const X0 := Level.SQ_X0
const X1 := Level.SQ_X1
const ZF := Level.SQ_ZF
const ZB := Level.SQ_ZB
const FRONT := -42.0                         # z of the front face of the culture house and the department store
const UV_FRONT := -40.0
const UV_X := X0 + 38.0
const KD_X := X0 + 13.5
const OD_X := X0 + 62.5
const ROCKET := Vector3(X0 + 38.0, 0.0, -21.0)
const DOOR := Vector3(UV_X, 1.2, UV_FRONT + 0.8)

# Single source of truth: [kind, x, z, hp, yaw, collider size]. Visual roots stay
# live in both scenery modes; Destructible pairs each root and Solid by X/Z.
const COVER := [
	["bags", X0 + 12.0, -10.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 64.0, -10.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 22.0, -28.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 54.0, -28.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)],
	["bags", X0 + 38.0, -4.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 8.0, -22.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 68.0, -22.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)],
	["planter", X0 + 30.0, -14.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 46.0, -14.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 18.0, -18.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 58.0, -18.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)],
	["planter", X0 + 30.0, -33.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 46.0, -33.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)],
	["wreck", X0 + 14.0, -4.0, 160, 20.0, Vector3(3.6, 1.4, 2.0)], ["wreck", X0 + 60.0, -5.0, 160, -15.0, Vector3(3.6, 1.4, 2.0)], ["wreck", X0 + 26.0, -32.0, 160, 5.0, Vector3(3.6, 1.4, 2.0)], ["wreck", X0 + 50.0, -32.0, 160, -8.0, Vector3(3.6, 1.4, 2.0)],
]

# where the aliens come from: both ends of the street, four alleys between the back buildings (and the sky for drones)
const SPAWNS := [
	Vector3(X0 - 8.0, 0.0, 2.0), Vector3(X1 + 10.0, 0.0, 2.0),
	Vector3(X0 + 1.7, 0.0, -52.0), Vector3(X0 + 25.25, 0.0, -52.0), Vector3(X0 + 50.75, 0.0, -52.0), Vector3(X1 - 1.7, 0.0, -52.0),
]

static func build(L: Level) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1989
	_floor(L)
	_buildings(L)
	_sides(L)
	_rocket(L)
	_cover(L)
	_kiosk(L)
	_dressing(L, rng)
	_facades(L)
	_edge_details(L)
	_entrance_markers(L)

# Walkable area for the aliens: the paving plus the street mouths and alleys, with every solid box carved out (agent radius keeps a heavy off the corners).
# Called by Level.build once the scenery (which holds the solids) is in the tree.
const MARGIN := 0.7

static func bake_nav(L: Level) -> void:
	var data := _nav_data(L)
	var nm := _nav_mesh()
	NavigationServer3D.bake_from_source_geometry_data(nm, data)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nm
	region.name = "SquareNav"
	L.add_child(region)

# After cover collapses: bake again in the background and swap the mesh in.
static func rebake_nav(L: Level) -> void:
	var region := L.get_node_or_null("SquareNav") as NavigationRegion3D
	if region == null:
		return
	var nm := _nav_mesh()
	NavigationServer3D.bake_from_source_geometry_data_async(nm, _nav_data(L), func():
		if is_instance_valid(region) and region.is_inside_tree():
			region.navigation_mesh = nm)

static func _nav_mesh() -> NavigationMesh:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.75
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.25
	nm.agent_max_slope = 20.0
	return nm

static func _nav_data(L: Level) -> NavigationMeshSourceGeometryData3D:
	var data := NavigationMeshSourceGeometryData3D.new()
	var x0 := X0 - 14.0
	var x1 := X1 + 16.0
	var zf := ZF + 4.0
	var zb := ZB - 12.0
	data.add_faces(PackedVector3Array([
		Vector3(x0, 0, zb), Vector3(x1, 0, zb), Vector3(x1, 0, zf),
		Vector3(x0, 0, zb), Vector3(x1, 0, zf), Vector3(x0, 0, zf)]), Transform3D.IDENTITY)
	for c in L.find_children("*", "Solid", true, false):
		var so := c as Solid
		var p := so.global_position
		if p.y - so.size.y / 2.0 < -0.1 or absf(so.rotation.x) > 0.01 or so.collision_layer == 0:
			continue      # the floor collider, the ramp and collapsed cover
		if p.x < x0 or p.x > x1 or p.z < zb or p.z > zf:
			continue
		var hx := so.size.x / 2.0 + MARGIN      # carved obstructions are not eroded by the agent radius, so they are grown by hand
		var hz := so.size.z / 2.0 + MARGIN
		var outline := PackedVector3Array()
		for k in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]:
			outline.append(so.global_transform * Vector3(k.x, 0.0, k.y) * Vector3(1, 0, 1))
		data.add_projected_obstruction(outline, 0.0, p.y + so.size.y / 2.0 + 1.0, true)
	return data

static func _floor(L: Level) -> void:
	# the collider under the whole arena and the streets that end in it (the old ground collider is only 6 m deep)
	L._solid(Vector3((X0 + X1) / 2.0, -0.5, (ZF + ZB - 14.0) / 2.0), Vector3(X1 - X0 + 60.0, 1.0, ZF - ZB + 14.0 + 12.0))
	var cx := (X0 + X1) / 2.0
	var pav := L._box(Vector3(cx, 0.01, (ZF + ZB - 12.0) / 2.0), Vector3(X1 - X0, 0.03, ZF - ZB + 12.0), Color(0.72, 0.70, 0.66))
	pav.set_pattern(Color(0.80, 0.78, 0.74), Color(0.66, 0.64, 0.62), 9, 2.0, true)
	_paving_route(L)
	# grass in front of the paving, so the camera never looks at the void when it is tilted
	L._box(Vector3(cx, -0.04, (4.6 + 30.0) / 2.0), Vector3(X1 - X0 + 140.0, 0.08, 30.0 - 4.6), Color(0.38, 0.48, 0.32))
	L._box(Vector3(cx, -0.03, ZB - 10.0), Vector3(X1 - X0 + 60.0, 0.06, 30.0), Level.GROUND_GRASS)
	# a ring of darker paving and the beds around the rocket
	for r in [[11.0, Color(0.58, 0.56, 0.53)], [7.5, Color(0.66, 0.63, 0.6)]]:
		var ring := L._cyl(Vector3(ROCKET.x, 0.02, ROCKET.z), r[0], 0.03, r[1], false)
		ring.rotation_degrees.z = 0.0
	for a in 4:
		var ang := PI / 4.0 + a * PI / 2.0
		L._box(Vector3(ROCKET.x + cos(ang) * 5.2, 0.12, ROCKET.z + sin(ang) * 5.2), Vector3(2.6, 0.24, 2.6), Color(0.30, 0.50, 0.28))
		L._box(Vector3(ROCKET.x + cos(ang) * 5.2, 0.28, ROCKET.z + sin(ang) * 5.2), Vector3(2.0, 0.12, 2.0), Color(0.85, 0.25, 0.3))
	# a street dressing apron: the main street keeps its pavement and road to the square
	L._box(Vector3(X0 - 2.0, 0.0, 2.7), Vector3(8.0, 0.008, 2.8), Color(0.3, 0.29, 0.33))

# Join disjoint halves at their centre seam: one opaque surface without overlap. A 3.8 m ribbon passes between rocket and planter colliders.
static func _paving_route(L: Level) -> void:
	var polygons: Array[PackedVector2Array] = []
	for side in [-1.0, 1.0]:
		var points := PackedVector2Array([
			Vector2(UV_X, 8), Vector2(UV_X, 3),
			Vector2(UV_X + side * 4.1, -7),
			Vector2(UV_X + side * 4.1, -28), Vector2(UV_X, -36.5)])
		var expanded := Geometry2D.offset_polyline(points, 1.9, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)
		polygons.append(expanded[0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Construct disjoint left/right halves at the shared centre seam. Their union
	# has a hole, so simple polygon triangulation needs each half separately.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var half_plane := PackedVector2Array([
			Vector2(UV_X, 12), Vector2(UV_X + side * 15, 12),
			Vector2(UV_X + side * 15, -40), Vector2(UV_X, -40)])
		for polygon in Geometry2D.intersect_polygons(polygons[i], half_plane):
			var indices := Geometry2D.triangulate_polygon(polygon)
			for j in range(0, indices.size(), 3):
				var a: Vector2 = polygon[indices[j]]
				var b: Vector2 = polygon[indices[j + 1]]
				var c: Vector2 = polygon[indices[j + 2]]
				# Godot uses clockwise front faces (geometric cross points down).
				if (b - a).cross(c - a) < 0:
					var swap := b
					b = c
					c = swap
				for v in [a, b, c]:
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(v.x, 0.07, v.y))
	var mesh := MeshInstance3D.new()
	mesh.name = "SquarePavingRoute"
	mesh.mesh = st.commit()
	mesh.material_override = Art.pattern(Color("b5a78b"), Color("978c76"), 9, 1.0, true)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	L.add_child(mesh)

static func _buildings(L: Level) -> void:
	# culture house, left
	L._prop("kulturni_dum", Vector3(KD_X, 0, FRONT), 1.0, true, true)
	L._solid(Vector3(KD_X, 6.5, FRONT - 6.0), Vector3(20.0, 13.0, 12.0))
	L._label("DŮM KULTURY", Vector3(KD_X + 0.5, 5.15, FRONT + 0.52), 130, 0.0105, Color(1, 1, 1), Color(0.35, 0.02, 0.04))
	# the Central Committee building, centre; the stairs are a ramp for the collider
	L._prop("uv", Vector3(UV_X, 0, UV_FRONT), 1.0, true, true)
	L._solid(Vector3(UV_X, 7.5, UV_FRONT - 6.0), Vector3(22.0, 15.0, 12.0))
	var ramp := L._solid(Vector3(UV_X, 0.55, UV_FRONT + 2.15), Vector3(11.6, 0.2, 4.4))
	ramp.rotation_degrees.x = 15.0
	L._solid(Vector3(UV_X, 0.55, UV_FRONT + 0.2), Vector3(11.6, 1.1, 0.8))
	L._label("ÚSTŘEDNÍ VÝBOR", Vector3(UV_X, 8.4, UV_FRONT + 0.45), 150, 0.0098, Color(1, 0.95, 0.8), Color(0.35, 0.02, 0.04))
	# the department store, right, closed
	L._prop("obchodni_dum", Vector3(OD_X, 0, FRONT), 1.0, true, true)
	L._solid(Vector3(OD_X, 5.0, FRONT - 6.0), Vector3(20.0, 10.0, 12.0))
	L._label("OBCHODNÍ DŮM", Vector3(OD_X, 9.4, FRONT + 0.58), 130, 0.0105, Color(1, 1, 1), Color(0.3, 0.02, 0.04))
	L._label("ZAVŘENO – INVENTURA", Vector3(OD_X, 3.9, FRONT + 0.3), 56, 0.0075, Color(0.2, 0.2, 0.25), Color(0.9, 0.88, 0.8))

static func _sides(L: Level) -> void:
	# panel blocks close the west and east sides behind the street mouths
	for zc in [-16.0, -30.0, -43.0]:
		var w := L._prop("panelak_t6", Vector3(X0, 0, zc), 1.0, true, false)
		if w:
			w.rotation_degrees.y = 90.0
		L._solid(Vector3(X0 - 2.75, 9.0, zc), Vector3(5.5, 18.0, 12.0))
		var e := L._prop("panelak_t5", Vector3(X1, 0, zc), 1.0, true, false)
		if e:
			e.rotation_degrees.y = -90.0
		L._solid(Vector3(X1 + 2.75, 7.5, zc), Vector3(5.5, 15.0, 12.0))

static func _rocket(L: Level) -> void:
	var sc := 0.62          # a 10 m rocket: a taller one hides the hero behind it from the tilted camera
	L._prop("raketa", ROCKET, sc, true, true)
	L._solid(ROCKET + Vector3(0, 1.5, 0), Vector3(3.2, 3.0, 3.2))
	L._label("MÍR", Vector3(ROCKET.x, 1.7, ROCKET.z + 1.2), 90, 0.007, Color(1, 1, 1), Color(0.5, 0.02, 0.04))

# Cover: sandbag walls, concrete planters, a kiosk and car wrecks. All of them stop bolts and bodies.
static func _cover(L: Level) -> void:
	for i in COVER.size():
		var spec: Array = COVER[i]
		var at := Vector3(spec[1], 0, spec[2])
		var size: Vector3 = spec[5]
		var root := Node3D.new()
		root.name = "SquareCover%d" % i
		root.position = at
		root.rotation_degrees.y = spec[4]
		root.add_to_group("square_cover_visual")
		L.add_child(root)
		var so := L._solid(at + Vector3(0, size.y * 0.5, 0), size)
		so.rotation_degrees.y = spec[4]
		match spec[0]:
			"bags":
				# the original sandbag heap (barbed wire, outlines) fills the 3.6 x 1.4 m blocker
				var heap := L._prop("sandbags", at, 1.3, true, false)
				if heap:
					heap.reparent(root, false)
					heap.position = Vector3.ZERO
					heap.rotation = Vector3.ZERO
			"planter":
				# Concrete reaches 1.6 m; foliage is small and sits inside its lip.
				_detail_box(root, Vector3(0, 0.72, 0), Vector3(2.8, 1.44, 1.4), Color("8d8982"))
				_detail_box(root, Vector3(0, 1.52, 0), Vector3(2.8, 0.16, 1.4), Color("c5bda8"))
				_detail_box(root, Vector3(0, 1.61, 0), Vector3(2.35, 0.04, 1.0), Color("413c2e"))
				for x in [-0.7, 0.7]:
					var bush := L._prop("bush_round", at + Vector3(x, 1.55, 0), 0.65, false, false)
					if bush:
						bush.reparent(root, false)
						bush.position = Vector3(x, 1.55, 0)
			"wreck":
				var car := L._prop(Level.CARS[(i - 13) % Level.CARS.size()], at, 1.0, true, false)
				if car:
					car.reparent(root, false)
					car.position = Vector3.ZERO
					_dark_wreck_glass(car)
				var bonnet := _detail_box(root, Vector3(1.05, 1.02, 0), Vector3(1.1, 0.12, 1.55), Color("534438"))
				bonnet.rotation.z = -0.16
				_detail_box(root, Vector3(-0.5, 0.35, 1.01), Vector3(0.9, 0.22, 0.04), Color("392e29"))
		# Each cover remains independently removable, even after merging its details.
		if spec[0] != "bags":
			Art.merge_static(root, [])

static func _dark_wreck_glass(n: Node) -> void:
	if n is MeshInstance3D and ("glass" in n.name.to_lower() or "win" in n.name.to_lower()):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, Art.toon(Color("202b30")))
	for child in n.get_children():
		_dark_wreck_glass(child)

static func _detail_box(root: Node3D, at: Vector3, size: Vector3, color: Color) -> Block:
	var box := Block.box(at, size, color)
	root.add_child(box)
	box.set_surface_override_material(0, box.material_override)
	return box

static func _kiosk(L: Level) -> void:
	# a kiosk and a bus shelter near the street mouths
	L._box(Vector3(X0 + 6.0, 1.2, -6.5), Vector3(3.0, 2.4, 2.2), Color(0.75, 0.3, 0.25))
	L._box(Vector3(X0 + 6.0, 2.5, -6.5), Vector3(3.4, 0.2, 2.6), Color(0.25, 0.25, 0.3))
	L._box(Vector3(X0 + 6.0, 1.4, -5.35), Vector3(2.0, 0.9, 0.05), Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4), 1.2)
	L._label("TABÁK", Vector3(X0 + 6.0, 2.2, -5.3), 70, 0.008, Color(1, 1, 1), Color(0.3, 0.05, 0.05))
	L._solid(Vector3(X0 + 6.0, 1.2, -6.5), Vector3(3.0, 2.4, 2.2))

static func _dressing(L: Level, rng: RandomNumberGenerator) -> void:
	# hedges and trees along the front edge, lamps, benches, flags
	var x := X0 - 6.0
	while x < X1 + 8.0:
		L._prop("hedge", Vector3(x, 0, ZF + 1.4), 1.0, false, false)
		x += 2.0
	for i in 9:
		L._prop("oak" if i % 2 == 0 else "fruit_tree", Vector3(X0 + 4.0 + i * 8.4, 0, ZF + 3.0 + rng.randf() * 1.5), rng.randf_range(0.9, 1.2), false, false)
	for i in 6:
		var lx := X0 + 8.0 + i * 12.0
		L._prop("lamp", Vector3(lx, 0, -8.0 if i % 2 == 0 else -26.0), 1.0, true, false)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.light_energy = 1.6
		l.omni_range = 13.0
		l.position = Vector3(lx + 1.3, 5.5, -8.0 if i % 2 == 0 else -26.0)
		L.add_child(l)
	for i in 5:
		L._bench_at(X0 + 14.0 + i * 12.0, 6.0)
	for i in 3:
		L._box(Vector3(X0 + 30.0 + i * 8.0, 4.0, -39.5), Vector3(0.1, 8.0, 0.1), Color(0.8, 0.8, 0.85))
		L._box(Vector3(X0 + 30.8 + i * 8.0, 7.4, -39.5), Vector3(1.4, 0.9, 0.03), [Color(0.8, 0.14, 0.18), Color(0.15, 0.25, 0.6), Color(0.8, 0.14, 0.18)][i])
	L._label("NÁMĚSTÍ MÍRU", Vector3(X0 + 38.0, 0.11, 6.8), 150, 0.012, Color(0.45, 0.43, 0.4), Color(0.7, 0.68, 0.64)).rotation_degrees.x = -90.0

# Runtime detail roots are intentionally outside Level's static replacement set.
# Their boxes are merged per building/material and work identically with baked scenery.
static func _facades(L: Level) -> void:
	for building in [[KD_X, FRONT, 20.0], [UV_X, UV_FRONT, 22.0], [OD_X, FRONT, 20.0]]:
		var root := Node3D.new()
		root.position = Vector3(building[0], 0, building[1])
		L.add_child(root)
		var width: float = building[2]
		_detail_box(root, Vector3(0, 0.35, 0.35), Vector3(width, 0.7, 0.35), Color("625d59"))
		_detail_box(root, Vector3(0, 4.65, 0.55), Vector3(width, 0.18, 0.5), Color("c0ad90"))
		# Parapets stay on the facade, away from every alley mouth.
		for x in [-7.5, -5.0, 5.0, 7.5]:
			_detail_box(root, Vector3(x, 3.05, 0.42), Vector3(1.8, 0.14, 0.42), Color("c0ad90"))
		if building[0] == UV_X:
			# A deep dark centre framed by short projecting jambs below the portico.
			_detail_box(root, Vector3(0, 3.1, 0.36), Vector3(5.8, 3.9, 0.24), Color("292e32"))
			for side in [-1.0, 1.0]:
				_detail_box(root, Vector3(side * 3.0, 3.2, 0.72), Vector3(0.4, 4.2, 0.9), Color("b6a88e"))
				var panel := L._box(Vector3(UV_X + side * 2.55, 3.1, UV_FRONT + 1.23), Vector3(0.24, 2.8, 0.12), Color("ffcb83"), Color("ffc078"), 0.7)
				panel.add_to_group("square_uv_panel")
				panel.add_to_group("level_code")
			_detail_box(root, Vector3(0, 5.35, 0.8), Vector3(7.0, 0.3, 1.1), Color("c0ad90"))
		elif building[0] == KD_X:
			# A cluster of cultural posters: coloured paper and bands share materials.
			for i in 3:
				var x := -7.0 + i * 1.5
				_detail_box(root, Vector3(x, 2.2, 0.65), Vector3(1.25, 1.9, 0.08), Color("3b4144"))
				_detail_box(root, Vector3(x, 2.2, 0.71), Vector3(1.08, 1.7, 0.04), [Color("c49b68"), Color("9b534c"), Color("698f98")][i])
				_detail_box(root, Vector3(x, 2.5, 0.75), Vector3(0.8, 0.16, 0.02), Color("e0cfab"))
			L._label("KINO • DIVADLO", Vector3(KD_X - 5.5, 3.55, FRONT + 0.8), 60, 0.006, Color("e0cfab"), Color("33363c"))
		else:
			_detail_box(root, Vector3(5.2, 2.0, 0.5), Vector3(6.6, 2.5, 0.22), Color("586367"))
			for i in 9:
				_detail_box(root, Vector3(5.2, 0.95 + i * 0.26, 0.64), Vector3(6.5, 0.055, 0.05), Color("87908d"))
			_detail_box(root, Vector3(5.2, 0.72, 0.7), Vector3(7.0, 0.16, 0.6), Color("c0ad90"))
		Art.merge_static(root, [])

static func _edge_details(L: Level) -> void:
	# Four small clusters; no bodies and no tall additions to the camera foreground.
	for at in [Vector3(X0 + 3.0, 0, -6), Vector3(KD_X - 7.0, 0, FRONT + 1.3), Vector3(OD_X + 7.0, 0, FRONT + 1.3), Vector3(X1 - 1.0, 0, -27)]:
		var root := Node3D.new()
		root.position = at
		L.add_child(root)
		# Low waste bin, folded newspaper, repair paving and a slotted drain.
		_detail_box(root, Vector3(0, 0.35, 0), Vector3(0.48, 0.7, 0.45), Color("4d5c58"))
		_detail_box(root, Vector3(0, 0.72, 0), Vector3(0.5, 0.08, 0.48), Color("343b3c"))
		_detail_box(root, Vector3(0.9, 0.055, 0.6), Vector3(1.25, 0.04, 1.0), Color("888175"))
		var paper := _detail_box(root, Vector3(0.65, 0.09, 0.5), Vector3(0.42, 0.025, 0.32), Color("d1c5a5"))
		paper.rotation.y = 0.35
		for i in 4:
			_detail_box(root, Vector3(0.55 + i * 0.22, 0.085, -0.6), Vector3(0.12, 0.025, 0.6), Color("393d3d"))
		Art.merge_static(root, [])

const ENTRY_COLORS := [Color("ffc078"), Color("78b6e0"), Color("dcab68"), Color("b56d5d"), Color("7caaa2"), Color("9697c6")]

static func _entrance_markers(L: Level) -> void:
	for i in SPAWNS.size():
		var p: Vector3 = SPAWNS[i]
		# Rear entries are marked on the square side of the buildings. Flush paving
		# and wall strips keep the full 3.5 m physical width of the inner alleys.
		if i >= 2:
			p.z = -39.0
		else:
			p = Vector3(X0 + 2.0 if i == 0 else X1 - 2.0, 0, 0)
		var col: Color = ENTRY_COLORS[i]
		if i >= 2:
			# Coloured facade strips sit beside the alley, never across its opening.
			var strip := Node3D.new()
			strip.name = "SquareEntryFacade%d" % i
			strip.position = Vector3(X0 + [4.1, 22.4, 53.1, 71.9][i - 2], 0, FRONT + 0.85)
			L.add_child(strip)
			_detail_box(strip, Vector3(0, 2.4, 0), Vector3(1.0, 3.2, 0.12), col)
		L._box(p + Vector3(0, 0.065, 0), Vector3(1.7, 0.04, 2.3), col)
		var light := OmniLight3D.new()
		light.name = "EntryWarning%d" % i
		light.set_meta("entry", i)
		light.add_to_group("square_entry_warning")
		light.position = p + Vector3(0, 1.8, 0)
		light.light_color = col
		light.light_energy = 0.0
		light.omni_range = 4.0
		light.shadow_enabled = false
		L.add_child(light)
		if i == 1:
			L._label("VÝCHOD →", p + Vector3(0, 2.4, -1.0), 60, 0.006, col, Color("28323e"))

static func warn_entry(L: Level, entry: int) -> void:
	for n in L.get_tree().get_nodes_in_group("square_entry_warning"):
		if int(n.get_meta("entry")) == entry:
			var tw := n.create_tween()
			tw.tween_property(n, "light_energy", 2.8, 0.08)
			tw.tween_property(n, "light_energy", 0.0, 0.5)

# Small lateral jitter keeps a heavy inside the 3.5 m alleys. Check both its
# collision footprint and the baked map; a projected point alone can be inside a wall.
static func spawn_point(L: Level, entry: int) -> Vector3:
	var origin: Vector3 = SPAWNS[entry]
	var shape := SphereShape3D.new()
	shape.radius = 0.65
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var space := L.get_world_3d().direct_space_state
	var map := L.get_world_3d().navigation_map
	for attempt in 9:
		var p := origin
		if attempt < 8:
			p += Vector3(randf_range(-0.3, 0.3) if entry >= 2 else randf_range(-1.0, 1.0), 0, randf_range(-0.7, 0.7))
		query.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0))
		var nearest := NavigationServer3D.map_get_closest_point(map, p)
		if space.intersect_shape(query, 1).is_empty() and Vector2(nearest.x - p.x, nearest.z - p.z).length() < 0.6:
			return p
	push_error("No safe square spawn at entry %d" % entry)
	return Vector3.INF
