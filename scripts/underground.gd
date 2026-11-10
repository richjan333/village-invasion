@tool
class_name Underground
extends Node3D
# The cross-section of the ground below the road (milestone 6, editable): brick wall, soil tiles, copper pipes, sewer runs with ladders, roots, rocks, bones and relics
# over the x range [x0, x1]. Stored in scenes/scenery.tscn as a few strips; change x0 / x1 / seed in the editor or delete one.

const PIPE_RO := 0.46   # outer radius: a ~0.9 m concrete sewer pipe, about half the hero's height
const PIPE_RI := 0.35
const PIPE_Y := -1.6      # raised from -2.1: the sewer pipe sits higher under the road (Rich)
const RELIEF := 0.3

@export var x0 := 0.0:
	set(v):
		x0 = v
		_rebuild()
@export var x1 := 100.0:
	set(v):
		x1 = v
		_rebuild()
@export var seed_v := 5:
	set(v):
		seed_v = v
		_rebuild()
@export var face_z := 4.6:
	set(v):
		face_z = v
		_rebuild()

var _built := false

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	_underground_tiles(x0, x1, rng)
	_underground(rng, x0, x1)
	update_gizmos()

func _box(pos: Vector3, size: Vector3, color: Color, emission := Color.BLACK, energy := 0.0, outline := false) -> Block:
	var b := Block.box(pos, size, color, emission, energy, outline)
	add_child(b)
	return b

func _cyl(pos: Vector3, radius: float, length: float, color: Color, along_x := true, emission := Color.BLACK, energy := 0.0, shiny := false) -> Block:
	var b := Block.cyl(pos, radius, length, color, along_x, emission, energy, shiny)
	add_child(b)
	return b

func to_scene_node() -> Underground:
	var u := Underground.new()
	u.x0 = x0
	u.x1 = x1
	u.seed_v = seed_v
	u.face_z = face_z
	return u

func _tube(x0: float, x1: float, ro: float, ri: float, a0_deg: float, a1_deg: float, kind: String, mat: Material, pos: Vector3, zscale := 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a0 := deg_to_rad(a0_deg)
	var a1 := deg_to_rad(a1_deg)
	var n := maxi(4, int(ceil(24.0 * (a1 - a0) / TAU)))
	var full := absf(a1_deg - a0_deg - 360.0) < 0.01
	for i in n:
		var t0 := a0 + (a1 - a0) * i / n
		var t1 := a0 + (a1 - a0) * (i + 1) / n
		if kind == "shell":
			_ring_quad(x0, x1, ro, t0, t1, 1.0, st)
			_cap_quad(x0, ro, ri, t0, t1, -1.0, st)
			_cap_quad(x1, ro, ri, t0, t1, 1.0, st)
		else:
			_ring_quad(x0, x1, ri, t0, t1, -1.0, st)
	if kind == "shell" and not full:
		for side in [0, 1]:
			var t := a0 if side == 0 else a1
			var tang := Vector3(0, cos(t), -sin(t)) * (-1.0 if side == 0 else 1.0)
			var pa := Vector3(x0, ri * sin(t), ri * cos(t))
			var pb := Vector3(x1, ri * sin(t), ri * cos(t))
			var pc := Vector3(x1, ro * sin(t), ro * cos(t))
			var pd := Vector3(x0, ro * sin(t), ro * cos(t))
			_quad(pa, pb, pc, pd, tang, tang, tang, tang, st)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	mi.scale.z = zscale
	add_child(mi)
	return mi

func _quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, n3: Vector3, st: SurfaceTool) -> void:
	# Godot's front faces wind clockwise: flip if our winding disagrees with the normal.
	var facing := (p1 - p0).cross(p2 - p0).dot(n0 + n1 + n2 + n3)
	var order := [0, 1, 2, 0, 2, 3] if facing < 0.0 else [0, 2, 1, 0, 3, 2]
	var ps := [p0, p1, p2, p3]
	var ns := [n0, n1, n2, n3]
	for k in order:
		st.set_normal(ns[k])
		st.add_vertex(ps[k])

func _ring_quad(x0: float, x1: float, r: float, t0: float, t1: float, sgn: float, st: SurfaceTool) -> void:
	var n0 := Vector3(0, sin(t0), cos(t0)) * sgn
	var n1 := Vector3(0, sin(t1), cos(t1)) * sgn
	_quad(Vector3(x0, r * sin(t0), r * cos(t0)), Vector3(x1, r * sin(t0), r * cos(t0)),
		Vector3(x1, r * sin(t1), r * cos(t1)), Vector3(x0, r * sin(t1), r * cos(t1)), n0, n0, n1, n1, st)

