class_name FlightDetails
extends Node3D
# Detail pass for the flight (2026-11-06, rounds 7-9 of the part 3/4 density work), a child of FlightScenery.
# Fields: hedgerows between the strips, fences, poplar alleys, blossoming orchards, barns with silos, grazing cows, birds on the power
# wire, a far plain with hills, forests and a distant village behind every tile, ridges on the horizon, the landmarks of socialist Czechoslovakia
# (high-voltage pylon lines, a transmitter mast, a brickworks chimney with smoke, long cooperative cowsheds), tractors / a combine / a car on the field road. The tile slots are the ones of FlightScenery: fill_tile() runs when a tile is rebuilt.
# Decoration only: no colliders, nothing near the flight plane (z = 0).

const FAR_ROWS := [-70.0, -105.0, -160.0, -240.0, -340.0]
const FAR_STEP := 16.0
const COWS_PER_TILE := 5
const PYLONS := [-60.0, 270.0, 600.0, 930.0, 1260.0, 1590.0, 1920.0]      # route x of the high-voltage pylons (z = -190)
const MASTS := [[420.0, -250.0], [1380.0, -280.0]]      # transmitter masts
const CHIMNEYS := [[760.0, -200.0], [1650.0, -230.0]]      # brickworks chimneys with smoke
const VEHICLES := [      # base x, kind, row z, half swing (m), speed (m/s)
	[200.0, "tractor", -15.0, 55.0, 4.0], [520.0, "combine", -31.0, 60.0, 3.2], [760.0, "car_wartburg", 6.0, 70.0, 9.0],
	[980.0, "tractor", -14.0, 50.0, 4.5], [1260.0, "combine", -30.0, 60.0, 3.0], [1500.0, "car_teal", 6.0, 70.0, 10.0],
	[1700.0, "tractor", -16.0, 45.0, 4.0]]
const MM_NAMES := ["kravin", "bush", "poplar", "blossom", "fence", "farmstead", "far_house", "far_church", "far_tree", "wire_bird"]
const MM_TINTED := ["bush", "blossom", "far_tree"]
const CLR_HAY := Color(0.8, 0.68, 0.36)
const RAIL_Z := -63.0      # the railway between the near fields (to -60) and the far rows (from -70)
const RAIL_X0 := -150.0
const RAIL_X1 := 2050.0
const TRAIN_SPEED := 17.0      # slower than the plane (30 m/s): it overtakes the train along the fields
const TRAIN_CARS := 5

var _slots: Array[Dictionary] = []      # per tile slot: {"mm": {name: MultiMeshInstance3D}, "far": MeshInstance3D, "herd": Node3D, "cows": [Node3D]}
var _blinkers: Array[StandardMaterial3D] = []      # red warning lamps of the masts
var _vehicles: Array[Dictionary] = []
var _vmat: StandardMaterial3D
var _train: Array[Node3D] = []      # locomotive first, then the coaches
var _train_here := "--train-here" in OS.get_cmdline_user_args()      # dev: the train runs alongside the camera, for shots

