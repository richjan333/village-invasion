class_name Square
extends RefCounted
# The square (milestone 6): a big paved arena at the end of the village. Back row from the left: the brutalist culture house, the Central Committee
# building (ÚV, the goal of the first part) and the department store (closed). A rocket monument stands in the middle, panel blocks close the sides.
# Everything is a plain prop or box; colliders are solid boxes so enemy bolts stop at them: sandbags, planters, wrecks and the rocket are the cover.

const X0 := Level.SQ_X0
const X1 := Level.SQ_X1
const ZF := Level.SQ_ZF
const ZB := Level.SQ_ZB
const ZK := 0.7                             # the depth of the square was cut to 70 %: z behind the street edge (-4) is compressed by this
static func sx(d: float) -> float:      # the square was narrowed 76 -> 67 m: offsets from X0 are pulled in toward the centre (X0 + 33.5)
	return 33.5 + (d - 38.0) * 0.88

static func zm(z: float) -> float:
	return z if z >= -4.0 else -4.0 + (z + 4.0) * ZK

const SIDE_S := 0.8                         # the culture house and the department store were scaled to 80 % when the square was narrowed
const CUT_Z := 13.0                         # z of the cut face of the ground in front of the square (the street's own face is at Level.FACE_Z)
const FRONT := -30.6                         # z of the front face of the culture house and the department store
const UV_FRONT := -29.2
const UV_X := X0 + 33.5
const KD_X := X0 + 11.0
const OD_X := X0 + 56.0
const ROCKET := Vector3(X0 + 33.5, 0.0, -16.9)
const DOOR := Vector3(UV_X, 1.2, UV_FRONT + 0.8)
const DANGER_ZONES := [Vector3(X0 + 20.3, 0.04, -11.7), Vector3(X0 + 46.7, 0.04, -18.7)]

# Single source of truth: [kind, x, z, hp, yaw, collider size]. Visual roots stay
# live in both scenery modes; Destructible pairs each root and Solid by X/Z.
const COVER := [
	["bags", X0 + 10.6, -8.2, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 56.4, -8.2, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 19.4, -20.8, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 47.6, -20.8, 70, 0.0, Vector3(3.6, 1.4, 1.2)],
	["bags", X0 + 33.5, -4.0, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 7.1, -16.6, 70, 0.0, Vector3(3.6, 1.4, 1.2)], ["bags", X0 + 59.9, -16.6, 70, 0.0, Vector3(3.6, 1.4, 1.2)],
	["planter", X0 + 26.5, -11.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 40.5, -11.0, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 15.9, -13.8, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 51.1, -13.8, 110, 0.0, Vector3(2.8, 1.6, 1.4)],
	["planter", X0 + 26.5, -24.3, 110, 0.0, Vector3(2.8, 1.6, 1.4)], ["planter", X0 + 40.5, -24.3, 110, 0.0, Vector3(2.8, 1.6, 1.4)],
	["wreck", X0 + 12.4, -4.0, 160, 20.0, Vector3(3.6, 1.4, 2.0)], ["wreck", X0 + 52.9, -4.7, 160, -15.0, Vector3(3.6, 1.4, 2.0)], ["wreck", X0 + 22.9, -23.6, 160, 5.0, Vector3(3.6, 1.4, 2.0)], ["wreck", X0 + 44.1, -23.6, 160, -8.0, Vector3(3.6, 1.4, 2.0)],
]

