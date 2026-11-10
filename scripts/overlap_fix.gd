class_name OverlapFix
extends RefCounted
# Models that grow into each other (Rich's playtest of 2026-11-09): trees standing inside houses, a side street's first house inside the family house in front of it.
# The world comes from scenes/scenery.tscn, where trees were placed for older houses, so the fix runs once after the world is built, on the nodes of the level:
#   OverlapFix.buildings(level)  before SideStreetPolish (its gardens follow the houses): a clashing house in the back rows is pushed away along the shorter overlap
#                                (the houses of a side street's rows only along the street, so the row slides back and the road stays open)
#   OverlapFix.trees(level)      last: a tree whose trunk (or deep crown) is inside a building moves along x to the nearest free spot (never into a gate or a side street's mouth),
#                                else shrinks, else goes. Every action is counted in the log ("OVERLAPFIX ...").
# `-- --no-overlapfix` leaves the scenery as it was (`--audit-overlap` then lists the findings; with the fix it must list none).
# AuditOverlap uses the same measuring helpers, so what the audit prints is exactly what this fix considers a clash.

const TREES := ["oak", "oak2", "oak3", "pine", "pine2", "fruit_tree"]
const BUILDING_PREFIX := ["house_", "panelak_", "kulturni_dum", "obchodni_dum", "uv", "hriste"]
const CROWN_CORE := 0.55         # the solid part of a crown is this fraction of its bounding radius
const CROWN_DEPTH := 1.6         # how far a crown core may reach into a wall (m)
const CLASH_MIN := 0.3           # two houses overlap when both footprint overlaps exceed this (m)
const BACK_ROW_Z := -13.0        # houses with their centre further back than this may be moved (the street front never is)
const GAP := 0.35                # spacing left between houses that were pushed apart

static func is_building(n: String) -> bool:
	for p in BUILDING_PREFIX:
		if n.begins_with(p) and not n.begins_with("house_number"):
			return true
	return false

