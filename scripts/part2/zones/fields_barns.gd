extends RefCounted
# Farm buildings of the longer fields (docs/pole_stodoly): a hay shed, a timber barn, a timber cottage and the hall for the combine harvester.
# Dimensions and details come from docs/pole_stodoly/hermes_reserse_stodol.md (hay shed 8-12 x 10-16 m, barn 8-12 x 12-20 m, hall for a combine
# with a 4.5-5 m high gate). Everything is built from Batch primitives (vertex colours, textured by colour in batch_detail.gdshader): one building
# is ONE mesh, so the whole stretch costs a handful of draw calls whatever the number of boards. Coordinates: x along the route, y up, z depth
# (the camera sits at +z, the hero lane is z = 0, the buildings stand behind it at z -9 .. -22 with their fronts towards the camera).

const Batch = preload("res://scripts/part2/zones/depth_batch.gd")

const WOOD := [Color("9a7a52"), Color("8c6e4a"), Color("a88a68"), Color("7e6444"), Color("b49a78")]
const GREY_WOOD := [Color("8b8478"), Color("7d776b"), Color("948d80"), Color("857a69")]
const DARK_WOOD := Color("4a3a2a")
const STONE := [Color("8d8b82"), Color("7e7c73"), Color("9a978b"), Color("6f6d65")]
const INSIDE := Color("1f1a16")
const IRON := Color("3b3a3c")
const RUST := Color("8a4f33")
const TIN := [Color("8f9890"), Color("7f8a84"), Color("98a099"), Color("86837a")]
const TILE := [Color("9a5a44"), Color("8c4e3a"), Color("a66650"), Color("7e4636")]
const HAY := [Color("c9ad5c"), Color("b99a4a"), Color("d6bb6a"), Color("a88b3f")]
const MUD := Color("5d4a35")
const PUDDLE := Color("6f8691")

static func build(parent: Node3D, plan: Array) -> void:
	# plan: [[kind, x, z], ...] - kinds "shed", "barn", "cottage", "hall"
	var d := Batch.new(5151)
	var g := Batch.new(5152)      # lit windows and lamps (unshaded)
	for p in plan:
		match String(p[0]):
			"shed": hay_shed(d, float(p[1]), float(p[2]))
			"barn": barn(d, g, float(p[1]), float(p[2]))
			"cottage": cottage(d, g, float(p[1]), float(p[2]))
			"hall": hall(d, g, float(p[1]), float(p[2]), parent)
			"stacks": stacks(d, float(p[1]), float(p[2]))
			"fence": fence(d, float(p[1]), float(p[3]), float(p[2]))      # [kind, x0, z, x1]
			"foreground": foreground(d, float(p[1]), float(p[3]))      # [kind, x0, z (unused), x1]
			"pen": pen(d, float(p[1]), float(p[2]), float(p[3]))      # [kind, x0, z of the front rail, x1]
			"pyramid": pyramid(d, float(p[1]), float(p[2]))
			"lean_to": lean_to(d, float(p[1]), float(p[2]))
			"cover_bales": cover_bales(d, float(p[1]), float(p[2]))
			"cover_cart": cover_cart(d, float(p[1]), float(p[2]))
			"cover_pallets": cover_pallets(d, float(p[1]), float(p[2]))
	var root := Node3D.new()
	root.name = "FarmBuildings"
	parent.add_child(root)
	d.commit(root, "FarmSolid", "solid")
	g.commit(root, "FarmGlow", "glow")

# ---------------------------------------------------------------- shared pieces

static func _pick(d: Batch, arr: Array) -> Color:
	var c: Color = arr[d.rng.randi() % arr.size()]
	return c.lightened(d.rng.randf_range(-0.05, 0.07))

# A wall of vertical boards from x0 to x1, y0 to y1, front face at z. The boards differ in width, length, colour and sit a little proud of a dark backing.
static func boards(d: Batch, x0: float, x1: float, y0: float, y1: float, z: float, cols: Array, w := 0.3) -> void:
	d.box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z - 0.06), Vector3(x1 - x0, y1 - y0, 0.06), DARK_WOOD)
	var x := x0
	while x < x1 - 0.02:
		var pw := minf(w + d.rng.randf_range(-0.05, 0.09), x1 - x)
		var cut := d.rng.randf_range(0.0, 0.12) if d.rng.randf() < 0.3 else 0.0
		d.box(Vector3(x + pw * 0.5, (y0 + y1) * 0.5 - cut * 0.5, z), Vector3(pw - 0.035, y1 - y0 - cut, 0.07 + d.rng.randf() * 0.03), _pick(d, cols))
		x += pw
	# two bracing rails, one at about a third and one at two thirds of the height
	for t in [0.28, 0.7]:
		d.box(Vector3((x0 + x1) * 0.5, lerpf(y0, y1, t), z + 0.07), Vector3(x1 - x0, 0.12, 0.06), _pick(d, cols).darkened(0.12))

# Boards under a gable: every board is as tall as the roof is at its x.
static func gable_boards(d: Batch, cx: float, half: float, y0: float, rise: float, z: float, cols: Array) -> void:
	var x := cx - half
	d.tri(Vector3(cx - half, y0, z - 0.06), Vector3(cx + half, y0, z - 0.06), Vector3(cx, y0 + rise, z - 0.06), DARK_WOOD, Vector3(cx, y0 + rise * 0.3, z - 2.0))
	while x < cx + half - 0.02:
		var pw := minf(0.3 + d.rng.randf_range(-0.04, 0.07), cx + half - x)
		var mid := x + pw * 0.5
		var h := rise * (1.0 - absf(mid - cx) / half) - 0.05
		if h > 0.1:
			d.box(Vector3(mid, y0 + h * 0.5, z), Vector3(pw - 0.035, h, 0.07), _pick(d, cols))
		x += pw

# Corrugated sheet metal as vertical strips (alternating shades, rusty streaks).
static func tin(d: Batch, x0: float, x1: float, y0: float, y1: float, z: float, cols: Array, strip := 0.2) -> void:
	d.box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z - 0.05), Vector3(x1 - x0, y1 - y0, 0.05), Color("5b5a55"))
	var x := x0
	var i := 0
	while x < x1 - 0.01:
		var sw := minf(strip, x1 - x)
		var c: Color = (cols[d.rng.randi() % cols.size()] as Color).lightened(0.05 if i % 2 == 0 else -0.04)
		d.box(Vector3(x + sw * 0.5, (y0 + y1) * 0.5, z + (0.03 if i % 2 == 0 else 0.0)), Vector3(sw - 0.012, y1 - y0, 0.05), c)
		if d.rng.randf() < 0.16:      # a rust streak running down from a screw
			var sl := d.rng.randf_range(0.5, 1.8)
			d.box(Vector3(x + sw * 0.5, y1 - sl * 0.5 - d.rng.randf_range(0.0, 0.6), z + 0.06), Vector3(sw * 0.45, sl, 0.02), RUST.lerp(c, 0.25))
		x += sw
		i += 1

# Stone plinth: a row of irregular stones.
static func plinth(d: Batch, x0: float, x1: float, z: float, h := 0.55) -> void:
	var x := x0
	while x < x1 - 0.05:
		var sw := minf(d.rng.randf_range(0.45, 0.9), x1 - x)
		var sh := h * d.rng.randf_range(0.8, 1.15)
		d.box(Vector3(x + sw * 0.5, sh * 0.5, z + 0.04), Vector3(sw - 0.04, sh, 0.5), _pick(d, STONE), d.rng.randf_range(-3, 3))
		x += sw

# Roof panel sloping down towards +x (side = 1) or -x (side = -1), `len` along the slope, `depth` along z, corrugation strips on top.
static func roof_panel(d: Batch, eave: Vector3, pitch_deg: float, side: int, length: float, depth: float, cols: Array, tiles := false) -> void:
	var tilt := Basis(Vector3(0, 0, 1), deg_to_rad(-pitch_deg * side))
	var half := length * 0.5
	var mid := eave + tilt * Vector3(-half * side, 0, 0)      # the eave is the low end, the ridge `length` up the slope
	d.box(mid, Vector3(length, 0.1, depth), _pick(d, cols).darkened(0.18), 0.0, tilt)
	var step := 0.3 if not tiles else 0.22
	var z := -depth * 0.5 + step * 0.5
	var i := 0
	while z < depth * 0.5:
		var c := _pick(d, cols)
		if i % 2 == 1:
			c = c.darkened(0.07)
		d.box(mid + Vector3(0, 0, z) + tilt * Vector3(0, 0.07, 0), Vector3(length - d.rng.randf_range(0.0, 0.25), 0.05, step - 0.025), c, 0.0, tilt)
		z += step
		i += 1

static func puddle(d: Batch, x: float, z: float, r: float) -> void:
	d.patch(Vector3(x, 0.03, z), Vector2(r, r * 0.55), PUDDLE)

static func mud(d: Batch, x: float, z: float, r: float) -> void:
	d.patch(Vector3(x, 0.025, z), Vector2(r, r * 0.6), MUD.lerp(Color("7d6a4a"), d.rng.randf()))

