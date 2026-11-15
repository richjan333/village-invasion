extends RefCounted
# Drobné příběhy podél cesty. Každá skupina má vlastní krátké bounds;
# žádná dekorace nepřidává kolizi ani světlo do bojového koridoru.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const Density = preload("res://scripts/part2/zones/detail_pass.gd")
const STONE := Color("8c9285")
const IRON := Color("48575a")
const RUST := Color("94674e")
const PAPER := Color("dfcfaa")
const RED := Color("8a443c")
const LEAF := Color("62754c")

static func estate(k: Part2Kit) -> void:
	Density.estate(k)
	for i in 4:
		var x := 1027.0 + i * 40
		var d := Life.chunk(k, "EstateStreetDetail%d" % i)
		# Vstupní dvorek, záhony a vývěska: rozpoznatelné věci v dosahu kamery.
		for dx in [-3.0, 3.0]:
			d.box(Vector3(x + dx, 0.23, -5.2), Vector3(2.8, 0.46, 1.1), STONE)
			d.box(Vector3(x + dx, 0.47, -5.2), Vector3(2.55, 0.04, 0.85), Color("4d4a37"))
			for flower in 5:
				d.cyl(Vector3(x + dx - 1 + flower * 0.5, 0.64, -5.2), 0.035, 0.35, LEAF, false)
				d.box(Vector3(x + dx - 1 + flower * 0.5, 0.84, -5.2), Vector3(0.18, 0.15, 0.18), PAPER if flower % 2 else RED)
		_notice(d, x, -5.2, ["DOMOVNÍ DŮVĚRNÍK\nDŮVĚŘUJ, ALE ZAPISUJ", "BRIGÁDA V SOBOTU\nÚČAST DOBROVOLNĚ POVINNÁ", "ZTRÁTY A NÁLEZY\nKONEV NALEZENA. STÁDO NIKOLIV.", "ZAVÍREJTE DVEŘE\nTEPLO NENÍ NA VÝVOZ"][i])
		# Skříň rozvodu, okap a zapomenutá přepravka.
		d.box(Vector3(x + 8, 0.65, -4), Vector3(0.7, 1.3, 0.42), IRON)
		d.box(Vector3(x + 8, 0.8, -3.77), Vector3(0.34, 0.3, 0.035), PAPER)
		d.prop("crate_small", Vector3(x + 9.2, 0, -4.5), 0.55, 17, false, false)
		Life.finish(d)
		_verge(k, x - 17, 32, -6.8, false)
	# Druhá řada domů je střídmá a bez stínů; mezi blízkými bloky zůstane hloubka.
	for i in 3:
		var d := Life.chunk(k, "EstateRearBlock%d" % i)
		var x := 1040.0 + i * 51
		d.prop("panelak_t6", Vector3(x, -0.3, -34), 0.85, 0, false, false)
		for dx in [-7, 4, 13]:
			d.prop("oak2", Vector3(x + dx, 0, -25), 1.25, dx * 12, false, false)
		Life.finish(d)