# where the aliens come from: both ends of the street, four alleys between the back buildings (and the sky for drones)
const SPAWNS := [
	Vector3(X0 - 8.0, 0.0, 2.0), Vector3(X1 + 10.0, 0.0, 2.0),
	Vector3(X0 + 1.7, 0.0, FRONT - 10.0), Vector3(X0 + 20.75, 0.0, FRONT - 10.0), Vector3(X0 + 46.25, 0.0, FRONT - 10.0), Vector3(X1 - 1.7, 0.0, FRONT - 10.0),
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
	_approach(L, rng)
	_facades(L)
	_edge_details(L)
	_entrance_markers(L)
	_polish(L)
	_life(L)
	_left_behind(L)
	var strikes := Node3D.new()
	strikes.set_script(preload("res://scripts/visual/square_strikes.gd"))
	strikes.name = "ShipStrikeWarnings"
	L.add_child(strikes)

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
	L._solid(Vector3((X0 + X1) / 2.0, -0.5, (ZF + ZB - 14.0) / 2.0), Vector3(X1 - X0 + sx(60.0), 1.0, ZF - ZB + 14.0 + 12.0))
	var cx := (X0 + X1) / 2.0
	var pav := L._box(Vector3(cx, 0.01, (ZF + ZB - 12.0) / 2.0), Vector3(X1 - X0, 0.03, ZF - ZB + 12.0), Color(0.72, 0.70, 0.66))
	pav.set_pattern(Color(0.80, 0.78, 0.74), Color(0.66, 0.64, 0.62), 9, 2.0, true)
	_paving_route(L)
	# grass in front of the paving, so the camera never looks at the void when it is tilted
	# (it starts at the square: along the street the cut face with the sewer stays visible down to the square)
	var gx0 := X0 - 2.0
	var gx1 := X1 + 70.0
	L._box(Vector3((gx0 + gx1) / 2.0, -0.04, (4.6 + CUT_Z) / 2.0), Vector3(gx1 - gx0, 0.08, CUT_Z - 4.6), Color(0.38, 0.48, 0.32))
	# the ground ends in front of the square in its own cut face, so the cross-section with the sewer carries on under the square
	var cut := Underground.new()
	cut.name = "SquareCrossSection"
	cut.x0 = gx0
	cut.x1 = gx1
	cut.seed_v = 21
	cut.face_z = CUT_Z
	cut.add_to_group("level_code")      # kept when the world is loaded from scenery.tscn (see Level._keep_square_from_code)
	L.add_child(cut)
	# below the street's cut face (4.6) and in front of the square's one there is only void: close it with a dark floor at the bottom of the cut
	var floor_box := L._box(Vector3(gx0 - 60.0, -15.4, (4.6 + CUT_Z) / 2.0), Vector3(124.0, 2.0, CUT_Z - 4.6), Color(0.22, 0.19, 0.18))
	floor_box.add_to_group("level_code")
	L._box(Vector3(cx, -0.03, ZB - 10.0), Vector3(X1 - X0 + sx(60.0), 0.06, 30.0), Level.GROUND_GRASS)
	# a ring of darker paving and the beds around the rocket
	for r in [[11.0, Color(0.58, 0.56, 0.53), 0.035], [7.5, Color(0.66, 0.63, 0.6), 0.05]]:      # distinct heights: coplanar tops z-fought (flicker around the rocket)
		var ring := L._cyl(Vector3(ROCKET.x, r[2], ROCKET.z), r[0], 0.03, r[1], false)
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
	L._prop("kulturni_dum", Vector3(KD_X, 0, FRONT), SIDE_S, true, true)
	L._solid(Vector3(KD_X, 5.2, FRONT - 6.0), Vector3(16.0, 10.4, 12.0))
	L._label("DŮM KULTURY", Vector3(KD_X + 0.4, 4.1, FRONT + 0.52), 130, 0.0105, Color(1, 1, 1), Color(0.35, 0.02, 0.04))
	# the Central Committee building, centre; the stairs are a ramp for the collider
	L._prop("uv", Vector3(UV_X, 0, UV_FRONT), 1.0, true, true)
	L._solid(Vector3(UV_X, 7.5, UV_FRONT - 6.0), Vector3(22.0, 15.0, 12.0))
	var ramp := L._solid(Vector3(UV_X, 0.55, UV_FRONT + 2.15), Vector3(11.6, 0.2, 4.4))
	ramp.rotation_degrees.x = 15.0
	L._solid(Vector3(UV_X, 0.55, UV_FRONT + 0.2), Vector3(11.6, 1.1, 0.8))
	L._label("ÚSTŘEDNÍ VÝBOR", Vector3(UV_X, 8.4, UV_FRONT + 0.45), 150, 0.0098, Color(1, 0.95, 0.8), Color(0.35, 0.02, 0.04))
	# the department store, right, closed
	L._prop("obchodni_dum", Vector3(OD_X, 0, FRONT), SIDE_S, true, true)
	L._solid(Vector3(OD_X, 4.0, FRONT - 6.0), Vector3(16.0, 8.0, 12.0))
	L._label("OBCHODNÍ DŮM", Vector3(OD_X, 7.5, FRONT + 0.58), 130, 0.0105, Color(1, 1, 1), Color(0.3, 0.02, 0.04))
	L._label("ZAVŘENO – INVENTURA", Vector3(OD_X, 3.1, FRONT + 0.3), 48, 0.0075, Color(0.2, 0.2, 0.25), Color(0.9, 0.88, 0.8))

static func _sides(L: Level) -> void:
	# panel blocks close the west and east sides behind the street mouths
	for zc in [-11.5, -22.5, -33.5]:
		var w := L._prop("panelak_t6", Vector3(X0, 0, zc), 1.0, true, false)
		if w:
			w.rotation_degrees.y = 90.0
		L._solid(Vector3(X0 - 2.75, 9.0, zc), Vector3(5.5, 18.0, 12.0))
		var e := L._prop("panelak_t5", Vector3(X1, 0, zc), 1.0, true, false)
		if e:
			e.rotation_degrees.y = -90.0
		L._solid(Vector3(X1 + 2.75, 7.5, zc), Vector3(5.5, 15.0, 12.0))

static func _rocket(L: Level) -> void:
	var sc := 0.6           # a ~8 m rocket (Tripo model, 13 m at scale 1): a taller one hides the hero behind it from the tilted camera
	L._prop("raketa", ROCKET, sc, true, true)
	L._solid(ROCKET + Vector3(0, 1.5, 0), Vector3(3.2, 3.0, 3.2))
	L._label("MÍR", Vector3(ROCKET.x, 0.5, ROCKET.z + 1.8), 90, 0.007, Color(1, 1, 1), Color(0.5, 0.02, 0.04))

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
				var planter := Art.model("visual_planter",false)
				root.add_child(planter)
				var leaves := VisualDressing.new()
				root.add_child(leaves)
				leaves.rng.seed = 1984+i
				leaves.bush(Vector3(0,1.5,0))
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
	L._box(Vector3(X0 + sx(6.0), 1.2, -5.75), Vector3(3.0, 2.4, 2.2), Color(0.75, 0.3, 0.25))
	L._box(Vector3(X0 + sx(6.0), 2.5, -5.75), Vector3(3.4, 0.2, 2.6), Color(0.25, 0.25, 0.3))
	L._box(Vector3(X0 + sx(6.0), 1.4, -4.94), Vector3(2.0, 0.9, 0.05), Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4), 1.2)
	L._label("TABÁK", Vector3(X0 + sx(6.0), 2.2, -4.91), 70, 0.008, Color(1, 1, 1), Color(0.3, 0.05, 0.05))
	L._solid(Vector3(X0 + sx(6.0), 1.2, -5.75), Vector3(3.0, 2.4, 2.2))

static func _dressing(L: Level, rng: RandomNumberGenerator) -> void:
	# hedges and trees along the front edge, lamps, benches, flags
	var x := X0 - 6.0
	while x < X1 + 8.0:
		L._prop("hedge", Vector3(x, 0, ZF + 1.4), 1.0, false, false)
		x += 2.0
	for i in 9:
		L._prop("oak" if i % 2 == 0 else "fruit_tree", Vector3(X0 + 4.0 + i * 7.4, 0, ZF + 3.0 + rng.randf() * 1.5), rng.randf_range(0.9, 1.2), false, false)
	for i in 6:
		var lx := X0 + sx(8.0) + i * 10.5
		L._prop("lamp", Vector3(lx, 0, -6.8 if i % 2 == 0 else -19.4), 1.0, true, false)
	for i in 5:
		L._bench_at(X0 + sx(14.0) + i * 10.5, 6.0)
	for i in 3:
		L._box(Vector3(X0 + sx(30.0) + i * 8.0, 4.0, -28.85), Vector3(0.1, 8.0, 0.1), Color(0.8, 0.8, 0.85))
		L._box(Vector3(X0 + sx(30.8) + i * 8.0, 7.4, -28.85), Vector3(1.4, 0.9, 0.03), [Color(0.8, 0.14, 0.18), Color(0.15, 0.25, 0.6), Color(0.8, 0.14, 0.18)][i])
	L._label("NÁMĚSTÍ MÍRU", Vector3(X0 + sx(38.0), 0.11, 6.8), 150, 0.012, Color(0.45, 0.43, 0.4), Color(0.7, 0.68, 0.64)).rotation_degrees.x = -90.0

