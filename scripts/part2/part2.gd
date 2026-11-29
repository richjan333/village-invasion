class_name Part2
extends RefCounted
# Part 2 "Tajemství zmizelých krav": after the Committee the hero leaves the square eastwards and walks the estate, the industrial zone, the fields,
# the forest and ends at the JZD Rudý říjen. Side view like the street (not the square's top-down arena). Built lazily, under one node.
# Design: docs/DESIGN_part2_dukazy_pribeh.md (story), docs/DESIGN_part2_codex.md (technique), docs/PART2_BUILD_GUIDE.md (how to add a zone).

const START := Vector3(1010.0, 0.05, 0.0)
const MIN_X := 1004.0
const MAX_X := 1952.0
const ZONES := [
	{"id": "estate", "name": "SÍDLIŠTĚ ZA ÚV", "x0": 1008.0, "x1": 1168.0},
	{"id": "industry", "name": "PRŮMYSLOVÁ ZÓNA", "x0": 1168.0, "x1": 1348.0},
	{"id": "fields", "name": "POLE", "x0": 1348.0, "x1": 1548.0},
	{"id": "forest", "name": "LES", "x0": 1548.0, "x1": 1728.0},
	{"id": "jzd", "name": "JZD RUDÝ ŘÍJEN", "x0": 1728.0, "x1": 1948.0},
	# Part 3 "Čmelák" (docs/DESIGN_part3_talir.md): the same route goes on behind the farm, closed until Part3Story opens it.
	{"id": "zetor", "name": "POLNÍ CESTA", "x0": 1948.0, "x1": 2240.0, "part": 3},
	{"id": "les3", "name": "LES ZA DRUŽSTVEM", "x0": 2240.0, "x1": 2420.0, "part": 3},
	{"id": "pole3", "name": "POLE U LETIŠTĚ", "x0": 2420.0, "x1": 2590.0, "part": 3},
	{"id": "letiste", "name": "AGROLETIŠTĚ", "x0": 2590.0, "x1": 2800.0, "part": 3},
]
const MAX_X3 := 2804.0
# The forest of part 3 is physically longer than its route numbers: route x 2240..2400 is stretched over 160 + P3_EXTRA metres of terrain, and everything
# from route 2400 on (the hut, the fields, the airfield, part 4) is simply P3_EXTRA metres further on. Route numbers (zones, encounters, rests, constants
# of the later zones) stay the old ones; world_x / route_x do the mapping and the forest is built in physical coordinates (`phys_x`).
const P3_FOREST_X0 := 2240.0
const P3_FOREST_SPLIT := 2400.0
const P3_EXTRA := 320.0
# The fields behind the junction are longer than their route numbers (docs/pole_stodoly/PLAN.md): route x FIELD_B0 .. FIELD_B1 (the second half of the
# fields) is stretched over FIELD_B1 - FIELD_B0 + FIELD_EXTRA metres of terrain, and everything from route FIELD_B1 on (forest, farm, ...) is FIELD_EXTRA
# further on. Frame B itself is moved by FIELD_EXTRA, so every node under it keeps "local x = route x" (the farm finale, the dogs, the Zetor ride, the
# zones built below); only the fields' holder moves back by FIELD_EXTRA and is built in plain physical x (route x 1485 .. 1548 + FIELD_EXTRA).
const FIELD_B0 := 1485.0
const FIELD_B1 := 1548.0
const FIELD_EXTRA := 200.0
static var part3_open := false      # Part3Story opens the road behind the farm; part 2 still ends at MAX_X

# Public data/API always uses route coordinates; physics uses world coordinates.
const FRAME_B_X := 1000.0
const JUNCTION_X := ZoneFields.JUNCTION_X
const JUNCTION_RADIUS := 35.0
static var frame_b := false
static var built := false
static var root: Node3D

static func zone_index(x: float) -> int:
	for i in ZONES.size():
		if x >= ZONES[i].x0 and x < ZONES[i].x1:
			return i
	return ZONES.size() - 1 if x >= MIN_X else -1

static func zone_id(x: float) -> String:
	var i := zone_index(x)
	return "" if i < 0 else String(ZONES[i].id)

# The builder class of a zone (each zone file has static build(kit, x0, x1), encounters() and evidence()).
static func zone_script(id: String) -> GDScript:
	match id:
		"estate": return ZoneEstate
		"industry": return ZoneIndustry
		"fields": return ZoneFields
		"forest": return ZoneForest
		"jzd": return ZoneJzd
		"zetor": return ZoneZetor
		"les3": return ZoneLes3
		"pole3": return ZonePole3
		"letiste": return ZoneLetiste
	return null

