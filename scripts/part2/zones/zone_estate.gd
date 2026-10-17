class_name ZoneEstate
extends RefCounted
# Part 2, zone "SÍDLIŠTĚ". Stub: a coloured floor only. See docs/PART2_BUILD_GUIDE.md.

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	k.ground(x0, x1, Color(0.55,0.52,0.48))

# Fights of the zone: [{"x": trigger x, "waves": [[kind, count], ...], "label": "..."}]
static func encounters() -> Array:
	return [{"x": 1040.0, "waves": [[["runner", 2, "R"]], [["runner", 1, "both"], ["drone", 1, "R"]]], "label": "Vetřelci za rohem!"}]

# The one clue of the zone (collected with E after the fight): {"id", "x", "prop", "text", "line"}; {} = none yet.
static func evidence() -> Dictionary:
	return {"id": "d1", "x": 1100.0, "y": 0.0, "text": "D1 – Konev. Plná, dopadla shora.", "line": "Kája: Plná… takže ji někdo zvedl. A pustil.", "next": "Světla šla od továrny."}