static func industry(k: Part2Kit) -> void:
	Density.industry(k)
	_transition(k, 1168, Color("727477"), Color("4b4e4d"))
	for i in 3:
		var x: float = [1185.0, 1248.0, 1314.0][i]
		var d := Life.chunk(k, "IndustryWorkstation%d" % i)
		# Soustruh: vřeteník, lože, suport, ruční kola a zadní ochranný plech.
		for dx in [-2.2, 2.2]:
			d.box(Vector3(x + dx, 0.6, -5.7), Vector3(1.1, 1.2, 1.7), IRON)
		d.box(Vector3(x, 1.2, -5.7), Vector3(5.6, 0.3, 1.2), STONE)
		d.box(Vector3(x - 1.8, 1.85, -5.7), Vector3(1.4, 1.1, 1.5), Color("567e77"))
		d.cyl(Vector3(x, 1.8, -5.7), 0.24, 3.1, STONE)
		d.box(Vector3(x + 0.4, 1.5, -5.4), Vector3(0.8, 0.3, 1.3), RUST)
		for dx in [-1.8, 0.4]:
			var wheel := d.cyl(Vector3(x + dx, 1.35, -4.75), 0.22, 0.09, IRON, false)
			wheel.rotation_degrees.x = 90
			d.box(Vector3(x + dx + 0.14, 1.35, -4.65), Vector3(0.1, 0.12, 0.15), PAPER)
		d.box(Vector3(x, 0.02, -3.6), Vector3(6.4, 0.025, 0.12), Color("bba258"))
		d.label("STROJ %02d / NEOPRAVOVAT ZA CHODU" % (i + 1), Vector3(x, 2.7, -5.3), 40, 0.0035, PAPER)
		# Nářaďová stěna má siluety klíčů, nikoliv další textovou plochu.
		d.box(Vector3(x + 6, 1.8, -7.4), Vector3(2.8, 1.4, 0.12), RUST)
		for tool in 5:
			d.box(Vector3(x + 5 + tool * 0.45, 1.8, -7.28), Vector3(0.07, 0.65 - tool * 0.06, 0.05), STONE)
			d.box(Vector3(x + 5 + tool * 0.45, 2.1 - tool * 0.03, -7.28), Vector3(0.22, 0.12, 0.05), STONE)
		Life.finish(d)
	for i in 3:
		var x: float = [1219.0, 1276.0, 1339.0][i]
		var d := Life.chunk(k, "IndustryService%d" % i)
		_notice(d, x, -6.3, ["BEZPEČNOST PRÁCE\nÚRAZY HLASTE PŘEDEM", "ENERGIE PRO PLÁN\nNE PRO NEZNÁMÉ ODBĚRATELE", "KONEC ZÁVODU\nPLÁN POKRAČUJE PŘES POLE →"][i])
		for j in 4:
			d.cyl(Vector3(x + 4, 0.35 + j * 0.28, -5.5), 0.13, 4.2 - j * 0.4, IRON)
		for dx in [-1.5, 1.5]:
			d.box(Vector3(x + 4 + dx, 0.2, -5.5), Vector3(0.16, 0.4, 1.0), RUST)
		Life.finish(d)

static func fields(k: Part2Kit) -> void:
	Density.fields(k)
	_transition(k, 1348, Color("4b4e4d"), Color("9a8860"))
	# Nepřekročit ±35 m kolem otočky; její obě kopie spravuje Part2.
	for x in [1354.0, 1382.0, 1500.0, 1528.0]:
		_verge(k, x, 16, -3.1, true)
		var d := Life.chunk(k, "FieldsDrain%d" % int(x))
		d.box(Vector3(x + 5, 0.04, -4.4), Vector3(9, 0.06, 1.5), Color("4c6046"))
		for dx in [-4.0, 4.0]:
			d.box(Vector3(x + 5 + dx, 0.35, -4.4), Vector3(0.35, 0.7, 2), STONE)
		# Malý můstek přes příkop, s otvorem místo jednolité krychle.
		d.box(Vector3(x + 5, 0.46, -4.4), Vector3(8.5, 0.18, 2.1), Color("827b64"))
		d.cyl(Vector3(x + 10, 0.6, -3.1), 0.1, 1.2, PAPER, false)
		d.cyl(Vector3(x + 10, 0.94, -3.1), 0.105, 0.22, RED, false)
		Life.finish(d)
	# Oddělené bounds: trim dvou rámců nesmí odstranit obě cedule naráz.
	for entry in [[1362.0, -5.5, "LÁN VZORNÉ SPOLUPRÁCE\nNEŠLAPAT DO VÝNOSŮ"], [1537.0, -4.1, "LESNÍ ÚSEK →\nNOČNÍ KLID PLATÍ I PRO TECHNIKU"]]:
		var d := Life.chunk(k, "FieldsCooperativeBoard%d" % int(entry[0]))
		_notice(d, float(entry[0]), float(entry[1]), String(entry[2]))
		Life.finish(d)

