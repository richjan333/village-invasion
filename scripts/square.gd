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

# Breakable cover: [kind, x, z, hp]; the generator below places these, Destructible.setup() finds their colliders and visuals by position.
const COVER := [
	["bags", X0 + 12.0, -10.0, 70], ["bags", X0 + 64.0, -10.0, 70], ["bags", X0 + 22.0, -28.0, 70], ["bags", X0 + 54.0, -28.0, 70],
	["bags", X0 + 38.0, -4.0, 70], ["bags", X0 + 8.0, -22.0, 70], ["bags", X0 + 68.0, -22.0, 70],
	["planter", X0 + 30.0, -14.0, 110], ["planter", X0 + 46.0, -14.0, 110], ["planter", X0 + 18.0, -18.0, 110], ["planter", X0 + 58.0, -18.0, 110],
	["planter", X0 + 30.0, -33.0, 110], ["planter", X0 + 46.0, -33.0, 110],
	["wreck", X0 + 14.0, -4.0, 160], ["wreck", X0 + 60.0, -5.0, 160], ["wreck", X0 + 26.0, -32.0, 160], ["wreck", X0 + 50.0, -32.0, 160],
]

# where the aliens come from: both ends of the street, three alleys between the back buildings (and the sky for drones)
const SPAWNS := [
	Vector3(X0 - 8.0, 0.0, 2.0), Vector3(X1 + 10.0, 0.0, 2.0),
	Vector3(X0 + 1.7, 0.0, -52.0), Vector3(X0 + 24.2, 0.0, -52.0), Vector3(X0 + 50.7, 0.0, -52.0), Vector3(X1 - 1.7, 0.0, -52.0),
]

static func build(L: Level) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1989
	_floor(L)
	_buildings(L)
	_sides(L)
	_rocket(L)
	_cover(L, rng)
	_dressing(L, rng)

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
	NavigationServer3D.bake_from_source_geometry_data_async(nm, _nav_data(L), func(): if is_instance_valid(region): region.navigation_mesh = nm)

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
static func _cover(L: Level, rng: RandomNumberGenerator) -> void:
	var bags := [Vector2(X0 + 12.0, -10.0), Vector2(X0 + 64.0, -10.0), Vector2(X0 + 22.0, -28.0), Vector2(X0 + 54.0, -28.0), Vector2(X0 + 38.0, -4.0), Vector2(X0 + 8.0, -22.0), Vector2(X0 + 68.0, -22.0)]
	for b in bags:
		L._prop("sandbags", Vector3(b.x, 0, b.y), 1.3, true, false)
		L._solid(Vector3(b.x, 0.7, b.y), Vector3(3.6, 1.4, 1.2))
	var planters := [Vector2(X0 + 30.0, -14.0), Vector2(X0 + 46.0, -14.0), Vector2(X0 + 18.0, -18.0), Vector2(X0 + 58.0, -18.0), Vector2(X0 + 30.0, -33.0), Vector2(X0 + 46.0, -33.0)]
	for p in planters:
		L._box(Vector3(p.x, 0.5, p.y), Vector3(2.8, 1.0, 1.4), Color(0.62, 0.6, 0.57))
		L._box(Vector3(p.x, 1.05, p.y), Vector3(2.5, 0.2, 1.1), Color(0.30, 0.5, 0.28))
		L._prop("bush_round", Vector3(p.x, 1.0, p.y), 0.8, false, false)
		L._solid(Vector3(p.x, 0.8, p.y), Vector3(2.8, 1.6, 1.4))
	var wrecks := [[X0 + 14.0, -4.0, 20.0], [X0 + 60.0, -5.0, -15.0], [X0 + 26.0, -32.0, 5.0], [X0 + 50.0, -32.0, -8.0]]
	for i in wrecks.size():
		var w: Array = wrecks[i]
		var c := L._prop(Level.CARS[i % Level.CARS.size()], Vector3(w[0], 0, w[1]), 1.0, true, false)
		if c:
			c.rotation_degrees.y = w[2]
		L._solid(Vector3(w[0], 0.7, w[1]), Vector3(3.6, 1.4, 2.0)).rotation_degrees.y = w[2]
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
	L._label("NÁMĚSTÍ MÍRU", Vector3(X0 + 38.0, 0.05, 6.8), 150, 0.012, Color(0.45, 0.43, 0.4), Color(0.7, 0.68, 0.64)).rotation_degrees.x = -90.0