# Builds the whole route once (floor and every zone) under Level/Part2World.
static func build(level: Level) -> void:
	if built and is_instance_valid(root):
		return
	Part2Kit.reset_registry()
	root = Node3D.new()
	root.name = "Part2World"
	level.add_child(root)
	var b := Node3D.new()
	b.name = "FrameB"
	b.position.x = FRAME_B_X + FIELD_EXTRA
	root.add_child(b)
	for z in ZONES:
		var s := zone_script(z.id)
		if s:
			if z.id == "fields":
				var holder_a := _build_fields(root, false)
				var holder_b := _build_fields(b, true)
				GroundScatter.add(root, "fields", z.x0, JUNCTION_X - JUNCTION_RADIUS)      # frame A holds the first half, frame B (built 1000 m on) the second
				GroundScatter.add(holder_b, "fields", JUNCTION_X + JUNCTION_RADIUS, z.x1 + FIELD_EXTRA)
				if "--no-meadow" not in OS.get_cmdline_user_args():
					var meadow = preload("res://scripts/part2/zones/grass_meadow.gd").new()
					root.add_child(meadow)
					meadow.setup()
					meadow.add_strip(holder_a, 1368.0, 1415.0)
					meadow.add_strip(holder_a, 1415.0, 1485.0, true)
					meadow.add_strip(holder_b, 1415.0, 1485.0, true)
					meadow.add_strip(holder_b, 1485.0, 1748.0)
			elif z.id == "les3":      # built in physical coordinates, the longer forest
				s.build(Part2Kit.new(b), phys_x(z.x0), phys_x(z.x1))
				preload("res://scripts/part2/zones/nature.gd").forest3 = true      # the hills and water bowls exist only while this zone builds
				GroundScatter.add(b, "les3", phys_x(z.x0), phys_x(z.x1))
				preload("res://scripts/part2/zones/nature.gd").forest3 = false
			elif z.x0 >= P3_FOREST_SPLIT:      # the zones after the forest keep their coordinates, the whole zone sits P3_EXTRA metres further on
				var shifted := Node3D.new()
				shifted.name = "Shift_" + String(z.id)
				shifted.position.x = P3_EXTRA      # (frame B itself already carries FIELD_EXTRA)
				b.add_child(shifted)
				s.build(Part2Kit.new(shifted), z.x0, z.x1)
				GroundScatter.add(shifted, z.id, z.x0, z.x1)
			else:
				var holder_node: Node3D = b if z.x0 > JUNCTION_X else root
				s.build(Part2Kit.new(holder_node), z.x0, z.x1)
				GroundScatter.add(holder_node, z.id, z.x0, z.x1)
	preload("res://scripts/visual/route_polish.gd").apply(level, root)
	Fires.part2(level, root)
	built = true

# Called from the end of the Committee briefing (and by --part2): sets the part-2 rules and returns where the hero starts.
static func begin(level: Level) -> Vector3:
	build(level)
	frame_b = false
	part3_open = false
	Game.part2 = true
	set_frame_b(false)
	return START

# Encounters of every zone in one list, sorted by x: [{x, zone, waves, ...}] (see the build guide).
static func encounters() -> Array:
	var out: Array = []
	for z in ZONES:
		var s := zone_script(z.id)
		if s:
			for e in s.encounters():
				var d: Dictionary = (e as Dictionary).duplicate()
				d["zone"] = z.id
				out.append(d)
	out.sort_custom(func(a, b): return a.x < b.x)
	return out

static func evidence() -> Array:
	var out: Array = []
	for z in ZONES:
		var s := zone_script(z.id)
		if s:
			var e: Dictionary = s.evidence()
			if not e.is_empty():
				var d := e.duplicate()
				d["zone"] = z.id
				out.append(d)
	return out

# Mapping is determined by the route/world position, so clues on either side can
# be registered before the swap. The 1000 m gap cannot contain gameplay.
# Route x -> the x the builders and physics use (before the frame-B offset), and back.
static func phys_x(r: float) -> float:
	if r < P3_FOREST_X0:
		return r
	if r < P3_FOREST_SPLIT:
		return P3_FOREST_X0 + (r - P3_FOREST_X0) * (1.0 + P3_EXTRA / (P3_FOREST_SPLIT - P3_FOREST_X0))
	return r + P3_EXTRA

