class_name GroundScatter
extends RefCounted
# Pebbles, clods, straw, leaves, flower tufts and weeds on the strip in front of the lane in parts 2-3 (the bottom quarter of the frame was bare ground).
# Plan and review: docs/PLAN_rozptyl_zem.md. Three MultiMeshes per 60 m section (rock / tuft / flat), no shadows, no colliders, nothing inside |z| < LANE.
# One knob: GroundScatter.density (1.0 default, 0 = nothing is built). The candidates of a zone come from a seeded stream and the first
# round(N * density) are kept, so changing the density does not move the rest. Dev: `-- --no-scatter`, `-- --scatter=0.6`.
const Nature = preload("res://scripts/part2/zones/nature.gd")
const SECTION := 60.0
const Z_NEAR := 3.8      # the walkable corridor is |z| < Nature.LANE (3.4); the instance radius is added on top
const Z_FAR := 8.0
const MAX_PER_ZONE := 4000
const SEE_END := 90.0

static var density := _arg_density()

# per zone: n = instances per metre of route for [rock, tuft, flat]; ground = "flat" (y) or "nature" (amp); palettes per type
const PROFILE := {
	"estate": {"n": [0.22, 0.0, 0.35], "ground": 0.0, "rock": ["8a8c84", "6e706a", "a09a8a"], "tuft": ["6f8a4c", "8a9a5a"], "flat": ["5c5a50", "7a6e58", "8d8a80"]},
	"industry": {"n": [0.35, 0.0, 1.6], "ground": 0.0, "rock": ["7c7e78", "5f615c", "9a9486"], "tuft": ["6f8a4c", "7f8f52"], "flat": ["4a4a44", "6a5a46", "8a867a"]},
	"fields": {"n": [0.6, 2.25, 1.5], "ground": "nature", "amp": 0.85, "rock": ["7a6246", "8a7452", "6a5a42"], "tuft": ["8aa04e", "a2b05a", "d6c36a"], "flat": ["c9b06a", "b09a58", "6a5a3c"], "lane": {"y": 0.004, "n": [0.05, 0.3], "rut": ["6a5a42", "5a4a36"], "patch": ["7a6246", "5a4a36", "8a7a5a", "4a5a6a"]}},
	"forest": {"n": [1.25, 2.0, 2.25, 1.4], "fern": ["3f6a3a", "4f7a3c", "5a8a44", "2f5a34"], "ground": "nature", "amp": 1.0, "rock": ["6c6a5c", "5a5848", "7a5e40"], "tuft": ["4f7a3c", "6a8a44", "7a5e8a"], "flat": ["8a5a2c", "a06a30", "5a4630", "6a6a3a"], "lane": {"y": 0.004, "n": [0.06, 0.4], "rut": ["4a3a2c", "3a3026"], "patch": ["5a4630", "3a3026", "6a5a3a", "3a4a58"]}},
	"jzd": {"n": [1.25, 1.25, 1.75], "ground": 0.0, "rock": ["6a5a46", "7a7a70", "5a5242"], "tuft": ["6a8a44", "a2b05a"], "flat": ["4a4034", "b9a15f", "3a342c"], "lane": {"y": 0.12, "n": [0.05, 0.3], "rut": ["3c4244", "4a504d"], "patch": ["9aa09a", "4a504d", "2b3033", "3a4a58"]}},
	"zetor": {"n": [0.6, 2.25, 1.5], "ground": "nature", "amp": 0.85, "rock": ["7a6246", "8a7452", "6a5a42"], "tuft": ["8aa04e", "a2b05a", "8aa04e", "d6c36a"], "flat": ["c9b06a", "b09a58", "6a5a3c"], "lane": {"y": 0.004, "n": [0.05, 0.3], "rut": ["6a5a42", "5a4a36"], "patch": ["7a6246", "5a4a36", "8a7a5a", "4a5a6a"]}},
	"les3": {"n": [1.25, 2.0, 2.25, 1.4], "fern": ["3f6a3a", "4f7a3c", "5a8a44", "2f5a34"], "ground": "nature", "amp": 1.0, "rock": ["6c6a5c", "5a5848", "7a5e40"], "tuft": ["4f7a3c", "6a8a44", "4f7a3c", "7a5e8a"], "flat": ["8a5a2c", "a06a30", "5a4630", "6a6a3a"], "lane": {"y": 0.004, "n": [0.06, 0.4], "rut": ["4a3a2c", "3a3026"], "patch": ["5a4630", "3a3026", "6a5a3a", "3a4a58"]}},
	"pole3": {"n": [0.6, 2.5, 1.5], "ground": "nature", "amp": 0.85, "rock": ["7a6246", "8a8c82", "6a5a42"], "tuft": ["8aa04e", "a2b05a", "8aa04e", "a2b05a", "d6c36a"], "flat": ["c9b06a", "b09a58", "7a6e44"], "lane": {"y": 0.004, "n": [0.05, 0.3], "rut": ["6a5a42", "5a4a36"], "patch": ["7a6246", "5a4a36", "8a7a5a", "4a5a6a"]}},
	# C1 (2026-11-29): rocks in the fields 1.38 -> 0.6 per metre: up close a stone every 70 cm read as a scattered pattern, not a field edge
	"letiste": {"n": [0.15, 2.25, 0.4], "ground": 0.03, "rock": ["8a8c82", "7a7c72", "a09a8a"], "tuft": ["8aa04e", "6f8a4c", "8aa04e", "a2b05a"], "flat": ["6f8448", "9a9658", "7d8450"]},      # (no white tufts: they read as shards)
}

