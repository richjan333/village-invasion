extends RefCounted
# Dressing for the farm: things a real yard is full of. Everything is static, batched per section and kept out of the walking lane
# (z = 0) and the firing plane; low foreground clutter stays under 0.45 m. Pure decoration, no colliders.
const CONCRETE := Color("89928a")
const WOOD := Color("6d5640")
const WOOD_DARK := Color("463a2f")
const RUST := Color("715048")
const STEEL := Color("9aa6a6")
const STRAW := Color("b9a15f")
const DARK := Color("2b3841")
const GRASS := Color("3f5a3c")

static func build(k: Part2Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	for i in 6:
		var root := Node3D.new()
		root.name = "JzdDressing%d" % i
		k.root.add_child(root)
		var d := Part2Kit.new(root)
		var a := 1730.0 + i * 36.0
		var b := a + 36.0
		_clutter(d, rng, a, b)
		_weeds(d, rng, a, b)
		_power_line(d, a, b)
		_stains(k, rng, a, b)
		_lane_wear(d, rng, a, b)
		_front_clutter(d, rng, a, b)
		Art.merge_static(root, [])
		(root.get_node("Merged") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hut_dressing(k)
	_water_tank(k, 1905.0)
	_hose_and_barrels(k)

# --- rear-of-lane clutter ---------------------------------------------------------------------------------------------
static func _clutter(d: Part2Kit, rng: RandomNumberGenerator, a: float, b: float) -> void:
	var junk := ["junk_barrow", "junk_bucket", "junk_tire", "junk_planks", "junk_ladder", "junk_beam"]
	for j in 3:
		var x := rng.randf_range(a + 2.0, b - 2.0)
		var kind: String = junk[rng.randi() % junk.size()]
		d.prop(kind, Vector3(x, 0, rng.randf_range(-4.8, -3.2)), rng.randf_range(0.85, 1.1), rng.randf_range(0, 360), false, false)
	for j in 2:
		_firewood(d, rng.randf_range(a + 3.0, b - 3.0), rng.randf_range(-12.5, -8.6))
	for j in 2:
		_pallets(d, rng.randf_range(a + 3.0, b - 3.0), rng.randf_range(-11.5, -9.0), rng.randi_range(1, 3))

# --- the lane and the strip in front of it: wheel ruts, patched asphalt, drain grates, puddles, and the odds and ends that lie by a farm road ----------
static func _lane_wear(d: Part2Kit, rng: RandomNumberGenerator, a: float, b: float) -> void:
	for rut in [-1.7, 0.2]:      # two tractor ruts along the lane
		d.box(Vector3((a + b) * 0.5, 0.115, rut), Vector3(b - a, 0.012, 0.45), Color("3c4244"))
	for i in 12:      # patched asphalt in clearly different greys
		var x := rng.randf_range(a + 2.0, b - 2.0)
		d.box(Vector3(x, 0.118, rng.randf_range(-2.8, 1.3)), Vector3(rng.randf_range(1.2, 3.0), 0.012, rng.randf_range(0.7, 1.6)), Color("9aa09a") if i % 2 else Color("4a504d"))
	for i in 2:      # drain grates and a manhole
		var x := rng.randf_range(a + 3.0, b - 3.0)
		d.box(Vector3(x, 0.122, 2.0), Vector3(0.9, 0.012, 0.35), Color("2b3033"))
		for j in 4:
			d.box(Vector3(x - 0.33 + j * 0.22, 0.13, 2.0), Vector3(0.05, 0.01, 0.31), Color("6d6f6c"))
	d.cyl(Vector3(rng.randf_range(a + 4.0, b - 4.0), 0.125, -1.1), 0.42, 0.02, Color("4a4f4b"), false)      # manhole cover
	for i in 3:      # mud and leaf litter at the edges
		d.ground_haze(Vector3(rng.randf_range(a, b), 0.07, rng.randf_range(1.9, 3.1)), Vector2(rng.randf_range(1.4, 3.0), rng.randf_range(0.5, 0.9)), Color(0.18, 0.14, 0.09, 0.3))

static func _front_clutter(d: Part2Kit, rng: RandomNumberGenerator, a: float, b: float) -> void:
	var things := ["crate_small", "junk_bucket", "junk_tire", "barrel", "hay", "junk_planks", "crate", "junk_bike"]
	for i in 5:      # lower than 0.45 m is the rule for the foreground, so the models are scaled down a little
		var kind: String = things[rng.randi() % things.size()]
		d.prop(kind, Vector3(rng.randf_range(a + 1.5, b - 1.5), 0, rng.randf_range(3.2, 4.8)), rng.randf_range(0.7, 0.9), rng.randf_range(0, 360), false, false)
	for i in 3:      # a few stones and cut stumps
		var x := rng.randf_range(a + 1.5, b - 1.5)
		d.cyl(Vector3(x, 0.14, rng.randf_range(3.6, 5.4)), 0.2, 0.28, WOOD_DARK, false)
		d.box(Vector3(x + 0.3, 0.09, rng.randf_range(3.6, 5.4)), Vector3(0.38, 0.2, 0.3), CONCRETE).rotation_degrees.y = rng.randf_range(0, 90)

static func _firewood(d: Part2Kit, x: float, z: float) -> void:
	for row in 4:
		for col in 6 - row:
			d.cyl(Vector3(x + col * 0.3 + row * 0.15, 0.17 + row * 0.26, z), 0.14, 1.1, WOOD if (col + row) % 2 else WOOD_DARK, false).rotation_degrees.x = 90
	d.box(Vector3(x + 0.7, 1.3, z), Vector3(2.1, 0.05, 1.3), RUST)
	for dx in [-0.2, 1.6]:
		d.box(Vector3(x + dx, 0.6, z - 0.5), Vector3(0.1, 1.2, 0.1), WOOD_DARK)

static func _pallets(d: Part2Kit, x: float, z: float, h: int) -> void:
	for lvl in h:
		var y := lvl * 0.19
		for s in [-0.55, 0, 0.55]:
			d.box(Vector3(x, y + 0.05, z + s), Vector3(1.2, 0.06, 0.16), WOOD)
		for s in [-0.45, 0.45]:
			d.box(Vector3(x + s, y + 0.12, z), Vector3(0.1, 0.07, 1.25), WOOD_DARK)
		d.box(Vector3(x, y + 0.17, z), Vector3(1.2, 0.03, 1.25), WOOD)

# Weeds, thistles and straw drifts along the verge and in the apron (below 0.45 m, outside the lane).
static func _weeds(d: Part2Kit, rng: RandomNumberGenerator, a: float, b: float) -> void:
	for i in 22:
		var x := rng.randf_range(a, b)
		var z := rng.randf_range(6.9, 8.5) if i % 3 else rng.randf_range(-6.2, -4.2)
		var h := rng.randf_range(0.18, 0.42)
		for blade in 4:
			var bl := d.box(Vector3(x + rng.randf_range(-0.12, 0.12), h * 0.5, z + rng.randf_range(-0.12, 0.12)), Vector3(0.035, h, 0.035), GRASS.lightened(rng.randf_range(0.0, 0.25)))
			bl.rotation_degrees = Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-18, 18))
	for i in 14:
		var x := rng.randf_range(a, b)
		var z := rng.randf_range(2.8, 7.4)
		var s := d.box(Vector3(x, 0.07, z), Vector3(rng.randf_range(0.5, 1.2), 0.03, 0.05), STRAW)
		s.rotation_degrees.y = rng.randf_range(0, 180)

