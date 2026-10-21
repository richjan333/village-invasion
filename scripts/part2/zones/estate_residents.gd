extends Node3D
# The people and pigeons of the estate's back yards (see estate_fill.gd). Short overheard exchanges play once when the hero passes
# and no alien is about; pigeons peck on the pavement and take off when he comes close. Nothing here collides, fights or can be hit.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const ACTIVE := 30.0      # farther than this along x a flock does no per-frame work

var scenes: Array = []    # {x, range, lines: [[StageActor or null for the hero, text]], done}
var flocks: Array = []    # {mm: MultiMesh, base: Array[Transform3D], vel: Array[Vector3], x, t, flying}
var _busy := 0.0
var _pending: Array = []  # actors whose meshes are collapsed to one surface each once their model is in

# The yard people are background figures: one draw per body part instead of one per material (~8 instead of 40 per figure).
func add_actor(actor: StageActor) -> StageActor:
	_pending.append(actor)
	return actor

func add_scene(x: float, lines: Array, reach := 7.0) -> void:
	scenes.append({"x": x, "range": reach, "lines": lines, "done": false})

func add_flock(mmi: MultiMeshInstance3D, x: float) -> void:
	var base: Array[Transform3D] = []
	var vel: Array[Vector3] = []
	for i in mmi.multimesh.instance_count:
		base.append(mmi.multimesh.get_instance_transform(i))
		vel.append(Vector3.ZERO)
	flocks.append({"mm": mmi.multimesh, "node": mmi, "base": base, "vel": vel, "x": x, "t": randf() * 5.0, "flying": -1.0})

func _process(delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or not is_instance_valid(Game.player):
		return
	for a in _pending:
		if is_instance_valid(a) and a.model:
			for mi in a.model.find_children("*", "MeshInstance3D", true, false):
				collapse(mi)
	_pending.clear()
	var px: float = Game.player.global_position.x
	for f in flocks:
		_flock(f, delta, px)
	if _busy > 0.0:
		_busy -= delta
		return
	if not get_tree().get_nodes_in_group("enemy").is_empty():
		return
	for s in scenes:
		if not s.done and absf(px - float(s.x)) < float(s.range):
			s.done = true
			_play(s.lines)
			break

func _play(lines: Array) -> void:
	var at := 0.0
	for line in lines:
		var actor: StageActor = line[0]      # null: the hero answers in the caption
		var text: String = line[1]
		get_tree().create_timer(at).timeout.connect(func():
			if actor == null:
				Game.say(text, 3.3)
			elif is_instance_valid(actor):
				actor.glance_at_hero(1.5)
				actor.say(text, 3.3))
		at += 3.5
	_busy = at + 1.5

func _flock(f: Dictionary, delta: float, px: float) -> void:
	if not (f.node as Node3D).visible or absf(px - float(f.x)) > ACTIVE:
		return
	f.t += delta
	var mm: MultiMesh = f.mm
	if f.flying < 0.0:
		if absf(px - float(f.x)) < 5.5:
			f.flying = 0.0
			for i in mm.instance_count:
				f.vel[i] = Vector3(randf_range(-1.5, 1.5) + signf(float(f.x) - px) * 2.5, randf_range(2.5, 4.0), randf_range(-2.5, -0.5))
			Sfx.play_at("crowd_step", float(f.x), -12.0, 2.2)
			return
		# Pecking: each bird dips its body now and then and turns a little.
		for i in mm.instance_count:
			var b: Transform3D = f.base[i]
			var peck := maxf(0.0, sin(f.t * 3.0 + i * 1.7)) ** 6
			var xf := Transform3D(Basis(Vector3.UP, sin(f.t * 0.7 + i) * 0.4) * b.basis * Basis(Vector3.BACK, -0.5 * peck), b.origin)
			mm.set_instance_transform(i, xf)
		return
	f.flying += delta
	for i in mm.instance_count:
		var xf := mm.get_instance_transform(i)
		f.vel[i].y += delta * 1.5
		xf.origin += f.vel[i] * delta
		# The bird's body runs along its local +x: point it along the flight and rock it like flapping wings.
		var fx: Vector3 = f.vel[i].normalized()
		var fz := fx.cross(Vector3.UP).normalized()
		var flap := Basis(fx, sin(f.flying * 30.0 + i) * 0.35)
		mm.set_instance_transform(i, Transform3D(flap * Basis(fx, fz.cross(fx), fz), xf.origin))
	if f.flying > 3.5:
		(f.node as Node3D).visible = false

# Rebuilds a multi-material MeshInstance as a single surface whose vertex colours carry each material's base colour (toon albedo or
# the fabric's first colour; fine patterns are lost, which reads the same at yard depth). Skinned legs keep their bones and weights.
# Meshes with textures, emission, blend shapes or mixed vertex formats are left alone.
static func collapse(mi: MeshInstance3D) -> void:
	var src := mi.mesh
	if src == null or src.get_surface_count() < 2 or not (src is ArrayMesh) or (src as ArrayMesh).get_blend_shape_count() > 0:
		return
	var colors: Array[Color] = []
	var fmt := -1
	for s in src.get_surface_count():
		var m := mi.get_surface_override_material(s)
		if m == null:
			m = mi.material_override if mi.material_override else src.surface_get_material(s)
		var sm := m as ShaderMaterial
		if sm == null or sm.get_shader_parameter("emission_energy") is float and float(sm.get_shader_parameter("emission_energy")) > 0.0 \
				or sm.get_shader_parameter("use_vertex_color") == true or sm.get_shader_parameter("tex") != null or sm.get_shader_parameter("albedo_tex") != null:
			return
		var c: Variant = sm.get_shader_parameter("albedo")
		if c == null:
			c = sm.get_shader_parameter("col_a")
		if not (c is Color):
			return
		colors.append(c)
		var f: int = src.surface_get_format(s)
		var layout: int = f & (Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS | Mesh.ARRAY_FORMAT_INDEX | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		if fmt == -1:
			fmt = layout
		elif fmt != layout or src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var kinds := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var base := cols.size()
		var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for kind in kinds:
			if arr[kind] == null:
				continue
			if out[kind] == null:
				out[kind] = arr[kind]
			else:
				out[kind].append_array(arr[kind])
		var tail := PackedColorArray()
		tail.resize(n)
		tail.fill(colors[s])
		cols.append_array(tail)
		if arr[Mesh.ARRAY_INDEX] != null:
			for i in arr[Mesh.ARRAY_INDEX]:
				idx.append(base + i)
		else:
			for i in n:
				idx.append(base + i)
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	mi.mesh = mesh      # resizes the override list to the one new surface
	mi.set_surface_override_material(0, null)
	mi.material_override = Batch.material("solid")