func build(tiles: int) -> void:
	_vmat = StandardMaterial3D.new()
	_vmat.vertex_color_use_as_albedo = true
	_vmat.vertex_color_is_srgb = true
	_vmat.roughness = 1.0
	var meshes := {"bush": _bush_mesh(), "poplar": _poplar_mesh(), "blossom": _blossom_mesh(), "fence": _fence_mesh(),
		"farmstead": _farmstead_mesh(), "kravin": _kravin_mesh(), "far_house": FlightScenery._house_mesh(), "far_church": FlightScenery._church_mesh(),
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
	_build_landmarks()
	_build_vehicles()
	_build_railway()

func update(cam: Vector3, clock: float) -> void:
	_train_tick(cam, clock)
	for i in _blinkers.size():
		_blinkers[i].emission_energy_multiplier = 4.0 if sin(clock * 2.2 + i * 1.5) > 0.0 else 0.2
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
	# the cooperative's long cowsheds behind the fields (every third tile)
	var sheds: Array[Transform3D] = []
	if posmod(k, 3) == 2:
		var sx := x0 + rng.randf_range(20.0, 80.0)
		for i in 3:
			sheds.append(FlightScenery._at(sx + i * 4.0, -78.0 - i * 14.0, 1.0))
	_fill_plain(mm.kravin, sheds)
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

# ------------------------------------------------------------ horizon: ridges, pylons, masts, chimneys, vehicles
func _build_ridges() -> void:
	for layer in 3:
		var z := -620.0 - layer * 330.0
		var base_h := 34.0 + layer * 26.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x := -600.0
		var col_top: Color = [Color(0.38, 0.5, 0.36), Color(0.45, 0.56, 0.5), Color(0.55, 0.64, 0.64)][layer]
		var col_foot: Color = [Color(0.3, 0.44, 0.22), Color(0.4, 0.5, 0.36), Color(0.5, 0.6, 0.56)][layer]
		while x < 3400.0:
			var xb := x + 30.0
			var ha := lerpf(_ridge_h(x, layer) + base_h, -60.0, smoothstep(2600.0, 3300.0, x))      # sinks away behind the cloud sea
			var hb := lerpf(_ridge_h(xb, layer) + base_h, -60.0, smoothstep(2600.0, 3300.0, xb))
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

func _build_landmarks() -> void:
	var steel := FlightScenery._flat(Color(0.42, 0.45, 0.48), 0.0)
	var wire := FlightScenery._flat(Color(0.12, 0.12, 0.13), 0.0)
	for i in PYLONS.size():
		var px: float = PYLONS[i]
		var root := Node3D.new()
		root.position = Vector3(px, far_y(px, -190.0), -190.0)
		add_child(root)
		_pylon(root, steel)
		if i + 1 < PYLONS.size():      # three wires to the next pylon (straight: the ground between is a few metres off)
			var nx: float = PYLONS[i + 1]
			var ny := far_y(nx, -190.0)
			for arm in 3:
				for side in [-1.0, 1.0]:
					var a := Vector3(px, root.position.y + 30.0 + arm * 4.0, -190.0 + side * (3.0 + arm * 0.8))
					var b := Vector3(nx, ny + 30.0 + arm * 4.0, -190.0 + side * (3.0 + arm * 0.8))
					var w := MeshInstance3D.new()
					var bm := BoxMesh.new()
					bm.size = Vector3(a.distance_to(b), 0.14, 0.14)
					w.mesh = bm
					w.material_override = wire
					w.position = (a + b) * 0.5 - Vector3(0, 3.0, 0)
					w.rotation.z = atan2(b.y - a.y, b.x - a.x)
					w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(w)
	for m in MASTS:
		_mast(Vector3(m[0], far_y(m[0], m[1]), m[1]))
	for c in CHIMNEYS:
		_chimney(Vector3(c[0], far_y(c[0], c[1]), c[1]))

# A lattice pylon of a 110 kV line: four tapering legs, cross braces, three arms with insulators.
func _pylon(root: Node3D, steel: Material) -> void:
	for dx in [-1.0, 1.0]:
		for dz in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.5, 40.0, 0.5)
			leg.mesh = bm
			leg.material_override = steel
			leg.position = Vector3(dx * 1.6, 20.0, dz * 1.6)
			leg.rotation = Vector3(dz * -0.03, 0.0, dx * 0.03)
			leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(leg)
	for lv in 6:
		var y := 4.0 + lv * 6.0
		var w := 1.5 - lv * 0.18
		for rot in [0.0, PI * 0.5]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w * 2.2, 0.25, 0.25)
			bar.mesh = bm
			bar.material_override = steel
			bar.position = Vector3(0, y, 0)
			bar.rotation.y = rot
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(bar)
	for arm in 3:
		var a := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 0.3, 7.0 + arm * 1.6)
		a.mesh = bm
		a.material_override = steel
		a.position = Vector3(0, 30.0 + arm * 4.0, 0)
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(a)

# A transmitter mast with red-and-white bands, guy wires and a blinking lamp on top (a Czechoslovak Radio relay).
func _mast(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	for i in 8:
		var seg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.7 - i * 0.05
		cm.bottom_radius = 0.75 - i * 0.05
		cm.height = 12.0
		cm.radial_segments = 6
		seg.mesh = cm
		seg.material_override = FlightScenery._flat(Color(0.85, 0.15, 0.12) if i % 2 == 0 else Color(0.95, 0.95, 0.93), 0.0)
		seg.position.y = 6.0 + i * 12.0
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(seg)
	for g in 4:
		var a := g * PI * 0.5 + 0.4
		var wire := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 78.0, 0.1)
		wire.mesh = bm
		wire.material_override = FlightScenery._flat(Color(0.2, 0.2, 0.2), 0.0)
		wire.position = Vector3(cos(a) * 14.0, 36.0, sin(a) * 14.0)
		wire.rotation = Vector3(sin(a) * 0.34, 0.0, -cos(a) * 0.34)
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wire)
	var lamp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.2
	sm.height = 2.4
	lamp.mesh = sm
	var mat := FlightScenery._flat(Color(1.0, 0.15, 0.1), 4.0)
	lamp.material_override = mat
	lamp.position.y = 100.0
	root.add_child(lamp)
	_blinkers.append(mat)

