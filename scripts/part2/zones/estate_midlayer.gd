extends RefCounted
# The estate behind the Central Committee had a gap in depth (Rich 2026-11-25: "málo objektů/detailů"): the panel blocks stand at z -13..-21 and
# the backdrop rows start at z -40, so between and over the blocks only far window grids showed. This middle layer (z -24..-38) fills it the way a
# real estate looks behind its first row: a back street with lamps and parked cars, the boiler house with its tall banded chimney, a two-storey
# nursery school with a fenced garden, a single-storey shopping centre, a row of lock-up garages, and lines of trees. Batched: one solid, one glow
# mesh per 40 m; only the cars are props. No colliders, nothing near the hero's lane.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const ASPHALT := Color("5d6066")
const KERB := Color("a7a59c")
const BRICK := Color("8a4c3c")
const PANEL := Color("c9c3b2")
const PANEL_DARK := Color("a8a293")
const ROOF := Color("5b5d61")
const TRUNK := Color("5a4634")
const GLASS := Color("3d4852")
const LIT := Color("e2b874")
const STREET_Z := -26.5

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	var a := x0 - 10.0
	while a < x1 + 10.0:
		var b := a + 40.0
		var d := Batch.new(int(a) * 13 + 5)
		var g := Batch.new(int(a) * 13 + 6)
		_street(d, g, a, b)
		d.commit(k.root, "EstateMid%d" % int(a))
		g.commit(k.root, "EstateMidGlow%d" % int(a), "glow")
		a = b
	var d2 := Batch.new(9101)
	var g2 := Batch.new(9102)
	_boiler_house(d2, g2, 1046.0, -34.0)
	_nursery(d2, g2, 1087.0, -33.5)
	_shopping(d2, g2, 1126.0, -32.0)
	_garages(d2, 1152.0, -36.0)
	d2.commit(k.root, "EstateMidBuildings")
	g2.commit(k.root, "EstateMidBuildingsGlow", "glow")
	_cars(k)
	_trees(k, x0, x1)

# The back street: asphalt, kerbs, a pavement on the near side, lamp posts every 14 m with a warm head.
static func _street(d: Batch, g: Batch, a: float, b: float) -> void:
	var mid := (a + b) * 0.5
	var len := b - a
	d.box(Vector3(mid, 0.02, STREET_Z), Vector3(len, 0.03, 5.0), ASPHALT)
	d.box(Vector3(mid, 0.08, STREET_Z + 2.6), Vector3(len, 0.14, 0.25), KERB)
	d.box(Vector3(mid, 0.06, STREET_Z + 3.6), Vector3(len, 0.09, 1.8), Color("9c9a92"))
	d.box(Vector3(mid, 0.08, STREET_Z - 2.6), Vector3(len, 0.14, 0.25), KERB)
	var x := a + 3.0
	while x < b:
		d.box(Vector3(x, 0.035, STREET_Z), Vector3(1.6, 0.01, 0.14), Color("d6d2c4"))      # the dashed centre line
		x += 3.6
	x = a + 6.0
	while x < b:
		var lz := STREET_Z + 3.2
		d.frustum(Vector3(x, 0, lz), 0.09, 0.06, 6.5, Color("4a4f55"), 6)
		d.box(Vector3(x, 6.45, lz - 0.6), Vector3(0.08, 0.08, 1.3), Color("4a4f55"))
		g.box(Vector3(x, 6.35, lz - 1.2), Vector3(0.55, 0.16, 0.3), LIT)
		x += 14.0

