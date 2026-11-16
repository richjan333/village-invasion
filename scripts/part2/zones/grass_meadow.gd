class_name GrassMeadow
extends Node3D

const Nature = preload("res://scripts/part2/zones/nature.gd")
const CANDIDATES := 10.0
const FAR := Vector3(1e5, 1e5, 0.6)
var material: ShaderMaterial
var meshes: Array[ArrayMesh] = []
var chunks: Array[MultiMeshInstance3D] = []
var player: Node3D

func _ready() -> void:
	player = get_tree().current_scene.get("player") as Node3D

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		player = get_tree().current_scene.get("player") as Node3D
	if not is_instance_valid(player):
		return
	var p := player.global_position
	material.set_shader_parameter("chars", PackedVector3Array([Vector3(p.x, p.z, 0.65), FAR, FAR]))
	for chunk in chunks:
		chunk.visible = chunk.global_position.distance_to(p) < 29.0

func setup() -> void:
	material = ShaderMaterial.new()
	material.shader = load("res://shaders/grass_meadow.gdshader")
	material.set_shader_parameter("chars", PackedVector3Array([FAR, FAR, FAR]))
	meshes = [_blade_geo(3, 7, 1.0), _blade_geo(17, 9, 0.85), _blade_geo(29, 6, 1.2)]

func _blade_geo(seed_value: int, blades: int, height_scale: float) -> ArrayMesh:
	var state := [seed_value]
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for b in blades:
		var ang := _rnd(state) * 6.283
		var rad := sqrt(_rnd(state)) * 0.12
		var cx := cos(ang) * rad
		var cz := sin(ang) * rad
		var yaw := ang + (_rnd(state) - 0.5) * 2.2
		var cy := cos(yaw)
		var sy := sin(yaw)
		var hgt := (0.30 + _rnd(state) * 0.30) * height_scale
		var width := 0.030 + _rnd(state) * 0.016
		var lean := 0.12 + _rnd(state) * 0.45
		var bend := 0.25 + _rnd(state) * 0.55
		var shade := 0.88 + _rnd(state) * 0.24
		var base := vertices.size()
		for k in 4:
			var h := k / 3.0
			var z := hgt * (lean * h + bend * h * h)
			var w := width * (1.0 - pow(h, 1.6) * 0.85) * 0.5 if k < 3 else 0.0
			for s in ([-1.0, 1.0] if k < 3 else [0.0]):
				var lx: float = s * w
				vertices.append(Vector3(cx + lx * cy + z * sy, hgt * h, cz - lx * sy + z * cy))
				var nx: float = s * 0.5
				var nz := 0.55 * (1.0 - h * 0.4)
				normals.append(Vector3(nx * cy + nz * sy, 0.55 + 0.55 * h, -nx * sy + nz * cy).normalized())
				uvs.append(Vector2(0.0, h))
				colors.append(Color(shade, shade, shade))
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2, base + 2, base + 3, base + 4, base + 3, base + 5, base + 4, base + 4, base + 5, base + 6]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _rnd(state: Array) -> float:
	state[0] = (state[0] * 16807) % 2147483647
	return float(state[0]) / 2147483647.0

func _hash2(x: float, z: float) -> float:
	return fposmod(sin(x * 127.1 + z * 311.7) * 43758.5453, 1.0)

func _vn(x: float, z: float) -> float:
	var ix := floorf(x)
	var iz := floorf(z)
	var fx := x - ix
	var fz := z - iz
	var u := fx * fx * (3.0 - 2.0 * fx)
	var v := fz * fz * (3.0 - 2.0 * fz)
	return lerpf(lerpf(_hash2(ix, iz), _hash2(ix + 1.0, iz), u), lerpf(_hash2(ix, iz + 1.0), _hash2(ix + 1.0, iz + 1.0), u), v)

func _fbm(x: float, z: float) -> float:
	return _vn(x, z) * 0.55 + _vn(x * 2.1 + 7.0, z * 2.1 + 3.0) * 0.3 + _vn(x * 4.3 + 1.0, z * 4.3 + 9.0) * 0.15

# Coordinates are the fields' physical coordinates. Near buildings, stay in the verge.
func add_strip(parent: Node3D, x0: float, x1: float, junction := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x0 * 71.0) + (17 if junction else 7)
	var start := x0
	while start < x1:
		var end := minf(start + 10.0, x1)
		var transforms := [[], [], []]
		var colors := [[], [], []]
		for i in int(round((end - start) * 18.0 * CANDIDATES)):
			var x := rng.randf_range(start, end)
			var z := rng.randf_range(-9.0, 9.0)
			var az := absf(z)
			var dens := clampf((az - 0.9) / 2.3, 0.0, 1.0)
			if junction and absf(x - 1450.0) < 3.2:
				continue
			# PLAN places buildings behind z=-6.6; do not grow through them.
			if not junction and x >= 1548.0 and z < -6.0:
				continue
			var nx := x
			var dry := smoothstep(0.5, 0.74, _fbm(nx / 10.0, z / 10.0))
			var patch_density := 0.18 + 0.82 * smoothstep(0.18, 0.34, _fbm(nx / 7.0 + 50.0, z / 7.0 + 9.0))
			if rng.randf() > dens * patch_density * 0.8:
				continue
			var h := (0.72 + 0.62 * _fbm(nx / 6.0 + 20.0, z / 6.0)) * rng.randf_range(0.8, 1.25)
			if az < 3.2:
				h *= 0.4 + 0.6 * (az - 0.9) / 2.3
			var variation := rng.randf()
			var width := h * (0.9 + variation * 0.3)
			var basis := Basis(Vector3.UP, rng.randf() * 6.283) * Basis.from_scale(Vector3(width, h, width))
			var y := 0.0 if junction else Nature.height(x, z, 0.85)
			var variant := rng.randi_range(0, 2)
			transforms[variant].append(Transform3D(basis, Vector3(x - (start + end) * 0.5, y - 0.02, z)))
			dry = clampf(dry + (variation - 0.5) * 0.35, 0.0, 1.0)
			colors[variant].append(Color8(int(104 + 46 * dry + (variation - 0.5) * 20), int(136 + 2 * dry + (variation - 0.5) * 18), int(62 + 6 * dry)))
		for variant in 3:
			if transforms[variant].is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = meshes[variant]
			mm.instance_count = transforms[variant].size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, transforms[variant][i])
				mm.set_instance_color(i, colors[variant][i])
			var node := MultiMeshInstance3D.new()
			node.name = "Meadow_%d_%d" % [int(start), variant]
			node.multimesh = mm
			node.material_override = material
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.position.x = (start + end) * 0.5
			parent.add_child(node)
			chunks.append(node)
		start = end
