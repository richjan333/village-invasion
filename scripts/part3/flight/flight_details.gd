class_name FlightDetails
extends Node3D
# Detail pass for the flight (2026-11-06, rounds 7-9 of the part 3/4 density work), a child of FlightScenery.
# Fields: hedgerows between the strips, fences, poplar alleys, blossoming orchards, barns with silos, grazing cows, birds on the power
# wire, a far plain with hills, forests and a distant village behind every tile, ridges on the horizon, wind turbines, hot air balloons,
# tractors / a combine / a car on the field road. The tile slots are the ones of FlightScenery: fill_tile() runs when a tile is rebuilt.
# Decoration only: no colliders, nothing near the flight plane (z = 0).

const FAR_ROWS := [-70.0, -105.0, -160.0, -240.0, -340.0]
const FAR_STEP := 16.0
const COWS_PER_TILE := 5
const TURBINES := [[150.0, -190.0], [470.0, -240.0], [820.0, -170.0], [1160.0, -260.0], [1450.0, -200.0], [1730.0, -230.0], [-60.0, -220.0]]
const BALLOONS := [[700.0, 62.0, -110.0], [1580.0, 70.0, -150.0]]
const VEHICLES := [      # base x, kind, row z, half swing (m), speed (m/s)
	[200.0, "tractor", -15.0, 55.0, 4.0], [520.0, "combine", -31.0, 60.0, 3.2], [760.0, "car_wartburg", 6.0, 70.0, 9.0],
	[980.0, "tractor", -14.0, 50.0, 4.5], [1260.0, "combine", -30.0, 60.0, 3.0], [1500.0, "car_teal", 6.0, 70.0, 10.0],
	[1700.0, "tractor", -16.0, 45.0, 4.0]]
const MM_NAMES := ["bush", "poplar", "blossom", "fence", "farmstead", "far_house", "far_church", "far_tree", "wire_bird"]
const MM_TINTED := ["bush", "blossom", "far_tree"]
const CLR_HAY := Color(0.8, 0.68, 0.36)

var _slots: Array[Dictionary] = []      # per tile slot: {"mm": {name: MultiMeshInstance3D}, "far": MeshInstance3D, "herd": Node3D, "cows": [Node3D]}
var _rotors: Array[Dictionary] = []      # {"node": Node3D, "rate": float}
var _balloons: Array[Dictionary] = []
var _vehicles: Array[Dictionary] = []
var _vmat: StandardMaterial3D

func build(tiles: int) -> void:
	_vmat = StandardMaterial3D.new()
	_vmat.vertex_color_use_as_albedo = true
	_vmat.vertex_color_is_srgb = true
	_vmat.roughness = 1.0
	var meshes := {"bush": _bush_mesh(), "poplar": _poplar_mesh(), "blossom": _blossom_mesh(), "fence": _fence_mesh(),
		"farmstead": _farmstead_mesh(), "far_house": FlightScenery._house_mesh(), "far_church": FlightScenery._church_mesh(),
		"far_tree": FlightScenery._tree_mesh(), "wire_bird": _wire_bird_mesh()}
	for i in tiles:
		var mms := {}
		for n in MM_NAMES:
			var mi := MultiMeshInstance3D.new()
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_colors = n in MM_TINTED
			m.mesh = meshes[n]
			mi.multimesh = m
			if n == "wire_bird":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			mms[n] = mi
		var far := MeshInstance3D.new()
		far.material_override = _vmat
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(far)
		var herd := Node3D.new()
		add_child(herd)
		var cows: Array = []
		for j in COWS_PER_TILE:
			var cow := Art.model("cow" if j % 2 == 0 else "cow2", false)
			if cow == null:
				break
			herd.add_child(cow)
			cows.append(cow)
		_slots.append({"mm": mms, "far": far, "herd": herd, "cows": cows})
	_build_ridges()
	_build_turbines()
	_build_balloons()
	_build_vehicles()

