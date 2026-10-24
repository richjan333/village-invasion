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

# Terrain height. `reach` is how far (m) from the lane edge the full amplitude is reached.
static func height(x: float, z: float, amp := 0.28, reach := 3.5) -> float:
	var d := maxf(absf(z) - LANE, 0.0)
	var w := smoothstep(0.0, reach, d) * smoothstep(18.0, 42.0, absf(x - JUNCTION_X))
	if w <= 0.0:
		return 0.0
	var n := _n()
	var h := w * amp * (n.get_noise_2d(x, z) * 0.75 + _noise2.get_noise_2d(x * 1.0, z * 1.0) * 0.25 - 0.18)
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 80.0   # no shadows, 80 m range: same budget class as the tree canopies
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

static func ground_material(strength := 0.34) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground_organic.gdshader")
	m.set_shader_parameter("noise_tex", noise_texture())
	m.set_shader_parameter("strength", strength)
	return m

# Heightfield from x0..x1, z0..z1 in 40 m stretches (culled separately). `colorer(x, z, h) -> Color`
# paints the vertices; `amp` is the undulation in metres. The far edge z0 is pulled down to `edge_y`
# so it tucks under the distant crop parcels.
static func terrain(parent: Node3D, x0: float, x1: float, z0: float, z1: float, colorer: Callable, amp := 0.28, step := 1.25, edge_y := -0.04, title := "Terrain", chunk := 40.0, xoff := 0.0) -> void:
	var mat := ground_material()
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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		a = b
