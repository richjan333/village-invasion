class_name Ambient
extends Node3D
# Background life: the invasion is a big, indifferent machine that keeps running without Kája.
# Hens, dogs and washing in the back gardens, neighbours in the windows of the far rows (and blackout blinds),
# a man fixing his TV aerial, a car that sees the aliens and reverses away, a field road with traffic and an army
# convoy, a railway with a motor train and a freight train, cows (one being abducted - and dropped), a shuttered fruit kiosk,
# flags on the prefab blocks, chimney smoke, burning haystacks, searchlights, saucers with beams,
# patrol drones, MiGs chasing a saucer and distant explosions whose muffled boom arrives late.
#
# Cheap by construction: every model is baked into ONE vertex-coloured mesh and drawn through a few MultiMeshes,
# all motion runs in the vertex shaders (shaders/ambient_*.gdshader) from TIME, nothing casts shadows, nothing
# collides and nothing stands at z > -1. The only per-frame script work is the explosion timer.
# Built from Level.build() by one line: Ambient.attach(self). Switch everything off with ENABLED = false
# (or start the game with `-- --noambient`); `-- --drawcalls` prints the draw-call count after the start.

const ENABLED := true

const FACING_CAMERA := Vector3(0, -PI / 2.0, 0)   # euler: turns a +X-forward mesh to look at the camera (+Z)

static var _baked := {}

var level: Level
var _off := false
var _rng := RandomNumberGenerator.new()
var _batches := {}
var _far := _MB.new()      # static far scenery (road, railway, poles, kiosk, aerials...), no outline
var _near := _MB.new()     # static garden things (washing posts, kennels), outlined like the street
var _slabs: Array = []     # the prefab-estate skyline of Level._skyline(): {x, w, h, d, z}
var _prop_mat: ShaderMaterial
var _fig_mat: ShaderMaterial
var _hen_mat: ShaderMaterial
var _cloth_mat: ShaderMaterial
var _smoke_mat: ShaderMaterial
var _glow_mat: ShaderMaterial
var _win_mat: ShaderMaterial
var _t := 0.0
var _next_boom := 2.5
var _boom_slot := 0
var _booms: Array = []     # [{glow, smoke: [indices]}]
var _sounds: Array = []    # [time, volume_db, pitch]
var _stats := false
var _opt_shot := false
var _samples: Array = []
var _build_ms := 0

const BOOM_SLOTS := 5
const BOOM_PUFFS := 4
const SAMPLES := 120

static func attach(lvl: Level) -> void:
	if not ENABLED:
		return
	var a := Ambient.new()
	a.name = "Ambient"
	a.level = lvl
	a._off = "--noambient" in OS.get_cmdline_user_args()
	a._stats = "--drawcalls" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			a._opt_shot = true
	lvl.add_child(a)
	if not a._off:
		a._build.call_deferred()     # after the rest of Level.build(): the skyline, ships and houses exist by then

# ------------------------------------------------------------------ mesh baking

# Collects triangles of many pieces into one vertex-coloured surface. UV / UV2 carry body-part data for the figures.
class _MB:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func add(arrays: Array, xf: Transform3D, col: Color, part := 0, pivot := Vector3.ZERO, keep_colors := false) -> void:
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var count := verts.size()
		var base := v.size()
		v.append_array(xf * verts)                     # packed-array maths runs in the engine, not per vertex here
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var nx := Transform3D(xf.basis.inverse().transposed().orthonormalized(), Vector3.ZERO)
			n.append_array(nx * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		else:
			var up := PackedVector3Array()
			up.resize(count)
			up.fill(Vector3.UP)
			n.append_array(up)
		if keep_colors and arrays[Mesh.ARRAY_COLOR] != null:
			var src: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			if col == Color(1, 1, 1):
				c.append_array(src)
			else:
				for s in src:
					c.append(Color(s.r * col.r, s.g * col.g, s.b * col.b, s.a))
		else:
			var cc := PackedColorArray()
			cc.resize(count)
			cc.fill(col)
			c.append_array(cc)
		var u1 := PackedVector2Array()
		u1.resize(count)
		u1.fill(Vector2(part, pivot.x))
		uv.append_array(u1)
		u1.fill(Vector2(pivot.y, pivot.z))
		uv2.append_array(u1)
		var flip := xf.basis.determinant() < 0.0
		var ind = arrays[Mesh.ARRAY_INDEX]
		var ii := PackedInt32Array()
		if ind == null or (ind as PackedInt32Array).is_empty():
			ii.resize(count)
			for i in count:
				ii[i] = i
		else:
			ii = ind
		var at := idx.size()
		idx.resize(at + ii.size())
		var tris := ii.size() / 3
		for t in tris:
			var k := t * 3
			idx[at + k] = base + ii[k]
			idx[at + k + 1] = base + ii[k + 2 if flip else k + 1]
			idx[at + k + 2] = base + ii[k + 1 if flip else k + 2]

	func box(center: Vector3, size: Vector3, col: Color, part := 0, pivot := Vector3.ZERO, rot := Basis()) -> void:
		var bm := BoxMesh.new()
		bm.size = size
		add(bm.get_mesh_arrays(), Transform3D(rot, center), col, part, pivot)

	func prim(pm: PrimitiveMesh, xf: Transform3D, col: Color, part := 0, pivot := Vector3.ZERO) -> void:
		add(pm.get_mesh_arrays(), xf, col, part, pivot)

	func merge(m: ArrayMesh, xf: Transform3D, tint := Color(1, 1, 1)) -> void:
		if m != null:
			add(m.surface_get_arrays(0), xf, tint, 0, Vector3.ZERO, true)

	func mesh() -> ArrayMesh:
		if v.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am

# A .glb model as one mesh whose vertex colours are the material colours (lit glass gets COLOR.a < 1 = glow).
static func bake(model: String, lit_glass := false) -> ArrayMesh:
	var key := "%s|%s" % [model, lit_glass]
	if _baked.has(key):
		return _baked[key]
	var path := "res://assets/models/%s.glb" % model
	if not ResourceLoader.exists(path):
		_baked[key] = null
		return null
	var root := (load(path) as PackedScene).instantiate() as Node3D
	var inner: Node3D = root
	if root.get_child_count() == 1 and root.get_child(0) is Node3D:
		inner = root.get_child(0) as Node3D
	var b := _MB.new()
	_bake_node(inner, Transform3D.IDENTITY, b, lit_glass)
	root.free()
	var m := b.mesh()
	_baked[key] = m
	return m

static func _bake_node(nd: Node, xf: Transform3D, b: _MB, lit_glass: bool) -> void:
	if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
		var mi := nd as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			b.add(mi.mesh.surface_get_arrays(s), xf, _mat_color(mat, String(mi.name), lit_glass))
	for ch in nd.get_children():
		if ch is Node3D:
			_bake_node(ch, xf * (ch as Node3D).transform, b, lit_glass)

static func _mat_color(mat: Material, mesh_name: String, lit_glass: bool) -> Color:
	var glass := false
	for wp in Art.WINDOW_PANES:
		if mesh_name.begins_with(wp):
			glass = true
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		var rn := String(sm.resource_name)
		if glass or rn == "glass" or rn.begins_with("glass"):
			return Color(1.0, 0.66, 0.36, 0.5) if lit_glass else Color(0.22, 0.28, 0.38)
		if rn.begins_with("pat|"):
			var f := rn.split("|")
			if f.size() > 2:
				return Color.from_string(f[2], Color(0.6, 0.6, 0.6))
		if sm.emission_enabled and sm.emission_energy_multiplier > 0.5:
			var e := sm.emission
			return Color(e.r, e.g, e.b, 0.4)
		var a := sm.albedo_color
		return Color(a.r, a.g, a.b, 1.0)
	return Color(0.2, 0.3, 0.4) if glass else Color(0.6, 0.6, 0.6)

# ------------------------------------------------------------------ procedural background meshes (+X forward)

# A rounded body part for the figures: a capsule (r radius, h total height) centred at `pos`, scaled and tilted, with its animation part / pivot.
static func _cap(b: _MB, pos: Vector3, r: float, h: float, col: Color, part := 0, pivot := Vector3.ZERO, scl := Vector3.ONE, tilt := Vector3.ZERO) -> void:
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = maxf(h, 2.0 * r)
	cm.radial_segments = 8
	cm.rings = 3
	b.prim(cm, Transform3D(Basis.from_euler(tilt) * Basis.from_scale(scl), pos), col, part, pivot)

static func _ball(b: _MB, pos: Vector3, r: float, col: Color, part := 0, pivot := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = 2.0 * r
	sm.radial_segments = 8
	sm.rings = 5
	b.prim(sm, Transform3D(Basis.from_scale(scl), pos), col, part, pivot)

# A wheel with a tyre and a hub, axle along Z (the vehicles of the background).
static func _wheel(b: _MB, pos: Vector3, r: float, w: float, tyre := Color(0.07, 0.07, 0.08), hub := Color(0.62, 0.62, 0.66)) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = w
	cm.radial_segments = 12
	b.prim(cm, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), pos), tyre)
	var hm := CylinderMesh.new()
	hm.top_radius = r * 0.5
	hm.bottom_radius = r * 0.5
	hm.height = w + 0.04
	hm.radial_segments = 8
	b.prim(hm, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), pos), hub)