func update(cam: Vector3, clock: float) -> void:
	for r in _rotors:
		(r.node as Node3D).rotation.z = clock * float(r.rate) + float(r.phase)
	for b in _balloons:
		var n: Node3D = b.node
		n.position = Vector3(float(b.x) + clock * 1.2, float(b.y) + sin(clock * 0.25 + float(b.phase)) * 2.5, float(b.z))
		n.visible = absf(n.position.x - cam.x) < 700.0
	for v in _vehicles:
		var n: Node3D = v.node
		var s := float(v.speed) / float(v.swing)
		var x := float(v.x) + float(v.swing) * sin(clock * s)
		n.position = Vector3(x, FlightRoute.ground(x) + FlightScenery._bump(x, float(v.z)), float(v.z))
		n.rotation.y = lerp_angle(n.rotation.y, 0.0 if cos(clock * s) >= 0.0 else PI, 0.08)
		n.visible = absf(x - cam.x) < 260.0

# ------------------------------------------------------------ per tile
func fill_tile(slot: int, k: int, x0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k) ^ 0x7f1e
	var s: Dictionary = _slots[slot]
	var mm: Dictionary = s.mm
	_fill_far(s, k, x0, rng)
	var bushes: Array[Transform3D] = []
	var bush_cols: Array[Color] = []
	# hedgerows along the field boundaries (every 44 m), a stretch of the tile each
	var bx := ceilf(x0 / 44.0) * 44.0
	while bx < x0 + FlightScenery.TILE:
		if posmod(hash(Vector2i(int(bx), 3)), 3) != 0:
			var z0 := rng.randf_range(-9.0, -22.0)
			var z := z0
			while z > z0 - rng.randf_range(14.0, 34.0) and z > -44.0:
				if not FlightScenery._wet(bx, z):
					bushes.append(FlightScenery._at(bx + rng.randf_range(-0.5, 0.5), z, rng.randf_range(0.8, 1.3), rng.randf() * TAU))
					bush_cols.append(Color.from_hsv(rng.randf_range(0.24, 0.32), rng.randf_range(0.5, 0.7), rng.randf_range(0.5, 0.72)))
				z -= rng.randf_range(2.0, 3.2)
		bx += 44.0
	_fill_tinted(mm.bush, bushes, bush_cols)
	# a poplar alley behind the road, or a fence along the field edge, or neither
	var poplars: Array[Transform3D] = []
	var fences: Array[Transform3D] = []
	match posmod(k, 3):
		0:
			var px := x0 + rng.randf_range(4.0, 16.0)
			while px < x0 + FlightScenery.TILE - 4.0:
				poplars.append(FlightScenery._at(px, -6.5, rng.randf_range(0.6, 0.85)))
				px += rng.randf_range(5.5, 7.0)
		1:
			var fx := x0 + rng.randf_range(0.0, 40.0)
			for i in rng.randi_range(8, 14):
				fences.append(FlightScenery._at(fx + i * 4.0, 1.4, 1.0))
	_fill_plain(mm.poplar, poplars)
	_fill_plain(mm.fence, fences)
	# a blossoming orchard in rows, behind the hedges
	var trees: Array[Transform3D] = []
	var tree_cols: Array[Color] = []
	if posmod(k, 4) == 0:
		var ox := x0 + rng.randf_range(10.0, 70.0)
		var oz := -26.0
		for ix in 9:
			for iz in 4:
				var tx := ox + ix * 3.6
				var tz := oz - iz * 3.8
				if FlightScenery._wet(tx, tz):
					continue
				trees.append(FlightScenery._at(tx, tz, rng.randf_range(0.85, 1.1)))
				tree_cols.append([Color(1.0, 0.86, 0.9), Color(1.0, 0.95, 0.95), Color(0.9, 1.0, 0.8), Color(1.0, 0.78, 0.86)][rng.randi() % 4])
	_fill_tinted(mm.blossom, trees, tree_cols)
	# farmstead with a barn and a silo in tiles without a village
	var farms: Array[Transform3D] = []
	if posmod(k, 4) != 2:
		farms.append(FlightScenery._at(x0 + rng.randf_range(24.0, FlightScenery.TILE - 24.0), -61.0, 1.0, PI * 0.5 * (rng.randi() % 2)))
	_fill_plain(mm.farmstead, farms)
	# birds sitting on the power wire (z -47, wire 9 m above the pole foot)
	var birds: Array[Transform3D] = []
	var wx := x0
	while wx < x0 + FlightScenery.TILE:
		for i in rng.randi_range(1, 4):
			var bxx := wx + rng.randf_range(3.0, 37.0)
			var t := Transform3D(Basis(Vector3.UP, 0.0 if rng.randf() < 0.5 else PI), Vector3(bxx, FlightRoute.ground(wx) + FlightScenery._bump(wx, -47.0) + 9.25, -47.0 + (-1.3 if rng.randf() < 0.5 else 1.3)))
			birds.append(t)
		wx += 40.0
	_fill_plain(mm.wire_bird, birds)
	_place_cows(s, x0, rng)