static func route_of(p: float) -> float:
	if p < P3_FOREST_X0:
		return p
	if p < P3_FOREST_SPLIT + P3_EXTRA:
		return P3_FOREST_X0 + (p - P3_FOREST_X0) / (1.0 + P3_EXTRA / (P3_FOREST_SPLIT - P3_FOREST_X0))
	return p - P3_EXTRA

# How far further on route x lies because the fields behind the junction are longer (0 up to FIELD_B0, a linear stretch, then FIELD_EXTRA).
# NOTE: inside the stretch (route FIELD_B0 .. FIELD_B1) world_x is NOT the x of the old field geometry (that stays at its plain physical x); anything placed
# there by route number must go through route_of_field_b / field_b_phys (the fights do, the covers are registered in world x directly).
static func field_shift(r: float) -> float:
	if r <= FIELD_B0:
		return 0.0
	if r < FIELD_B1:
		return (r - FIELD_B0) * FIELD_EXTRA / (FIELD_B1 - FIELD_B0)
	return FIELD_EXTRA

static func world_x(x: float) -> float:
	return phys_x(x) + field_shift(x) + FRAME_B_X if x >= JUNCTION_X else x

# Inverse of world_x. `u` is frame B's local x with FRAME_B_X taken off, i.e. fields' physical x up to FIELD_B1 + FIELD_EXTRA.
static func route_x(x: float) -> float:
	if x < JUNCTION_X + FRAME_B_X - JUNCTION_RADIUS:
		return x
	var u := x - FRAME_B_X
	if u < FIELD_B0:
		return route_of(u)
	if u < FIELD_B1 + FIELD_EXTRA:
		return FIELD_B0 + (u - FIELD_B0) * (FIELD_B1 - FIELD_B0) / (FIELD_B1 - FIELD_B0 + FIELD_EXTRA)
	return route_of(u - FIELD_EXTRA)

# Physical x in the fields' holder (frame B, 1485 .. 1548 + FIELD_EXTRA) -> route x of the fights, rests and the like placed there.
static func route_of_field_b(px: float) -> float:
	return FIELD_B0 + (px - FIELD_B0) * (FIELD_B1 - FIELD_B0) / (FIELD_B1 - FIELD_B0 + FIELD_EXTRA)

# ... and back: route x in the stretched stretch -> the physical x the dressing is built at.
static func field_b_phys(rx: float) -> float:
	return FIELD_B0 + (rx - FIELD_B0) * (FIELD_B1 - FIELD_B0 + FIELD_EXTRA) / (FIELD_B1 - FIELD_B0)

static func set_frame_b(on: bool) -> void:
	frame_b = on
	Game.level_min_x = JUNCTION_X + FRAME_B_X - 30.0 if on else MIN_X
	Game.level_max_x = world_x(MAX_X3 if part3_open else MAX_X) if on else JUNCTION_X + 30.0

# ZoneFields remains owned by the zone author. Adapt its generated branches at
# the frame boundary here, without changing its route-coordinate builder API.
static func _build_fields(parent: Node3D, second: bool) -> Node3D:
	var holder := Node3D.new()
	if second:
		holder.position.x = -FIELD_EXTRA      # frame B carries FIELD_EXTRA; the fields themselves stay in plain physical x (see FIELD_B0)
	parent.add_child(holder)
	var covers_before := Game.covers.duplicate()
	ZoneFields.build(Part2Kit.new(holder), 1348.0, 1548.0)
	var motion: Node3D = holder.get_child(0)
	Game.covers.assign(covers_before)
	motion._covers.clear()
	for mark in motion._marks:
		mark.free()
	motion._marks.clear()
	_trim_fields(motion, second)
	var kit := Part2Kit.new(holder)
	kit.ground(1485.0 if second else 1348.0, 1548.0 + FIELD_EXTRA if second else 1415.0, Color("597843"), -145.0, 12.0, ZoneFields.Dressing.AMP_F).visible = false   # collision only: the organic terrain is the visible floor
	for x in ZoneFields.COVER_X:
		if (second and x > JUNCTION_X + JUNCTION_RADIUS) or (not second and x < JUNCTION_X - JUNCTION_RADIUS):
			var span := Vector2(x - 1.3 + (FRAME_B_X if second else 0.0), x + 1.3 + (FRAME_B_X if second else 0.0))      # world x; frame B's fields are not stretched
			Game.covers.append(span)
			motion._covers.append(span)
			var mark := kit.label("[C]", Vector3(x, 1.65, 1.8), 64, 0.006, Color("a5ebc6"))
			mark.visible = false
			motion._marks.append(mark)
	var junction := Node3D.new()
	junction.name = "JunctionB" if second else "JunctionA"
	junction.position.x = JUNCTION_X
	junction.rotation.y = -PI / 2.0 if second else 0.0
	holder.add_child(junction)
	_build_junction(Part2Kit.new(junction), second)
	# The deep farmland is built per frame after the trim (the trim cut every wide,
	# merged background strip - the hills and the power line - out of both frames).
	preload("res://scripts/part2/zones/fields_depth.gd").build(holder, 1410.0 if second else 1320.0, 1560.0 + FIELD_EXTRA if second else 1530.0, second)
	if second:
		ZoneFields.Ext.build(holder, FIELD_B1, FIELD_B1 + FIELD_EXTRA)      # the longer fields: the stretch between the old end and the forest (docs/pole_stodoly)
	return holder