# kind: "man" (hair, trousers, shirt), "woman" (skirt, long hair with a bun, apron-ish belt), "cap" (a man in a flat cap and a vest)
static func _person_mesh(kind := "man") -> ArrayMesh:
	var b := _MB.new()
	var skin := Color(0.86, 0.66, 0.55)
	var shirt := Color(1, 1, 1, 0.0)
	var trousers := Color(1, 1, 1, 0.5)
	var shoe := Color(0.12, 0.1, 0.1)
	var woman := kind == "woman"
	for side in [-1.0, 1.0]:
		var part := 3 if side < 0.0 else 4
		var z: float = side * 0.095
		var hip := Vector3(0, 0.84, z)
		if woman:
			_cap(b, Vector3(0, 0.40, z * 0.8), 0.07, 0.62, skin, part, hip)                         # bare-ish shins under the skirt
			b.box(Vector3(0.05, 0.04, z), Vector3(0.24, 0.08, 0.12), Color(0.55, 0.2, 0.2), part, hip)  # shoes
		else:
			_cap(b, Vector3(0, 0.64, z), 0.095, 0.5, trousers, part, hip)                               # thigh
			_cap(b, Vector3(0.0, 0.27, z), 0.07, 0.46, trousers, part, hip)                             # shin
			b.box(Vector3(0, 0.10, z), Vector3(0.17, 0.05, 0.17), Color(0.25, 0.22, 0.22), part, hip)   # trouser cuff / sock
			b.box(Vector3(0.06, 0.04, z), Vector3(0.28, 0.08, 0.14), shoe, part, hip)                   # shoe
		var arm := 1 if side < 0.0 else 2
		var az: float = side * 0.275
		var sh := Vector3(0, 1.4, az)
		_ball(b, Vector3(0, 1.4, az * 0.95), 0.075, shirt, arm, sh)                                    # shoulder
		_cap(b, Vector3(0, 1.22, az), 0.058, 0.34, shirt, arm, sh)                                     # upper arm (sleeve)
		_cap(b, Vector3(0.015, 0.96, az), 0.048, 0.32, skin, arm, sh, Vector3.ONE, Vector3(0, 0, side * 0.05))   # forearm
		_ball(b, Vector3(0.025, 0.79, az), 0.058, skin, arm, sh)                                       # hand
	# torso: rounded, a little deeper at the chest, a belt, a neck
	_cap(b, Vector3(0, 1.13, 0), 0.19, 0.66, shirt, 0, Vector3.ZERO, Vector3(0.78, 1.0, 1.28))
	if woman:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.2
		cone.bottom_radius = 0.34
		cone.height = 0.46
		cone.radial_segments = 10
		b.prim(cone, Transform3D(Basis.from_scale(Vector3(0.95, 1.0, 1.15)), Vector3(0, 0.62, 0)), Color(0.75, 0.35, 0.4))      # a skirt
		b.box(Vector3(0.0, 0.86, 0), Vector3(0.2, 0.05, 0.36), Color(0.95, 0.9, 0.8))                                          # an apron strap
	else:
		b.box(Vector3(0.0, 0.87, 0), Vector3(0.22, 0.05, 0.4), Color(0.32, 0.2, 0.12))                                         # a belt
		b.box(Vector3(0.0, 0.88, 0.0), Vector3(0.235, 0.025, 0.42), Color(0.28, 0.18, 0.1))
	_cap(b, Vector3(0, 1.47, 0), 0.05, 0.16, skin)
	# head: a big round head, ears, nose, eyes, and hair or a cap
	_ball(b, Vector3(0, 1.62, 0), 0.15, skin, 0, Vector3.ZERO, Vector3(0.95, 1.05, 0.95))
	for sz in [-1.0, 1.0]:
		_ball(b, Vector3(-0.01, 1.62, sz * 0.15), 0.035, skin)
		b.box(Vector3(0.14, 1.64, sz * 0.055), Vector3(0.02, 0.025, 0.025), Color(0.08, 0.06, 0.06))
	b.box(Vector3(0.155, 1.6, 0), Vector3(0.05, 0.05, 0.04), Color(0.82, 0.58, 0.5))                                           # nose
	b.box(Vector3(0.15, 1.54, 0), Vector3(0.02, 0.012, 0.07), Color(0.6, 0.25, 0.25))                                          # mouth
	match kind:
		"woman":
			_ball(b, Vector3(-0.03, 1.68, 0), 0.165, Color(0.35, 0.22, 0.14), 0, Vector3.ZERO, Vector3(0.95, 0.9, 1.0))
			_cap(b, Vector3(-0.1, 1.5, 0), 0.07, 0.3, Color(0.35, 0.22, 0.14), 0, Vector3.ZERO, Vector3(0.7, 1.0, 1.5))        # long hair at the back
			_ball(b, Vector3(-0.1, 1.8, 0), 0.07, Color(0.35, 0.22, 0.14))                                                    # a bun
		"cap":
			_ball(b, Vector3(-0.02, 1.7, 0), 0.155, Color(0.3, 0.32, 0.38), 0, Vector3.ZERO, Vector3(1.0, 0.55, 1.0))          # a flat cap
			b.box(Vector3(0.13, 1.69, 0), Vector3(0.12, 0.02, 0.2), Color(0.25, 0.27, 0.32))
		_:
			_ball(b, Vector3(-0.03, 1.68, 0), 0.16, Color(0.28, 0.18, 0.12), 0, Vector3.ZERO, Vector3(0.95, 0.85, 1.0))
			b.box(Vector3(0.08, 1.71, 0), Vector3(0.1, 0.04, 0.22), Color(0.28, 0.18, 0.12))                                   # a fringe
	return b.mesh()

static func _dog_mesh() -> ArrayMesh:
	var b := _MB.new()
	var fur := Color(0.55, 0.36, 0.2)
	var dark := Color(0.25, 0.16, 0.1)
	var light := Color(0.85, 0.72, 0.55)
	_cap(b, Vector3(0, 0.44, 0), 0.14, 0.62, fur, 0, Vector3.ZERO, Vector3(1.0, 1.0, 0.9), Vector3(0, 0, PI / 2.0))   # the body, lying along X
	_ball(b, Vector3(0.0, 0.43, 0), 0.15, light, 0, Vector3.ZERO, Vector3(1.4, 0.7, 0.8))                              # a pale belly patch
	_ball(b, Vector3(0.36, 0.62, 0), 0.115, fur)                                                                       # head
	_ball(b, Vector3(0.5, 0.57, 0), 0.07, light, 0, Vector3.ZERO, Vector3(1.3, 0.8, 0.9))                                # muzzle
	_ball(b, Vector3(0.56, 0.59, 0), 0.025, Color(0.05, 0.04, 0.04))                                                   # nose
	b.box(Vector3(0.335, 0.36, 0), Vector3(0.04, 0.05, 0.2), Color(0.8, 0.2, 0.2))                                       # a collar
	for s_ in [-1.0, 1.0]:
		_cap(b, Vector3(0.33, 0.66, s_ * 0.095), 0.04, 0.2, dark, 0, Vector3.ZERO, Vector3(0.7, 1.0, 1.0), Vector3(s_ * 0.35, 0, 0.2))   # floppy ears
		b.box(Vector3(0.455, 0.65, s_ * 0.045), Vector3(0.02, 0.02, 0.02), Color(0.05, 0.04, 0.04))                  # eyes
	var legs := [[0.24, -0.09, 3], [-0.24, 0.09, 3], [0.24, 0.09, 4], [-0.24, -0.09, 4]]
	for l in legs:
		var piv := Vector3(l[0], 0.32, l[1])
		_cap(b, Vector3(l[0], 0.17, l[1]), 0.04, 0.3, fur, l[2], piv)
		_ball(b, Vector3(l[0] + 0.02, 0.03, l[1]), 0.05, light, l[2], piv, Vector3(1.3, 0.6, 1.0))                  # paw
	_cap(b, Vector3(-0.38, 0.6, 0), 0.035, 0.3, fur, 5, Vector3(-0.3, 0.54, 0), Vector3.ONE, Vector3(0, 0, 0.9))        # the wagging tail
	return b.mesh()

static func _hen_mesh() -> ArrayMesh:
	var b := _MB.new()
	var body := Color(1, 1, 1, 0.0)
	var yellow := Color(0.95, 0.7, 0.2)
	_ball(b, Vector3(0, 0.26, 0), 0.16, body, 0, Vector3.ZERO, Vector3(1.3, 1.0, 0.95))                      # a round body
	_cap(b, Vector3(0.1, 0.36, 0), 0.06, 0.2, body, 0, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, -0.3))      # the neck
	var hp := Vector3(0.1, 0.32, 0)
	_ball(b, Vector3(0.16, 0.46, 0), 0.06, body, 6, hp)                                                      # head (pecks)
	b.box(Vector3(0.155, 0.53, 0), Vector3(0.07, 0.05, 0.02), Color(0.85, 0.12, 0.1), 6, hp)                 # comb
	b.box(Vector3(0.12, 0.53, 0), Vector3(0.03, 0.04, 0.02), Color(0.85, 0.12, 0.1), 6, hp)
	b.box(Vector3(0.225, 0.44, 0), Vector3(0.06, 0.03, 0.04), yellow, 6, hp)                                 # beak
	b.box(Vector3(0.2, 0.41, 0), Vector3(0.02, 0.05, 0.03), Color(0.85, 0.12, 0.1), 6, hp)                   # wattle
	b.box(Vector3(0.195, 0.47, 0.045), Vector3(0.015, 0.015, 0.012), Color(0.05, 0.04, 0.04), 6, hp)         # eyes
	b.box(Vector3(0.195, 0.47, -0.045), Vector3(0.015, 0.015, 0.012), Color(0.05, 0.04, 0.04), 6, hp)
	for k in 3:
		_cap(b, Vector3(-0.21, 0.34 + 0.03 * k, (k - 1) * 0.045), 0.025, 0.2, body, 0, Vector3.ZERO, Vector3(0.6, 1.0, 1.0), Vector3(0, 0, 0.9 - 0.25 * k))   # tail feathers
	for s_ in [-1.0, 1.0]:
		var z: float = s_ * 0.05
		_cap(b, Vector3(0, 0.1, z), 0.014, 0.18, yellow, 3 if s_ < 0.0 else 4, Vector3(0, 0.18, z))         # legs
		b.box(Vector3(0.03, 0.01, z), Vector3(0.08, 0.015, 0.05), yellow, 3 if s_ < 0.0 else 4, Vector3(0, 0.18, z))   # feet
		_ball(b, Vector3(-0.01, 0.27, s_ * 0.13), 0.1, body, 1 if s_ < 0.0 else 2, Vector3(0, 0.32, s_ * 0.1), Vector3(1.2, 0.7, 0.35))   # wings
	return b.mesh()

