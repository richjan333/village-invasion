class_name ZoneZetor
extends RefCounted
# Part 3: the field road behind the JZD at dawn. Kája drives it on the farm's Zetor (Part3Story / ZetorRide) for about a minute
# until the tractor sinks in the mud before the forest; the rest is on foot. No fights here.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const MUD_X0 := 2192.0
const MUD_X1 := 2232.0
const MUD := Color("4a3a2a")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color("597843"), -60.0, 12.0, Dressing.AMP_F).visible = false   # collision; the terrain below is the visible floor
	Dressing.fields(k, x0, x1, -999.0, Dressing.road_path(P3Build.ROAD))
	# The back gate of the farm stands open (the Zetor goes out through it).
	for z in [-3.6, 2.6]:
		k.box(Vector3(1951, 1.1, z), Vector3(0.3, 2.2, 0.3), Color("6e7470"))
	var leaf := k.box(Vector3(1951.0, 0.9, -5.3), Vector3(0.12, 1.4, 3.4), Color("8a9488"))
	leaf.rotation.y = 0.3
	P3Build.signpost(k, 1957, -4.2, "ZADNÍ VÝJEZD JZD\nVJEZD JEN S TRAKTOREM")
	P3Build.signpost(k, 2105, -4.4, "LETIŠTĚ JZD  2 km →")
	P3Build.poles(k, 1960, 2210)      # ends before the forest: a pole standing among the trunks reads as a column holding a tree up
	# hay stacks and a field shed on the side
	for x in [1990, 2034, 2140]:
		k.prop("hay", Vector3(x, 0, -6.5), 1.1, x * 7, false, false)
	# the farm buildings of the longer fields carry on along the road: a hay shed on the bank and a timber barn with a cart (docs/pole_stodoly)
	ZoneFields.Ext.Barns.build(k.root, [["shed", 2072.0, -13.0], ["barn", 2166.0, -16.0]])
	# Sparse roadside groves on both sides, away from the drivable lane.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1956
	for i in 38:
		var x := 1965.0 + i * 6.0
		for side in [-1.0, 1.0]:
			var z: float = side * rng.randf_range(9.0, 18.0)
			var tree: String = ["oak", "pine", "oak2"][i % 3]
			k.prop(tree, Vector3(x, Nature.height(x, z, Dressing.AMP_F), z), rng.randf_range(1.4, 2.2), rng.randf_range(0.0, 360.0), false, false)
	# The mud (dark wet patches over the bumpy road, ruts, puddles that catch the dawn) is laid by P3Details.zetor.
	P3Build.signpost(k, MUD_X0 - 6.0, 3.6, "POZOR! MELIORACE", Color("e0c050"), Color("2a2210"))
	# The forest begins at the end of the road.
	P3Build.tree_rows(k, 2215.0, x1, 2240, ["oak", "pine", "oak2"], 2)
	P3Details.zetor(k)
	Art.matte_all(k.root)      # Tripo trees and props are never shiny

# Kája may shoot from the seat (Player.riding); four ground enemies in total cap the simultaneous ground attackers.
static func encounters() -> Array:
	return [
		{"x": 2034.0, "waves": [[["drone", 2, "R"], ["runner", 2, "R"]]], "label": "Drony nad polem! Střílej ze sedla!"},
		{"x": 2112.0, "waves": [[["drone", 3, "both"], ["rider", 2, "R"]]], "label": "Co jim vadí na traktoru?!"},
	]

static func evidence() -> Dictionary:
	return {}
