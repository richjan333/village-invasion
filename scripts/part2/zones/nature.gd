extends RefCounted
# Organic ground and Tripo vegetation (assets/nature, made by tools/make_nature.py).
# Everything is instanced: one MultiMesh per kind and 40 m stretch, no colliders.
# Terrain: a smooth noise heightfield that stays dead flat around the z=0 travel lane and only
# undulates further away; `height(x, z)` lets the dressing sit on it.
const JUNCTION_X := 1450.0   # the fields junction patch is flat: terrain fades to y = 0 around it
const LANE := 3.4          # |z| below this: flat ground, exactly y = 0
const KINDS := ["tree_oak", "tree_dead", "bush", "grass"]
static var ridge := 0.0        # set by the zone before building: height (m) of the rolling bank behind the field/forest
static var cross_x := -1.0
static var ridge_far := 47.0
static var _meshes := {}
static var _tex := {}
static var _noise: FastNoiseLite
static var _noise2: FastNoiseLite
static var _ground_mat: ShaderMaterial
static var _noise_tex: ImageTexture

static func _n() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 4242
		_noise.frequency = 0.075
		_noise.fractal_octaves = 3
		_noise2 = FastNoiseLite.new()
		_noise2.seed = 99
		_noise2.frequency = 0.22
	return _noise

# The bumpy stretches of the route (field tracks and forest roads): the lane itself rolls by LANE_BUMP metres there, calm at the
# edges (towns, the farm yard), at the junction patch and at set pieces whose floors are built flat. [x0, x1, fade-in, fade-out].
const LANE_BUMP := 0.22
const ROUGH := [[1348.0, 1728.0, 20.0, 20.0], [1960.0, 2590.0, 24.0, 20.0]]
const CALM := [[1400.0, 1420.0], [1548.0, 1556.0], [1660.0, 1678.0], [1700.0, 1716.0], [2186.0, 2240.0], [2570.0, 2590.0]]    # evidence, shelter, mud, huts

# 0..1: how bumpy the lane is at route x.
static func lane_env(x: float) -> float:
	var e := 0.0
	for r in ROUGH:
		e = maxf(e, smoothstep(r[0], r[0] + r[2], x) * (1.0 - smoothstep(r[1] - r[3], r[1], x)))
	if e <= 0.0:
		return 0.0
	for c in CALM:
		e *= 1.0 - (smoothstep(c[0] - 6.0, c[0], x) * (1.0 - smoothstep(c[1], c[1] + 6.0, x)))
	return e * smoothstep(48.0, 72.0, absf(x - JUNCTION_X))

# Rolling lane profile in metres: ~8 m swells, ~5 m rises and ~3.5 m bumps (the terrain mesh is 0.8 m on a track, so these are resolved). z only varies it slowly so a bump is a whole ridge across the track.
static func lane_h(x: float, z: float) -> float:
	var e := lane_env(x)
	if e <= 0.0:
		return 0.0
	_n()
	var n := _noise.get_noise_2d(x * 1.6 + 700.0, z * 0.12) * 0.7 + _noise2.get_noise_2d(x * 0.9 + 300.0, z * 0.1) * 0.5 + _noise2.get_noise_2d(x * 1.4 + 90.0, z * 0.25 + 40.0) * 0.3
	return e * LANE_BUMP * (n * 1.2 + 0.05)

# The forest behind the farm (part 3) rolls in real hills: four rises with valleys between, a pond in the first valley and a brook after the second
# hill, flat again from FOREST3_FLAT (the hut and the rest spot). They are built in the forest's physical coordinates (Part2.phys_x), which overlap the
# route coordinates of the later zones, so they only exist while ZoneLes3 builds (`forest3`). The same at every z (a hill, not a bump of the lane),
# a bit higher towards the back so the woods climb into the haze.
static var forest3 := false
static var clip_y := -1000.0      # the waterline of the part-3 ponds while the forest builds: the ground shader cuts what lies below it for the mirror camera (WaterReflect)
const FOREST3_FLAT := 2716.0
const HILLS3 := [[2252.0, 2314.0, 6.0], [2376.0, 2480.0, 6.4], [2506.0, 2630.0, 5.8], [2650.0, 2712.0, 3.2]]      # x from, x to, crest height (m); the first rise is short and steep (playtest 2026-11-09)
# water: x0, x1, centre z, half z, depth, ramp (m of bank at each end)
const PONDS3 := [[2344.0, 2368.0, -2.5, 7.0, 1.4, 3.5], [2491.0, 2497.0, -17.0, 23.0, 1.1, 1.8]]
static func hill3(x: float, z: float) -> float:
	if not forest3 or x <= 2252.0 or x >= FOREST3_FLAT:
		return 0.0
	var h := 0.0
	for hl in HILLS3:
		if x > hl[0] and x < hl[1]:
			h += hl[2] * pow(sin(PI * (x - hl[0]) / (hl[1] - hl[0])), 2.0)
	var back := (1.0 + 0.6 * smoothstep(8.0, 34.0, -z)) * (1.0 - smoothstep(54.0, 70.0, -z))      # the woods climb into the haze and sink again at the far edge of the mesh
	h *= back
	for pd in PONDS3:
		h -= pd[4] * _pond_i(pd, x, z)      # the bowls cut the valley floors
	return h