# ČSD class 810 motor railcar with its trailer: red and cream, warm lit windows.
static func _railcar_mesh() -> ArrayMesh:
	var b := _MB.new()
	var steel := Color(0.4, 0.4, 0.43)
	for k in 2:
		var x0 := k * 14.6
		b.box(Vector3(x0 + 7, 0.62, 0), Vector3(12, 0.6, 2.4), Color(0.12, 0.1, 0.12))
		for bx in [2.5, 11.5]:
			b.box(Vector3(x0 + bx, 0.45, 0), Vector3(2.2, 0.8, 2.6), Color(0.08, 0.07, 0.08))
			for wxx in [-0.8, 0.8]:                                                       # bogie wheels on both sides
				for sz in [-1.0, 1.0]:
					_wheel(b, Vector3(x0 + bx + wxx, 0.42, sz * 1.25), 0.42, 0.12, Color(0.1, 0.1, 0.11), Color(0.5, 0.5, 0.52))
		b.box(Vector3(x0 + 7, 1.55, 0), Vector3(14, 1.3, 3.0), Color(0.78, 0.13, 0.12))
		b.box(Vector3(x0 + 7, 2.68, 0), Vector3(14, 0.98, 3.0), Color(0.93, 0.86, 0.68))
		for w in 9:
			b.box(Vector3(x0 + 1.6 + w * 1.36, 2.72, 0), Vector3(0.95, 0.62, 3.04), Color(1.0, 0.72, 0.42, 0.45))
			b.box(Vector3(x0 + 1.6 + w * 1.36, 2.72, 0), Vector3(1.05, 0.72, 3.0), Color(0.85, 0.8, 0.62))        # window frames
		for dx in [3.4, 10.6]:
			b.box(Vector3(x0 + dx, 1.8, 0), Vector3(0.1, 1.9, 3.06), Color(0.55, 0.1, 0.1))                      # door seams
		b.box(Vector3(x0 + 7, 3.35, 0), Vector3(13.8, 0.36, 2.8), Color(0.5, 0.5, 0.53))
		for vx in [2.5, 5.0, 8.5, 11.0]:
			b.box(Vector3(x0 + vx, 3.65, 0), Vector3(0.7, 0.3, 0.9), steel)                                       # roof vents
		for sz in [-1.0, 1.0]:
			b.box(Vector3(x0 + 7, 1.05, sz * 1.52), Vector3(13.6, 0.12, 0.05), Color(0.3, 0.05, 0.05))           # a skirt rail
	b.box(Vector3(29.25, 1.4, 0.9), Vector3(0.06, 0.22, 0.3), Color(1.0, 0.95, 0.7, 0.2))
	b.box(Vector3(29.25, 1.4, -0.9), Vector3(0.06, 0.22, 0.3), Color(1.0, 0.95, 0.7, 0.2))
	b.box(Vector3(29.25, 0.8, 0), Vector3(0.1, 0.12, 2.6), Color(0.3, 0.3, 0.32))                                  # buffer beam
	for sz in [-1.0, 1.0]:
		_ball(b, Vector3(29.3, 0.8, sz * 0.9), 0.14, Color(0.65, 0.65, 0.68))
	return b.mesh()

# Freight: a red "Bardotka" diesel, coal hoppers, box vans, a tank wagon and an army flat with a tarped tank.
static func _freight_mesh() -> ArrayMesh:
	var b := _MB.new()
	b.box(Vector3(8, 0.55, 0), Vector3(15, 0.7, 2.6), Color(0.1, 0.09, 0.1))
	b.box(Vector3(8, 2.1, 0), Vector3(16, 2.4, 3.0), Color(0.72, 0.14, 0.12))
	b.box(Vector3(8, 1.9, 0), Vector3(16.04, 0.32, 3.04), Color(0.92, 0.86, 0.7))
	for wx in [0.9, 15.1]:
		b.box(Vector3(wx, 2.75, 0), Vector3(1.2, 0.6, 3.04), Color(0.15, 0.18, 0.24))
	b.box(Vector3(8, 3.4, 0), Vector3(14, 0.3, 2.6), Color(0.4, 0.4, 0.42))
	var x := -0.8
	var kinds := ["coal", "coal", "van", "tank", "army", "van", "coal", "van"]
	for kd in kinds:
		var cx := x - 5.6
		b.box(Vector3(cx, 0.5, 0), Vector3(10.5, 0.5, 2.5), Color(0.1, 0.09, 0.1))
		match kd:
			"coal":
				b.box(Vector3(cx, 1.6, 0), Vector3(10.4, 1.8, 2.9), Color(0.3, 0.27, 0.26))
				b.box(Vector3(cx, 2.55, 0), Vector3(10.0, 0.2, 2.6), Color(0.08, 0.08, 0.09))
			"van":
				b.box(Vector3(cx, 2.0, 0), Vector3(10.4, 2.6, 2.9), Color(0.45, 0.24, 0.17))
				b.box(Vector3(cx, 3.35, 0), Vector3(10.4, 0.12, 2.7), Color(0.35, 0.33, 0.34))
			"tank":
				var cyl := CylinderMesh.new()
				cyl.top_radius = 1.3
				cyl.bottom_radius = 1.3
				cyl.height = 10.0
				cyl.radial_segments = 10
				b.prim(cyl, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(cx, 2.1, 0)), Color(0.55, 0.55, 0.58))
			"army":
				b.box(Vector3(cx, 0.85, 0), Vector3(10.4, 0.25, 2.9), Color(0.3, 0.3, 0.26))
				b.box(Vector3(cx, 1.55, 0), Vector3(6.5, 1.2, 3.0), Color(0.32, 0.36, 0.22))
				b.box(Vector3(cx + 0.4, 2.45, 0), Vector3(2.6, 0.7, 2.0), Color(0.3, 0.34, 0.2))
				b.box(Vector3(cx + 3.6, 2.45, 0), Vector3(4.2, 0.16, 0.16), Color(0.28, 0.3, 0.2))
		x -= 11.3
	return b.mesh()

# Tatra 148 of the Czechoslovak army, olive with a canvas cover.
static func _truck_mesh() -> ArrayMesh:
	var b := _MB.new()
	var olive := Color(0.33, 0.38, 0.22)
	var dark := Color(0.12, 0.12, 0.1)
	b.box(Vector3(4.2, 0.75, 0), Vector3(8.4, 0.5, 2.2), dark)
	b.box(Vector3(7.5, 1.35, 0), Vector3(1.4, 1.1, 2.2), olive)                                  # bonnet
	b.box(Vector3(8.25, 1.35, 0), Vector3(0.08, 0.7, 1.7), dark)                                  # radiator grille
	b.box(Vector3(6.2, 1.75, 0), Vector3(1.6, 1.9, 2.4), olive)                                   # cab
	b.box(Vector3(6.75, 2.1, 0), Vector3(0.5, 0.7, 2.44), Color(0.2, 0.26, 0.32))                 # windscreen / side windows
	b.box(Vector3(6.1, 2.1, 0), Vector3(0.9, 0.62, 2.46), Color(0.2, 0.26, 0.32))
	b.box(Vector3(6.2, 2.85, 0), Vector3(1.7, 0.1, 2.5), Color(0.28, 0.32, 0.2))                  # cab roof
	b.box(Vector3(2.7, 2.0, 0), Vector3(4.6, 2.3, 2.45), Color(0.4, 0.42, 0.3))                   # the canvas load
	for ribs in 5:
		b.box(Vector3(0.7 + ribs * 0.95, 3.18, 0), Vector3(0.08, 0.1, 2.5), Color(0.3, 0.32, 0.22))   # canvas ribs
	b.box(Vector3(8.3, 0.7, 0), Vector3(0.18, 0.2, 2.4), Color(0.3, 0.3, 0.32))                   # bumper
	for sz in [-1.0, 1.0]:
		b.box(Vector3(8.2, 1.5, sz * 0.8), Vector3(0.08, 0.2, 0.28), Color(1.0, 0.95, 0.7, 0.2))   # headlights
		b.box(Vector3(5.55, 2.3, sz * 1.27), Vector3(0.12, 0.2, 0.12), dark)                       # mirrors
	_cap(b, Vector3(5.1, 2.9, 1.0), 0.07, 1.1, Color(0.2, 0.2, 0.2))                               # exhaust stack
	for wx in [1.6, 3.0, 7.0]:
		for sz in [-1.0, 1.0]:
			_wheel(b, Vector3(wx, 0.5, sz * 1.18), 0.5, 0.3, Color(0.07, 0.07, 0.07), Color(0.33, 0.36, 0.22))
	return b.mesh()

