extends RefCounted
# The field crossroads (x = JUNCTION_X) as a place, not just two crossing tracks: a wayside shrine between two old limes on the far
# corner, a wooden signpost with arrows that can be read against the sunset, a milk-churn stand with a bench where the JZD lorry
# used to pick up the churns, puddles and a grassy middle strip in the side track, and a bicycle thrown into the ditch with a bag
# beside it (somebody from the JZD ran for it). Everything stands off the z = 0 travel lane and out of the side track's mouth.
const Scenery = preload("res://scripts/part2/zones/fields_scenery.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")

static var _hx := 0.0      # added to a local x to sample the terrain (the junction patch is built around x = 0)

static func _y(x: float, z: float) -> float:
	return Nature.height(x + _hx, z, Dressing.AMP_F)

# j: the junction's x in k's coordinates; terrain_x: its x on the terrain (Part2._build_junction builds the patch around 0 at x 1450).
static func build(k: Part2Kit, j: float, terrain_x := 1450.0) -> void:
	_hx = terrain_x - j
	_shrine_and_limes(k, j)
	_signpost(k, j)
	_churn_stand(k, j)
	_side_track(k, j)
	_bicycle(k, j)

# Far left corner: the shrine (boží muka) with a lime on each side, a landmark seen from far along the road.
static func _shrine_and_limes(k: Part2Kit, j: float) -> void:
	var sx := j - 9.0      # behind the old orbit sign (x - 5, a 5.4 m board along z) and clear of the fence row at z = -8
	var sz := -5.6
	k.prop("shrine", Vector3(sx, _y(sx, sz), sz), 1.7, 12.0)
	for p in [Vector2(j - 11.6, -4.2), Vector2(j - 7.6, -11.5)]:
		var tree := k.prop("oak2", Vector3(p.x, _y(p.x, p.y), p.y), 1.35, randf_range(0.0, 360.0))
		if tree == null:
			k.prop("oak", Vector3(p.x, _y(p.x, p.y), p.y), 1.35, randf_range(0.0, 360.0))
	var ck := Scenery._chunk(k, "KrizovatkaMuka")
	# a ring of trodden earth and a few wild flowers at the foot of the shrine
	ck.box(Vector3(sx, _y(sx, sz) + 0.03, sz), Vector3(2.6, 0.04, 2.6), Color("7d6a48"))
	for i in 9:
		var a := TAU * i / 9.0
		var fx := sx + cos(a) * 1.5
		var fz := sz + sin(a) * 1.5
		ck.box(Vector3(fx, _y(fx, fz) + 0.12, fz), Vector3(0.12, 0.24, 0.12), [Color("e6d24a"), Color("f2f0e8"), Color("c94a8a")][i % 3])
	Scenery._merge(ck)

# Near right corner: a wooden post with three arrow boards, cream with dark letters, facing the camera so they read in the low sun.
static func _signpost(k: Part2Kit, j: float) -> void:
	var px := j + 3.4
	var pz := -2.3
	var py := _y(px, pz)
	var ck := Scenery._chunk(k, "KrizovatkaRozcestnik")
	ck.cyl(Vector3(px, py + 1.4, pz), 0.07, 2.8, Color("5c4630"), false)
	ck.box(Vector3(px, py + 2.84, pz), Vector3(0.22, 0.08, 0.22), Color("3e2f20"))      # the little cap
	var boards := [["↑  JZD Rudý říjen  3 km", 2.45, 0.35, 1], ["↑  Les  1 km", 2.0, 0.0, 1], ["←  Obec  2 km", 1.55, -0.35, -1]]
	for b in boards:
		var y: float = py + float(b[1])
		var off: float = float(b[2])
		ck.box(Vector3(px + off, y, pz + 0.09), Vector3(1.75, 0.34, 0.06), Color("e9dcb4"), Color("e9dcb4"), 0.12)      # a faint glow: readable against the sun
		ck.box(Vector3(px + off + 0.9 * float(b[3]), y, pz + 0.09), Vector3(0.18, 0.24, 0.06), Color("e9dcb4"), Color("e9dcb4"), 0.12)      # the arrow tip
		ck.box(Vector3(px + off, y - 0.19, pz + 0.09), Vector3(1.75, 0.03, 0.065), Color("8a6a3e"))      # the board's lower lath
		k.label(String(b[0]), Vector3(px + off, y, pz + 0.135), 52, 0.0042, Color("2e3328"), Color("e9dcb4"))
	Scenery._merge(ck)

