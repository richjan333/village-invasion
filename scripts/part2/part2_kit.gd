class_name Part2Kit
extends RefCounted
# Small building kit for the part-2 zones (Tajemství zmizelých krav). Everything goes under one parent node (Part2World), nothing is recorded for the
# scenery bake of part 1, and nothing here exists until part 2 starts (Part2.build is lazy), so it costs the first part no draw calls.
# Coordinates: x runs along the route (the hero walks +x), y is up, z is depth (the hero plane is z = 0, the camera sits at +z).

var root: Node3D

func _init(parent: Node3D) -> void:
	root = parent

func box(pos: Vector3, size: Vector3, color: Color, emission := Color.BLACK, energy := 0.0, outline := false) -> Block:
	var b := Block.box(pos, size, color, emission, energy, outline)
	root.add_child(b)
	if energy == 0.0:
		var kind := 0
		var rough := 0.88
		var metal := 0.0
		if color.g > color.r * 1.06 and color.g > color.b * 1.06:
			kind = 4
			rough = 0.97
		elif color in [Color("925e45"),Color("426b70"),Color("394b54"),Color("56616f"),Color("715048"),Color("2b3841")]:
			kind = 7 if size.x > 4 and size.y > 1 else 6
			rough = .62
			metal = .45
		elif color in [Color("51483d"),Color("a89570"),Color("63584b"),Color("65563f"),Color("806044"),Color("976b52"),Color("675448")]:
			kind = 1
			rough = 0.82
		elif size.y < .15 and size.x > 4:
			var neutral := maxf(color.r,maxf(color.g,color.b))-minf(color.r,minf(color.g,color.b)) < .055
			kind = (3 if color.r < .42 else 0) if neutral else 4
			rough = .94
		var mat := Art.visual.material(color, rough, metal, kind)
		if kind in [0, 1, 3]:      # flat painted / timber boxes get the same matte tile grain as the part-1 surfaces
			var pick: Dictionary = TileClassify.classify(color, size, pos.x)
			if pick.preset != "" and (kind != 3 or pick.preset == "factory_floor"):      # dark floor slabs: only the factory hall floor (2026-11-23)
				mat = Art.visual.tiled(mat, pick.preset, pick.scale)
		b.material_override = mat
	# Slučování čte materiály povrchů, Block používá override.
	# Po sestavení meshe v _ready zpřístupníme materiál i slučování Part 2.
	b.set_surface_override_material(0, b.material_override)
	return b

func cyl(pos: Vector3, radius: float, length: float, color: Color, along_x := true, emission := Color.BLACK, energy := 0.0, shiny := false) -> Block:
	var b := Block.cyl(pos, radius, length, color, along_x, emission, energy, shiny)
	root.add_child(b)
	b.set_surface_override_material(0, b.material_override)
	return b

# An invisible collider that stops the hero, aliens and bolts (a wall, a stack, a machine).
func solid(center: Vector3, size: Vector3) -> Solid:
	var s := Solid.make(center, size)
	root.add_child(s)
	return s

# One of assets/models/*.glb standing at pos (origin on the floor). shadow=false for small or distant things (they are not redrawn into the shadow cascades).
func prop(model: String, pos: Vector3, scale_f := 1.0, yaw_deg := 0.0, outline := true, shadow := true) -> Node3D:
	var m := Art.model(model, outline)
	if m == null:
		return null
	if not shadow or model in Art.NO_SHADOW_MODELS:
		_no_shadow(m)
	m.position = pos
	m.scale = Vector3.ONE * scale_f
	m.rotation_degrees.y = yaw_deg
	root.add_child(m)
	var box := OverlapFix.local_aabb(m)
	if box.size.y > 0.0 and not "--no-overlapfix" in OS.get_cmdline_user_args():
		box = _nudge_clear(m, model, box)
	if record:
		placed.append({"model": model, "aabb": box, "root": root})
	return m

# ---- clutter never stands inside the big props (Rich's playtest 2026-11-09: a milk churn in the tractor, a tyre in the hay, a crate in a lamp post ...)
# Every placed prop is remembered with its box in the part-2 frame (the chunk groups only carry translations). A small prop (OverlapFix.CLUTTER) that would share more
# than a third of its box with another prop slides along x until it is clear (up to 2 m); a big prop placed after the clutter pushes the clutter out instead as long as
# that chunk has not been merged yet.
static func reset_registry() -> void:
	_reg.clear()
	placed.clear()