# Karosa ŠM 11 of ČSAD, cream with a red skirt.
static func _bus_mesh() -> ArrayMesh:
	var b := _MB.new()
	b.box(Vector3(5.5, 1.85, 0), Vector3(11, 2.3, 2.5), Color(0.93, 0.87, 0.68))
	b.box(Vector3(5.5, 0.95, 0), Vector3(11.02, 0.5, 2.52), Color(0.78, 0.16, 0.12))
	b.box(Vector3(5.6, 2.25, 0), Vector3(10.4, 0.85, 2.54), Color(1.0, 0.75, 0.45, 0.55))
	for k in 9:
		b.box(Vector3(0.9 + k * 1.1, 2.25, 0), Vector3(0.12, 0.9, 2.58), Color(0.93, 0.87, 0.68))     # window pillars
	b.box(Vector3(5.5, 3.05, 0), Vector3(10.8, 0.2, 2.3), Color(0.6, 0.6, 0.6))
	b.box(Vector3(5.5, 1.35, 0), Vector3(11.04, 0.06, 2.54), Color(0.6, 0.1, 0.08))                   # a trim line
	b.box(Vector3(10.95, 1.3, 0), Vector3(0.12, 0.3, 2.3), Color(0.35, 0.35, 0.37))                   # bumpers
	b.box(Vector3(0.05, 1.3, 0), Vector3(0.12, 0.3, 2.3), Color(0.35, 0.35, 0.37))
	b.box(Vector3(10.98, 2.0, 0), Vector3(0.06, 1.0, 2.2), Color(0.22, 0.28, 0.34))                   # the big windscreen
	b.box(Vector3(10.98, 2.85, 0), Vector3(0.06, 0.25, 1.6), Color(1.0, 0.85, 0.4, 0.4))              # destination board (lit)
	for sz in [-1.0, 1.0]:
		b.box(Vector3(10.98, 1.15, sz * 0.9), Vector3(0.06, 0.2, 0.3), Color(1.0, 0.95, 0.7, 0.2))    # headlights
		b.box(Vector3(0.0, 1.15, sz * 0.9), Vector3(0.06, 0.2, 0.3), Color(0.9, 0.1, 0.1, 0.2))        # tail lights
		b.box(Vector3(10.3, 2.2, sz * 1.38), Vector3(0.1, 0.3, 0.08), Color(0.1, 0.1, 0.12))          # mirror arms
	b.box(Vector3(9.4, 1.6, 1.27), Vector3(1.1, 1.9, 0.06), Color(0.2, 0.26, 0.32))                   # the door
	for wx in [2.3, 8.6]:
		for sz in [-1.0, 1.0]:
			_wheel(b, Vector3(wx, 0.5, sz * 1.18), 0.5, 0.3, Color(0.07, 0.07, 0.07), Color(0.7, 0.7, 0.72))
	return b.mesh()

# MiG-21 silhouette: fuselage, delta wing, fin, a glowing nozzle.
static func _jet_mesh() -> ArrayMesh:
	var b := _MB.new()
	var metal := Color(0.6, 0.62, 0.66)
	b.box(Vector3(0, 0, 0), Vector3(9, 0.9, 0.9), metal)
	b.box(Vector3(5.0, 0, 0), Vector3(1.2, 0.55, 0.55), Color(0.35, 0.36, 0.4))
	var nose := CylinderMesh.new()                                                                       # an intake cone and a nose probe
	nose.top_radius = 0.02
	nose.bottom_radius = 0.38
	nose.height = 1.6
	nose.radial_segments = 8
	b.prim(nose, Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(4.9, 0, 0)), Color(0.55, 0.57, 0.62))
	_cap(b, Vector3(6.0, 0, 0), 0.015, 1.4, Color(0.3, 0.3, 0.32), 0, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2.0))
	_ball(b, Vector3(2.4, 0.55, 0), 0.4, Color(0.3, 0.5, 0.6, 1.0), 0, Vector3.ZERO, Vector3(2.4, 0.9, 0.8))   # the canopy
	var wing := PrismMesh.new()
	wing.size = Vector3(7.0, 5.0, 0.15)
	b.prim(wing, Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(-1.4, 0, 0)), metal)
	for sz in [-1.0, 1.0]:
		_cap(b, Vector3(-2.2, -0.12, sz * 1.5), 0.13, 1.6, Color(0.5, 0.52, 0.56), 0, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI / 2.0))   # a drop tank under each wing
		b.box(Vector3(-2.2, 0.05, sz * 2.45), Vector3(0.9, 0.08, 0.3), Color(0.85, 0.12, 0.1))      # red star-ish wing-tip marking
	var fin := PrismMesh.new()
	fin.size = Vector3(2.2, 1.7, 0.12)
	fin.left_to_right = 0.0
	b.prim(fin, Transform3D(Basis(), Vector3(-3.4, 1.2, 0)), metal)
	b.box(Vector3(-3.6, 1.0, 0.07), Vector3(0.5, 0.5, 0.02), Color(0.85, 0.12, 0.1))                 # a red marking on the fin
	b.box(Vector3(-4.55, 0, 0), Vector3(0.12, 0.6, 0.6), Color(1.0, 0.55, 0.2, 0.1))
	return b.mesh()

# A crow: body, head, tail and two wings (parts 1 and 2) that flap in the figure shader.
static func _bird_mesh() -> ArrayMesh:
	var b := _MB.new()
	var black := Color(0.09, 0.08, 0.1)
	_ball(b, Vector3(0, 0, 0), 0.07, black, 0, Vector3.ZERO, Vector3(2.0, 0.8, 0.9))
	_ball(b, Vector3(0.16, 0.025, 0), 0.04, black)
	b.box(Vector3(0.22, 0.015, 0), Vector3(0.06, 0.02, 0.03), Color(0.32, 0.3, 0.26))
	b.box(Vector3(-0.2, 0.0, 0), Vector3(0.12, 0.015, 0.1), black)
	b.box(Vector3(-0.27, 0.0, 0), Vector3(0.05, 0.012, 0.07), black)
	for s_ in [-1.0, 1.0]:
		b.box(Vector3(-0.01, 0.02, s_ * 0.2), Vector3(0.17, 0.018, 0.32), black, 1 if s_ < 0.0 else 2, Vector3(0, 0.02, s_ * 0.04), Basis(Vector3.RIGHT, -s_ * 0.0))
		b.box(Vector3(-0.1, 0.02, s_ * 0.33), Vector3(0.1, 0.015, 0.12), black, 1 if s_ < 0.0 else 2, Vector3(0, 0.02, s_ * 0.04))     # a feathered tip
	return b.mesh()

static func _glow_quad() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

# ------------------------------------------------------------------ batching

func _shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m

func _batch(key: String, mesh: Mesh, mat: Material) -> void:
	if not _batches.has(key):
		_batches[key] = {"mesh": mesh, "mat": mat, "xf": [], "cu": []}

var _vrng := RandomNumberGenerator.new()      # which kind of person: its own generator, so the layout (_rng) stays as it was

func _put(key: String, pos: Vector3, scale_f: Variant = 1.0, euler := Vector3.ZERO, cu := Vector4.ZERO) -> int:
	if key == "person":
		var r := _vrng.randf()
		key = "person_f" if r < 0.3 else ("person_c" if r < 0.55 else "person")
	var b: Dictionary = _batches[key]
	var sc: Vector3 = Vector3.ONE * scale_f if scale_f is float or scale_f is int else scale_f
	var xf := Transform3D(Basis.from_euler(euler) * Basis.from_scale(sc), pos)
	b.xf.append(xf)
	b.cu.append(cu)
	return b.xf.size() - 1

func _flush() -> void:
	for key in _batches:
		var b: Dictionary = _batches[key]
		var count: int = b.xf.size()
		if count == 0 or b.mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = b.mesh
		mm.instance_count = count
		for i in count:
			mm.set_instance_transform(i, b.xf[i])
			var cu: Vector4 = b.cu[i]
			mm.set_instance_custom_data(i, Color(cu.x, cu.y, cu.z, cu.w))
		# vertex shaders move instances far from where they were put: never cull by the static bounds
		mm.custom_aabb = AABB(Vector3(-450, -20, -260), Vector3(1400, 180, 259))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Amb_" + key
		mmi.multimesh = mm
		mmi.material_override = b.mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		b["mm"] = mm
	for pair in [[_far, false, "AmbFar"], [_near, true, "AmbNear"]]:
		var m := (pair[0] as _MB).mesh()
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = pair[2]
		mi.mesh = m
		var mat := _prop_mat
		if pair[1]:
			mat = _prop_mat.duplicate() as ShaderMaterial
			mat.next_pass = Art.outline_material(0.012)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

# ------------------------------------------------------------------ build