# Weeds along a wall foot.
static func weeds(d: Batch, x0: float, x1: float, z: float, n: int) -> void:
	for i in n:
		var x := d.rng.randf_range(x0, x1)
		var h := d.rng.randf_range(0.35, 0.9)
		var c := Color("6f8f3f").lerp(Color("a2a355"), d.rng.randf())
		for b in 3:
			d.frustum(Vector3(x + d.rng.randf_range(-0.12, 0.12), 0, z + d.rng.randf_range(-0.12, 0.12)), 0.05, 0.0, h * d.rng.randf_range(0.7, 1.2), c, 3, Vector3(d.rng.randf_range(-0.35, 0.35), 1, d.rng.randf_range(-0.2, 0.2)).normalized(), false)

# A cart / tractor wheel standing on its edge (axis along z).
static func wheel(d: Batch, c: Vector3, r: float, w: float, col: Color) -> void:
	d.frustum(Vector3(c.x, c.y, c.z - w * 0.5), r, r, w, col, 10, Vector3(0, 0, 1))
	d.frustum(Vector3(c.x, c.y, c.z - w * 0.5 - 0.01), r * 0.42, r * 0.42, w + 0.04, col.lightened(0.22), 8, Vector3(0, 0, 1))

# Hay/straw bale lying in a stack.
static func bale(d: Batch, p: Vector3, yaw := 0.0) -> void:
	var c := _pick(d, HAY)
	d.box(p + Vector3(0, 0.3, 0), Vector3(1.25, 0.6, 0.65), c, yaw)
	for k in [-0.3, 0.3]:
		d.box(p + Vector3(0, 0.3, 0) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(k * 1.0, 0, 0), Vector3(0.05, 0.62, 0.68), Color("8a4a2a"), yaw)

static func pitchfork(d: Batch, x: float, z: float, lean := 0.2) -> void:
	var tilt := Basis(Vector3(0, 0, 1), -lean)
	d.box(Vector3(x, 0.85, z), Vector3(0.05, 1.7, 0.05), Color("8a6c46"), 0.0, tilt)
	var tip := Vector3(x, 0, z) + tilt * Vector3(0, 1.7, 0)
	for k in [-0.1, 0.0, 0.1]:
		d.box(tip + Vector3(k, 0.18, 0), Vector3(0.022, 0.4, 0.022), IRON, 0.0, tilt)
	d.box(tip + Vector3(0, 0.0, 0), Vector3(0.3, 0.03, 0.03), IRON, 0.0, tilt)

static func barrel(d: Batch, x: float, z: float, col: Color, h := 0.9) -> void:
	d.frustum(Vector3(x, 0, z), 0.32, 0.32, h, col, 8)
	for y in [0.2, 0.65]:
		d.frustum(Vector3(x, y * h, z), 0.335, 0.335, 0.05, col.darkened(0.3), 8, Vector3.UP, false)

static func crate(d: Batch, x: float, y: float, z: float, s: float, yaw := 0.0) -> void:
	d.box(Vector3(x, y + s * 0.5, z), Vector3(s, s, s * 0.85), _pick(d, WOOD), yaw)
	for k in [-0.38, 0.38]:
		d.box(Vector3(x, y + s * 0.5 + k * s, z + s * 0.43), Vector3(s * 1.02, 0.07 * s, 0.02), DARK_WOOD, yaw)

static func tyre(d: Batch, x: float, y: float, z: float, r := 0.45, flat := false) -> void:
	if flat:
		d.frustum(Vector3(x, y, z), r, r, 0.26, Color("2a2a2c"), 9)
		d.frustum(Vector3(x, y + 0.26, z), r * 0.5, r * 0.5, 0.01, Color("171717"), 7, Vector3.UP, false)
	else:
		d.frustum(Vector3(x, y + r, z - 0.13), r, r, 0.26, Color("2a2a2c"), 9, Vector3(0, 0, 1))

static func sack(d: Batch, x: float, z: float, col := Color("b9aa80")) -> void:
	d.blob(Vector3(x, 0.32, z), Vector3(0.3, 0.34, 0.24), col, 6, 0.1)

static func logs(d: Batch, x0: float, x1: float, z: float, rows: int) -> void:
	for r in rows:
		var x := x0 + (0.14 if r % 2 else 0.0)
		while x < x1:
			d.frustum(Vector3(x, 0.16 + r * 0.27, z), 0.14, 0.14, 0.38, _pick(d, WOOD).darkened(0.1), 6, Vector3(0, 0, 1))
			x += 0.3

# ---------------------------------------------------------------- hay shed (open timber shelter)

static func hay_shed(d: Batch, cx: float, zc: float) -> void:
	var w := 12.0
	var dep := 7.0
	var zf := zc + dep * 0.5
	var zb := zc - dep * 0.5
	var h_front := 3.5
	var h_back := 4.6
	# concrete footings + posts, two rows of six
	for row in 2:
		var z := zf if row == 0 else zb
		var ph := h_front if row == 0 else h_back
		for i in 6:
			var x := cx - w * 0.5 + 0.4 + i * (w - 0.8) / 5.0
			d.box(Vector3(x, 0.14, z), Vector3(0.55, 0.28, 0.55), Color("8d8b84"))
			d.box(Vector3(x, 0.28 + (ph - 0.28) * 0.5, z), Vector3(0.3, ph - 0.28, 0.3), _pick(d, GREY_WOOD).darkened(0.05))
		# eaves beam
		d.box(Vector3(cx, ph + 0.12, z), Vector3(w + 0.2, 0.26, 0.28), _pick(d, GREY_WOOD).darkened(0.12))
	# diagonal braces on the front row
	for i in [0, 2, 3, 5]:
		var x: float = cx - w * 0.5 + 0.4 + float(i) * (w - 0.8) / 5.0
		var dir := 1.0 if i < 3 else -1.0
		d.box(Vector3(x + dir * 0.55, h_front - 0.55, zf), Vector3(0.14, 1.25, 0.14), _pick(d, GREY_WOOD), 0.0, Basis(Vector3(0, 0, 1), dir * 0.9))
	# single-pitch roof falling to the front: rafters, battens, then rusty corrugated sheet
	var pitch := atan2(h_back - h_front, dep)
	var rl := dep / cos(pitch) + 0.9
	var rb := Basis(Vector3(1, 0, 0), pitch)
	for i in 9:
		var x := cx - w * 0.5 + 0.2 + i * (w - 0.4) / 8.0
		d.box(Vector3(x, (h_front + h_back) * 0.5 + 0.32, zc - 0.15), Vector3(0.1, 0.16, rl), _pick(d, GREY_WOOD), 0.0, rb)
	var z0 := -rl * 0.5
	var i2 := 0
	var sx := cx - w * 0.5 - 0.5
	while sx < cx + w * 0.5 + 0.45:
		var sw := 0.82
		var c: Color = (TIN[d.rng.randi() % TIN.size()] as Color)
		if d.rng.randf() < 0.3:
			c = RUST.lerp(c, 0.45)
		d.box(Vector3(sx + sw * 0.5, (h_front + h_back) * 0.5 + 0.47, zc - 0.15), Vector3(sw - 0.03, 0.05, rl), c, 0.0, rb)
		for r in 4:      # corrugation ribs
			d.box(Vector3(sx + 0.1 + r * 0.2, (h_front + h_back) * 0.5 + 0.51, zc - 0.15), Vector3(0.05, 0.03, rl - 0.02), c.darkened(0.12), 0.0, rb)
		sx += sw
		i2 += 1
	# gutter and downpipe at the front
	d.box(Vector3(cx, h_front - 0.02, zf + 0.46), Vector3(w + 0.4, 0.1, 0.14), Color("6d7370"))
	d.box(Vector3(cx + w * 0.5 - 0.1, h_front * 0.5, zf + 0.46), Vector3(0.08, h_front, 0.08), Color("6d7370"))
	# back wall of boards (the shed is open towards the front and the left side)
	boards(d, cx - w * 0.5, cx + w * 0.5, 0.0, h_back, zb - 0.2, GREY_WOOD, 0.34)
	# right side wall, half height
	d.box(Vector3(cx + w * 0.5, 1.2, zc), Vector3(0.12, 2.4, dep), _pick(d, GREY_WOOD))
	# the hay: a stepped stack with an overhanging, slumped top, tied with straw ropes, and loose bales in front
	var hx0 := cx - 4.6
	for layer in 5:
		var lw := 8.8 - layer * 1.25 + d.rng.randf_range(-0.3, 0.3)
		var ly := 0.45 + layer * 0.62
		for k in 3:
			var kx := hx0 + (8.8 - lw) * 0.5 + (k + 0.5) * lw / 3.0
			d.box(Vector3(kx + d.rng.randf_range(-0.1, 0.1), ly, zc - 0.4 + d.rng.randf_range(-0.15, 0.15)), Vector3(lw / 3.0 + 0.1, 0.66, 4.2 - layer * 0.35), _pick(d, HAY), d.rng.randf_range(-2.5, 2.5))
	d.blob(Vector3(hx0 + 4.4, 3.35, zc - 0.4), Vector3(2.8, 0.5, 1.8), _pick(d, HAY).lightened(0.05), 7, 0.2)
	for i in 3:      # loose wisps hanging over the edge
		d.box(Vector3(hx0 + 0.6 + i * 3.8, 0.9, zf - 1.0), Vector3(0.6, 0.12, 0.12), _pick(d, HAY), d.rng.randf_range(-20, 20))
	bale(d, Vector3(cx + 3.6, 0, zf - 0.7), 6.0)
	bale(d, Vector3(cx + 4.8, 0, zf - 1.0), -5.0)
	bale(d, Vector3(cx + 4.2, 0.6, zf - 0.85), 3.0)
	bale(d, Vector3(cx - 5.9, 0, zf + 0.9), 82.0)
	# a ladder leaning on the stack, forks and a rake against the posts, a wheelbarrow-less barrow handle
	d.box(Vector3(hx0 + 7.8, 1.6, zf - 1.9), Vector3(0.07, 3.3, 0.06), _pick(d, WOOD), 0.0, Basis(Vector3(0, 0, 1), 0.22))
	d.box(Vector3(hx0 + 8.25, 1.6, zf - 1.9), Vector3(0.07, 3.3, 0.06), _pick(d, WOOD), 0.0, Basis(Vector3(0, 0, 1), 0.22))
	for r in 8:
		d.box(Vector3(hx0 + 7.95 + r * 0.035, 0.4 + r * 0.38, zf - 1.9), Vector3(0.5, 0.045, 0.05), _pick(d, WOOD))
	pitchfork(d, cx - 5.5, zf + 0.15, 0.18)
	pitchfork(d, cx - 5.15, zf + 0.15, 0.1)
	# feeding trough and a tarpaulin heap
	d.box(Vector3(cx + 0.6, 0.45, zf + 0.5), Vector3(3.0, 0.1, 0.55), _pick(d, WOOD))
	d.box(Vector3(cx + 0.6, 0.22, zf + 0.5), Vector3(0.1, 0.44, 0.5), DARK_WOOD)
	d.box(Vector3(cx - 0.9, 0.22, zf + 0.5), Vector3(0.1, 0.44, 0.5), DARK_WOOD)
	d.blob(Vector3(cx - 3.2, 0.3, zf - 1.7), Vector3(1.0, 0.32, 0.7), Color("3f5f78"), 6, 0.25)
	# the ground: trampled mud in front, a puddle under the eaves, straw
	mud(d, cx, zf + 1.6, 4.5)
	puddle(d, cx + 1.8, zf + 1.1, 1.2)
	for i in 14:
		d.box(Vector3(cx + d.rng.randf_range(-6, 6), 0.04, zf + d.rng.randf_range(0.2, 2.6)), Vector3(d.rng.randf_range(0.3, 0.7), 0.03, 0.05), _pick(d, HAY), d.rng.randf_range(0, 180))
	weeds(d, cx - 6.4, cx + 6.4, zf + 0.5, 9)

