class_name Part2
extends RefCounted
# Part 2 "Tajemství zmizelých krav": after the Committee the hero leaves the square eastwards and walks the estate, the industrial zone, the fields,
# the forest and ends at the JZD Rudý Říjen. Side view like the street (not the square's top-down arena). Built lazily, under one node.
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
]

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
	return null

# Builds the whole route once (floor and every zone) under Level/Part2World.
static func build(level: Level) -> void:
	if built and is_instance_valid(root):
		return
	root = Node3D.new()
	root.name = "Part2World"
	level.add_child(root)
	var kit := Part2Kit.new(root)
	for z in ZONES:
		var s := zone_script(z.id)
		if s:
			s.build(kit, z.x0, z.x1)
	built = true

# Called from the end of the Committee briefing (and by --part2): sets the part-2 rules and returns where the hero starts.
static func begin(level: Level) -> Vector3:
	build(level)
	Game.part2 = true
	Game.level_min_x = MIN_X
	Game.level_max_x = MAX_X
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
