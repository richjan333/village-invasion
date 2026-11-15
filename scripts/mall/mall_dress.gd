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
		"textil":
			_textil(k, ak, mi, rng, x0, x1)
		"elektro":
			_elektro(k, ak, mi, rng, x0, x1)
		"sport":
			_sport(k, ak, mi, rng, x0, x1)
		"sklad":
			_sklad(k, ak, mi, rng, x0, x1)
		"machine":
			_machine(k, ak, mi, rng, x0, x1)
	# the room's two real lights: a warm one over the lane, a cool one at the back
	var warm := Color("ffdca0") if id != "machine" else Color("9fd8ff")
	lights.append(k.light(Vector3((x0 + x1) * 0.5, 4.2, CZ + 1.0), warm, 1.6, 20.0))
	lights.append(k.light(Vector3((x0 + x1) * 0.5 + (x1 - x0) * 0.25, 3.8, BACK + 1.5), Color("ffe9c4") if id != "machine" else Color("ffb27a"), 1.1, 14.0))
	_litter(k, rng, x0 + 1.0, x1 - 1.0, 40 if id != "machine" else 26)
	_front_clutter(k, rng, x0, x1, id)
	_extra_detail(k, rng, x0, x1, id)
	wall_upper(k, rng, x0, x1, id)
	_floor_extras(k, rng, x0, x1, id)

# What stands at the front edge and on the lane's floor so the lower third of the picture is never bare: a runner carpet, carton pyramids, planters, bins,
# queue posts, an A-board with the day's offer.
static func _front_clutter(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, id: String) -> void:
	if id in ["hall", "textil", "elektro"]:
		var cx := (x0 + x1) * 0.5
		k.box(Vector3(cx, 0.012, CZ + 0.4), Vector3(x1 - x0 - 5.0, 0.02, 2.6), Color("7a3a2e"))
		k.box(Vector3(cx, 0.014, CZ + 0.4), Vector3(x1 - x0 - 5.6, 0.02, 2.0), Color("94483a"))
	var x := x0 + 4.5
	var n := 0
	while x < x1 - 3.0:
		var pick := (n + rng.randi()) % 4
		if id == "hall" and x > x0 + 17.0 and x < x0 + 27.0:      # the produce stall stands here
			x += 5.0
			continue
		if id in ["machine", "sklad"] and pick == 1:      # no planters in the plant room and the warehouse
			pick = 3
		if id == "machine" and pick == 0:
			pick = 3
		match pick:
			0:      # a pyramid of cartons with a price banner
				for r in 3:
					for c in 3 - r:
						k.box(Vector3(x + c * 0.62 + r * 0.31, 0.28 + r * 0.52, CZ + 4.3), Vector3(0.58, 0.5, 0.5), Color("b8955a") if (r + c) % 2 == 0 else Color("a8854c"))
				if id in ["hall", "elektro", "textil"]:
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
const STEEL_TRAY := Color("8a939b")
const GAP_LEN := 7.4

static func rng_yaw(n: int) -> float:
	return float((n * 73) % 360)

