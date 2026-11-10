class_name SideStreetPolish
extends RefCounted
# The side streets get the front gardens of the main street (after scenes/scenery.tscn is loaded; nothing in the scene is edited): the low garden wall along each pavement
# goes, and in its place stands the red wire fence on its plinth with a gap and two stone gate pillars at every front door, a path to the door, flower beds and round
# bushes beside it, a hedge behind the fence at some houses and a tree in some front gardens. Pavements get litter bins, the road a manhole or two.
# Only existing models (fence_wire, gate_pillar, flowerbed, bush_round, hedge, fruit_tree, oak, trash_bin, manhole). Everything is added under one node in the group "level_code".

const FENCE_X := Level.SIDE_OUT + 0.12      # the fence line, from the street axis
const Z_FROM := -8.0
const Z_TO := -66.0

static func build(level: Level) -> void:
	var root := Node3D.new()
	root.name = "SideStreetPolish"
	root.add_to_group("level_code")
	level.add_child(root)
	for gx in level.side_streets:
		_remove_old_walls(level, gx)
		for sgn in [-1.0, 1.0]:
			_side(level, root, gx, sgn)
		_pavement_details(level, gx)
	_dividers(level, root)

# Garden dividers on the main street (Rich: fences also in the depth, not just along the street): between every two neighbouring family gardens a red wire fence
# runs from the front fence back to the house line, so each front garden is a fenced yard of its own. (Not across the side streets and not at Kája's own house.)
static func _dividers(level: Level, root: Node3D) -> void:
	var prev_end := -1e9
	var prev_garden := false
	for h in level._houses:
		var model: String = h[0]
		var hx: float = h[1]
		var info: Array = Level.HOUSE_INFO.get(model, [6.0, 2.1])
		var start := hx - float(info[0]) / 2.0
		var garden := Level.GARDEN.has(model) and Level.FAMILY.has(model) and hx > 6.0
		if garden and prev_garden and start - prev_end >= 1.8 and not level._is_side_gap((start + prev_end) / 2.0):
			var fx := (start + prev_end) / 2.0
			var z := -1.7
			while z > -5.8:
				var f := level._prop("fence_wire", Vector3(fx, 0.0, z), 1.0, true, false)
				if f:
					f.rotation_degrees.y = 90.0
					_adopt(f, root, false)
				var pl := level._box(Vector3(fx, 0.2, z), Vector3(0.2, 0.4, 2.0), Color(0.62, 0.6, 0.57))
				pl.set_pattern(Color(0.64, 0.62, 0.58), Color(0.56, 0.54, 0.5), 1, 0.5, false)
				_adopt(pl, root, false)
				z -= 2.0
		prev_end = hx + float(info[0]) / 2.0
		prev_garden = Level.GARDEN.has(model) and Level.FAMILY.has(model) and hx > 6.0

# The 0.2 x 0.6 m garden walls along the pavements (loaded Blocks).
static func _remove_old_walls(level: Level, gx: float) -> void:
	for n in level.find_children("*", "Block", true, false):
		var b := n as Block
		var g := b.global_position
		if absf(absf(g.x - gx) - (Level.SIDE_OUT + 0.1)) < 0.06 and b.size.x < 0.4 and b.size.y > 0.4 and b.size.y < 0.8 and b.size.z > 20.0 and g.z < -20.0:
			b.queue_free()

# A mown lawn behind the fence (as along the main street): without it the front gardens show the dark grey field underneath, which reads as asphalt.
static func lawn(level: Level, root: Node3D, gx: float, sgn: float, local: bool, z_from := Z_FROM, z_to := Z_TO, width := 9.0) -> void:
	var col := Color(0.36, 0.52, 0.30)
	var l: Block = level._box(Vector3(gx + sgn * (Level.SIDE_OUT + 0.15 + width / 2.0), 0.006, (z_from + z_to) / 2.0), Vector3(width, 0.012, z_from - z_to), col)
	l.set_toon(col, Color.BLACK, 0.0, false)
	_adopt(l, root, local)

# Puts a freshly made prop under `root`: where it stands (global) for the level-wide polish, or with the same local numbers for a street wrapper (BackStreet).
static func _adopt(n: Node, root: Node3D, local: bool) -> void:
	if n:
		n.reparent(root, not local)

# The same dressing for a street built in a local frame under `wrapper` (BackStreet): the street axis is local x = 0 and it runs along -z, the houses are the
# wrapper's children recognised by their model name. Only the given sides (+1 / -1) are dressed.
static func dress_local(level: Level, wrapper: Node3D, sides: Array, seed_v: int) -> void:
	for sgn in sides:
		var houses: Array = []
		for n in wrapper.get_children():
			if not (n is Node3D) or not Level.FAMILY.has(String(n.get_meta("art_model", ""))):
				continue
			var nd := n as Node3D
			if (nd.position.x) * sgn < Level.SIDE_OUT + 1.0 or nd.position.x * sgn > Level.SIDE_OUT + 6.0 or nd.position.z > -10.0 or nd.position.z < Z_TO:
				continue
			var info: Array = Level.HOUSE_INFO.get(String(nd.get_meta("art_model")), [6.0, 2.1])
			houses.append({"z": nd.position.z, "door_z": nd.position.z + nd.transform.basis.x.normalized().z * float(info[1]), "x": nd.position.x, "w": float(info[0])})
		_side_with(level, wrapper, 0.0, sgn, houses, seed_v, true)

