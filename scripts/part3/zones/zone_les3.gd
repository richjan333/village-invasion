class_name ZoneLes3
extends RefCounted
# Part 3: the forest behind the farm in the first morning light (mist, low sun between the trunks). On foot after the Zetor got stuck.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const HUT_X := 2408.0

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color("30443a"), -72.0, 12.0, Dressing.AMP_W).visible = false
	Dressing.forest(k, x0, x1, Dressing.road_path(Color("8a8070")), true, -72.0)
	# the woods are deeper (rows reach z = -75) and thinner: trunks stand twice as far apart, none in the pond
	var pond_out := [Rect2(2324.0, -14.0, 28.0, 14.0)]
	P3Build.tree_rows(k, x0, x1, 3100, ["pine", "oak", "pine2", "oak3"], 6, [HUT_X], 1.7, 6.0, -6.5, pond_out)
	P3Build.tree_rows(k, x0, x1, 3300, ["pine2", "pine", "oak3", "oak"], 4, [], 2.0, 9.0, -45.0)
	P3Build.hut(k, HUT_X, "HÁJOVNA")
	P3ForestRun.build(k)
	P3Build.covers(k, [2276.0, 2308.0, 2321.0, 2364.0, 2390.0], "logs")
	P3Build.signpost(k, 2252, -4.0, "LESNÍ CESTA – LETIŠTĚ →")
	k.prop("hay", Vector3(2398, 0, -6.2), 0.9, 30, false, false)      # a feeding rack's hay next to the gamekeeper's hut
	P3Details.les3(k, HUT_X)
	P3Details.neighbours(k, x0, x1)

static func encounters() -> Array:
	return [
		{"x": 2272.0, "waves": [[["runner", 3, "R"], ["drone", 1, "R"]]], "label": "Les se probouzí. A oni taky."},
		{"x": 2310.0, "waves": [[["burrower", 2, "both"], ["runner", 2, "R"]]], "label": "Zase ty ryjící potvory!"},
		{"x": 2374.0, "waves": [[["runner", 2, "both"], ["heavy", 1, "R"]]], "label": "Za hájovnou už je vidět pole a letiště."},
	]

static func evidence() -> Dictionary:
	return {}