static func _pond_i(pd: Array, x: float, z: float) -> float:
	var r: float = pd[5]
	var along := smoothstep(pd[0] - r * 0.3, pd[0] + r * 0.7, x) * (1.0 - smoothstep(pd[1] - r * 0.7, pd[1] + r * 0.3, x))
	return along * (1.0 - smoothstep(pd[3] * 0.55, pd[3], absf(z - pd[2])))

# 0..1: how deep in any water bowl (steep banks at both ends, rounded in z).
static func pond_mask(x: float, z: float) -> float:
	if not forest3:
		return 0.0
	var m := 0.0
	for pd in PONDS3:
		m = maxf(m, _pond_i(pd, x, z))
	return m

# Terrain height. `reach` is how far (m) from the lane edge the full amplitude is reached.
# A log lying along x on the terrain (2026-11-22, Rich: logs stayed level on a slope): the mean height under its two ends and the
# pitch in degrees (+: rising towards +x). For a Block.cyl along x use rotation_degrees.z = 90 + pitch.
static func along_slope(x: float, z: float, length: float, amp := 0.28) -> Vector2:
	var a := height(x - length * 0.5, z, amp)
	var b := height(x + length * 0.5, z, amp)
	return Vector2((a + b) * 0.5, rad_to_deg(atan2(b - a, length)))

# The same across z (a log lying along z): rotation_degrees.x = 90 - pitch for a Block.cyl along z.
static func across_slope(x: float, z: float, length: float, amp := 0.28) -> Vector2:
	var a := height(x, z - length * 0.5, amp)
	var b := height(x, z + length * 0.5, amp)
	return Vector2((a + b) * 0.5, rad_to_deg(atan2(b - a, length)))

static func height(x: float, z: float, amp := 0.28, reach := 3.5) -> float:
	var d := maxf(absf(z) - LANE, 0.0)
	var w := smoothstep(0.0, reach, d) * smoothstep(18.0, 42.0, absf(x - JUNCTION_X))
	var lane := lane_h(x, z) * (1.0 - smoothstep(0.0, reach + 2.0, d)) + hill3(x, z)
	if w <= 0.0:
		return lane
	var n := _n()
	var h := lane + w * amp * (n.get_noise_2d(x, z) * 0.75 + _noise2.get_noise_2d(x * 1.0, z * 1.0) * 0.25 - 0.18)
	if ridge > 0.0 and z < 0.0:
		var back := -z - LANE
		var win := smoothstep(4.0, ridge_far * 0.5, back) * (1.0 - smoothstep(ridge_far * 0.65, ridge_far - 2.0, back))
		h += ridge * win * (0.65 + 0.7 * n.get_noise_2d(x * 0.8 + 300.0, 0.0))
	return h

static func mesh_of(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var ps := load("res://assets/nature/%s.glb" % kind) as PackedScene
	var m: Mesh = null
	if ps:
		var inst := ps.instantiate()
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			m = (mi as MeshInstance3D).mesh
			var mat := (mi as MeshInstance3D).get_active_material(0)
			if mat is BaseMaterial3D:
				_tex[kind] = (mat as BaseMaterial3D).albedo_texture
			break
		inst.free()
	_meshes[kind] = m
	return m

static func material(kind: String, sway := 0.04, mist := 0.0) -> ShaderMaterial:
	mesh_of(kind)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/nature.gdshader")
	m.set_shader_parameter("albedo_tex", _tex.get(kind))
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("mist", mist)
	return m

# One MultiMeshInstance3D: `xf` transforms, optional per-instance tints. Grass blades are single-sided cards.
static func scatter(parent: Node3D, kind: String, xf: Array[Transform3D], tints: PackedColorArray, title: String, sway := 0.04, mist := 0.0) -> MultiMeshInstance3D:
	var mesh := mesh_of(kind)
	if mesh == null or xf.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, tints[i] if i < tints.size() else Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.name = title
	mi.multimesh = mm
	mi.material_override = material(kind, sway, mist)
	# Only the trees (a few dozen per zone, 80 m range) cast shadows; grass and bushes are thousands of instances and stay out of the cascades.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in ["tree_oak", "tree_dead"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 80.0   # 80 m range: same budget class as the tree canopies
	mi.visibility_range_end_margin = 12.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)
	return mi