# Further right: the plank stand the churns were left on for the morning pick-up, three churns and a bench.
static func _churn_stand(k: Part2Kit, j: float) -> void:
	var cx := j + 7.2
	var cz := -2.9
	var cy := _y(cx, cz)
	var ck := Scenery._chunk(k, "KrizovatkaKonve")
	ck.box(Vector3(cx, cy + 0.82, cz), Vector3(2.2, 0.1, 1.0), Color("8b6a44"))      # the platform, at lorry-bed height
	for dx in [-0.95, 0.95]:
		for dz in [-0.38, 0.38]:
			ck.box(Vector3(cx + dx, cy + 0.4, cz + dz), Vector3(0.12, 0.8, 0.12), Color("5f4730"))
	ck.box(Vector3(cx, cy + 0.42, cz - 0.38), Vector3(2.0, 0.08, 0.06), Color("5f4730"))      # a brace
	Scenery._merge(ck)
	for i in 3:
		k.prop("milk_churn", Vector3(cx - 0.65 + i * 0.62, cy + 0.87, cz + (0.08 if i == 1 else -0.1)), 0.9, randf_range(0, 360), true, false)
	k.prop("milk_churn", Vector3(cx + 1.6, cy, cz + 0.5), 0.9, 40.0, true, false)      # one knocked over by the stand? stands beside it
	k.prop("bench", Vector3(cx + 3.6, _y(cx + 3.6, cz - 0.2), cz - 0.2), 1.0, 0.0)

# The side track running into the depth: a grassy strip between the ruts and two puddles that mirror the sky.
static func _side_track(k: Part2Kit, j: float) -> void:
	var ck := Scenery._chunk(k, "KrizovatkaKoleje")
	for i in 18:      # broken tufts, muted to the dry verge colour
		var z := -4.8 - i * 2.8 + randf_range(-0.4, 0.4)
		ck.box(Vector3(j + randf_range(-0.1, 0.1), _y(j, z) + 0.1, z), Vector3(randf_range(0.35, 0.55), 0.03, randf_range(1.2, 2.2)), [Color("6e7a46"), Color("7a8150"), Color("66713f")][i % 3])
	Scenery._merge(ck)
	var water := StandardMaterial3D.new()      # dark, glossy, a little see-through: wet mud with the sky in it
	water.albedo_color = Color(0.24, 0.27, 0.31, 0.82)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.metallic = 0.25
	water.roughness = 0.04
	for p in [Vector3(j - 1.45, 0, -7.5), Vector3(j + 1.5, 0, -13.0), Vector3(j - 1.4, 0, -21.0)]:
		var mi := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = randf_range(0.35, 0.5)
		disc.bottom_radius = disc.top_radius
		disc.height = 0.01
		mi.mesh = disc
		mi.material_override = water
		mi.scale = Vector3(0.8, 1.0, 1.9)      # long along the rut
		mi.position = Vector3(p.x, _y(p.x, p.z) + 0.085, p.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.root.add_child(mi)

# Front left, in the ditch: a red bicycle on its side and a dropped canvas bag - somebody fled towards the village.
static func _bicycle(k: Part2Kit, j: float) -> void:
	var bx := j - 11.0
	var bz := 2.9
	var by := _y(bx, bz) + 0.04
	var ck := Scenery._chunk(k, "KrizovatkaKolo")
	for dx in [-0.52, 0.52]:      # the wheels, lying flat: dark tyre, lighter rim
		ck.cyl(Vector3(bx + dx, by, bz), 0.34, 0.04, Color("232323"), false)
		ck.cyl(Vector3(bx + dx, by + 0.025, bz), 0.27, 0.03, Color("9da2a6"), false)
	ck.box(Vector3(bx, by + 0.05, bz), Vector3(1.05, 0.04, 0.05), Color("b8322a"))      # the frame
	ck.box(Vector3(bx - 0.15, by + 0.05, bz - 0.18), Vector3(0.6, 0.04, 0.05), Color("b8322a")).rotation.y = 0.6
	ck.box(Vector3(bx + 0.45, by + 0.07, bz - 0.25), Vector3(0.06, 0.04, 0.5), Color("3a3a3a"))      # the handlebar
	ck.box(Vector3(bx - 0.3, by + 0.08, bz - 0.12), Vector3(0.24, 0.06, 0.12), Color("2b2b2b"))      # the saddle
	ck.box(Vector3(bx + 1.3, _y(bx + 1.3, bz + 0.3) + 0.12, bz + 0.3), Vector3(0.42, 0.24, 0.2), Color("7b6a45")).rotation.y = 0.4      # the bag
	Scenery._merge(ck)
