class_name ZoneLes3
extends RefCounted
# Part 3: the forest behind the farm in the first morning light (mist, low sun between the trunks). On foot after the Zetor got stuck.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const HUT_ROUTE := 2408.0
const HUT_X := 2408.0 + Part2.P3_EXTRA      # physical x (the forest is built in physical coordinates, see Part2.phys_x); route 2408 is the same hut

# x0 / x1 are PHYSICAL here: 2240 .. 2420 + P3_EXTRA. The route numbers of the zone stay 2240 .. 2420.
static func build(k: Part2Kit, x0: float, x1: float) -> void:
	Nature.forest3 = true      # the hills and water bowls exist only while this zone builds
	Nature.clip_y = P3ForestRun.WATER_Y
	k.ground(x0, x1, Color("30443a"), -72.0, 12.0, Dressing.AMP_W).visible = false
	Dressing.forest(k, x0, x1, Dressing.road_path(Color("7a6248"), 1.0), true, -72.0)
	# the woods are deep (rows reach z = -75) but thin: trunks stand far apart, none in the water
	var keep := []
	for pd in Nature.PONDS3:
		keep.append(Rect2(pd[0] - 3.0, -14.0 if pd[3] < 10.0 else -48.0, pd[1] - pd[0] + 6.0, 14.0 if pd[3] < 10.0 else 48.0))
	P3Build.tree_rows(k, x0, x1, 3100, ["pine", "pine2", "pine", "oak3", "pine2", "pine"], 6, [HUT_X], 1.7, 6.0, -6.5, keep)
	P3Build.tree_rows(k, x0, x1, 3300, ["pine2", "pine", "pine", "pine2", "oak3"], 4, [], 2.0, 9.0, -45.0, keep)
	P3Build.hut(k, HUT_X, "HÁJOVNA", true, true)
	P3ForestRun.build(k)
	P3Build.covers(k, [2276.0, 2330.0, 2392.0, 2438.0, 2474.0, 2536.0, 2596.0, 2640.0, 2682.0], "logs", true)
	P3Build.signpost(k, 2252, -4.0, "LESNÍ CESTA – LETIŠTĚ →")
	k.prop("hay", Vector3(HUT_X - 10.0, 0, -6.2), 0.9, 30, false, false)      # a feeding rack's hay next to the gamekeeper's hut
	P3Details.les3(k, HUT_X, x1)
	P3Details.neighbours(k, x0, x1)
	Nature.forest3 = false
	Nature.clip_y = -1000.0

# Design positions are physical x; the director wants route x.
static func encounters() -> Array:
	return [
		{"x": Part2.route_of(2272.0), "waves": [[["runner", 3, "R"], ["drone", 1, "R"]]], "label": "Les se probouzí. A oni taky."},
		{"x": Part2.route_of(2322.0), "waves": [[["burrower", 2, "both"], ["runner", 2, "R"]]], "label": "Zase ty ryjící potvory!"},
		{"x": Part2.route_of(2412.0), "waves": [[["runner", 2, "both"], ["heavy", 1, "R"]]], "label": "Nahoře na kopci někdo čeká."},
		{"x": Part2.route_of(2484.0), "waves": [[["drone", 2, "both"], ["runner", 2, "R"]]], "label": "Za potokem se něco hýbe."},
		{"x": Part2.route_of(2556.0), "waves": [[["burrower", 2, "both"], ["heavy", 1, "R"]]], "label": "Zase se jim to zahrabává pod nohama."},
		{"x": Part2.route_of(2668.0), "waves": [[["runner", 3, "both"], ["drone", 2, "R"]]], "label": "Za hájovnou už je vidět pole a letiště."},
	]

static func evidence() -> Dictionary:
	return {}