# World AABB of every mesh under `root` (the root itself included).
static func mesh_aabb(root: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	var all: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		all.append(root)
	for mi: MeshInstance3D in all:
		if mi.mesh == null or mi.name.begins_with("Outline"):
			continue
		var b := mi.global_transform * mi.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	return bb

# AABB of the meshes under `m` in the space of m's parent (works before the node is in the tree; the props of Part2Kit are merged into one mesh soon after they are placed).
static func local_aabb(m: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	var all: Array = m.find_children("*", "MeshInstance3D", true, false)
	if m is MeshInstance3D:
		all.append(m)
	for mi: MeshInstance3D in all:
		if mi.mesh == null or mi.name.begins_with("Outline"):
			continue
		var xf := Transform3D()
		var n: Node = mi
		while n != m and n != null:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b := m.transform * (xf * mi.get_aabb())
		bb = b if first else bb.merge(b)
		first = false
	return bb

static func footprint_overlap(a: AABB, b: AABB) -> Vector2:      # (x, z) overlap of two footprints, <= 0 when they do not meet
	return Vector2(minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x), minf(a.end.z, b.end.z) - maxf(a.position.z, b.position.z))

static func _art_nodes(root: Node, wanted: Callable) -> Array:
	var out: Array = []
	for n: Node in root.find_children("*", "Node3D", true, false):
		if n.has_meta("art_model") and wanted.call(String(n.get_meta("art_model"))):
			out.append(n)
	return out

# ------------------------------------------------------------------ buildings

static func buildings(level: Node3D) -> void:
	if "--no-overlapfix" in OS.get_cmdline_user_args():
		return
	var nodes := _art_nodes(level, is_building)
	var boxes: Array[AABB] = []
	for n in nodes:
		boxes.append(mesh_aabb(n))
	var moved := 0
	var dropped := 0
	var side: Array = level.side_streets if "side_streets" in level else []
	for _pass in 24:
		var changed := false
		# the pairs nearest the street first: a pushed house can then push the next one of its row in the same pass
		var order: Array = range(nodes.size())
		order.sort_custom(func(a: int, b: int) -> bool: return boxes[a].get_center().z > boxes[b].get_center().z)
		for ii in order.size():
			var i: int = order[ii]
			for jj in range(ii + 1, order.size()):
				var j: int = order[jj]
				if boxes[i].end.y < boxes[j].position.y + 1.0 or boxes[j].end.y < boxes[i].position.y + 1.0:
					continue
				var ov := footprint_overlap(boxes[i], boxes[j])
				if ov.x <= CLASH_MIN or ov.y <= CLASH_MIN:
					continue
				# j is the one further back (the order is by z); a house on the street front never moves, so then only j can give way
				if boxes[j].get_center().z > BACK_ROW_Z:
					continue
				var in_row := false
				for gx in side:
					if absf(boxes[j].get_center().x - float(gx)) < 14.0:
						in_row = true
				var delta := Vector3.ZERO
				if in_row or ov.y <= ov.x:
					delta.z = -(ov.y + GAP)
				else:
					delta.x = (ov.x + GAP) * (1.0 if boxes[j].get_center().x >= boxes[i].get_center().x else -1.0)
				(nodes[j] as Node3D).global_position += delta
				boxes[j].position += delta
				moved += 1
				changed = true
		if not changed:
			break
	print("OVERLAPFIX buildings: %d houses, %d pushes, %d removed" % [nodes.size(), moved, dropped])

# ------------------------------------------------------------------ small props

const CLUTTER := ["milk_churn", "junk_tire", "junk_bike", "junk_bucket", "junk_barrow", "junk_planks", "junk_ladder", "junk_beam", "crate_small", "crate", "barrel", "trash_bin", "doghouse", "shrine"]      # small props that give way to big ones (Part2Kit.prop)
const DECOR := ["trash_bin", "barrel", "crate_small", "crate", "lamp2", "sandbags"]      # street litter and furniture that may be nudged out of a car or a stack
const BIG := ["car_teal", "car_pink", "car_wartburg", "car_vb", "trailer", "tractor", "milk_truck", "forklift", "waste_container"]

# A bin, barrel or crate standing inside a parked car (or any big prop) slides along the street until it is clear of it.
static func props(level: Node3D) -> void:
	if "--no-overlapfix" in OS.get_cmdline_user_args():
		return
	var decor := _art_nodes(level, func(m: String) -> bool: return m in DECOR)
	var bigs: Array[AABB] = []
	for n in _art_nodes(level, func(m: String) -> bool: return m in BIG):
		bigs.append(mesh_aabb(n))
	var moved := 0
	for n: Node3D in decor:
		var bb := mesh_aabb(n)
		if bb.size.y < 0.3:
			continue
		for _i in 4:
			var hit := false
			for b in bigs:
				var ov := footprint_overlap(bb, b)
				if ov.x > 0.05 and ov.y > 0.05 and minf(bb.end.y, b.end.y) - maxf(bb.position.y, b.position.y) > 0.1:
					var dx := (ov.x + 0.15) * (1.0 if bb.get_center().x >= b.get_center().x else -1.0)
					n.global_position.x += dx
					bb.position.x += dx
					moved += 1
					hit = true
			if not hit:
				break
	print("OVERLAPFIX props: %d bins / barrels / crates, %d moved out of vehicles" % [decor.size(), moved])

# ------------------------------------------------------------------ trees

# True when a tree at `p` (crown core radius `core`) is clear of every building box.
static func _tree_clear(p: Vector3, core: float, h: float, boxes: Array[AABB]) -> bool:
	var m := maxf(0.4, core - CROWN_DEPTH)
	for b in boxes:
		if p.y > b.end.y - 0.3 or p.y + h < b.position.y + 0.3:
			continue
		if p.x > b.position.x - m and p.x < b.end.x + m and p.z > b.position.z - m and p.z < b.end.z + m:
			return false
	return true

static func trees(level: Node3D) -> void:
	if "--no-overlapfix" in OS.get_cmdline_user_args():
		return
	var boxes: Array[AABB] = []
	for n in _art_nodes(level, is_building):
		var bb := mesh_aabb(n)
		if bb.size.y > 1.0:
			boxes.append(bb)
	var tnodes := _art_nodes(level, func(m: String) -> bool: return m in TREES)
	var spots: Array = []     # trunk positions of the trees already settled (a moved tree keeps its distance to them)
	var moved := 0
	var shrunk := 0
	var removed := 0
	tnodes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.x < b.global_position.x)
	for n: Node3D in tnodes:
		var p := n.global_position
		var bb := mesh_aabb(n)
		if bb.size.y < 0.5:
			continue
		var core := maxf(bb.size.x, bb.size.z) * 0.5 * CROWN_CORE
		if _tree_clear(p, core, bb.size.y, boxes):
			spots.append(p)
			continue
		var done := false
		for attempt in 2:      # attempt 1: at full size; attempt 2: smaller (a smaller crown needs less room)
			var k := 1.0 if attempt == 0 else 0.6
			var c := core * k
			var d := 0.0
			while d <= 14.0 and not done:
				for sgn in [1.0, -1.0]:
					var q := Vector3(p.x + sgn * d, p.y, p.z)
					if q.x < Game.level_min_x + 1.0 or q.x > Game.level_max_x - 1.0:
						continue
					if p.z > -14.0 and level.has_method("_free_at") and not level._free_at(q.x, 1.0):
						continue
					if not _tree_clear(q, c, bb.size.y * k, boxes):
						continue
					var crowded := false
					for s: Vector3 in spots:
						if absf(s.x - q.x) < 1.2 and absf(s.z - q.z) < 1.2:
							crowded = true
							break
					if crowded:
						continue
					n.global_position = q
					if attempt == 1:
						n.scale *= k
						shrunk += 1
					else:
						moved += 1
					spots.append(q)
					done = true
					break
				d += 0.5
			if done:
				break
		if not done:
			n.visible = false
			n.queue_free()
			removed += 1
	print("OVERLAPFIX trees: %d trees, %d moved, %d moved and shrunk, %d removed" % [tnodes.size(), moved, shrunk, removed])
