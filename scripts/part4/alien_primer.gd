class_name AlienPrimer
extends Node3D
# Side quest „Slabikář“ in part 4 (Rich 2026-11-30: learn the aliens' language so their signs can be read). The crew learns Czech from a primer
# stolen from the village school and wrote their own glyph next to every letter. The book lies in a crate of loot on the landing deck; its other
# pages were torn out and ended up all over the ship (pinned to the crew's notice board, kept as a specimen in the lab, in the cow hall's tally,
# on the hay vending machine in the engine room's break corner). Every page teaches its letters (AlienScript.learn): from then on those letters are written in
# Czech on every sign of the ship, so the signs get readable bit by bit. The last page completes the alphabet.
# Nothing blocks the main story; the pages stand off the lane and are picked up with [E]. The learned letters go into the save (Save.run.alien).
# Dev: `-- --skipintro --primertest`.

const PAGES := [      # route x, prop position (local x offset, y, z), letters, title, the primer's example line, Kája's line
	{"x": 5012.0, "at": Vector3(0.0, 0.92, -3.0), "letters": "AEOMLS", "title": "Slabikář – list 1",
		"example": "MÁMA MELE MASO.", "kind": "book",
		"line": "Kája: Slabikář z naší školy! Učí se z něj česky – a ke každému písmenu si připsali svůj klikyhák."},
	{"x": 5105.0, "at": Vector3(1.25, 2.1, -5.4), "letters": "IUYPTN", "title": "Slabikář – list 2",
		"example": "TÁTA PÍŠE PANÍ UČITELCE.", "kind": "pinned",
		"line": "Kája: Další list, připíchnutý na nástěnce. Lekce češtiny pro posádku. Paní učitelka by měla radost."},
	{"x": 5205.0, "at": Vector3(0.0, 1.35, -3.3), "letters": "VKDRJZ", "title": "Slabikář – list 3",
		"example": "DĚDA VEZE KRÁVU DO JZD.", "kind": "specimen",
		"line": "Kája: Mají ho ve vitríně jako vzorek. List ze slabikáře. No to snad ne."},
	{"x": 5461.0, "at": Vector3(0.0, 0.93, -1.9), "letters": "BCH#", "title": "Slabikář – počítání",
		"example": "1, 2, 3 … BÁBA CHOVÁ 80 KRAV.", "kind": "crate",
		"line": "Kája: Počítání! S tímhle si odškrtávali krávy. Teď už přečtu i jejich čísla."},
	{"x": 5630.0, "at": Vector3(0.0, 2.42, -4.4), "letters": "FGWQX.", "title": "Slabikář – poslední list",
		"example": "Q, W a X skoro nepoužíváme. GRAF FOTO FAX.", "kind": "machine",
		"line": "Kája: Poslední list, na automatu na seno. Někdo se tu o přestávce šprtal… F, G, W, Q, X. Hotovo."},
]
const DONE_LINE := "Kája: Tak. Umím jejich kroužkopis. Teď si přečtu všechno, co tady kde napsali."
const PAPER := Color("efe6cc")
const INK := Color("2a2a3a")

var story: Part4Story
var _props: Array[Node3D] = []
var _mats: Array[StandardMaterial3D] = []
var _t := 0.0
var _panel: Control

static func pages_found() -> int:
	var n := 0
	for p in PAGES:
		var all := true
		for ch in String(p.letters):
			if not AlienScript.learned.contains(ch):
				all = false
		if all:
			n += 1
	return n

static func page_done(i: int) -> bool:
	for ch in String(PAGES[i].letters):
		if not AlienScript.learned.contains(ch):
			return false
	return true

func setup(s: Part4Story) -> void:
	story = s
	name = "AlienPrimer"
	for i in PAGES.size():
		var p: Dictionary = PAGES[i]
		var node := Node3D.new()
		node.name = "Page%d" % i
		node.position = Vector3(float(p.x), 0.0, 0.0) + (p.at as Vector3)
		add_child(node)
		_build_prop(node, String(p.kind), i)
		_props.append(node)
		node.visible = not page_done(i)
	for a in OS.get_cmdline_user_args():      # dev shots: --primer-pick=N picks the first N pages a second in (the page panel, the signs half read)
		if a.begins_with("--primer-pick="):
			_dev_pick.call_deferred(int(a.trim_prefix("--primer-pick=")))

func _dev_pick(n: int) -> void:
	await get_tree().create_timer(1.0).timeout
	for i in n:
		pick(i)

# After a load: hide the pages that are already learned and drop their prompts.
func sync(level: Level) -> void:
	for i in PAGES.size():
		if page_done(i):
			_props[i].visible = false
			level.remove_interactable("p4_page%d" % i)

