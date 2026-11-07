class_name ZonePole3
extends RefCounted
# Part 3: open fields in the morning sun; the airfield's windsock and hangar roof are already in sight at the end.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const SHED_X := 2578.0

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color("597843"), -60.0, 12.0, Dressing.AMP_F).visible = false
	Dressing.fields(k, x0, x1, -999.0, Dressing.road_path(P3Build.ROAD))
	P3Build.poles(k, x0 + 32.0, x1 - 10.0)      # starts clear of the forest edge (its trees reach ~25 m into the field)
	P3Build.covers(k, [2440.0, 2468.0, 2496.0, 2524.0, 2552.0])
	for x in [2456, 2510, 2560]:
		k.prop("hay", Vector3(x, 0, -6.8), 1.0, x * 3, false, false)
	k.prop("tractor", Vector3(2486, 0, -9.0), 1.0, 160, false, false)      # an abandoned tractor in the furrows
	P3Build.hut(k, SHED_X, "KŮLNA")
	P3Build.signpost(k, 2430, -4.2, "AGROLETIŠTĚ JZD  500 m →")
	P3Details.pole3(k, SHED_X)
	P3Details.neighbours(k, x0, x1)
	Art.matte_all(k.root)

static func encounters() -> Array:
	return [
		{"x": 2452.0, "waves": [[["drone", 2, "both"], ["rider", 1, "R"]]], "label": "Na poli hlídka. A jezdec!"},
		{"x": 2528.0, "waves": [[["rider", 2, "R"], ["runner", 2, "both"]], [["drone", 2, "R"]]], "label": "Míří k letišti. Hledají letadla!"},
	]

static func evidence() -> Dictionary:
	return {}