static func _trim_fields(n: Node3D, second: bool) -> void:
	for child in n.get_children():
		if not child is Node3D:
			continue
		var x: float = child.global_position.x
		# Merged meshes have route coordinates baked into their vertices.
		if child is MeshInstance3D and child.mesh != null:
			x = (child.global_transform * child.mesh.get_aabb().get_center()).x
		elif child is MultiMeshInstance3D and child.multimesh != null:
			x = (child.global_transform * child.get_aabb().get_center()).x   # instanced vegetation carries route x in its instances
		# FrameB's parent already carries its offset.
		if second:
			x -= FRAME_B_X
		if child is GeometryInstance3D or child is Solid or child is Light3D or child.name == "LaneCollider":
			if (second and x <= JUNCTION_X + JUNCTION_RADIUS) or (not second and x >= JUNCTION_X - JUNCTION_RADIUS):
				child.free()
		else:
			_trim_fields(child, second)

# Exactly the same local geometry in both frames. B rotates -90 degrees to
# cancel the camera's +90 degree orbit. No collider or prop blocks z=0.
static func _build_junction(k: Part2Kit, _second := false) -> void:
	k.box(Vector3(0, -0.05, 0), Vector3(100, 0.1, 100), Color("63873d")).visible = false   # the terrain below is the visible patch
	preload("res://scripts/part2/zones/nature_dressing.gd").junction(k)
	k.solid(Vector3(0, -0.5, 0), Vector3(100, 1, 100))
	for axis in 2:
		var road := k.box(Vector3(0, 0.025 + axis * 0.01, 0), Vector3(100, 0.04, 5.8), Color("9a8860"))
		road.rotation.y = axis * PI / 2
		for offset in [-1.5, 1.5]:
			var rut := k.box(Vector3(0, 0.06, offset) if axis == 0 else Vector3(offset, 0.07, 0), Vector3(100, 0.018, 0.4), Color("72634a"))
			rut.rotation.y = axis * PI / 2
	for i in 4:
		for side in [-1, 1]:
			k.prop("oak" if i % 2 else "pine", Vector3(side * (17 + i * 9), 0, -12 - i * 5), 1.25, i * 47, false, false)
			k.prop("fence", Vector3(side * (12 + i * 2.3), 0, -8), 1, 0, false, false)
		# No hills here any more: in frame B this patch is turned by -90 degrees, so a hill
		# 65 m down the side road became a 90 m wide dark wall across the route at x≈1515,
		# reaching up to the camera. FieldsDepth puts proper ridges at the horizon per frame.
	ZoneFields.Details._trailer_and_fanda(k, -40.0)
	# The sign faces the outgoing road, readable at the end of the orbit.
	var sign := Node3D.new()
	k.root.add_child(sign)
	sign.position = Vector3(-5, 0, -5)
	sign.rotation.y = PI / 2
	var sk := Part2Kit.new(sign)
	sk.cyl(Vector3(0, 1.5, 0), 0.12, 3, Color("65563f"), false)
	sk.box(Vector3(0, 2.6, 0), Vector3(5.4, 0.75, 0.14), Color("e2d3a2"), Color("e2d3a2"), 0.15)      # a faint glow: readable against the low sun
	sk.label("JZD Rudý říjen →", Vector3(0, 2.6, 0.08), 64, 0.004, Color("2e3328"), Color("e2d3a2"))
	preload("res://scripts/part2/zones/fields_crossroads.gd").build(k, 0.0, JUNCTION_X)      # shrine and limes, signpost, churn stand, puddles, the dropped bicycle
	# Batch this shared static patch just like the zone author's scenery chunks.
	ZoneFields.Scenery._merge(k)
