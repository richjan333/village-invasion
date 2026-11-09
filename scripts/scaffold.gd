class_name Scaffold
extends RefCounted
# The "akce Z" building-site scaffolding beside the second housing estate: a steel-tube frame (standards, ledgers, diagonal braces) carrying timber decks
# with toe boards, guard rails, ladders between the levels, a safety net and work lamps. Visual only: the decks' colliders (Solid nodes in scenes/scenery.tscn,
# or Level._platform in code) are unchanged, so the walkway plays exactly as before.
# Everything is merged into three meshes (frame, timber and fabric with a thin outline, lamps), so the whole structure costs a handful of draw calls.

const STEEL := Color(0.62, 0.67, 0.74)
const STEEL_DARK := Color(0.4, 0.44, 0.52)
const TIMBER := Color(0.78, 0.62, 0.4)
const TIMBER_DARK := Color(0.5, 0.36, 0.24)
const NET := Color(0.2, 0.42, 0.3)
const HAZARD_Y := Color(0.97, 0.8, 0.12)
const HAZARD_K := Color(0.12, 0.1, 0.12)

const Z_FRONT := 1.4      # front standards and rails (the hero walks at z = 0)
const Z_BACK := -1.25     # back standards, the net
const TUBE := 0.075

# What the old scaffold looked like in scenes/scenery.tscn: planks, posts, seams, straps and bolts around x 803..842. The Solid colliders stay.
const _OLD_COLORS := [Color(0.55, 0.36, 0.22), Color(1.0, 0.25, 0.85), Color(0.36, 0.23, 0.14), Color(0.28, 0.17, 0.1), Color(0.62, 0.66, 0.74), Color(0.3, 0.3, 0.36)]
const _FACES := [
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]

# Removes the old scaffold visuals (and the oversized fence prop that hid the estate) from the loaded scenery.
static func strip_old(root: Node) -> int:
	var n := 0
	for c in root.get_children():
		if c is Block:
			var b := c as Block
			var p := b.position
			if p.x < 802.5 or p.x > 841.5 or p.z < -1.3 or p.z > 1.6 or p.y > 3.5:
				continue
			for k in _OLD_COLORS:
				if b.color.is_equal_approx(k):
					b.queue_free()
					n += 1
					break
		elif c is Prop and (c as Prop).model == "fence" and c.position.x > 810.0 and c.position.x < 835.0 and c.scale.x > 3.0:
			c.queue_free()
			n += 1
	return n

# decks: [[x0, x1, top], ...] left to right, each deck a walkway at height `top`.
static func build(level: Node3D, decks: Array) -> void:
	var frame := SurfaceTool.new()
	var timber := SurfaceTool.new()
	var lamps := SurfaceTool.new()
	for st in [frame, timber, lamps]:
		(st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	for i in decks.size():
		var d: Array = decks[i]
		_deck(frame, timber, lamps, rng, d[0], d[1], d[2])
	for i in decks.size() - 1:
		var a: Array = decks[i]
		var b: Array = decks[i + 1]
		# a ladder from the lower deck up to the higher one, on the higher deck's end that faces the lower one
		if a[2] < b[2]:
			_ladder(frame, b[0] + 0.3, a[2], b[2])
		else:
			_ladder(frame, a[1] - 0.9, b[2], a[2])
	# The hero jumps 1.3 m: from the ground he cannot climb the 2.2 m deck that follows the long one, so a pallet of bricks (1.1 m, a collider) stands in that gap as a step.
	for i in decks.size() - 1:
		var a: Array = decks[i]
		var b: Array = decks[i + 1]
		if a[2] > b[2] and b[2] > 2.0:
			_bricks(level, timber, (a[1] + b[0]) / 2.0)
	var am := ArrayMesh.new()
	frame.set_material(Art.toon(Color.WHITE, Color.BLACK, 0.0, false, 0.0, true, true))
	frame.commit(am)
	timber.set_material(Art.toon(Color.WHITE, Color.BLACK, 0.0, true, 0.008, true, true))
	timber.commit(am)
	lamps.set_material(Art.toon(Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4), 2.5, false))
	lamps.commit(am)
	var mi := MeshInstance3D.new()
	mi.name = "Scaffold"
	mi.mesh = am
	mi.add_to_group("level_code")
	level.add_child(mi)
	# a notice board on the net of the long deck
	for d in decks:
		if d[1] - d[0] > 8.0:
			var cx: float = (d[0] + d[1]) / 2.0
			var top: float = d[2]
			_sign(level, "AKCE „Z“", Vector3(cx - 3.2, top + 1.75, Z_BACK + 0.06), Vector2(2.5, 0.75), HAZARD_Y, Color(0.12, 0.1, 0.12))
			_sign(level, "VSTUP ZAKÁZÁN", Vector3(cx + 3.6, top + 1.75, Z_BACK + 0.06), Vector2(3.0, 0.75), Color(0.85, 0.15, 0.12), Color(1, 1, 1))

