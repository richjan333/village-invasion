class_name ZoneZetor
extends RefCounted
# Part 3: the field road behind the JZD at dawn. Kája drives it on the farm's Zetor (Part3Story / ZetorRide) for about a minute
# until the tractor sinks in the mud before the forest; the rest is on foot. No fights here.
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const MUD_X0 := 2192.0
const MUD_X1 := 2232.0
const MUD := Color("4a3a2a")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color("597843"), -60.0, 12.0).visible = false   # collision; the terrain below is the visible floor
	Dressing.fields(k, x0, x1, -999.0)
	P3Build.road(k, x0, MUD_X0)
	P3Build.road(k, MUD_X1, x1, Color("7d6b50"))
	# The back gate of the farm stands open (the Zetor goes out through it).
	for z in [-3.6, 2.6]:
		k.box(Vector3(1951, 1.1, z), Vector3(0.3, 2.2, 0.3), Color("6e7470"))
	var leaf := k.box(Vector3(1951.0, 0.9, -5.3), Vector3(0.12, 1.4, 3.4), Color("8a9488"))
	leaf.rotation.y = 0.3
	P3Build.signpost(k, 1957, -4.2, "ZADNÍ VÝJEZD JZD\nVJEZD JEN S TRAKTOREM")
	P3Build.signpost(k, 2105, -4.4, "LETIŠTĚ JZD  2 km →")
	P3Build.poles(k, 1960, 2230)
	# hay stacks and a field shed on the side
	for x in [1990, 2034, 2140]:
		k.prop("hay", Vector3(x, 0, -6.5), 1.1, x * 7, false, false)
	k.box(Vector3(2072, 1.6, -13.0), Vector3(7.0, 3.2, 4.0), Color("6b5d45"))
	k.box(Vector3(2072, 3.35, -13.0), Vector3(7.6, 0.3, 4.6), P3Build.ROOF)
	# The mud: a dark wet stretch over the whole road, deep ruts and puddles that catch the dawn.
	k.box(Vector3((MUD_X0 + MUD_X1) * 0.5, 0.03, -0.4), Vector3(MUD_X1 - MUD_X0 + 6.0, 0.06, 7.0), MUD)
	for i in 9:
		var px := MUD_X0 + 2.0 + i * 4.3
		k.box(Vector3(px, 0.07, -1.6 + (i % 3) * 1.2), Vector3(2.6 + (i % 2), 0.02, 1.0 + (i % 3) * 0.4), Color("3d4a52"))
	for z in [-1.85, 0.8]:
		k.box(Vector3((MUD_X0 + MUD_X1) * 0.5, 0.075, z), Vector3(MUD_X1 - MUD_X0, 0.02, 0.4), Color("2e241a"))
	P3Build.signpost(k, MUD_X0 - 6.0, 3.6, "POZOR! MELIORACE", Color("e0c050"), Color("2a2210"))
	# The forest begins at the end of the road.
	P3Build.tree_rows(k, 2215.0, x1, 2240, ["oak", "pine", "oak2"], 2)

static func encounters() -> Array:
	return []

static func evidence() -> Dictionary:
	return {}