# The last stretch of the street before the square: the paving spills out onto the lot (so the street leads into the square instead of
# stopping at a grass cut), with a civil-defence checkpoint of sandbags, a barrier and tape, lamps, hedges, trees and a signpost.
static func _approach(L: Level, rng: RandomNumberGenerator) -> void:
	var first := L.get_child_count()
	var x0 := X0 - 13.0
	var tongue := L._box(Vector3((x0 + X0) / 2.0, 0.012, -5.0), Vector3(X0 - x0, 0.03, 12.0), Color(0.72, 0.70, 0.66))
	tongue.set_pattern(Color(0.80, 0.78, 0.74), Color(0.66, 0.64, 0.62), 9, 2.0, true)
	L._box(Vector3((x0 + X0) / 2.0, 0.05, -11.1), Vector3(X0 - x0, 0.1, 0.25), Color(0.62, 0.6, 0.57))
	# hedge and trees close the lot at the back
	var hx := x0 + 1.0
	while hx < X0 - 3.0:
		_keep_prop(L, "hedge", Vector3(hx, 0, -12.0), 1.0)
		hx += 2.0
	for t in [[x0 + 2.5, -15.0], [x0 + 9.0, -16.0]]:
		_keep_prop(L, "oak" if rng.randf() < 0.5 else "fruit_tree", Vector3(t[0], 0, t[1]), rng.randf_range(1.0, 1.25))
	for lx in [x0 + 1.0, X0 - 4.0]:
		_keep_prop(L, "lamp", Vector3(lx, 0, -3.0), 1.0)
	# the checkpoint: sandbag wings, a striped barrier pole, tape and the sign of the civil defence
	var cx := X0 - 6.5
	_keep_prop(L, "sandbags", Vector3(cx - 3.4, 0, -4.4), 1.0)
	_keep_prop(L, "sandbags", Vector3(cx + 3.4, 0, -4.4), 1.0)
	for k in 5:
		L._box(Vector3(cx - 3.0 + k * 1.5, 0.55, -4.4), Vector3(0.8, 0.04, 0.02), Color(0.95, 0.8, 0.2) if k % 2 == 0 else Color(0.15, 0.15, 0.17))      # barrier tape
	for sx in [-3.0, 3.0]:
		L._box(Vector3(cx + sx, 0.55, -4.4), Vector3(0.1, 1.1, 0.1), Color(0.85, 0.85, 0.88))
	L._box(Vector3(cx, 0.95, -4.4), Vector3(6.0, 0.08, 0.08), Color(0.85, 0.15, 0.15))
	L._box(Vector3(cx, 2.7, -4.9), Vector3(0.12, 5.4, 0.12), Color(0.4, 0.4, 0.44))
	L._box(Vector3(cx, 4.85, -4.85), Vector3(5.0, 1.45, 0.1), Color(0.14, 0.26, 0.55))
	L._label("CIVILNÍ OBRANA", Vector3(cx, 5.2, -4.78), 56, 0.0085, Color(1, 1, 1), Color(0.05, 0.1, 0.25))
	L._label("NÁMĚSTÍ MÍRU →", Vector3(cx, 4.55, -4.78), 44, 0.0085, Color(1, 0.9, 0.5), Color(0.05, 0.1, 0.25))
	# the wreck of a car and a few dropped things, so the way in looks fought over
	var wreck := _keep_prop(L, "car_teal", Vector3(X0 - 5.0, 0, -9.0), 1.0)
	if wreck:
		wreck.rotation_degrees.y = 24.0
	_keep_prop(L, "crate", Vector3(cx + 3.2, 0, -2.4), 1.0)
	_keep_prop(L, "trash_bin", Vector3(cx - 3.6, 0, -2.2), 1.0)
	L._bench_at(X0 - 11.0, -9.5)
	for i in range(first, L.get_child_count()):      # survive the swap to the baked scenery
		L.get_child(i).add_to_group("level_code")

static func _keep_prop(L: Level, model: String, pos: Vector3, scale_f: float) -> Node3D:
	var m := Art.model(model, false)
	if m == null:
		return null
	m.position = pos
	m.scale = Vector3.ONE * scale_f
	L.add_child(m)
	return m

# Runtime detail roots are intentionally outside Level's static replacement set.
# Their boxes are merged per building/material and work identically with baked scenery.
static func _facades(L: Level) -> void:
	for building in [[KD_X, FRONT, 16.0], [UV_X, UV_FRONT, 22.0], [OD_X, FRONT, 16.0]]:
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
	for at in [Vector3(X0 + 3.0, 0, -5.4), Vector3(KD_X - 7.0, 0, FRONT + 1.3), Vector3(OD_X + 7.0, 0, FRONT + 1.3), Vector3(X1 - 1.0, 0, -20.1)]:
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
			p.z = FRONT + 3.0
		else:
			p = Vector3(X0 + 2.0 if i == 0 else X1 - 2.0, 0, 0)
		var col: Color = ENTRY_COLORS[i]
		if i >= 2:
			# Coloured facade strips sit beside the alley, never across its opening.
			var strip := Node3D.new()
			strip.name = "SquareEntryFacade%d" % i
			strip.position = Vector3(X0 + [4.1, 17.9, 48.6, 62.9][i - 2], 0, FRONT + 0.85)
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