func _cap_quad(x: float, ro: float, ri: float, t0: float, t1: float, sgn: float, st: SurfaceTool) -> void:
	var nx := Vector3(sgn, 0, 0)
	_quad(Vector3(x, ri * sin(t0), ri * cos(t0)), Vector3(x, ro * sin(t0), ro * cos(t0)),
		Vector3(x, ro * sin(t1), ro * cos(t1)), Vector3(x, ri * sin(t1), ri * cos(t1)), nx, nx, nx, nx, st)

# One run of round concrete sewer pipe, with a couple of broken-open windows that show the
# dim interior. A shaft with a ladder rises from the first window to a drain grate in the road.
func _sewer(rng: RandomNumberGenerator, tx: float, len: float) -> void:
	var fz := face_z
	var pz := fz - 0.15
	var wz := fz + PIPE_RO * RELIEF + 0.01
	var ty := PIPE_Y
	var concrete := Art.soil(Color(0.35, 0.34, 0.38))
	var collar := Art.soil(Color(0.26, 0.25, 0.29))
	var lining := ShaderMaterial.new()
	lining.shader = load("res://shaders/lining.gdshader")
	lining.set_shader_parameter("radius", PIPE_RI)
	var wins: Array = []
	var n := maxi(1, int(round(len / 20.0)))      # a broken-open window with its own shaft about every 20 m
	var slot := len / n
	for i in n:
		var w := rng.randf_range(4.5, 6.5)
		var c := tx + slot * (i + 0.5) + rng.randf_range(-slot * 0.15, slot * 0.15)
		wins.append(Vector2(c - w / 2.0, c + w / 2.0))
	var cursor := tx
	for w in wins:
		_tube(cursor, w.x, PIPE_RO, PIPE_RI, 0, 360, "shell", concrete, Vector3(0, ty, pz))
		# the back half sits in the soil, so show it as a shallow relief hugging the cut face
		_tube(w.x, w.y, PIPE_RO, PIPE_RI, 90, 270, "shell", concrete, Vector3(0, ty, wz), RELIEF)
		_tube(w.x, w.y, PIPE_RO, PIPE_RI, 90, 270, "lining", lining, Vector3(0, ty, wz), RELIEF)
		# faint ambient glow in the broken-open stretch, plus a sheen of water on the floor
		var l := OmniLight3D.new()
		l.position = Vector3((w.x + w.y) / 2.0, ty, wz + 0.5)
		l.light_color = Color(0.35, 0.8, 0.85)
		l.light_energy = 0.3
		l.omni_range = 3.2
		add_child(l)
		var water := _box(Vector3((w.x + w.y) / 2.0, ty - PIPE_RI + 0.025, wz), Vector3(w.y - w.x, 0.05, 0.2), Color(0.1, 0.2, 0.22))
		water.set_shiny(Color(0.08, 0.16, 0.18), 0.3, 0.06)
		cursor = w.y
	_tube(cursor, tx + len, PIPE_RO, PIPE_RI, 0, 360, "shell", concrete, Vector3(0, ty, pz))
	# collars at the pipe joints
	var jx := tx + 1.2
	while jx < tx + len:
		var inside_window := false
		for w in wins:
			if jx > w.x - 0.25 and jx < w.y + 0.25:
				inside_window = true
		if not inside_window:
			_tube(jx - 0.09, jx + 0.09, PIPE_RO + 0.045, PIPE_RO - 0.02, 0, 360, "shell", collar, Vector3(0, ty, pz))
		jx += 2.4
	# a drain shaft down into every window, with ladder and a faint shaft of light
	var top := -0.3
	var bot := ty + PIPE_RO
	var floor_y := ty - PIPE_RI
	for wn in wins:
		_shaft((wn.x + wn.y) / 2.0, top, bot, floor_y, wz)
	# mice patrol the whole run but are only seen while passing a window
	var wv: Array[Vector2] = []
	for w in wins:
		wv.append(w)
	for i in rng.randi_range(2, 4) * n:
		var m := Mouse.new()
		m.x_min = tx + 0.6
		m.x_max = tx + len - 0.6
		m.speed = rng.randf_range(0.8, 1.6)
		m.windows = wv
		m.position = Vector3(rng.randf_range(m.x_min, m.x_max), floor_y + 0.06, wz)
		add_child(m)

