class_name TileClassify
extends RefCounted
# Parts 2-4 are built from plain coloured Blocks, part 1 mostly from modelled houses with structure. This picks, for a flat-colour
# box, the matte tile texture (TileTex preset) that a surface of that colour and size would have in part 1, so a guard hut, a hangar wall
# or a fence plinth carries the same grain and no longer reads as a bare coloured cube. Returns "" for paint, signs, glass, lights and
# small bits. Ship interior (x >= SHIP_X) keeps its own plate textures. Dev: `-- --no-tile-blocks` switches it off for before/after shots.
const PART2_X := 1000.0      # part 1 (the village streets) is tuned by hand, only what comes after is classified
const SHIP_X := 4000.0
const INDUSTRY_X0 := 1168.0
const INDUSTRY_X1 := 1348.0
const CLEARING_X0 := 1622.0
const CLEARING_X1 := 1710.0
const JZD_X0 := 1728.0
const JZD_X1 := 1948.0
const LETISTE_X0 := 2590.0
const LETISTE_X1 := 2800.0
const MIN_EXTENT := 0.7
static var enabled := not OS.get_cmdline_user_args().has("--no-tile-blocks")
# Exact authored farm-machine colours; saturated signs must keep their flat fill.
const MACHINE_PAINT := [Color("b8423a"), Color("a8443a"), Color("3f6f8f"), Color("4b6b8a")]

# Match the authored lightened/darkened colour ramp, without matching every
# unrelated colour inside an RGB cube. Godot lightens towards white and darkens towards black.
static func _ramp_distance(col: Color, base: Color, darker: float, lighter: float) -> float:
	var a := Vector3(base.r, base.g, base.b) * (1.0 - darker)
	var b := Vector3(base.r, base.g, base.b).lerp(Vector3.ONE, lighter)
	var p := Vector3(col.r, col.g, col.b)
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + t * ab)