# A contact shadow on the floor under a big piece of furniture (a darker slab of the floor tone): it grounds the object and breaks the flat floor.
static func _ao(k: Part2Kit, x: float, z: float, w: float, d: float) -> void:
	k.box(Vector3(x, 0.03, z), Vector3(w, 0.008, d), Color(0.0, 0.0, 0.0).lerp(Color("2a2822"), 1.0))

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
	_lbl(k, "MLÉKO · MÁSLO · SÝRY", Vector3(x + 2.2, 3.1, BACK + 0.26), 70, 0.0055, Color("1b3b5a"), Color("f0f0f0"), Vector2(5.4, 0.5))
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
	k.cyl(Vector3(x, y, BACK + 0.26), 0.5, 0.08, Color("f0ead6"), false)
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
	_ao(k, cx, z + 0.15, len + 0.5, 1.6)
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
	_ao(k, x - 0.2, z + 0.1, 3.2, 1.7)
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
	_ao(k, x + 1.5, z, 5.0, 1.4)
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
	_lbl(k, "TESLA · PHILIPS · OTA", Vector3(x0 + 9.0, 3.9, BACK + 0.26), 80, 0.006, Color("ffffff"), Color("102030"), Vector2(8.0, 0.55))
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
	_lbl(k, "MAGNETOFONY · RÁDIA", Vector3(rx + 3.0, 3.1, BACK + 0.26), 70, 0.0055, Color("ffffff"), Color("102030"), Vector2(6.0, 0.4))
	# the toy department: shelves of tin cars, dolls, building blocks, a big teddy
	var tx0 := x0 + 26.0
	for lvl in 4:
		var y := 0.4 + lvl * 0.7
		k.box(Vector3(tx0 + 4.0, y, BACK + 0.4), Vector3(8.4, 0.05, 0.7), Color("d8c9a0"))
		for j in 12:
			_toy(k, rng, tx0 + 0.5 + j * 0.68, y + 0.03, BACK + 0.45)
	_lbl(k, "HRAČKY · PANENKY · STAVEBNICE", Vector3(tx0 + 4.0, 3.6, BACK + 0.26), 70, 0.0055, Color("3a1a00"), Color("e0b23a"), Vector2(8.0, 0.45))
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
	k.prop("phonebooth", Vector3(x1 - 4.5, 0.0, BACK + 1.2), 1.0, 0.0)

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
	_ao(k, x + len * 0.5, z + 0.15, len + 0.5, 1.6)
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
	_lbl(k, "STROJOVNA – NEVSTUPOVAT", Vector3(x0 + 4.0, 5.2, BACK + 0.26), 90, 0.006, Color("1a1a1a"), Color("f0c020"), Vector2(8.0, 0.7))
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
	# low clutter at the front edge (nothing tall there: the camera looks in over it): pallets with sacks, cable reels, a hose coil, toolboxes
	for i in 3:
		var px0 := x0 + 2.4 + i * 1.5
		k.box(Vector3(px0, 0.08, CZ + 5.4), Vector3(1.2, 0.12, 0.9), Color("a47c4a"))
		for lyr in 2:
			k.box(Vector3(px0, 0.3 + lyr * 0.3, CZ + 5.4), Vector3(1.0, 0.28, 0.7), Color("c9c0a8") if lyr == 0 else Color("b8b098"))
	for i in 2:
		k.cyl(Vector3(x0 + 7.6 + i * 1.4, 0.55, CZ + 5.4), 0.55, 0.18, Color("c08a3a"), true)
		k.cyl(Vector3(x0 + 7.6 + i * 1.4, 0.55, CZ + 5.4), 0.2, 0.3, Color("5d4a3a"), true)
	for i in 4:
		k.box(Vector3(x0 + 30.0 + i * 1.0, 0.3, CZ + 5.6), Vector3(0.8, 0.6, 0.5), Color("c8402f") if i % 2 == 0 else Color("3f6fa6"))
		k.box(Vector3(x0 + 30.0 + i * 1.0, 0.64, CZ + 5.6), Vector3(0.84, 0.06, 0.54), DARK_STEEL)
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
	var wz := CZ - MallInterior.DOOR_HALF + 0.03      # (the face of the corridor's back wall)
	k.box(Vector3(cx - 1.2, 2.3, wz + 0.04), Vector3(2.2, 1.4, 0.06), Color("8a6a44"))
	for n in 5:
		k.box(Vector3(cx - 2.0 + n * 0.4, 2.3 + (n % 2) * 0.2, wz + 0.09), Vector3(0.3, 0.4, 0.02), PALETTE[(n + i) % PALETTE.size()])
	_lbl(k, "NÁSTĚNKA", Vector3(cx - 1.2, 3.2, wz + 0.1), 50, 0.005, Color("ffffff"), Color("202020"))
	k.box(Vector3(cx + 2.4, 1.0, wz + 0.2), Vector3(0.5, 2.0, 0.4), Color("c8402f"))      # a fire extinguisher cabinet
	k.cyl(Vector3(cx + 2.4, 1.2, wz + 0.45), 0.12, 0.6, Color("d03030"), false)
	k.box(Vector3(cx - 3.2, 1.6, wz + 0.1), Vector3(0.9, 0.9, 0.2), Color("9aa3a9"))      # a fuse box
	k.box(Vector3(cx - 3.2, 1.6, wz + 0.22), Vector3(0.6, 0.5, 0.02), Color("201a14"))
	k.box(Vector3(cx, 0.9, wz + 0.1), Vector3(3.0, 0.1, 0.2), DARK_STEEL)      # a handrail
	for lamp in 2:
		k.box(Vector3(cx - 2.0 + lamp * 4.0, 5.7, CZ), Vector3(1.8, 0.08, 0.3), Color("fff3d0"), Color("fff3d0"), 1.8)
		k.box(Vector3(cx - 2.0 + lamp * 4.0, 5.85, CZ), Vector3(1.9, 0.05, 0.4), DARK_STEEL)
	k.box(Vector3(cx + 0.8, 4.4, wz + 0.06), Vector3(3.2, 0.7, 0.05), Color("3f6fa6"))
	_lbl(k, ["ZÁSOBOVÁNÍ", "VÝDEJ", "ZAMĚSTNANCI"][i % 3], Vector3(cx + 0.8, 4.4, wz + 0.1), 70, 0.0055, Color("ffffff"), Color("102030"))
	k.prop("plant", Vector3(cx + 1.2, 0.0, wz + 0.5), 1.3, 0.0)
	# the corridor's furniture: a vending machine, a bench, a floor mat, framed pictures, a plan of the store, a clock, a bin
	k.box(Vector3(cx + 3.3, 0.95, wz + 0.5), Vector3(1.0, 1.9, 0.8), Color("3f6fa6"))
	k.box(Vector3(cx + 3.3, 1.2, wz + 0.92), Vector3(0.8, 1.2, 0.02), Color("e8e0c6"), Color("fff0c0"), 0.5)
	for j in 6:
		k.cyl(Vector3(cx + 3.0 + (j % 3) * 0.3, 1.0 + (j / 3) * 0.5, wz + 0.95), 0.08, 0.04, PALETTE[j % PALETTE.size()], false)
	_ao(k, cx + 3.3, wz + 0.6, 1.6, 1.4)
	k.box(Vector3(cx - 1.8, 0.4, wz + 0.5), Vector3(2.0, 0.08, 0.5), Color("5d4a3a"))
	for lg in [-0.8, 0.8]:
		k.box(Vector3(cx - 1.8 + lg, 0.2, wz + 0.5), Vector3(0.08, 0.4, 0.4), DARK_STEEL)
	k.box(Vector3(cx, 0.015, CZ), Vector3(GAP_LEN, 0.012, 2.4), Color("5a3a30"))
	for sg in [-1.0, 1.0]:      # guide lines along the walls and floor arrows
		k.box(Vector3(cx, 0.014, CZ + sg * 2.4), Vector3(GAP_LEN, 0.01, 0.08), Color("e8c020"))
	for a in 3:
		k.box(Vector3(cx - 2.4 + a * 2.4, 0.016, CZ + 0.6), Vector3(0.9, 0.01, 0.12), Color("f0e8c0"))
		var ar := k.box(Vector3(cx - 2.0 + a * 2.4, 0.016, CZ + 0.6), Vector3(0.3, 0.01, 0.12), Color("f0e8c0"))
		ar.rotation_degrees.y = 40.0
	for b in 3:      # a stack of delivery cartons by the vending machine
		k.box(Vector3(cx + 1.8, 0.2 + b * 0.36, wz + 0.5 + (b % 2) * 0.05), Vector3(0.7, 0.34, 0.5), Color("b8955a") if b % 2 == 0 else Color("a8854c"))
	for n in 3:
		k.box(Vector3(cx - 3.0 + n * 3.0, 3.3, wz + 0.06), Vector3(0.9, 1.1, 0.04), Color("5d4a3a"))
		k.box(Vector3(cx - 3.0 + n * 3.0, 3.3, wz + 0.09), Vector3(0.75, 0.95, 0.02), PALETTE[(n + i) % PALETTE.size()].lightened(0.2))
	k.cyl(Vector3(cx + 2.4, 3.5, wz + 0.12), 0.4, 0.06, Color("f0ead6"), false)
	k.prop("trash_bin", Vector3(cx - 3.4, 0.0, wz + 0.5), 1.0, 0.0)
	# the strip of corridor floor in front of the low wall (the camera sees it over the wall): planters, benches, a wet-floor sign, a floor lamp
	for n in 3:
		k.box(Vector3(cx - 2.6 + n * 2.6, 0.28, CZ + 5.2), Vector3(1.0, 0.56, 0.6), CONCRETE_PLANTER)
		k.prop("plant", Vector3(cx - 2.6 + n * 2.6, 0.5, CZ + 5.2), 1.2, rng_yaw(n + i))
	k.box(Vector3(cx + 0.0, 0.38, CZ + 6.1), Vector3(2.4, 0.08, 0.5), Color("5d4a3a"))
	for lg in [-1.0, 1.0]:
		k.box(Vector3(cx + lg, 0.19, CZ + 6.1), Vector3(0.08, 0.38, 0.4), DARK_STEEL)
	var wet := k.box(Vector3(cx + 2.9, 0.35, CZ + 4.6), Vector3(0.5, 0.7, 0.04), Color("e8c020"))
	wet.rotation_degrees.x = -12.0
	_lbl(k, "POZOR", Vector3(cx + 2.9, 0.4, CZ + 4.64), 40, 0.005, Color("202020"), Color("e8c020"))
	k.prop("floorlamp", Vector3(cx - 3.4, 0.0, CZ + 6.0), 1.0, 0.0)
	_ao(k, cx, CZ + 5.4, 8.0, 2.4)
	if i == MallMission.HEAL_AFTER:      # the first-aid station (the mission puts the [E] prompt there)
		k.prop("heal_station", Vector3(cx - 0.6, 0.0, CZ - 2.0), 1.0, 0.0)
		k.box(Vector3(cx - 0.6, 3.0, wz + 0.06), Vector3(1.8, 0.7, 0.05), Color("c8402f"))
		_lbl(k, "PRVNÍ POMOC", Vector3(cx - 0.6, 3.0, wz + 0.1), 60, 0.0055, Color("ffffff"), Color("401010"))


# ------------------------------------------------------------------ textile and shoes