static func forest(k: Part2Kit) -> void:
	Density.forest(k)
	_transition(k, 1548, Color("9a8860"), Color("8a8070"))
	for i in 6:
		var x := 1550.0 + i * 30
		_verge(k, x, 26, -3.8, true)
		var d := Life.chunk(k, "ForestTrailDetail%d" % i)
		# Kořeny, houby a odštípnutá kůra dávají trati měřítko.
		for j in 4:
			var p := Vector3(x + 3 + j * 6, 0, -3.2 - (j % 2) * 1.1)
			for dx in [-0.22, 0.18]:
				d.cyl(p + Vector3(dx, 0.14, 0), 0.045, 0.28, PAPER, false)
				d.cyl(p + Vector3(dx, 0.29, 0), 0.15, 0.08, RUST, false)
			var branch := d.box(p + Vector3(0.8, 0.13, -0.6), Vector3(1.5, 0.14, 0.18), IRON)
			branch.rotation_degrees.y = 24 + j * 17
		Life.finish(d)
	var d := Life.chunk(k, "ForestRangerStand")
	# Posed je hluboko za cestou, před řídkou druhou řadou stromů.
	for dx in [-1.5, 1.5]:
		for z in [-12.5, -15.5]:
			Life.beam(d, Vector3(1640 + dx, 0, z), Vector3(1640 + dx * 0.65, 4.7, z), 0.17, RUST)
	d.box(Vector3(1640, 4.7, -14), Vector3(3.8, 0.2, 3.8), RUST)
	d.box(Vector3(1640, 5.4, -15.5), Vector3(3.5, 1.4, 0.18), IRON)
	for dx in [-1.7, 1.7]:
		d.box(Vector3(1640 + dx, 5.4, -14), Vector3(0.15, 1.4, 3), IRON)
	d.box(Vector3(1640, 6.4, -14), Vector3(4.3, 0.2, 4.2), IRON)
	for y in 12:
		d.box(Vector3(1640, 0.3 + y * 0.36, -12), Vector3(0.8, 0.07, 0.1), PAPER)
	for dx in [-0.45, 0.45]:
		Life.beam(d, Vector3(1640 + dx, 0, -11.8), Vector3(1640 + dx, 4.7, -12.5), 0.09, RUST)
	_notice(d, 1556, -4.6, "LESNÍ SPRÁVA LHOTA\nCO NEZNÁTE, NESBÍREJTE")
	Life.finish(d)
	_mushroom_gag(k)

static func jzd(k: Part2Kit) -> void:
	Density.jzd(k)
	_transition(k, 1728, Color("8a8070"), Color("777b76"))
	for i in 8:
		var x := 1735.0 + i * 27
		var d := Life.chunk(k, "JzdServiceDetail%d" % i)
		# Záplaty betonu, patníky a hadice zůstávají za bojovými siluetami.
		d.box(Vector3(x, 0.07, -3.5), Vector3(4.1, 0.03, 1.3), Color("60685f"))
		for j in 4:
			d.box(Vector3(x - 1.3 + j * 0.8, 0.09, -3.5), Vector3(0.04, 0.02, 1.2), IRON)
		for dx in [-2.8, 2.8]:
			d.cyl(Vector3(x + dx, 0.48, -4.1), 0.12, 0.96, PAPER, false)
			d.cyl(Vector3(x + dx, 0.65, -4.1), 0.125, 0.18, RED, false)
		# Prázdné konve u svozové trasy opakují motiv D1.
		if i < 4:
			for j in 3:
				_milk_can(d, Vector3(x + j * 0.5, 0, -5.7))
		Life.finish(d)
	var d := Life.chunk(k, "JzdMilkCooling")
	d.box(Vector3(1776, 1.6, -12), Vector3(13, 3.2, 6), STONE)
	d.box(Vector3(1776, 3.3, -12), Vector3(13.8, 0.22, 6.8), IRON)
	d.box(Vector3(1773, 1.25, -8.94), Vector3(2.4, 2.5, 0.12), RED)
	d.box(Vector3(1778, 1.9, -8.94), Vector3(3.5, 1.1, 0.1), Color("ada986"))
	d.label("CHLAZENÍ MLÉKA", Vector3(1776, 3.75, -8.8), 56, 0.004, PAPER)
	# Nerezový tank a ventily, bez nových světel a průhlednosti.
	d.cyl(Vector3(1783, 1.4, -8.1), 1.1, 2.8, STONE, false)
	for y in [0.25, 2.5]:
		d.cyl(Vector3(1783, y, -8.1), 1.15, 0.12, IRON, false)
	Life.beam(d, Vector3(1783, 0.6, -6.95), Vector3(1786, 0.6, -6.95), 0.14, STONE)
	d.label("VÝKUP: 80 KUSŮ\nDODÁNO: 0 LITRŮ\nODCHYLKA: V MEZÍCH PLÁNU", Vector3(1778, 1.9, -8.8), 40, 0.003, IRON)
	Life.finish(d)
	for i in 3:
		var x := 1850.0 + i * 30
		var c := Life.chunk(k, "JzdLoadingBay%d" % i)
		# Čísla stání pomáhají orientaci při postupu mezi třemi uzly.
		c.box(Vector3(x, 0.08, -0.7), Vector3(7, 0.02, 0.12), PAPER)
		c.box(Vector3(x - 3.5, 0.08, -2.7), Vector3(0.12, 0.02, 4), PAPER)
		c.label("%02d" % (i + 1), Vector3(x, 1.65, -9.6), 96, 0.005, PAPER)
		c.label(["SVOZ", "EVIDENCE", "EXPEDICE"][i], Vector3(x, 2.5, -9.6), 48, 0.004, PAPER)
		Life.finish(c)
	var c := Life.chunk(k, "JzdPlanBoard")
	_notice(c, 1825, -5.5, "DOJNICE JSOU NAŠE BOHATSTVÍ\nPOHYB MIMO OKRES HLASTE")
	_notice(c, 1936, -4.8, "ZDE KONČÍ KATASTR\nODPOVĚDNOST POKRAČUJE")
	Life.finish(c)