# Extra square dressing shares one vertex-coloured mesh.
static func _polish(L: Level) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Platform and paired columns around the unchanged entrance.
	for i in 6:
		var x := UV_X - 8.0 + float(i) * 3.2
		_box(st, Vector3(x, 4.0, UV_FRONT + 0.15), Vector3(0.55, 8.0, 0.55), Color(0.78, 0.75, 0.68))
		_box(st, Vector3(x, 0.3, UV_FRONT + 1.3), Vector3(2.8, 0.3, 3.2), Color(0.58, 0.56, 0.53))
	_box(st, Vector3(UV_X, 9.2, UV_FRONT + 0.15), Vector3(22.0, 0.65, 0.8), Color(0.72, 0.68, 0.58))
	_star(st, Vector3(UV_X, 10.25, UV_FRONT + 0.58), 0.72)
	# Banners, benches, bins, a shelter and period vehicles at the perimeter.
	for i in 5:
		var x := X0 + sx(19.0) + float(i) * 9.5
		_box(st, Vector3(x, 4.0, -28.36), Vector3(0.12, 8.0, 0.12), Color(0.75, 0.73, 0.68))
		_flag(cloth, Vector3(x + 1.05, 7.0, -28.32), Vector2(2.1, 1.35))
	for x in [X0 + sx(17.0), X0 + sx(61.0)]:
		_box(st, Vector3(x, 0.55, -2.0), Vector3(2.4, 0.14, 0.55), Color(0.48, 0.28, 0.15))
		_box(st, Vector3(x, 0.9, -2.25), Vector3(2.4, 0.65, 0.12), Color(0.52, 0.31, 0.18))
		_box(st, Vector3(x - 2.1, 0.55, -6.8), Vector3(0.62, 1.1, 0.62), Color(0.48, 0.48, 0.44))
	# Small edge details stay clear of the central combat lanes.
	for x in [X0 + 5.0, X0 + sx(70.0)]:
		_box(st, Vector3(x, 1.3, -26.4), Vector3(4.0, 2.6, 2.2), Color(0.72, 0.28, 0.16))
		_box(st, Vector3(x, 2.75, -26.4), Vector3(4.25, 0.25, 2.4), Color(0.28, 0.3, 0.34))
		_box(st, Vector3(x, 1.5, -25.59), Vector3(2.8, 0.9, 0.04), Color(0.82, 0.83, 0.76))
	# Bus stop, poster column, planters and concrete bins along the outside edge.
	_box(st, Vector3(X0 + 3.8, 2.15, 1.0), Vector3(0.14, 4.3, 0.14), Color(0.32, 0.34, 0.34))
	_box(st, Vector3(X0 + 3.8, 3.25, 1.0), Vector3(2.7, 0.16, 1.5), Color(0.34, 0.37, 0.36))
	_box(st, Vector3(X0 + 3.8, 1.55, 1.68), Vector3(2.5, 2.4, 0.08), Color(0.68, 0.78, 0.76))
	_cylinder_vertical(st, Vector3(X1 - 2.5, 1.25, -1.0), 0.58, 2.5, Color(0.58, 0.28, 0.22))
	_cylinder_vertical(st, Vector3(X1 - 2.5, 2.55, -1.0), 0.63, 0.14, Color(0.48, 0.24, 0.2))
	for x in [X0 + sx(8.0), X1 - 8.0]:
		_box(st, Vector3(x, 0.42, -28.5), Vector3(2.5, 0.84, 1.15), Color(0.57, 0.58, 0.55))
		_box(st, Vector3(x, 0.92, -28.5), Vector3(2.25, 0.18, 0.92), Color(0.27, 0.42, 0.25))
	for x in [X0 + sx(10.0), X1 - 10.0]:
		_box(st, Vector3(x, 0.48, 2.0), Vector3(0.78, 0.96, 0.78), Color(0.49, 0.5, 0.47))
		_box(st, Vector3(x, 0.99, 2.0), Vector3(0.9, 0.12, 0.9), Color(0.39, 0.4, 0.38))
	# Vehicle dimensions: tram 15 x 2.5 x 3.15 m; bus 11 x 2.5 x 3.1 m.
	_vehicle(st, X0 + sx(9.0), 12.0, 15.0, true)
	_vehicle(st, X1 - 7.0, 12.0, 11.0, false)
	# Warning rings are decorative ground markers; Arena owns their timing and damage.
	# Timed indicators live in ShipStrikeWarnings, not in the permanent pavement mesh.
	var mesh := ArrayMesh.new()
	st.set_material(Art.toon(Color.WHITE, Color.BLACK, 0.0, true, 0.004, true, true))
	st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.name = "SquarePolish"
	mi.mesh = mesh
	mi.add_to_group("level_code")
	L.add_child(mi)
	var flag_mesh := ArrayMesh.new()
	cloth.set_material(_cloth_material())
	cloth.commit(flag_mesh)
	var flag_node := MeshInstance3D.new()
	flag_node.name = "SquareFlags"
	flag_node.mesh = flag_mesh
	flag_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag_node.add_to_group("level_code")
	L.add_child(flag_node)
	for i in 3:
		L._label(["OBČANÉ, VPŘED!", "ZA MÍR A SOCIALISMUS", "PŘÁTELSTVÍ NÁRODŮ"][i], Vector3(X0 + sx(25.0) + i * 14.0, 6.8, -28.18), 58, 0.006, Color(1.0, 0.9, 0.68), Color(0.4, 0.03, 0.04))