# Lines of trees along both sides of the back street, skipping the buildings: the Tripo oak instanced in one MultiMesh (Rich: the faceted
# low-poly crowns stood out), with a few Tripo pines as props for variety.
static func _trees(k: Part2Kit, x0: float, x1: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9103
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	var pines := 0
	var x := x0 - 8.0 + rng.randf_range(1.0, 4.0)
	while x < x1 + 8.0:
		for side in [STREET_Z + 5.2, STREET_Z - 5.0]:
			if _in_building(x, side):
				continue
			var p := Vector3(x + rng.randf_range(-0.8, 0.8), -0.05, side + rng.randf_range(-0.6, 0.6))
			if rng.randf() < 0.18 and pines < 8:
				k.prop("pine", p, rng.randf_range(1.1, 1.5), rng.randf_range(0.0, 360.0), false, false)
				pines += 1
				continue
			var sc := rng.randf_range(5.5, 7.5)
			xf.append(Nature.xform(p, rng.randf() * TAU, sc, sc))
			tints.append([Color("ffffff"), Color("f3e6a8"), Color("d9efb0")][rng.randi() % 3])
		x += rng.randf_range(5.5, 8.0)
	Nature.scatter(k.root, "tree_oak", xf, tints, "EstateMidTrees", 0.02)

static func _in_building(x: float, z: float) -> bool:
	return z < STREET_Z - 3.0 and ((absf(x - 1046.0) < 9.0) or (absf(x - 1087.0) < 13.0) or (absf(x - 1126.0) < 10.0) or (x > 1140.0 and x < 1166.0))

# Výměníková stanice: a brick block, a lean-to, roller doors, and the tall chimney with red-and-white bands and a ladder.
static func _boiler_house(d: Batch, g: Batch, x: float, z: float) -> void:
	d.box(Vector3(x, 3.5, z), Vector3(14.0, 7.0, 7.0), BRICK)
	d.box(Vector3(x, 7.15, z), Vector3(14.4, 0.3, 7.4), ROOF)
	d.box(Vector3(x + 9.0, 2.2, z + 0.5), Vector3(4.0, 4.4, 6.0), Color("9a5a48"))
	d.roof(Vector3(x + 9.0, 4.4, z + 0.5), Vector3(4.2, 0.8, 6.2), ROOF)
	for i in 5:      # tall slit windows, every other one lit
		var wx := x - 5.6 + i * 2.8
		d.box(Vector3(wx, 4.2, z + 3.52), Vector3(1.0, 3.2, 0.06), GLASS)
		if i % 2 == 0:
			g.box(Vector3(wx, 4.6, z + 3.55), Vector3(0.8, 1.2, 0.03), LIT)
	d.box(Vector3(x - 3.0, 1.6, z + 3.55), Vector3(3.2, 3.2, 0.08), Color("6a6f73"))      # roller door
	for r in 8:
		d.box(Vector3(x - 3.0, 0.2 + r * 0.4, z + 3.6), Vector3(3.2, 0.04, 0.04), Color("575c60"))
	var cx := x + 5.0
	var cz := z - 2.0
	d.frustum(Vector3(cx, 7.0, cz), 1.2, 0.75, 30.0, Color("a35a46"), 10)
	for bnd in 3:      # warning bands near the top
		d.frustum(Vector3(cx, 30.0 + bnd * 2.0, cz), 0.84 - bnd * 0.03, 0.8 - bnd * 0.03, 1.0, Color("e8e4d8") if bnd % 2 == 0 else Color("c03a2e"), 10)
	for r in 24:
		d.box(Vector3(cx, 8.0 + r * 1.2, cz + 1.05), Vector3(0.5, 0.05, 0.05), Color("3a3d40"))
	d.box(Vector3(cx, 36.4, cz), Vector3(1.9, 0.2, 1.9), Color("3a3d40"))

# A two-storey nursery school: ribbon windows, a coloured stripe under the eaves, an entrance canopy, a fenced garden with a sandpit and a slide.
static func _nursery(d: Batch, g: Batch, x: float, z: float) -> void:
	d.box(Vector3(x, 3.4, z), Vector3(24.0, 6.8, 8.0), PANEL)
	d.box(Vector3(x, 6.95, z), Vector3(24.4, 0.3, 8.4), ROOF)
	d.box(Vector3(x, 6.4, z + 4.02), Vector3(24.0, 0.5, 0.05), Color("d9873a"))      # the orange band of every 70s nursery
	for fl in 2:
		d.box(Vector3(x, 1.9 + fl * 3.0, z + 4.03), Vector3(22.0, 1.4, 0.05), GLASS)
		for i in 12:
			d.box(Vector3(x - 11.0 + i * 2.0, 1.9 + fl * 3.0, z + 4.07), Vector3(0.1, 1.4, 0.05), PANEL_DARK)
			if (i + fl) % 3 == 0:
				g.box(Vector3(x - 10.0 + i * 2.0, 1.95 + fl * 3.0, z + 4.06), Vector3(1.7, 1.1, 0.03), LIT)
	d.box(Vector3(x - 8.0, 1.2, z + 4.6), Vector3(3.0, 2.4, 1.2), PANEL_DARK)
	d.box(Vector3(x - 8.0, 2.5, z + 5.0), Vector3(3.6, 0.18, 2.2), ROOF)
	var gz := z + 6.5      # the garden in front, toward the back street
	d.box(Vector3(x + 4.0, 0.02, gz), Vector3(16.0, 0.03, 3.6), Color("6d8f52"))
	for i in 17:
		d.box(Vector3(x - 4.0 + i * 1.0, 0.55, gz + 1.8), Vector3(0.05, 1.1, 0.05), Color("3d6a8a"))
	d.box(Vector3(x + 4.0, 1.05, gz + 1.8), Vector3(16.0, 0.05, 0.05), Color("3d6a8a"))
	d.box(Vector3(x + 1.0, 0.12, gz), Vector3(2.4, 0.24, 2.0), Color("d8c690"))      # sandpit
	d.box(Vector3(x + 7.0, 1.0, gz - 0.3), Vector3(0.6, 2.0, 0.6), Color("c03a2e"))      # slide tower
	d.box(Vector3(x + 8.4, 0.95, gz - 0.3), Vector3(2.6, 0.08, 0.6), Color("e0b23a"), 0.0, Basis(Vector3.BACK, -0.6))

# A single-storey shopping centre: a glass front with a lit shop, a canopy, a sign band, bins and a delivery ramp.
static func _shopping(d: Batch, g: Batch, x: float, z: float) -> void:
	d.box(Vector3(x, 2.2, z), Vector3(18.0, 4.4, 9.0), PANEL_DARK)
	d.box(Vector3(x, 4.55, z), Vector3(18.6, 0.3, 9.6), ROOF)
	d.box(Vector3(x, 3.75, z + 4.55), Vector3(18.0, 0.9, 0.08), Color("2c5a8a"))      # sign band
	d.box(Vector3(x - 4.0, 3.75, z + 4.6), Vector3(6.0, 0.5, 0.04), Color("f2efe6"))      # "NÁKUPNÍ STŘEDISKO" lettering strip
	d.box(Vector3(x, 1.5, z + 4.55), Vector3(16.0, 2.6, 0.05), GLASS)
	for i in 9:
		d.box(Vector3(x - 8.0 + i * 2.0, 1.5, z + 4.6), Vector3(0.1, 2.6, 0.05), Color("6a6f73"))
	g.box(Vector3(x - 3.0, 1.5, z + 4.58), Vector3(9.5, 2.2, 0.03), LIT)
	d.box(Vector3(x, 3.0, z + 5.6), Vector3(18.0, 0.15, 2.0), ROOF)
	for px in [-8.5, -3.0, 3.0, 8.5]:
		d.box(Vector3(x + px, 1.5, z + 6.5), Vector3(0.15, 3.0, 0.15), Color("6a6f73"))
	for i in 3:
		d.frustum(Vector3(x + 6.5 + i * 0.9, 0, z + 6.0), 0.35, 0.35, 1.1, Color("4a6a50"), 8)

# Lock-up garages in a row: concrete walls, coloured doors, a flat roof with a drip edge.
static func _garages(d: Batch, x: float, z: float) -> void:
	var doors := [Color("4a6a8a"), Color("7a5a3a"), Color("3f6a4f"), Color("8a4a3a"), Color("6a6f73"), Color("3f4f6a")]
	d.box(Vector3(x, 1.25, z), Vector3(24.0, 2.5, 6.0), Color("b3ad9d"))
	d.box(Vector3(x, 2.6, z), Vector3(24.4, 0.2, 6.4), ROOF)
	for i in 8:
		d.box(Vector3(x - 10.5 + i * 3.0, 1.05, z + 3.02), Vector3(2.4, 2.1, 0.05), doors[i % doors.size()])
		d.box(Vector3(x - 10.5 + i * 3.0, 2.3, z + 3.04), Vector3(2.6, 0.12, 0.08), Color("8e8a7e"))

# A few cars parked along the back street (Tripo cars, tinted like the estate lots).
static func _cars(k: Part2Kit) -> void:
	var spots := [[1052.0, 0], [1060.0, 2], [1079.0, 1], [1101.0, 3], [1117.0, 4], [1139.0, 5]]
	var models := ["car_teal", "car_wartburg", "car_pink", "car_teal", "car_wartburg", "car_teal"]
	for i in spots.size():
		var car := k.prop(models[i], Vector3(float(spots[i][0]), 0.0, STREET_Z + 1.4), 1.0, 180.0 if i % 2 else 0.0, false, false)
		if car:
			Level._tint_car_static(car, Level.CAR_TINTS[int(spots[i][1]) % Level.CAR_TINTS.size()])