func _fill_tinted(mi: MultiMeshInstance3D, xs: Array[Transform3D], cols: Array[Color]) -> void:
	mi.multimesh.instance_count = xs.size()
	for i in xs.size():
		mi.multimesh.set_instance_transform(i, xs[i])
		mi.multimesh.set_instance_color(i, cols[i])

func _fill_plain(mi: MultiMeshInstance3D, xs: Array[Transform3D]) -> void:
	FlightScenery._fill(mi, xs)

func _place_cows(s: Dictionary, x0: float, rng: RandomNumberGenerator) -> void:
	var cows: Array = s.cows
	var cx := x0 + rng.randf_range(20.0, FlightScenery.TILE - 20.0)
	var cz := rng.randf_range(-12.0, -20.0)
	for i in cows.size():
		var c: Node3D = cows[i]
		var x := cx + rng.randf_range(-9.0, 9.0)
		var z := cz + rng.randf_range(-5.0, 5.0)
		c.visible = not FlightScenery._wet(x, z)
		c.position = Vector3(x, FlightRoute.ground(x) + FlightScenery._bump(x, z), z)
		c.rotation.y = rng.randf() * TAU
		c.scale = Vector3.ONE * rng.randf_range(1.3, 1.6)

# ------------------------------------------------------------ the far plain behind the tile (z -70 .. -340): hills, forests, a village
static func far_y(x: float, z: float) -> float:
	var up := clampf((-z - 70.0) * 0.045, 0.0, 12.0)
	return FlightRoute.ground(x) + FlightScenery._bump(x, -70.0) + up * (0.45 + 0.55 * sin(x * 0.011 + z * 0.017))

func _fill_far(s: Dictionary, k: int, x0: float, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(FlightScenery.TILE / FAR_STEP)
	for i in n:
		var xa := x0 + i * FAR_STEP
		var xb := xa + FAR_STEP
		for r in FAR_ROWS.size() - 1:
			var za: float = FAR_ROWS[r]
			var zb: float = FAR_ROWS[r + 1]
			var cell := Vector2i(int(floor(xa / 64.0)), r)
			var h := posmod(hash(cell), 7)
			var col: Color = [Color(0.4, 0.54, 0.24), Color(0.6, 0.58, 0.3), Color(0.3, 0.44, 0.2), Color(0.22, 0.38, 0.17), Color(0.5, 0.4, 0.26), Color(0.46, 0.6, 0.28), Color(0.28, 0.42, 0.2)][h]
			if (int(floor(xa / 16.0)) + r) % 2 == 0:
				col = col.lightened(0.04)
			st.set_color(col)
			var a := Vector3(xa, far_y(xa, za), za)
			var b := Vector3(xb, far_y(xb, za), za)
			var c := Vector3(xb, far_y(xb, zb), zb)
			var d := Vector3(xa, far_y(xa, zb), zb)
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(c)
	st.generate_normals()
	(s.far as MeshInstance3D).mesh = st.commit()
	var mm: Dictionary = s.mm
	# forest patches: dark cells get a crowd of trees, the rest a few single ones
	var trees: Array[Transform3D] = []
	var cols: Array[Color] = []
	for i in 70:
		var x := x0 + rng.randf() * FlightScenery.TILE
		var z := rng.randf_range(-90.0, -320.0)
		var cell := Vector2i(int(floor(x / 64.0)), 0)
		for r in FAR_ROWS.size() - 1:
			if z <= float(FAR_ROWS[r]) and z > float(FAR_ROWS[r + 1]):
				cell.y = r
		var dark := posmod(hash(cell), 7) in [2, 3, 6]
		if not dark and rng.randf() < 0.7:
			continue
		var sc := rng.randf_range(1.6, 2.6) * (1.0 + (-z - 70.0) / 400.0)
		trees.append(Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3(x, far_y(x, z), z)))
		cols.append(Color.from_hsv(rng.randf_range(0.2, 0.31), rng.randf_range(0.45, 0.75), rng.randf_range(0.7, 1.0)))
	_fill_tinted(mm.far_tree, trees, cols)
	# a village far behind: houses and a church on the hill
	var houses: Array[Transform3D] = []
	var church: Array[Transform3D] = []
	if posmod(k, 5) == 1 or posmod(k, 7) == 4:
		var vx := x0 + rng.randf_range(30.0, 120.0)
		var vz := rng.randf_range(-130.0, -200.0)
		church.append(Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * 1.5), Vector3(vx, far_y(vx, vz), vz)))
		for i in rng.randi_range(9, 15):
			var hx := vx + rng.randf_range(-45.0, 45.0)
			var hz := vz + rng.randf_range(-24.0, 24.0)
			if absf(hx - vx) < 9.0 and absf(hz - vz) < 7.0:
				continue
			houses.append(Transform3D(Basis(Vector3.UP, [0.0, PI * 0.5][rng.randi() % 2]).scaled(Vector3.ONE * rng.randf_range(1.3, 1.8)), Vector3(hx, far_y(hx, hz), hz)))
	_fill_plain(mm.far_house, houses)
	_fill_plain(mm.far_church, church)

