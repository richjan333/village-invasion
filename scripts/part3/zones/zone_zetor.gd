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
	var sh := Nature.height(2072.0, -13.0, Dressing.AMP_F) - 0.3      # the field shed stands on the bank, not floating over it
	k.box(Vector3(2072, sh + 1.6, -13.0), Vector3(7.0, 3.2, 4.0), Color("6b5d45"))
	k.box(Vector3(2072, sh + 3.35, -13.0), Vector3(7.6, 0.3, 4.6), P3Build.ROOF)
	k.box(Vector3(2071, sh + 1.2, -10.98), Vector3(2.2, 2.4, 0.05), Color("4a3f2f"))
	for i in 6:
		k.box(Vector3(2069.0 + i * 1.2, sh + 1.6, -10.97), Vector3(0.06, 3.1, 0.04), Color("57493a"))
	# The mud (dark wet patches over the bumpy road, ruts, puddles that catch the dawn) is laid by P3Details.zetor.
	P3Build.signpost(k, MUD_X0 - 6.0, 3.6, "POZOR! MELIORACE", Color("e0c050"), Color("2a2210"))
	# The forest begins at the end of the road.
	P3Build.tree_rows(k, 2215.0, x1, 2240, ["oak", "pine", "oak2"], 2)
	P3Details.zetor(k)
	Art.matte_all(k.root)      # Tripo trees and props are never shiny

# Kája may shoot from the seat (Player.riding): two small raids to shoot at on the way.
static func encounters() -> Array:
	return [
		{"x": 2034.0, "waves": [[["drone", 2, "R"]]], "label": "Drony nad polem! Střílej ze sedla!"},
		{"x": 2112.0, "waves": [[["drone", 1, "both"], ["runner", 2, "L"]]], "label": "Co jim vadí na traktoru?!"},
	]

static func evidence() -> Dictionary:
	return {}
