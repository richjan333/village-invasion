class_name ZoneLes3
extends RefCounted
# Part 3: the forest behind the farm in the first morning light (mist, low sun between the trunks). On foot after the Zetor got stuck.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const HUT_X := 2408.0

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color("30443a"), -36.0, 12.0, Dressing.AMP_W).visible = false
	Dressing.forest(k, x0, x1, Dressing.road_path(Color("8a8070")), true)
	P3Build.tree_rows(k, x0, x1, 3100, ["pine", "oak", "pine2", "oak3"], 6, [HUT_X])
	P3Build.hut(k, HUT_X, "HÁJOVNA")
	P3Build.covers(k, [2262.0, 2290.0, 2330.0, 2364.0, 2392.0], "logs")
	P3Build.signpost(k, 2252, -4.0, "LESNÍ CESTA – LETIŠTĚ →")
	k.prop("hay", Vector3(2398, 0, -6.2), 0.9, 30, false, false)      # a feeding rack's hay next to the gamekeeper's hut
	P3Details.les3(k, HUT_X)
	P3Details.neighbours(k, x0, x1)

static func encounters() -> Array:
	return [
		{"x": 2272.0, "waves": [[["runner", 3, "R"], ["drone", 1, "R"]]], "label": "Les se probouzí. A oni taky."},
		{"x": 2338.0, "waves": [[["burrower", 2, "both"], ["runner", 2, "R"]]], "label": "Zase ty ryjící potvory!"},
		{"x": 2380.0, "waves": [[["runner", 2, "both"], ["heavy", 1, "R"]]], "label": "Za hájovnou už je vidět pole a letiště."},
	]

static func evidence() -> Dictionary:
	return {}