# -> {"preset": String, "scale": float}; preset "" = leave the flat colour alone.
static func classify(col: Color, size: Vector3, world_x: float) -> Dictionary:
	var none := {"preset": "", "scale": 0.0}
	if not enabled or world_x < PART2_X or world_x >= SHIP_X:
		return none
	var big := maxf(size.x, maxf(size.y, size.z))
	var small := minf(size.x, minf(size.y, size.z))
	var scale := clampf(0.55 + 0.1 * big, 0.55, 1.0)
	# The clearing uses route x directly. Explicit signs share the wooden grain;
	# closest colour ramp distinguishes shingles, plaster, stone and dark timber.
	if world_x >= CLEARING_X0 and world_x < CLEARING_X1:
		if col == Color("3a3025") or col == Color("2f4a34"):
			return {"preset": "weathered_planks", "scale": scale}
		var best := 0.025
		var chosen := ""
		for entry: Array in [
			[Color("a39c8a"), 0.1, 0.1, "lodge_plaster_decay"],
			[Color("7a7466"), 0.1, 0.1, "lodge_plaster_decay"],
			[Color("34302c"), 0.1, 0.1, "old_shingles"],
			[Color("4a3e32"), 0.2, 0.1, "weathered_planks"],
			[Color("5e5a52"), 0.1, 0.1, "field_stone_wall"],
		]:
			var distance := _ramp_distance(col, entry[0], entry[1], entry[2])
			if distance < best:
				best = distance
				chosen = entry[3]
		if chosen != "":
			return {"preset": chosen, "scale": scale}
	# Part2Kit.box passes coordinates local to its root, not world coordinates.
	# Airfield chunks use route x; the movable door nodes use their own local x.
	if world_x >= LETISTE_X0 and world_x < LETISTE_X1 and big >= MIN_EXTENT and small >= 0.019:
		if col in [Color("8f9a96"), Color("6d7774"), Color("5f655f"), Color("414e51")]:
			return {"preset": "corrugated_metal", "scale": scale}
		if col in [Color("93a39d"), Color("6a7771"), Color("7d8b86")]:
			return {"preset": "painted_sheet", "scale": scale}
		if col == Color("8d8f88"):
			return {"preset": "concrete", "scale": scale}
		if col == Color("777a74"):
			return {"preset": "factory_floor", "scale": scale}
		if col in [Color("a9a69a"), Color("b8b19a"), Color("b9b39b"), Color("b7b19d")]:
			return {"preset": "damp_plaster", "scale": scale}
		if col in [Color("6b5d45"), Color("976b52")]:
			return {"preset": "barn_boards", "scale": scale}
	# Exact authored industry colours, including thin floor slabs and narrow beams.
	if world_x >= INDUSTRY_X0 and world_x < INDUSTRY_X1:
		if col == Color("5b6466"):
			return {"preset": "painted_steel", "scale": scale}
		if col == Color("6d7a74"):
			return {"preset": "corrugated_metal", "scale": scale}
		if col == Color("7e4638"):
			return {"preset": "sooty_brick", "scale": scale}
		if col == Color("3a4a50"):
			return {"preset": "factory_window", "scale": scale}
		if col == Color("5d5f58"):
			return {"preset": "factory_floor", "scale": scale}
	if big < MIN_EXTENT or small < 0.03:
		return none
	var s := col.s
	var v := col.v
	var h := col.h
	if v < 0.12 or v > 0.93:
		return none
	# Exact authored JZD colours, before generic farm/roof rules. The depth batch
	# and cylinders use separate render paths and do not call this classifier.
	if col == Color("aaa698") and world_x >= 900.0 and world_x < 1060.0 and big > 6.0:
		return {"preset": "damp_plaster", "scale": scale}      # the rear of the Central Committee building (ZoneEstate._uv_rear): a plain slab without it
	if world_x >= JZD_X0 and world_x < JZD_X1:
		if col == Color("89928a"):
			return {"preset": "formwork_concrete", "scale": scale}
		if col == Color("b9b5a4"):
			return {"preset": "whitewash_lime", "scale": scale}
		if col == Color("56606a") and size.y < 0.6 and big > 3.0:
			return {"preset": "corrugated_metal", "scale": scale}
		if col == Color("5d7a77"):
			return {"preset": "riveted_tank", "scale": scale}
		if col == Color("777b76") and size.y < 0.15 and big > 4.0:
			return {"preset": "yard_concrete_muck", "scale": scale}
	if col in MACHINE_PAINT:
		return {"preset": "painted_sheet", "scale": scale}
	# Known grey barn roofing; avoid classifying arbitrary thin ground slabs as roofs.
	if big > 3.0 and (col == Color("4d4448") or (col == Color("56606a") and size.y < 0.6)):
		return {"preset": "fiber_roof", "scale": scale}
	# strong paint (red, yellow, blue signs, hazard stripes) stays flat
	if s > 0.62:
		return none
	if h >= 0.07 and h < 0.17 and s >= 0.06 and s <= 0.4 and v >= 0.55:
		return {"preset": "damp_plaster", "scale": scale}
	# grey / blue-grey: concrete (huts, gates, hangars, slabs, plinths)
	if s < 0.2:
		return {"preset": "concrete", "scale": scale}
	# brick / roof reds
	if (h < 0.045 or h > 0.96) and s > 0.3:
		return {"preset": "roof" if size.y < 0.6 or big > 6.0 else "brick", "scale": scale}
	# warm browns: timber
	if h >= 0.045 and h < 0.13 and s > 0.28 and v < 0.62:
		return {"preset": "barn_boards", "scale": scale}
	# cream / sand / pale warm: plaster
	if h >= 0.05 and h < 0.17 and s <= 0.4 and v >= 0.55:
		return {"preset": "damp_plaster", "scale": scale}
	# cool pastel / green-grey / olive painted walls
	if s <= 0.45:
		return {"preset": "plaster" if v > 0.5 else "concrete", "scale": scale * 0.9}
	return none