# ---------------------------------------------------------------- timber barn (gable to the front)

static func barn(d: Batch, g: Batch, cx: float, zc: float) -> void:
	var w := 10.0
	var dep := 14.0
	var zf := zc + dep * 0.5
	var wall_h := 4.1
	var pitch := 34.0
	var rise := (w * 0.5) * tan(deg_to_rad(pitch))
	plinth(d, cx - w * 0.5, cx + w * 0.5, zf)
	# front wall with a wide gate in the middle
	var gate_w := 3.8
	var gate_h := 3.3
	boards(d, cx - w * 0.5, cx - gate_w * 0.5, 0.5, wall_h, zf, WOOD)
	boards(d, cx + gate_w * 0.5, cx + w * 0.5, 0.5, wall_h, zf, WOOD)
	boards(d, cx - gate_w * 0.5, cx + gate_w * 0.5, 0.5 + gate_h, wall_h, zf, WOOD)
	# the opening: dark interior, one leaf pushed aside showing a bit of hay and a cart inside
	d.box(Vector3(cx, 0.5 + gate_h * 0.5, zf - 3.6), Vector3(gate_w, gate_h, 0.1), Color("2b241d"))
	d.box(Vector3(cx, 0.52, zf - 1.8), Vector3(gate_w, 0.04, 3.6), Color("5a4a38"))
	for k in [-1.0, 1.0]:
		d.box(Vector3(cx + k * (gate_w * 0.5 - 0.04), 0.5 + gate_h * 0.5, zf - 1.8), Vector3(0.08, gate_h, 3.6), Color("3a3027"))
	d.box(Vector3(cx - 0.9, 0.9, zf - 1.8), Vector3(1.6, 0.8, 1.2), _pick(d, HAY))
	wheel(d, Vector3(cx + 0.9, 0.55, zf - 1.7), 0.55, 0.12, DARK_WOOD)
	d.box(Vector3(cx + 0.9, 0.75, zf - 2.6), Vector3(1.8, 0.1, 1.9), _pick(d, WOOD))
	# sliding leaves: one closed on the right, one pushed halfway, each with a Z brace and iron straps
	for leaf in 2:
		var lx := cx - gate_w * 0.25 if leaf == 0 else cx + gate_w * 0.25
		var lz := zf + (0.2 if leaf == 0 else 0.06)
		var lw := gate_w * 0.5
		if leaf == 0:
			lx -= 0.9      # pushed to the left over the wall
		boards(d, lx - lw * 0.5, lx + lw * 0.5, 0.5, 0.5 + gate_h, lz + 0.05, WOOD, 0.26)
		d.box(Vector3(lx, 0.5 + gate_h * 0.5, lz + 0.18), Vector3(0.12, 3.9, 0.07), _pick(d, WOOD).darkened(0.15), 0.0, Basis(Vector3(0, 0, 1), 0.7 if leaf == 0 else -0.7))
		for sy in [0.9, 3.0]:
			d.box(Vector3(lx, sy, lz + 0.2), Vector3(lw, 0.1, 0.04), IRON)
		d.box(Vector3(lx + (lw * 0.4 if leaf == 1 else -lw * 0.4), 1.6, lz + 0.22), Vector3(0.05, 0.4, 0.06), IRON)
	# the track the leaves hang on
	d.box(Vector3(cx - 0.4, 0.5 + gate_h + 0.18, zf + 0.34), Vector3(gate_w + 3.4, 0.09, 0.1), IRON)
	for i in 5:
		d.box(Vector3(cx - gate_w * 0.5 - 1.1 + i * 1.5, 0.5 + gate_h + 0.12, zf + 0.34), Vector3(0.07, 0.24, 0.07), IRON)
	# gable with a loft hatch and a hoist beam
	gable_boards(d, cx, w * 0.5, wall_h, rise, zf, GREY_WOOD)
	d.box(Vector3(cx, wall_h + 1.55, zf + 0.06), Vector3(1.0, 1.25, 0.06), INSIDE)
	d.box(Vector3(cx, wall_h + 2.2, zf + 0.12), Vector3(1.3, 0.12, 0.1), DARK_WOOD)
	d.box(Vector3(cx, wall_h + 0.92, zf + 0.12), Vector3(1.3, 0.12, 0.1), DARK_WOOD)
	d.box(Vector3(cx + 0.55, wall_h + 1.55, zf + 0.12), Vector3(0.08, 1.25, 0.1), DARK_WOOD)
	d.box(Vector3(cx, wall_h + rise - 0.2, zf + 0.7), Vector3(0.14, 0.14, 1.4), DARK_WOOD)      # the hoist beam under the ridge
	d.box(Vector3(cx, wall_h + rise - 0.6, zf + 1.3), Vector3(0.03, 0.8, 0.03), IRON)
	d.frustum(Vector3(cx, wall_h + rise - 0.05, zf + 1.0), 0.14, 0.14, 0.05, IRON, 8, Vector3(0, 0, 1))
	# roof: two corrugated / tiled slopes with an overhang and a ridge cap, a gutter at each eave
	var ov := 0.5
	var slope_len := (w * 0.5 + ov) / cos(deg_to_rad(pitch))
	for side in [-1, 1]:
		var eave := Vector3(cx + side * (w * 0.5 + ov), wall_h - ov * tan(deg_to_rad(pitch)), zc)
		roof_panel(d, eave, pitch, side, slope_len, dep + 1.0, TILE, true)
		d.box(Vector3(cx + side * (w * 0.5 + ov), wall_h - 0.05, zc), Vector3(0.1, 0.1, dep + 1.0), Color("62696a"))
	d.box(Vector3(cx, wall_h + rise + 0.08, zc), Vector3(0.45, 0.12, dep + 1.0), TILE[2])
	# side walls (visible at a slant): horizontal boards on the left
	for side in [-1, 1]:
		d.box(Vector3(cx + side * (w * 0.5 + 0.02), wall_h * 0.5, zc), Vector3(0.08, wall_h, dep), _pick(d, WOOD).darkened(0.1))
		for r in 8:
			d.box(Vector3(cx + side * (w * 0.5 + 0.07), 0.5 + r * 0.45, zc), Vector3(0.04, 0.4, dep - 0.1), _pick(d, GREY_WOOD))
	# yard: cart, well, woodpile, tools, barrels, sacks, tyres, puddle
	_cart(d, cx + w * 0.5 + 2.2, zf + 1.1)
	_well(d, cx - w * 0.5 - 2.6, zf + 1.0)
	logs(d, cx - w * 0.5 - 0.1 - 2.4, cx - w * 0.5 - 0.1, zf + 0.25, 4)
	pitchfork(d, cx - gate_w * 0.5 - 0.5, zf + 0.5, 0.22)
	barrel(d, cx + w * 0.5 - 0.5, zf + 0.7, Color("5d7a8a"))
	barrel(d, cx + w * 0.5 - 1.1, zf + 0.5, Color("8a5238"), 0.8)
	sack(d, cx + gate_w * 0.5 + 0.5, zf + 0.7)
	sack(d, cx + gate_w * 0.5 + 0.95, zf + 0.5, Color("c3b58a"))
	crate(d, cx - w * 0.5 + 0.7, 0.0, zf + 0.6, 0.55, 12.0)
	tyre(d, cx - 1.2, 0.0, zf + 1.8, 0.45, true)
	tyre(d, cx - 1.0, 0.26, zf + 1.85, 0.45, true)
	mud(d, cx, zf + 2.2, 4.6)
	puddle(d, cx - 2.2, zf + 2.0, 1.4)
	for i in 3:      # wheel ruts leading to the gate
		d.box(Vector3(cx - 0.8 + i * 0.7, 0.03, zf + 2.6), Vector3(0.12, 0.03, 4.0), Color("4a3b28"))
	weeds(d, cx - w * 0.5 - 0.5, cx + w * 0.5 + 0.5, zf + 0.35, 12)
	# a window to the stable on the right wall and a lantern by the gate
	d.box(Vector3(cx + 3.6, 2.4, zf + 0.06), Vector3(0.8, 0.7, 0.05), INSIDE)
	d.box(Vector3(cx + 3.6, 2.4, zf + 0.1), Vector3(0.9, 0.06, 0.06), DARK_WOOD)
	d.box(Vector3(cx + 3.6, 2.4, zf + 0.1), Vector3(0.06, 0.8, 0.06), DARK_WOOD)
	g.box(Vector3(cx + gate_w * 0.5 + 0.35, 3.0, zf + 0.35), Vector3(0.16, 0.22, 0.16), Color("ffc879"))
	d.box(Vector3(cx + gate_w * 0.5 + 0.35, 3.18, zf + 0.35), Vector3(0.22, 0.04, 0.22), IRON)

