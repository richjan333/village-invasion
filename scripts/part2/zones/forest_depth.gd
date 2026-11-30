extends RefCounted
# Layered night forest behind (and a few silhouettes in front of) the route: dense trunk rows at
# several distances, a misty far treeline, low fog cards and moonlight shafts between the trunks.
# Every 30 m stretch is one solid batch per layer + one haze + one ray batch (vertex colours,
# no lights, no colliders); nothing new stands in the z = -3 .. +8 combat strip.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const FAR_TREE := [Color("1b2c2a"), Color("203430"), Color("182826")]
const MID_TREE := [Color("24392f"), Color("2b4234"), Color("203328")]
const BARK := [Color("4a433a"), Color("3d3832"), Color("564d41"), Color("332f2b")]
const FERN := [Color("3e6b49"), Color("4c7a50"), Color("335a3f")]
const BUSH := [Color("2e4a37"), Color("38573f"), Color("294233")]
const FOG := Color(0.46, 0.58, 0.66)
const MOON := Color(0.50, 0.62, 0.80)
# Clear spots near the lane: Hajny, the shelter, the milk van.
const KEEP_CLEAR := [Vector2(1668, 9), Vector2(1708, 7), Vector2(1600, 4.5), Vector2(1646, 15), Vector2(1690, 10)]      # + Vraní paseka (CrowClearing): the lodge and the crosses

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	for chunk in int(ceil((x1 - x0) / 30.0)):
		var a := x0 + chunk * 30.0
		var b := minf(a + 30.0, x1)
		var root := Node3D.new()
		root.name = "ForestDepth%d" % chunk
		k.root.add_child(root)
		var d := Batch.new(5100 + chunk)
		_far(d, a, b)
		_mid(d, a, b)
		d.commit(root, "Trees")
		_air(root, a, b, 5300 + chunk)

# The forest grows from a low edge (lem) instead of starting as a black wall at the zone border.
static func _edge(x: float) -> float:
	return clampf(minf(x - 1548.0, 1728.0 - x) / 26.0, 0.3, 1.0)

static func _clear(x: float, z: float) -> bool:
	if absf(x - 1640.0) < 4.0 and z > -18.0 and z < -9.0:
		return false      # the ranger stand (route_details) keeps its own space
	if z < -12.0:
		return true
	for c in KEEP_CLEAR:
		if absf(x - c.x) < c.y:
			return false
	return true

static func spruce(d: Batch, p: Vector3, h: float, crown: Color, bark: Color) -> void:
	d.frustum(p, h * 0.025, h * 0.012, h * 0.35, bark, 5, Vector3.UP, false)
	var tiers := 4
	for t in tiers:
		var f := float(t) / tiers
		var r := h * (0.24 - f * 0.17) * d.rng.randf_range(0.85, 1.1)
		d.frustum(p + Vector3(0, h * (0.18 + f * 0.58), 0), r, 0.0, h * 0.34, crown.darkened(f * 0.12 - 0.05), 7)

static func trunk(d: Batch, p: Vector3, r: float, h: float, col: Color, lean := 0.0) -> void:
	var axis := Vector3(lean, 1, 0).normalized()
	d.frustum(p, r * 1.25, r * 0.7, h, col, 6, axis, false)
	# Root flare: three short wedges hold the trunk on the ground.
	for i in 3:
		var yaw := d.rng.randf() * TAU
		var dir := Vector3(cos(yaw), 0, sin(yaw))
		d.box(p + dir * r * 1.2 + Vector3(0, 0.12, 0), Vector3(r * 1.6, 0.24, r * 0.7), col.darkened(0.1), -rad_to_deg(yaw))

