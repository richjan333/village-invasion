class_name AlienScript
extends RefCounted
# The writing of the mother ship's crew (assets/fonts/alien_script.ttf, built by tools/alien_font/make_alien_font.py): an original "ring script" that
# is a substitution cipher of the Czech alphabet. The code keeps the Czech text; a Label3D that goes through apply() draws it in this script,
# so anyone who finds the key (docs/alien_script.md) can read the ship. Humans' own signs on the ship (the Čmelák) stay in the normal font.
# The script can be learned (side quest „Slabikář“, AlienPrimer, 2026-11-30): every glyph is also in the font's private-use area, and a label
# gets the game's normal font with the script as its fallback. Letters the hero knows are written as Czech letters, the others as private-use
# characters (drawn by the fallback), so one sign can be half read. learn() re-writes every registered label.
# Dev: `-- --no-alien-script` draws the old Czech texts (before/after pictures from the same build), `--alien-learned=AEOMLS` (or `all`).

const FONT_PATH := "res://assets/fonts/alien_script.ttf"
const GLYPH_PX := 72          # labels are rendered at this font size for crisp strokes; pixel_size is scaled down to keep the world size
const HIGH := "–—↑→▮▯●"       # characters above U+0FFF that have a glyph: their private-use code is 0xF000 + index (make_alien_font.py: pua())
# A letter with diacritics is learned with its base letter (the script writes it as the base glyph plus a mark).
const BASE := {"Á": "A", "Č": "C", "Ď": "D", "É": "E", "Ě": "E", "Í": "I", "Ň": "N", "Ó": "O", "Ř": "R", "Š": "S", "Ť": "T", "Ú": "U", "Ů": "U", "Ý": "Y", "Ž": "Z"}
const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

static var learned := ""      # base letters (upper case) and "#" for the digits; ALPHABET + "#" + "." = everything, punctuation too
static var _font: Font
static var _mixed: FontVariation
static var _tried := false
static var _labels: Array[WeakRef] = []

static func font() -> Font:
	if not _tried:
		_tried = true
		if ResourceLoader.exists(FONT_PATH):
			_font = load(FONT_PATH) as Font
		if _font == null and FileAccess.file_exists(FONT_PATH):      # not imported yet (fresh checkout, .import is git-ignored)
			var f := FontFile.new()
			f.data = FileAccess.get_file_as_bytes(FONT_PATH)
			_font = f
		if _font != null:
			_mixed = FontVariation.new()
			_mixed.base_font = ThemeDB.fallback_font
			_mixed.fallbacks = [_font]
	return _font

static func off() -> bool:
	return OS.get_cmdline_user_args().has("--no-alien-script")

# Puts a label into the alien script, keeping its size in the world. Returns the label so calls can be wrapped around a creation.
static func apply(l: Label3D) -> Label3D:
	if font() == null or l == null or off():
		return l
	_dev_learned()
	if l.font != null:      # a label with a font of its own keeps it as the Czech face
		var own := FontVariation.new()
		own.base_font = l.font
		own.fallbacks = [_font]
		l.font = own
	else:
		l.font = _mixed
	var k := maxf(1.0, float(GLYPH_PX) / float(l.font_size))
	l.font_size = int(round(l.font_size * k))
	l.pixel_size = l.pixel_size / k
	l.outline_size = mini(l.outline_size, 5)
	set_text(l, l.text)
	_labels.append(weakref(l))
	return l

# Changes the Czech text of a label that went through apply().
static func set_text(l: Label3D, text: String) -> void:
	if l.has_meta("alien_text") or l.font == _mixed or (l.font is FontVariation and (l.font as FontVariation).fallbacks.has(_font)):
		l.set_meta("alien_text", text)
		l.text = encode(text)
	else:
		l.text = text

# The text as the hero can read it: known letters stay, the rest become the script's private-use characters.
static func encode(text: String) -> String:
	if font() == null:
		return text
	var all := knows_all()
	var out := ""
	for ch in text:
		if all or ch == " " or ch == "\n":
			out += ch
			continue
		var up := ch.to_upper()
		var key: String = BASE.get(up, up)
		var known := false
		if key.length() == 1 and ALPHABET.contains(key):
			known = learned.contains(key)
		elif ch >= "0" and ch <= "9":
			known = learned.contains("#")
		else:
			known = learned.contains(".")      # punctuation and signs (the last page)
		var c := ch.unicode_at(0)
		var p := 0xE000 + c if c < 0x1000 else (0xF000 + HIGH.find(ch) if HIGH.contains(ch) else 0)
		if known or p == 0 or not _font.has_char(p):      # a sign the script has no glyph for stays in the normal font
			out += ch
		else:
			out += char(p)
	return out

# Every letter, the digits and the punctuation: the pages can be found in any order, so the last page alone is not enough.
static func knows_all() -> bool:
	for ch in ALPHABET + "#.":
		if not learned.contains(ch):
			return false
	return true

static func knows(letter: String) -> bool:
	return knows_all() or learned.contains(letter.to_upper())

# Teaches letters ("#" = the digits, "." = punctuation, the last page) and re-writes every sign. Returns how many were new.
static func learn(letters: String) -> int:
	var n := 0
	for ch in letters.to_upper():
		if not learned.contains(ch):
			learned += ch
			n += 1
	if n > 0:
		refresh()
	return n

static func forget() -> void:
	learned = ""
	refresh()

static func refresh() -> void:
	var keep: Array[WeakRef] = []
	for w in _labels:
		var l := w.get_ref() as Label3D
		if l == null or not is_instance_valid(l):
			continue
		keep.append(w)
		l.text = encode(String(l.get_meta("alien_text", l.text)))
	_labels = keep

# All labels that are alive now (the primer flashes the ones in view when letters are learned).
static func labels() -> Array[Label3D]:
	var out: Array[Label3D] = []
	for w in _labels:
		var l := w.get_ref() as Label3D
		if l != null and is_instance_valid(l):
			out.append(l)
	return out

static var _dev_done := false
static func _dev_learned() -> void:
	if _dev_done:
		return
	_dev_done = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--alien-learned="):
			var v := a.trim_prefix("--alien-learned=")
			learned = ALPHABET + "#." if v == "all" else v.to_upper()