static func _cart(d: Batch, x: float, z: float) -> void:
	d.box(Vector3(x, 0.8, z), Vector3(2.6, 0.12, 1.2), _pick(d, WOOD))
	for k in [-1.0, 1.0]:
		d.box(Vector3(x, 1.0, z + k * 0.6), Vector3(2.6, 0.45, 0.07), _pick(d, WOOD).darkened(0.08))
		d.box(Vector3(x + k * 1.3, 1.0, z), Vector3(0.07, 0.45, 1.2), _pick(d, WOOD).darkened(0.08))
	wheel(d, Vector3(x - 0.7, 0.5, z + 0.7), 0.5, 0.08, DARK_WOOD)
	wheel(d, Vector3(x + 0.7, 0.5, z + 0.7), 0.5, 0.08, DARK_WOOD)
	d.box(Vector3(x + 2.0, 0.6, z), Vector3(1.4, 0.06, 0.06), _pick(d, WOOD), 0.0, Basis(Vector3(0, 0, 1), 0.28))      # the shaft
	d.box(Vector3(x + 0.1, 1.2, z), Vector3(1.3, 0.35, 0.8), _pick(d, HAY))

static func _well(d: Batch, x: float, z: float) -> void:
	d.frustum(Vector3(x, 0, z), 0.8, 0.8, 0.9, _pick(d, STONE), 9)
	d.frustum(Vector3(x, 0.9, z), 0.85, 0.85, 0.08, Color("5f5c55"), 9, Vector3.UP, false)
	for k in [-1.0, 1.0]:
		d.box(Vector3(x + k * 0.8, 1.5, z), Vector3(0.12, 1.5, 0.12), DARK_WOOD)
	d.box(Vector3(x, 2.35, z), Vector3(1.9, 0.12, 0.12), DARK_WOOD)
	d.roof(Vector3(x, 2.4, z), Vector3(2.2, 0.55, 1.5), Color("7e4636"))
	d.frustum(Vector3(x + 0.0, 1.35, z + 0.25), 0.06, 0.06, 0.9, Color("6a5236"), 5, Vector3(1, 0, 0))      # the windlass
	d.box(Vector3(x + 0.45, 1.05, z + 0.1), Vector3(0.28, 0.3, 0.28), Color("6b6a66"))      # the bucket

# ---------------------------------------------------------------- timber cottage

static func cottage(d: Batch, g: Batch, cx: float, zc: float) -> void:
	var w := 8.0
	var dep := 6.0
	var zf := zc + dep * 0.5
	var wall_h := 2.9
	var pitch := 36.0
	plinth(d, cx - w * 0.5, cx + w * 0.5, zf, 0.45)
	boards(d, cx - w * 0.5, cx + w * 0.5, 0.45, wall_h, zf, GREY_WOOD, 0.26)
	# door left of centre, two windows with shutters, a bench between
	var door_x := cx - 1.2
	d.box(Vector3(door_x, 1.15, zf + 0.06), Vector3(1.0, 1.9, 0.09), _pick(d, WOOD).darkened(0.25))
	for i in 4:
		d.box(Vector3(door_x - 0.36 + i * 0.24, 1.15, zf + 0.115), Vector3(0.03, 1.8, 0.03), DARK_WOOD)
	d.box(Vector3(door_x + 0.35, 1.1, zf + 0.15), Vector3(0.05, 0.12, 0.05), IRON)
	d.box(Vector3(door_x, 0.5, zf + 0.35), Vector3(1.3, 0.12, 0.7), Color("a3a095"))      # the stone step
	for wx in [cx - 3.0, cx + 1.6, cx + 3.0]:
		_window(d, g, wx, 1.55, zf, 0.9, 1.0, wx == cx + 1.6)
	d.box(Vector3(cx + 2.3, 0.45, zf + 0.5), Vector3(1.9, 0.07, 0.4), _pick(d, WOOD))      # bench
	for k in [-0.8, 0.8]:
		d.box(Vector3(cx + 2.3 + k, 0.22, zf + 0.5), Vector3(0.08, 0.44, 0.34), DARK_WOOD)
	gable_boards(d, cx, w * 0.5, wall_h, (w * 0.5) * tan(deg_to_rad(pitch)), zf, GREY_WOOD)
	d.box(Vector3(cx, wall_h + 0.8, zf + 0.07), Vector3(0.55, 0.55, 0.05), INSIDE)
	var ov := 0.45
	var slope_len := (w * 0.5 + ov) / cos(deg_to_rad(pitch))
	for side in [-1, 1]:
		var eave := Vector3(cx + side * (w * 0.5 + ov), wall_h - ov * tan(deg_to_rad(pitch)), zc)
		roof_panel(d, eave, pitch, side, slope_len, dep + 0.9, TILE, true)
	var rise := (w * 0.5) * tan(deg_to_rad(pitch))
	d.box(Vector3(cx, wall_h + rise + 0.08, zc), Vector3(0.4, 0.12, dep + 0.9), TILE[2])
	for side in [-1, 1]:
		d.box(Vector3(cx + side * (w * 0.5 + 0.02), wall_h * 0.5, zc), Vector3(0.08, wall_h, dep), _pick(d, GREY_WOOD).darkened(0.1))
	# brick chimney with a cap, a thin smoke-less pipe, a lightning-free antenna
	d.box(Vector3(cx + 1.9, wall_h + rise * 0.8, zc - 0.8), Vector3(0.7, 2.0, 0.7), Color("9a5a44"))
	d.box(Vector3(cx + 1.9, wall_h + rise * 0.8 + 1.05, zc - 0.8), Vector3(0.85, 0.12, 0.85), Color("6d6a64"))
	# lean-to for the wood with a plank roof and a stack of logs, a chopping block with an axe
	d.box(Vector3(cx + w * 0.5 + 1.5, 1.2, zf - 1.5), Vector3(0.14, 2.4, 0.14), DARK_WOOD)
	d.box(Vector3(cx + w * 0.5 + 1.5, 1.2, zf - 3.3), Vector3(0.14, 2.4, 0.14), DARK_WOOD)
	d.box(Vector3(cx + w * 0.5 + 0.7, 2.55, zf - 2.4), Vector3(2.2, 0.1, 2.2), _pick(d, GREY_WOOD), 0.0, Basis(Vector3(0, 0, 1), -0.12))
	logs(d, cx + w * 0.5 + 0.2, cx + w * 0.5 + 1.8, zf - 2.4, 5)
	d.frustum(Vector3(cx + w * 0.5 + 2.6, 0, zf + 0.4), 0.28, 0.28, 0.5, _pick(d, WOOD), 7)
	d.box(Vector3(cx + w * 0.5 + 2.62, 0.52, zf + 0.4), Vector3(0.06, 0.3, 0.05), Color("6a5236"), 0.0, Basis(Vector3(1, 0, 0), 0.25))
	# rain barrel under the corner, a hoe and a watering can by the door, a washing line
	barrel(d, cx - w * 0.5 - 0.1, zf - 0.4, Color("6b7f6d"), 0.95)
	d.box(Vector3(cx - w * 0.5 - 0.1, 1.0, zf - 0.4), Vector3(0.7, 0.05, 0.7), Color("2e4a5c"))
	pitchfork(d, door_x + 0.9, zf + 0.12, 0.12)
	d.frustum(Vector3(door_x - 1.0, 0, zf + 0.5), 0.14, 0.12, 0.28, Color("3e6a78"), 6)
	for k in [-1.0, 1.0]:
		d.box(Vector3(cx + k * 4.4, 1.5, zf + 1.6), Vector3(0.06, 3.0, 0.06), DARK_WOOD)
	d.box(Vector3(cx, 2.8, zf + 1.6), Vector3(8.8, 0.012, 0.012), Color("c5c0b2"))
	for i in 3:
		d.box(Vector3(cx - 2.0 + i * 1.5, 2.3, zf + 1.6), Vector3(0.5, 0.9, 0.03), [Color("d8cfc0"), Color("b66a5a"), Color("7f9bb5")][i])
	mud(d, door_x, zf + 1.4, 2.8)
	puddle(d, cx + 3.2, zf + 1.4, 0.9)
	weeds(d, cx - w * 0.5 - 0.4, cx + w * 0.5 + 0.4, zf + 0.3, 10)
	# flower pots in the windows are not worth a draw call: two bright sunflower-like discs by the bench
	for k in 2:
		d.frustum(Vector3(cx + 3.9 + k * 0.3, 0, zf + 0.9), 0.025, 0.02, 1.3 + k * 0.2, Color("6f8f3f"), 3)
		d.frustum(Vector3(cx + 3.9 + k * 0.3, 1.3 + k * 0.2, zf + 0.9), 0.16, 0.14, 0.04, Color("e3b53a"), 8, Vector3(0, 0.2, 1).normalized(), true, Color("5a3a1a"))