func _build() -> void:
	var t0 := Time.get_ticks_msec()
	_lap_t = t0
	_rng.seed = 841984
	_vrng.seed = 7777
	_prop_mat = _shader_mat("res://shaders/ambient_prop.gdshader")
	# cars, buses, tractors and trains vanish in the gap of the far road / railway round Milan's green instead of driving across it (Rich 2026-11-24)
	_prop_mat.set_shader_parameter("hide_box", Vector4(MilanRescue.GX - MILAN_CLEAR, MilanRescue.GX + MILAN_CLEAR, RAIL_Z - 6.0, ROAD_Z + 4.0))
	var outline := _shader_mat("res://shaders/ambient_figure_outline.gdshader")
	_fig_mat = _shader_mat("res://shaders/ambient_figure.gdshader")
	_fig_mat.next_pass = outline
	_hen_mat = _shader_mat("res://shaders/ambient_figure.gdshader")
	_hen_mat.set_shader_parameter("palette", 1)
	_hen_mat.next_pass = outline
	_cloth_mat = _shader_mat("res://shaders/ambient_cloth.gdshader")
	_smoke_mat = _shader_mat("res://shaders/ambient_smoke.gdshader")
	_glow_mat = _shader_mat("res://shaders/ambient_glow.gdshader")
	_win_mat = _shader_mat("res://shaders/ambient_window.gdshader")
	for model in ["car_teal", "car_pink", "tractor", "cow", "drone", "mothership"]:
		_batch(model, bake(model), _prop_mat)
		_lap(model)
	_batch("railcar", _railcar_mesh(), _prop_mat)
	_batch("freight", _freight_mesh(), _prop_mat)
	_batch("truck", _truck_mesh(), _prop_mat)
	_batch("bus", _bus_mesh(), _prop_mat)
	_batch("jet", _jet_mesh(), _prop_mat)
	_batch("person", _person_mesh("man"), _fig_mat)
	_batch("person_f", _person_mesh("woman"), _fig_mat)
	_batch("person_c", _person_mesh("cap"), _fig_mat)
	_batch("dog", _dog_mesh(), _fig_mat)
	_batch("hen", _hen_mesh(), _hen_mat)
	_batch("bird", _bird_mesh(), _fig_mat)
	var wire := QuadMesh.new()
	wire.subdivide_width = 16
	_batch("wire", wire, _cloth_mat)
	var cloth := QuadMesh.new()
	cloth.subdivide_width = 6
	cloth.subdivide_depth = 3
	_batch("cloth", cloth, _cloth_mat)
	_batch("smoke", QuadMesh.new(), _smoke_mat)
	_batch("glow", _glow_quad(), _glow_mat)
	_batch("window", QuadMesh.new(), _win_mat)
	_lap("bake")
	_scan_skyline()
	_gardens()
	_lap("gardens")
	_far_rows()
	_lap("far_rows")
	_chimneys()
	_lap("chimneys")
	_field_and_railway()
	_lap("field")
	_estate_roofs()
	_square()
	_sky()
	_birds()
	_power_line()
	_explosion_pool()
	_lap("sky")
	_flush()
	_lap("flush")
	_build_ms = Time.get_ticks_msec() - t0

# The skyline slabs are plain boxes 20-34 m tall at z -20..-26 (Level._skyline).
var _lap_t := 0
func _lap(what: String) -> void:
	var now := Time.get_ticks_msec()
	if _stats:
		print("AMBIENT build %s %d ms" % [what, now - _lap_t])
	_lap_t = now

func _scan_skyline() -> void:
	for ch in level.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is BoxMesh:
			var s: Vector3 = ((ch as MeshInstance3D).mesh as BoxMesh).size
			var p: Vector3 = (ch as Node3D).position
			if s.y >= 19.0 and p.z <= -19.0 and p.z >= -27.0:
				_slabs.append({"x": p.x, "w": s.x, "h": s.y - 0.5, "d": s.z, "z": p.z})

func _clear_of_slabs(x: float, margin: float) -> bool:
	for s in _slabs:
		if absf(x - s.x) < s.w / 2.0 + margin:
			return false
	return true

func _ph() -> float:
	return _rng.randf() * 0.999

# ------------------------------------------------------------------ villa district: back gardens and side streets

func _gardens() -> void:
	var xs: Array = level._family_xs()
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] > 14.0:
			continue
		var gx: float = (xs[i] + xs[i + 1]) / 2.0
		if level._is_side_gap(gx):
			_side_street_life(gx)
		else:
			_backyard_life(gx)

func _backyard_life(gx: float) -> void:
	var wood := Color(0.45, 0.36, 0.3)
	if _rng.randf() < 0.65:
		# washing on the line: the war can wait, the sheets cannot
		var z := _rng.randf_range(-5.4, -4.7)
		var x0 := gx - 2.2
		var x1 := gx + 2.2
		for px in [x0, x1]:
			_near.box(Vector3(px, 0.97, z), Vector3(0.09, 1.95, 0.09), wood)
		_near.box(Vector3(gx, 1.88, z), Vector3(x1 - x0, 0.025, 0.025), Color(0.85, 0.85, 0.82))
		var items := [[0.55, 0.62, -1], [1.1, 0.9, 10], [0.16, 0.32, -1], [0.5, 0.8, 8], [0.36, 0.3, 9], [0.55, 0.62, -1], [0.16, 0.32, -1]]
		var x := x0 + 0.35
		while x < x1 - 0.3:
			var it: Array = items[_rng.randi() % items.size()]
			var w: float = it[0]
			var h: float = it[1]
			if x + w > x1 - 0.15:
				break
			var vv: int = it[2] if it[2] >= 0 else _rng.randi() % 8
			_put("cloth", Vector3(x + w / 2.0, 1.88 - h / 2.0, z), Vector3(w, h, 1.0), Vector3.ZERO, Vector4(1, vv + _ph(), _rng.randf_range(1.4, 2.4), _rng.randf_range(0.1, 0.18)))
			x += w + _rng.randf_range(0.12, 0.3)
		if _rng.randf() < 0.45:
			_tripo_person(Vector3(gx + _rng.randf_range(-1.6, 1.6), 0, z - 0.45), 0.0)
	if _rng.randf() < 0.5:
		for k in _rng.randi_range(3, 6):
			var hx := gx + _rng.randf_range(-2.3, 2.3)
			var hz := _rng.randf_range(-8.3, -6.0)
			var variant := _rng.randi() % 3
			if _rng.randf() < 0.35:
				var rng_x := _rng.randf_range(1.2, 2.6)
				_put("hen", Vector3(hx - rng_x / 2.0, 0, hz), 0.9, Vector3(0, _rng.randf_range(-0.4, 0.4), 0), Vector4(9, variant + _ph(), _rng.randf_range(1.6, 2.6), rng_x))
			else:
				_put("hen", Vector3(hx, 0, hz), 0.9, Vector3(0, _rng.randf_range(-PI, PI), 0), Vector4(16, variant + _ph(), 1, 0))
	if _rng.randf() < 0.35:
		# the dog runs up and down the back hedge, barking at the sky
		var dz := -8.8
		_put("dog", Vector3(gx - 2.3, 0, dz), 1.0, Vector3.ZERO, Vector4(3, _ph(), _rng.randf_range(2.6, 3.6), 4.4))
		var kx := gx + _rng.randf_range(-2.0, 2.0)
		_near.box(Vector3(kx, 0.33, -9.05), Vector3(0.8, 0.66, 0.6), Color(0.55, 0.38, 0.22))
		_near.box(Vector3(kx, 0.72, -9.05), Vector3(0.95, 0.12, 0.72), Color(0.6, 0.18, 0.15))
		_near.box(Vector3(kx, 0.25, -8.74), Vector3(0.3, 0.38, 0.02), Color(0.08, 0.06, 0.06))
	var r := _rng.randf()
	var pz := _rng.randf_range(-7.8, -6.4)
	if r < 0.22:
		_tripo_person(Vector3(gx + _rng.randf_range(-2.0, 2.0), 0, pz), 0.0)
	elif r < 0.36:
		_tripo_person(Vector3(gx + _rng.randf_range(-1.5, 1.5), 0, pz), 0.0)
	elif r < 0.55:
		_tripo_person(Vector3(gx - 2.2, 0, pz), 4.4, _rng.randf_range(2.8, 3.8))

# Panicking townsperson in a back garden or side street: the same textured Tripo sprint pose as the neighbours (the baked doll looked like a toy
# next to them). Static ones wave on the spot; with `range` > 0 the figure paces back and forth along +X like the old motion mode 9.
func _tripo_person(pos: Vector3, range_m: float, speed := 3.0) -> void:
	_rng.randi()      # the old doll drew its variant and phase here: keep the layout generator in step
	_ph()
	var pick: String = CrowdPerson.MODELS[_vrng.randi() % CrowdPerson.MODELS.size()]
	var model := Art.model(pick + "_panic", false)
	if model == null:
		return
	for m in model.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder := Node3D.new()
	holder.position = pos
	holder.add_to_group("garden_people")
	holder.add_child(model)
	model.rotation.y = -PI / 2.0
	level.add_child(holder)
	var bob := create_tween().set_loops()
	bob.tween_property(model, "position:y", 0.06, 0.18).set_trans(Tween.TRANS_SINE)
	bob.tween_property(model, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_SINE)
	if range_m > 0.0:
		var x0 := pos.x
		var tw := create_tween().set_loops()
		tw.tween_property(holder, "position:x", x0 + range_m, range_m / speed)
		tw.tween_callback(func(): model.rotation.y = PI / 2.0)
		tw.tween_property(holder, "position:x", x0, range_m / speed)
		tw.tween_callback(func(): model.rotation.y = -PI / 2.0)

# A side street seen between two houses: a car creeps to the junction, sees the aliens and reverses away;
# a tractor potters about, someone runs, a drone patrols with its search cone.
func _side_street_life(gx: float) -> void:
	var car := "car_teal" if _rng.randf() < 0.5 else "car_pink"
	var car_cu := Vector4(2, _ph(), _rng.randf_range(6.0, 8.0), 38.0)
	if absf(gx - MilanRescue.GX) > 1.0:      # (Milan's alley, where the hero fights, has no creeping car and no tractor)
		_put(car, Vector3(gx - 1.25, 0, -62.0), 1.0, FACING_CAMERA, car_cu)
		_put("tractor", Vector3(gx + 1.25, 0, -58.0), 0.95, FACING_CAMERA, Vector4(3, _ph(), 2.0, 16.0))
	_tripo_person(Vector3(gx + _rng.randf_range(-0.8, 0.8), 0, -46.0), 14.0, 3.6)
	if absf(gx - MilanRescue.GX) > 1.0:      # (the girl who just stood in Milan's alley, in the middle of the fight, is gone)
		_tripo_person(Vector3(gx + 1.9, 0, -27.0), 0.0)
	_drone(Vector3(gx, 7.5, -38.0), 4.0, 0.35)