# One drain shaft: dark well, rails and rungs of a ladder, a faint beam of light and the grate at the kerb.
func _shaft(sx: float, top: float, bot: float, floor_y: float, wz: float) -> void:
	var fz := face_z
	_box(Vector3(sx, (top + bot) / 2.0, fz + 0.02), Vector3(1.0, top - bot, 0.3), Color(0.05, 0.04, 0.08))
	for sgn in [-1.0, 1.0]:
		_box(Vector3(sx + sgn * 0.28, (top + bot) / 2.0, fz + 0.2), Vector3(0.05, top - bot, 0.05), Color(0.32, 0.28, 0.35))
	var ry := bot + 0.25
	while ry < top - 0.1:
		_cyl(Vector3(sx, ry, fz + 0.2), 0.025, 0.56, Color(0.42, 0.38, 0.42), true, Color.BLACK, 0.0, true)
		ry += 0.32
	var beam := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.0, top - floor_y)
	beam.mesh = qm
	var bm := ShaderMaterial.new()
	bm.shader = load("res://shaders/beam.gdshader")
	bm.set_shader_parameter("strength", 0.28)
	beam.material_override = bm
	beam.position = Vector3(sx, (top + floor_y) / 2.0, wz + 0.12)
	add_child(beam)
	# the grate at the kerb: dark frame, faintly glowing slots
	_box(Vector3(sx, 0.012, fz - 0.55), Vector3(1.2, 0.025, 0.9), Color(0.12, 0.1, 0.14))
	for i in 6:
		_box(Vector3(sx - 0.45 + i * 0.18, 0.026, fz - 0.55), Vector3(0.07, 0.01, 0.78), Color(0.0, 0.0, 0.0), Color(0.6, 0.8, 0.8), 0.9)

# One MultiMeshInstance3D for many copies of a kit model: mesh and (toon-restyled) materials are taken from a regular instance.
func _multi(model: String, xforms: Array, tint := Color.WHITE) -> void:
	var inst := Art.model(model, false)
	if inst == null or xforms.is_empty():
		return
	# merge every mesh of the model (they are many small ones) into one ArrayMesh with one surface per material
	var groups := {}      # material -> SurfaceTool
	var stack: Array = [inst]
	var rel := {}
	rel[inst] = Transform3D.IDENTITY
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var xf: Transform3D = rel[n]
		if n is MeshInstance3D and not String(n.name).begins_with("depth_marker"):
			var mi := n as MeshInstance3D
			for sidx in mi.mesh.get_surface_count():
				var ov := mi.get_surface_override_material(sidx)
				if ov == null:
					ov = mi.mesh.surface_get_material(sidx)
				if not groups.has(ov):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					groups[ov] = st
				(groups[ov] as SurfaceTool).append_from(mi.mesh, sidx, xf)
		for c in n.get_children():
			if c is Node3D:
				rel[c] = xf * (c as Node3D).transform
				stack.append(c)
	var mesh := ArrayMesh.new()
	for mat in groups:
		var st2: SurfaceTool = groups[mat]
		var fm: Material = mat
		if tint != Color.WHITE and mat is ShaderMaterial:
			fm = (mat as ShaderMaterial).duplicate()
			(fm as ShaderMaterial).set_shader_parameter("albedo", tint)
		st2.set_material(fm)
		st2.commit(mesh)
	if mesh.get_surface_count() == 0:
		inst.free()
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	inst.free()