static func _far(d: Batch, a: float, b: float) -> void:
	var mid := (a + b) * 0.5
	d.box(Vector3(mid, -0.03, -66), Vector3(b - a + 0.2, 0.04, 64), Color("15241f"))
	# Three staggered rows of spruce silhouettes; the fog turns them bluer with distance.
	for row in 3:
		var z := -40.0 - row * 14.0
		var x := a + d.rng.randf_range(0, 2.5)
		while x < b:
			var h := (d.rng.randf_range(16, 25) + row * 2.0) * _edge(x - row * 8.0)
			spruce(d, Vector3(x, 0, z + d.rng.randf_range(-5, 5)), h, FAR_TREE[d.rng.randi() % 3], BARK[3])
			x += d.rng.randf_range(2.2, 3.6)
	# Bare trunks between them make the dark band read as deep forest, not a wall.
	for i in 14:
		var x := d.rng.randf_range(a, b)
		trunk(d, Vector3(x, 0, d.rng.randf_range(-36, -48)), d.rng.randf_range(0.25, 0.42), 24 * _edge(x), BARK[d.rng.randi() % 4])

static func _mid(d: Batch, a: float, b: float) -> void:
	# Dense trunk rows between the existing tree models (z -9 .. -34), taller than the frame.
	for i in 34:
		var x := d.rng.randf_range(a, b)
		var z := d.rng.randf_range(-9.5, -34)
		if not _clear(x, z):
			continue
		var r := d.rng.randf_range(0.17, 0.42)
		if _edge(x) < 0.6:
			continue
		trunk(d, Vector3(x, 0, z), r, d.rng.randf_range(16, 26) * _edge(x), BARK[d.rng.randi() % 4], d.rng.randf_range(-0.04, 0.04))
	for i in 13:
		var x := d.rng.randf_range(a, b)
		var z := d.rng.randf_range(-11, -30)
		if _clear(x, z):
			spruce(d, Vector3(x, 0, z), d.rng.randf_range(12, 20) * _edge(x), MID_TREE[d.rng.randi() % 3], BARK[1])
	# Young spruce, ferns and bushes fill the floor behind the verge (all below 1.4 m near the lane).
	for i in 22:
		var x := d.rng.randf_range(a, b)
		var z := d.rng.randf_range(-4.6, -16)
		if not _clear(x, z):
			continue
		match i % 4:
			0: spruce(d, Vector3(x, 0, z - 2), d.rng.randf_range(2.2, 4.0), MID_TREE[i % 3], BARK[0])
			1: fern(d, Vector3(x, 0, z), d.rng.randf_range(0.8, 1.2))
			2: bush(d, Vector3(x, 0, z), d.rng.randf_range(0.7, 1.1))
			3: fern(d, Vector3(x, 0, z), d.rng.randf_range(0.6, 0.9))
	# Fallen trunks lying in depth (diagonal to the camera = perspective cue).
	for i in 2:
		var x := d.rng.randf_range(a + 3, b - 3)
		var z := d.rng.randf_range(-9, -15)
		if _clear(x, z):
			fallen_log(d, Vector3(x, 0, z), d.rng.randf_range(4, 7), d.rng.randf_range(20, 70) * (1 if i else -1))

static func _air(root: Node3D, a: float, b: float, seed_value: int) -> void:
	var haze := Batch.new(seed_value)
	# Low fog cards: dense at the ground, gone by 2–4 m; staggered so their ends never line up.
	for z in [-5.5, -12.0, -21.0, -31.0, -46.0]:
		var off := haze.rng.randf_range(-6, 6)
		var h := 1.8 + absf(z) * 0.06
		haze.card(a - 8 + off, b + 8 + off, 0.0, h, z, Color(FOG, 0.16 + absf(z) * 0.002), Color(FOG, 0.0))
	haze.commit(root, "GroundFog", "haze")
	var rays := Batch.new(seed_value + 77)
	# Moonlight from the upper left falls between the trunks as slanted pale shafts.
	for i in 3:
		var x := rays.rng.randf_range(a, b)
		var z := rays.rng.randf_range(-9, -26)
		var w := rays.rng.randf_range(1.6, 3.2)
		rays.card(x, x + w * 1.4, 0.0, 17.0, z, Color(MOON, 0.0), Color(MOON, 0.15), 6.5)
		rays.patch(Vector3(x + 6.5 + w * 0.5, 0.04, z), Vector2(w * 1.3, 1.4), Color(MOON, 0.09), 8)
	# Moonlit spots on the floor in front of the lane as well.
	for i in 3:
		rays.patch(Vector3(rays.rng.randf_range(a, b), 0.05, rays.rng.randf_range(3.5, 9)), Vector2(rays.rng.randf_range(1.2, 2.4), rays.rng.randf_range(0.6, 1.1)), Color(MOON, 0.07), 9)
	rays.commit(root, "MoonRays", "shaft")

