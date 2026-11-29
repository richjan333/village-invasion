class_name ZoneFields
extends RefCounted
# POLE: a clear side-view route through open farmland. All dressing is local to
# this zone; camera rotation and beam gameplay belong to a later integration.

const JUNCTION_X := 1450.0
const CLUE_X := 1410.0
const Scenery = preload("res://scripts/part2/zones/fields_scenery.gd")
const Details = preload("res://scripts/part2/zones/fields_details.gd")
const Motion = preload("res://scripts/part2/zones/fields_motion.gd")
const Ext = preload("res://scripts/part2/zones/fields_ext.gd")      # frame B only: the stretch added behind the old end (docs/pole_stodoly)
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
# 14 m centre spacing: every position is reachable by the existing cover dash.
const COVER_X := [1358.0, 1372.0, 1386.0, 1400.0, 1414.0, 1428.0,
	1442.0, 1456.0, 1470.0, 1484.0, 1498.0, 1512.0, 1526.0, 1540.0]

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	var world := Motion.new()
	world.name = "Fields"
	k.root.add_child(world)
	var kit := Part2Kit.new(world)
	var floor_block := kit.ground(x0, x1, Color("597843"), -145.0, 12.0, Dressing.AMP_F)
	floor_block.visible = false   # the organic terrain (nature_dressing.gd) draws the near field instead
	Scenery.build(kit, x0, x1, JUNCTION_X)
	Dressing.fields(kit, x0, x1, CLUE_X)
	Details.build(kit, CLUE_X, JUNCTION_X, world)
	for i in COVER_X.size():
		var x: float = COVER_X[i]
		# Only one parked tractor and two small hay stacks. Most cover is low
		# sandbags on the near verge, leaving the complete z=0 lane open.
		var model := "tractor" if i == 1 else ("hay" if i in [3, 10] else "sandbags")
		var prop := kit.prop(model, Vector3(x - (0.9 if model == "hay" else 0.0), Nature.height(x, 1.5, Dressing.AMP_F), 1.5), 1.0, 0, false)
		if prop:
			Art.merge_static(prop, [])
		kit.solid(Vector3(x, 0.46, 1.5), Vector3(2.6, 0.92, 0.85))
		world.register_cover(Vector2(x - 1.3, x + 1.3))
	# a stork's nest on an old electricity pole out in the field (tools/make_stork.py), a landmark between the covers
	kit.prop("stork_nest", Vector3(1398.0, Nature.height(1398.0, -16.0, Dressing.AMP_F), -16.0), 1.0, 200.0, true, false)
	preload("res://scripts/part2/zones/route_details.gd").fields(kit)
	preload("res://scripts/part2/zones/zone_border.gd").build(kit)
	world.finish()

static func encounters() -> Array:
	# No trigger in JUNCTION_X ±25. Finite waves never overlap; max 4 live
	# here (below the zone's ceiling of 7), with drones the dominant kind.
	return [
		{"x": 1378.0, "waves": [ [["drone", 2, "both"], ["rider", 1, "R"], ["runner", 1, "R"]] ],
			"label": "Nad polem to bzučí. A po cestě se něco řítí!"},
		{"x": 1492.0, "waves": [ [["drone", 2, "both"], ["rider", 1, "R"], ["runner", 1, "L"]] ],
			"label": "Další hlídka. Kryj se u meze!"},
		# the stretch added behind the junction (route x of the physical places, see Part2.route_of_field_b)
		{"x": Part2.route_of_field_b(1602.0), "waves": [ [["drone", 2, "both"], ["runner", 2, "R"]], [["drone", 2, "both"], ["runner", 2, "L"]] ],
			"label": "Za stodolou se něco hýbe. Zalez za balíky!"},
		{"x": Part2.route_of_field_b(1672.0), "waves": [ [["drone", 2, "both"], ["rider", 1, "R"], ["runner", 1, "L"]] ],
			"label": "Z garáže na kombajn se ozývá bzukot. Kryj se!"},
	]

static func evidence() -> Dictionary:
	return {"id": "d3", "x": CLUE_X, "y": 0.0,
		"text": "Spálený kruh má stopy jen dovnitř.",
		"line": "Kája: Ve spáleném kruhu vedou stopy jen dovnitř.",
		"next": "Pokračuj přes křižovatku do lesa. Tam prý bučelo ze vzduchu."}

# Integration contract: transfer just the existing beam/tractor, leaving dressing owned here.
static func beam_site() -> Dictionary:
	var motion: Node3D = null
	for c in Part2.root.get_children():      # frame A: the Fields node sits in a holder next to FrameB (see Part2._build_fields)
		if c.name != "FrameB" and c.get_node_or_null("Fields"):
			motion = c.get_node("Fields")
			break
	if motion == null:
		return {"tractor": null}
	var tractor: Node3D = motion.tractor
	if is_instance_valid(motion.beam):
		motion.beam.visible = false
	# The gameplay beam brings its own saucer; the decorative one would hover over nothing.
	var decor_source := motion.get_node_or_null("Zdroj_paprsku") as Node3D
	if decor_source:
		decor_source.visible = false
	motion.beam = null
	motion.tractor = null
	if tractor:
		tractor.position = Vector3(CLUE_X - 0.8, 0, -2.6)
	return {"tractor": tractor}
