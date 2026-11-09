class_name AlienScript
extends RefCounted
# The writing of the mother ship's crew (assets/fonts/alien_script.ttf, built by tools/alien_font/make_alien_font.py): an original "ring script" that
# is a substitution cipher of the Czech alphabet. The code keeps the Czech text; a Label3D that goes through apply() just draws it in this font,
# so anyone who finds the key (docs/alien_script.md) can read the ship. Humans' own signs on the ship (the Čmelák) stay in the normal font.
# Dev: `-- --no-alien-script` draws the old Czech texts (before/after pictures from the same build).

const FONT_PATH := "res://assets/fonts/alien_script.ttf"
const GLYPH_PX := 72          # labels are rendered at this font size for crisp strokes; pixel_size is scaled down to keep the world size
const SIZE_FIX := 1.2         # the glyphs are lower than the default font's capitals (cap height 0.6 em)

static var _font: Font
static var _tried := false

static func font() -> Font:
	if not _tried:
		_tried = true
		if ResourceLoader.exists(FONT_PATH):
			_font = load(FONT_PATH) as Font
		if _font == null and FileAccess.file_exists(FONT_PATH):      # not imported yet (fresh checkout, .import is git-ignored)
			var f := FontFile.new()
			f.data = FileAccess.get_file_as_bytes(FONT_PATH)
			_font = f
	return _font

# Puts a label into the alien script, keeping its size in the world. Returns the label so calls can be wrapped around a creation.
static func apply(l: Label3D) -> Label3D:
	var f := font()
	if f == null or l == null or OS.get_cmdline_user_args().has("--no-alien-script"):
		return l
	l.font = f
	var k := maxf(1.0, float(GLYPH_PX) / float(l.font_size))
	l.font_size = int(round(l.font_size * k))
	l.pixel_size = l.pixel_size / k * SIZE_FIX
	l.outline_size = mini(l.outline_size, 5)
	return l