static func _notice(k: Part2Kit, x: float, z: float, text: String) -> void:
	for dx in [-1.8, 1.8]:
		k.box(Vector3(x + dx, 1.1, z), Vector3(0.12, 2.2, 0.14), IRON)
	k.box(Vector3(x, 1.95, z), Vector3(4.2, 1.25, 0.15), RED)
	k.box(Vector3(x, 1.95, z + 0.09), Vector3(3.95, 1.04, 0.04), PAPER)
	k.box(Vector3(x, 2.64, z), Vector3(4.5, 0.12, 0.5), IRON)
	k.label(text, Vector3(x, 1.95, z + 0.13), 40, 0.0035, IRON, PAPER)

static func _transition(k: Part2Kit, x: float, before: Color, after: Color) -> void:
	# Krátký přechod povrchu místo ostrého řezu na hranici zóny.
	var d := Life.chunk(k, "RouteSurface%d" % int(x))
	for i in 12:
		var t := float(i) / 11
		d.box(Vector3(x - 7.33 + i * 1.333, 0.085, -0.3), Vector3(1.34, 0.014, 4.4), before.lerp(after, smoothstep(0, 1, t)))
	# Barvy vrcholů dovolují sloučit všech dvanáct odstínů do jednoho povrchu.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for block in d.root.get_children():
		var arrays: Array = block.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for index in indices:
			st.set_color(block.color)
			st.set_normal(normals[index])
			st.add_vertex(block.transform * vertices[index])
		block.queue_free()
	st.set_material(Art.toon(Color.WHITE, Color.BLACK, 0.0, false, 0.0, true))
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.root.add_child(mesh)
	_transition_wear(k, x, before.lerp(after, 0.5))

# 2026-11-15 (rated "a flat pale slab with hard edges" in the forest and at the farm gate): the strip gets worn edges - earth and gravel spilling over the
# rim, hairline cracks, two tyre ruts, puddles with a lighter rim and pebbles. All of it flat (< 0.04 m above the slab) and without colliders.
static func _transition_wear(k: Part2Kit, x: float, base: Color) -> void:
	var w := Life.chunk(k, "RouteWear%d" % int(x))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x) * 17 + 5
	var earth := base.darkened(0.26).lerp(Color("5a4a36"), 0.2)
	var dust := base.lightened(0.12)
	for i in 26:      # earth and dust spilling over both rims, in uneven tongues
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -0.3 + side * (2.2 - rng.randf_range(0.0, 0.55))
		var tongue := w.box(Vector3(x - 8.0 + rng.randf() * 16.0, 0.1, z), Vector3(rng.randf_range(0.5, 1.3), 0.012, rng.randf_range(0.2, 0.55)), earth if i % 3 else dust)
		tongue.rotation_degrees.y = rng.randf_range(-25, 25)
	for lane in [-0.9, 0.6]:      # two tyre ruts, drawn as short offset dashes so they wander
		var xx := x - 7.5
		while xx < x + 7.0:
			var seg := rng.randf_range(1.2, 2.6)
			var rut := w.box(Vector3(xx + seg * 0.5, 0.104, lane + rng.randf_range(-0.12, 0.12)), Vector3(seg, 0.01, 0.16), base.darkened(0.3))
			rut.rotation_degrees.y = rng.randf_range(-3, 3)
			xx += seg + rng.randf_range(0.1, 0.5)
	for i in 7:      # hairline cracks
		var c := w.box(Vector3(x - 7.0 + rng.randf() * 14.0, 0.106, -0.3 + rng.randf_range(-1.8, 1.8)), Vector3(rng.randf_range(0.8, 2.0), 0.008, 0.035), base.darkened(0.55))
		c.rotation_degrees.y = rng.randf_range(0, 180)
	for i in 3:      # puddles: a dark mirror with a pale rim
		var px := x - 5.5 + i * 5.2 + rng.randf_range(-0.8, 0.8)
		var pz := -0.3 + rng.randf_range(-1.1, 1.1)
		var rw := rng.randf_range(0.9, 1.6)
		var rim := w.cyl(Vector3(px, 0.102, pz), rw * 0.5 + 0.1, 0.01, base.lightened(0.2), false)
		rim.scale = Vector3(1.0, 1.0, 0.55)
		var pool := w.cyl(Vector3(px, 0.108, pz), rw * 0.5, 0.01, Color("2a3238"), false, Color("1d2a33"), 0.25, true)
		pool.scale = Vector3(1.0, 1.0, 0.55)
	for i in 16:      # pebbles
		var pb := w.box(Vector3(x - 8.0 + rng.randf() * 16.0, 0.12, -0.3 + rng.randf_range(-2.3, 2.3)), Vector3(rng.randf_range(0.08, 0.2), 0.07, rng.randf_range(0.08, 0.16)), base.darkened(rng.randf_range(0.1, 0.4)))
		pb.rotation_degrees.y = rng.randf_range(0, 180)
	Life.finish(w)