# A patrol drone circling with a pink search cone under it (both move with the same shader motion).
func _drone(pos: Vector3, radius: float, speed: float) -> void:
	var sc := 1.5
	var ph := _ph()
	var cu := Vector4(5, ph, speed, radius / sc)
	_put("drone", pos, sc, Vector3.ZERO, cu)
	var beam_len := pos.y - 0.5
	_put("glow", pos + Vector3(0, -0.5, 0), Vector3(3.0, beam_len, 1.0), Vector3.ZERO, Vector4(5 + 32 * roundf(sc * 4.0), 4 + ph, speed, radius / sc))

# ------------------------------------------------------------------ the far rows: windows, blackout, aerials

var _houses: Array = []

# Meshes of the houses only: the level's other children (props, people, ground pieces) are not searched.
func _find(pattern: String) -> Array:
	if _houses.is_empty():
		for ch in level.get_children():
			if ch is Node3D and not (ch is MeshInstance3D) and (ch as Node3D).position.z <= -1.4 and ch.get_child_count() > 20:
				_houses.append(ch)
	var out: Array = []
	for h in _houses:
		out.append_array((h as Node).find_children(pattern, "MeshInstance3D", true, false))
	return out

func _far_rows() -> void:
	var panes: Array = []     # [centre, size, front z, scale]
	for nd in _find("winglass*"):
		var mi := nd as MeshInstance3D
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		if mi.global_transform.basis.z.normalized().z > 0.7:
			panes.append([bb.get_center(), Vector2(bb.size.x, bb.size.y), bb.end.z, mi.global_transform.basis.y.length()])
	# the "kostka" cubes have no separate panes: use their window slots (Level._slots) from the house's own transform
	for nd in _find("balcglass"):
		var house := (nd as Node3D).get_parent() as Node3D
		if house == null:
			continue
		var hx := house.global_transform
		if hx.basis.z.normalized().z < 0.7:
			continue
		var k := hx.basis.y.length()
		for sl in level._slots("house_kostka"):
			var c := hx * Vector3(sl[0], sl[1] + 0.8, 0.2)
			panes.append([c, Vector2(1.3, 1.6) * k, c.z, k])
	for pn in panes:
		var c: Vector3 = pn[0]
		var size: Vector2 = pn[1]
		var front: float = pn[2]
		if c.z > -8.0 or c.x < 1.0:
			continue
		var r := _rng.randf()
		if r < 0.55:
			# civil defence ordered a blackout: rooms go dark and light up again on their own
			_put("window", Vector3(c.x, c.y, front + 0.02), Vector3(size.x * 0.98, size.y * 0.98, 1.0), Vector3.ZERO, Vector4(0, _ph(), _rng.randf_range(5.0, 18.0), _rng.randf_range(0.35, 0.65)))
		if r > 0.3 and r < 0.7:
			# somebody watching the invasion from the window (and ducking now and then)
			_put("person", Vector3(c.x + _rng.randf_range(-0.15, 0.15), c.y - size.y / 2.0 + 0.04, front + 0.12), 0.95 * float(pn[3]), FACING_CAMERA, Vector4(12, _rng.randi() % 8 + _ph(), 1, 0))
	# a man on the roof turning his aerial (Austrian TV comes in better during an invasion)
	var aerial := bake("antenna")
	for nd in _find("roof"):
		var mi := nd as MeshInstance3D
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		var c := bb.get_center()
		if c.z > -10.0 or c.x < 1.0 or _rng.randf() > 0.4:
			continue
		var top := bb.end.y
		_far.merge(aerial, Transform3D(Basis().scaled(Vector3.ONE * 0.32), Vector3(c.x + 1.1, top - 0.25, c.z)))
		_put("person", Vector3(c.x + 0.45, top - 0.12, c.z + 0.1), 1.0, FACING_CAMERA, Vector4(13, _rng.randi() % 8 + _ph(), 1, 0))

func _chimneys() -> void:
	var found: Array = _find("chimcap*")
	found.append_array(_find("chimney*"))
	for nd in found:
		var mi := nd as MeshInstance3D
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		if bb.get_center().x < 1.0 or bb.get_center().z > -2.0 or _rng.randf() > 0.45:
			continue
		var top := Vector3(bb.get_center().x, bb.end.y + 0.2, bb.get_center().z)
		var ph := _ph()
		for k in 3:
			_put("smoke", top, 1.0, Vector3.ZERO, Vector4(0, fmod(ph + k / 3.0, 1.0), 7.0, 6.0))

# ------------------------------------------------------------------ the wide field: road, railway, cows

const ROAD_Z := -37.0
const RAIL_Z := -46.0
const MILAN_CLEAR := 8.0      # half width of the stretch round Milan's alley without the far road and the railway