# 2026-11-22 (Rich: "look at the square and improve it"): seen from the top-down arena camera it was one pale grid with a few props.
# The paving gets granite bands that cut it into fields like a real town square, the fight leaves scorch marks and
# scattered leaflets, May Day pennants hang over the front and back edge and an overturned vegetable stall spills in a corner.
# All of it is flat or out of reach: no colliders, nothing in the aliens' navigation, nothing on the route ribbon or the rocket's rings.
static func _life(L: Level) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1990
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var granite := Color(0.5, 0.48, 0.46)
	var y := 0.036      # band tops at 0.046: above the paving (0.025), below the route ribbon (0.07); clear of the rings by the keep-out
	var bx0 := X0 + 0.6
	var bx1 := X1 - 0.6
	var bz0 := ZB + 4.0
	var bz1 := ZF - 0.6
	# the frame and the cross bands (fields about 11 x 9 m)
	var xs: Array[float] = [bx0, bx1]
	var cols := 6
	for i in range(1, cols):
		xs.append(bx0 + (bx1 - bx0) * float(i) / cols)
	for x in xs:
		_band(st, x, bz0, x, bz1, 0.9, y, granite)
	for z in [bz0, -12.0, -21.5, bz1]:
		_band(st, bx0, z, bx1, z, 0.9, y, granite)
	# scorch marks and craters from the strikes
	var placed := 0
	var guard := 0
	while placed < 11 and guard < 200:
		guard += 1
		var p := Vector3(rng.randf_range(X0 + 3.0, X1 - 3.0), 0.0, rng.randf_range(ZB + 6.0, ZF - 2.0))
		if _off_limits(p, 2.6):
			continue
		var r := rng.randf_range(0.9, 1.6)
		# soot fading out to the paving (three flat rings), the black core, a few loose chips
		_disc(st, Vector3(p.x, 0.048, p.z), r * 1.35, Color(0.56, 0.53, 0.5))
		_disc(st, Vector3(p.x, 0.052, p.z), r, Color(0.4, 0.37, 0.35))
		_disc(st, Vector3(p.x, 0.056, p.z), r * 0.6, Color(0.22, 0.2, 0.19))
		_disc(st, Vector3(p.x + rng.randf_range(-0.15, 0.15), 0.06, p.z + rng.randf_range(-0.15, 0.15)), r * 0.28, Color(0.08, 0.07, 0.07))
		for k in 4:
			var a := rng.randf() * TAU
			var d := r * rng.randf_range(1.1, 1.6)
			_box(st, Vector3(p.x + cos(a) * d, 0.07, p.z + sin(a) * d), Vector3(0.22, 0.06, 0.16), Color(0.66, 0.64, 0.6))
		placed += 1
	# leaflets ("OBČANÉ, ZACHOVEJTE KLID") blown over the paving
	for i in 140:
		var p := Vector3(rng.randf_range(X0 + 1.0, X1 - 1.0), 0.06 + rng.randf() * 0.004, rng.randf_range(ZB + 5.0, ZF - 0.5))
		if _off_limits(p, 0.4):
			continue
		var c: Color = [Color(0.95, 0.93, 0.86), Color(0.98, 0.85, 0.55), Color(0.85, 0.3, 0.28)][i % 3]
		_quad_flat(st, p, Vector2(0.32, 0.22), rng.randf() * TAU, c)
	# an overturned vegetable stall in the front right corner, cabbages and apples rolling out
	var sx0 := X1 - 6.5
	var sz0 := 5.2
	_box(st, Vector3(sx0, 0.45, sz0), Vector3(2.6, 0.9, 1.2), Color(0.55, 0.36, 0.2))
	_box(st, Vector3(sx0 + 0.2, 1.05, sz0 + 0.9), Vector3(2.9, 0.08, 1.6), Color(0.85, 0.82, 0.78))      # the striped awning on the ground
	for k in 4:
		_box(st, Vector3(sx0 - 1.1 + k * 0.75, 1.1, sz0 + 0.9), Vector3(0.36, 0.09, 1.62), Color(0.78, 0.2, 0.18))
	for k in 18:
		var a := rng.randf_range(-1.2, 1.4)
		var d := rng.randf_range(1.0, 4.0)
		var g := k % 3 != 0
		_cylinder_vertical(st, Vector3(sx0 - cos(a) * d, 0.15, sz0 - absf(sin(a)) * d - 0.3), 0.17 if g else 0.09, 0.3 if g else 0.16, Color(0.48, 0.66, 0.3) if g else Color(0.8, 0.18, 0.15))
	# May Day pennants on strings along the front and the back edge (thin, high: they never hide the fight); own mesh, unshaded and two-sided
	var flags := SurfaceTool.new()
	flags.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in [[ZF - 1.2, 5.6], [ZB + 6.5, 7.2]]:
		var lz: float = line[0]
		var top: float = line[1]
		for px in [X0 + 0.5, X1 - 0.5]:
			_box(st, Vector3(px, top * 0.5, lz), Vector3(0.12, top, 0.12), Color(0.8, 0.8, 0.82))
		var n := 44
		for i in n:
			var t := float(i) / (n - 1)
			var x := lerpf(X0 + 0.5, X1 - 0.5, t)
			var sag := 1.4 * 4.0 * t * (1.0 - t)
			var hy := top - 0.15 - sag
			_box(st, Vector3(x, hy + 0.05, lz), Vector3((X1 - X0) / n, 0.03, 0.03), Color(0.2, 0.2, 0.2))
			var c: Color = [Color(0.85, 0.12, 0.14), Color(0.95, 0.95, 0.95), Color(0.15, 0.3, 0.7)][i % 3]
			_pennant(flags, Vector3(x, hy, lz), 0.55, c)
	var mesh := ArrayMesh.new()
	st.set_material(Art.toon(Color.WHITE, Color.BLACK, 0.0, true, 0.004, true, true))
	st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.name = "SquareLife"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("level_code")
	L.add_child(mi)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	flags.set_material(fm)
	var fmesh := ArrayMesh.new()
	flags.commit(fmesh)
	var fi := MeshInstance3D.new()
	fi.name = "SquarePennants"
	fi.mesh = fmesh
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fi.add_to_group("level_code")
	L.add_child(fi)