static func _milk_can(k: Part2Kit, p: Vector3) -> void:
	k.cyl(p + Vector3(0, 0.34, 0), 0.2, 0.62, STONE, false)
	k.cyl(p + Vector3(0, 0.7, 0), 0.14, 0.12, STONE, false)
	k.cyl(p + Vector3(0, 0.78, 0), 0.18, 0.05, IRON, false)
	for dx in [-0.24, 0.24]:
		k.box(p + Vector3(dx, 0.59, 0), Vector3(0.09, 0.13, 0.08), IRON)

static func _verge(k: Part2Kit, x: float, length: float, z: float, wild: bool) -> void:
	# Jeden MultiMesh na úsek místo stovek samostatných trsů. Pevný seed.
	var group := Life.chunk(k, "Verge%d" % int(x))
	group.root.position.x = x
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.065, 0.38 if wild else 0.22, 0.1)
	mesh.material = Art.toon(LEAF if wild else Color("74805a"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = int(length * 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x) * 31
	for i in mm.instance_count:
		var pos := Vector3(rng.randf_range(0, length), 0.16, z + rng.randf_range(-0.5, 0.5))
		var basis := Basis.from_euler(Vector3(0, rng.randf_range(0, PI), rng.randf_range(-0.4, 0.4)))
		mm.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.6, 1.4)), pos))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.root.add_child(instance)

static func _mushroom_gag(k: Part2Kit) -> void:
	var life := Life.new()
	life.name = "ForestMushroomGag"
	life.gag_x = Part2.world_x(1650)
	k.root.add_child(life)
	var d := Life.chunk(k, "ForestMushroomPickers")
	d.prop("villager_old", Vector3(1651, 0, -6), 0.9, 70, false, false)
	var alien := d.prop("runner", Vector3(1653, 0, -6), 0.8, -90, false, false)
	if alien:
		Art.merge_static(alien, [])
		alien.reparent(life)
	# the grandpa's rake (playtest 2026-11-09: a level rod through his body looked like a pole): the handle slopes from his hand down to the head on the ground
	d.box(Vector3(1652.25, 0.62, -5.55), Vector3(1.55, 0.06, 0.06), RUST).rotation_degrees.z = -34.0
	d.box(Vector3(1652.95, 0.1, -5.55), Vector3(0.08, 0.07, 0.62), RUST)
	for i in 5:
		d.box(Vector3(1652.95, 0.04, -5.8 + i * 0.125), Vector3(0.03, 0.09, 0.03), IRON)
	d.box(Vector3(1653, 0.25, -5.8), Vector3(0.55, 0.5, 0.45), RUST)
	d.label("HOUBY JSOU MÍSTNÍ!", Vector3(1652, 2.5, -5.6), 40, 0.0035, PAPER)
	Life.finish(d)
	life.gag = func():
		if is_instance_valid(alien):
			var tw := life.create_tween()
			tw.tween_property(alien, "position:x", 1655.5, 1.2)
			tw.tween_property(alien, "rotation:y", 0.0, 0.4)
			tw.tween_property(alien, "position:x", 1653.5, 1.8)