# Wooden poles with a sagging three-wire line behind the buildings: reads as a farm on the horizon.
static func _power_line(d: Part2Kit, a: float, b: float) -> void:
	var z := -24.0
	for x in [a + 12.0, a + 36.0]:
		d.cyl(Vector3(x, 4.2, z), 0.14, 8.4, WOOD_DARK, false)
		d.box(Vector3(x, 7.9, z), Vector3(0.12, 0.12, 2.2), WOOD_DARK)
		d.box(Vector3(x, 7.4, z), Vector3(0.1, 0.1, 1.6), WOOD_DARK)
	var x0 := a + 12.0
	var x1 := a + 36.0
	for offset in [-0.9, 0.0, 0.9]:
		_wire(d, Vector3(x0, 8.0, z + offset), Vector3(x1, 8.0, z + offset), 0.9)
	_wire(d, Vector3(x0, 7.5, z - 0.7), Vector3(x1, 7.5, z - 0.7), 0.7)

static func _wire(d: Part2Kit, p0: Vector3, p1: Vector3, sag: float) -> void:
	var segs := 9
	var prev := p0
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var next := p0.lerp(p1, t)
		next.y -= sag * 4.0 * t * (1.0 - t)
		var mid := (prev + next) * 0.5
		var len := prev.distance_to(next)
		var w := d.box(mid, Vector3(len, 0.03, 0.03), Color("14181c"))
		w.rotation.z = atan2(next.y - prev.y, next.x - prev.x)
		prev = next

