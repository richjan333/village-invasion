class_name ZoneFields
extends RefCounted
# Part 2, zone "POLE". Stub: a coloured floor only. See docs/PART2_BUILD_GUIDE.md.

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color(0.33,0.45,0.22))

# Fights of the zone: [{"x": trigger x, "waves": [[kind, count], ...], "label": "..."}]
static func encounters() -> Array:
	return []

# The one clue of the zone (collected with E after the fight): {"id", "x", "prop", "text", "line"}; {} = none yet.
static func evidence() -> Dictionary:
	return {}
