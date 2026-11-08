class_name DepartmentStore
extends RefCounted
# A low, broad department store with a cylindrical drum and a residential tower behind it.

const CONCRETE := Color(0.54, 0.52, 0.49)
const CONCRETE_LIGHT := Color(0.64, 0.62, 0.58)
const CONCRETE_DARK := Color(0.38, 0.37, 0.36)
const GLASS := Color(0.06, 0.08, 0.11)
const RED := Color(0.55, 0.2, 0.16)
const WATER := Color(0.31, 0.43, 0.48)
const _FACES := [
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]

static func build(level: Node3D) -> void:
	var concrete := SurfaceTool.new()
	var glass := SurfaceTool.new()
	var trim := SurfaceTool.new()
	var light := SurfaceTool.new()
	for st in [concrete, glass, trim, light]:
		(st as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	# Main drum: a plinth, a continuous glazed shop floor with a lit interior, and the concrete drum above it.
	_glazed_drum(concrete, glass, trim, light, Vector3(717.0, 0, -9.0), 10.1, 8.0, 2.65, 1.0)
	_ellipse(concrete, Vector3(717.0, 1.65, -9.0), 10.1, 8.0, 1.0, 8.3, CONCRETE)
	_ellipse(concrete, Vector3(717.0, 9.0, -9.0), 11.2, 8.7, 0.65, 0.45, CONCRETE_LIGHT)
	# Rear drum and apartment tower.
	_glazed_drum(concrete, glass, trim, light, Vector3(735.0, 0, -13.0), 4.7, 3.8, 2.2, 0.5)
	_ellipse(concrete, Vector3(735.0, 1.4, -13.0), 4.7, 3.8, 0.8, 5.2, CONCRETE)
	_box(concrete, Vector3(745.0, 20.0, -16.0), Vector3(11.0, 40.0, 9.0), CONCRETE)
	for floor in range(1, 14):
		var y := float(floor) * 2.8
		_box(glass, Vector3(745.0, y, -11.38), Vector3(11.1, 0.18, 0.22), GLASS)
		_box(concrete, Vector3(745.0, y + 0.12, -11.28), Vector3(11.2, 0.08, 0.35), CONCRETE_LIGHT)
	# Long retail slab: a dark ground floor, upper concrete band, and deep canopy.
	_box(concrete, Vector3(737.0, 1.65, -12.0), Vector3(30.0, 3.3, .18), Color("6d675c"))
	_box(concrete, Vector3(737.0, .08, -9.0), Vector3(30.0, .16, 6.2), Color("8f8a7b"))
	for i in 14:
		var x := 723.45 + i * 2.07
		_box(glass, Vector3(x, 1.65, -5.86), Vector3(1.9, 3.1, .035), Color("739797"))
		for y in [.65, 1.35, 2.05]:
			_box(trim, Vector3(x, y, -7.5), Vector3(1.65, .08, .65), Color("8a6b4b"))
			for j in 3:
				_box(trim, Vector3(x-.5+j*.5, y+.19, -7.5), Vector3(.28,.30,.30), [Color("aa8050"),Color("6d855c"),Color("c3bba1")][(i+j)%3])
	_box(concrete, Vector3(737.0, 5.45, -9.0), Vector3(30.0, 4.3, 7.0), CONCRETE)
	_box(trim, Vector3(737.0, 3.82, -5.35), Vector3(30.0, 0.38, 0.28), RED)
	_box(concrete, Vector3(737.0, 3.48, -5.2), Vector3(31.0, 0.28, 7.7), CONCRETE_LIGHT)
	# Round columns under the canopy (it must not float), and a taller red fascia band for the sign.
	for i in 8:
		_cylinder(concrete, Vector3(723.0 + float(i) * 4.1, 0.0, -1.9), 0.2, 3.4, CONCRETE_LIGHT)
	_box(trim, Vector3(737.0, 3.82, -5.35), Vector3(30.0, 0.7, 0.3), RED)
	# Storefront mullions and subtle vertical formwork grooves.
	for i in 15:
		var x := 722.5 + float(i) * 2.07
		_box(trim, Vector3(x, 1.7, -5.78), Vector3(0.16, 3.35, 0.2), CONCRETE_DARK)
	for i in 31:
		var x := 722.2 + float(i)
		_box(trim, Vector3(x, 5.45, -5.47), Vector3(0.035, 4.0, 0.035), CONCRETE_DARK)
	# One warm emissive material for all ground-floor window bands.
	for i in 7:
		var x := 724.0 + float(i) * 4.2
		_box(light, Vector3(x, 2.45, -5.72), Vector3(2.35, 0.09, 0.035), Color(1.0, 0.68, 0.34))
	var mesh := ArrayMesh.new()
	concrete.set_material(Art.visual.material(Color.WHITE, .84, 0, 0, true, true))
	concrete.commit(mesh)
	var glazing := StandardMaterial3D.new()
	glazing.vertex_color_use_as_albedo = true
	glazing.vertex_color_is_srgb = true
	glazing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.albedo_color = Color(1, 1, 1, .23)
	glazing.roughness = .22
	glass.set_material(glazing)
	glass.commit(mesh)
	trim.set_material(Art.visual.material(Color.WHITE, .78, 0, 1, true, true))
	trim.commit(mesh)
	light.set_material(Art.toon(Color(1.0, 0.78, 0.52), Color(1.0, 0.58, 0.27), 1.5, false))
	light.commit(mesh)
	_add_mesh(level, "DepartmentStore", mesh)
	_labels(level)
	_forecourt(level)

static func _add_mesh(level: Node3D, name: String, mesh: ArrayMesh) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.add_to_group("level_code")
	level.add_child(mi)

static func _labels(level: Node3D) -> void:
	_label(level, "OBCHODNÍ DŮM LHOTA", Vector3(737.0, 3.84, -5.16), 0.0072, 14.0)
	var names := ["POTRAVINY", "TEXTIL", "OBUV", "ELEKTRO", "HRAČKY", "SPORT", "KNIHY"]
	var band := MeshInstance3D.new()      # the department names used to float on the bare wall: they get a cream sign band
	var bm := BoxMesh.new()
	bm.size = Vector3(30.0, 0.95, 0.04)
	band.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.86, 0.82, 0.7)
	bmat.roughness = 1.0
	band.material_override = bmat
	band.position = Vector3(737.0, 4.7, -5.17)
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(band)
	for i in names.size():
		_label(level, names[i], Vector3(724.5 + float(i) * 4.05, 4.7, -5.12), 0.0042, 3.0, Color(0.16, 0.13, 0.12))

