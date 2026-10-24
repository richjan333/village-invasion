class_name VillageGreen
extends RefCounted
# The village green of "Stará obec" (x 697..757, between the post office and the chapel): a war memorial with a red star instead of the well that stood
# on the pavement, flower beds, lime trees, an official notice board and a row of old cottages with gardens behind the fence.
# Everything here is new nodes in the group "level_code" (they survive the swap to scenes/scenery.tscn); the old well prop is stripped after the load.
# The well's collider (a 1.6 x 0.9 x 1.6 box in the scenery) stays: the memorial's three steps are exactly that big.

const MEMORIAL_X := 725.0      # clear of the drum of the department store (its wall passes z -2.6 at x 723) and of the column at 723
const TRACTOR_X := 745.0
const TRACTOR_Z := 3.1      # on the road (kerb at 1.77, the aliens walk at 3.7)
const STONE := Color(0.7, 0.69, 0.65)
const STONE_DARK := Color(0.52, 0.52, 0.52)
const GRANITE := Color(0.2, 0.2, 0.24)
const FLOWERS := [Color(0.85, 0.15, 0.18), Color(0.96, 0.96, 0.9), Color(0.96, 0.8, 0.2)]
const _FACES := [
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]

# [model, x, z, scale]: old cottages behind the fence; the gaps are for the flags, the greengrocer's queue and the tractor.
const COTTAGES := [["house_e", 700.5, -4.6, 1.0]]
const TREES := [["oak", 716.8, -3.0, 1.15], ["oak2", 729.4, -3.1, 1.2], ["fruit_tree", 696.8, -3.2, 1.2], ["fruit_tree", 739.4, -3.0, 1.1], ["fruit_tree", 754.6, -3.4, 1.1], ["bush_round", 705.2, -3.0, 1.0], ["bush_round", 742.0, -2.8, 1.0]]

const STORE_X0 := 704.5      # the red wire fence belongs to the family houses: none in front of the department store
const STORE_X1 := 753.5

# Removes the wire fence and its concrete plinth along the department store.
static func strip_fence(root: Node) -> int:
	var n := 0
	for c in root.get_children():
		var x: float = c.position.x if c is Node3D else 0.0
		if x < STORE_X0 or x > STORE_X1:
			continue
		if c is Prop and (c as Prop).model == "fence_wire" and absf(c.position.z + 0.7) < 0.2:
			c.queue_free()
			n += 1
		elif c is Block and absf(c.position.z + 0.6) < 0.15 and c.position.y < 0.5 and (c as Block).color.is_equal_approx(Color(0.64, 0.62, 0.58)):
			c.queue_free()
			n += 1
	return n

# Removes the well from the loaded scenery and puts the tractor from the pavement onto the road (its 1.5 m collider goes with it).
static func strip_old(root: Node) -> int:
	var n := strip_fence(root)
	for c in root.get_children():
		if c is Prop and (c as Prop).model == "tractor" and absf(c.position.x - TRACTOR_X) < 1.0:
			c.position.z = TRACTOR_Z
			n += 1
		elif c is Solid and absf(c.position.x - TRACTOR_X) < 0.5 and absf((c as Solid).size.x - 2.8) < 0.1 and absf((c as Solid).size.y - 1.5) < 0.1:
			c.queue_free()
			n += 1
		if c is Prop and (c as Prop).model == "well" and absf(c.position.x - MEMORIAL_X) < 3.0:
			c.queue_free()
			n += 1
	return n