# A pallet of bricks 1.1 m high with lighter mortar courses: a visual stack (merged into the timber mesh) and a collider the hero can stand on.
static func _bricks(level: Node3D, st: SurfaceTool, x: float) -> void:
	_box(st, Vector3(x, 0.07, 0), Vector3(1.0, 0.14, 1.3), TIMBER_DARK)
	_box(st, Vector3(x, 0.14 + 0.48, 0), Vector3(0.96, 0.96, 1.26), Color(0.62, 0.3, 0.22))
	for i in 7:
		_box(st, Vector3(x, 0.14 + 0.07 + i * 0.14, 0.0), Vector3(0.98, 0.02, 1.28), Color(0.72, 0.62, 0.52))
	_box(st, Vector3(x, 0.14 + 0.96 + 0.01, 0), Vector3(0.9, 0.02, 1.2), Color(0.6, 0.28, 0.2))
	for dy in [0.25, 0.7]:
		_box(st, Vector3(x, dy, 0), Vector3(1.02, 0.025, 1.32), STEEL_DARK)      # the strapping
	var solid := Solid.make(Vector3(x, 0.55, 0), Vector3(1.0, 1.1, 1.0))
	solid.add_to_group("level_code")
	level.add_child(solid)

static func _sign(level: Node3D, text: String, pos: Vector3, size: Vector2, plate: Color, ink: Color) -> void:
	var plate_mesh := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	plate_mesh.mesh = q
	plate_mesh.material_override = Art.toon(plate, Color.BLACK, 0.0, false)
	plate_mesh.position = pos
	plate_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate_mesh.add_to_group("level_code")
	level.add_child(plate_mesh)
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0085 if text.length() < 9 else 0.0052
	l.modulate = ink
	l.outline_size = 0
	l.shaded = false
	l.position = pos + Vector3(0, 0, 0.02)
	l.add_to_group("level_code")
	level.add_child(l)