static func _label(level: Node3D, value: String, pos: Vector3, px: float, width: float, color := Color(0.94, 0.88, 0.72)) -> void:
	var label := Label3D.new()
	label.text = value
	label.font_size = 64
	label.pixel_size = px
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	label.width = width
	label.position = pos
	label.add_to_group("level_code")
	level.add_child(label)

static func _forecourt(level: Node3D) -> void:
	var props := SurfaceTool.new()
	props.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The pavement and kerb, as everywhere else along the street (Block_4095 / Block_4096 in the scenery stop at x 680 and start again at 857):
	# light slabs 1 m long in two alternating tones, and a 0.15 m kerb. The red fence and its plinth stop at the store, so the street needs its own edge here.
	var x0 := 704.5
	var x1 := 753.5
	for i in int(x1 - x0):
		var tone := Color(0.8, 0.78, 0.74) if i % 2 == 0 else Color(0.74, 0.72, 0.68)
		_box(props, Vector3(x0 + 0.5 + float(i), 0.025, 0.55), Vector3(0.98, 0.03, 2.0), tone)
	_box(props, Vector3((x0 + x1) / 2.0, 0.075, 1.64), Vector3(x1 - x0, 0.15, 0.22), Color(0.74, 0.72, 0.68))
	_box(props, Vector3(737.0, 0.025, -3.0), Vector3(21.0, 0.05, 2.2), WATER)
	for x in [728.0, 746.0]:
		_cylinder(props, Vector3(x, 0.38, -2.4), 0.62, 0.75, CONCRETE_DARK)
		_cylinder(props, Vector3(x, 0.78, -2.4), 0.48, 0.08, CONCRETE)
	for x in [728.5, 745.5]:
		_box(props, Vector3(x, 0.28, -1.55), Vector3(2.0, 0.56, 0.72), CONCRETE_DARK)
		_box(props, Vector3(x, 0.58, -1.55), Vector3(1.82, 0.12, 0.58), Color(0.28, 0.38, 0.25))
	_cylinder(props, Vector3(727.0, 1.45, -2.0), 0.3, 2.9, Color(0.22, 0.34, 0.25))
	var mesh := ArrayMesh.new()
	props.set_material(Art.toon(Color.WHITE, Color.BLACK, 0.0, true, 0.008, true, true))
	props.commit(mesh)
	_add_mesh(level, "StoreForecourt", mesh)
	# the fence on both sides ends in a gate pillar instead of just stopping
	for x in [704.2, 753.8]:
		var pillar := Art.model("gate_pillar", true)
		if pillar:
			pillar.position = Vector3(x, 0.0, -0.7)
			pillar.add_to_group("level_code")
			level.add_child(pillar)

static func _ellipse(st: SurfaceTool, base: Vector3, rx: float, rz: float, bottom: float, top: float, col: Color) -> void:
	var n := 48
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		var p0 := Vector3(base.x + cos(a0) * rx, base.y + bottom, base.z + sin(a0) * rz)
		var p1 := Vector3(base.x + cos(a1) * rx, base.y + bottom, base.z + sin(a1) * rz)
		var q0 := Vector3(base.x + cos(a0) * rx, base.y + top, base.z + sin(a0) * rz)
		var q1 := Vector3(base.x + cos(a1) * rx, base.y + top, base.z + sin(a1) * rz)
		_add_tri(st, p0, p1, q1, col, Vector3(cos(a0), 0, sin(a0)))
		_add_tri(st, p0, q1, q0, col, Vector3(cos(a0), 0, sin(a0)))
		_add_tri(st, base + Vector3(0, top, 0), q1, q0, col, Vector3.UP)