# 2026-11-22 (Rich: "go further"): what the fleeing people left on the square, seen from the top-down camera.
# Loudspeaker poles of the town radio, things dropped in the panic (string bags with oranges, a pram, a bicycle, a suitcase that burst,
# a hat, an umbrella), helium balloons still tied to them and broken shop glass in front of the department store and the culture house.
# Decorative only: no colliders, so the fight and the aliens' paths are as before.
static func _left_behind(L: Level) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1991
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := Color(0.45, 0.47, 0.5)
	# the town radio: grey poles with two horn loudspeakers, at the four corners of the paving
	for p in [Vector2(X0 + 2.5, -6.0), Vector2(X1 - 2.5, -6.0), Vector2(X0 + 2.5, ZB + 7.5), Vector2(X1 - 2.5, ZB + 7.5)]:
		_cylinder_vertical(st, Vector3(p.x, 3.2, p.y), 0.09, 6.4, metal)
		_box(st, Vector3(p.x, 6.0, p.y), Vector3(1.5, 0.1, 0.1), metal)
		for side in [-1.0, 1.0]:
			_horn(st, Vector3(p.x + side * 0.65, 5.85, p.y), Vector3(side * 0.35, -0.12, 0.85).normalized(), Color(0.6, 0.62, 0.6))
	# things dropped in the panic
	var spots: Array[Vector3] = []
	var guard := 0
	while spots.size() < 12 and guard < 300:
		guard += 1
		var p := Vector3(rng.randf_range(X0 + 3.0, X1 - 3.0), 0.0, rng.randf_range(ZB + 8.0, ZF - 2.5))
		if _off_limits(p, 1.2):
			continue
		var near := false
		for q in spots:
			if q.distance_to(p) < 6.0:
				near = true
		for c in COVER:
			if Vector2(p.x - float(c[1]), p.z - float(c[2])).length() < 3.0:
				near = true
		if not near:
			spots.append(p)
	var balloon_tops: Array[Vector3] = []
	for i in spots.size():
		var p := spots[i]
		var yaw := rng.randf() * TAU
		match i % 6:
			0:      # a string bag spilling oranges
				_box(st, p + Vector3(0, 0.12, 0), Vector3(0.45, 0.22, 0.3), Color(0.25, 0.4, 0.3))
				for k in 7:
					var a := rng.randf() * TAU
					var d := rng.randf_range(0.3, 1.2)
					_cylinder_vertical(st, p + Vector3(cos(a) * d, 0.06, sin(a) * d), 0.07, 0.12, Color(0.95, 0.55, 0.12))
			1:      # a pram on its side
				_box(st, p + Vector3(0, 0.35, 0), Vector3(0.9, 0.5, 0.55), Color(0.2, 0.3, 0.55))
				_box(st, p + Vector3(0.35, 0.72, 0), Vector3(0.4, 0.3, 0.6), Color(0.15, 0.22, 0.42))
				for w in [Vector3(-0.35, 0.18, 0.32), Vector3(0.35, 0.18, 0.32)]:
					_cylinder_z(st, p + w, 0.17, 0.05, Color(0.1, 0.1, 0.1))
				balloon_tops.append(p + Vector3(0.0, 0.5, 0.0))
			2:      # a bicycle lying flat
				_ring(st, p + Vector3(-0.55, 0.04, 0), 0.33, 0.05, Color(0.12, 0.12, 0.12))
				_ring(st, p + Vector3(0.55, 0.04, 0), 0.33, 0.05, Color(0.12, 0.12, 0.12))
				_box(st, p + Vector3(0, 0.06, 0), Vector3(1.1, 0.05, 0.06), Color(0.75, 0.15, 0.15))
				_box(st, p + Vector3(0.1, 0.06, -0.2), Vector3(0.05, 0.05, 0.5), Color(0.75, 0.15, 0.15))
			3:      # a suitcase that burst open, clothes around it
				_box(st, p + Vector3(0, 0.1, 0), Vector3(0.7, 0.2, 0.45), Color(0.45, 0.3, 0.18))
				_box(st, p + Vector3(0, 0.03, 0.55), Vector3(0.7, 0.06, 0.45), Color(0.45, 0.3, 0.18))
				for k in 4:
					var a := rng.randf() * TAU
					_quad_flat(st, p + Vector3(cos(a) * 0.9, 0.07, sin(a) * 0.9), Vector2(0.5, 0.35), rng.randf() * TAU, [Color(0.85, 0.75, 0.3), Color(0.3, 0.5, 0.75), Color(0.9, 0.9, 0.9), Color(0.7, 0.25, 0.35)][k])
				balloon_tops.append(p + Vector3(0.3, 0.2, 0.0))
			4:      # a hat and an open umbrella
				_cylinder_vertical(st, p + Vector3(0, 0.05, 0), 0.25, 0.04, Color(0.25, 0.22, 0.2))
				_cylinder_vertical(st, p + Vector3(0, 0.12, 0), 0.14, 0.12, Color(0.25, 0.22, 0.2))
				_disc(st, p + Vector3(1.0, 0.09, 0.4), 0.7, Color(0.15, 0.15, 0.18))
				_disc(st, p + Vector3(1.0, 0.1, 0.4), 0.2, Color(0.55, 0.15, 0.15))
			5:      # a newspaper and a dropped shopping bag of the department store
				_quad_flat(st, p + Vector3(0, 0.065, 0), Vector2(0.6, 0.42), yaw, Color(0.9, 0.88, 0.8))
				_quad_flat(st, p + Vector3(0, 0.067, 0), Vector2(0.5, 0.06), yaw, Color(0.2, 0.2, 0.2))
				_box(st, p + Vector3(0.7, 0.18, 0.1), Vector3(0.35, 0.36, 0.18), Color(0.85, 0.75, 0.2))
				balloon_tops.append(p + Vector3(0.7, 0.36, 0.1))
	# broken shop windows: glass on the paving in front of the department store and the culture house
	for gx in [OD_X, KD_X]:
		for k in 60:
			var p := Vector3(gx + rng.randf_range(-6.0, 6.0), 0.065 + rng.randf() * 0.004, FRONT + 1.6 + pow(rng.randf(), 1.6) * 3.5)
			_tri_flat(st, p, rng.randf_range(0.08, 0.28), rng.randf() * TAU, Color(0.72, 0.86, 0.92))
	var mesh := ArrayMesh.new()
	st.set_material(Art.toon(Color.WHITE, Color.BLACK, 0.0, true, 0.004, true, true))
	st.commit(mesh)
	var mi := MeshInstance3D.new()
	mi.name = "SquareLeftBehind"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("level_code")
	L.add_child(mi)
	# helium balloons still tied to what was dropped, swaying on their strings (seen from above: bright dots that move)
	var colors := [Color(0.95, 0.2, 0.25), Color(0.25, 0.55, 0.95), Color(0.98, 0.85, 0.2), Color(0.3, 0.8, 0.4)]
	for i in balloon_tops.size():
		var anchor := balloon_tops[i]
		var b := Node3D.new()
		b.name = "Balloon%d" % i
		b.position = anchor
		b.add_to_group("level_code")
		L.add_child(b)
		var h := rng.randf_range(2.6, 3.6)
		var line := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.008
		cm.bottom_radius = 0.008
		cm.height = h
		cm.radial_segments = 4
		line.mesh = cm
		line.position = Vector3(0, h * 0.5, 0)
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.9, 0.9, 0.9)
		line.material_override = lm
		b.add_child(line)
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.32
		sm.height = 0.78
		ball.mesh = sm
		ball.position = Vector3(0, h + 0.35, 0)
		var bm := StandardMaterial3D.new()
		bm.albedo_color = colors[i % colors.size()]
		bm.roughness = 0.25
		ball.material_override = bm
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(ball)
		var tw := b.create_tween().set_loops()
		var lean := rng.randf_range(0.1, 0.2)
		var secs := rng.randf_range(1.6, 2.6)
		tw.tween_property(b, "rotation", Vector3(lean, 0, -lean), secs).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "rotation", Vector3(-lean * 0.6, 0, lean), secs).set_trans(Tween.TRANS_SINE)

static func _horn(st: SurfaceTool, base: Vector3, dir: Vector3, col: Color) -> void:
	# a cone opening along dir, built from triangles (mouth 0.28 m, 0.6 m long)
	var side := dir.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var up := side.cross(dir).normalized()
	var mouth := base + dir * 0.6
	var seg := 10
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := mouth + (side * cos(a0) + up * sin(a0)) * 0.28
		var p1 := mouth + (side * cos(a1) + up * sin(a1)) * 0.28
		for tri in [[base, p0, p1], [base, p1, p0], [mouth, p1, p0]]:
			var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
			for v in tri:
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex(v)