static func build(level: Node3D) -> void:
	var stone := SurfaceTool.new()
	var star := SurfaceTool.new()
	for st in [stone, star]:
		(st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	_memorial(stone, star, MEMORIAL_X)

	var am := ArrayMesh.new()
	stone.set_material(Art.visual.material(Color.WHITE, .9, 0, 0, true, true))
	stone.commit(am)
	star.set_material(Art.visual.material(Color("a84639"), .66, .08, 6))
	star.commit(am)
	var mi := MeshInstance3D.new()
	mi.position.z = -2.5
	mi.name = "Memorial"
	mi.mesh = am
	mi.add_to_group("level_code")
	level.add_child(mi)
	var board := SurfaceTool.new()
	board.begin(Mesh.PRIMITIVE_TRIANGLES)
	_notice_board(board, 731.2)
	board.set_material(Art.visual.material(Color.WHITE, .85, 0.0, 1, true, true))
	var board_node := MeshInstance3D.new()
	board_node.mesh = board.commit()
	board_node.add_to_group("level_code")
	level.add_child(board_node)
	_text(level, "PADLÝM\nHRDINŮM\n1939–1945", Vector3(MEMORIAL_X, 1.4, -2.06), 0.0029, Color(0.92, 0.8, 0.45))
	_text(level, "ÚŘEDNÍ DESKA", Vector3(731.2, 2.08, -0.33), 0.0026, Color(0.95, 0.95, 0.9))
	# flower beds beside the memorial and old cottages, lime trees and gardens behind the fence
	for dx in [-2.0, 2.0]:
		_model(level, "flowerbed", Vector3(MEMORIAL_X + dx, 0, -0.95), 1.0, false)
	for t in TREES:
		_model(level, t[0], Vector3(t[1], 0, t[2]), t[3], true)
	for c in COTTAGES:
		_model(level, c[0], Vector3(c[1], 0, c[2]), c[3], false)
		_model(level, "flowerbed", Vector3(c[1] - 1.6, 0, c[2] + 3.0), 1.0, false)
	DepartmentStore.build(level)

static func _model(level: Node3D, name: String, pos: Vector3, scale_f: float, no_shadow: bool) -> void:
	var m := Art.model(name, not no_shadow)
	if m == null:
		return
	m.position = pos
	m.scale = Vector3.ONE * scale_f
	m.add_to_group("level_code")
	if no_shadow:
		_no_shadow(m)      # tree crowns are thousands of triangles: no shadow-cascade pass
	level.add_child(m)

static func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)