func add_interactables(level: Level) -> void:
	for i in PAGES.size():
		if not page_done(i):
			level.add_interactable("p4_page%d" % i, Part2.world_x(float(PAGES[i].x)), 0.0, 1.5, "Sebrat list slabikáře" if i > 0 else "Prohlédnout bednu")

func _paper(parent: Node3D, pos: Vector3, rot: Vector3, size := Vector2(0.42, 0.56)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size.x, size.y, 0.008)
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = PAPER
	m.emission_enabled = true
	m.emission = Color(1.0, 0.92, 0.6)
	m.emission_energy_multiplier = 0.3
	mi.material_override = m
	_mats.append(m)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	for r in 4:      # printed lines: a big letter and the crew's glyph beside it
		var line := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(size.x * (0.6 if r % 2 else 0.75), 0.018, 0.002)
		line.mesh = lb
		var lm := StandardMaterial3D.new()
		lm.albedo_color = INK if r != 1 else Color("b0302a")
		line.material_override = lm
		line.position = Vector3(0.0, size.y * (0.28 - r * 0.17), 0.006)
		mi.add_child(line)
	return mi

func _box(parent: Node3D, pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi

func _label(parent: Node3D, text: String, pos: Vector3, px := 0.0028, col := INK, alien := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 32
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.shaded = false
	l.double_sided = false
	parent.add_child(l)
	if alien:
		AlienScript.apply(l)
	return l

func _build_prop(node: Node3D, kind: String, i: int) -> void:
	match kind:
		"book":      # an open primer propped up on a crate of loot from the village school, loose pages round it
			_box(node, Vector3(0.0, -0.47, 0.0), Vector3(1.3, 0.9, 1.0), Color("5c6778"))
			_box(node, Vector3(0.0, -0.45, 0.505), Vector3(1.1, 0.42, 0.02), Color("1a1220"))
			_label(node, "ZEMĚ – ŠKOLA\n1 KS", Vector3(0.0, -0.45, 0.52), 0.004, Color("f4efe0"), true)
			var book := Node3D.new()      # leaning back towards the camera
			book.position = Vector3(0.0, 0.2, 0.05)
			book.rotation.x = -0.45
			node.add_child(book)
			_box(book, Vector3(0.0, 0.0, -0.02), Vector3(0.9, 0.62, 0.03), Color("b0302a"))      # the red cover
			_paper(book, Vector3(-0.21, 0.0, 0.0), Vector3(0.0, 0.12, 0.0), Vector2(0.41, 0.56))
			_paper(book, Vector3(0.21, 0.0, 0.0), Vector3(0.0, -0.12, 0.0), Vector2(0.41, 0.56))
			_box(node, Vector3(0.0, -0.05, -0.2), Vector3(0.1, 0.4, 0.1), Color("3a3a4d"))      # what props it up
			for j in 3:      # torn-out pages on the deck by the crate
				_paper(node, Vector3(-0.9 + j * 0.85, -0.915, 0.7 - (j % 2) * 0.3), Vector3(-PI * 0.5, 0.0, 0.5 + j * 0.9), Vector2(0.3, 0.4))
		"pinned":      # pinned to the crew's notice board with a red pin
			_paper(node, Vector3.ZERO, Vector3(0.0, 0.0, -0.06))
			_box(node, Vector3(0.0, 0.25, 0.02), Vector3(0.05, 0.05, 0.04), Color("d03a2a"))
		"specimen":      # in a glass case on a stand, with a specimen tag
			_box(node, Vector3(0.0, -0.7, 0.0), Vector3(0.5, 1.3, 0.5), Part4Build.DARK)
			_paper(node, Vector3(0.0, 0.25, 0.0), Vector3(-0.35, 0.0, 0.0))
			var glass := _box(node, Vector3(0.0, 0.3, 0.0), Vector3(0.6, 0.75, 0.5), Color(0.6, 1.0, 0.95, 0.18))
			(glass.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_label(node, "VZOREK Č. 12\nZEMSKÝ SPIS", Vector3(0.0, 0.85, 0.2), 0.0026, Part4Build.TEAL, true)
		"crate":      # on a crate by the milk cans, with tally marks chalked on it
			_box(node, Vector3(0.0, -0.47, 0.0), Vector3(0.9, 0.9, 0.7), Color("6a5a44"))
			_label(node, "SČÍTÁNÍ KRAV\n||||| ||||| |||", Vector3(0.0, -0.45, 0.36), 0.0034, Color("f4efe0"), true)
			_paper(node, Vector3(0.0, 0.15, 0.05), Vector3(-0.6, 0.0, 0.15))
			_box(node, Vector3(0.0, 0.05, -0.12), Vector3(0.08, 0.2, 0.08), Color("3a3a4d"))
		"machine":      # on top of the hay vending machine in the crew's break corner, leaning on a mug
			_paper(node, Vector3(0.1, 0.2, 0.1), Vector3(-0.55, 0.0, -0.12), Vector2(0.4, 0.52))
			var mug := _box(node, Vector3(-0.35, 0.1, 0.0), Vector3(0.16, 0.2, 0.16), Color("e4eef4"))
			mug.name = "Mug"
	var glow := OmniLight3D.new()      # a warm light on the paper so it reads in the dark ship
	glow.light_color = Color(1.0, 0.9, 0.6)
	glow.light_energy = 0.9
	glow.omni_range = 2.2
	glow.position = Vector3(0.0, 0.5, 0.6)
	node.add_child(glow)

func _process(delta: float) -> void:
	_t += delta
	var e := 0.25 + (sin(_t * 3.0) * 0.5 + 0.5) * 0.9      # the paper pulses gently: something to pick up
	for m in _mats:
		m.emission_energy_multiplier = e

# Part4Story hands over the [E] of "p4_page<i>".
func pick(i: int) -> void:
	if i < 0 or i >= PAGES.size() or page_done(i):
		return
	var p: Dictionary = PAGES[i]
	story.level.remove_interactable("p4_page%d" % i)
	_props[i].visible = false
	Sfx.play("reload", -8.0, 1.6)
	var first := AlienScript.learned == ""
	AlienScript.learn(String(p.letters))
	_flash_signs()
	var n := pages_found()
	_show_page(p, n)
	if first and i > 0:      # the quest can start at any page (a chapter that begins further in the ship)
		Game.say("Kája: List ze slabikáře z naší školy! Vedle každého písmena mají svůj klikyhák. Oni se z toho učí česky.", 4.2)
	else:
		Game.say(String(p.line), 4.2)
	if n >= PAGES.size():
		await get_tree().create_timer(4.6).timeout
		Game.say(DONE_LINE, 3.6)
		story.hud.show_hint("Slabikář je celý: všechny nápisy lodi se teď dají číst.", 6.0)
		var pl := Game.player as Player
		if pl:
			pl.heal(25)
	elif first:
		story.hud.show_hint("Vedlejší úkol Slabikář: po lodi jsou vytrhané listy. Každý naučí pár písmen – ta se pak na nápisech ukážou česky.", 8.0)

# The signs in view light up for a moment when they change.
func _flash_signs() -> void:
	var cam := get_viewport().get_camera_3d()
	for l in AlienScript.labels():
		if cam != null and absf(l.global_position.x - cam.global_position.x) > 30.0:
			continue
		var c := l.modulate
		var tw := l.create_tween()
		tw.tween_property(l, "modulate", Color(1.0, 0.95, 0.6, c.a), 0.25)
		tw.tween_property(l, "modulate", c, 0.9)

# The page on screen for a few seconds: each letter with the crew's glyph next to it, the primer's example line.
func _show_page(p: Dictionary, n: int) -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.94, 0.9, 0.78, 0.97)
	sb.border_color = Color("b0302a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -500.0
	panel.offset_right = -30.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -190.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_ui_label("%s   (%d/%d)" % [p.title, n, PAGES.size()], 26, Color("b0302a")))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for ch in String(p.letters):
		if ch == "." or ch == "#":
			continue
		var cell := VBoxContainer.new()
		cell.custom_minimum_size.x = 62.0
		cell.add_child(_ui_label(ch + ch.to_lower(), 30, INK))
		var g := _ui_label(ch, 56, Color("1d5f74"))
		g.add_theme_font_override("font", AlienScript.font())
		cell.add_child(g)
		grid.add_child(cell)
	if String(p.letters).contains("#"):      # the digits: a row of numbers over the crew's tally numerals
		box.add_child(_ui_label("0  1  2  3  4  5  6  7  8  9", 26, INK, false))
		var dg := _ui_label("0  1  2  3  4  5  6  7  8  9", 36, Color("1d5f74"), false)
		dg.add_theme_font_override("font", AlienScript.font())
		box.add_child(dg)
	box.add_child(_ui_label(String(p.example), 22, INK))
	var foot := "Celá abeceda! Všechny nápisy lodi se čtou česky." if n >= PAGES.size() else "Tato písmena se teď na nápisech lodi čtou česky."
	box.add_child(_ui_label(foot, 18, Color("5a5040")))
	story.hud.add_child(panel)
	_panel = panel
	_keep_on_screen.call_deferred(panel)
	panel.modulate.a = 0.0
	var tw := panel.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.3)
	tw.tween_interval(6.5)
	tw.tween_property(panel, "modulate:a", 0.0, 0.8)
	tw.tween_callback(panel.queue_free)

# The panel grows with its content; at 1920 wide it ran off the right edge. Once laid out, its left offset is set from its real width.
func _keep_on_screen(panel: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	var w := maxf(panel.get_combined_minimum_size().x, panel.size.x)
	panel.offset_right = -30.0      # anchored to the right edge (the HUD is scaled: pixel positions do not hold)
	panel.offset_left = -30.0 - w

func _ui_label(text: String, size: int, col: Color, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if size >= 30 else HORIZONTAL_ALIGNMENT_LEFT
	return l

# Dev: `-- --skipintro --primertest`: part 4 from the corridor; walks to every page (teleport), picks it up, checks the letters, a sign that turns
# readable, the HUD counter, and that the save keeps the letters. Prints PRIMERTEST OK / FAIL and quits.
static func dev_test(main: Node) -> void:
	var tree := main.get_tree()
	var fails: Array[String] = []
	await tree.create_timer(0.5).timeout
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.begin_part2()
	main.begin_part4("chodba")
	await tree.create_timer(0.5).timeout
	var p4: Part4Story = main.part4
	var pr := p4.primer
	var pl: Player = main.player
	pl.god = true
	main.spawner.active = false
	main.director.set_physics_process(false)      # no fights: this is about the pages
	if AlienScript.learned != "":
		fails.append("letters known before the quest: %s" % AlienScript.learned)
	var probe := Label3D.new()      # a sign the hero cannot read yet
	probe.text = "MLÉKO – ZÁSOBA 80"
	probe.font_size = 32
	p4.world.add_child(probe)
	AlienScript.apply(probe)
	if probe.text == "MLÉKO – ZÁSOBA 80" or probe.text.unicode_at(0) < 0xE000:
		fails.append("an unlearned sign is not in the script: %s" % probe.text.c_escape())
	AlienScript.learned = "FGWQX."      # the last page alone (pages come in any order) must not unlock everything (Codex review)
	if AlienScript.knows_all():
		fails.append("the last page alone unlocks the whole script")
	AlienScript.learned = ""
	if AlienScript.encode("||| 80").begins_with("|||") == false:
		fails.append("a sign without a glyph in the script (|) was turned into a private-use character")
	for i in PAGES.size():
		pl.global_position = Vector3(Part2.world_x(float(PAGES[i].x)), 0.05, 0.0)
		pl.velocity = Vector3.ZERO
		await tree.create_timer(0.3).timeout
		var near: Dictionary = main.level.nearest_interactable()
		if String(near.get("id", "")) != "p4_page%d" % i:
			fails.append("page %d: nearest prompt is %s" % [i, near.get("id", "-")])
			continue
		p4.interact(near)
		await tree.create_timer(0.2).timeout
		if not page_done(i) or pages_found() != i + 1:
			fails.append("page %d not learned (learned %s, found %d)" % [i, AlienScript.learned, pages_found()])
		if pr._props[i].visible:
			fails.append("page %d prop still visible" % i)
		if i == 0:
			if probe.text.begins_with("ML") == false or probe.text.find("ZÁSOBA") >= 0:
				fails.append("after page 1 the sign should be half read (M, L known, Z not): %s" % probe.text.c_escape())
			main.call("_save_collect_run")
			if String(Save.run.get("alien", "")) != AlienScript.learned:
				fails.append("the save does not keep the letters (%s)" % Save.run.get("alien", "-"))
		if not main.hud._stats_label.text.contains("SLABIKÁŘ %d/%d" % [i + 1, PAGES.size()]):
			fails.append("HUD counter after page %d: %s" % [i, main.hud._stats_label.text.c_escape()])
	if not AlienScript.knows_all():
		fails.append("the alphabet is not complete: %s" % AlienScript.learned)
	if probe.text != "MLÉKO – ZÁSOBA 80":
		fails.append("the sign is not plain Czech at the end: %s" % probe.text.c_escape())
	AlienScript.forget()
	if probe.text == "MLÉKO – ZÁSOBA 80":
		fails.append("forget() did not put the script back")
	if fails.is_empty():
		print("PRIMERTEST OK")
	else:
		for f in fails:
			print("PRIMERTEST FAIL: ", f)
	tree.quit(0 if fails.is_empty() else 1)
