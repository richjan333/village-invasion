class_name Level
extends Node3D
# Builds the whole first level in code: bedroom intro, then three zones
# (street, rooftops/scaffolds, village square) and the gate at the end.

const ZONES := [
	{"name": "POKOJ", "x0": -17.5, "x1": 0.0},
	{"name": "ULICE", "x0": 0.0, "x1": 136.0},
	{"name": "STŘECHY", "x0": 136.0, "x1": 210.0},
	{"name": "NÁVES", "x0": 210.0, "x1": 353.0},
]
const MIN_X := -17.0
const MAX_X := 352.0
const END_X := 345.0
const GROUND_DIRT := Color(0.42, 0.30, 0.27)
const GROUND_GRASS := Color(0.30, 0.33, 0.30)

var bed_pos := Vector3(-12.5, 0.0, 0.0)
var gun_pos := Vector3(-3.2, 1.35, 0.0)
var gun_node: Node3D
var siren_mat: ShaderMaterial
var siren_light: OmniLight3D
var ships: Array[Node3D] = []
var _clock := 0.0

func zone_at(x: float) -> int:
	for i in ZONES.size():
		if x >= ZONES[i].x0 and x < ZONES[i].x1:
			return i
	return ZONES.size() - 1

func build() -> void:
	Game.level_min_x = MIN_X
	Game.level_max_x = MAX_X
	_ground()
	_bedroom()
	_street()
	_alley(0.0)
	_roofs(60.0)
	_yards(0.0)
	_square(120.0)
	_dress_windows()
	_backdrop()
	_walls()

# ------------------------------------------------------------------ helpers