# A brick chimney (45 m) with a low brick hall and a plume of smoke that leans with the wind.
func _chimney(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var brick := FlightScenery._flat(Color(0.6, 0.3, 0.2), 0.0)
	var ch := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.5
	cm.bottom_radius = 2.4
	cm.height = 46.0
	cm.radial_segments = 10
	ch.mesh = cm
	ch.material_override = brick
	ch.position.y = 23.0
	root.add_child(ch)
	var band := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 1.9
	tm.bottom_radius = 1.9
	tm.height = 1.2
	band.mesh = tm
	band.material_override = FlightScenery._flat(Color(0.9, 0.9, 0.85), 0.0)
	band.position.y = 44.0
	root.add_child(band)
	for i in 3:
		var hall := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(26.0, 8.0, 14.0)
		hall.mesh = bm
		hall.material_override = FlightScenery._flat(Color(0.66, 0.34, 0.24).lightened(0.05 * i), 0.0)
		hall.position = Vector3(-18.0 - i * 24.0, 4.0, 4.0 - i * 3.0)
		root.add_child(hall)
		var roof := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(27.0, 4.0, 15.0)
		roof.mesh = pm
		roof.material_override = FlightScenery._flat(Color(0.35, 0.18, 0.15), 0.0)
		roof.position = Vector3(-18.0 - i * 24.0, 10.0, 4.0 - i * 3.0)
		root.add_child(roof)
	var smoke := (get_parent() as FlightScenery)._smoke_column()
	smoke.position = at + Vector3(0, 47.0, 0)
	smoke.scale = Vector3.ONE * 3.0
	smoke.emitting = true

# ------------------------------------------------------------ the railway (2026-11-26: the fields had no train)
static func _rail_y(x: float) -> float:
	return FlightRoute.ground(x) + FlightScenery._bump(x, RAIL_Z) + 0.6

# A ballast bank with two rails along the whole fields section, and a diesel with five green coaches running along it.
func _build_railway() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ballast := Color(0.45, 0.42, 0.38)
	var rail := Color(0.25, 0.23, 0.22)
	var x := RAIL_X0
	while x < RAIL_X1:
		var x2 := x + 8.0
		var ya := _rail_y(x)
		var yb := _rail_y(x2)
		# strips across the bank: [z from, z to, height at from, height at to, colour]; the slopes fall 1.2 m to the field
		for q in [[-2.2, 2.2, 0.0, 0.0, ballast], [-4.0, -2.2, -1.2, 0.0, ballast], [2.2, 4.0, 0.0, -1.2, ballast], [-0.9, -0.7, 0.18, 0.18, rail], [0.7, 0.9, 0.18, 0.18, rail]]:
			var z0: float = RAIL_Z + float(q[0])
			var z1: float = RAIL_Z + float(q[1])
			var h0: float = q[2]
			var h1: float = q[3]
			var c: Color = q[4]
			var a := Vector3(x, ya + h0, z0)
			var b := Vector3(x2, yb + h0, z0)
			var cc := Vector3(x2, yb + h1, z1)
			var d := Vector3(x, ya + h1, z1)
			for v in [a, b, cc, a, cc, d]:
				st.set_color(c)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		x = x2
	var bank := MeshInstance3D.new()
	bank.mesh = st.commit()
	bank.material_override = _vmat
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)
	var dark := FlightScenery._flat(Color(0.12, 0.12, 0.13), 0.0)
	var glass := FlightScenery._flat(Color(0.2, 0.26, 0.3), 0.0)
	var red := FlightScenery._flat(Color(0.72, 0.16, 0.12), 0.0)
	var cream := FlightScenery._flat(Color(0.92, 0.86, 0.68), 0.0)
	var green := FlightScenery._flat(Color(0.2, 0.38, 0.26), 0.0)
	var roof := FlightScenery._flat(Color(0.42, 0.43, 0.44), 0.0)
	var lamp := FlightScenery._flat(Color(1.0, 0.95, 0.75), 2.5)
	for i in TRAIN_CARS + 1:
		var car := Node3D.new()
		var loco := i == 0
		var length := 16.5 if loco else 24.0
		FlightPlane._box(car, Vector3(0, 0.55, 0), Vector3(length - 1.0, 0.7, 2.6), dark)      # frame
		for bx: float in [-length * 0.32, length * 0.32]:      # bogies
			FlightPlane._box(car, Vector3(bx, 0.35, 0), Vector3(2.8, 0.7, 2.4), dark)
		if loco:      # a red diesel with a cream band and a cab at each end
			FlightPlane._box(car, Vector3(0, 2.2, 0), Vector3(length, 2.6, 3.0), red)
			FlightPlane._box(car, Vector3(0, 2.1, 0), Vector3(length + 0.04, 0.35, 3.04), cream)
			for cx: float in [-length * 0.5 + 1.6, length * 0.5 - 1.6]:
				FlightPlane._box(car, Vector3(cx, 3.0, 0), Vector3(2.2, 0.8, 3.06), glass)
			FlightPlane._box(car, Vector3(0, 3.6, 0), Vector3(length - 4.0, 0.4, 2.4), roof)
			FlightPlane._box(car, Vector3(length * 0.5 + 0.02, 1.4, 0.9), Vector3(0.1, 0.3, 0.3), lamp)
			FlightPlane._box(car, Vector3(length * 0.5 + 0.02, 1.4, -0.9), Vector3(0.1, 0.3, 0.3), lamp)
		else:      # a green coach with a band of windows and a grey roof
			FlightPlane._box(car, Vector3(0, 2.2, 0), Vector3(length, 2.6, 2.9), green)
			FlightPlane._box(car, Vector3(0, 2.7, 0), Vector3(length - 2.0, 0.85, 2.94), glass)
			FlightPlane._box(car, Vector3(0, 3.65, 0), Vector3(length, 0.3, 2.6), roof)
		car.set_meta("len", length)
		add_child(car)
		_train.append(car)