static func _window(d: Batch, g: Batch, x: float, y: float, z: float, w: float, h: float, lit: bool) -> void:
	d.box(Vector3(x, y, z + 0.05), Vector3(w + 0.2, h + 0.2, 0.06), Color("e6e0d0"))      # frame
	var pane := Color("ffcf86") if lit else Color("34454f")
	if lit:
		g.box(Vector3(x, y, z + 0.1), Vector3(w, h, 0.03), pane.darkened(0.15))
	else:
		d.box(Vector3(x, y, z + 0.09), Vector3(w, h, 0.03), pane)
	d.box(Vector3(x, y, z + 0.13), Vector3(0.05, h, 0.04), Color("e6e0d0"))
	d.box(Vector3(x, y, z + 0.13), Vector3(w, 0.05, 0.04), Color("e6e0d0"))
	for k in [-1.0, 1.0]:      # shutters, one hanging crooked
		var tilt := 0.0 if k < 0.0 else 0.0
		d.box(Vector3(x + k * (w * 0.5 + 0.25), y, z + 0.1), Vector3(0.42, h + 0.2, 0.05), Color("5a7b6d").lerp(Color("7a5a3a"), 0.35), 0.0, Basis(Vector3(0, 0, 1), tilt))
		for s in 4:
			d.box(Vector3(x + k * (w * 0.5 + 0.25), y - h * 0.4 + s * h * 0.27, z + 0.135), Vector3(0.36, 0.03, 0.02), Color("43604f"))
	d.box(Vector3(x, y - h * 0.5 - 0.12, z + 0.16), Vector3(w + 0.35, 0.07, 0.25), Color("a8a396"))      # sill

# ---------------------------------------------------------------- hall for the combine harvester