func _box(pos: Vector3, size: Vector3, color: Color, emission := Color.BLACK, energy := 0.0, outline := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Art.toon(color, emission, energy, outline)
	mi.position = pos
	add_child(mi)
	return mi

func _solid(center: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.position = center
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	add_child(b)
	return b

func _prop(model: String, pos: Vector3, scale_f := 1.0, outline := true) -> Node3D:
	var m := Art.model(model, outline)
	if m == null:
		return null
	m.position = pos
	m.scale = Vector3.ONE * scale_f
	add_child(m)
	return m

func _npc(model: String, armed: bool, mode: String, pos: Vector3, face := 1) -> void:
	var n := Npc.new()
	n.setup(model, armed, mode, face)
	n.position = pos
	add_child(n)

var _houses: Array = []          # [model, x]
var _used_windows := {}          # "x|wx" -> true (windows with a villager)

func _house(model: String, hx: float) -> void:
	_prop(model, Vector3(hx, 0, -1.5))
	_houses.append([model, hx])

# NPC in a window: x offset is the window's local x (see tools/make_assets.py).
func _window_npc(hx: float, wx: float, model: String, armed := true, face := 1) -> void:
	_used_windows["%.1f|%.1f" % [hx, wx]] = true
	_npc(model, armed, "window", Vector3(hx + wx, 1.04, -1.15), face)

# Sandbag/plank barricade standing in front of the hero's plane; villagers
# crouch behind it. A crouching hero in its x range counts as covered.
func _barricade(model: String, x: float, villagers: Array) -> void:
	_prop(model, Vector3(x, 0, 0.95))
	var half := 1.45 if model == "sandbags" else 1.35
	Game.covers.append(Vector2(x - half, x + half))
	var i := 0
	for v in villagers:
		var off := (i - (villagers.size() - 1) / 2.0) * 1.0
		_npc(v[0], v[1], "cover", Vector3(x + off, 0, 0.2), v[2] if v.size() > 2 else 1)
		i += 1

func _platform(x0: float, x1: float, top: float, villagers: Array = []) -> void:
	var len := x1 - x0
	var cx := (x0 + x1) / 2.0
	_box(Vector3(cx, top - 0.175, 0), Vector3(len, 0.35, 3.0), Color(0.55, 0.36, 0.22), Color.BLACK, 0.0, true)
	_box(Vector3(cx, top - 0.03, 1.53), Vector3(len, 0.06, 0.08), Color(1.0, 0.25, 0.85), Color(1.0, 0.25, 0.85), 3.0)
	_solid(Vector3(cx, top - 0.175, 0), Vector3(len, 0.35, 3.0))
	for px in [x0 + 0.3, x1 - 0.3]:
		_box(Vector3(px, (top - 0.35) / 2.0, -1.2), Vector3(0.22, top - 0.35, 0.22), Color(0.36, 0.23, 0.14))
	if villagers.size() > 0:
		_prop("fence", Vector3(cx, top, -0.35), len / 2.1)
		var i := 0
		for v in villagers:
			var off := (i - (villagers.size() - 1) / 2.0) * 3.0
			_npc(v[0], v[1], "cover", Vector3(cx + off, top, -0.9), v[2] if v.size() > 2 else 1)
			i += 1

func _crate(x: float, size := 1.0, y := 0.0) -> void:
	_prop("crate" if size >= 1.0 else "crate_small", Vector3(x, y, 0))
	_solid(Vector3(x, y + size / 2.0, 0), Vector3(size, size, 1.0))

func _lamp(x: float) -> void:
	_prop("lamp", Vector3(x, 0, 1.8))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.light_energy = 1.2
	l.omni_range = 7.0
	l.position = Vector3(x + 0.6, 2.8, 1.8)
	add_child(l)

# ------------------------------------------------------------------ pieces

func _ground() -> void:
	# playable road + collision
	_box(Vector3((MIN_X + MAX_X + 2) / 2.0, -0.2, 3.8), Vector3(MAX_X - MIN_X + 40, 0.4, 10.4), GROUND_DIRT)
	_box(Vector3((MIN_X + MAX_X) / 2.0, -0.2, -48.0), Vector3(MAX_X - MIN_X + 200, 0.4, 93.0), GROUND_GRASS)
	_solid(Vector3((MIN_X + MAX_X) / 2.0, -1.0, 0), Vector3(MAX_X - MIN_X + 20, 2.0, 6.0))
	# painted dashes down the road for readability of movement
	var x := -3.0
	while x < MAX_X:
		_box(Vector3(x, 0.005, 2.6), Vector3(1.6, 0.01, 0.16), Color(0.7, 0.55, 0.45))
		x += 5.0

func _walls() -> void:
	_solid(Vector3(MIN_X - 0.5, 4, 0), Vector3(1, 10, 6))
	_solid(Vector3(MAX_X + 0.5, 4, 0), Vector3(1, 10, 6))

func _bedroom() -> void:
	var wood := Color(0.50, 0.33, 0.22)
	_box(Vector3(-8.75, 0.02, 1.0), Vector3(17.5, 0.06, 5.2), wood)
	_box(Vector3(-8.75, 2.3, -1.65), Vector3(17.5, 4.6, 0.2), Color(0.78, 0.66, 0.55))
	_box(Vector3(-8.75, 0.2, -1.52), Vector3(17.5, 0.4, 0.08), Color(0.42, 0.28, 0.2))
	_box(Vector3(MIN_X - 0.1, 2.3, 0.4), Vector3(0.3, 4.6, 4.4), Color(0.7, 0.58, 0.48))
	# doorway: lintel + frame posts
	_box(Vector3(-0.1, 3.7, 0.3), Vector3(0.5, 1.8, 4.4), Color(0.7, 0.58, 0.48))
	for z in [-1.6, 1.8]:
		_box(Vector3(-0.1, 1.4, z), Vector3(0.5, 2.8, 0.35), Color(0.55, 0.4, 0.3), Color.BLACK, 0.0, true)
	# bed, nightstand, wardrobe, poster, window with siren glow
	_prop("bed", bed_pos)
	_prop("nightstand", Vector3(-10.7, 0, -0.9))
	_prop("wardrobe", Vector3(-5.6, 0, -1.25))
	_prop("poster", Vector3(-8.2, 2.35, -1.5))
	_prop("boombox", Vector3(-2.0, 0, -1.0), 1.2)
	siren_mat = Art.toon(Color(0.2, 0.1, 0.1), Color(1, 0.1, 0.1), 2.0, false).duplicate()
	var win := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.0, 1.5, 0.06)
	win.mesh = bm
	win.material_override = siren_mat
	win.position = Vector3(-6.2, 2.6, -1.52)
	add_child(win)
	_box(Vector3(-6.2, 2.6, -1.5), Vector3(2.3, 1.8, 0.05), Color(0.95, 0.92, 0.85))
	win.position.z = -1.46
	siren_light = OmniLight3D.new()
	siren_light.position = Vector3(-6.0, 3.0, 1.5)
	siren_light.omni_range = 14.0
	siren_light.light_energy = 2.0
	add_child(siren_light)
	# the flintlock waiting on the wall pegs
	gun_node = _prop("flintlock", gun_pos, 1.0)
	if gun_node:
		gun_node.rotation.z = deg_to_rad(8)
	_box(Vector3(gun_pos.x, gun_pos.y - 0.25, -1.45), Vector3(1.3, 0.12, 0.2), Color(0.35, 0.22, 0.14))

func _street() -> void:
	var hs := [[6, "house_a"], [15, "house_b"], [25, "shop_a"], [36, "house_c"], [47, "house_d"], [57, "house_a"], [68, "house_b"]]
	for h in hs:
		_house(h[1], h[0])
	_window_npc(15, -1.9, "villager_cap")
	_window_npc(36, 0.0, "villager_scarf")
	_window_npc(47, -1.9, "villager_old", false)
	_window_npc(47, 0.0, "villager_cap")
	_window_npc(68, -1.9, "villager_scarf")
	_window_npc(25, 1.9, "villager_old", false)
	_barricade("sandbags", 20, [["villager_scarf", true]])
	_barricade("planks", 31, [["villager_cap", true]])
	_barricade("sandbags", 43, [["villager_old", false], ["villager_cap", true]])
	_barricade("sandbags", 62, [["villager_scarf", true]])
	_crate(10.5)
	_crate(27.5)
	_crate(38.5, 0.6)
	_prop("car_teal", Vector3(52, 0, 0))
	_solid(Vector3(52, 0.525, 0), Vector3(3.4, 1.05, 1.7))
	_prop("barrel", Vector3(66, 0, 0))
	_solid(Vector3(66, 0.45, 0), Vector3(0.7, 0.9, 0.7))
	_prop("barrel", Vector3(8.3, 0, 0.9))
	for x in [12.0, 34.0, 56.0]:
		_lamp(x)
	_prop("antenna", Vector3(73, 0, -3.0))

func _alley(o: float) -> void:
	var hs := [[82, "house_d"], [92, "house_c"], [102, "shop_a"], [113, "house_b"], [124, "house_a"]]
	for h in hs:
		_house(h[1], h[0] + o)
	_window_npc(92 + o, -1.9, "villager_cap")
	_window_npc(102 + o, 0.0, "villager_scarf")
	_window_npc(124 + o, 0.0, "villager_cap")
	_window_npc(113 + o, 0.0, "villager_old", false)
	_barricade("sandbags", 88 + o, [["villager_cap", true]])
	_barricade("planks", 98 + o, [["villager_scarf", true]])
	_barricade("sandbags", 108 + o, [["villager_old", false], ["villager_cap", true]])
	_barricade("planks", 118 + o, [["villager_cap", true]])
	_barricade("sandbags", 129 + o, [["villager_scarf", true], ["villager_cap", true]])
	_crate(94.0 + o)
	_crate(95.1 + o, 0.6)
	_prop("barrel", Vector3(104 + o, 0, 0))
	_solid(Vector3(104 + o, 0.45, 0), Vector3(0.7, 0.9, 0.7))
	_prop("car_pink", Vector3(112 + o - 4.0, 0, 0))
	_solid(Vector3(112 + o - 4.0, 0.525, 0), Vector3(3.4, 1.05, 1.7))
	_crate(122.0 + o, 0.6)
	for x in [90.0, 110.0, 130.0]:
		_lamp(x + o)

func _yards(o: float) -> void:
	var hs := [[215, "house_a"], [226, "house_d"], [237, "house_b"], [248, "shop_a"], [259, "house_c"]]
	for h in hs:
		_house(h[1], h[0] + o)
	_window_npc(226 + o, -1.9, "villager_scarf")
	_window_npc(248 + o, 0.0, "villager_cap")
	_window_npc(248 + o, 1.9, "villager_old", false)
	_window_npc(259 + o, 0.0, "villager_scarf")
	_barricade("sandbags", 220 + o, [["villager_cap", true]])
	_barricade("planks", 232 + o, [["villager_scarf", true]])
	_barricade("sandbags", 243 + o, [["villager_cap", true], ["villager_scarf", true]])
	_barricade("planks", 254 + o, [["villager_cap", true]])
	_barricade("sandbags", 264 + o, [["villager_scarf", true], ["villager_old", false]])
	_prop("car_teal", Vector3(237 + o - 6.0, 0, 0))
	_solid(Vector3(237 + o - 6.0, 0.525, 0), Vector3(3.4, 1.05, 1.7))
	_crate(227.5 + o)
	_crate(250.0 + o, 0.6)
	_prop("well", Vector3(258 + o - 7.0, 0, 0))
	_solid(Vector3(258 + o - 7.0, 0.45, 0), Vector3(1.6, 0.9, 1.6))
	for x in [218.0, 240.0, 262.0]:
		_lamp(x + o)

func _roofs(o: float) -> void:
	var hs := [[80, "house_c"], [91, "house_a"], [103, "house_d"], [115, "house_b"], [127, "house_a"], [139, "house_c"]]
	for h in hs:
		_house(h[1], h[0] + o)
	_prop("car_pink", Vector3(82 + o, 0, 0))
	_solid(Vector3(82 + o, 0.525, 0), Vector3(3.4, 1.05, 1.7))
	_prop("fence", Vector3(105 + o, 0, 0))
	_solid(Vector3(105 + o, 0.5, 0), Vector3(2.0, 1.0, 0.6))
	_crate(100.5 + o)
	_crate(113.0 + o, 0.6)
	_platform(86 + o, 90 + o, 1.1)
	_platform(92 + o, 96 + o, 2.2)
	_platform(98 + o, 112 + o, 3.3, [["villager_cap", true], ["villager_scarf", true]])
	_platform(114 + o, 118 + o, 2.2)
	_platform(120 + o, 124 + o, 1.1)
	_window_npc(127 + o, 0.0, "villager_scarf")
	_window_npc(139 + o, -1.9, "villager_cap")
	_barricade("sandbags", 130 + o, [["villager_cap", true], ["villager_old", false]])
	_barricade("planks", 143 + o, [["villager_scarf", true]])
	_lamp(85 + o)
	_lamp(125 + o)
	_lamp(146 + o)
	_prop("antenna", Vector3(148 + o, 0, -3.0))

func _square(o: float) -> void:
	var hs := [[155, "house_c"], [166, "shop_a"], [178, "house_a"], [191, "house_d"], [203, "shop_a"], [213, "house_b"]]
	for h in hs:
		_house(h[1], h[0] + o)
	_window_npc(166 + o, 0.0, "villager_cap")
	_window_npc(191 + o, -1.9, "villager_scarf")
	_window_npc(203 + o, 1.9, "villager_cap")
	_window_npc(213 + o, 0.0, "villager_old", false)
	_window_npc(213 + o, -1.9, "villager_scarf")
	_prop("car_pink", Vector3(160 + o, 0, 0))
	_solid(Vector3(160 + o, 0.525, 0), Vector3(3.4, 1.05, 1.7))
	_barricade("sandbags", 172 + o, [["villager_cap", true], ["villager_scarf", true]])
	_prop("well", Vector3(186 + o, 0, 0), 1.0)
	_solid(Vector3(186 + o, 0.45, 0), Vector3(1.6, 0.9, 1.6))
	_barricade("planks", 196 + o, [["villager_cap", true]])
	_barricade("sandbags", 208 + o, [["villager_scarf", true], ["villager_cap", true]])
	_crate(180.5 + o)
	_crate(199.0 + o, 0.6)
	_prop("car_teal", Vector3(218 + o, 0, 0))
	_solid(Vector3(218 + o, 0.525, 0), Vector3(3.4, 1.05, 1.7))
	for x in [162.0, 185.0, 210.0]:
		_lamp(x + o)
	_prop("gate", Vector3(END_X, 0, 0))

# Free windows get a glowing CRT set on the sill: cassette-punk dressing.
func _dress_windows() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for h in _houses:
		var slots := [0.0, 1.9] if h[0] == "shop_a" else [-1.9, 0.0]
		for wx in slots:
			if _used_windows.has("%.1f|%.1f" % [h[1], wx]) or rng.randf() < 0.35:
				continue
			_prop("crt", Vector3(h[1] + wx, 1.04, -1.25), 1.15)

func _backdrop() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var x := -40.0
	while x < MAX_X + 80.0:
		var h := _prop("hill", Vector3(x, -1.0, -52.0 - rng.randf() * 16.0), rng.randf_range(1.0, 1.9), false)
		if h:
			h.scale = Vector3(rng.randf_range(1.2, 2.0), rng.randf_range(0.8, 1.6), 2.0)
		x += rng.randf_range(32.0, 48.0)
	x = -14.0
	while x < MAX_X + 10.0:
		var m := "pine" if rng.randf() < 0.55 else "oak"
		_prop(m, Vector3(x + rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-6.5, -4.6)), rng.randf_range(0.8, 1.45))
		x += rng.randf_range(3.5, 7.5)
	for sx in [28.0, 118.0, 205.0]:
		var s := _prop("mothership", Vector3(sx, 27.0, -80.0), 2.0, false)
		if s:
			ships.append(s)

func _process(delta: float) -> void:
	_clock += delta
	for i in ships.size():
		ships[i].position.x += delta * (0.5 + i * 0.15)
		ships[i].rotation.y = sin(_clock * 0.3 + i) * 0.05
	if siren_mat and Game.state == Game.State.INTRO:
		var phase := int(_clock * 2.0) % 2 == 0
		var c := Color(1.0, 0.12, 0.1) if phase else Color(0.15, 0.3, 1.0)
		siren_mat.set_shader_parameter("emission_color", Vector3(c.r, c.g, c.b))
		siren_light.light_color = c
	elif siren_light:
		siren_light.light_energy = lerpf(siren_light.light_energy, 0.4, delta)
	if gun_node and gun_node.visible:
		gun_node.position.y = gun_pos.y + sin(_clock * 2.5) * 0.06