static func _text(level: Node3D, text: String, pos: Vector3, px: float, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.shaded = false
	l.position = pos
	l.add_to_group("level_code")
	level.add_child(l)

# Three steps (the old well's 1.6 x 0.9 x 1.6 collider), a pedestal with a plaque, a tapering obelisk and a red star; flowers laid on the steps.
static func _memorial(st: SurfaceTool, star: SurfaceTool, x: float) -> void:
	_box(st, Vector3(x, 0.15, 0), Vector3(1.7, 0.3, 1.6), STONE_DARK)
	_box(st, Vector3(x, 0.45, 0), Vector3(1.4, 0.3, 1.3), STONE)
	_box(st, Vector3(x, 0.75, 0), Vector3(1.1, 0.3, 1.0), STONE_DARK)
	_box(st, Vector3(x, 1.4, 0), Vector3(1.15, 1.0, 0.8), STONE)
	_box(st, Vector3(x, 1.4, 0.405), Vector3(1.0, 0.8, 0.02), GRANITE)      # the plaque
	_box(st, Vector3(x, 1.95, 0), Vector3(1.3, 0.1, 0.9), STONE_DARK)
	_frustum(st, x, 2.0, 4.6, 0.6, 0.5, 0.28, 0.24, STONE)
	_frustum(st, x, 4.6, 4.9, 0.3, 0.26, 0.0, 0.0, STONE_DARK)
	_box(st, Vector3(x, 5.05, 0), Vector3(0.07, 0.3, 0.07), STONE_DARK)
	_star(star, Vector3(x, 5.4, 0), 0.42)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1945
	for i in 7:
		var fx := x - 0.62 + i * 0.21
		_box(st, Vector3(fx, 0.34, 0.73), Vector3(0.12, 0.09, 0.12), FLOWERS[rng.randi() % 3])
	for i in 4:
		_box(st, Vector3(x - 0.36 + i * 0.24, 0.64, 0.48), Vector3(0.1, 0.09, 0.1), FLOWERS[rng.randi() % 3])
	# a wreath leaning on the pedestal: a red ring of boxes
	for i in 12:
		var a := TAU * i / 12.0
		_box(st, Vector3(x + cos(a) * 0.22, 1.05 + sin(a) * 0.22, 0.42), Vector3(0.07, 0.07, 0.05), Color(0.72, 0.12, 0.14) if i % 3 != 0 else Color(0.95, 0.95, 0.9))

# A notice board on two posts: a wooden frame, cork and a few sheets of paper.
static func _notice_board(st: SurfaceTool, x: float) -> void:
	var wood := Color(0.45, 0.32, 0.2)
	for dx in [-0.75, 0.75]:
		_box(st, Vector3(x + dx, 0.85, -0.4), Vector3(0.09, 1.7, 0.09), wood)
	_box(st, Vector3(x, 1.7, -0.4), Vector3(1.7, 0.95, 0.06), wood)
	_box(st, Vector3(x, 1.68, -0.36), Vector3(1.55, 0.8, 0.02), Color(0.66, 0.5, 0.32))
	var papers := [Color(0.95, 0.95, 0.9), Color(0.95, 0.85, 0.45), Color(0.85, 0.3, 0.28), Color(0.95, 0.95, 0.9), Color(0.5, 0.7, 0.85)]
	for i in papers.size():
		_box(st, Vector3(x - 0.62 + i * 0.31, 1.62 + (i % 2) * 0.12 - 0.06, -0.345), Vector3(0.24, 0.32, 0.01), papers[i])
	_box(st, Vector3(x, 2.25, -0.4), Vector3(1.8, 0.1, 0.18), Color(0.3, 0.3, 0.34))      # the roof

static func _star(st: SurfaceTool, c: Vector3, r: float) -> void:
	var pts: Array[Vector3] = []
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.4
		var a := PI / 2.0 + TAU * i / 10.0
		pts.append(c + Vector3(cos(a) * rr, sin(a) * rr, 0))
	for i in 10:
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[(i + 1) % 10]
		for side in [1.0, -1.0]:
			var z := Vector3(0, 0, 0.03 * side)
			st.set_normal(Vector3(0, 0, side))
			var tri := [c + z, p2 + z, p1 + z] if side > 0.0 else [c + z, p1 + z, p2 + z]      # clockwise from outside
			for p in tri:
				st.set_normal(Vector3(0, 0, side))
				st.add_vertex(p)

# A box whose top and bottom sizes differ (the obelisk).
static func _frustum(st: SurfaceTool, x: float, y0: float, y1: float, w0: float, d0: float, w1: float, d1: float, col: Color) -> void:
	var b := [Vector3(-w0 / 2, 0, -d0 / 2), Vector3(w0 / 2, 0, -d0 / 2), Vector3(w0 / 2, 0, d0 / 2), Vector3(-w0 / 2, 0, d0 / 2)]
	var t := [Vector3(-w1 / 2, 0, -d1 / 2), Vector3(w1 / 2, 0, -d1 / 2), Vector3(w1 / 2, 0, d1 / 2), Vector3(-w1 / 2, 0, d1 / 2)]
	for i in 4:
		var j := (i + 1) % 4
		var p0: Vector3 = Vector3(x, y0, 0) + b[i]
		var p1: Vector3 = Vector3(x, y0, 0) + b[j]
		var p2: Vector3 = Vector3(x, y1, 0) + t[j]
		var p3: Vector3 = Vector3(x, y1, 0) + t[i]
		var n := (p3 - p0).cross(p1 - p0).normalized()
		for p in [p0, p2, p3, p0, p1, p2]:      # clockwise from outside
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(p)
	var up := Vector3(0, 1, 0)
	for tri in [[0, 2, 3], [0, 1, 2]]:
		for k in tri:
			st.set_color(col)
			st.set_normal(up)
			st.add_vertex(Vector3(x, y1, 0) + t[k])

static func _box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	for f in _FACES:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var cn := Vector3(n.x * h.x, n.y * h.y, n.z * h.z)
		var uu := Vector3(u.x * h.x, u.y * h.y, u.z * h.z)
		var vv := Vector3(v.x * h.x, v.y * h.y, v.z * h.z)
		var p0 := center + cn - uu - vv
		var p1 := center + cn + uu - vv
		var p2 := center + cn + uu + vv
		var p3 := center + cn - uu + vv
		for p in [p0, p2, p1, p0, p3, p2]:      # clockwise seen from outside: Godot's front face
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(p)