static func _tri_flat(st: SurfaceTool, c: Vector3, r: float, yaw: float, col: Color) -> void:
	var pts := [c + Vector3(cos(yaw), 0, sin(yaw)) * r, c + Vector3(cos(yaw + 2.3), 0, sin(yaw + 2.3)) * r * 0.7, c + Vector3(cos(yaw + 4.1), 0, sin(yaw + 4.1)) * r * 0.9]
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0])
	if n.y > 0.0:      # Godot front faces wind clockwise: the same as the top face of _box
		pts = [pts[0], pts[2], pts[1]]
	for v in pts:
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(v)

# the rocket's rings, the paving route ribbon and the strike warning circles stay clean
static func _off_limits(p: Vector3, r: float) -> bool:
	if Vector2(p.x - ROCKET.x, p.z - ROCKET.z).length() < 11.5 + r:
		return true
	if absf(p.x - UV_X) < 6.2 + r and p.z < 9.0:
		return true
	for dz in DANGER_ZONES:
		if Vector2(p.x - dz.x, p.z - dz.z).length() < 3.0 + r:
			return true
	return false

# a flat granite strip from (x0, z0) to (x1, z1), skipping the rocket's rings and the route ribbon
static func _band(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, w: float, y: float, c: Color) -> void:
	var steps := int(maxf(absf(x1 - x0), absf(z1 - z0)) / 1.0) + 1
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		var a := Vector3(lerpf(x0, x1, t0), y, lerpf(z0, z1, t0))
		var b := Vector3(lerpf(x0, x1, t1), y, lerpf(z0, z1, t1))
		var m := (a + b) * 0.5
		if _off_limits(m, w * 0.5):
			continue
		var size := Vector3(absf(b.x - a.x), 0.02, w) if z0 == z1 else Vector3(w, 0.02, absf(b.z - a.z))
		_box(st, m, size, c.lightened((sin(m.x * 3.1 + m.z * 1.7) * 0.5 + 0.5) * 0.06))

static func _disc(st: SurfaceTool, c: Vector3, r: float, col: Color) -> void:
	var seg := 14
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var rr0 := r * (0.85 + 0.15 * sin(a0 * 3.0 + r))
		var rr1 := r * (0.85 + 0.15 * sin(a1 * 3.0 + r))
		for v in [c, c + Vector3(cos(a0) * rr0, 0, sin(a0) * rr0), c + Vector3(cos(a1) * rr1, 0, sin(a1) * rr1)]:      # winding as _box's top face
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)

static func _quad_flat(st: SurfaceTool, c: Vector3, size: Vector2, yaw: float, col: Color) -> void:
	var ax := Vector3(cos(yaw), 0, sin(yaw)) * size.x * 0.5
	var az := Vector3(-sin(yaw), 0, cos(yaw)) * size.y * 0.5
	var p := [c - ax - az, c + ax - az, c + ax + az, c - ax + az]
	for idx in [0, 1, 2, 0, 2, 3]:      # winding as _box's top face
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(p[idx])

static func _pennant(st: SurfaceTool, top: Vector3, h: float, col: Color) -> void:
	var w := 0.32
	var tip := top + Vector3(0, -h * 0.7, h * 0.7)      # blown toward the camera, so the top-down view sees its face, not its edge
	for face in [[top + Vector3(-w, 0, 0), top + Vector3(w, 0, 0), tip]]:      # the material is two-sided
		var n: Vector3 = (face[1] - face[0]).cross(face[2] - face[0]).normalized()
		for v in face:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(v)

static func _box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var faces := [[Vector3(0,0,1),Vector3(1,0,0),Vector3(0,1,0)],[Vector3(0,0,-1),Vector3(-1,0,0),Vector3(0,1,0)],[Vector3(1,0,0),Vector3(0,0,-1),Vector3(0,1,0)],[Vector3(-1,0,0),Vector3(0,0,1),Vector3(0,1,0)],[Vector3(0,1,0),Vector3(1,0,0),Vector3(0,0,-1)],[Vector3(0,-1,0),Vector3(1,0,0),Vector3(0,0,1)]]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var cn := Vector3(n.x*h.x,n.y*h.y,n.z*h.z)
		var uu := Vector3(u.x*h.x,u.y*h.y,u.z*h.z)
		var vv := Vector3(v.x*h.x,v.y*h.y,v.z*h.z)
		var p0 := center + cn - uu - vv
		var p1 := center + cn + uu - vv
		var p2 := center + cn + uu + vv
		var p3 := center + cn - uu + vv
		for p in [p0, p2, p1, p0, p3, p2]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(p)

static func _vehicle(st: SurfaceTool, x: float, z: float, length: float, tram: bool) -> void:
	var base := Color(0.72, 0.12, 0.11) if tram else Color(0.12, 0.3, 0.56)
	var cream := Color(0.88, 0.82, 0.67)
	_box(st, Vector3(x, 1.06, z), Vector3(length, 1.3, 2.38), base)
	_box(st, Vector3(x, 1.72, z), Vector3(length - 0.28, 0.22, 2.4), cream)
	_box(st, Vector3(x, 2.14, z), Vector3(length - 0.75, 0.72, 2.18), base)
	_box(st, Vector3(x, 2.84, z), Vector3(length - 1.0, 0.62, 2.0), cream)
	# Repeated windows sit above the waist stripe on both sides.
	var count := 7 if tram else 5
	var spacing := (length - 2.2) / float(count)
	for i in count:
		var wx := x - length * 0.5 + 1.3 + float(i) * spacing + spacing * 0.5
		for side in [-1.0, 1.0]:
			_box(st, Vector3(wx, 2.15, z + side * 1.105), Vector3(spacing * 0.68, 0.48, 0.035), Color(0.12, 0.3, 0.35))
	# Doors use the cream panel color and dark narrow glazing.
	var door_x := x + length * 0.22
	for side in [-1.0, 1.0]:
		_box(st, Vector3(door_x, 1.05, z + side * 1.205), Vector3(0.82, 1.0, 0.035), cream)
		_box(st, Vector3(door_x, 1.38, z + side * 1.23), Vector3(0.58, 0.28, 0.025), Color(0.12, 0.3, 0.35))
	# Wheel cylinders are horizontal and remain part of the shared mesh.
	var wheels := 3 if tram else 2
	for i in wheels:
		var wx := x - length * 0.5 + 1.35 + float(i) * (length - 2.7) / float(wheels - 1) if wheels > 1 else x
		for side in [-1.0, 1.0]:
			_cylinder_z(st, Vector3(wx, 0.43, z + side * 1.12), 0.38, 0.2, Color(0.12, 0.13, 0.14))
	for side in [-1.0, 1.0]:
		_box(st, Vector3(x + length * 0.5 - 0.16, 1.18, z + side * 1.205), Vector3(0.22, 0.22, 0.04), Color(1.0, 0.82, 0.36))
		_box(st, Vector3(x - length * 0.5 + 0.16, 1.18, z + side * 1.205), Vector3(0.22, 0.22, 0.04), Color(0.78, 0.08, 0.06))