static func fern(d: Batch, p: Vector3, s: float) -> void:
	var col: Color = FERN[d.rng.randi() % 3]
	var fronds := d.rng.randi_range(6, 9)
	for f in fronds:
		var yaw := TAU * f / fronds + d.rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(yaw), 0, sin(yaw))
		var side := Vector3(-dir.z, 0, dir.x)
		var length := s * d.rng.randf_range(0.75, 1.15)
		var base := p + Vector3(0, 0.05, 0)
		var midp := p + dir * length * 0.5 + Vector3(0, length * 0.55, 0)
		var tip := p + dir * length + Vector3(0, length * 0.22, 0)
		var w := length * 0.16
		var c := col.lightened(d.rng.randf_range(-0.05, 0.1))
		d.leaf(base, midp + side * w, midp - side * w, c)
		d.leaf(midp + side * w, tip, midp - side * w, c.lightened(0.06))

static func bush(d: Batch, p: Vector3, s: float) -> void:
	var col: Color = BUSH[d.rng.randi() % 3]
	for i in 3:
		var o := Vector3(d.rng.randf_range(-0.5, 0.5) * s, 0, d.rng.randf_range(-0.3, 0.3) * s)
		var r := s * d.rng.randf_range(0.45, 0.7)
		d.blob(p + o + Vector3(0, r * 0.75, 0), Vector3(r, r * 0.8, r), col.lightened(i * 0.04), 10, 0.2, 4)

static func stone(d: Batch, p: Vector3, s: float) -> void:
	d.blob(p + Vector3(0, s * 0.3, 0), Vector3(s, s * 0.55, s * 0.8), Color("5d6967").lerp(Color("6f7a72"), d.rng.randf()), 9, 0.28, 4)
	d.patch(p + Vector3(0.1, s * 0.82, 0), Vector2(s * 0.55, s * 0.45), Color("47684a"), 6)

static func stump(d: Batch, p: Vector3, r: float) -> void:
	d.frustum(p, r * 1.1, r, r * 1.1, BARK[2], 7, Vector3.UP, true, Color("9a8766"))
	for i in 4:
		var yaw := TAU * i / 4 + d.rng.randf_range(-0.4, 0.4)
		var dir := Vector3(cos(yaw), 0, sin(yaw))
		d.frustum(p + dir * r * 0.8, r * 0.35, r * 0.08, r * 1.3, BARK[2].darkened(0.1), 4, (dir + Vector3(0, -0.15, 0)).normalized(), false)

static func fallen_log(d: Batch, p: Vector3, length: float, yaw: float) -> void:
	var dir := Vector3(cos(deg_to_rad(yaw)), 0, -sin(deg_to_rad(yaw)))
	var r := d.rng.randf_range(0.28, 0.45)
	var start := p - dir * length * 0.5 + Vector3(0, r, 0)
	d.frustum(start, r, r * 0.85, length, BARK[d.rng.randi() % 3], 7, dir, true, Color("9c8864"))
	# Moss along the top and two snapped branch stubs.
	d.box(p + Vector3(0, r * 1.85, 0), Vector3(length * 0.6, 0.06, r * 0.9), Color("3e5f42"), yaw)
	for t in [-0.2, 0.25]:
		d.frustum(p + dir * length * t + Vector3(0, r * 1.3, 0), 0.07, 0.03, 0.8, BARK[0], 4, Vector3(0.3, 1, 0.2).normalized(), false)
