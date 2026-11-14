class_name MallDress
extends RefCounted
# The furnishing of the rooms of MallInterior: goods, shelves, counters, screens, machines, litter. Plain kit boxes/cylinders and the existing models; the
# lane (|z - CZ| < 2.4) stays free so the hero and the aliens can move, everything stands behind it (z < CZ - 2.4) or at the very front edge (z > CZ + 4).
# The density target is that of part 1 (docs/PLAN_obchodak_interier.md, point 5): no bare floor, no bare wall.

const CZ := MallInterior.CZ
const BACK := MallInterior.CZ - MallInterior.HALF_D      # z of the back wall's face
const PALETTE := [Color("c8402f"), Color("e0b23a"), Color("4f8a4b"), Color("3f6fa6"), Color("e6dcc0"), Color("b0623a"), Color("d98ab0"), Color("7a5a9a")]
const SHELF_METAL := Color("9aa3a9")
const SHELF_DARK := Color("5d666d")

static func dress(id: String, idx: int, k: Part2Kit, ak: Part2Kit, mi: MallInterior, lights: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984 + idx * 77
	var x0 := MallInterior.room_x0(idx)
	var x1 := MallInterior.room_x1(idx)
	match id:
		"hall":
			_hall(k, ak, mi, rng, x0, x1)
		"elektro":
			_elektro(k, ak, mi, rng, x0, x1)
		"machine":
			_machine(k, ak, mi, rng, x0, x1)
	# the room's two real lights: a warm one over the lane, a cool one at the back
	var warm := Color("ffdca0") if id != "machine" else Color("9fd8ff")
	lights.append(k.light(Vector3((x0 + x1) * 0.5, 4.2, CZ + 1.0), warm, 1.6, 20.0))
	lights.append(k.light(Vector3((x0 + x1) * 0.5 + (x1 - x0) * 0.25, 3.8, BACK + 1.5), Color("ffe9c4") if id != "machine" else Color("ffb27a"), 1.1, 14.0))
	_litter(k, rng, x0 + 1.0, x1 - 1.0, 40 if id != "machine" else 26)
	_front_clutter(k, rng, x0, x1, id)

# What stands at the front edge and on the lane's floor so the lower third of the picture is never bare: a runner carpet, carton pyramids, planters, bins,
# queue posts, an A-board with the day's offer.
static func _front_clutter(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, id: String) -> void:
	if id != "machine":
		var cx := (x0 + x1) * 0.5
		k.box(Vector3(cx, 0.012, CZ + 0.4), Vector3(x1 - x0 - 5.0, 0.02, 2.6), Color("7a3a2e"))
		k.box(Vector3(cx, 0.014, CZ + 0.4), Vector3(x1 - x0 - 5.6, 0.02, 2.0), Color("94483a"))
	var x := x0 + 4.5
	var n := 0
	while x < x1 - 3.0:
		var pick := (n + rng.randi()) % 4
		if id == "machine" and pick == 0:
			pick = 3
		match pick:
			0:      # a pyramid of cartons with a price banner
				for r in 3:
					for c in 3 - r:
						k.box(Vector3(x + c * 0.62 + r * 0.31, 0.28 + r * 0.52, CZ + 4.3), Vector3(0.58, 0.5, 0.5), Color("b8955a") if (r + c) % 2 == 0 else Color("a8854c"))
				k.box(Vector3(x + 0.6, 1.9, CZ + 4.05), Vector3(1.5, 0.4, 0.04), Color("e0b23a"))
				_lbl(k, "AKCE", Vector3(x + 0.6, 1.9, CZ + 4.09), 70, 0.0055, Color("a02020"), Color("f0f0f0"))
			1:      # a planter with a plant
				k.box(Vector3(x, 0.28, CZ + 4.4), Vector3(1.1, 0.56, 0.6), CONCRETE_PLANTER)
				k.prop("plant", Vector3(x, 0.5, CZ + 4.4), 1.2, rng.randf_range(0, 360.0))
			2:      # queue posts with a belt
				for p in 2:
					k.cyl(Vector3(x + p * 1.6, 0.45, CZ + 4.3), 0.05, 0.9, DARK_STEEL, false)
					k.cyl(Vector3(x + p * 1.6, 0.04, CZ + 4.3), 0.2, 0.06, DARK_STEEL, false)
				k.box(Vector3(x + 0.8, 0.8, CZ + 4.3), Vector3(1.6, 0.06, 0.03), Color("c8402f"))
			3:      # a trolley with cartons and a bin
				k.prop("crate_small", Vector3(x, 0.0, CZ + 4.4), 0.9, rng.randf_range(-20.0, 20.0))
				k.prop("trash_bin", Vector3(x + 1.0, 0.0, CZ + 4.5), 0.9, 0.0)
		x += rng.randf_range(5.5, 8.0)
		n += 1

const CONCRETE_PLANTER := Color("8c8a84")

# ------------------------------------------------------------------ the hall + the self-service shop

static func _hall(k: Part2Kit, ak: Part2Kit, mi: MallInterior, rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	# the lobby: a glass door (the way out), a mat, a notice board, the big name over the left wall
	_lbl(k, "OBCHODNÍ DŮM LHOTA", Vector3(x0 + 0.4, 5.3, CZ - 0.0), 120, 0.006, Color("f0e4c0"), Color("402010"), Vector2(0, 0)).rotation_degrees.y = 90.0
	k.box(Vector3(x0 + 0.35, 2.0, CZ), Vector3(0.12, 4.0, 5.2), Color("5b7f86"), Color("8fb7be"), 0.35)      # the street door glass
	for z in [-2.6, 0.0, 2.6]:
		k.box(Vector3(x0 + 0.38, 2.0, CZ + z), Vector3(0.18, 4.1, 0.14), DARK_STEEL)
	k.box(Vector3(x0 + 0.38, 4.05, CZ), Vector3(0.18, 0.14, 5.4), DARK_STEEL)
	k.box(Vector3(x0 + 2.2, 0.03, CZ), Vector3(2.4, 0.05, 3.6), Color("4a3f36"))      # rubber mat
	_lbl(k, "VSTUP / VÝSTUP", Vector3(x0 + 0.45, 4.5, CZ), 64, 0.0055, Color("ffffff"), Color("202020")).rotation_degrees.y = 90.0
	# turnstile-like barriers and the baskets at the entrance (front edge)
	for i in 3:
		_basket_stack(k, x0 + 4.0 + i * 0.9, CZ + 5.4, 3 + i % 3)
	_cart(k, x0 + 7.5, CZ + 5.2)
	_cart(k, x0 + 9.0, CZ + 5.6)
	# SAMOOBSLUHA over the lane
	_hanging_sign(k, x0 + 8.0, "SAMOOBSLUHA", Color("c8402f"))
	# fridge counters along the back wall (the model + a long open freezer)
	var x := x0 + 3.0
	for i in 4:
		k.prop("fridge", Vector3(x + i * 1.4, 0.0, BACK + 0.8), 1.0, 0.0)
	_lbl(k, "MLÉKO · MÁSLO · SÝRY", Vector3(x + 2.2, 3.1, BACK + 0.12), 70, 0.0055, Color("1b3b5a"), Color("f0f0f0"), Vector2(5.4, 0.5))
	x += 7.4
	_wall_shelves(k, rng, x, x + 9.0, "KONZERVY · ČAJ · KÁVA")
	x += 9.5
	_wall_shelves(k, rng, x, x1 - 2.0, "CHLÉB · PEČIVO")
	# gondola shelves in the second row
	var gx := x0 + 10.0
	var names := ["KONZERVY", "SLADKOSTI", "MOUKA · CUKR", "NÁPOJE"]
	for i in 4:
		_gondola(k, rng, gx + i * 6.0, CZ - 4.4, 4.6, names[i])
	# pokladny at the right end, queue barriers, scales, the vegetable crates
	for i in 3:
		_checkout(k, ak, x1 - 8.0 + i * 2.6, CZ + 3.4, i + 1)
	for i in 5:
		k.prop("crate_small", Vector3(x0 + 11.0 + i * 1.5, 0.0, CZ + 5.6 + (i % 2) * 0.2), 0.9, rng.randf_range(-12.0, 12.0))
	_produce_stall(k, rng, x0 + 20.0, CZ + 4.6)
	# a toppled gondola and goods all over the lane edge: the aliens have been here
	_spilled_shelf(k, rng, x0 + 16.0, CZ - 1.6)
	k.prop("poster", Vector3(x0 + 2.6, 2.4, BACK + 0.08), 1.2, 0.0, false, false)
	k.prop("poster_cs", Vector3(x1 - 3.2, 2.5, BACK + 0.08), 1.2, 0.0, false, false)
	k.prop("trash_bin", Vector3(x0 + 3.0, 0.0, CZ + 4.8), 1.0, 0.0)
	k.prop("plant", Vector3(x0 + 2.0, 0.0, BACK + 1.0), 1.2, 0.0)
	_wall_clock(k, x0 + 12.0, 5.6)
	_wall_clock(k, x1 - 6.0, 5.6)

const DARK_STEEL := Color("3d444b")

# A plain Label3D (Part2Kit.label would run SignFit, which scales letters up with the depth: the stage is at z -400, so they would come out 45 times too big).
static func _lbl(k: Part2Kit, text: String, pos: Vector3, font_px := 96, px_size := 0.0035, color := Color(1, 1, 1), outline := Color(0.1, 0.05, 0.1), _board := Vector2.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = font_px
	l.pixel_size = px_size
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = 10
	l.shaded = false
	l.double_sided = false
	k.root.add_child(l)
	return l

# The department name on a plate high on the back wall (it used to hang over the lane, where the lamps and the camera crossed it).
static func _hanging_sign(k: Part2Kit, x: float, text: String, color: Color) -> void:
	var w := text.length() * 0.46 + 1.0
	k.box(Vector3(x, 4.95, BACK + 0.14), Vector3(w, 0.95, 0.12), color)
	k.box(Vector3(x, 4.95, BACK + 0.2), Vector3(w + 0.2, 1.05, 0.04), DARK_STEEL)
	_lbl(k, text, Vector3(x, 4.95, BACK + 0.24), 100, 0.0058, Color("ffffff"), Color("202020"))

static func _wall_clock(k: Part2Kit, x: float, y: float) -> void:
	k.cyl(Vector3(x, y, BACK + 0.12), 0.5, 0.08, Color("f0ead6"), false)
	k.box(Vector3(x, y + 0.14, BACK + 0.2), Vector3(0.05, 0.3, 0.03), Color("202020"))
	k.box(Vector3(x + 0.1, y, BACK + 0.2), Vector3(0.2, 0.05, 0.03), Color("202020"))

# A row of small goods on a shelf at (x0..x1, y, z): boxes and tins of mixed heights and colours (the packaging of the time: few, loud colours).
static func _goods_row(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, y: float, z: float, cap := 0.3) -> void:
	var x := x0 + 0.15
	var col: Color = PALETTE[rng.randi() % PALETTE.size()]
	while x < x1 - 0.15:
		var w := rng.randf_range(0.16, 0.34)
		var h := rng.randf_range(0.14, cap)
		if rng.randf() < 0.18:
			col = PALETTE[rng.randi() % PALETTE.size()]
		if rng.randf() < 0.4:
			k.cyl(Vector3(x + w * 0.5, y + h * 0.5, z), w * 0.5, h, col, false)
		else:
			k.box(Vector3(x + w * 0.5, y + h * 0.5, z), Vector3(w, h, rng.randf_range(0.2, 0.4)), col)
		x += w + rng.randf_range(0.01, 0.06)

# Free-standing shelving unit (gondola) along x, goods on the front side.
static func _gondola(k: Part2Kit, rng: RandomNumberGenerator, x: float, z: float, len: float, title: String) -> void:
	var cx := x + len * 0.5
	k.box(Vector3(cx, 0.12, z), Vector3(len, 0.24, 1.0), SHELF_DARK)
	for u in int(len / 1.15) + 1:
		k.box(Vector3(x + u * len / maxf(float(int(len / 1.15)), 1.0), 1.1, z - 0.4), Vector3(0.07, 2.2, 0.06), SHELF_METAL)
	k.box(Vector3(cx, 1.1, z - 0.42), Vector3(len, 2.1, 0.04), Color("b9b39f"))      # the back panel
	for lvl in 4:
		var y := 0.45 + lvl * 0.5
		k.box(Vector3(cx, y, z - 0.05), Vector3(len, 0.04, 0.85), SHELF_METAL)
		_goods_row(k, rng, x, x + len, y + 0.02, z - 0.1, 0.38 if lvl < 3 else 0.28)
	k.box(Vector3(cx, 2.35, z - 0.05), Vector3(len, 0.34, 0.1), Color("e0b23a"))
	_lbl(k, title, Vector3(cx, 2.35, z), 60, 0.005, Color("2a1a0a"), Color("e0b23a"), Vector2(len * 0.9, 0.3))

static func _wall_shelves(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, title: String) -> void:
	var cx := (x0 + x1) * 0.5
	for lvl in 4:
		var y := 0.55 + lvl * 0.62
		k.box(Vector3(cx, y, BACK + 0.4), Vector3(x1 - x0, 0.05, 0.7), SHELF_METAL)
		_goods_row(k, rng, x0, x1, y + 0.025, BACK + 0.45, 0.42)
	for u in int((x1 - x0) / 1.4) + 1:
		k.box(Vector3(x0 + u * 1.4, 1.5, BACK + 0.14), Vector3(0.08, 3.0, 0.08), SHELF_DARK)
	k.box(Vector3(cx, 3.1, BACK + 0.28), Vector3(x1 - x0, 0.45, 0.1), Color("3f6fa6"))
	_lbl(k, title, Vector3(cx, 3.1, BACK + 0.35), 70, 0.0055, Color("ffffff"), Color("1b2b3a"), Vector2(x1 - x0 - 0.4, 0.4))

static func _basket_stack(k: Part2Kit, x: float, z: float, n: int) -> void:
	for i in n:
		k.box(Vector3(x, 0.14 + i * 0.12, z), Vector3(0.5, 0.22, 0.36), Color("c8402f"))
		k.box(Vector3(x, 0.27 + i * 0.12, z), Vector3(0.52, 0.03, 0.38), Color("e8e0c6"))

static func _cart(k: Part2Kit, x: float, z: float) -> void:
	k.box(Vector3(x, 0.55, z), Vector3(0.9, 0.04, 0.5), SHELF_METAL)      # the basket floor
	for dx in [-0.45, 0.45]:
		k.box(Vector3(x + dx, 0.75, z), Vector3(0.04, 0.4, 0.5), SHELF_METAL)
	for dz in [-0.25, 0.25]:
		k.box(Vector3(x, 0.75, z + dz), Vector3(0.9, 0.4, 0.03), Color("a8b0b6"))
	k.box(Vector3(x - 0.5, 1.0, z), Vector3(0.05, 0.05, 0.55), DARK_STEEL)      # the handle
	for dx in [-0.35, 0.35]:
		for dz in [-0.2, 0.2]:
			k.cyl(Vector3(x + dx, 0.1, z + dz), 0.08, 0.05, DARK_STEEL, false)

static func _checkout(k: Part2Kit, ak: Part2Kit, x: float, z: float, n: int) -> void:
	k.box(Vector3(x, 0.45, z), Vector3(1.9, 0.9, 0.8), Color("8a6a44"))
	k.box(Vector3(x, 0.92, z), Vector3(1.95, 0.05, 0.85), Color("d8d2c0"))
	k.box(Vector3(x - 0.2, 1.08, z - 0.08), Vector3(0.9, 0.04, 0.5), DARK_STEEL)      # the belt
	k.box(Vector3(x + 0.7, 1.15, z), Vector3(0.45, 0.35, 0.4), Color("c9c4b0"))      # the till
	k.box(Vector3(x + 0.7, 1.32, z + 0.1), Vector3(0.3, 0.08, 0.2), Color("202428"))
	k.box(Vector3(x + 0.7, 2.2, z - 0.2), Vector3(0.1, 2.2, 0.1), DARK_STEEL)
	var lampc := Color("ff5a3a")
	k.box(Vector3(x + 0.7, 3.4, z - 0.2), Vector3(0.5, 0.45, 0.14), lampc, lampc, 1.2)
	_lbl(k, "%d" % n, Vector3(x + 0.7, 3.4, z - 0.1), 80, 0.006, Color("ffffff"), Color("401010"))
	k.box(Vector3(x - 1.3, 0.35, z - 0.9), Vector3(0.5, 0.7, 0.5), Color("e0b23a"))      # a bin

static func _produce_stall(k: Part2Kit, rng: RandomNumberGenerator, x: float, z: float) -> void:
	for i in 3:
		var bx := x + i * 1.5
		k.box(Vector3(bx, 0.32, z), Vector3(1.3, 0.64, 0.8), Color("a47c4a"))
		k.box(Vector3(bx, 0.66, z), Vector3(1.2, 0.04, 0.7), Color("5d3f20"))
		for j in 9:
			var col: Color = [Color("c8402f"), Color("e0902a"), Color("6ca24a"), Color("d8c24a")][(i + j) % 4]
			k.cyl(Vector3(bx - 0.5 + (j % 5) * 0.25, 0.78, z - 0.15 + (j / 5) * 0.3), 0.11, 0.2, col, false)
	_lbl(k, "OVOCE · ZELENINA", Vector3(x + 1.5, 1.7, z - 0.35), 70, 0.0055, Color("1b4a1b"), Color("f0f0d0"), Vector2(4.0, 0.45))
	k.box(Vector3(x + 1.5, 1.2, z - 0.4), Vector3(0.05, 1.4, 0.05), DARK_STEEL)

static func _spilled_shelf(k: Part2Kit, rng: RandomNumberGenerator, x: float, z: float) -> void:
	# a gondola lying on its back (the unit rotated 90° about x would be a rigid prop: here simply the shelf pieces strewn flat)
	for i in 4:
		k.box(Vector3(x + i * 0.2, 0.08 + i * 0.01, z + i * 0.35 - 0.5), Vector3(3.8, 0.05, 0.7), SHELF_METAL)
	for i in 22:
		var col: Color = PALETTE[rng.randi() % PALETTE.size()]
		k.box(Vector3(x + rng.randf_range(-2.5, 3.5), 0.1, z + rng.randf_range(-1.4, 1.2)), Vector3(rng.randf_range(0.15, 0.3), 0.18, rng.randf_range(0.18, 0.3)), col)

static func _litter(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, count: int) -> void:
	for i in count:
		var x := rng.randf_range(x0, x1)
		var z := CZ + rng.randf_range(-5.2, 5.6)
		match rng.randi() % 4:
			0:      # paper
				k.box(Vector3(x, 0.03, z), Vector3(rng.randf_range(0.2, 0.45), 0.012, rng.randf_range(0.15, 0.3)), Color("eee8d6"))
			1:      # a flattened carton
				k.box(Vector3(x, 0.04, z), Vector3(rng.randf_range(0.4, 0.8), 0.07, rng.randf_range(0.3, 0.5)), Color("a47c4a"))
			2:      # a dropped tin
				k.cyl(Vector3(x, 0.06, z), 0.06, 0.11, PALETTE[rng.randi() % PALETTE.size()], rng.randf() < 0.5)
			3:      # a puddle of alien slime
				k.cyl(Vector3(x, 0.015, z), rng.randf_range(0.25, 0.55), 0.012, Color("6b3f8f"), false)

# ------------------------------------------------------------------ electronics and toys

static func _elektro(k: Part2Kit, ak: Part2Kit, mi: MallInterior, rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	_hanging_sign(k, x0 + 5.0, "ELEKTRO", Color("3f6fa6"))
	_hanging_sign(k, x0 + 24.0, "HRAČKY", Color("e0902a"))
	# the TV wall: stacked sets (the old CRT model on stands) with flickering test-card screens
	for i in 5:
		var tx := x0 + 3.0 + i * 2.4
		for row in 3:
			var y := 0.0 if row == 0 else 0.9 + row * 0.75
			if row == 0:
				k.prop("tvstand", Vector3(tx, 0.0, BACK + 0.9), 1.0, 0.0)
			k.box(Vector3(tx, 1.0 + row * 0.8, BACK + 0.55), Vector3(1.0, 0.7, 0.6), Color("5d4a3a") if (i + row) % 2 == 0 else Color("3b3f45"))
			_screen(k, mi, tx, 1.0 + row * 0.8, BACK + 0.88, 0.8, 0.52, (i + row) % 3)
	_lbl(k, "TESLA · PHILIPS · OTA", Vector3(x0 + 9.0, 3.9, BACK + 0.15), 80, 0.006, Color("ffffff"), Color("102030"), Vector2(8.0, 0.55))
	# hi-fi and radios on shelves further right
	var rx := x0 + 16.0
	for lvl in 3:
		var y := 0.55 + lvl * 0.7
		k.box(Vector3(rx + 3.0, y, BACK + 0.45), Vector3(6.4, 0.05, 0.7), SHELF_METAL)
		for j in 6:
			var kind: int = (j + lvl) % 3
			if kind == 0:
				k.prop("radio", Vector3(rx + 0.7 + j * 1.0, y + 0.03, BACK + 0.45), 0.8, rng.randf_range(-6.0, 6.0), false)
			elif kind == 1:
				k.prop("boombox", Vector3(rx + 0.7 + j * 1.0, y + 0.03, BACK + 0.45), 0.7, 0.0, false)
			else:
				k.box(Vector3(rx + 0.7 + j * 1.0, y + 0.22, BACK + 0.45), Vector3(0.7, 0.4, 0.45), Color("2b3036"))
				k.cyl(Vector3(rx + 0.55 + j * 1.0, y + 0.22, BACK + 0.72), 0.12, 0.05, Color("c0c4c8"), false)
	_lbl(k, "MAGNETOFONY · RÁDIA", Vector3(rx + 3.0, 3.1, BACK + 0.15), 70, 0.0055, Color("ffffff"), Color("102030"), Vector2(6.0, 0.4))
	# the toy department: shelves of tin cars, dolls, building blocks, a big teddy
	var tx0 := x0 + 26.0
	for lvl in 4:
		var y := 0.4 + lvl * 0.7
		k.box(Vector3(tx0 + 4.0, y, BACK + 0.4), Vector3(8.4, 0.05, 0.7), Color("d8c9a0"))
		for j in 12:
			_toy(k, rng, tx0 + 0.5 + j * 0.68, y + 0.03, BACK + 0.45)
	_lbl(k, "HRAČKY · PANENKY · STAVEBNICE", Vector3(tx0 + 4.0, 3.6, BACK + 0.15), 70, 0.0055, Color("3a1a00"), Color("e0b23a"), Vector2(8.0, 0.45))
	# second row: table displays (a model railway, a doll house)
	_gondola_toys(k, rng, x0 + 8.0, CZ - 4.3, 4.4, "AUTA · VLAČKY")
	_gondola_toys(k, rng, x0 + 14.0, CZ - 4.3, 4.4, "PLYŠOVÍ MEDVÍDCI")
	_gondola_toys(k, rng, x0 + 28.0, CZ - 4.3, 4.4, "STAVEBNICE")
	# TV island at the front edge, a counter with a till and a few broken sets (the aliens)
	for i in 3:
		k.prop("crt", Vector3(x0 + 4.0 + i * 1.5, 0.0, CZ + 5.4), 1.0, rng.randf_range(-10.0, 10.0))
	k.box(Vector3(x0 + 20.0, 0.5, CZ + 5.0), Vector3(3.2, 1.0, 0.9), Color("8a6a44"))
	k.box(Vector3(x0 + 20.0, 1.03, CZ + 5.0), Vector3(3.3, 0.06, 0.95), Color("d8d2c0"))
	k.prop("radio", Vector3(x0 + 19.4, 1.06, CZ + 5.0), 0.8, 0.0, false)
	k.prop("boombox", Vector3(x0 + 20.8, 1.06, CZ + 5.0), 0.7, 15.0, false)
	for i in 4:
		k.prop("crate_small", Vector3(x1 - 5.0 + i * 1.2, 0.0, CZ + 5.5), 0.9, rng.randf_range(-15.0, 15.0))
	k.prop("poster", Vector3(x0 + 2.0, 2.4, BACK + 0.08), 1.2, 0.0, false, false)
	k.prop("poster_misha", Vector3(x1 - 2.5, 2.4, BACK + 0.08), 1.2, 0.0, false, false)
	k.prop("plant", Vector3(x1 - 1.8, 0.0, BACK + 1.0), 1.3, 0.0)
	k.prop("floorlamp", Vector3(x0 + 2.0, 0.0, BACK + 1.2), 1.0, 0.0)
	_wall_clock(k, x0 + 14.0, 5.6)
	k.prop("phonebooth", Vector3(x1 - 3.5, 0.0, CZ + 5.4), 1.0, 0.0)

static func _screen(k: Part2Kit, mi: MallInterior, x: float, y: float, z: float, w: float, h: float, variant: int) -> void:
	var cols := [Color("5fa8d8"), Color("a8c8a0"), Color("d8c878")]
	k.box(Vector3(x, y, z), Vector3(w, h, 0.04), cols[variant], cols[variant], 1.4)
	# the test card bars
	for j in 5:
		k.box(Vector3(x - w * 0.4 + j * w * 0.2, y + h * 0.12, z + 0.025), Vector3(w * 0.18, h * 0.6, 0.01), [Color("e8e8e8"), Color("e0d048"), Color("48c8d8"), Color("58c058"), Color("c858c8")][j], Color.BLACK, 0.0)

static func _toy(k: Part2Kit, rng: RandomNumberGenerator, x: float, y: float, z: float) -> void:
	var col: Color = PALETTE[rng.randi() % PALETTE.size()]
	match rng.randi() % 4:
		0:      # a tin car
			k.box(Vector3(x, y + 0.1, z), Vector3(0.45, 0.14, 0.24), col)
			k.box(Vector3(x - 0.02, y + 0.22, z), Vector3(0.24, 0.12, 0.2), col.lightened(0.2))
			for dx in [-0.15, 0.15]:
				k.cyl(Vector3(x + dx, y + 0.04, z + 0.12), 0.05, 0.03, DARK_STEEL, false)
		1:      # a doll
			k.cyl(Vector3(x, y + 0.2, z), 0.1, 0.4, col, false)
			k.box(Vector3(x, y + 0.5, z), Vector3(0.16, 0.16, 0.16), Color("f0c8a0"))
		2:      # blocks
			for j in 3:
				k.box(Vector3(x - 0.15 + j * 0.15, y + 0.07 + (j % 2) * 0.14, z), Vector3(0.14, 0.14, 0.14), PALETTE[(j + rng.randi()) % PALETTE.size()])
		3:      # a teddy
			k.box(Vector3(x, y + 0.18, z), Vector3(0.3, 0.32, 0.22), Color("b0803a"))
			k.box(Vector3(x, y + 0.42, z), Vector3(0.22, 0.2, 0.2), Color("b0803a"))
			for dx in [-0.1, 0.1]:
				k.box(Vector3(x + dx, y + 0.55, z), Vector3(0.07, 0.07, 0.07), Color("8a5a2a"))

static func _gondola_toys(k: Part2Kit, rng: RandomNumberGenerator, x: float, z: float, len: float, title: String) -> void:
	k.box(Vector3(x + len * 0.5, 0.12, z), Vector3(len, 0.24, 1.0), SHELF_DARK)
	for lvl in 3:
		var y := 0.5 + lvl * 0.55
		k.box(Vector3(x + len * 0.5, y, z), Vector3(len, 0.04, 0.85), Color("d8c9a0"))
		for j in int(len / 0.7):
			_toy(k, rng, x + 0.4 + j * 0.7, y + 0.02, z - 0.05)
	for u in 3:
		k.box(Vector3(x + u * len * 0.5, 1.0, z - 0.4), Vector3(0.07, 2.0, 0.06), SHELF_METAL)
	k.box(Vector3(x + len * 0.5, 2.2, z), Vector3(len, 0.34, 0.1), Color("e0902a"))
	_lbl(k, title, Vector3(x + len * 0.5, 2.2, z + 0.06), 60, 0.005, Color("2a1a0a"), Color("e0902a"), Vector2(len * 0.9, 0.3))

# ------------------------------------------------------------------ the plant room

static func _machine(k: Part2Kit, ak: Part2Kit, mi: MallInterior, rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	_lbl(k, "STROJOVNA – NEVSTUPOVAT", Vector3(x0 + 4.0, 5.2, BACK + 0.15), 90, 0.006, Color("1a1a1a"), Color("f0c020"), Vector2(8.0, 0.7))
	# the air handling units along the back wall, each with a spinning fan on its front face
	for i in 3:
		var ux := x0 + 5.0 + i * 8.5
		k.box(Vector3(ux, 1.4, BACK + 1.4), Vector3(5.6, 2.8, 2.2), Color("8d99a3"))
		k.box(Vector3(ux, 2.9, BACK + 1.4), Vector3(5.7, 0.14, 2.3), DARK_STEEL)
		for s in 6:
			k.box(Vector3(ux - 2.4 + s * 0.95, 1.4, BACK + 2.53), Vector3(0.72, 1.7, 0.04), DARK_STEEL)
		var pivot := Node3D.new()
		pivot.position = Vector3(ux, 1.4, BACK + 2.6)
		pivot.rotation_degrees.x = 90.0
		ak.root.add_child(pivot)
		var spin := Node3D.new()
		pivot.add_child(spin)
		var sk := Part2Kit.new(spin)
		sk.cyl(Vector3.ZERO, 0.8, 0.06, Color("c0c6cc"), false)
		for b in 4:
			var blade := sk.box(Vector3(cos(b * PI * 0.5) * 0.4, 0.0, sin(b * PI * 0.5) * 0.4), Vector3(0.7, 0.04, 0.22), DARK_STEEL)
			blade.rotation.y = -b * PI * 0.5
		mi.add_anim(spin, "spin", 4.0 + i)
		k.box(Vector3(ux, 3.4, BACK + 1.4), Vector3(0.9, 0.6, 0.9), MallInterior.STEEL)      # the duct up
		k.box(Vector3(ux, 5.2, BACK + 0.9), Vector3(0.9, 3.8, 0.9), MallInterior.STEEL)
	# pipe runs on brackets: three horizontal lines along the back wall, vertical drops, valve wheels
	for r in 3:
		var y := 4.4 + r * 0.7
		var pc: Color = [Color("c0392b"), Color("2f7fc0"), Color("d0a020")][r]
		k.cyl(Vector3((x0 + x1) * 0.5, y, BACK + 0.35), 0.16, x1 - x0 - 1.0, pc, true)
		for b in int((x1 - x0) / 3.5):
			k.box(Vector3(x0 + 1.5 + b * 3.5, y - 0.2, BACK + 0.3), Vector3(0.1, 0.4, 0.2), DARK_STEEL)
	for d in 5:
		var dx := x0 + 3.0 + d * 7.0
		k.cyl(Vector3(dx, 2.4, BACK + 0.4), 0.14, 4.0, Color("2f7fc0") if d % 2 == 0 else Color("c0392b"), false)
		k.cyl(Vector3(dx, 1.6, BACK + 0.55), 0.22, 0.06, Color("d03030"), false)
	# the boiler: a tall tank with domes, gauges (glowing), a ladder
	var bx := x0 + 31.0
	k.cyl(Vector3(bx, 2.3, BACK + 2.6), 1.5, 4.4, Color("7a8a94"), false)
	k.cyl(Vector3(bx, 4.7, BACK + 2.6), 1.2, 0.5, Color("6a7a84"), false)
	for r in 4:
		k.cyl(Vector3(bx, 0.9 + r * 1.0, BACK + 2.6), 1.56, 0.08, DARK_STEEL, false)
	for g in 3:
		k.cyl(Vector3(bx - 0.8 + g * 0.8, 2.6, BACK + 4.1), 0.2, 0.05, Color("fff0c0"), false, Color("ffd060"), 1.0)
	for l in 8:
		k.box(Vector3(bx + 1.7, 0.4 + l * 0.5, BACK + 2.6), Vector3(0.04, 0.04, 0.6), DARK_STEEL)
	k.box(Vector3(bx + 1.5, 2.2, BACK + 2.2), Vector3(0.05, 4.4, 0.05), DARK_STEEL)
	k.box(Vector3(bx + 1.5, 2.2, BACK + 3.0), Vector3(0.05, 4.4, 0.05), DARK_STEEL)
	# the switchboard: grey cabinets with warning stripes and a hot-spot lamp
	for i in 4:
		k.box(Vector3(x0 + 2.2 + i * 1.1, 1.1, CZ + 5.6), Vector3(1.0, 2.2, 0.6), Color("9aa3a9"))
		k.box(Vector3(x0 + 2.2 + i * 1.1, 1.8, CZ + 5.28), Vector3(0.6, 0.3, 0.02), Color("201a14"))
		for j in 3:
			k.box(Vector3(x0 + 1.95 + i * 1.1 + j * 0.25, 1.2, CZ + 5.28), Vector3(0.06, 0.06, 0.02), [Color("40ff60"), Color("ff4030"), Color("ffc030")][j], [Color("40ff60"), Color("ff4030"), Color("ffc030")][j], 1.2)
	k.prop("workbench", Vector3(x0 + 13.0, 0.0, CZ + 5.3), 1.0, 0.0)
	k.prop("waste_container", Vector3(x0 + 18.0, 0.0, CZ + 5.5), 1.0, 0.0)
	k.prop("forklift", Vector3(x0 + 25.0, 0.0, CZ + 4.8), 1.0, 180.0)
	for i in 4:
		k.prop("barrel", Vector3(x0 + 36.0 + (i % 2) * 0.9, 0.0, CZ + 4.8 - (i / 2) * 0.9), 1.0, rng.randf_range(0, 90.0))
	for i in 3:
		k.prop("crate", Vector3(x0 + 8.0 + i * 1.3, 0.0, CZ + 5.5), 0.9, rng.randf_range(-12.0, 12.0))
	# the broadcast room: a booth at the right end with the radio exchange (the goal of the mission)
	var px := x1 - 3.0
	k.box(Vector3(px, 1.5, BACK + 2.6), Vector3(5.0, 3.0, 4.2), Color("c9c4b0"))
	k.box(Vector3(px, 3.1, BACK + 2.6), Vector3(5.3, 0.2, 4.5), DARK_STEEL)
	for gx in 5:      # the glass front: a steel frame with mullions, the exchange stays visible through it
		k.box(Vector3(px - 2.3 + gx * 1.15, 1.7, BACK + 4.72), Vector3(0.08, 2.2, 0.08), DARK_STEEL)
	k.box(Vector3(px, 2.82, BACK + 4.72), Vector3(4.7, 0.1, 0.1), DARK_STEEL)
	k.box(Vector3(px, 0.62, BACK + 4.72), Vector3(4.7, 0.08, 0.1), DARK_STEEL)
	_lbl(k, "ROZHLASOVÁ ÚSTŘEDNA", Vector3(px, 3.5, BACK + 4.8), 70, 0.0055, Color("ffffff"), Color("201010"), Vector2(4.8, 0.45))
	k.box(Vector3(px, 0.9, BACK + 3.4), Vector3(2.4, 0.9, 0.9), Color("5d4a3a"))
	k.prop("radio", Vector3(px - 0.6, 1.35, BACK + 3.4), 1.0, 0.0, false)
	k.box(Vector3(px + 0.5, 1.5, BACK + 3.4), Vector3(0.5, 0.3, 0.4), Color("202428"))
	k.cyl(Vector3(px + 0.5, 1.75, BACK + 3.4), 0.04, 0.4, DARK_STEEL, false)
	var siren := Color("ff3b2a")
	k.box(Vector3(px, 3.6, BACK + 4.9), Vector3(0.5, 0.35, 0.15), siren, siren, 2.0)
	mi.add_anim(ak.box(Vector3(px + 2.2, 4.4, BACK + 4.8), Vector3(0.4, 0.4, 0.4), siren, siren, 2.5), "bob", 6.0, {"amp": 0.06})
	k.prop("chair", Vector3(px, 0.0, BACK + 2.2), 1.0, 180.0)
	k.prop("trash_bin", Vector3(x1 - 1.6, 0.0, CZ + 5.4), 1.0, 0.0)
	# yellow-black floor markings along the lane edges and steam vents
	for s in int((x1 - x0) / 1.6):
		var sx := x0 + 0.8 + s * 1.6
		k.box(Vector3(sx, 0.01, CZ + 3.9), Vector3(0.8, 0.012, 0.18), Color("e8c020") if s % 2 == 0 else Color("202020"))
		k.box(Vector3(sx, 0.01, BACK + 5.1), Vector3(0.8, 0.012, 0.18), Color("e8c020") if s % 2 == 0 else Color("202020"))


# The end walls and the corridor walls: notices, fuse boxes, extinguishers, framed posters, a clock, arrows. Rooms are dressed on the back wall; these are the
# other faces the camera sees (the right wall of a room, both corridor walls and the lintels).
static func dress_walls(i: int, k: Part2Kit, x0: float, x1: float, last: bool) -> void:
	var id: String = MallInterior.ROOMS[i].id
	if last:      # the right end wall of the plant room: a switch gear wall, pipes rising, a fire hose cabinet and warnings
		var wx := x1 - 0.32
		for r in 3:
			k.box(Vector3(wx, 3.6 + r * 0.5, CZ), Vector3(0.12, 0.2, 10.0), [Color("c0392b"), Color("2f7fc0"), Color("d0a020")][r])
		k.box(Vector3(wx, 1.5, CZ + 3.8), Vector3(0.2, 1.4, 1.0), Color("c8402f"))      # fire hose cabinet
		_lbl(k, "HASICÍ PŘÍSTROJ", Vector3(wx - 0.12, 2.5, CZ + 3.8), 36, 0.005, Color("ffffff"), Color("401010")).rotation_degrees.y = -90.0
		for b in 4:
			k.box(Vector3(wx, 1.4, CZ - 3.2 + b * 1.4), Vector3(0.2, 2.2, 1.1), Color("9aa3a9"))
			k.box(Vector3(wx - 0.12, 1.9, CZ - 3.2 + b * 1.4), Vector3(0.02, 0.4, 0.7), Color("201a14"))
		return
	# corridor between room i and i + 1: both walls carry a notice board, signs and a plant
	var cx := x1 + MallInterior.GAP * 0.5
	var wz := CZ - MallInterior.DOOR_HALF - 0.62
	k.box(Vector3(cx - 1.5, 2.3, wz), Vector3(2.2, 1.4, 0.06), Color("8a6a44"))
	for n in 5:
		k.box(Vector3(cx - 2.3 + n * 0.4, 2.3 + (n % 2) * 0.2, wz + 0.04), Vector3(0.3, 0.4, 0.02), PALETTE[(n + i) % PALETTE.size()])
	_lbl(k, "NÁSTĚNKA", Vector3(cx - 1.5, 3.2, wz + 0.04), 50, 0.005, Color("ffffff"), Color("202020"))
	k.box(Vector3(cx + 1.8, 1.0, wz + 0.2), Vector3(0.5, 2.0, 0.4), Color("c8402f"))      # a fire extinguisher cabinet
	k.cyl(Vector3(cx + 1.8, 1.2, wz + 0.45), 0.12, 0.6, Color("d03030"), false)
	for n in 2:
		k.box(Vector3(cx + 1.0 + n * 2.0 - (1.0 if n == 1 else 0.0), 4.4, wz + 0.05), Vector3(1.6, 0.7, 0.05), Color("3f6fa6"))
	_lbl(k, ["ZÁSOBOVÁNÍ", "VÝDEJ", "ZAMĚSTNANCI"][i % 3], Vector3(cx + 1.0, 4.4, wz + 0.1), 70, 0.0055, Color("ffffff"), Color("102030"))
	k.prop("plant", Vector3(cx + 0.5, 0.0, wz + 0.5), 1.3, 0.0)
