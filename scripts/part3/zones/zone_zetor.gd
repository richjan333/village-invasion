class_name ZoneZetor
extends RefCounted
# Part 3: the field road behind the JZD at dawn. Kája drives it on the farm's Zetor (Part3Story / ZetorRide) for about a minute
# until the tractor sinks in the mud before the forest; the rest is on foot.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const MUD_X0 := 2233.0
const MUD_X1 := 2240.0
const MUD := Color("4a3a2a")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color("597843"), -60.0, 12.0, Dressing.AMP_F).visible = false   # collision; the terrain below is the visible floor
	Dressing.fields(k, x0, x1, -999.0, Dressing.road_path(P3Build.ROAD))
	# The back gate of the farm stands open (the Zetor goes out through it).
	for z in [-3.6, 2.6]:
		k.box(Vector3(1951, 1.1, z), Vector3(0.3, 2.2, 0.3), Color("6e7470"))
	var leaf := k.box(Vector3(1951.0, 0.9, -5.3), Vector3(0.12, 1.4, 3.4), Color("8a9488"))
	leaf.rotation.y = 0.3
	P3Build.signpost(k, 1946.5, -4.2, "ZADNÍ VÝJEZD JZD\nVJEZD JEN S TRAKTOREM")      # inside the gate: the waiting Zetor (x 1956) stood in front of it
	P3Build.signpost(k, 2105, -4.4, "LETIŠTĚ JZD  2 km →")
	P3Build.poles(k, 1960, 2210)      # ends before the forest: a pole standing among the trunks reads as a column holding a tree up
	# hay stacks and a field shed on the side
	for x in [1990, 2034, 2140]:
		k.prop("hay", Vector3(x, 0, -6.5), 1.1, x * 7, false, false)
	# the farm buildings of the longer fields carry on along the road: a hay shed on the bank and a timber barn with a cart (docs/pole_stodoly)
	ZoneFields.Ext.Barns.build(k.root, [["shed", 2072.0, -13.0], ["barn", 2166.0, -16.0]])
	# Roadside groves stay behind the player, clear of the camera.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1956
	for i in 38:
		var x := 1965.0 + i * 6.0
		for side in [-1.0, 1.0]:
			var z: float = -rng.randf_range(9.0, 18.0)
			var tree: String = ["oak", "pine", "oak2"][i % 3]
			k.prop(tree, Vector3(x, Nature.height(x, z, Dressing.AMP_F), z), rng.randf_range(1.4, 2.2), rng.randf_range(0.0, 360.0), false, false)
	# Low, non-solid obstacles: the ride handles their brief speed penalty.
	var log_x := 2062.0
	k.cyl(Vector3(log_x, Nature.height(log_x, 0.3, Dressing.AMP_F) + 0.22, 0.3), 0.22, 2.8, Color("66503a"), false).rotation_degrees.x = 90.0
	for i in 5:
		var rx := 2178.0 + (i % 2) * 0.35
		var rz := -0.5 + i * 0.38
		k.box(Vector3(rx, Nature.height(rx, rz, Dressing.AMP_F) + 0.16, rz), Vector3(0.5, 0.32, 0.48), Color("777568"))
	# Distant tree silhouettes fill the last open stretch without adding lights or collision.
	for i in 12:
		var x := 2178.0 + i * 4.5
		var z := -27.0 - float(i % 3) * 3.0
		k.prop(["oak", "pine", "oak2"][i % 3], Vector3(x, Nature.height(x, z, Dressing.AMP_F), z), 1.7 + (i % 3) * 0.25, i * 31.0, false, false)
	# The mud (dark wet patches over the bumpy road, ruts, puddles that catch the dawn) is laid by P3Details.zetor.
	P3Build.signpost(k, 2186.0, 3.6, "POZOR! MELIORACE", Color("e0c050"), Color("2a2210"))
	# The forest begins at the end of the road.
	P3Build.tree_rows(k, 2215.0, x1, 2240, ["oak", "pine", "oak2"], 2)
	P3Details.zetor(k)
	k.prop("stork_nest", Vector3(1984.0, Nature.height(1984.0, -11.0, Dressing.AMP_F), -11.0), 1.0, 160.0, true, false)      # the morning after: the stork is still there
	Art.matte_all(k.root)      # Tripo trees and props are never shiny

# Kája may shoot from the seat; the director runs encounters in sequence.
static func encounters() -> Array:
	return [
		{"x": 2034.0, "waves": [[["drone", 2, "R"], ["runner", 2, "R"]]], "label": "Drony nad polem! Střílej ze sedla!"},
		{"x": 2088.0, "waves": [[["drone", 1, "R"], ["runner", 2, "R"]]], "label": "Další nad cestou!"},
		{"x": 2112.0, "waves": [[["drone", 3, "both"], ["rider", 2, "R"]]], "label": "Co jim vadí na traktoru?!"},
		{"x": 2180.0, "waves": [[["drone", 2, "both"], ["rider", 1, "R"]]], "label": "Ještě se nás drží!"},
	]

static func evidence() -> Dictionary:
	return {}
