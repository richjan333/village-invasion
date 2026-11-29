class_name ZonePole3
extends RefCounted
# Part 3: open fields in the morning sun; the airfield's windsock and hangar roof are already in sight at the end.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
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
	_seam_hedge(k, x0)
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

# C1: the forest floor and the field meet in a straight line across the whole depth at x0; a loose band of shrubs breaks it up
# (only behind the lane: the path carries on, and the foreground has its own scatter).
static func _seam_hedge(k: Part2Kit, x0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24201
	for i in 18:      # behind the lane only: in front of the camera the round shrubs read as clipped garden balls in a meadow
		var z := rng.randf_range(-16.0, -3.8)
		var x := x0 + rng.randf_range(-1.6, 1.6) + (0.0 if absf(z) < 9.0 else rng.randf_range(-1.0, 1.0))
		var s := rng.randf_range(0.55, 1.15)
		k.prop("bush_round", Vector3(x, Nature.height(x, z, Dressing.AMP_F) - 0.05, z), s, rng.randf_range(0.0, 360.0), false, false)