static func hall(d: Batch, g: Batch, cx: float, zc: float, parent: Node3D) -> void:
	var w := 20.0
	var dep := 12.0
	var zf := zc + dep * 0.5
	var wall_h := 5.6
	var gate_w := 8.0
	var gate_h := 4.8
	# concrete apron and plinth
	d.box(Vector3(cx, 0.02, zf + 2.2), Vector3(w + 2.0, 0.04, 4.6), Color("8a8982"))
	d.box(Vector3(cx, 0.35, zf + 0.02), Vector3(w, 0.7, 0.16), Color("807f78"))
	# the front: sheet metal each side of the gate and above it, steel frame
	tin(d, cx - w * 0.5, cx - gate_w * 0.5, 0.7, wall_h, zf, TIN, 0.22)
	tin(d, cx + gate_w * 0.5, cx + w * 0.5, 0.7, wall_h, zf, TIN, 0.22)
	tin(d, cx - gate_w * 0.5, cx + gate_w * 0.5, gate_h, wall_h, zf, TIN, 0.22)
	for k in [-1.0, 1.0]:      # gate posts with base plates and a lintel
		d.box(Vector3(cx + k * (gate_w * 0.5 + 0.1), gate_h * 0.5 + 0.35, zf + 0.1), Vector3(0.3, gate_h, 0.28), Color("62666a"))
		d.box(Vector3(cx + k * (gate_w * 0.5 + 0.1), 0.78, zf + 0.12), Vector3(0.5, 0.08, 0.5), Color("45484b"))
	d.box(Vector3(cx, gate_h + 0.12, zf + 0.12), Vector3(gate_w + 0.7, 0.3, 0.3), Color("575b5f"))
	# columns along the front every 5 m, the gutter under the eaves, a downpipe on each corner
	for i in 5:
		var x := cx - w * 0.5 + 0.2 + i * (w - 0.4) / 4.0
		if absf(x - cx) > gate_w * 0.5 + 0.8:
			d.box(Vector3(x, (wall_h + 0.7) * 0.5, zf + 0.1), Vector3(0.22, wall_h - 0.7, 0.22), Color("676b6e"))
	d.box(Vector3(cx, wall_h - 0.1, zf + 0.35), Vector3(w + 0.8, 0.12, 0.16), Color("5c6264"))
	# a band of high windows under the eaves, a steel stiffening rail at mid height, plinth drip edge and a lamp over the person door
	for k in [-1.0, 1.0]:
		for j in 3:
			var wx: float = cx + k * (gate_w * 0.5 + 1.4 + j * 1.9)
			if absf(wx - cx) > w * 0.5 - 0.7:
				continue
			d.box(Vector3(wx, wall_h - 1.1, zf + 0.08), Vector3(1.3, 0.62, 0.06), Color("48555a"))
			d.box(Vector3(wx, wall_h - 1.1, zf + 0.12), Vector3(1.4, 0.07, 0.05), Color("575b5f"))
			d.box(Vector3(wx, wall_h - 1.1, zf + 0.12), Vector3(0.06, 0.7, 0.05), Color("575b5f"))
			d.box(Vector3(wx, wall_h - 1.5, zf + 0.12), Vector3(1.44, 0.06, 0.1), Color("5c6264"))
	for k in [-1.0, 1.0]:
		d.box(Vector3(cx + k * (gate_w * 0.5 + (w * 0.5 - gate_w * 0.5) * 0.5), 2.6, zf + 0.09), Vector3(w * 0.5 - gate_w * 0.5 - 0.5, 0.1, 0.08), Color("5c6264"))
	g.box(Vector3(cx + w * 0.5 - 2.2, 2.85, zf + 0.28), Vector3(0.2, 0.14, 0.14), Color("ffd890"))
	for k in [-1.0, 1.0]:
		d.box(Vector3(cx + k * (w * 0.5 - 0.1), wall_h * 0.5, zf + 0.3), Vector3(0.1, wall_h, 0.1), Color("5c6264"))
	# the interior: a back wall five metres in, a concrete floor, side reveals, steel tie rods and two hanging lamps, the combine standing in the middle
	var back := zf - 5.2
	d.box(Vector3(cx, 0.4 + (gate_h - 0.4) * 0.5, back), Vector3(gate_w + 0.2, gate_h - 0.4, 0.1), Color("3a342c"))
	for k in [-1.0, 1.0]:
		d.box(Vector3(cx + k * (gate_w * 0.5 - 0.05), 0.4 + (gate_h - 0.4) * 0.5, (zf + back) * 0.5), Vector3(0.1, gate_h - 0.4, zf - back), Color("4a463d"))
	d.box(Vector3(cx, 0.06, (zf + back) * 0.5), Vector3(gate_w, 0.06, zf - back), Color("6d6b63"))
	d.box(Vector3(cx, gate_h - 0.05, (zf + back) * 0.5), Vector3(gate_w, 0.1, zf - back), Color("2e2a24"))
	for k in 3:      # tie rods and a work lamp on the back wall, stacked crates and a shelf with cans
		d.box(Vector3(cx - 3.0 + k * 3.0, gate_h - 0.55, (zf + back) * 0.5), Vector3(0.08, 0.08, zf - back), Color("585a5c"))
	d.box(Vector3(cx - 3.1, 1.6, back + 0.2), Vector3(1.8, 0.07, 0.4), _pick(d, WOOD))
	d.box(Vector3(cx - 3.1, 2.3, back + 0.2), Vector3(1.8, 0.07, 0.4), _pick(d, WOOD))
	for k in 5:
		d.box(Vector3(cx - 3.7 + k * 0.32, 1.78, back + 0.25), Vector3(0.18, 0.28, 0.18), Color("a14a2f").lerp(Color("c7b03a"), 0.3 * (k % 3)))
	crate(d, cx + 3.1, 0.0, back + 0.7, 0.9, 7.0)
	crate(d, cx + 3.0, 0.9, back + 0.7, 0.7, -9.0)
	# At 0.9, the 7.5 x 5.1 x 4.65 m model fits the 8 m bay,
	# below the 4.8 m gate lintel, and within the 5.2 m interior depth.
	var combine := Part2Kit.new(parent).prop("combine", Vector3(cx - 0.4, 0.0, zf - 2.9), 0.9, 0.0, false, false)
	if combine == null:
		_combine(d, cx - 0.4, zf - 2.9)
	g.box(Vector3(cx + 2.5, gate_h - 0.7, zf - 2.6), Vector3(0.28, 0.12, 0.28), Color("ffd890"))
	g.box(Vector3(cx - 2.8, gate_h - 0.7, zf - 2.6), Vector3(0.28, 0.12, 0.28), Color("ffd890"))
	for k in [-1.0, 1.0]:
		d.box(Vector3(cx + k * 2.65, gate_h - 0.3, zf - 2.6), Vector3(0.03, 0.5, 0.03), Color("3a3a3c"))
	# a rolled-up shutter on one side and a person door on the right wall of the front
	d.box(Vector3(cx + w * 0.5 - 2.2, 1.3, zf + 0.08), Vector3(1.1, 2.0, 0.09), Color("5f6f6a"))
	d.box(Vector3(cx + w * 0.5 - 2.65, 1.3, zf + 0.15), Vector3(0.06, 0.15, 0.06), IRON)
	d.box(Vector3(cx + w * 0.5 - 2.2, 2.55, zf + 0.16), Vector3(1.3, 0.1, 0.12), Color("575b5f"))
	# low-pitch roof, ridge along x: two sheet-metal slopes, a rusty ridge and roof lights
	var pitch := 14.0
	var rise := (dep * 0.5) * tan(deg_to_rad(pitch))
	var ov := 0.6
	var rl := (dep * 0.5 + ov) / cos(deg_to_rad(pitch))
	for z_side in [1.0, -1.0]:
		var tz := Basis(Vector3(1, 0, 0), deg_to_rad(pitch * float(z_side)))
		var cz: float = zc + float(z_side) * (dep * 0.25 + ov * 0.5)
		var cy := wall_h + rise * 0.5 - (ov * 0.5) * tan(deg_to_rad(pitch)) * 0.0
		var sx := cx - w * 0.5 - 0.5
		var i := 0
		while sx < cx + w * 0.5 + 0.45:
			var sw := 1.0
			var c: Color = TIN[d.rng.randi() % TIN.size()]
			if d.rng.randf() < 0.3:
				c = RUST.lerp(c, 0.5)
			d.box(Vector3(sx + sw * 0.5, cy + 0.2 * z_side * 0.0, cz), Vector3(sw - 0.03, 0.06, rl), c, 0.0, tz)
			for r in 5:
				d.box(Vector3(sx + 0.1 + r * 0.2, cy + 0.045, cz), Vector3(0.05, 0.03, rl - 0.02), c.darkened(0.12), 0.0, tz)
			sx += sw
			i += 1
	d.box(Vector3(cx, wall_h + rise + 0.05, zc), Vector3(w + 1.2, 0.14, 0.4), RUST.lerp(Color("7a7a72"), 0.4))
	for i in 3:      # translucent roof lights on the front slope
		d.box(Vector3(cx - 5.0 + i * 5.0, wall_h + rise * 0.5 + 0.12, zc + dep * 0.25), Vector3(1.6, 0.04, 2.0), Color("9db4b5"), 0.0, Basis(Vector3(1, 0, 0), deg_to_rad(pitch)))
	# side walls
	for side in [-1, 1]:
		d.box(Vector3(cx + side * (w * 0.5 + 0.02), wall_h * 0.5, zc), Vector3(0.1, wall_h, dep), TIN[1])
	# lettering board above the gate (text added by the zone through a Label3D) and the apron's clutter
	d.box(Vector3(cx, wall_h + 0.7, zf + 0.12), Vector3(5.6, 0.9, 0.1), Color("d9cfa8"))
	d.box(Vector3(cx, wall_h + 0.7, zf + 0.08), Vector3(5.8, 1.0, 0.06), Color("4a4a48"))
	for i in 7:      # oil stains on the concrete
		d.patch(Vector3(cx + d.rng.randf_range(-4, 4), 0.045, zf + d.rng.randf_range(0.8, 3.8)), Vector2(d.rng.randf_range(0.3, 0.9), d.rng.randf_range(0.2, 0.5)), Color("3a3735"))
	puddle(d, cx + 5.5, zf + 3.2, 1.3)
	for k in 3:      # a stack of tyres, drums, jerrycans, a workbench with a vice, a toolbox
		tyre(d, cx - w * 0.5 + 1.2, 0.26 * k, zf + 1.4, 0.55, true)
	barrel(d, cx + w * 0.5 + 0.8, zf + 1.0, Color("5d6f8a"))
	barrel(d, cx + w * 0.5 + 1.5, zf + 0.7, Color("8a3f32"))
	barrel(d, cx + w * 0.5 + 1.2, zf + 1.6, Color("5d6f8a"))
	for k in 3:
		d.box(Vector3(cx + w * 0.5 - 3.1 + k * 0.4, 0.22, zf + 0.7), Vector3(0.3, 0.44, 0.16), Color("a14a2f").lerp(Color("4a5a3a"), 0.4 * k))
	d.box(Vector3(cx - w * 0.5 + 4.0, 0.9, zf + 1.1), Vector3(2.4, 0.08, 0.8), _pick(d, WOOD))
	for k in [-1.0, 1.0]:
		d.box(Vector3(cx - w * 0.5 + 4.0 + k * 1.1, 0.45, zf + 1.1), Vector3(0.08, 0.9, 0.7), DARK_WOOD)
	d.box(Vector3(cx - w * 0.5 + 4.6, 1.05, zf + 1.1), Vector3(0.22, 0.18, 0.2), IRON)
	d.box(Vector3(cx - w * 0.5 + 3.4, 1.0, zf + 1.05), Vector3(0.5, 0.18, 0.26), Color("b03a2e"))
	# the combine's cutting table lies on pallets in front of the gate on the left
	_header(d, cx - w * 0.5 - 4.5, zf + 2.3)
	weeds(d, cx - w * 0.5 - 4.0, cx + w * 0.5 + 2.0, zf + 4.6, 16)

static func _combine(d: Batch, x: float, z: float) -> void:
	var body := Color("b84f2b")
	var grey := Color("6e7272")
	# big front wheels, small rear wheels
	wheel(d, Vector3(x + 1.6, 0.95, z + 1.45), 0.95, 0.5, Color("26262a"))
	wheel(d, Vector3(x + 1.6, 0.95, z - 1.45), 0.95, 0.5, Color("26262a"))
	wheel(d, Vector3(x - 2.2, 0.6, z + 1.1), 0.6, 0.35, Color("26262a"))
	wheel(d, Vector3(x - 2.2, 0.6, z - 1.1), 0.6, 0.35, Color("26262a"))
	# body: the grain tank on top, the engine hood at the back, the feeder house in front, the cab on the left
	d.box(Vector3(x - 0.3, 1.6, z), Vector3(5.6, 1.3, 2.6), body)
	d.box(Vector3(x - 0.9, 2.6, z), Vector3(3.6, 1.0, 2.4), body.lightened(0.08))
	d.box(Vector3(x - 2.4, 2.2, z), Vector3(1.4, 0.6, 2.2), body.darkened(0.12))
	d.box(Vector3(x + 1.9, 2.5, z), Vector3(1.6, 1.6, 2.1), Color("a9b5b8"))      # cab glass
	d.box(Vector3(x + 1.9, 3.4, z), Vector3(1.8, 0.14, 2.3), grey)      # cab roof
	d.box(Vector3(x + 2.9, 1.5, z), Vector3(1.6, 0.9, 1.6), body.darkened(0.15))      # feeder house
	d.box(Vector3(x - 0.2, 3.4, z + 0.5), Vector3(0.2, 1.4, 0.2), grey, 0.0, Basis(Vector3(0, 0, 1), -0.9))      # the unloading auger folded up
	d.box(Vector3(x + 0.8, 3.0, z + 0.9), Vector3(2.6, 0.22, 0.22), grey)
	d.frustum(Vector3(x - 2.7, 2.5, z - 0.8), 0.1, 0.08, 0.9, Color("3c3c3e"), 6)      # exhaust
	d.box(Vector3(x - 0.3, 1.0, z + 1.31), Vector3(3.0, 0.5, 0.05), grey)
	d.box(Vector3(x + 0.8, 0.7, z), Vector3(0.12, 0.7, 0.12), grey)

