class_name TileClassify
extends RefCounted
# Parts 2-4 are built from plain coloured Blocks, part 1 mostly from modelled houses with structure. This picks, for a flat-colour
# box, the matte tile texture (TileTex preset) that a surface of that colour and size would have in part 1, so a guard hut, a hangar wall
# or a fence plinth carries the same grain and no longer reads as a bare coloured cube. Returns "" for paint, signs, glass, lights and
# small bits. Ship interior (x >= SHIP_X) keeps its own plate textures. Dev: `-- --no-tile-blocks` switches it off for before/after shots.
const PART2_X := 1000.0      # part 1 (the village streets) is tuned by hand, only what comes after is classified
const SHIP_X := 4000.0
const MIN_EXTENT := 0.7
static var enabled := not OS.get_cmdline_user_args().has("--no-tile-blocks")

# -> {"preset": String, "scale": float}; preset "" = leave the flat colour alone.
static func classify(col: Color, size: Vector3, world_x: float) -> Dictionary:
	var none := {"preset": "", "scale": 0.0}
	if not enabled or world_x < PART2_X or world_x >= SHIP_X:
		return none
	var big := maxf(size.x, maxf(size.y, size.z))
	var small := minf(size.x, minf(size.y, size.z))
	if big < MIN_EXTENT or small < 0.03:
		return none
	var s := col.s
	var v := col.v
	var h := col.h
	if v < 0.12 or v > 0.93:
		return none
	# strong paint (red, yellow, blue signs, hazard stripes) stays flat
	if s > 0.62:
		return none
	var scale := clampf(0.55 + 0.1 * big, 0.55, 1.0)
	# grey / blue-grey: concrete (huts, gates, hangars, slabs, plinths)
	if s < 0.2:
		return {"preset": "concrete", "scale": scale}
	# brick / roof reds
	if (h < 0.045 or h > 0.96) and s > 0.3:
		return {"preset": "roof" if size.y < 0.6 or big > 6.0 else "brick", "scale": scale}
	# warm browns: timber
	if h >= 0.045 and h < 0.13 and s > 0.28 and v < 0.62:
		return {"preset": "wood", "scale": scale}
	# cream / sand / pale warm: plaster
	if h >= 0.05 and h < 0.17 and s <= 0.4 and v >= 0.55:
		return {"preset": "plaster", "scale": scale}
	# cool pastel / green-grey / olive painted walls
	if s <= 0.45:
		return {"preset": "plaster" if v > 0.5 else "concrete", "scale": scale * 0.9}
	return none