static var _reg := {}      # x bucket (20 m) -> Array of {model, box, node}

func _offset() -> Vector3:
	var o := Vector3.ZERO
	var n: Node = root
	while n is Node3D:
		o += (n as Node3D).position
		n = n.get_parent()
	return o

func _nudge_clear(m: Node3D, model: String, box: AABB) -> AABB:
	var off := _offset()
	var tree: bool = model in OverlapFix.TREES
	var wb := AABB(box.position + off, box.size)
	if tree:      # a tree counts as its trunk: crowns may hang over people and props
		wb = AABB(Vector3(m.position.x - 0.5, m.position.y, m.position.z - 0.5) + off, Vector3(1.0, 3.0, 1.0))
	var movable: bool = tree or model in OverlapFix.CLUTTER
	var big: bool = not movable and box.size.y >= 0.7 and box.size.x * box.size.z >= 1.2
	if movable:
		var reach := 8.0 if tree else 2.0
		for attempt in int(reach / 0.2) * 2 + 1:      # 0, +0.2, -0.2, +0.4 ...
			var d := 0.0 if attempt == 0 else ceilf(attempt / 2.0) * 0.2 * (1.0 if attempt % 2 == 1 else -1.0)
			if _hit(AABB(wb.position + Vector3(d, 0, 0), wb.size), model) == null:
				if d != 0.0:
					m.position.x += d
					box.position.x += d
					wb.position.x += d
				break
	elif big:
		_push_movables(wb)
	_remember(model, wb, m)
	return box

# Something big (a prop, a person) now stands in `wb`: the clutter and trunks already there, if still alive, slide along x out of it.
func _push_movables(wb: AABB) -> void:
	for _i in 6:
		var hit = _hit(wb, "")
		if hit == null or not (hit["model"] in OverlapFix.CLUTTER or hit["model"] in OverlapFix.TREES):
			break
		var other: Node3D = hit["node"]
		if not (is_instance_valid(other) and other.is_inside_tree() and not other.is_queued_for_deletion()):
			break
		var dx := _clearance(hit["box"], wb)
		other.position.x += dx
		hit["box"] = AABB((hit["box"] as AABB).position + Vector3(dx, 0, 0), (hit["box"] as AABB).size)

func _remember(model: String, wb: AABB, m: Node3D) -> void:
	var key := floori(wb.get_center().x / 20.0)
	if not _reg.has(key):
		_reg[key] = []
	(_reg[key] as Array).append({"model": model, "box": wb, "node": m})

# True when a remembered prop stands at `p` (frame coordinates as in the registry) within `r` metres on the ground plane: GroundScatter
# keeps its stones and tufts out of benches, bins and barrels (2026-11-30: a stone lay between the legs of a bench).
static func occupied_xz(p: Vector3, r: float) -> bool:
	var kx := floori(p.x / 20.0)
	for k in [kx - 1, kx, kx + 1]:
		if not _reg.has(k):
			continue
		for e: Dictionary in _reg[k]:
			var b: AABB = e["box"]
			if e["model"] in OverlapFix.TREES:
				continue      # trees are remembered as their trunk; stones at a trunk's foot are fine
			if p.x > b.position.x - r and p.x < b.end.x + r and p.z > b.position.z - r and p.z < b.end.z + r:
				return true
	return false

# A staged person (StageActor.create) is a big prop for this purpose: clutter and trees placed on the spot slide away from it.
static func note_actor(parent: Node, at: Vector3) -> void:
	var k := Part2Kit.new(parent as Node3D)
	var p := at + k._offset()
	var wb := AABB(Vector3(p.x - 0.4, p.y, p.z - 0.4), Vector3(0.8, 1.8, 0.8))
	k._push_movables(wb)
	k._remember("actor", wb, null)