static var _meshes := {}

static func _arg_density() -> float:
	var d := 1.0
	for a in OS.get_cmdline_user_args():
		if a == "--no-scatter":
			d = 0.0
		elif a.begins_with("--scatter="):
			d = clampf(float(a.substr(10)), 0.0, 2.0)
	return d

# parent: the node the zone was built under (local x = the x the zone builds with); x0..x1 clip the route part this call covers.
static func add(parent: Node3D, id: String, x0: float, x1: float) -> void:
	if density <= 0.0 or not PROFILE.has(id) or x1 <= x0:
		return
	var node_name := "GroundScatter_" + id
	if parent.has_node(node_name):
		return      # one layer per zone and parent (the fields are built twice)
	var prof: Dictionary = PROFILE[id]
	var holder := Node3D.new()
	holder.name = node_name
	parent.add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) ^ 0x5CA77E4
	var budget := int(MAX_PER_ZONE * minf(density, 1.0))
	var made := 0
	var off := Vector3.ZERO      # the holder's offset in the frame of Part2Kit's prop registry
	var n: Node = parent
	while n is Node3D:
		off += (n as Node3D).position
		n = n.get_parent()
	var sections := int(ceil((x1 - x0) / SECTION))
	for s in sections:
		var a := x0 + s * SECTION
		var b := minf(a + SECTION, x1)
		var xf := {0: [], 1: [], 2: [], 3: []}
		var col := {0: [], 1: [], 2: [], 3: []}
		for type in prof.n.size():
			var want := float(prof.n[type]) * (b - a) * density
			var count := int(round(want))
			var keys: Array = prof[["rock", "tuft", "flat", "fern"][type]]
			# the candidate stream is generated for density 1 and cut, so a lower density keeps the first part of the same positions
			var total := int(round(float(prof.n[type]) * (b - a)))
			for i in total:
				var x := rng.randf_range(a, b)
				var z := rng.randf_range(Z_NEAR, Z_FAR)
				var tint := Color(keys[rng.randi() % keys.size()])
				var size := rng.randf_range(0.5, 1.0)
				var yaw := rng.randf_range(0.0, TAU)
				var squash := rng.randf_range(0.6, 1.2)
				if i >= count or made >= budget:
					continue
				if id == "fields" and type == 1 and x >= 1368.0 and x < 1748.0 and "--no-meadow" not in OS.get_cmdline_user_args():
					continue
				if type != 2 and Part2Kit.occupied_xz(Vector3(x, 0.0, z) + off, 0.35 * size + 0.1):
					continue      # not inside a bench, a bin, a barrel ... (the prop registry of Part2Kit)
				made += 1
				var y := _ground_y(prof, x, z)
				var t := _transform(type, Vector3(x, y, z), size, yaw, squash)
				xf[type].append(t)
				col[type].append(tint.srgb_to_linear())
		if prof.has("lane"):      # the walkable lane itself: ruts along the route, mud, puddles (flat, 2 mm above the surface, no collision)
			var lp: Dictionary = prof.lane
			var ln: Array = lp.n
			var total_r := int(round(float(ln[0]) * (b - a)))
			var total_p := int(round(float(ln[1]) * (b - a)))
			var count_r := int(round(float(ln[0]) * (b - a) * density))
			var count_p := int(round(float(ln[1]) * (b - a) * density))
			for i in total_r:
				var rx := rng.randf_range(a, b)
				var rz := rng.randf_range(-2.4, 2.2)
				var rlen := rng.randf_range(4.0, 11.0)
				var rtint := Color(lp.rut[rng.randi() % lp.rut.size()])
				if i >= count_r or made >= budget:
					continue
				made += 1
				xf[2].append(Transform3D(Basis().scaled(Vector3(rlen, 1.0, rng.randf_range(0.18, 0.34))), Vector3(rx, float(lp.y), rz)))
				col[2].append(rtint.srgb_to_linear())
			for i in total_p:
				var px := rng.randf_range(a, b)
				var pz := rng.randf_range(-2.6, 2.4)
				var ptint := Color(lp.patch[rng.randi() % lp.patch.size()])
				var pw := rng.randf_range(0.7, 2.2)
				var pyaw := rng.randf_range(0.0, TAU)
				if i >= count_p or made >= budget:
					continue
				made += 1
				xf[2].append(Transform3D(Basis(Vector3.UP, pyaw).scaled(Vector3(pw, 1.0, pw * rng.randf_range(0.45, 0.8))), Vector3(px, float(lp.y) + 0.002, pz)))
				col[2].append(ptint.srgb_to_linear())
		for type in 4:
			if xf[type].is_empty():
				continue
			# Flat instances intersect undulating terrain; the terrain shader already paints the track.
			if type == 2 and prof.ground is String and "--no-fix-scatter-flats" not in OS.get_cmdline_user_args():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = _mesh(type)
			mm.instance_count = xf[type].size()
			for i in xf[type].size():
				mm.set_instance_transform(i, xf[type][i])
				mm.set_instance_color(i, col[type][i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%d" % [["Rock", "Tuft", "Flat", "Fern"][type], s]
			mmi.multimesh = mm
			mmi.material_override = Art.toon(Color.WHITE, Color.BLACK, 0.0, false, 0.0, true, false)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = SEE_END
			holder.add_child(mmi)

static func _ground_y(prof: Dictionary, x: float, z: float) -> float:
	if prof.ground is String:
		return Nature.height(x, z, float(prof.amp))
	return float(prof.ground)

# rock: a squashed blob sunk 40 % of its height into the ground; tuft: crossed blades planted at the foot; flat: a patch lying 2 mm above the surface.
static func _transform(type: int, pos: Vector3, size: float, yaw: float, squash: float) -> Transform3D:
	var basis := Basis(Vector3.UP, yaw)
	if type == 3:      # fern: a fan of arching fronds, planted at the foot
		var fw := 0.5 + 0.9 * size
		return Transform3D(basis.scaled(Vector3(fw, fw * (0.8 + 0.3 * squash), fw)), pos + Vector3(0, -0.02, 0))
	match type:
		0:
			var w := 0.2 + 0.4 * size
			var h := w * 0.55 * squash
			basis = basis.scaled(Vector3(w, h, w * (0.7 + 0.3 * squash)))
			return Transform3D(basis, pos + Vector3(0, h * 0.1, 0))
		1:
			var hh := 0.25 + 0.35 * size
			basis = basis.scaled(Vector3(hh * 1.3, hh, hh * 1.3))
			return Transform3D(basis, pos + Vector3(0, -0.02, 0))
		_:
			var w2 := 0.4 + 1.0 * size
			basis = basis.scaled(Vector3(w2, 1.0, w2 * (0.45 + 0.4 * squash)))
			return Transform3D(basis, pos + Vector3(0, 0.002, 0))

static func _mesh(type: int) -> ArrayMesh:
	if _meshes.has(type):
		return _meshes[type]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if type == 3:      # a fern: seven arching fronds, each a two-segment strip, dark at the root and light at the tip, double sided
		for f in 7:
			var ang := f * TAU / 7.0
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var side := Vector3(-dir.z, 0.0, dir.x)
			var p0 := dir * 0.03
			var p1 := dir * 0.32 + Vector3(0, 0.5, 0)
			var p2 := dir * 0.62 + Vector3(0, 0.38, 0)
			var strip := [[p0 - side * 0.05, p0 + side * 0.05, 0.45], [p1 - side * 0.09, p1 + side * 0.09, 0.8], [p2, p2, 1.0]]
			for i in 2:
				var a: Array = strip[i]
				var b: Array = strip[i + 1]
				var quad := [[a[0], a[2]], [a[1], a[2]], [b[0], b[2]], [a[1], a[2]], [b[1], b[2]], [b[0], b[2]]]
				for v in quad:
					st.set_color(Color(v[1], v[1], v[1]))
					st.add_vertex(v[0])
				for v in [quad[2], quad[1], quad[0], quad[5], quad[4], quad[3]]:      # the back side
					st.set_color(Color(v[1], v[1], v[1]))
					st.add_vertex(v[0])
		st.generate_normals()
		var fm := st.commit()
		_meshes[type] = fm
		return fm
	match type:
		0:      # a low-poly blob, unit width: darker on the underside (fake contact shadow)
			var sphere := SphereMesh.new()
			sphere.radial_segments = 10
			sphere.rings = 5
			sphere.radius = 0.5
			sphere.height = 1.0
			var arrays := sphere.get_mesh_arrays()
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var cols := PackedColorArray()
			for v in verts:
				var k := clampf(0.55 + (v.y + 0.5) * 0.45, 0.55, 1.0)
				cols.append(Color(k, k, k))
			arrays[Mesh.ARRAY_COLOR] = cols
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			_meshes[type] = am
			return am
		1:      # three crossed blades, dark at the root, light at the tip
			for blade in 3:
				var ang := blade * PI / 3.0
				var dir := Vector3(cos(ang), 0.0, sin(ang))
				var base_l := -dir * 0.12
				var base_r := dir * 0.12
				var tip := Vector3(sin(ang) * 0.05, 1.0, cos(ang) * 0.05)
				st.set_color(Color(0.5, 0.5, 0.5)); st.add_vertex(base_l)
				st.set_color(Color(0.5, 0.5, 0.5)); st.add_vertex(base_r)
				st.set_color(Color(1.0, 1.0, 1.0)); st.add_vertex(tip)
				st.set_color(Color(0.5, 0.5, 0.5)); st.add_vertex(base_r)
				st.set_color(Color(0.5, 0.5, 0.5)); st.add_vertex(base_l)
				st.set_color(Color(1.0, 1.0, 1.0)); st.add_vertex(tip)
		_:      # a flat patch: an irregular 10-gon fan (2026-11-15: the single quad read as a grey plate with hard corners), brighter in the middle, a little darker at the rim
			var radii := [0.5, 0.38, 0.47, 0.33, 0.5, 0.41, 0.35, 0.48, 0.4, 0.46]
			var n := radii.size()
			for i in n:
				var a0 := TAU * i / n
				var a1 := TAU * (i + 1) / n
				var r0: float = radii[i]
				var r1: float = radii[(i + 1) % n]
				st.set_color(Color.WHITE)
				st.add_vertex(Vector3.ZERO)
				st.set_color(Color(0.82, 0.82, 0.82))
				st.add_vertex(Vector3(cos(a0) * r0, 0, sin(a0) * r0))
				st.set_color(Color(0.82, 0.82, 0.82))
				st.add_vertex(Vector3(cos(a1) * r1, 0, sin(a1) * r1))
	st.generate_normals()
	var m := st.commit()
	_meshes[type] = m
	return m