func _field_and_railway() -> void:
	var x0 := -200.0
	var x1 := 700.0
	var cx := (x0 + x1) / 2.0
	var span_x := x1 - x0
	# the far road and the railway do not cross Milan's alley (the hero fights in it, a road and an embankment across it looked wrong): both stop short of it
	var gap_a := MilanRescue.GX - MILAN_CLEAR
	var gap_b := MilanRescue.GX + MILAN_CLEAR
	_far.box(Vector3((x0 + gap_a) / 2.0, 0.015, ROAD_Z), Vector3(gap_a - x0, 0.03, 4.4), Color(0.32, 0.3, 0.35))
	_far.box(Vector3((gap_b + x1) / 2.0, 0.015, ROAD_Z), Vector3(x1 - gap_b, 0.03, 4.4), Color(0.32, 0.3, 0.35))
	var gaps: Array = []
	var xs: Array = level._family_xs()
	for i in xs.size() - 1:
		var gx: float = (xs[i] + xs[i + 1]) / 2.0
		if xs[i + 1] - xs[i] <= 14.0 and level._is_side_gap(gx):
			gaps.append(gx)
	# the railway embankment, broken by a small steel bridge where a side street passes under it
	var segs: Array = [[x0, gap_a], [gap_b, x1]]
	for gx in gaps:
		if absf(gx - MilanRescue.GX) < 1.0:
			continue
		var out: Array = []
		for s in segs:
			if gx > s[0] and gx < s[1]:
				out.append([s[0], gx - 7.0])
				out.append([gx + 7.0, s[1]])
			else:
				out.append(s)
		segs = out
		_far.box(Vector3(gx, 1.0, RAIL_Z), Vector3(14.0, 0.8, 5.6), Color(0.2, 0.22, 0.26))
		_far.box(Vector3(gx, 1.75, RAIL_Z + 2.7), Vector3(14.0, 0.7, 0.12), Color(0.24, 0.26, 0.3))
		_far.box(Vector3(gx, 1.75, RAIL_Z - 2.7), Vector3(14.0, 0.7, 0.12), Color(0.24, 0.26, 0.3))
	for s in segs:
		var sx: float = (s[0] + s[1]) / 2.0
		var sl: float = s[1] - s[0]
		_far.box(Vector3(sx, 0.6, RAIL_Z), Vector3(sl, 1.2, 7.0), Color(0.42, 0.37, 0.38))
		_far.box(Vector3(sx, 1.26, RAIL_Z), Vector3(sl, 0.12, 5.4), Color(0.5, 0.46, 0.45))
	for seg in [[x0, gap_a], [gap_b, x1]]:
		var rcx: float = (seg[0] + seg[1]) / 2.0
		for tz in [1.0, -1.2]:
			for rz in [-0.72, 0.72]:
				_far.box(Vector3(rcx, 1.38, RAIL_Z + tz + rz), Vector3(seg[1] - seg[0], 0.12, 0.08), Color(0.25, 0.24, 0.27))
	var px := x0 + 10.0
	while px < x1:
		if px < gap_a or px > gap_b:
			_far.box(Vector3(px, 3.5, RAIL_Z + 4.0), Vector3(0.18, 7.0, 0.18), Color(0.4, 0.33, 0.28))
			_far.box(Vector3(px, 6.7, RAIL_Z + 4.0), Vector3(0.12, 0.12, 1.6), Color(0.4, 0.33, 0.28))
		px += 45.0
	# trains: a motor railcar one way, a long slow freight the other
	_put("railcar", Vector3(-350, 1.44, RAIL_Z + 1.0), 1.0, Vector3.ZERO, Vector4(1, 0.15, 15.0, 1250.0))
	_put("freight", Vector3(900, 1.44, RAIL_Z - 1.2), 1.0, Vector3(0, PI, 0), Vector4(1, 0.25, 8.0, 1250.0))
	# road traffic: Škodas, tractors, a bus and an army convoy driving away from it all
	var lane_a := ROAD_Z + 0.8
	var lane_b := ROAD_Z - 0.8
	var span := 900.0
	_put("car_teal", Vector3(x0, 0, lane_a), 1.0, Vector3.ZERO, Vector4(1, 0.05, 13.0, span))
	_put("car_pink", Vector3(x0, 0, lane_a), 1.0, Vector3.ZERO, Vector4(1, 0.8, 15.0, span))
	_put("tractor", Vector3(x0, 0, lane_a), 1.0, Vector3.ZERO, Vector4(1, 0.55, 4.0, span))
	_put("bus", Vector3(x0, 0, lane_a), 1.0, Vector3.ZERO, Vector4(1, 0.35, 11.0, span))
	for k in 4:
		_put("truck", Vector3(x0, 0, lane_a), 1.0, Vector3.ZERO, Vector4(1, 0.2 - k * 11.0 / span, 9.0, span))
	_put("car_pink", Vector3(x1, 0, lane_b), 1.0, Vector3(0, PI, 0), Vector4(1, 0.2, 12.0, span))
	_put("car_teal", Vector3(x1, 0, lane_b), 1.0, Vector3(0, PI, 0), Vector4(1, 0.65, 14.0, span))
	_put("tractor", Vector3(x1, 0, lane_b), 1.0, Vector3(0, PI, 0), Vector4(1, 0.1, 3.5, span))
	_put("bus", Vector3(x1, 0, lane_b), 1.0, Vector3(0, PI, 0), Vector4(1, 0.9, 10.0, span))
	# cows on the meadow in front of the road (between the prefab blocks), one in a panic, one abducted
	var spots: Array = []
	var x := 152.0 + Level.EX
	while x < 392.0 + Level.EX + Level.ES:
		if _clear_of_slabs(x, 4.0):
			spots.append(x)
		x += 9.0
	for i in range(spots.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	var used := 0
	for sx in spots:
		var cz := _rng.randf_range(-34.5, -31.5)
		match used:
			0:
				# the beam lifts a cow, the saucer has a look at it - and drops it again
				_put("cow", Vector3(sx, 0, -33.5), 1.0, Vector3.ZERO, Vector4(6, _ph(), 1, 11.0))
				_put("drone", Vector3(sx, 13.6, -33.5), 4.0, Vector3.ZERO, Vector4(8, _ph(), 1, 0))
				_put("glow", Vector3(sx, 12.0, -33.5), Vector3(4.5, 12.0, 1.0), Vector3.ZERO, Vector4(0, 1 + _ph(), 0, 0))
			1:
				_put("cow", Vector3(sx - 8.0, 0, cz), 1.0, Vector3.ZERO, Vector4(9, _ph(), 3.4, 16.0))
			2, 3:
				_hay_fire(Vector3(sx, 0, cz - 4.0 - _rng.randf() * 2.0))
			_:
				pass      # no grazing cows on the meadow behind the village (review: they do not belong there); the abduction gag above stays
		used += 1
	# people running away across the meadow
	for k in 4:
		var rx := 160.0 + Level.EX + k * 100.0
		var dir := 1.0 if k % 2 == 0 else -1.0
		_put("person", Vector3(rx if dir > 0.0 else rx + 110.0, 0, -30.8 - k * 0.6), 1.0, Vector3(0, 0.0 if dir > 0.0 else PI, 0), Vector4(1, _rng.randi() % 8 + _ph(), _rng.randf_range(3.2, 4.4), 110.0))

func _hay_fire(p: Vector3) -> void:
	_far.merge(bake("hay"), Transform3D(Basis().scaled(Vector3.ONE * 1.1), p), Color(0.55, 0.42, 0.35))
	_put("glow", p + Vector3(0, 1.9, 0.7), 3.6, Vector3.ZERO, Vector4(0, 3 + _ph(), 0, 0))
	var ph := _ph()
	for k in 5:
		_put("smoke", p + Vector3(0, 1.8, 0), 2.6, Vector3.ZERO, Vector4(1, fmod(ph + k / 5.0, 1.0), 9.0, 14.0))

# ------------------------------------------------------------------ prefab-estate skyline: lamps, flags, watchers

func _estate_roofs() -> void:
	for s in _slabs:
		var front: float = s.z + s.d / 2.0 + 0.05
		var floors := int(s.h / 2.8)
		for k in 14:
			var wx: float = s.x + snappedf(_rng.randf_range(-s.w / 2.0 + 1.2, s.w / 2.0 - 1.2), 1.35)
			var wy := 1.6 + _rng.randi_range(0, maxi(floors - 2, 0)) * 2.8
			_put("window", Vector3(wx, wy, front), Vector3(0.95, 0.85, 1.0), Vector3.ZERO, Vector4(1, _ph(), _rng.randf_range(6.0, 22.0), _rng.randf_range(0.35, 0.7)))
		var roof: float = s.h + 0.4
		if _rng.randf() < 0.65:
			var fx: float = s.x - s.w * 0.3
			for k in 2:
				var pole := Vector3(fx + k * 3.4, roof, front - 0.7)
				_far.box(pole + Vector3(0, 2.4, 0), Vector3(0.12, 4.8, 0.12), Color(0.7, 0.7, 0.72))
				_put("cloth", pole + Vector3(1.36, 3.9, 0), Vector3(2.6, 1.7, 1.0), Vector3.ZERO, Vector4(0, k + _ph(), _rng.randf_range(3.0, 4.0), 0.12))
		if _rng.randf() < 0.5:
			for k in _rng.randi_range(2, 3):
				var mode := 15 if _rng.randf() < 0.6 else 10
				_put("person", Vector3(s.x + _rng.randf_range(-s.w / 2.0 + 1.5, s.w / 2.0 - 1.5), roof, front - 0.6), 1.0, FACING_CAMERA, Vector4(mode, _rng.randi() % 8 + _ph(), 1, 0))
	# one roof sign, as on every estate - lit even tonight
	var best: Dictionary = {}
	for s in _slabs:
		if best.is_empty() or absf(s.x - 262.0 - Level.EX - Level.ES) < absf(best.x - 262.0 - Level.EX - Level.ES):
			best = s
	if not best.is_empty():
		var l := Label3D.new()
		l.text = "MÍR"
		l.font_size = 128
		l.pixel_size = 0.03
		l.modulate = Color(1.0, 0.25, 0.2)
		l.outline_modulate = Color(0.3, 0.02, 0.04)
		l.outline_size = 12
		l.shaded = false
		l.position = Vector3(best.x, best.h + 2.6, best.z + best.d / 2.0 - 0.3)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(l)

# ------------------------------------------------------------------ the square: a shuttered kiosk (nobody queues during an invasion)

func _square() -> void:
	var kx := 266.0 + Level.EX + Level.ES
	for k in 12:
		var tx := 262.0 + Level.EX + Level.ES + (k / 2) * 4.0 * (1.0 if k % 2 == 0 else -1.0)
		if _clear_of_slabs(tx, 6.0):
			kx = tx
			break
	var kz := -12.0
	var cream := Color(0.9, 0.86, 0.72)
	_far.box(Vector3(kx, 1.2, kz), Vector3(3.0, 2.4, 2.0), cream)
	_far.box(Vector3(kx, 1.45, kz + 1.01), Vector3(2.2, 0.9, 0.02), Color(0.28, 0.3, 0.3))      # the shutter is down
	for k in 3:
		_far.box(Vector3(kx - 0.7 + k * 0.7, 1.45, kz + 1.03), Vector3(0.12, 1.0, 0.03), Color(0.45, 0.33, 0.2))
	_far.box(Vector3(kx, 2.5, kz), Vector3(3.5, 0.16, 2.5), Color(0.25, 0.45, 0.3))
	_far.box(Vector3(kx, 2.85, kz + 0.9), Vector3(3.0, 0.5, 0.08), Color(0.25, 0.45, 0.3))
	var plate := Label3D.new()
	plate.text = "OVOCE ZELENINA"
	plate.font_size = 64
	plate.pixel_size = 0.0075
	plate.modulate = Color(1.0, 0.95, 0.75)
	plate.outline_size = 0
	plate.shaded = false
	plate.position = Vector3(kx, 2.85, kz + 0.96)
	add_child(plate)
	var board := Label3D.new()
	board.text = "ZAVŘENO\nVYPRODÁNO"
	board.font_size = 48
	board.pixel_size = 0.008
	board.modulate = Color(1.0, 1.0, 0.9)
	board.outline_modulate = Color(0.12, 0.14, 0.12)
	board.outline_size = 14
	board.shaded = false
	board.position = Vector3(kx - 2.3, 1.0, kz + 0.7)
	add_child(board)
	_far.box(Vector3(kx - 2.3, 0.55, kz + 0.6), Vector3(0.08, 1.1, 0.08), Color(0.4, 0.3, 0.2))
	# nobody queues tonight: a few people run for the shelters, others freeze at the sight of the saucers
	for k in 3:
		_put("person", Vector3(kx + 4.0 + k * 1.6, 0, kz + 1.2 + _rng.randf_range(-0.3, 0.3)), 1.0, FACING_CAMERA, Vector4(11, _rng.randi() % 8 + _ph(), 1, 0))
	for k in 2:
		_put("person", Vector3(kx + 6.0, 0, kz + 1.6 + k * 0.5), 1.0, Vector3.ZERO, Vector4(9, _rng.randi() % 8 + _ph(), _rng.randf_range(3.4, 4.2), 14.0))
	_far.box(Vector3(kx + 1.9, 0.2, kz + 0.9), Vector3(0.8, 0.4, 0.6), Color(0.5, 0.36, 0.22))      # a dropped crate of fruit
	# the flags of the square behind the barricades
	for k in 2:
		var pole := Vector3(kx - 6.0 + k * 2.0, 0, -7.5)
		_near.box(pole + Vector3(0, 3.25, 0), Vector3(0.1, 6.5, 0.1), Color(0.75, 0.75, 0.78))
		_put("cloth", pole + Vector3(0.86, 5.95, 0), Vector3(1.6, 1.05, 1.0), Vector3.ZERO, Vector4(0, k + _ph(), 3.4, 0.1))

# ------------------------------------------------------------------ the sky: searchlights, fires, saucers, MiGs

func _sky() -> void:
	# searchlights of the anti-aircraft defence sweeping behind the hills
	var x := -20.0
	while x < 480.0 + Level.EX + Level.ES:
		_put("glow", Vector3(x + _rng.randf_range(-10, 10), 0, -72.0 - _rng.randf() * 10.0), Vector3(7.0, 90.0, 1.0), Vector3.ZERO, Vector4(0, 0 + _ph(), _rng.randf_range(0.15, 0.3), 0))
		x += _rng.randf_range(60.0, 90.0)
	# big fires on the horizon: whatever burns there, nobody is coming to put it out
	for fx in [55.0, 170.0, 262.0, 345.0, 440.0, 520.0, 600.0, 700.0, 800.0, 900.0, 960.0]:
		var p := Vector3(fx + _rng.randf_range(-15, 15), 0, -_rng.randf_range(78.0, 95.0))
		_put("glow", p + Vector3(0, 6.0, 0), 14.0, Vector3.ZERO, Vector4(0, 3 + _ph(), 0, 0))
		var ph := _ph()
		for k in 8:
			_put("smoke", p + Vector3(0, 3.0, 0), _rng.randf_range(9.0, 12.0), Vector3.ZERO, Vector4(1, fmod(ph + k / 8.0, 1.0), 18.0, 38.0))
	# beams under the level's motherships (they drift on their own, the beam is their child)
	for ship in level.ships:
		if not is_instance_valid(ship):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _batches.glow.mesh
		mm.instance_count = 1
		var beam_l := (ship.position.y - 1.6 * ship.scale.y) / ship.scale.y
		mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3(4.5, beam_l, 1.0)), Vector3(0, -1.5, 0)))
		mm.set_instance_custom_data(0, Color(0, 1 + _ph(), 0, 0))
		mm.custom_aabb = AABB(Vector3(-10, -20, -10), Vector3(20, 22, 20))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _glow_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(mmi)
	# two more motherships over the far end of the village, hovering and drifting
	for e in [[110.0, 24.0, -92.0, 1.9], [300.0, 26.0, -96.0, 2.25], [415.0 + Level.EX, 23.0, -88.0, 1.75], [415.0 + Level.EX + Level.ES, 24.0, -90.0, 2.0]]:
		var ph := _ph()
		var cu := Vector4(4, ph, 1.0, 12.0)
		_put("mothership", Vector3(e[0], e[1], e[2]), e[3], Vector3.ZERO, cu)
		var bottom: float = e[1] - 1.5 * e[3]
		_put("glow", Vector3(e[0], bottom, e[2]), Vector3(4.5 * e[3], bottom, 1.0), Vector3.ZERO, Vector4(4 + 32 * roundf(e[3] * 4.0), 1 + ph, 1.0, 12.0))
	# patrol drones over the far rows
	x = 4.0
	while x < 452.0 + Level.EX + Level.ES:
		var z := _rng.randf_range(-42.0, -26.0)
		var d := 17.0 - z
		_drone(Vector3(x + _rng.randf_range(-8, 8), 3.4 + 0.16 * d, z), _rng.randf_range(6.0, 12.0), _rng.randf_range(0.12, 0.25))
		x += _rng.randf_range(34.0, 48.0)
	# a pair of MiG-21s chasing a saucer across the sky, about once in 45 s
	var jet_cu := Vector4(1, 0.0, 70.0, 3200.0)
	_put("jet", Vector3(-1300, 33.0, -110.0), 1.0, Vector3.ZERO, jet_cu)
	_put("jet", Vector3(-1300 - 14.0, 31.5, -104.0), 1.0, Vector3.ZERO, jet_cu)
	_put("drone", Vector3(-1300 + 45.0, 34.0, -112.0), 2.0, Vector3.ZERO, Vector4(1, 0.0, 35.0, 1600.0))

