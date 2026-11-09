class_name SignFit
extends RefCounted
# Painted signs in the world have to be readable from the game camera (about 1 m = 90 px at the hero's depth on a 1080p screen). A letter height
# under MIN_EM is a smudge there, and a text with nothing behind it hangs in the air. `fit` grows the letters to MIN_EM (as far as the board or
# MAX_W allows) and, when no board was drawn for the text, puts a flat plate behind it so it sits on something and keeps its contrast.
# Dev: `-- --audit-texts` lists what is still small.

const MIN_EM := 0.30      # letter height in metres (font_size * pixel_size)
const MAX_W := 4.6      # a sign without a board never gets wider than this
const PLATE_EM := 0.6      # letters smaller than this are a sign and get a plate; bigger ones are painted on a facade
const CAM_DIST := 9.0      # roughly how far the game camera sits from the hero's depth: a sign this much farther back needs twice the letters

static func text_px(text: String, font_px: int) -> Vector2:
	return ThemeDB.fallback_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)

# `board` = width x height of a board already drawn behind the text (m), or ZERO. Returns the plate it made (the caller frees it with the label), or null.
# `own_plate` = the box mesh of a board that belongs to this text and may grow with it (a StreetSign's plate); no second plate is made then.
static func fit(l: Label3D, parent: Node, board := Vector2.ZERO, own_plate: MeshInstance3D = null) -> MeshInstance3D:
	var em := float(l.font_size) * l.pixel_size
	if em >= PLATE_EM or l.text.strip_edges().length() <= 3 or l.text.begins_with("[") or absf(l.rotation_degrees.x) > 30.0 or l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
		return null
	var sz := text_px(l.text, l.font_size)
	if sz.x <= 0.0:
		return null
	var far := 1.0 + maxf(-l.position.z - 5.0, 0.0) / CAM_DIST
	var px := maxf(MIN_EM * far / float(l.font_size), l.pixel_size)
	if own_plate != null:
		px = minf(px, MAX_W * far / sz.x)
	elif board.x > 0.0:
		px = minf(px, minf(board.x * 0.92 / sz.x, board.y * 0.8 / sz.y))
	else:
		px = minf(px, MAX_W * far / sz.x)
	px = maxf(px, l.pixel_size)
	l.pixel_size = px
	var need := Vector2(sz.x * px + 0.26, sz.y * px + 0.18)
	if own_plate != null:
		var bm0 := own_plate.mesh as BoxMesh
		bm0.size = Vector3(maxf(bm0.size.x, need.x), maxf(bm0.size.y, need.y), bm0.size.z)
		return null
	if board.x > 0.0:
		return null
	var lum := l.modulate.get_luminance()
	var col := Color(0.12, 0.14, 0.15) if lum > 0.5 else Color(0.86, 0.82, 0.7)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(need.x, need.y, 0.03)
	mi.mesh = bm
	mi.material_override = Art.toon(col, Color.BLACK, 0.0, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = l.transform.translated_local(Vector3(0, 0, -0.025))
	parent.add_child(mi)
	return mi