# The first remembered prop whose box shares more than a third of the smaller box with `cand` (null when there is none).
func _hit(cand: AABB, model: String):
	var kx := floori(cand.get_center().x / 20.0)
	for k in [kx - 1, kx, kx + 1]:
		if not _reg.has(k):
			continue
		for e: Dictionary in _reg[k]:
			var b: AABB = e["box"]
			var inter := cand.intersection(b)
			if inter.size.x <= 0.05 or inter.size.y <= 0.05 or inter.size.z <= 0.05:
				continue
			var small := minf(cand.size.x * cand.size.y * cand.size.z, b.size.x * b.size.y * b.size.z)
			if inter.size.x * inter.size.y * inter.size.z > 0.35 * maxf(small, 0.001):
				if e["model"] in ["sandbags", "hay"] and model == e["model"]:
					continue      # stacks of the same bags / bales are built to touch
				return e
	return null

func _clearance(old_box: AABB, other: AABB) -> float:      # how far the old box must slide along x to clear `other` (to whichever side is nearer)
	var right := other.end.x - old_box.position.x + 0.15
	var left := other.position.x - old_box.end.x - 0.15
	return right if absf(right) < absf(left) else left

# Dev (`--audit-overlap`): every prop placed through prop() with its box in the root's space, because Life.finish merges them into one mesh and the audit could not see them after that.
static var record := _wants_record()
static func _wants_record() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--audit-overlap"):
			return true
	return false
static var placed: Array = []

# `board` = size of a board already drawn behind the text; without one SignFit gives small texts a plate (see scripts/sign_fit.gd).
func label(text: String, pos: Vector3, font_px := 96, px_size := 0.0035, color := Color(1, 1, 1), outline := Color(0.1, 0.05, 0.1), board := Vector2.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = font_px
	l.pixel_size = px_size
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = 10
	l.shaded = false
	l.double_sided = false
	root.add_child(l)
	SignFit.fit(l, root, board)
	return l

# A light for a lamp, a window or a fire. Keep these few: the shadowless omnis still cost on a busy scene (max ~4 near the hero).
func light(pos: Vector3, color: Color, energy := 1.6, range_m := 10.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false
	root.add_child(l)
	return l

# The walkable floor of a stretch: a collider (top at y = 0) and a coloured slab, a little deeper than the hero plane so the camera never sees the void.
# rough_amp > 0 (the bumpy field and forest stretches, see Nature.height): the collider follows the terrain instead of a flat slab.
func ground(x0: float, x1: float, color: Color, z_back := -22.0, z_front := 12.0, rough_amp := 0.0) -> Block:
	if rough_amp > 0.0:
		preload("res://scripts/part2/zones/nature.gd").lane_collider(root, x0, x1, rough_amp)
	else:
		solid(Vector3((x0 + x1) / 2.0, -0.5, 0.0), Vector3(x1 - x0, 1.0, 14.0))
	return box(Vector3((x0 + x1) / 2.0, -0.04, (z_back + z_front) / 2.0), Vector3(x1 - x0, 0.08, z_front - z_back), color)

func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)

# Soft ground detail without volumetrics or another light. Keep outside static
# batches (transparent surfaces need their own small bounds for sorting).
func ground_haze(pos: Vector3, span: Vector2, tint: Color) -> MeshInstance3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([tint, Color(tint, tint.a * 0.65), Color(tint, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = texture
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = span
	mesh_instance.mesh = plane
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh_instance)
	return mesh_instance

# A downward lamp with a faint visible cone. No shadows; callers own the light
# budget. Cones and their soft pools stay behind the combat silhouettes.
func down_lamp(pos: Vector3, tint: Color, power: float, radius: float) -> SpotLight3D:
	var lamp := SpotLight3D.new()
	lamp.position = pos
	lamp.rotation_degrees.x = -90
	lamp.light_color = tint
	lamp.light_energy = power
	lamp.spot_range = pos.y + 1.0
	lamp.spot_angle = rad_to_deg(atan(radius / pos.y))
	lamp.shadow_enabled = false
	root.add_child(lamp)
	var cone := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.08
	shape.bottom_radius = radius
	shape.height = pos.y - 0.12
	shape.radial_segments = 16
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint, 0.025)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.mesh = shape
	cone.material_override = mat
	cone.position = Vector3(pos.x, (pos.y + 0.12) * 0.5, pos.z)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cone)
	ground_haze(Vector3(pos.x, 0.09, pos.z), Vector2(radius * 2.2, radius * 2.2), Color(tint, 0.16))
	return lamp