func _underground_tiles(x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var fz := face_z
	var curb: Array = []
	var wall: Array = []
	var x := x0 + 2.0
	while x < x1:
		curb.append(Transform3D(Basis(), Vector3(x, -0.15, fz - 0.15)))
		wall.append(Transform3D(Basis(), Vector3(x, -0.6, fz - 0.28)))
		x += 4.0
	_multi("under_curb", curb)
	_multi("under_brick_wall", wall)
	_strata(x0, x1)
	_gravel_and_stones(x0, x1, rng)
	# the long copper pipes of the reference, a few depths, joined end to end
	for py in [-2.4, -4.6]:
		var pipes: Array = []
		var px := x0 + rng.randf_range(0.0, 30.0)
		while px < x1:
			pipes.append(Transform3D(Basis(), Vector3(px, py, fz - 0.4)))
			px += 4.0
			if rng.randf() < 0.045:
				px += rng.randf_range(10.0, 26.0)
		_multi("under_pipe_copper", pipes)

# Flat, calm layers instead of the old orange tiles: a band of gravel under the brick course, then three bands of dark brown earth (darker with depth) -
# the stones and the pipes sit in them.
func _strata(x0: float, x1: float) -> void:
	var fz := face_z
	var w := x1 - x0
	var cx := (x0 + x1) / 2.0
	var layers := [[-0.95, -1.55, Color(0.34, 0.31, 0.29)], [-1.55, -4.6, Color(0.27, 0.19, 0.14)], [-4.6, -9.2, Color(0.22, 0.15, 0.11)], [-9.2, -14.7, Color(0.17, 0.12, 0.09)]]
	for l in layers:
		var top: float = l[0]
		var bot: float = l[1]
		_box(Vector3(cx, (top + bot) / 2.0, fz - 0.43), Vector3(w, top - bot, 0.3), l[2])
	# a darker seam where two layers meet
	for y in [-1.55, -4.6, -9.2]:
		_box(Vector3(cx, y, fz - 0.27), Vector3(w, 0.07, 0.04), Color(0.1, 0.07, 0.06))

# Gravel (small pale stones) under the bricks and bigger, darker stones in the earth below; one MultiMesh per colour.
func _gravel_and_stones(x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var fz := face_z
	var sm := SphereMesh.new()
	sm.radial_segments = 6
	sm.rings = 3
	var cols := [Color(0.55, 0.52, 0.47), Color(0.43, 0.41, 0.38), Color(0.34, 0.31, 0.28), Color(0.27, 0.25, 0.23), Color(0.4, 0.34, 0.29)]
	var lists := [[], [], [], [], []]      # per colour: [x, y, radius, roll]
	var gx := x0
	while gx < x1:
		for row in 3:
			(lists[rng.randi() % 2] as Array).append([gx + rng.randf_range(0.0, 0.22) + row * 0.07, -1.0 - row * 0.19 + rng.randf_range(-0.05, 0.05), rng.randf_range(0.06, 0.13), 0.0])
		gx += 0.24
	var sx := x0
	while sx < x1:
		sx += rng.randf_range(0.22, 0.8)
		var sy := rng.randf_range(-14.0, -1.8)
		var r := rng.randf_range(0.1, 0.4)
		(lists[2 + rng.randi() % 3] as Array).append([sx, sy, r, rng.randf_range(-0.5, 0.5)])
	for k in cols.size():
		var items: Array = lists[k]
		if items.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = sm
		mm.instance_count = items.size()
		for i in items.size():
			var a: Array = items[i]
			var r: float = a[2]
			mm.set_instance_transform(i, Transform3D(Basis().rotated(Vector3.BACK, a[3]).scaled(Vector3(r * 1.35, r, r * 0.55)), Vector3(a[0], a[1], fz - 0.26)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = Art.toon(cols[k], Color.BLACK, 0.0, false)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)

func _underground(rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	var fz := face_z
	_sewer(rng, x0, x1 - x0)      # one unbroken sewer over the whole strip (the strips butt end to end)
	# roots hanging from the surface
	var x := x0
	while x < x1:
		x += rng.randf_range(2.0, 6.0)
		var rl := rng.randf_range(0.6, 1.8)
		_cyl(Vector3(x, -0.3 - rl / 2.0, fz + 0.04), 0.045, rl, Color(0.38, 0.28, 0.19), false)
	# rocks, bones and buried relics scattered on the face
	x = x0
	while x < x1:
		x += rng.randf_range(2.5, 6.0)
		var y := rng.randf_range(-12.0, -0.8)
		var roll := rng.randf()
		if roll < 0.0:      # (the stones are now made by _gravel_and_stones)
			var sm := SphereMesh.new()
			sm.radial_segments = 10
			sm.rings = 6
			var rock := MeshInstance3D.new()
			rock.mesh = sm
			rock.material_override = Art.toon(Color(0.22, 0.17, 0.25).lerp(Color(0.08, 0.05, 0.10), clampf(-y / 12.0, 0, 1)), Color.BLACK, 0.0, false)
			var sc := rng.randf_range(0.25, 0.8)
			rock.scale = Vector3(sc * 1.4, sc, sc * 0.5)
			rock.position = Vector3(x, y, fz)
			add_child(rock)
		elif roll < 0.7:
			# bone
			var bc := Color(0.50, 0.46, 0.40)
			var a := rng.randf_range(-0.6, 0.6)
			var b := _cyl(Vector3(x, y, fz + 0.06), 0.06, 0.8, bc)
			b.rotation_degrees.z = 90.0 + rad_to_deg(a)
			for e in [-1.0, 1.0]:
				var k := _cyl(Vector3(x + cos(a) * 0.4 * e, y + sin(a) * 0.4 * e, fz + 0.06), 0.11, 0.1, bc, false)
				k.rotation_degrees.x = 90.0
		elif roll < 0.85 and y < -3.0:
			# glowing alien relic crystal
			var col := Color(1.0, 0.25, 0.8) if rng.randf() < 0.5 else Color(0.2, 0.9, 1.0)
			var cm := PrismMesh.new()
			var cr := MeshInstance3D.new()
			cr.mesh = cm
			cr.material_override = Art.toon(col.darkened(0.6), col, 0.7, false)
			cr.scale = Vector3(0.4, rng.randf_range(0.7, 1.4), 0.3)
			cr.position = Vector3(x, y, fz + 0.05)
			cr.rotation_degrees.z = rng.randf_range(-25, 25)
			add_child(cr)
			var gl := OmniLight3D.new()
			gl.position = Vector3(x, y + 0.3, fz + 1.2)
			gl.light_color = col
			gl.light_energy = 0.8
			gl.omni_range = 4.0
			add_child(gl)