static func _header(d: Batch, x: float, z: float) -> void:
	# the cutting table: a long low box with the reel on top and teeth in front, sitting on two pallets
	d.box(Vector3(x, 0.15, z), Vector3(4.4, 0.12, 1.4), _pick(d, WOOD))
	d.box(Vector3(x, 0.65, z), Vector3(4.2, 0.55, 1.1), Color("a5492a"))
	d.box(Vector3(x, 0.95, z - 0.1), Vector3(4.2, 0.1, 0.9), Color("8f3f25"))
	d.frustum(Vector3(x - 2.1, 1.3, z), 0.38, 0.38, 4.2, Color("b05a30"), 8, Vector3(1, 0, 0), false)
	for i in 14:
		d.box(Vector3(x - 2.0 + i * 0.31, 0.55, z + 0.6), Vector3(0.07, 0.08, 0.35), Color("7a7a78"))

# ---------------------------------------------------------------- hay stacks in the yard (three conical stacks, a hay wagon, a loose heap)

static func stacks(d: Batch, cx: float, zc: float) -> void:
	for i in 3:
		var x := cx - 4.6 + i * 4.4 + d.rng.randf_range(-0.3, 0.3)
		var z := zc + d.rng.randf_range(-1.2, 1.2)
		var r := 1.7 + d.rng.randf() * 0.35
		d.frustum(Vector3(x, 0, z), r, r * 1.02, 0.9, _pick(d, HAY).darkened(0.12), 9)      # the stack's bulging base
		d.frustum(Vector3(x, 0.9, z), r * 1.02, r * 0.78, 1.0, _pick(d, HAY), 9)
		d.frustum(Vector3(x, 1.9, z), r * 0.78, 0.0, 1.9, _pick(d, HAY).lightened(0.04), 9)
		d.frustum(Vector3(x, 3.7, z), 0.05, 0.03, 0.8, Color("6a5236"), 4)      # the pole sticking out of the top
		for k in 4:      # fence stakes round the stack and a hay rope
			var a := k * TAU / 4.0 + 0.6
			d.box(Vector3(x + cos(a) * (r + 0.5), 0.6, z + sin(a) * (r + 0.5)), Vector3(0.07, 1.2, 0.07), DARK_WOOD)
		for t in 6:      # wisps on the ground
			d.box(Vector3(x + d.rng.randf_range(-2.4, 2.4), 0.04, z + d.rng.randf_range(0.8, 2.6)), Vector3(0.4, 0.03, 0.05), _pick(d, HAY), d.rng.randf_range(0, 180))
	# a hay wagon with racks
	var wx := cx + 7.2
	var wz := zc + 1.0
	d.box(Vector3(wx, 0.9, wz), Vector3(4.0, 0.14, 1.9), _pick(d, WOOD))
	for k in [-1.0, 1.0]:
		d.box(Vector3(wx, 1.45, wz + k * 0.9), Vector3(4.0, 0.08, 0.06), _pick(d, WOOD))
		d.box(Vector3(wx, 1.85, wz + k * 0.9), Vector3(4.0, 0.08, 0.06), _pick(d, WOOD))
		for s in 6:
			d.box(Vector3(wx - 1.8 + s * 0.72, 1.4, wz + k * 0.9), Vector3(0.07, 1.0, 0.07), DARK_WOOD)
	d.box(Vector3(wx, 1.55, wz), Vector3(3.8, 0.9, 1.7), _pick(d, HAY))
	d.blob(Vector3(wx, 2.1, wz), Vector3(1.9, 0.45, 0.85), _pick(d, HAY).lightened(0.05), 7, 0.2)
	wheel(d, Vector3(wx - 1.3, 0.62, wz + 1.05), 0.62, 0.1, DARK_WOOD)
	wheel(d, Vector3(wx + 1.3, 0.62, wz + 1.05), 0.62, 0.1, DARK_WOOD)
	d.box(Vector3(wx + 3.0, 0.7, wz), Vector3(2.2, 0.07, 0.07), _pick(d, WOOD), 0.0, Basis(Vector3(0, 0, 1), 0.22))
	mud(d, cx + 1.0, zc + 3.4, 6.0)
	puddle(d, cx + 4.2, zc + 3.0, 1.5)
	weeds(d, cx - 7.0, cx + 10.0, zc + 3.6, 18)

# ---------------------------------------------------------------- picket fence (replaces the heavy fence prop: ~100 triangles per 2 m instead of ~1300)

static func fence(d: Batch, x0: float, x1: float, z: float) -> void:
	var x := x0
	var lean := 0.0
	while x < x1:
		# a post every 2.2 m, two rails, pickets of varying height, the odd missing or crooked one
		var post_h := d.rng.randf_range(1.15, 1.3)
		d.box(Vector3(x, post_h * 0.5, z), Vector3(0.12, post_h, 0.12), _pick(d, GREY_WOOD).darkened(0.1), 0.0, Basis(Vector3(0, 0, 1), d.rng.randf_range(-0.04, 0.04)))
		var end := minf(x + 2.2, x1)
		for ry in [0.38, 0.85]:
			d.box(Vector3((x + end) * 0.5, ry, z - 0.07), Vector3(end - x, 0.08, 0.05), _pick(d, GREY_WOOD).darkened(0.05), 0.0, Basis(Vector3(0, 0, 1), lean * 0.2))
		var px := x + 0.2
		while px < end - 0.08:
			if d.rng.randf() > 0.07:
				var ph := d.rng.randf_range(0.85, 1.05)
				d.box(Vector3(px, ph * 0.5 + 0.04, z), Vector3(0.1, ph, 0.04), _pick(d, WOOD), 0.0, Basis(Vector3(0, 0, 1), d.rng.randf_range(-0.05, 0.05) + (0.18 if d.rng.randf() < 0.04 else 0.0)))
			px += 0.22
		lean = d.rng.randf_range(-0.1, 0.1)
		x = end

# ---------------------------------------------------------------- the near verge (z 3.6 .. 9, in front of the lane): small farm litter so the ground is not bare

static func foreground(d: Batch, x0: float, x1: float) -> void:
	var x := x0 + d.rng.randf_range(0.5, 2.0)
	var n := 0
	while x < x1:
		var z := d.rng.randf_range(3.9, 8.6)
		match n % 11:
			0: _bucket(d, x, z)
			1: tyre(d, x, 0.0, z, d.rng.randf_range(0.38, 0.55), true)
			2: _planks(d, x, z)
			3: _straw_bundle(d, x, z)
			4: _stones(d, x, z)
			5: _wheelbarrow(d, x, z)
			6: _milk_can(d, x, z)
			7: _stump(d, x, z)
			8: pitchfork(d, x, z, d.rng.randf_range(-0.3, 0.3))
			9: _flowers(d, x, z)
			10: crate(d, x, 0.0, z, d.rng.randf_range(0.4, 0.6), d.rng.randf_range(0, 80))
		if n % 3 == 0:
			mud(d, x + d.rng.randf_range(-1.5, 1.5), z + d.rng.randf_range(-0.8, 0.8), d.rng.randf_range(0.8, 1.6))
		if n % 5 == 2:
			puddle(d, x + d.rng.randf_range(-1.0, 1.0), z + d.rng.randf_range(-0.5, 0.5), d.rng.randf_range(0.5, 1.0))
		x += d.rng.randf_range(3.6, 5.6)
		n += 1

static func _bucket(d: Batch, x: float, z: float) -> void:
	d.frustum(Vector3(x, 0, z), 0.2, 0.26, 0.34, Color("8a949a"), 8)
	d.frustum(Vector3(x, 0.34, z), 0.26, 0.26, 0.03, Color("5e676c"), 8, Vector3.UP, false)
	d.box(Vector3(x, 0.4, z), Vector3(0.5, 0.025, 0.025), IRON, d.rng.randf_range(0, 90))

static func _planks(d: Batch, x: float, z: float) -> void:
	for i in 3:
		d.box(Vector3(x + d.rng.randf_range(-0.2, 0.2), 0.05 + i * 0.09, z + d.rng.randf_range(-0.15, 0.15)), Vector3(d.rng.randf_range(1.2, 1.9), 0.07, 0.22), _pick(d, GREY_WOOD), d.rng.randf_range(-25, 25))

static func _straw_bundle(d: Batch, x: float, z: float) -> void:
	d.frustum(Vector3(x, 0, z), 0.3, 0.34, 0.55, _pick(d, HAY), 7, Vector3(d.rng.randf_range(-0.5, 0.5), 1, 0).normalized())
	d.box(Vector3(x, 0.3, z), Vector3(0.7, 0.04, 0.7), Color("8a4a2a"), d.rng.randf_range(0, 90))

static func _stones(d: Batch, x: float, z: float) -> void:
	for i in 3:
		d.blob(Vector3(x + i * 0.35 - 0.35, 0.13 + (0.1 if i == 1 else 0.0), z + d.rng.randf_range(-0.2, 0.2)), Vector3(0.3, 0.2, 0.26), _pick(d, STONE), 6, 0.2)

static func _wheelbarrow(d: Batch, x: float, z: float) -> void:
	d.box(Vector3(x, 0.45, z), Vector3(0.9, 0.2, 0.55), Color("5d7a8a"), 0.0, Basis(Vector3(0, 0, 1), 0.12))
	wheel(d, Vector3(x + 0.55, 0.22, z + 0.0), 0.22, 0.07, Color("2a2a2c"))
	for k in [-0.22, 0.22]:
		d.box(Vector3(x - 0.7, 0.35, z + k), Vector3(0.8, 0.05, 0.05), _pick(d, WOOD), 0.0, Basis(Vector3(0, 0, 1), -0.2))
		d.box(Vector3(x - 0.25, 0.15, z + k), Vector3(0.05, 0.3, 0.05), IRON)