static func _cylinder_vertical(st: SurfaceTool, center: Vector3, radius: float, height: float, col: Color) -> void:
	for i in 12:
		var a := TAU * float(i) / 12.0
		var b := TAU * float(i + 1) / 12.0
		var pa := Vector3(cos(a), 0.0, sin(a))
		var pb := Vector3(cos(b), 0.0, sin(b))
		var bottom := center - Vector3(0, height * 0.5, 0)
		var top := center + Vector3(0, height * 0.5, 0)
		var p0 := bottom + pa * radius
		var p1 := bottom + pb * radius
		var p2 := top + pb * radius
		var p3 := top + pa * radius
		for p in [p0, p1, p2, p0, p2, p3]:
			var radial := Vector3(p.x - center.x, 0, p.z - center.z).normalized()
			st.set_color(col)
			st.set_normal(radial)
			st.add_vertex(p)
		for cap in [[top, pa, pb, Vector3.UP], [bottom, pb, pa, Vector3.DOWN]]:
			for p in [cap[0], cap[0] + cap[1] * radius, cap[0] + cap[2] * radius]:
				st.set_color(col)
				st.set_normal(cap[3])
				st.add_vertex(p)

static func _cylinder_z(st: SurfaceTool, center: Vector3, radius: float, depth: float, col: Color) -> void:
	for i in 12:
		var a := TAU * float(i) / 12.0
		var b := TAU * float(i + 1) / 12.0
		var pa := Vector3(cos(a), sin(a), 0)
		var pb := Vector3(cos(b), sin(b), 0)
		var back := center - Vector3(0, 0, depth * 0.5)
		var front := center + Vector3(0, 0, depth * 0.5)
		var p0 := back + pa * radius
		var p1 := back + pb * radius
		var p2 := front + pb * radius
		var p3 := front + pa * radius
		for p in [p0, p2, p1, p0, p3, p2]:
			st.set_color(col)
			st.set_normal(Vector3(p.x - center.x, p.y - center.y, 0).normalized())
			st.add_vertex(p)
		for pair in [[back, pa, pb, Vector3(0, 0, -1)], [front, pb, pa, Vector3(0, 0, 1)]]:
			for p in [pair[0], pair[0] + pair[1] * radius, pair[0] + pair[2] * radius]:
				st.set_color(col)
				st.set_normal(pair[3])
				st.add_vertex(p)

static func _cylinder(st: SurfaceTool, center: Vector3, radius: float, depth: float, col: Color) -> void:
	for i in 12:
		var a := TAU * float(i) / 12.0
		var b := TAU * float(i + 1) / 12.0
		for p in [center, center+Vector3(cos(b)*radius,0,sin(b)*radius), center+Vector3(cos(a)*radius,0,sin(a)*radius)]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)

static func _ring(st: SurfaceTool, c: Vector3, r: float, width: float, col: Color) -> void:
	for i in 48:
		var a := TAU * float(i) / 48.0
		var b := TAU * float(i + 1) / 48.0
		var p0 := c + Vector3(cos(a)*r,0,sin(a)*r)
		var p1 := c + Vector3(cos(b)*r,0,sin(b)*r)
		var q0 := c + Vector3(cos(a)*(r-width),0,sin(a)*(r-width))
		var q1 := c + Vector3(cos(b)*(r-width),0,sin(b)*(r-width))
		for p in [p0,p1,q1,p0,q1,q0]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)

static func _star(st: SurfaceTool, c: Vector3, r: float) -> void:
	for i in 10:
		var a := PI / 2.0 + TAU * float(i) / 10.0
		var b := PI / 2.0 + TAU * float(i + 1) / 10.0
		var ra := r if i % 2 == 0 else r * 0.43
		var rb := r if (i + 1) % 2 == 0 else r * 0.43
		for p in [c, c+Vector3(cos(b)*rb,sin(b)*rb,0), c+Vector3(cos(a)*ra,sin(a)*ra,0)]:
			st.set_color(Color(0.9,0.12,0.1))
			st.set_normal(Vector3(0,0,1))
			st.add_vertex(p)

static func _flag(st: SurfaceTool, center: Vector3, size: Vector2) -> void:
	for y in 4:
		for x in 8:
			var u0 := float(x) / 8.0
			var u1 := float(x + 1) / 8.0
			var v0 := float(y) / 4.0
			var v1 := float(y + 1) / 4.0
			var p0 := center + Vector3((u0 - 0.5) * size.x, (v0 - 0.5) * size.y, 0)
			var p1 := center + Vector3((u1 - 0.5) * size.x, (v0 - 0.5) * size.y, 0)
			var p2 := center + Vector3((u1 - 0.5) * size.x, (v1 - 0.5) * size.y, 0)
			var p3 := center + Vector3((u0 - 0.5) * size.x, (v1 - 0.5) * size.y, 0)
			for p in [p0, p1, p2, p0, p2, p3]:
				st.set_uv(Vector2((p.x - (center.x - size.x * 0.5)) / size.x, (p.y - (center.y - size.y * 0.5)) / size.y))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(p)

static func _cloth_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() {
	float u = UV.x;
	VERTEX.z += sin(TIME * 2.2 - u * 5.0) * 0.18 * u + sin(TIME * 3.4 - u * 9.0) * 0.035 * u;
}
void fragment() {
	vec3 red = vec3(0.78, 0.08, 0.11);
	vec3 white = vec3(0.92, 0.91, 0.84);
	vec3 blue = vec3(0.08, 0.2, 0.52);
	ALBEDO = UV.x < 0.5 - abs(UV.y - 0.5) ? blue : (UV.y < 0.5 ? white : red);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