static func _textil(k: Part2Kit, ak: Part2Kit, mi: MallInterior, rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	_hanging_sign(k, x0 + 5.0, "TEXTIL", Color("8a3a5a"))
	_hanging_sign(k, x0 + 22.0, "OBUV", Color("5a4a3a"))
	# garment racks in the second row (a bar on two stands, coats and dresses hanging)
	for i in 4:
		_rack(k, rng, x0 + 3.0 + i * 5.0, CZ - 4.2, 4.2, ["PÁNSKÉ", "DÁMSKÉ", "DĚTSKÉ", "KABÁTY"][i])
	# wall display of folded sweaters and a shelf of fabric rolls
	for lvl in 4:
		var y := 0.5 + lvl * 0.65
		k.box(Vector3(x0 + 7.0, y, BACK + 0.4), Vector3(12.0, 0.05, 0.7), SHELF_METAL)
		for j in 18:
			k.box(Vector3(x0 + 1.4 + j * 0.62, y + 0.15, BACK + 0.45), Vector3(0.52, 0.26, 0.45), PALETTE[(j + lvl * 3) % PALETTE.size()].lightened(0.1))
	_lbl(k, "PLETENINY · SVETRY · ŠÁTKY", Vector3(x0 + 7.0, 3.3, BACK + 0.26), 70, 0.0055, Color("ffffff"), Color("3a102a"), Vector2(9.0, 0.5))
	for lvl in 3:      # fabric rolls (lying cylinders)
		for j in 6:
			k.cyl(Vector3(x0 + 16.0 + j * 0.7, 0.5 + lvl * 0.5, BACK + 0.55), 0.2, 0.6, PALETTE[(j + lvl) % PALETTE.size()], false)
	k.box(Vector3(x0 + 18.0, 0.28, BACK + 0.45), Vector3(5.2, 0.5, 0.8), Color("8a6a44"))
	# the shoe wall: pairs on slanted shelves, a bench with a shoehorn, a foot-measuring stand
	for lvl in 5:
		var y := 0.45 + lvl * 0.55
		k.box(Vector3(x1 - 8.0, y, BACK + 0.35), Vector3(11.0, 0.05, 0.6), Color("d8c9a0"))
		for j in 14:
			var c: Color = [Color("3b2a22"), Color("6b4a2a"), Color("1f2a3a"), Color("8a2a2a"), Color("d8d0b8")][(j * 2 + lvl) % 5]
			k.box(Vector3(x1 - 13.0 + j * 0.78, y + 0.1, BACK + 0.38), Vector3(0.34, 0.16, 0.12), c)
			k.box(Vector3(x1 - 13.0 + j * 0.78 + 0.34, y + 0.1, BACK + 0.38), Vector3(0.34, 0.16, 0.12), c)
	_lbl(k, "OBUV · BOTY · PANTOFLE", Vector3(x1 - 8.0, 3.45, BACK + 0.26), 70, 0.0055, Color("ffffff"), Color("2a1a10"), Vector2(9.0, 0.5))
	# mannequins (a few knocked over), fitting booths with curtains, mirrors
	for i in 5:
		_mannequin(k, rng, x0 + 4.5 + i * 6.2, CZ + 3.6 + (i % 2) * 0.5, i == 2 or i == 4)
	for i in 2:
		var bx := x0 + 14.0 + i * 3.0
		k.box(Vector3(bx, 1.1, CZ + 5.0), Vector3(2.4, 0.06, 1.2), Color("8a6a44"))
		k.box(Vector3(bx, 1.0, CZ + 4.4), Vector3(2.3, 2.0, 0.08), [Color("8a3a5a"), Color("3f6f8a")][i])      # the curtain
	for i in 3:
		k.box(Vector3(x0 + 11.0 + i * 5.5, 1.1, BACK + 0.06), Vector3(1.0, 2.1, 0.06), Color("a8c8d0"))
		k.box(Vector3(x0 + 11.0 + i * 5.5, 1.1, BACK + 0.03), Vector3(1.1, 2.2, 0.04), Color("5d4a3a"))
	k.box(Vector3(x0 + 30.0, 0.3, CZ + 5.3), Vector3(2.4, 0.5, 0.6), Color("5d4a3a"))      # a bench
	k.prop("poster", Vector3(x1 - 2.0, 2.4, BACK + 0.08), 1.2, 0.0, false, false)
	k.prop("coatrack", Vector3(x0 + 2.2, 0.0, BACK + 1.1), 1.0, 0.0)
	k.prop("plant", Vector3(x1 - 1.8, 0.0, BACK + 1.0), 1.2, 0.0)
	_wall_clock(k, x0 + 14.0, 5.6)

static func _rack(k: Part2Kit, rng: RandomNumberGenerator, x: float, z: float, len: float, title: String) -> void:
	_ao(k, x + len * 0.5, z, len + 0.8, 1.3)
	for sgn in [0.0, 1.0]:
		k.box(Vector3(x + sgn * len, 0.95, z), Vector3(0.06, 1.9, 0.06), SHELF_METAL)
		k.box(Vector3(x + sgn * len, 0.04, z), Vector3(0.5, 0.06, 0.8), SHELF_DARK)
	k.box(Vector3(x + len * 0.5, 1.88, z), Vector3(len, 0.05, 0.05), SHELF_METAL)
	var gx := x + 0.2
	while gx < x + len - 0.15:
		var h := rng.randf_range(0.85, 1.3)
		var col: Color = PALETTE[rng.randi() % PALETTE.size()]
		k.box(Vector3(gx, 1.84 - h * 0.5, z), Vector3(rng.randf_range(0.18, 0.3), h, 0.45), col)
		gx += rng.randf_range(0.22, 0.34)
	k.box(Vector3(x + len * 0.5, 2.2, z), Vector3(len * 0.8, 0.4, 0.05), Color("8a3a5a"))
	_lbl(k, title, Vector3(x + len * 0.5, 2.2, z + 0.04), 60, 0.005, Color("ffffff"), Color("301020"))

static func _mannequin(k: Part2Kit, rng: RandomNumberGenerator, x: float, z: float, fallen: bool) -> void:
	var col: Color = PALETTE[rng.randi() % PALETTE.size()]
	if fallen:
		k.box(Vector3(x, 0.18, z), Vector3(0.9, 0.3, 0.38), col)
		k.box(Vector3(x + 0.7, 0.16, z + 0.05), Vector3(0.22, 0.22, 0.22), Color("e8dcc8"))
		k.box(Vector3(x - 0.9, 0.08, z), Vector3(0.9, 0.14, 0.16), Color("e8dcc8"))
		return
	k.cyl(Vector3(x, 0.04, z), 0.28, 0.06, DARK_STEEL, false)
	k.box(Vector3(x, 0.55, z), Vector3(0.07, 1.1, 0.07), DARK_STEEL)
	k.box(Vector3(x, 1.3, z), Vector3(0.38, 0.62, 0.22), col)
	k.box(Vector3(x, 1.75, z), Vector3(0.2, 0.22, 0.2), Color("e8dcc8"))
	for side in [-1.0, 1.0]:
		k.box(Vector3(x + side * 0.26, 1.3, z), Vector3(0.1, 0.55, 0.12), Color("e8dcc8"))

# ------------------------------------------------------------------ sport and books

static func _sport(k: Part2Kit, ak: Part2Kit, mi: MallInterior, rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	_hanging_sign(k, x0 + 20.0, "SPORT", Color("3f8a4b"))
	_hanging_sign(k, x1 - 6.0, "KNIHY", Color("6a4a8a"))
	# the stopped escalator against the back wall on the left (steps going up to a landing, handrails)
	for st in 14:
		k.box(Vector3(x0 + 2.0 + st * 0.5, 0.2 + st * 0.2, BACK + 1.4), Vector3(0.5, 0.2 + st * 0.2, 1.6), Color("b0b4b8") if st % 2 == 0 else Color("989ca0"))
	for side in [-1.0, 1.0]:
		k.box(Vector3(x0 + 5.5, 1.9, BACK + 1.4 + side * 0.9), Vector3(7.4, 0.1, 0.1), DARK_STEEL)
	k.box(Vector3(x0 + 9.3, 1.5, BACK + 1.4), Vector3(0.1, 3.0, 2.0), DARK_STEEL)
	_lbl(k, "ESKALÁTOR – MIMO PROVOZ", Vector3(x0 + 5.5, 3.6, BACK + 0.2), 56, 0.0055, Color("1a1a1a"), Color("f0c020"), Vector2(6.0, 0.4))
	# sports equipment on the wall: skis in racks, rackets, a bike row, a rack of balls, dumbbells
	for i in 6:
		var sx := x0 + 12.0 + i * 0.5
		var ski := k.box(Vector3(sx, 1.9, BACK + 0.3), Vector3(0.1, 3.6, 0.04), [Color("c8402f"), Color("3f6fa6"), Color("e0b23a")][i % 3])
		ski.rotation_degrees.z = 8.0
	k.box(Vector3(x0 + 13.5, 0.5, BACK + 0.35), Vector3(3.6, 0.08, 0.5), DARK_STEEL)
	for i in 3:
		k.prop("junk_bike", Vector3(x0 + 17.5 + i * 1.8, 0.0, BACK + 1.2), 1.6, 90.0)
	for lvl in 3:
		k.box(Vector3(x0 + 25.0, 0.45 + lvl * 0.55, BACK + 0.45), Vector3(4.6, 0.05, 0.7), Color("d8c9a0"))
		for j in 9:
			var bc: Color = [Color("e0e0e0"), Color("c8402f"), Color("e0b23a"), Color("3f6fa6")][(j + lvl) % 4]
			_ball(k, Vector3(x0 + 23.0 + j * 0.5, 0.45 + lvl * 0.55 + 0.2, BACK + 0.45), 0.2, bc)
	_lbl(k, "MÍČE · LYŽE · KOLA", Vector3(x0 + 15.0, 4.0, BACK + 0.26), 70, 0.0055, Color("ffffff"), Color("102a10"), Vector2(8.0, 0.5))
	# the bookshop on the right: tall shelves full of books in rows, a display table with a pile, the cup in a case
	var bx0 := x1 - 14.0
	for sh in 3:
		for lvl in 5:
			var y := 0.4 + lvl * 0.62
			k.box(Vector3(bx0 + 2.6 + sh * 4.2, y, BACK + 0.5), Vector3(3.6, 0.04, 0.5), Color("5d4a3a"))
			_books_row(k, rng, bx0 + 0.8 + sh * 4.2, bx0 + 4.4 + sh * 4.2, y + 0.02, BACK + 0.5)
		k.box(Vector3(bx0 + 2.6 + sh * 4.2, 1.7, BACK + 0.24), Vector3(3.7, 3.4, 0.04), Color("6a5440"))
	_lbl(k, "KNIHY · ČASOPISY · MAPY", Vector3(bx0 + 6.6, 3.7, BACK + 0.26), 70, 0.0055, Color("ffffff"), Color("2a1a3a"), Vector2(9.0, 0.5))
	k.box(Vector3(bx0 + 3.0, 0.45, CZ - 4.2), Vector3(3.2, 0.9, 1.4), Color("8a6a44"))
	for j in 8:
		k.box(Vector3(bx0 + 1.9 + j * 0.3, 1.0 + (j % 2) * 0.12, CZ - 4.2), Vector3(0.26, 0.12, 0.34), PALETTE[j % PALETTE.size()])
	k.box(Vector3(x1 - 2.2, 0.5, CZ - 3.8), Vector3(1.0, 1.0, 1.0), Color("a8c8d0"))      # the case with the cup
	k.cyl(Vector3(x1 - 2.2, 1.2, CZ - 3.8), 0.18, 0.5, Color("e0b23a"), false)
	# a table-tennis table and mats at the front, balls on the floor
	k.box(Vector3(x0 + 27.0, 0.78, CZ + 4.4), Vector3(2.6, 0.06, 1.4), Color("2f6f4b"))
	k.box(Vector3(x0 + 27.0, 0.9, CZ + 4.4), Vector3(0.03, 0.2, 1.5), Color("e8e8e8"))
	for sx in [-1.1, 1.1]:
		for sz in [-0.55, 0.55]:
			k.box(Vector3(x0 + 27.0 + sx, 0.38, CZ + 4.4 + sz), Vector3(0.06, 0.76, 0.06), DARK_STEEL)
	for i in 3:
		k.box(Vector3(x0 + 11.0 + i * 1.3, 0.06, CZ + 5.2), Vector3(1.2, 0.1, 0.6), [Color("3f6fa6"), Color("c8402f"), Color("3f8a4b")][i])
	for i in 8:
		_ball(k, Vector3(rng.randf_range(x0 + 3.0, x1 - 3.0), 0.16, CZ + rng.randf_range(-3.0, 4.5)), 0.16, [Color("e0e0e0"), Color("c8402f"), Color("e0b23a")][i % 3])
	k.prop("poster_misha", Vector3(x0 + 28.0, 2.4, BACK + 0.08), 1.2, 0.0, false, false)
	k.prop("plant", Vector3(x1 - 1.6, 0.0, BACK + 1.0), 1.2, 0.0)
	_wall_clock(k, x0 + 20.0, 5.9)

static var _ball_mats := {}

# A ball: a sphere with a shared toon material per colour (merged into the room mesh with the others).
static func _ball(k: Part2Kit, pos: Vector3, r: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	var key := col.to_html()
	if not _ball_mats.has(key) or not is_instance_valid(_ball_mats[key]):
		_ball_mats[key] = Art.toon(col, Color.BLACK, 0.0, false)
	mi.material_override = _ball_mats[key]
	mi.position = pos
	k.root.add_child(mi)

static func _books_row(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, y: float, z: float) -> void:
	var x := x0
	while x < x1 - 0.1:
		var w := rng.randf_range(0.05, 0.12)
		var h := rng.randf_range(0.28, 0.5)
		k.box(Vector3(x + w * 0.5, y + h * 0.5, z), Vector3(w, h, 0.3), PALETTE[rng.randi() % PALETTE.size()].darkened(0.1))
		x += w + 0.005

# ------------------------------------------------------------------ the warehouse

static func _sklad(k: Part2Kit, ak: Part2Kit, mi: MallInterior, rng: RandomNumberGenerator, x0: float, x1: float) -> void:
	_lbl(k, "SKLAD – POUZE PRO ZAMĚSTNANCE", Vector3(x0 + 14.0, 5.3, BACK + 0.26), 90, 0.006, Color("1a1a1a"), Color("f0c020"), Vector2(10.0, 0.7))
	# tall pallet racking along the back wall with pallets of cartons
	for bay in 5:
		var bx := x0 + 2.0 + bay * 3.6
		for side in [0.0, 3.2]:
			k.box(Vector3(bx + side, 2.2, BACK + 1.3), Vector3(0.12, 4.4, 0.12), Color("2f6fb0"))
			k.box(Vector3(bx + side, 2.2, BACK + 0.4), Vector3(0.12, 4.4, 0.12), Color("2f6fb0"))
		for lvl in 3:
			var y := 0.5 + lvl * 1.35
			k.box(Vector3(bx + 1.6, y, BACK + 0.85), Vector3(3.3, 0.1, 1.1), Color("e07a20"))
			for c in 3:
				k.box(Vector3(bx + 0.55 + c * 1.05, y + 0.45, BACK + 0.85), Vector3(0.95, 0.8, 0.9), Color("b8955a") if (c + lvl + bay) % 2 == 0 else Color("a8854c"))
	# the freight lift at the right end of the room: a dark shaft with a yellow-black frame, a call button, a sign
	var lx := x1 - 4.0
	k.box(Vector3(lx, 1.7, BACK + 0.2), Vector3(3.6, 3.4, 0.12), Color("1a1c20"))
	for side in [-1.0, 1.0]:
		k.box(Vector3(lx + side * 1.9, 1.8, BACK + 0.24), Vector3(0.22, 3.6, 0.2), Color("e8c020"))
	k.box(Vector3(lx, 3.55, BACK + 0.24), Vector3(4.0, 0.22, 0.2), Color("e8c020"))
	for st in 6:
		k.box(Vector3(lx - 1.6 + st * 0.64, 0.12, BACK + 0.4), Vector3(0.32, 0.1, 0.5), Color("e8c020") if st % 2 == 0 else Color("202020"))
	_lbl(k, "NÁKLADNÍ VÝTAH", Vector3(lx, 3.95, BACK + 0.35), 70, 0.0055, Color("ffffff"), Color("301010"), Vector2(4.0, 0.4))
	k.box(Vector3(lx + 2.4, 1.3, BACK + 0.2), Vector3(0.2, 0.3, 0.1), Color("c8402f"), Color("ff5a3a"), 1.0)
	# forklift, pallet jack, stacks of cartons, rolls, a sorting table
	k.prop("forklift", Vector3(x0 + 19.0, 0.0, CZ + 4.6), 1.0, 160.0)
	k.box(Vector3(x0 + 12.0, 0.1, CZ + 5.0), Vector3(1.1, 0.12, 0.7), Color("2f6fb0"))
	k.box(Vector3(x0 + 11.0, 0.7, CZ + 5.0), Vector3(0.05, 1.3, 0.05), Color("2f6fb0"))
	for i in 3:
		for lyr in 2:
			k.box(Vector3(x0 + 3.0 + i * 1.3, 0.3 + lyr * 0.55, CZ + 5.2), Vector3(1.1, 0.5, 0.8), Color("b8955a") if (i + lyr) % 2 == 0 else Color("a8854c"))
	k.prop("crate", Vector3(x0 + 7.0, 0.0, CZ + 5.4), 0.9, rng.randf_range(-12.0, 12.0))
	k.prop("crate", Vector3(x0 + 8.4, 0.0, CZ + 5.4), 0.9, rng.randf_range(-12.0, 12.0))
	for i in 3:
		k.prop("barrel", Vector3(x0 + 22.5 + i * 0.9, 0.0, CZ + 5.4), 1.0, rng.randf_range(0.0, 90.0))
	k.prop("workbench", Vector3(x0 + 14.5, 0.0, CZ + 5.2), 1.0, 0.0)
	# floor markings (yellow-black hazard stripes along both lane edges) and scattered cartons from the lift
	for s in int((x1 - x0) / 1.6):
		var sx := x0 + 0.8 + s * 1.6
		k.box(Vector3(sx, 0.01, CZ + 3.9), Vector3(0.8, 0.012, 0.18), Color("e8c020") if s % 2 == 0 else Color("202020"))
	for i in 10:
		k.box(Vector3(rng.randf_range(x0 + 2.0, x1 - 2.0), 0.22, CZ + rng.randf_range(-2.4, 3.2)), Vector3(rng.randf_range(0.4, 0.7), 0.42, rng.randf_range(0.4, 0.6)), Color("b8955a"))
	k.prop("trash_bin", Vector3(x0 + 1.6, 0.0, CZ + 5.2), 1.0, 0.0)


# ------------------------------------------------------------------ floors and walls

static func floor_base(id: String) -> Color:
	match id:
		"hall": return Color("b9b29b")
		"textil": return Color("9a8566")
		"elektro": return Color("6f7479")
		"sport": return Color("b08a58")
		"sklad": return Color("85827a")
	return Color("5f636a")

# The pattern of the floor laid on the base slab (thin boxes at y 0.012): every room has its own so that the floor is never one flat colour.
static func floor_pattern(k: Part2Kit, id: String, x0: float, x1: float) -> void:
	var z0 := CZ - MallInterior.HALF_D
	var zd := MallInterior.HALF_D * 2.0 + 1.0
	match id:
		"hall":      # lino chequer, 1.5 m squares in two creams/greens
			var nx := int(ceil((x1 - x0) / 1.5))
			var nz := int(ceil(zd / 1.5))
			for ix in nx:
				for iz in nz:
					if (ix + iz) % 2 == 0:
						k.box(Vector3(x0 + ix * 1.5 + 0.75, 0.012, z0 + iz * 1.5 + 0.75), Vector3(1.46, 0.012, 1.46), Color("8fa08a"))
		"textil":      # parquet: long boards in alternating tones
			var nz := int(ceil(zd / 0.6))
			for iz in nz:
				k.box(Vector3((x0 + x1) * 0.5, 0.012, z0 + iz * 0.6 + 0.3), Vector3(x1 - x0, 0.012, 0.56), Color("8a7152") if iz % 2 == 0 else Color("a4895f"))
		"elektro":      # grey carpet tiles, 2 m squares with a thin darker border
			var nx := int(ceil((x1 - x0) / 2.0))
			var nz := int(ceil(zd / 2.0))
			for ix in nx:
				for iz in nz:
					k.box(Vector3(x0 + ix * 2.0 + 1.0, 0.012, z0 + iz * 2.0 + 1.0), Vector3(1.94, 0.012, 1.94), Color("7a8087") if (ix + iz) % 2 == 0 else Color("676d73"))
		"sport":      # sports floor: boards with white court lines
			var nz := int(ceil(zd / 1.0))
			for iz in nz:
				k.box(Vector3((x0 + x1) * 0.5, 0.012, z0 + iz * 1.0 + 0.5), Vector3(x1 - x0, 0.012, 0.96), Color("b99060") if iz % 2 == 0 else Color("a8804e"))
			k.box(Vector3((x0 + x1) * 0.5, 0.02, CZ + 3.2), Vector3(x1 - x0 - 2.0, 0.012, 0.1), Color("f0f0e8"))
			k.box(Vector3((x0 + x1) * 0.5, 0.02, CZ - 2.4), Vector3(x1 - x0 - 2.0, 0.012, 0.1), Color("f0f0e8"))
			k.cyl(Vector3(x0 + 18.0, 0.02, CZ + 0.4), 2.6, 0.012, Color("f0f0e8"), false)
			k.cyl(Vector3(x0 + 18.0, 0.025, CZ + 0.4), 2.5, 0.012, Color("b0804e"), false)
		"sklad":      # concrete with expansion joints every 4 m and oil stains
			for j in int((x1 - x0) / 4.0) + 1:
				k.box(Vector3(x0 + j * 4.0, 0.012, CZ + 0.5), Vector3(0.06, 0.012, zd), Color("5f5d56"))
			for j in 4:
				k.box(Vector3((x0 + x1) * 0.5, 0.012, z0 + j * 4.0), Vector3(x1 - x0, 0.012, 0.05), Color("5f5d56"))
		_:      # steel plates with rivets rows
			var nx := int(ceil((x1 - x0) / 2.0))
			for ix in nx:
				k.box(Vector3(x0 + ix * 2.0 + 1.0, 0.012, CZ + 0.5), Vector3(1.94, 0.012, zd - 0.1), Color("6a6e75") if ix % 2 == 0 else Color("585c63"))

# Pilasters, a dado rail, a picture band and sconces on the back wall: a wall is never one bare plane.
static func wall_detail(k: Part2Kit, id: String, x0: float, x1: float) -> void:
	var step := 6.0
	var n := int((x1 - x0) / step)
	var col := Color("c8bfa0") if id != "machine" else Color("7d8791")
	for i in n + 1:
		var px := x0 + 1.0 + i * step
		if px > x1 - 0.5:
			break
		k.box(Vector3(px, 3.5, BACK + 0.26), Vector3(0.5, 7.0, 0.18), col)
		k.box(Vector3(px, 6.9, BACK + 0.08), Vector3(0.7, 0.2, 0.14), Color("a89f84") if id != "machine" else DARK_STEEL)
	if id != "machine":
		k.box(Vector3((x0 + x1) * 0.5, 4.2, BACK + 0.05), Vector3(x1 - x0, 0.08, 0.06), Color("e8e0c6"))
		for i in n:
			var sx := x0 + 4.0 + i * step
			k.box(Vector3(sx, 5.5, BACK + 0.26), Vector3(0.3, 0.5, 0.14), Color("f0e0b0"), Color("ffd890"), 0.9)      # a sconce
	else:
		for i in n:
			k.box(Vector3(x0 + 4.0 + i * step, 5.9, BACK + 0.1), Vector3(0.9, 0.14, 0.1), Color("ffb27a"), Color("ff9a50"), 1.4)      # work lamps on the wall


# The second pass of detail per room (Haiku and the density measurement agreed: the floor and the walls were too bare): themed small things.
static func _extra_detail(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, id: String) -> void:
	match id:
		"hall":
			# dump bins of goods, a deli counter with sausages and cheeses, bread racks, sacks, price tags hanging from the gondolas
			for i in 4:
				var bx := x0 + 9.0 + i * 7.5
				k.box(Vector3(bx, 0.35, CZ - 3.4), Vector3(1.6, 0.7, 0.8), Color("c8402f") if i % 2 == 0 else Color("3f6fa6"))
				for j in 14:
					k.cyl(Vector3(bx - 0.65 + (j % 7) * 0.22, 0.8, CZ - 3.6 + (j / 7) * 0.3), 0.09, 0.18, PALETTE[(i + j) % PALETTE.size()], false)
			for i in 5:
				k.box(Vector3(x0 + 14.0 + i * 0.6, 0.25, BACK + 3.0), Vector3(0.5, 0.5, 0.35), Color("c9b890"))      # sacks of flour / potatoes
			for i in 12:
				k.box(Vector3(x0 + 4.0 + i * 0.9, 3.6, CZ - 4.6), Vector3(0.5, 0.25, 0.02), Color("f0e8b0"))      # price flags
		"textil":
			for i in 4:      # round garment racks (a pole with a ring of hanging coats) in the back zone
				var rx := x0 + 4.0 + i * 8.5
				k.cyl(Vector3(rx, 0.9, CZ - 3.5), 0.03, 1.8, SHELF_METAL, false)
				k.cyl(Vector3(rx, 1.75, CZ - 3.5), 0.55, 0.04, SHELF_METAL, false)
				k.cyl(Vector3(rx, 0.05, CZ - 3.5), 0.4, 0.06, DARK_STEEL, false)
				for g in 10:
					var ga := g * TAU / 10.0
					k.box(Vector3(rx + cos(ga) * 0.5, 1.15, CZ - 3.5 + sin(ga) * 0.5), Vector3(0.2, 1.1, 0.2), PALETTE[(i + g) % PALETTE.size()])
				_ao(k, rx, CZ - 3.5, 1.5, 1.5)
			for i in 4:      # shoe stands and a hat display at the front edge
				k.box(Vector3(x0 + 6.0 + i * 7.5, 0.4, CZ + 4.6), Vector3(1.4, 0.8, 0.6), Color("d8c9a0"))
				for j in 6:
					k.box(Vector3(x0 + 5.5 + i * 7.5 + (j % 3) * 0.45, 0.85, CZ + 4.6 + (j / 3) * 0.2 - 0.1), Vector3(0.3, 0.14, 0.14), Color("3b2a22") if j % 2 == 0 else Color("8a2a2a"))
			for i in 3:      # patterned rugs under the racks
				k.box(Vector3(x0 + 7.0 + i * 8.5, 0.02, CZ - 3.7), Vector3(3.4, 0.01, 1.4), Color("7a3a4a") if i % 2 == 0 else Color("3a5a7a"))
				k.box(Vector3(x0 + 7.0 + i * 8.5, 0.025, CZ - 3.7), Vector3(3.0, 0.01, 1.0), Color("e0d0b0"))
			for i in 3:      # tables of folded clothes
				var tx := x0 + 6.0 + i * 8.0
				k.box(Vector3(tx, 0.45, CZ - 3.45), Vector3(2.4, 0.9, 0.9), Color("8a6a44"))
				for j in 12:
					k.box(Vector3(tx - 0.95 + (j % 4) * 0.62, 0.95 + (j / 4) * 0.12, CZ - 3.45), Vector3(0.52, 0.12, 0.6), PALETTE[(i + j) % PALETTE.size()].lightened(0.15))
			for i in 8:      # hats and bags on a pole stand
				k.cyl(Vector3(x0 + 4.0 + i * 3.8, 0.7, CZ - 3.2), 0.04, 1.4, DARK_STEEL, false)
				k.cyl(Vector3(x0 + 4.0 + i * 3.8, 1.45, CZ - 3.2), 0.22, 0.12, PALETTE[i % PALETTE.size()], false)
			for i in 6:      # shoe boxes stacked at the shoe wall
				for j in 3:
					k.box(Vector3(x1 - 4.0 + (i % 3) * 0.55, 0.14 + j * 0.28, BACK + 2.3 + (i / 3) * 0.5), Vector3(0.5, 0.26, 0.32), Color("c9a870") if (i + j) % 2 == 0 else Color("b09060"))
		"elektro":
			for i in 5:      # cable and record bins, a cassette tower
				k.box(Vector3(x0 + 8.0 + i * 5.2, 0.35, CZ - 3.4), Vector3(1.2, 0.7, 0.8), Color("3b3f45"))
				for j in 9:
					k.box(Vector3(x0 + 7.5 + i * 5.2 + (j % 5) * 0.22, 0.75 + (j / 5) * 0.2, CZ - 3.4), Vector3(0.18, 0.28, 0.5), PALETTE[(i + j) % PALETTE.size()])
			for i in 6:      # price cards on stands
				k.box(Vector3(x0 + 3.0 + i * 6.0, 0.55, CZ - 3.1), Vector3(0.04, 1.1, 0.04), DARK_STEEL)
				k.box(Vector3(x0 + 3.0 + i * 6.0, 1.15, CZ - 3.1), Vector3(0.5, 0.3, 0.04), Color("f0e8b0"))
		"sport":
			for i in 5:      # wall bars (a Swedish ladder), a vaulting box, a bench and a punch bag
				k.box(Vector3(x0 + 12.5 + i * 0.5, 1.6, BACK + 0.15), Vector3(0.05, 3.0, 0.06), Color("c9a870"))
			for rung in 8:
				k.box(Vector3(x0 + 13.5, 0.3 + rung * 0.38, BACK + 0.2), Vector3(2.4, 0.04, 0.06), Color("c9a870"))
			k.box(Vector3(x0 + 30.0, 0.4, CZ - 3.7), Vector3(1.4, 0.8, 0.9), Color("8a3a2a"))
			k.box(Vector3(x0 + 30.0, 0.85, CZ - 3.7), Vector3(1.5, 0.12, 1.0), Color("2a2a2a"))
			k.box(Vector3(x0 + 32.5, 0.4, CZ - 3.7), Vector3(1.6, 0.16, 0.5), Color("3f6fa6"))
			k.cyl(Vector3(x0 + 7.5, 1.6, CZ - 3.8), 0.3, 1.2, Color("c8402f"), false)
			k.box(Vector3(x0 + 7.5, 2.4, CZ - 3.8), Vector3(0.04, 0.8, 0.04), DARK_STEEL)
			for i in 4:      # a rack of barbell plates
				k.cyl(Vector3(x0 + 16.0 + i * 0.5, 0.3, CZ - 3.7), 0.3, 0.1, DARK_STEEL, true)
			_ao(k, x0 + 31.0, CZ - 3.7, 4.0, 1.6)
			for i in 3:      # a tent, rucksacks and dumbbells
				k.box(Vector3(x0 + 4.0 + i * 8.0, 0.8, CZ - 3.9), Vector3(1.8, 1.6, 1.4), PALETTE[(i + 2) % PALETTE.size()])
				var roof := k.box(Vector3(x0 + 4.0 + i * 8.0, 1.65, CZ - 3.9), Vector3(1.9, 0.12, 1.5), PALETTE[(i + 4) % PALETTE.size()].darkened(0.2))
				roof.rotation_degrees.z = 8.0
			for i in 6:
				k.box(Vector3(x0 + 24.0 + i * 0.6, 0.3, CZ - 3.6), Vector3(0.45, 0.6, 0.3), PALETTE[i % PALETTE.size()])
			for i in 10:
				k.cyl(Vector3(x0 + 20.0 + i * 0.5, 0.1, CZ - 3.5), 0.1, 0.4, DARK_STEEL, true)
		"sklad":
			for i in 3:      # shrink-wrapped pallets
				var px0 := x0 + 8.0 + i * 5.0
				k.box(Vector3(px0, 0.08, CZ - 3.5), Vector3(1.3, 0.12, 1.1), Color("a47c4a"))
				k.box(Vector3(px0, 0.8, CZ - 3.5), Vector3(1.2, 1.3, 1.0), Color("b8955a"))
				k.box(Vector3(px0, 0.8, CZ - 3.0), Vector3(1.24, 1.34, 0.02), Color("c8dce0"))
			for i in 8:      # hand trolley loads
				k.box(Vector3(x0 + 6.0 + i * 2.4, 0.2, CZ + 4.5), Vector3(0.7, 0.3, 0.5), Color("b8955a"))
			for i in 12:      # stacked plastic crates in two colours along the lane's front edge
				for j in 1 + i % 3:
					k.box(Vector3(x0 + 2.0 + i * 2.1, 0.18 + j * 0.34, CZ + 5.9), Vector3(0.7, 0.3, 0.5), Color("c8402f") if i % 2 == 0 else Color("3f6fa6"))
			for i in 5:      # safety signs and extinguishers on the back wall, between the racks
				k.box(Vector3(x0 + 3.8 + i * 3.6, 2.4, BACK + 0.16), Vector3(0.5, 0.5, 0.04), Color("e8c020"))
				k.box(Vector3(x0 + 3.8 + i * 3.6, 2.4, BACK + 0.19), Vector3(0.3, 0.3, 0.02), Color("202020"))
				k.cyl(Vector3(x0 + 5.0 + i * 3.6, 0.5, BACK + 0.3), 0.1, 0.5, Color("d03030"), false)
			for i in 4:      # paper rolls on a stand
				k.cyl(Vector3(x1 - 10.0 + i * 0.9, 0.5, CZ - 3.7), 0.4, 0.8, Color("e8e0c6"), false)
			k.box(Vector3(x0 + 20.5, 0.4, CZ - 3.6), Vector3(1.4, 0.8, 0.8), Color("7d8791"))      # a platform scale
			k.box(Vector3(x0 + 20.5, 1.2, CZ - 3.9), Vector3(0.1, 0.8, 0.1), DARK_STEEL)
			k.box(Vector3(x0 + 20.5, 1.7, CZ - 3.9), Vector3(0.5, 0.3, 0.12), Color("202428"), Color("40ff60"), 0.8)
		"machine":
			for i in 4:      # cable trays and pipes along the lane edge, valves, gauge pillars, a tool rack
				k.box(Vector3(x0 + 5.0 + i * 8.5, 0.5, BACK + 4.2), Vector3(2.0, 1.0, 0.6), Color("c0392b") if i % 2 == 0 else Color("2f7fc0"))
				k.cyl(Vector3(x0 + 5.0 + i * 8.5, 1.2, BACK + 4.2), 0.3, 0.3, Color("fff0c0"), false, Color("ffd060"), 0.6)
			for i in 6:
				k.cyl(Vector3(x0 + 3.0 + i * 6.0, 2.0, BACK + 3.4), 0.12, 4.0, Color("d0a020"), false)
			for i in 3:      # pumps: a motor on a base plate with a pipe elbow, spinning shaft hidden in the casing
				var pxx := x0 + 14.0 + i * 5.5
				k.box(Vector3(pxx, 0.12, BACK + 3.5), Vector3(2.2, 0.24, 1.0), DARK_STEEL)
				k.cyl(Vector3(pxx - 0.4, 0.62, BACK + 3.5), 0.38, 1.0, Color("2f7fc0"), true)
				k.cyl(Vector3(pxx + 0.7, 0.55, BACK + 3.5), 0.3, 0.7, Color("8d99a3"), false)
				k.box(Vector3(pxx - 1.0, 0.9, BACK + 3.5), Vector3(0.12, 1.4, 0.12), Color("c0392b"))
			for i in 5:      # a cable tray along the wall above the lane, with cables hanging
				k.box(Vector3(x0 + 3.0 + i * 7.5, 4.9, BACK + 0.5), Vector3(6.0, 0.1, 0.5), STEEL_TRAY)
				for j in 5:
					k.box(Vector3(x0 + 1.0 + i * 7.5 + j * 1.2, 4.4, BACK + 0.5), Vector3(0.04, 0.9, 0.04), Color("202428"))
			for i in 4:      # warning signs and extinguishers
				k.box(Vector3(x0 + 6.0 + i * 9.0, 2.8, BACK + 0.16), Vector3(0.6, 0.5, 0.04), Color("e8c020"))
				k.cyl(Vector3(x0 + 7.4 + i * 9.0, 0.5, BACK + 0.3), 0.1, 0.5, Color("d03030"), false)
			k.box(Vector3(x0 + 9.0, 1.2, BACK + 5.2), Vector3(2.6, 2.4, 0.2), Color("5d4a3a"))
			for i in 8:
				k.box(Vector3(x0 + 8.0 + i * 0.3, 1.6 + (i % 3) * 0.2, BACK + 5.12), Vector3(0.06, 0.5, 0.04), Color("c0c4c8"))


# Banners, big painted numbers, framed pictures and shelving on the upper part of the walls (the part above the shelves was bare in the ratings).
static func wall_upper(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, id: String) -> void:
	var y := 5.4
	match id:
		"hall":
			for i in 7:      # tinned-food promotion banners and framed price lists
				var bx := x0 + 3.0 + i * 5.0
				k.box(Vector3(bx, 5.6, BACK + 0.1), Vector3(2.4, 0.9, 0.04), PALETTE[i % PALETTE.size()])
				_lbl(k, ["CHLEBA", "KONZERVY", "LEVNĚ!", "MLÉKO", "NOVINKA", "ČERSTVÉ", "AKCE"][i], Vector3(bx, 5.6, BACK + 0.14), 60, 0.0055, Color("ffffff"), Color("202020"))
		"textil":
			for i in 5:      # fashion plates: framed coloured silhouettes
				var bx := x0 + 3.0 + i * 6.2
				k.box(Vector3(bx, 5.5, BACK + 0.08), Vector3(1.3, 1.7, 0.05), Color("5d4a3a"))
				k.box(Vector3(bx, 5.5, BACK + 0.11), Vector3(1.1, 1.5, 0.02), Color("e8e0c6"))
				k.box(Vector3(bx, 5.4, BACK + 0.14), Vector3(0.4, 0.9, 0.02), PALETTE[i % PALETTE.size()])
				k.box(Vector3(bx, 6.0, BACK + 0.14), Vector3(0.2, 0.2, 0.02), Color("f0c8a0"))
		"elektro":
			for i in 5:      # a row of big radio-dial clocks and Tesla pennants
				var bx := x0 + 4.0 + i * 7.0
				k.box(Vector3(bx, 5.6, BACK + 0.1), Vector3(1.8, 0.7, 0.04), Color("3f6fa6"))
				_lbl(k, "TESLA", Vector3(bx, 5.6, BACK + 0.14), 60, 0.0055, Color("ffffff"), Color("102030"))
		"sport":
			for i in 6:      # pennants of sports clubs
				var bx := x0 + 3.0 + i * 5.6
				for j in 3:
					var pn := k.box(Vector3(bx + j * 0.8, 5.6 - j * 0.12, BACK + 0.1), Vector3(0.7, 0.45, 0.03), PALETTE[(i + j) % PALETTE.size()])
					pn.rotation_degrees.z = -6.0
		"sklad":
			for i in 5:      # big painted sector letters and a horizontal duct under the cornice
				var bx := x0 + 3.0 + i * 3.6
				_lbl(k, ["A", "B", "C", "D", "E"][i], Vector3(bx + 1.6, 5.9, BACK + 0.14), 220, 0.012, Color("e8c020"), Color("202020"))
			k.box(Vector3((x0 + x1) * 0.5, 6.7, BACK + 0.5), Vector3(x1 - x0 - 1.0, 0.6, 0.6), Color("8d99a3"))
		_:
			for i in 4:      # a row of gauges and a big schematic
				var bx := x0 + 4.0 + i * 9.0
				k.box(Vector3(bx, 6.1, BACK + 0.1), Vector3(2.8, 0.9, 0.04), Color("2b3841"))
				for j in 6:
					k.box(Vector3(bx - 1.1 + j * 0.44, 6.1, BACK + 0.14), Vector3(0.3, 0.3, 0.02), Color("40ff60") if j % 3 == 0 else Color("ffb030"), Color("ffd060"), 0.5)

# 2026-11-15 (rated 6-7/10: "the lower third is a flat floor"): cross bands every 6 m, a medallion at the room's centre, a trail of slime footprints, hazard
# tape or tile joints, and baskets / a cart at the front edge. Flat decals (< 0.03 m, they do not stop anybody), the few low props stand at the very edge.
static func _floor_extras(k: Part2Kit, rng: RandomNumberGenerator, x0: float, x1: float, id: String) -> void:
	if OS.get_cmdline_user_args().has("--no-mall-floor"):      # dev: before/after pictures from the same build
		return
	var accent: Color = {"hall": Color("6f8a6b"), "textil": Color("5e4a30"), "elektro": Color("4d5359"), "sport": Color("8a6a40"), "sklad": Color("6a675f"), "machine": Color("4a4e55")}.get(id, Color("5a5e66"))
	var zd := MallInterior.HALF_D * 2.0
	var bx := x0 + 3.0
	while bx < x1 - 2.0:
		k.box(Vector3(bx, 0.017, CZ + 0.5), Vector3(0.16, 0.01, zd), accent)
		k.box(Vector3(bx + 0.28, 0.017, CZ + 0.5), Vector3(0.05, 0.01, zd), accent.lightened(0.15))
		bx += 6.0
	var mx := (x0 + x1) * 0.5 + 3.0
	if id != "sport":      # the sports hall has its own court circle
		for r in [2.3, 1.7]:
			k.cyl(Vector3(mx, 0.018, CZ + 0.6), r, 0.01, accent.lightened(0.2 if r > 2.0 else 0.0), false)
		k.cyl(Vector3(mx, 0.02, CZ + 0.6), 1.5, 0.01, accent.darkened(0.1), false)
		for a in 8:      # a star in the medallion
			var star := k.box(Vector3(mx, 0.022, CZ + 0.6), Vector3(3.0, 0.01, 0.1), accent.lightened(0.25))
			star.rotation_degrees.y = a * 22.5
	var fx := x0 + rng.randf_range(4.0, 9.0)      # slime footprints: two alternating rows of small prints along the lane
	for i in 16:
		var side := 1.0 if i % 2 == 0 else -1.0
		var fp := k.cyl(Vector3(fx + i * 0.75, 0.02, CZ + 1.4 + side * 0.22 + sin(i * 0.4) * 0.3), 0.11, 0.01, Color("6b3f8f"), false)
		fp.scale = Vector3(1.0, 1.0, 1.6)
	if id in ["sklad", "machine"]:      # hazard tape along both lane edges
		for edge in [CZ - 2.6, CZ + 2.9]:
			var hx := x0 + 2.0
			while hx < x1 - 2.0:
				k.box(Vector3(hx, 0.02, edge), Vector3(0.45, 0.01, 0.2), Color("d6a93c"))
				k.box(Vector3(hx + 0.5, 0.02, edge), Vector3(0.45, 0.01, 0.2), Color("2a2d33"))
				hx += 1.0
	var px := x0 + rng.randf_range(6.0, 10.0)      # baskets, a cart and a trolley of cartons at the very front edge
	var n := 0
	while px < x1 - 4.0:
		match n % 3:
			0:
				_basket_stack(k, px, CZ + 4.75, 3 + rng.randi() % 3)
				_basket_stack(k, px + 0.6, CZ + 4.75, 2)
			1:
				_cart(k, px, CZ + 4.7)
			2:
				for i in 3:
					k.box(Vector3(px + i * 0.55, 0.3 + (i % 2) * 0.3, CZ + 4.75), Vector3(0.5, 0.5, 0.45), Color("b8955a") if i % 2 == 0 else Color("a8854c"))
		n += 1
		px += rng.randf_range(8.0, 12.0)