static func _milk_can(d: Batch, x: float, z: float) -> void:
	d.frustum(Vector3(x, 0, z), 0.17, 0.17, 0.55, Color("a9b1b3"), 8)
	d.frustum(Vector3(x, 0.55, z), 0.2, 0.12, 0.1, Color("8b9395"), 8)
	d.frustum(Vector3(x, 0.65, z), 0.13, 0.13, 0.04, Color("8b9395"), 8)

static func _stump(d: Batch, x: float, z: float) -> void:
	d.frustum(Vector3(x, 0, z), 0.3, 0.26, 0.42, _pick(d, WOOD).darkened(0.1), 8)
	d.frustum(Vector3(x, 0.42, z), 0.26, 0.26, 0.02, _pick(d, WOOD).lightened(0.15), 8, Vector3.UP, false)
	d.box(Vector3(x + 0.7, 0.07, z + 0.2), Vector3(1.0, 0.12, 0.14), _pick(d, WOOD), d.rng.randf_range(-40, 40))

static func _flowers(d: Batch, x: float, z: float) -> void:
	for i in 5:
		var fx := x + d.rng.randf_range(-0.5, 0.5)
		var fz := z + d.rng.randf_range(-0.4, 0.4)
		var h := d.rng.randf_range(0.5, 1.1)
		d.frustum(Vector3(fx, 0, fz), 0.02, 0.015, h, Color("6f8f3f"), 3)
		d.frustum(Vector3(fx, h, fz), 0.09, 0.08, 0.025, [Color("e3b53a"), Color("d9d4c6"), Color("b86ab0"), Color("c75a4a")][i % 4], 7, Vector3(0, 0.3, 1).normalized(), true, Color("5a3a1a"))

# ---------------------------------------------------------------- cattle pen: rail fence on three sides, a trough, a hay heap, trampled mud (the cows themselves are props placed by the zone)

static func pen(d: Batch, x0: float, z: float, x1: float) -> void:
	var depth := 6.0
	for side in 3:      # front (towards the camera) and the two short sides, the back is the field
		var a := Vector3(x0, 0, z)
		var b := Vector3(x1, 0, z)
		if side == 1:
			a = Vector3(x0, 0, z)
			b = Vector3(x0, 0, z - depth)
		elif side == 2:
			a = Vector3(x1, 0, z)
			b = Vector3(x1, 0, z - depth)
		var length := a.distance_to(b)
		var n := int(ceil(length / 2.0))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			d.box(Vector3(p.x, 0.65, p.z), Vector3(0.14, 1.3, 0.14), _pick(d, GREY_WOOD).darkened(0.1))
		for ry in [0.45, 0.85, 1.2]:
			var mid := (a + b) * 0.5
			var yaw := 0.0 if side == 0 else 90.0
			d.box(Vector3(mid.x, ry, mid.z + 0.05), Vector3(length if side == 0 else 0.06, 0.1, 0.06 if side == 0 else length), _pick(d, WOOD), 0.0)
	mud(d, (x0 + x1) * 0.5, z - 2.8, (x1 - x0) * 0.4)
	puddle(d, x0 + 3.0, z - 1.6, 1.1)
	d.box(Vector3(x1 - 3.2, 0.42, z - 4.6), Vector3(2.6, 0.1, 0.5), _pick(d, WOOD))      # trough
	for k in [-1.2, 1.2]:
		d.box(Vector3(x1 - 3.2 + k, 0.2, z - 4.6), Vector3(0.1, 0.4, 0.46), DARK_WOOD)
	d.blob(Vector3(x0 + 3.2, 0.35, z - 4.4), Vector3(1.2, 0.4, 0.9), _pick(d, HAY), 7, 0.25)
	d.box(Vector3(x0 + 6.0, 0.35, z - 5.0), Vector3(1.4, 0.7, 0.8), _pick(d, HAY), 12.0)

# ---------------------------------------------------------------- pyramid of round bales wrapped in plastic

static func pyramid(d: Batch, cx: float, zc: float) -> void:
	var wraps := [Color("c9d1c4"), Color("8aa377"), Color("d7dccf"), Color("73906a")]
	var y0 := 0.0
	for row in 3:
		var n := 3 - row
		for i in n:
			var x := cx + (i - (n - 1) * 0.5) * 1.3
			var y := 0.62 + row * 1.08
			d.frustum(Vector3(x, y, zc - 0.7), 0.62, 0.62, 1.4, wraps[(i + row) % 4].lightened(d.rng.randf_range(-0.04, 0.04)), 9, Vector3(0, 0, 1))
			d.frustum(Vector3(x, y, zc - 0.72), 0.5, 0.5, 1.44, wraps[(i + row) % 4].darkened(0.12), 8, Vector3(0, 0, 1), false)
	d.box(Vector3(cx, 0.02, zc), Vector3(5.0, 0.03, 2.6), Color("4a3b28"))
	mud(d, cx, zc + 1.4, 2.6)

# ---------------------------------------------------------------- lean-to: open timber shelter for wood and tools

static func lean_to(d: Batch, cx: float, zc: float) -> void:
	var w := 6.0
	var dep := 3.6
	var zf := zc + dep * 0.5
	var zb := zc - dep * 0.5
	var hf := 2.5
	var hb := 3.3
	for i in 4:
		var x := cx - w * 0.5 + 0.2 + i * (w - 0.4) / 3.0
		d.box(Vector3(x, hf * 0.5, zf), Vector3(0.2, hf, 0.2), _pick(d, GREY_WOOD).darkened(0.1))
		d.box(Vector3(x, hb * 0.5, zb), Vector3(0.2, hb, 0.2), _pick(d, GREY_WOOD).darkened(0.1))
	boards(d, cx - w * 0.5, cx + w * 0.5, 0.0, hb, zb - 0.15, GREY_WOOD, 0.3)
	var pitch := atan2(hb - hf, dep)
	var rb := Basis(Vector3(1, 0, 0), pitch)
	var sx := cx - w * 0.5 - 0.35
	while sx < cx + w * 0.5 + 0.3:
		var c: Color = TIN[d.rng.randi() % TIN.size()]
		if d.rng.randf() < 0.35:
			c = RUST.lerp(c, 0.5)
		d.box(Vector3(sx + 0.4, (hf + hb) * 0.5 + 0.25, zc), Vector3(0.78, 0.05, dep / cos(pitch) + 0.8), c, 0.0, rb)
		sx += 0.8
	logs(d, cx - w * 0.5 + 0.4, cx - 0.2, zc + 0.2, 5)
	d.box(Vector3(cx + 1.8, 1.1, zb + 0.3), Vector3(1.8, 0.07, 0.4), _pick(d, WOOD))
	for k in 4:
		d.box(Vector3(cx + 1.1 + k * 0.45, 1.25, zb + 0.3), Vector3(0.1, 0.3, 0.1), [Color("a14a2f"), Color("c7b03a"), Color("5d7a8a"), Color("8a9488")][k])
	pitchfork(d, cx + w * 0.5 - 0.5, zf - 0.3, 0.15)
	_stump(d, cx + 1.0, zf + 0.7)
	mud(d, cx, zf + 0.9, 2.4)

# ---------------------------------------------------------------- low cover for the hero lane (about 2.6 x 0.9 m footprint, the colliders are placed by the zone)

static func cover_bales(d: Batch, x: float, z: float) -> void:
	bale(d, Vector3(x - 0.65, 0.0, z), d.rng.randf_range(-4, 4))
	bale(d, Vector3(x + 0.65, 0.0, z + 0.02), d.rng.randf_range(-4, 4))
	bale(d, Vector3(x + d.rng.randf_range(-0.2, 0.2), 0.6, z), d.rng.randf_range(-6, 6))
	d.box(Vector3(x - 1.5, 0.04, z + 0.5), Vector3(0.6, 0.03, 0.05), _pick(d, HAY), 25.0)

static func cover_cart(d: Batch, x: float, z: float) -> void:
	_cart(d, x, z)
	for k in [-0.9, 0.0, 0.9]:
		d.box(Vector3(x + k, 1.2, z), Vector3(0.7, 0.4, 0.8), _pick(d, HAY), d.rng.randf_range(-10, 10))
	sack(d, x + 1.6, z + 0.5)

static func cover_pallets(d: Batch, x: float, z: float) -> void:
	for i in 4:
		d.box(Vector3(x, 0.08 + i * 0.17, z), Vector3(2.4, 0.07, 0.95), _pick(d, WOOD), d.rng.randf_range(-3, 3))
		for k in [-1.0, 0.0, 1.0]:
			d.box(Vector3(x + k * 1.0, 0.03 + i * 0.17, z), Vector3(0.2, 0.08, 0.9), DARK_WOOD)
	for i in 3:
		sack(d, x - 0.7 + i * 0.7, z + 0.1, Color("b9aa80").lerp(Color("a79a74"), float(i) * 0.4))
		d.box(Vector3(x - 0.7 + i * 0.7, 0.99, z + 0.1), Vector3(0.5, 0.3, 0.4), Color("b9aa80"))