# --- hand-placed dressing ------------------------------------------------------------------------------------------------
static func _hut_dressing(k: Part2Kit) -> void:
	var root := Node3D.new()
	root.name = "JzdHutDressing"
	k.root.add_child(root)
	var d := Part2Kit.new(root)
	# Milk churns by the hatch, one tipped over and a trickle dried on the concrete.
	for i in 4:
		_churn(d, 1819.0 + i * 0.62, -1.9 - (i % 2) * 0.35, i == 3)
	d.box(Vector3(1820.4, 0.048, -1.0), Vector3(1.5, 0.012, 0.5), Color("d8dccf"))   # spilt milk
	# Crates of empty bottles and a notice board with a bulletin.
	for i in 3:
		d.box(Vector3(1812.4, 0.21 + i * 0.22, -1.4), Vector3(0.62, 0.2, 0.42), WOOD if i % 2 else WOOD_DARK)
	for dx in [-0.18, 0.0, 0.18]:
		d.cyl(Vector3(1812.4 + dx, 0.82, -1.4), 0.05, 0.28, Color("8ea88a"), false)
	d.box(Vector3(1809.2, 1.5, -2.9), Vector3(1.2, 0.9, 0.05), WOOD_DARK)
	d.box(Vector3(1809.2, 1.5, -2.87), Vector3(1.08, 0.78, 0.02), Color("c9c1a2"))
	for i in 4:
		d.box(Vector3(1808.8 + (i % 2) * 0.45, 1.7 - (i / 2) * 0.35, -2.85), Vector3(0.34, 0.26, 0.01), Color("e9e2c8") if i != 1 else Color("c9524a"))
	for x in [1808.5, 1809.9]:
		d.box(Vector3(x, 0.75, -2.95), Vector3(0.09, 1.5, 0.09), WOOD_DARK)
	Art.merge_static(root, [])
	(root.get_node("Merged") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _churn(d: Part2Kit, x: float, z: float, tipped: bool) -> void:
	var body := d.cyl(Vector3(x, 0.4 if not tipped else 0.2, z), 0.2, 0.7, STEEL, false, Color.BLACK, 0.0, true)
	var lid := d.cyl(Vector3(x, 0.8 if not tipped else 0.2, z), 0.14, 0.12, STEEL.darkened(0.2), false)
	d.cyl(Vector3(x, 0.66 if not tipped else 0.2, z), 0.22, 0.05, STEEL.darkened(0.3), false)
	if tipped:
		body.rotation_degrees.z = 90
		body.position.x -= 0.05
		lid.position = Vector3(x + 0.45, 0.2, z)
		lid.rotation_degrees.z = 90

static func _water_tank(k: Part2Kit, x: float) -> void:
	var root := Node3D.new()
	root.name = "JzdWaterTank"
	k.root.add_child(root)
	var d := Part2Kit.new(root)
	var z := -14.0
	for dx in [-1.5, 1.5]:
		for dz in [-1.5, 1.5]:
			d.cyl(Vector3(x + dx, 2.2, z + dz), 0.11, 4.4, DARK, false)
	for y in [1.0, 3.0]:
		d.box(Vector3(x, y, z - 1.5), Vector3(3.2, 0.08, 0.08), DARK)
		d.box(Vector3(x, y, z + 1.5), Vector3(3.2, 0.08, 0.08), DARK)
	d.cyl(Vector3(x, 5.4, z), 2.1, 2.0, Color("5d7a77"), false)
	d.cyl(Vector3(x, 6.5, z), 2.2, 0.15, DARK, false)
	var dome := d.cyl(Vector3(x, 6.85, z), 1.3, 0.6, Color("5d7a77"), false)
	(dome.mesh as CylinderMesh).top_radius = 0.2
	for y in [4.7, 5.4, 6.1]:
		d.cyl(Vector3(x, y, z), 2.14, 0.08, DARK, false)
	d.box(Vector3(x + 2.3, 2.6, z + 1.5), Vector3(0.1, 5.2, 0.1), Color("6b6f6e"))   # downpipe
	d.label("VODA / 40 m³", Vector3(x, 5.5, z + 2.12), 64, 0.006, Color("c9d9d0"), Color("223838"))
	Art.merge_static(root, [])
	(root.get_node("Merged") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _hose_and_barrels(k: Part2Kit) -> void:
	var root := Node3D.new()
	root.name = "JzdBarrels"
	k.root.add_child(root)
	var d := Part2Kit.new(root)
	for x in [1768.0, 1855.0, 1926.0]:
		d.prop("barrel", Vector3(x, 0, -1.7), 1.0, 0, false, false)
		d.prop("barrel", Vector3(x + 0.8, 0, -2.0), 1.0, 40, false, false)
		# A coiled green hose beside them.
		for i in 3:
			var c := d.cyl(Vector3(x + 1.9, 0.04 + i * 0.07, -1.8), 0.34 - i * 0.03, 0.07, Color("3c6a4a"), false)
			c.rotation_degrees.y = i * 20
	Art.merge_static(root, [])
	(root.get_node("Merged") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Oil stains and wet patches on the apron: soft dark ellipses (outside the batch: transparent surfaces need their own bounds).
static func _stains(k: Part2Kit, rng: RandomNumberGenerator, a: float, b: float) -> void:
	for i in 5:
		var x := rng.randf_range(a + 2.0, b - 2.0)
		var z := rng.randf_range(2.6, 6.8) if i % 2 else rng.randf_range(-3.0, 1.9)
		k.ground_haze(Vector3(x, 0.078, z), Vector2(rng.randf_range(1.2, 3.2), rng.randf_range(0.7, 1.6)), Color(0.05, 0.06, 0.08, rng.randf_range(0.18, 0.3)))