# ------------------------------------------------------------ horizon: ridges, turbines, balloons, vehicles
func _build_ridges() -> void:
	for layer in 3:
		var z := -620.0 - layer * 330.0
		var base_h := 34.0 + layer * 26.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x := -600.0
		var col_top: Color = [Color(0.38, 0.5, 0.36), Color(0.45, 0.56, 0.5), Color(0.55, 0.64, 0.64)][layer]
		var col_foot: Color = [Color(0.3, 0.44, 0.22), Color(0.4, 0.5, 0.36), Color(0.5, 0.6, 0.56)][layer]
		while x < 2800.0:
			var xb := x + 30.0
			var ha := _ridge_h(x, layer) + base_h
			var hb := _ridge_h(xb, layer) + base_h
			st.set_color(col_foot)
			st.add_vertex(Vector3(x, -60.0, z))
			st.set_color(col_top)
			st.add_vertex(Vector3(xb, hb, z))
			st.set_color(col_foot)
			st.add_vertex(Vector3(xb, -60.0, z))
			st.set_color(col_foot)
			st.add_vertex(Vector3(x, -60.0, z))
			st.set_color(col_top)
			st.add_vertex(Vector3(x, ha, z))
			st.add_vertex(Vector3(xb, hb, z))
			x = xb
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := _vmat.duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

static func _ridge_h(x: float, layer: int) -> float:
	return 20.0 * sin(x * 0.0037 + layer * 2.1) + 11.0 * sin(x * 0.0113 + layer) + 5.0 * sin(x * 0.029 + layer * 0.7)

func _build_turbines() -> void:
	var white := Color(0.93, 0.94, 0.95)
	for i in TURBINES.size():
		var tx: float = TURBINES[i][0]
		var tz: float = TURBINES[i][1]
		var root := Node3D.new()
		root.position = Vector3(tx, far_y(tx, tz), tz)
		root.rotation.y = 0.35 * sin(i * 1.7)
		add_child(root)
		var tower := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.9
		cm.bottom_radius = 1.6
		cm.height = 62.0
		cm.radial_segments = 8
		tower.mesh = cm
		tower.material_override = FlightScenery._flat(white, 0.0)
		tower.position.y = 31.0
		root.add_child(tower)
		var nacelle := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.2, 2.2, 6.0)
		nacelle.mesh = bm
		nacelle.material_override = FlightScenery._flat(white, 0.0)
		nacelle.position = Vector3(0, 62.5, 0.5)
		root.add_child(nacelle)
		var rotor := Node3D.new()
		rotor.position = Vector3(0, 62.5, 3.8)
		root.add_child(rotor)
		var hub := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.5
		sm.height = 3.0
		hub.mesh = sm
		hub.material_override = FlightScenery._flat(white, 0.0)
		rotor.add_child(hub)
		for b in 3:
			var blade := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(1.3, 26.0, 0.35)
			blade.mesh = bb
			blade.material_override = FlightScenery._flat(white.darkened(0.04), 0.0)
			var arm := Node3D.new()
			arm.rotation.z = b * TAU / 3.0
			blade.position.y = 14.0
			arm.add_child(blade)
			rotor.add_child(arm)
		_rotors.append({"node": rotor, "rate": 0.9 + 0.15 * (i % 3), "phase": i * 1.3})