# Builds Transform3D with a yaw, non-uniform size (w, h) and a position.
static func xform(p: Vector3, yaw: float, w: float, h: float, tilt := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	b = b.scaled(Vector3(w, h, w))
	return Transform3D(b, p)

static func noise_texture() -> ImageTexture:
	if _noise_tex == null:
		var f := FastNoiseLite.new()
		f.seed = 7
		f.frequency = 0.03
		f.fractal_octaves = 4
		var img := f.get_seamless_image(256, 256)
		img.convert(Image.FORMAT_L8)
		img.generate_mipmaps()
		_noise_tex = ImageTexture.create_from_image(img)
	return _noise_tex

# `path`: {color, z, half, ruts: [z, z], rut_color, mid_color (optional)} paints the dirt track and its ruts into the ground shader,
# so the track follows the bumps (flat slab boxes would be swallowed by them). Empty = no track.
static func ground_material(strength := 0.34, path := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground_organic.gdshader")
	m.set_shader_parameter("noise_tex", noise_texture())
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("clip_y", clip_y)
	if not path.is_empty():
		m.set_shader_parameter("path_color", path.color)
		m.set_shader_parameter("path_z", float(path.z))
		m.set_shader_parameter("path_half", float(path.half))
		var ruts: Array = path.ruts
		m.set_shader_parameter("rut_z", Vector2(ruts[0], ruts[1]))
		m.set_shader_parameter("rut_color", path.rut_color)
		m.set_shader_parameter("forest_floor", float(path.get("forest", 0.0)))
		if path.has("mid_color"):
			m.set_shader_parameter("mid_color", path.mid_color)
			m.set_shader_parameter("mid_z", float(path.mid_z))
	return m

# Walkable collision that matches height() along the lane: a trimesh over x0..x1 and |z| <= half_z (top = the terrain, solid from both sides), centred on
# x = (x0 + x1) / 2 like the flat slab it replaces so the junction trim still finds it. Layer 1 like Solid.
static func lane_collider(parent: Node3D, x0: float, x1: float, amp: float, half_z := 7.0, xoff := 0.0) -> StaticBody3D:
	var mid := (x0 + x1) * 0.5
	var nx := int(ceilf((x1 - x0) / 0.75))
	var nz := int(ceilf(half_z * 2.0 / 0.75))
	var faces := PackedVector3Array()
	for i in nx:
		for j in nz:
			var xa := lerpf(x0, x1, float(i) / nx)
			var xb := lerpf(x0, x1, float(i + 1) / nx)
			var za := lerpf(-half_z, half_z, float(j) / nz)
			var zb := lerpf(-half_z, half_z, float(j + 1) / nz)
			var p00 := Vector3(xa - mid, height(xa + xoff, za, amp), za)
			var p10 := Vector3(xb - mid, height(xb + xoff, za, amp), za)
			var p01 := Vector3(xa - mid, height(xa + xoff, zb, amp), zb)
			var p11 := Vector3(xb - mid, height(xb + xoff, zb, amp), zb)
			faces.append_array([p00, p01, p10, p10, p01, p11])      # two triangles per cell
	var body := StaticBody3D.new()
	body.name = "LaneCollider"
	body.collision_layer = 1
	body.position = Vector3(mid, 0, 0)
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true      # no winding worries: solid from both sides
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body

# Heightfield from x0..x1, z0..z1 in 40 m stretches (culled separately). `colorer(x, z, h) -> Color`
# paints the vertices; `amp` is the undulation in metres. The far edge z0 is pulled down to `edge_y`
# so it tucks under the distant crop parcels.
static func terrain(parent: Node3D, x0: float, x1: float, z0: float, z1: float, colorer: Callable, amp := 0.28, step := 1.25, edge_y := -0.04, title := "Terrain", chunk := 40.0, xoff := 0.0, path := {}) -> void:
	var mat := ground_material(0.34, path)
	step = step if path.is_empty() else minf(step, 0.8)      # a bumpy track needs a finer mesh than 1.25 m
	var a := x0
	while a < x1:
		var b := minf(a + chunk, x1)
		var nx := int(ceilf((b - a) / step))
		var nz := int(ceilf((z1 - z0) / step))
		var verts := PackedVector3Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for j in nz + 1:
			var z := lerpf(z0, z1, float(j) / nz)
			for i in nx + 1:
				var x := lerpf(a, b, float(i) / nx)
				var h := height(x + xoff, z, amp)
				# taper to the depth parcels at the far edge
				h = lerpf(edge_y, h, smoothstep(z0, z0 + 3.0, z))
				verts.append(Vector3(x, h, z))
				cols.append(colorer.call(x + xoff, z, h))
				uvs.append(Vector2(x + xoff, z))
		for j in nz:
			for i in nx:
				var v0 := j * (nx + 1) + i
				var v1 := v0 + 1
				var v2 := v0 + nx + 1
				var v3 := v2 + 1
				idx.append_array([v0, v1, v2, v1, v3, v2])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		# smooth normals via SurfaceTool
		var st := SurfaceTool.new()
		st.create_from(am, 0)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "%s_%d" % [title, int(a)]
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if path.is_empty() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON      # bumps shade each other in the low sun
		parent.add_child(mi)
		a = b