# A drum with a dark plinth, glazing from the plinth to the underside of the drum above, mullions, and a furnished,
# lit interior (floor, ceiling, back wall facing inward, counters, pillars) so the shop floor reads through the glass.
static func _glazed_drum(concrete: SurfaceTool, glass: SurfaceTool, trim: SurfaceTool, light: SurfaceTool, c: Vector3, rx: float, rz: float, top: float, plinth: float) -> void:
	var y0 := plinth * 0.3
	_ring(concrete, c, rx, rz, 0.0, y0, CONCRETE_DARK, false)
	_ring(glass, c, rx - 0.12, rz - 0.12, y0, top, GLASS, false)
	# interior
	_disc(concrete, c, rx - 0.15, rz - 0.15, y0 + 0.02, Color(0.62, 0.58, 0.5), true)
	_disc(concrete, c, rx - 0.15, rz - 0.15, top - 0.02, Color(0.75, 0.72, 0.62), false)
	_ring(concrete, c, rx - 0.2, rz - 0.2, y0, top, Color(0.86, 0.78, 0.6), true)
	_disc(light, c, rx * 0.55, rz * 0.55, top - 0.05, Color(1.0, 0.85, 0.6), false)
	for k in [0.35, 0.65]:
		_ring(concrete, c, (rx - 0.5) * k * 1.4, (rz - 0.5) * k * 1.4, y0, y0 + 0.9, Color(0.36, 0.4, 0.4), false)
		_ring(trim, c, (rx - 0.5) * k * 1.4 + 0.02, (rz - 0.5) * k * 1.4 + 0.02, y0 + 0.9, y0 + 0.96, Color(0.78, 0.7, 0.55), false)
	var n := maxi(int(rx * 2.2), 8)
	for i in n:
		var a := TAU * float(i) / n
		_box(trim, c + Vector3(cos(a) * (rx - 0.1), (y0 + top) * 0.5, sin(a) * (rz - 0.1)), Vector3(0.12, top - y0, 0.12), CONCRETE_DARK)
		_cylinder(concrete, c + Vector3(cos(a) * rx * 0.62, y0, sin(a) * rz * 0.62), 0.18, top - y0, CONCRETE_LIGHT)
	_ring(trim, c, rx - 0.08, rz - 0.08, y0, y0 + 0.1, CONCRETE_DARK, false)
	_ring(trim, c, rx - 0.08, rz - 0.08, top - 0.1, top, CONCRETE_DARK, false)

# A vertical wall around an ellipse between two absolute heights; inward faces its normals and winding toward the centre.
static func _ring(st: SurfaceTool, c: Vector3, rx: float, rz: float, y0: float, y1: float, col: Color, inward: bool) -> void:
	var n := 48
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		var p0 := Vector3(c.x + cos(a0) * rx, c.y + y0, c.z + sin(a0) * rz)
		var p1 := Vector3(c.x + cos(a1) * rx, c.y + y0, c.z + sin(a1) * rz)
		var q0 := Vector3(c.x + cos(a0) * rx, c.y + y1, c.z + sin(a0) * rz)
		var q1 := Vector3(c.x + cos(a1) * rx, c.y + y1, c.z + sin(a1) * rz)
		var nm := Vector3(cos(a0), 0, sin(a0))
		if inward:
			_add_tri(st, p0, q1, p1, col, -nm)
			_add_tri(st, p0, q0, q1, col, -nm)
		else:
			_add_tri(st, p0, p1, q1, col, nm)
			_add_tri(st, p0, q1, q0, col, nm)

static func _disc(st: SurfaceTool, c: Vector3, rx: float, rz: float, y: float, col: Color, up: bool) -> void:
	var n := 48
	var m := Vector3(c.x, c.y + y, c.z)
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		var p0 := Vector3(c.x + cos(a0) * rx, m.y, c.z + sin(a0) * rz)
		var p1 := Vector3(c.x + cos(a1) * rx, m.y, c.z + sin(a1) * rz)
		if up:
			_add_tri(st, m, p1, p0, col, Vector3.UP)
		else:
			_add_tri(st, m, p0, p1, col, Vector3.DOWN)

static func _cylinder(st: SurfaceTool, center: Vector3, radius: float, height: float, col: Color) -> void:
	_ellipse(st, center, radius, radius, 0, height, col)

static func _box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	for face in _FACES:
		var n: Vector3 = face[0]
		var u: Vector3 = face[1]
		var v: Vector3 = face[2]
		var c := Vector3(n.x * h.x, n.y * h.y, n.z * h.z)
		var uu := Vector3(u.x * h.x, u.y * h.y, u.z * h.z)
		var vv := Vector3(v.x * h.x, v.y * h.y, v.z * h.z)
		var p0 := center + c - uu - vv
		var p1 := center + c + uu - vv
		var p2 := center + c + uu + vv
		var p3 := center + c - uu + vv
		_add_tri(st, p0, p2, p1, col, n)
		_add_tri(st, p0, p3, p2, col, n)

static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, normal: Vector3) -> void:
	for p in [a, b, c]:
		st.set_color(col)
		st.set_normal(normal)
		st.add_vertex(p)