func _build_balloons() -> void:
	for i in BALLOONS.size():
		var root := Node3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lon := 14
		var lat := 8
		var cols := [Color(0.85, 0.22, 0.2), Color(0.96, 0.82, 0.25), Color(0.95, 0.94, 0.9), Color(0.2, 0.45, 0.75)]
		for a in lon:
			st.set_color(cols[(a + i) % cols.size()])
			for b in lat:
				var pa := _balloon_pt(a, b, lat, lon)
				var pb := _balloon_pt(a + 1, b, lat, lon)
				var pc := _balloon_pt(a + 1, b + 1, lat, lon)
				var pd := _balloon_pt(a, b + 1, lat, lon)
				st.add_vertex(pa)
				st.add_vertex(pb)
				st.add_vertex(pc)
				st.add_vertex(pa)
				st.add_vertex(pc)
				st.add_vertex(pd)
		st.generate_normals()
		var env := MeshInstance3D.new()
		env.mesh = st.commit()
		var m := _vmat.duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		env.material_override = m
		root.add_child(env)
		var basket := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.4, 1.8, 2.4)
		basket.mesh = bm
		basket.material_override = FlightScenery._flat(Color(0.5, 0.36, 0.22), 0.0)
		basket.position.y = -17.0
		root.add_child(basket)
		for dx in [-1.0, 1.0]:
			for dz in [-1.0, 1.0]:
				var rope := MeshInstance3D.new()
				var rm := CylinderMesh.new()
				rm.top_radius = 0.04
				rm.bottom_radius = 0.04
				rm.height = 8.0
				rope.mesh = rm
				rope.material_override = FlightScenery._flat(Color(0.25, 0.2, 0.15), 0.0)
				rope.position = Vector3(dx * 1.1, -13.0, dz * 1.1)
				rope.rotation = Vector3(dz * 0.14, 0.0, -dx * 0.14)
				root.add_child(rope)
		add_child(root)
		_balloons.append({"node": root, "x": BALLOONS[i][0], "y": BALLOONS[i][1], "z": BALLOONS[i][2], "phase": i * 2.0})

# A balloon envelope: pear shape, 11 m wide, the throat at the bottom (y = -10), the crown at y = +10.
static func _balloon_pt(a: int, b: int, lat: int, lon: int) -> Vector3:
	var t := float(b) / lat
	var ang := TAU * a / lon
	var y := lerpf(-10.0, 10.0, t)
	var r := 5.6 * sin(t * PI) * (0.55 + 0.45 * t) if t > 0.0 else 0.0
	if t < 0.12:
		r = maxf(r, 0.9 * (1.0 - t / 0.12))      # the open throat
	return Vector3(cos(ang) * r, y, sin(ang) * r)

func _build_vehicles() -> void:
	for v in VEHICLES:
		var kind: String = v[1]
		var fit: float = {"tractor": 4.8, "combine": 8.5, "car_wartburg": 4.2, "car_teal": 4.2}[kind]
		var holder := Node3D.new()
		var model := FlightScenery._fit_model(kind, fit)
		if model == null:
			holder.free()
			continue
		model.position.y = _base_lift(model)
		holder.add_child(model)
		add_child(holder)
		_vehicles.append({"node": holder, "x": v[0], "z": v[2], "swing": v[3], "speed": v[4]})

# Lifts a model so its lowest point sits on the holder's origin (the ground), whatever origin the model has.
static func _base_lift(model: Node3D) -> float:
	var lowest := 1.0e9
	var meshes: Array = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for mi: MeshInstance3D in meshes:
		var b: AABB = mi.get_aabb()
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		lowest = minf(lowest, (t * b).position.y)
	return -lowest if lowest < 1.0e8 else 0.0

# ------------------------------------------------------------ vertex-coloured meshes
static func _bush_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [[Vector3(0, 0.8, 0), 1.2], [Vector3(1.0, 0.65, 0.3), 0.9], [Vector3(-0.9, 0.6, -0.2), 0.85]]:
		var s := SphereMesh.new()
		s.radius = float(p[1])
		s.height = float(p[1]) * 1.7
		s.radial_segments = 7
		s.rings = 4
		FlightScenery._add_colored(st, s, p[0], Color(0.9, 0.95, 0.85))      # white-ish: the instance colour tints it green
	return FlightScenery._commit(st)

