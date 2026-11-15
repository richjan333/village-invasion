extends RefCounted
# Collects many small low-poly primitives with their own colours and commits them as ONE
# vertex-coloured mesh: a whole background layer of a stretch costs one draw call, whatever
# its number of trees, sheds or furrows. Flat-shaded faces suit the toon look; every face is
# wound outwards from the centre of its primitive, so the shared culling toon material works.
# Kinds: "solid" (lit toon), "glow" (unshaded, for lit windows and headlamps),
# "haze" (unshaded alpha, fog cards), "shaft" (unshaded additive, moon rays).

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var rng := RandomNumberGenerator.new()

func _init(seed_value := 0) -> void:
	rng.seed = seed_value

func is_empty() -> bool:
	return verts.is_empty()

# One triangle, flipped if needed so its normal points away from `inside`.
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, inside: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - inside) > 0.0:
		# Godot's front faces are clockwise: emit the reverse order of the outward CCW triangle.
		verts.append_array([a, c, b])
	else:
		verts.append_array([a, b, c])
		n = -n
	norms.append_array([n, n, n])
	cols.append_array([col, col, col])

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, inside: Vector3) -> void:
	tri(a, b, c, col, inside)
	tri(a, c, d, col, inside)

# A thin leaf/plane visible from both sides (fern fronds, cards).
func leaf(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	tri(a, b, c, col, (a + b + c) / 3.0 - n)
	tri(a, b, c, col, (a + b + c) / 3.0 + n)

# Box at `center`, rotated by yaw (deg) and an optional tilt basis.
func box(center: Vector3, size: Vector3, col: Color, yaw := 0.0, basis := Basis.IDENTITY) -> void:
	var b := basis * Basis(Vector3.UP, deg_to_rad(yaw))
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(center + b * Vector3(h.x * (1 if i & 1 else -1), h.y * (1 if i & 2 else -1), h.z * (1 if i & 4 else -1)))
	var top := col.lightened(0.06)
	quad(p[2], p[3], p[7], p[6], top, center)
	quad(p[0], p[1], p[5], p[4], col.darkened(0.2), center)
	quad(p[0], p[2], p[6], p[4], col, center)
	quad(p[1], p[3], p[7], p[5], col, center)
	quad(p[0], p[1], p[3], p[2], col, center)
	quad(p[4], p[5], p[7], p[6], col, center)

# Upright frustum/cone from base centre `p` (r1 = 0 gives a cone). `axis` tilts it.
func frustum(p: Vector3, r0: float, r1: float, h: float, col: Color, seg := 6, axis := Vector3.UP, cap := true, top_col := Color(0, 0, 0, 0)) -> void:
	var up := axis.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	var mid := p + up * h * 0.5
	var spin := rng.randf() * TAU
	for i in seg:
		var a0 := spin + TAU * i / seg
		var a1 := spin + TAU * (i + 1) / seg
		var d0 := side * cos(a0) + fwd * sin(a0)
		var d1 := side * cos(a1) + fwd * sin(a1)
		var b0 := p + d0 * r0
		var b1 := p + d1 * r0
		if r1 <= 0.001:
			tri(b0, b1, p + up * h, col, mid)
		else:
			var t0 := p + up * h + d0 * r1
			var t1 := p + up * h + d1 * r1
			quad(b0, b1, t1, t0, col, mid)
			if cap:
				tri(p + up * h, t0, t1, top_col if top_col.a > 0 else col.lightened(0.08), mid)

# Irregular low-poly blob (crowns, bushes, stones): `rings` x `seg` jittered sphere.
func blob(center: Vector3, radius: Vector3, col: Color, seg := 6, jitter := 0.18, rings := 3) -> void:      # more rings and segments = a rounder lump (the default 3 x 6 reads as a faceted block up close)
	var pts: Array = []
	var spin := rng.randf() * TAU
	for r in range(rings + 1):
		var row: Array[Vector3] = []
		var v := PI * r / rings
		for i in seg:
			var u := spin + TAU * i / seg + (0.5 if r % 2 else 0.0) * TAU / seg
			var j := 1.0 + rng.randf_range(-jitter, jitter) if r > 0 and r < rings else 1.0
			row.append(center + Vector3(cos(u) * sin(v) * radius.x * j, cos(v) * radius.y * j, sin(u) * sin(v) * radius.z * j))
		pts.append(row)
	for r in rings:
		var shade := col.lightened(0.07) if r == 0 else (col if r * 3 < rings * 2 else col.darkened(0.15))
		for i in seg:
			var a: Vector3 = pts[r][i]
			var b: Vector3 = pts[r][(i + 1) % seg]
			var c: Vector3 = pts[r + 1][(i + 1) % seg]
			var d: Vector3 = pts[r + 1][i]
			quad(a, b, c, d, shade, center)

# Gabled roof prism over a rectangle (ridge along local x), for sheds and houses.
func roof(center: Vector3, size: Vector3, col: Color, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var p0 := center + b * Vector3(-hx, 0, -hz)
	var p1 := center + b * Vector3(hx, 0, -hz)
	var p2 := center + b * Vector3(hx, 0, hz)
	var p3 := center + b * Vector3(-hx, 0, hz)
	var r0 := center + b * Vector3(-hx, size.y, 0)
	var r1 := center + b * Vector3(hx, size.y, 0)
	var inside := center + Vector3.UP * size.y * 0.3
	quad(p0, p1, r1, r0, col.darkened(0.12), inside)
	quad(p3, p2, r1, r0, col, inside)
	tri(p0, p3, r0, col.darkened(0.05), inside)
	tri(p1, p2, r1, col.darkened(0.05), inside)

# Flat irregular patch lying on the ground (moss, leaf litter, puddles): no thick edges.
func patch(center: Vector3, radius: Vector2, col: Color, seg := 7) -> void:
	var spin := rng.randf() * TAU
	var below := center - Vector3.UP
	for i in seg:
		var a0 := spin + TAU * i / seg
		var a1 := spin + TAU * (i + 1) / seg
		var j0 := rng.randf_range(0.7, 1.0)
		var j1 := rng.randf_range(0.7, 1.0)
		tri(center, center + Vector3(cos(a0) * radius.x * j0, 0, sin(a0) * radius.y * j0),
			center + Vector3(cos(a1) * radius.x * j1, 0, sin(a1) * radius.y * j1), col, below)

# Vertical card in the XY plane with per-corner colours (alpha for haze and rays).
# `lean` shifts the bottom edge along x (slanted moonlight).
func card(x0: float, x1: float, y0: float, y1: float, z: float, bottom: Color, top: Color, lean := 0.0) -> void:
	var a := Vector3(x0 + lean, y0, z)
	var b := Vector3(x1 + lean, y0, z)
	var c := Vector3(x1, y1, z)
	var d := Vector3(x0, y1, z)
	var n := Vector3.BACK
	# Fade the vertical edges: three columns, the outer ones transparent.
	var m0 := a.lerp(b, 0.3)
	var m1 := a.lerp(b, 0.7)
	var t0 := d.lerp(c, 0.3)
	var t1 := d.lerp(c, 0.7)
	var cb := Color(bottom, 0.0)
	var ct := Color(top, 0.0)
	_card_quad(a, m0, t0, d, cb, bottom, top, ct, n)
	_card_quad(m0, m1, t1, t0, bottom, bottom, top, top, n)
	_card_quad(m1, b, c, t1, bottom, cb, ct, top, n)

func _card_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, n: Vector3) -> void:
	verts.append_array([a, c, b, a, d, c])
	norms.append_array([n, n, n, n, n, n])
	cols.append_array([ca, cc, cb, ca, cd, cc])

func commit(parent: Node3D, title: String, kind := "solid") -> MeshInstance3D:
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = mesh
	mi.material_override = material(kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static var _mats := {}

static func material(kind: String) -> Material:
	if _mats.has(kind):
		return _mats[kind]
	var m: Material
	if kind == "solid":
		if TileArray.enabled:      # same flat colours, plus matte tile grain chosen from the colour (shaders/visual/batch_detail.gdshader)
			var sm := ShaderMaterial.new()
			sm.shader = preload("res://shaders/visual/batch_detail.gdshader")
			m = TileArray.apply(sm, 1.7)
		else:
			m = Art.toon(Color.WHITE, Color.BLACK, 0.0, false, 0.0, true, true)
	elif kind == "plant":      # grass blades and reeds: the solid look, swaying in the shared breeze (shaders/wind.gdshaderinc)
		m = (material("solid") as ShaderMaterial).duplicate()
		(m as ShaderMaterial).set_shader_parameter("wind_flex", 1.0)
		if TileArray.enabled:
			(m as ShaderMaterial).set_shader_parameter("tile_amount", 0.0)      # blades and reeds stay clean
	else:
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = true
		if kind != "glow":
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			if kind == "shaft":
				s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m = s
	_mats[kind] = m
	return m