static func _houses(level: Level, gx: float, sgn: float) -> Array:
	var out: Array = []
	for n in level.find_children("*", "Prop", true, false):
		var p := n as Prop
		if not Level.FAMILY.has(p.model) or not p.is_inside_tree():
			continue
		var g := p.global_position
		if g.z < Z_TO or g.z > -10.0 or (g.x - gx) * sgn < Level.SIDE_OUT + 1.0 or (g.x - gx) * sgn > Level.SIDE_OUT + 6.0:
			continue
		var info: Array = Level.HOUSE_INFO.get(p.model, [6.0, 2.1])
		var door_dir := p.global_transform.basis.x.normalized()
		out.append({"z": g.z, "door_z": g.z + door_dir.z * float(info[1]), "x": g.x, "w": float(info[0])})
	return out

static func _side(level: Level, root: Node3D, gx: float, sgn: float) -> void:
	_side_with(level, root, gx, sgn, _houses(level, gx, sgn), int(gx * 13.0), false)

static func _side_with(level: Level, root: Node3D, gx: float, sgn: float, houses: Array, seed_v: int, local: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v + (7 if sgn > 0.0 else 3)
	lawn(level, root, gx, sgn, local)
	var fx := gx + sgn * FENCE_X
	var doors: Array = []
	for h in houses:
		doors.append(h.door_z)
	# the fence along the whole frontage: gaps only at the doors
	var z := Z_FROM - 1.0
	while z > Z_TO + 1.0:
		var at_door := false
		for dz in doors:
			if absf(z - dz) < 1.3:
				at_door = true
		if not at_door:
			var f := level._prop("fence_wire", Vector3(fx, 0.0, z), 1.0, true, false)
			if f:
				f.rotation_degrees.y = 90.0
				_adopt(f, root, local)
			var pl := level._box(Vector3(fx - sgn * 0.1, 0.2, z), Vector3(0.2, 0.4, 2.0), Color(0.62, 0.6, 0.57))
			pl.set_pattern(Color(0.64, 0.62, 0.58), Color(0.56, 0.54, 0.5), 1, 0.5, false)
			_adopt(pl, root, local)
		z -= 2.0
	for h in houses:
		var dz: float = h.door_z
		for ps in [-1.0, 1.0]:      # stone gate pillars either side of the garden path
			var gp := level._prop("gate_pillar", Vector3(fx, 0.0, dz + ps * 1.3), 1.0, false, false)
			if gp:
				_adopt(gp, root, local)
		var door_x: float = h.x - sgn * 2.0      # the path ends at the porch
		var path := level._box(Vector3((fx + door_x) / 2.0, 0.018, dz), Vector3(absf(fx - door_x), 0.03, 1.0), Color(0.66, 0.63, 0.58))
		path.set_pattern(Color(0.68, 0.65, 0.6), Color(0.6, 0.57, 0.53), 1, 0.5, false)
		_adopt(path, root, local)
		for side in [-1.0, 1.0]:
			var bz: float = dz + side * 1.6
			if absf(bz - h.z) < h.w * 0.5 + 0.4:
				var fb := level._prop("flowerbed", Vector3(fx + sgn * 1.2, 0.0, bz), 1.0, false, false)
				if fb:
					fb.rotation_degrees.y = 90.0
					_adopt(fb, root, local)
				if rng.randf() < 0.5:
					var bu := level._prop("bush_round", Vector3(fx + sgn * 1.2, 0.0, bz + side * 1.0), rng.randf_range(0.8, 1.1), false, false)
					if bu:
						_adopt(bu, root, local)
		if rng.randf() < 0.55:      # a hedge right behind the fence in front of the house, not across the path
			for hz in [-1.0, 1.0]:
				var z0: float = dz + hz * 2.6
				if absf(z0 - h.z) < h.w * 0.5:
					var he := level._prop("hedge", Vector3(fx + sgn * 0.62, 0.0, z0), 1.0, true, false)
					if he:
						he.rotation_degrees.y = 90.0
						_adopt(he, root, local)
		for k in 3:      # more beds and bushes between the fence and the house
			var ez: float = h.z + rng.randf_range(-h.w * 0.5, h.w * 0.5)
			if absf(ez - dz) < 1.6:
				continue
			var ex: float = fx + sgn * rng.randf_range(1.0, 2.2)
			var item: Node3D
			if rng.randf() < 0.55:
				item = level._prop("flowerbed", Vector3(ex, 0.0, ez), 1.0, false, false)
				if item:
					item.rotation_degrees.y = 90.0
			else:
				item = level._prop("bush_round", Vector3(ex, 0.0, ez), rng.randf_range(0.7, 1.0), false, false)
			_adopt(item, root, local)
		if rng.randf() < 0.6:
			var tz: float = h.z + rng.randf_range(-2.4, 2.4)
			if absf(tz - dz) > 1.8:
				var tr := level._prop("fruit_tree" if rng.randf() < 0.5 else "oak", Vector3(fx + sgn * rng.randf_range(1.8, 2.8), 0.0, tz), rng.randf_range(0.4, 0.58), false, false)
				if tr:
					_adopt(tr, root, local)

static func _pavement_details(level: Level, gx: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(gx * 31.0) + 5
	for k in 3:      # litter bins at the kerb of the pavements
		var sgn := -1.0 if rng.randf() < 0.5 else 1.0
		var tb := level._prop("trash_bin", Vector3(gx + sgn * (Level.SIDE_OUT - 0.55), 0.0, rng.randf_range(-60.0, -12.0)), 1.0, false, false)
		if tb:
			tb.reparent(level.get_node("SideStreetPolish"), true)
	for k in 2:
		var mh := level._prop("manhole", Vector3(gx + rng.randf_range(-0.8, 0.8), 0.02, rng.randf_range(-58.0, -14.0)), 1.0, false, false)
		if mh:
			mh.reparent(level.get_node("SideStreetPolish"), true)