static func _poplar_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.5
	crown.height = 10.0
	crown.radial_segments = 7
	FlightScenery._add_colored(st, crown, Vector3(0, 6.5, 0), Color(0.2, 0.38, 0.16))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.15
	trunk.bottom_radius = 0.22
	trunk.height = 2.0
	trunk.radial_segments = 5
	FlightScenery._add_colored(st, trunk, Vector3(0, 1.0, 0), Color(0.35, 0.28, 0.2))
	return FlightScenery._commit(st)

static func _blossom_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown := SphereMesh.new()
	crown.radius = 1.5
	crown.height = 2.6
	crown.radial_segments = 8
	crown.rings = 4
	FlightScenery._add_colored(st, crown, Vector3(0, 2.7, 0), Color.WHITE)      # the instance colour is the blossom
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.2
	trunk.height = 1.8
	trunk.radial_segments = 5
	FlightScenery._add_colored(st, trunk, Vector3(0, 0.9, 0), Color(0.3, 0.22, 0.16))
	return FlightScenery._commit(st)

static func _fence_mesh() -> Mesh:      # one 4 m field after the post at x = 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color(0.55, 0.42, 0.28)
	var post := BoxMesh.new()
	post.size = Vector3(0.18, 1.3, 0.18)
	FlightScenery._add_colored(st, post, Vector3(0, 0.65, 0), wood)
	var rail := BoxMesh.new()
	rail.size = Vector3(4.0, 0.1, 0.07)
	for y in [0.45, 0.95]:
		FlightScenery._add_colored(st, rail, Vector3(2.0, y, 0), wood.lightened(0.08))
	return FlightScenery._commit(st)

static func _farmstead_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var barn := BoxMesh.new()
	barn.size = Vector3(11.0, 5.0, 7.0)
	FlightScenery._add_colored(st, barn, Vector3(0, 2.5, 0), Color(0.62, 0.22, 0.16))
	var roof := PrismMesh.new()
	roof.size = Vector3(12.0, 3.4, 7.8)
	FlightScenery._add_colored(st, roof, Vector3(0, 6.7, 0), Color(0.3, 0.28, 0.3))
	var door := BoxMesh.new()
	door.size = Vector3(3.2, 3.6, 0.15)
	FlightScenery._add_colored(st, door, Vector3(0, 1.8, 3.55), Color(0.92, 0.9, 0.84))
	var cross := BoxMesh.new()
	cross.size = Vector3(0.18, 4.4, 0.05)
	for a in [0.7, -0.7]:
		var xf := Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(0, 1.8, 3.64))
		var arr := cross.get_mesh_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		st.set_color(Color(0.62, 0.22, 0.16))
		for i in idx:
			st.add_vertex(xf * verts[i])
	var silo := CylinderMesh.new()
	silo.top_radius = 1.9
	silo.bottom_radius = 1.9
	silo.height = 10.0
	silo.radial_segments = 10
	FlightScenery._add_colored(st, silo, Vector3(8.5, 5.0, -1.0), Color(0.78, 0.8, 0.82))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = 2.0
	cap.height = 2.2
	cap.radial_segments = 10
	FlightScenery._add_colored(st, cap, Vector3(8.5, 11.1, -1.0), Color(0.48, 0.5, 0.56))
	var stack := BoxMesh.new()      # round bales by the barn
	stack.size = Vector3(1.6, 1.4, 1.6)
	for i in 3:
		FlightScenery._add_colored(st, stack, Vector3(-8.0 + i * 1.9, 0.7, 2.0), CLR_HAY)
	return FlightScenery._commit(st)

static func _wire_bird_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := BoxMesh.new()
	body.size = Vector3(0.32, 0.22, 0.16)
	FlightScenery._add_colored(st, body, Vector3.ZERO, Color(0.1, 0.1, 0.12))
	var tail := BoxMesh.new()
	tail.size = Vector3(0.3, 0.05, 0.08)
	FlightScenery._add_colored(st, tail, Vector3(-0.28, -0.05, 0), Color(0.1, 0.1, 0.12))
	return FlightScenery._commit(st)