# Flocks of crows circling over the rows, each bird a little behind the one in front.
func _birds() -> void:
	for fx in [10.0, 48.0, 95.0, 128.0, 180.0, 230.0, 280.0, 330.0, 404.0, 436.0, 520.0, 590.0, 640.0, 720.0, 800.0, 880.0, 920.0, 900.0]:
		var z := _rng.randf_range(-30.0, -18.0)
		var y := 3.4 + (17.0 - z) * 0.2 + _rng.randf_range(-1.0, 1.0)
		var r := _rng.randf_range(5.0, 9.0)
		var sp := _rng.randf_range(0.35, 0.55)
		var ph := _ph()
		for k in _rng.randi_range(5, 9):
			var jitter := Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.5, 0.5))
			_put("bird", Vector3(fx, y, z) + jitter, 1.7, Vector3.ZERO, Vector4(5, fmod(ph + k * 0.022, 1.0), sp, (r + _rng.randf_range(-0.6, 0.6)) / 1.7))

# A high-voltage line far behind the village: lattice pylons and sagging cables swinging in the wind.
func _power_line() -> void:
	var z := -62.0
	var steel := Color(0.36, 0.36, 0.42)
	var xs: Array = []
	var x := -80.0
	while x < 540.0:
		xs.append(x)
		x += 72.0
	for px in xs:
		for s in [-1.0, 1.0]:
			_far.box(Vector3(px + s * 1.6, 11.0, z), Vector3(0.35, 22.4, 0.35), steel, 0, Vector3.ZERO, Basis(Vector3.BACK, -s * 0.07))
		for k in 5:
			_far.box(Vector3(px, 3.0 + k * 4.0, z), Vector3(3.6 - k * 0.45, 0.18, 0.2), steel, 0, Vector3.ZERO, Basis(Vector3.BACK, 0.5 if k % 2 == 0 else -0.5))
		_far.box(Vector3(px, 22.5, z), Vector3(11.0, 0.35, 0.35), steel)
		_far.box(Vector3(px, 18.5, z), Vector3(8.0, 0.3, 0.3), steel)
		_far.box(Vector3(px, 24.0, z), Vector3(0.3, 3.0, 0.3), steel)
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var span: float = xs[i + 1] - x0
		var ph := _ph()
		for a in [[22.3, 0.6, 2.6], [18.3, -0.6, 2.4], [25.4, 0.0, 1.8]]:
			_put("wire", Vector3(x0 + span / 2.0, a[0], z + a[1]), Vector3(span, 0.12, 1.0), Vector3.ZERO, Vector4(2, _rng.randf() * 0.2 + ph, 0.9, a[2]))

# ------------------------------------------------------------------ explosions far away (the boom arrives late)

func _explosion_pool() -> void:
	for i in BOOM_SLOTS:
		var g := _put("glow", Vector3(0, -50, -80), 1.0, Vector3.ZERO, Vector4(0, 2.5, 0, -1000.0))
		var puffs: Array = []
		for k in BOOM_PUFFS:
			puffs.append(_put("smoke", Vector3(0, -50, -80), 1.0, Vector3.ZERO, Vector4(2, 0.2 * k, 6.0, -1000.0)))
		_booms.append({"glow": g, "smoke": puffs})

func _boom() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _booms.is_empty():
		return
	var flak := _rng.randf() < 0.35
	# ground hits land in the fields in front of the hills, flak bursts high up around the motherships
	var z := _rng.randf_range(-105.0, -80.0) if flak else _rng.randf_range(-62.0, -46.0)
	var d := cam.global_position.z - z
	var half := d * tan(deg_to_rad(cam.fov * 0.5)) * 1.78
	var pos := Vector3(cam.global_position.x + _rng.randf_range(-0.8, 0.8) * half, _rng.randf_range(20.0, 32.0) if flak else _rng.randf_range(4.0, 7.0), z)
	if _stats:
		print("AMBIENT boom t=%.2f flak=%s pos=%s" % [_t, flak, pos])
	var slot: Dictionary = _booms[_boom_slot]
	_boom_slot = (_boom_slot + 1) % _booms.size()
	var gmm: MultiMesh = _batches.glow.mm
	var smm: MultiMesh = _batches.smoke.mm
	var size := 5.0 if flak else 18.0
	gmm.set_instance_transform(slot.glow, Transform3D(Basis().scaled(Vector3.ONE * size), pos))
	gmm.set_instance_custom_data(slot.glow, Color(0, 2.5, 0, _t))
	var k := 0
	for i in slot.smoke:
		var off := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0, 1), 0) * size * 0.15
		smm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * size * (0.25 if flak else 0.45)), pos + off))
		smm.set_instance_custom_data(i, Color(3 if flak else 2, 0.1 + 0.2 * k, 3.5 if flak else 7.0, _t + k * 0.06))
		k += 1
	# sound flies slower than light; exaggerated so the delay is noticeable
	var dist := cam.global_position.distance_to(pos)
	_sounds.append([_t + dist / 110.0, (-21.0 if flak else -13.0) - dist * 0.07, 0.85 if flak else 0.5])

func _process(delta: float) -> void:
	_t += delta
	if _stats:
		_sample(delta)
	if _off or _smoke_mat == null:
		return
	_smoke_mat.set_shader_parameter("clock", _t)
	_glow_mat.set_shader_parameter("clock", _t)
	for i in range(_sounds.size() - 1, -1, -1):
		if _sounds[i][0] <= _t:
			Sfx.play("explode", _sounds[i][1], _sounds[i][2], 0.04)
			_sounds.remove_at(i)
	if Game.state != Game.State.PLAY:
		return
	_next_boom -= delta
	if _next_boom <= 0.0:
		_boom()
		_next_boom = _rng.randf_range(3.5, 9.0)

# Dev: `-- --drawcalls` prints the draw calls of the frames 1.2-1.6 s after the start (compare with --noambient).
func _sample(delta: float) -> void:
	# keep the measurement repeatable: no aliens (they come and go at random) while sampling a screenshot run
	if _opt_shot:
		var sp = get_tree().current_scene.get("spawner")
		if sp != null:
			sp.active = false
		for e in get_tree().get_nodes_in_group("enemy"):
			e.queue_free()
	if _t < 1.0 or _samples.size() >= SAMPLES:
		return
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var ob := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	_samples.append([dc, ob, delta])
	if _samples.size() == SAMPLES:
		var s := [0.0, 0.0, 0.0]
		for e in _samples:
			for i in 3:
				s[i] += e[i]
		var cam := get_viewport().get_camera_3d()
		var n := float(SAMPLES)
		print("AMBIENT %s x=%.0f drawcalls=%d objects=%d frame=%.2fms build=%dms" % ["off" if _off else "on", cam.global_position.x if cam else 0.0, int(s[0] / n), int(s[1] / n), s[2] / n * 1000.0, _build_ms])