static func _deck(frame: SurfaceTool, timber: SurfaceTool, lamps: SurfaceTool, rng: RandomNumberGenerator, x0: float, x1: float, top: float) -> void:
	var len := x1 - x0
	var cx := (x0 + x1) / 2.0
	var long := len > 8.0
	# planks run along the deck, one board per 0.25 m of depth, each a slightly different shade
	for i in 12:
		var z := -1.5 + 0.125 + i * 0.25
		var shade := rng.randf_range(-0.07, 0.07)
		_box(timber, Vector3(cx, top - 0.04, z), Vector3(len, 0.08, 0.23), Color(TIMBER.r + shade, TIMBER.g + shade, TIMBER.b + shade))
	# steel bearers under the planks, front and back, and a toe board along the edges
	for z in [Z_FRONT, Z_BACK]:
		_box(frame, Vector3(cx, top - 0.2, z), Vector3(len, 0.11, TUBE), STEEL_DARK)
	_box(timber, Vector3(cx, top + 0.09, 1.47), Vector3(len, 0.18, 0.04), TIMBER_DARK)
	# standards every ~2 m, with base plates on timber soles
	var n := maxi(2, int(round(len / 2.0)) + 1)
	var xs: Array[float] = []
	for i in n:
		xs.append(lerpf(x0 + 0.25, x1 - 0.25, float(i) / float(n - 1)))
	for x in xs:
		for z in [Z_FRONT, Z_BACK]:
			var h := top + (2.05 if long and z == Z_BACK else 1.05)
			_box(frame, Vector3(x, h / 2.0, z), Vector3(TUBE, h, TUBE), STEEL)
			_box(frame, Vector3(x, 0.07, z), Vector3(0.3, 0.03, 0.3), STEEL_DARK)
			_box(timber, Vector3(x, 0.025, z), Vector3(0.6, 0.05, 0.36), TIMBER_DARK)
	# guard rails and, on tall decks, a lower tie ledger; the 2 m levels of a real frame
	for z in [Z_FRONT, Z_BACK]:
		for y in [top + 0.5, top + 1.0]:
			_box(frame, Vector3(cx, y, z), Vector3(len, TUBE, TUBE), STEEL)
	var tie := top - 0.2 - 2.0
	while tie > 0.3:
		for z in [Z_FRONT, Z_BACK]:
			_box(frame, Vector3(cx, tie, z), Vector3(len, TUBE, TUBE), STEEL)
		tie -= 2.0
	# diagonal braces in the front plane, zig-zag, in every other bay
	for i in xs.size() - 1:
		if i % 2 != 0 and xs.size() > 3:
			continue
		var up := (i / 2) % 2 == 0
		var a := Vector3(xs[i], 0.15 if up else top - 0.25, Z_FRONT + 0.06)
		var b := Vector3(xs[i + 1], top - 0.25 if up else 0.15, Z_FRONT + 0.06)
		_tube(frame, a, b, STEEL)
	# hazard tape on the end standards, up to the first rail
	for x in [xs[0], xs[xs.size() - 1]]:
		var y := 0.1
		var yellow := true
		while y < minf(top, 1.0):
			_box(frame, Vector3(x, y + 0.08, Z_FRONT), Vector3(TUBE + 0.02, 0.16, TUBE + 0.02), HAZARD_Y if yellow else HAZARD_K)
			yellow = not yellow
			y += 0.16
	if long:
		# the safety net behind the walkway: darker and lighter bands read as mesh
		var bands := 9
		for i in bands:
			var c := NET if i % 2 == 0 else NET.darkened(0.18)
			_box(timber, Vector3(cx, top + 0.1 + i * 0.21, Z_BACK + 0.04), Vector3(len - 0.3, 0.2, 0.03), c)
		# a plank parapet the neighbours shoot over, between the walkway and the net
		for y in [top + 0.25, top + 0.55, top + 0.85]:
			_box(timber, Vector3(cx, y, -0.35), Vector3(len - 0.4, 0.22, 0.05), TIMBER_DARK.lightened(0.08))
		var k := x0 + 0.6
		while k < x1 - 0.3:
			_box(timber, Vector3(k, top + 0.5, -0.38), Vector3(0.1, 1.0, 0.1), TIMBER_DARK)
			k += 2.3
		# work lamps along the front rail
		var lx := x0 + 1.5
		while lx < x1 - 1.0:
			_box(lamps, Vector3(lx, top + 1.18, Z_FRONT), Vector3(0.13, 0.13, 0.13), Color.WHITE)
			_box(frame, Vector3(lx, top + 1.3, Z_FRONT), Vector3(0.24, 0.05, 0.24), STEEL_DARK)
			lx += 3.0

# A fixed ladder up the front of a deck end: two rails and a rung every 0.26 m, from the lower deck to a metre above the higher one.
static func _ladder(frame: SurfaceTool, x: float, low: float, high: float) -> void:
	var top := high + 0.95
	for dx in [0.0, 0.42]:
		_box(frame, Vector3(x + dx, (low + top) / 2.0, Z_FRONT + 0.1), Vector3(0.05, top - low, 0.05), STEEL_DARK)
	var y := low + 0.2
	while y < top - 0.05:
		_box(frame, Vector3(x + 0.21, y, Z_FRONT + 0.1), Vector3(0.42, 0.035, 0.035), STEEL)
		y += 0.26

# A tube between two points: a thin box turned in the XY plane.
static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var d := b - a
	var length := Vector2(d.x, d.y).length()
	var ang := atan2(d.y, d.x)
	_box(st, (a + b) / 2.0, Vector3(length, TUBE * 0.8, TUBE * 0.8), col, Basis(Vector3.BACK, ang))

# An (optionally turned) box with flat normals and one vertex colour.
static func _box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, basis := Basis.IDENTITY) -> void:
	var h := size * 0.5
	for f in _FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var cn := Vector3(n.x * h.x, n.y * h.y, n.z * h.z)
		var uu := Vector3(u.x * h.x, u.y * h.y, u.z * h.z)
		var vv := Vector3(v.x * h.x, v.y * h.y, v.z * h.z)
		var p0 := center + basis * (cn - uu - vv)
		var p1 := center + basis * (cn + uu - vv)
		var p2 := center + basis * (cn + uu + vv)
		var p3 := center + basis * (cn - uu + vv)
		var nn := (basis * n).normalized()
		st.set_color(col)
		st.set_normal(nn)
		for p in [p0, p2, p1, p0, p3, p2]:      # clockwise seen from outside: Godot's front face
			st.add_vertex(p)
			st.set_color(col)
			st.set_normal(nn)