func _train_tick(cam: Vector3, clock: float) -> void:
	var head := RAIL_X0 + fposmod(380.0 + clock * TRAIN_SPEED, RAIL_X1 - RAIL_X0)      # it starts a little ahead of the plane
	if _train_here:
		head = cam.x + 70.0
	var x := head
	for car in _train:
		var l: float = car.get_meta("len")
		var cx := x - l * 0.5
		var ya := _rail_y(cx - l * 0.4)
		var yb := _rail_y(cx + l * 0.4)
		car.position = Vector3(cx, (ya + yb) * 0.5 + 0.18, RAIL_Z)
		car.rotation.z = atan2(yb - ya, l * 0.8)
		car.visible = absf(cx - cam.x) < 300.0 and cx > RAIL_X0 + 10.0
		x -= l + 0.8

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

static func _kravin_mesh() -> Mesh:      # a long cooperative cowshed: concrete walls, a low gabled roof of asbestos sheets, a ventilation ridge
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := BoxMesh.new()
	wall.size = Vector3(46.0, 3.8, 10.0)
	FlightScenery._add_colored(st, wall, Vector3(0, 1.9, 0), Color(0.78, 0.77, 0.72))
	var roof := PrismMesh.new()
	roof.size = Vector3(47.0, 2.6, 11.0)
	FlightScenery._add_colored(st, roof, Vector3(0, 5.1, 0), Color(0.55, 0.55, 0.56))
	var vent := BoxMesh.new()
	vent.size = Vector3(40.0, 0.7, 1.4)
	FlightScenery._add_colored(st, vent, Vector3(0, 6.6, 0), Color(0.4, 0.4, 0.42))
	var gate := BoxMesh.new()
	gate.size = Vector3(3.4, 3.0, 0.12)
	for i in 3:
		FlightScenery._add_colored(st, gate, Vector3(-14.0 + i * 14.0, 1.5, 5.05), Color(0.42, 0.32, 0.22))
	var strip := BoxMesh.new()
	strip.size = Vector3(1.6, 0.5, 0.1)
	for i in 14:
		FlightScenery._add_colored(st, strip, Vector3(-20.0 + i * 3.1, 3.0, 5.05), Color(0.3, 0.38, 0.45))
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
