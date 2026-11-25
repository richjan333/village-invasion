extends RefCounted
# The 18 m gaps between the estate's blocks were bare asphalt up to the horizon. Each gets a small story: the dairy kiosk with a queue
# turned into a civil-defence barricade, garages whose Wartburg now blocks the street, and a little park with a sandbox and two pensioners.
# Neighbours with armbands hold the barricades (civil_defense.gd); the invasion is no time to queue for milk or fix cars.
# Lawns, paths and trees cover the yards behind the blocks. Static parts merge per chunk (Life.finish), the people are live StageActors
# (they talk once when the hero passes, Kája answers in the caption; see estate_residents.gd), the pigeons are one MultiMesh per flock. No colliders, no lights.
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const Residents = preload("res://scripts/part2/zones/estate_residents.gd")
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const Civil = preload("res://scripts/part2/zones/civil_defense.gd")
const WARM := Color("e5af68")
const CONCRETE := Color("8d8c84")
const LAWN := Color("687564")
const SCENE_X := [1047.0, 1087.0, 1127.0]      # the gap scenes: kiosk queue, garage, pensioners (see build below)
const PATH := Color("a1a097")
const WOOD := Color("976b52")
const PAPER := Color("dfcfaa")

static func build(k: Part2Kit) -> void:
	var people := Residents.new()
	people.name = "EstateResidents"
	k.root.add_child(people)
	_yards(k)
	_rear_infill(k)
	preload("res://scripts/part2/zones/estate_background_life.gd").build(k.root)
	_kiosk(k, people, 1047.0)
	_garages(k, people, 1087.0)
	_park(k, people, 1127.0)
	_pub(k, 1164.0)
	_flock(k, people, 1060.0, 7)
	_flock(k, people, 1139.0, 6)

# Lawn behind the blocks and in the gaps, a footpath across each gap, trees and hedges; one merged chunk per gap.
static func _yards(k: Part2Kit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	for i in 4:
		var a := 1008.0 + i * 40.0
		var c := Life.chunk(k, "EstateYard%d" % i)
		var d := Batch.new(6948)      # plain boxes share one vertex-coloured surface
		d.box(Vector3(a + 20, 0.012, -27), Vector3(40, 0.024, 12), LAWN)
		if i < 3:
			var gx := a + 39.0
			d.box(Vector3(gx, 0.014, -15.5), Vector3(17, 0.028, 11), LAWN)
			d.box(Vector3(gx + 6.5, 0.03, -16), Vector3(1.4, 0.03, 12), PATH)
		for j in 5:
			var tx := a + 4 + j * 8 + rng.randf_range(-1.5, 1.5)
			for sx in SCENE_X:      # no crown behind the people of a gap scene (the pensioners stood "in the middle of a tree")
				if absf(tx - sx) < 7.0:
					tx = sx + (7.0 if tx >= sx else -7.0)
			var model: String = ["oak", "oak2", "oak3", "pine", "oak2"][(i + j) % 5]
			c.prop(model, Vector3(tx, 0, rng.randf_range(-29, -23)), rng.randf_range(1.15, 1.5), rng.randf_range(0, 360), false, false)
		d.commit(c.root, "Boxes")
		Life.finish(c)

# Gap 1: the dairy shop. A queue stands at the side window, the window says there is no milk today.
static func _kiosk(k: Part2Kit, people: Node3D, gx: float) -> void:
	var c := Life.chunk(k, "EstateKiosk")
	var d := Batch.new(8709)      # plain boxes share one vertex-coloured surface
	var dz := 3.5      # authored around z = -15, pulled towards the camera as one piece
	c.root.position.z = dz
	c.prop("shop_a", Vector3(gx - 4, 0, -16), 1.15, 0, false, false)
	d.box(Vector3(gx - 4, 4.25, -14.85), Vector3(5.6, 0.75, 0.12), Color("3d6265"))
	d.box(Vector3(gx - 0.4, 1.6, -14.4), Vector3(1.3, 0.85, 0.04), PAPER)
	for j in 4:
		c.prop("crate_small", Vector3(gx - 7.2 + (j % 2) * 0.62, 0.48 * int(j >= 2), -14.2), 0.55, j * 7, false, false)
	c.prop("junk_bike", Vector3(gx + 8.0, 0, -12.2), 0.9, 15, false, false)
	c.prop("trash_bin", Vector3(gx - 7.6, 0, -12.6), 0.9, 0, false, false)
	d.commit(c.root, "Boxes")
	Life.finish(c)
	# the first post of the civil defence is a gate across the road itself: the hero walks through it, the arm goes up as he comes
	var gc := Life.chunk(k, "EstateGate")
	Life.finish(gc, Civil.gate(gc, gx))
	var q: Array = []
	var cast := ["villager_scarf", "villager_cap", "villager_f3", "villager_f2"]
	var slots := [gx - 4.4, gx - 3.1, gx + 3.3, gx + 4.6]
	for j in cast.size():
		var guard: StageActor = people.add_actor(StageActor.create(k.root, cast[j], Vector3(slots[j], 0, -2.7), 0, "guard%d" % j))
		guard.face(1.0 if j < 2 else -1.0)
		Civil.armband(guard)
		if j % 2 == 0:
			guard.point(1.0 if j < 2 else -1.0, 0.25, 4.0)
		q.append(guard)
	people.add_scene(gx, [
		[q[0], "Kájo, dál nejdi bez pásky! Za rohem jsou ti zelení."],
		[q[1], "Mléko jsme dali do sklepa. Civilní obrana to vzala pod ochranu."],
		[q[2], "Do polí je to ven přes podchod. Drž se u zdi."],
		[null, "Kája: A vy tu zůstanete?"],
		[q[0], "Někdo ty pytle hlídat musí."],
	], 11.0)

# Gap 2: a row of garages, the middle one open; the Wartburg is shoved across the street as the core of the second barricade, a neighbour ties sandbags to it.
static func _garages(k: Part2Kit, people: Node3D, gx: float) -> void:
	var c := Life.chunk(k, "EstateGarages")
	var d := Batch.new(4812)      # plain boxes share one vertex-coloured surface
	var dz := 3.0
	c.root.position.z = dz
	var doors := [Color("5f7a5a"), Color("8a6a4e"), Color("394b54"), Color("94674e"), Color("6d7f86")]
	for j in 5:
		var x := gx - 6.6 + j * 3.3
		d.box(Vector3(x, 1.25, -21.5), Vector3(3.2, 2.5, 5.5), CONCRETE)
		d.box(Vector3(x, 2.56, -21.3), Vector3(3.35, 0.14, 6.0), Color("6a6d6c"))
		if j == 2:
			d.box(Vector3(x, 1.05, -18.72), Vector3(2.5, 2.1, 0.05), Color("2b2e30"))
			d.box(Vector3(x, 2.15, -19.2), Vector3(2.5, 0.06, 1.0), doors[j])
			c.prop("crate", Vector3(x + 0.7, 0.35, -19.6), 0.7, 10, false, false)
		else:
			d.box(Vector3(x, 1.05, -18.72), Vector3(2.5, 2.1, 0.06), doors[j])
			d.box(Vector3(x + 0.9, 1.05, -18.67), Vector3(0.08, 0.16, 0.04), Color("c9c0a8"))
		c.label("%d" % (11 + j), Vector3(x, 2.3, -18.65), 40, 0.004, PAPER)
	d.box(Vector3(gx, 0.02, -16.2), Vector3(17, 0.04, 5.0), Color("7b7d7d"))
	Civil.barricade(c, gx, -7.8, 14.0, "car_wartburg")
	c.prop("junk_tire", Vector3(gx - 2.1, 0, -9.0), 0.8, 0, false, false)
	c.prop("junk_bucket", Vector3(gx + 2.0, 0, -8.7), 0.8, 0, false, false)
	d.box(Vector3(gx + 2.6, 0.3, -9.6), Vector3(0.38, 0.6, 0.2), Color("8a443c"))
	c.prop("boombox", Vector3(gx - 2.2, 0.62, -9.0), 0.8, 20, false, false)
	d.commit(c.root, "Boxes")
	Life.finish(c)
	var mechanic: StageActor = people.add_actor(StageActor.create(k.root, "villager_m3", Vector3(gx - 2.4, 0, -9.0 + dz), 0, "mechanic"))
	mechanic.face(1.0)
	Civil.armband(mechanic)
	mechanic.set_arms(0.9, 0.7)
	var helper: StageActor = people.add_actor(StageActor.create(k.root, "villager_cap", Vector3(gx + 3.4, 0, -9.0 + dz), 0, "helper"))
	helper.face(1.0)
	Civil.armband(helper)
	helper.point(1.0, 0.2, 4.0)
	people.add_scene(gx, [
		[mechanic, "Wartburg stejně nejel. Aspoň je z něj konečně barikáda."],
		[null, "Kája: Pane Jiří, vy ho obětujete?"],
		[mechanic, "Je to jediný kus železa tady, co nemá poruchu v motoru."],
		[helper, "Jdi, Kájo. Pásku nepřekračuj, ať se neřekne."],
	], 9.0)

# Gap 3: a small park with a sandbox, a phone box and the transformer; two pensioners argue who it was.
static func _park(k: Part2Kit, people: Node3D, gx: float) -> void:
	var c := Life.chunk(k, "EstatePark")
	var d := Batch.new(5132)      # plain boxes share one vertex-coloured surface
	var dz := 2.5
	c.root.position.z = dz
	d.box(Vector3(gx - 3.5, 0.06, -14.5), Vector3(3.2, 0.12, 3.2), Color("d4bf8e"))
	for s in [Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
		d.box(Vector3(gx - 3.5, 0.18, -14.5) + s, Vector3(3.4, 0.3, 0.16), WOOD)
	for s in [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0)]:
		d.box(Vector3(gx - 3.5, 0.18, -14.5) + s, Vector3(0.16, 0.3, 3.2), WOOD)
	c.prop("junk_bucket", Vector3(gx - 3.0, 0.1, -14.0), 0.5, 0, false, false)
	d.box(Vector3(gx - 4.1, 0.2, -15.0), Vector3(0.5, 0.18, 0.5), Color("c9a347"))
	Life.bench(c, gx + 1.5, -12.6)
	c.prop("phonebooth", Vector3(gx + 6.0, 0, -13.5), 1.0, 0, false, false)
	c.prop("trafo", Vector3(gx + 3.5, 0, -20.0), 0.9, 0, false, false)
	c.prop("mailbox_post", Vector3(gx - 6.8, 0, -11.6), 1.0, 0, false, false)
	for j in 3:
		c.prop("bush_round", Vector3(gx - 7 + j * 2.4, 0, -17.5), 0.9, j * 40, false, false)
	d.commit(c.root, "Boxes")
	Life.finish(c)
	var old: StageActor = people.add_actor(StageActor.create(k.root, "villager_old", Vector3(gx + 0.6, 0, -8.7 + dz), 0, "pensioner"))
	old.face(1.0)
	var lady: StageActor = people.add_actor(StageActor.create(k.root, "villager_scarf", Vector3(gx + 2.5, 0, -8.7 + dz), 0, "pensioner_lady"))
	lady.face(-1.0)
	Civil.armband(lady)
	# the pensioners have been issued rifles and steel helmets and hold their own little sandbag wall (they do not wander out into the open)
	for who in [old, lady]:
		Civil.helmet(who)
		who.give_rifle("carbine_e58", 1.1)
		StageShooter.attach(who, {"range_x": 18.0, "range_y": 6.0, "damage": 8, "accuracy": 0.55, "interval": 2.6, "telegraph": 0.6, "mag": 4, "reload_time": 2.2, "keep_gun": true, "reload_line": "Přebíjím, pane Vondráček!" if who == lady else "Přebíjím!"})
	var wall := Life.chunk(k, "EstatePensionersWall")
	for j in 3:
		wall.prop("sandbags", Vector3(gx - 0.2 + j * 2.0, 0, -4.6), 0.8, 8.0 * (j - 1), false, false)
	wall.box(Vector3(gx - 1.6, 0.9, -4.5), Vector3(0.9, 0.4, 0.05), Color("2a4a66"))
	Life.finish(wall)
	people.add_scene(gx, [
		[old, "Prej to byli Američani. Pásku mi dali, ale k ničemu."],
		[lady, "Kdepak. Američan by si vzal džíny, ne krávu."],
		[old, "Tak Maďaři. Ti mají guláš."],
		[lady, "Pane Vondráček, za barikádu a mlčte."],
	], 9.0)

# A hollow pub at the last gap, behind the industry gate's foreground hut.
# The broad opening is deliberately unglazed so the camera can see the gag.
static func _pub(k: Part2Kit, gx: float) -> void:
	var c := Life.chunk(k, "EstatePub")
	var d := Batch.new(1164)
	var wall := Color("c6b69b")
	var dark := Color("58443a")
	# Front at z=-9.5; no geometry fills the large window aperture.
	d.box(Vector3(gx, 0.08, -12), Vector3(9, 0.16, 5), Color("716458"))
	d.box(Vector3(gx, 1.7, -14.4), Vector3(9, 3.4, 0.2), wall)
	for dx in [-4.4, 4.4]:
		d.box(Vector3(gx + dx, 1.7, -12), Vector3(0.2, 3.4, 5), wall)
	d.box(Vector3(gx, 3.45, -12), Vector3(9.3, 0.2, 5.3), dark)
	d.box(Vector3(gx - 1.0, 0.38, -9.5), Vector3(6.8, 0.76, 0.2), wall)
	d.box(Vector3(gx, 3.08, -9.5), Vector3(9, 0.64, 0.2), wall)
	d.box(Vector3(gx - 4.25, 1.8, -9.5), Vector3(0.5, 2.1, 0.2), wall)
	d.box(Vector3(gx + 2.45, 1.8, -9.5), Vector3(0.3, 2.1, 0.2), wall)
	# Door at the right, with a narrow frame around the large open window.
	d.box(Vector3(gx + 3.45, 1.25, -9.48), Vector3(1.6, 2.5, 0.16), dark)
	for x in [-3.95, 2.25]:
		d.box(Vector3(gx + x, 1.8, -9.35), Vector3(0.12, 2.1, 0.12), dark)
	for y in [0.76, 2.84]:
		d.box(Vector3(gx - 0.85, y, -9.35), Vector3(6.3, 0.12, 0.12), dark)
	# Counter, tap, tables and chairs share a single vertex-coloured mesh.
	d.box(Vector3(gx, 0.62, -12.6), Vector3(7, 1.24, 0.8), dark)
	d.box(Vector3(gx, 1.27, -12.6), Vector3(7.2, 0.12, 1.0), WOOD)
	d.box(Vector3(gx + 0.4, 1.52, -12.55), Vector3(0.12, 0.5, 0.12), Color("c8b675"))
	d.box(Vector3(gx + 0.4, 1.76, -12.35), Vector3(0.12, 0.12, 0.45), Color("c8b675"))
	for x in [-2.7, 1.4]:
		d.box(Vector3(gx + x, 0.75, -10.5), Vector3(1.4, 0.12, 0.8), WOOD)
		d.box(Vector3(gx + x, 0.37, -10.5), Vector3(0.12, 0.74, 0.12), dark)
		d.box(Vector3(gx + x + 0.9, 0.45, -10.5), Vector3(0.55, 0.12, 0.55), dark)
		d.box(Vector3(gx + x + 0.9, 0.73, -10.75), Vector3(0.55, 0.56, 0.1), dark)
	d.commit(c.root, "PubStructure")
	var glow := Batch.new(1165)
	glow.box(Vector3(gx, 3.25, -12.0), Vector3(1.1, 0.08, 0.7), Color("ffe2a0"))
	glow.commit(c.root, "PubInteriorGlow", "glow")
	# Scenery only: no collider, AI, enemy group, or extra light.
	var alien := k.prop("runner", Vector3(gx - 1.6, 0, -11.65), 0.8, 90, false, false)
	if alien:
		Art.merge_static(alien, [])
	var host := k.prop("villager_old", Vector3(gx + 1.1, 0, -13.35), 0.85, -90, false, false)
	if host:
		Art.merge_static(host, [])
		var host_mesh := host.get_node_or_null("Merged") as MeshInstance3D
		if host_mesh:
			Residents.collapse(host_mesh)
		host.rotation.z = -0.18 # crouches behind the counter
	# Animated hand and mug, kept as one mesh. The hand carries the mug to the face.
	var drink := Node3D.new()
	drink.name = "PubDrinkingHand"
	drink.position = Vector3(gx - 1.2, 1.24, -11.5)
	k.root.add_child(drink)
	var hand := Batch.new(1166)
	hand.box(Vector3(-0.18, 0.05, 0), Vector3(0.4, 0.14, 0.14), Color("819b61"))
	hand.box(Vector3(0.08, 0.17, 0), Vector3(0.22, 0.34, 0.22), Color("c79139"))
	hand.box(Vector3(0.08, 0.35, 0), Vector3(0.24, 0.05, 0.24), Color("eee0bb"))
	hand.commit(drink, "MugAndHand")
	var tw := drink.create_tween().set_loops()
	tw.tween_interval(1.8)
	tw.tween_property(drink, "position", Vector3(gx - 1.55, 1.75, -11.5), 0.55)
	tw.tween_interval(0.7)
	tw.tween_property(drink, "position", Vector3(gx - 1.2, 1.24, -11.5), 0.55)
	tw.tween_interval(0.4)
	# The landlord wipes a glass in a small repeated motion behind the bar.
	var wiping := Node3D.new()
	wiping.position = Vector3(gx + 1.0, 1.32, -12.5)
	k.root.add_child(wiping)
	var wipe := Batch.new(1167)
	wipe.box(Vector3.ZERO, Vector3(0.16, 0.24, 0.16), Color("bdc6bc"))
	wipe.box(Vector3(0.12, 0.08, 0), Vector3(0.2, 0.1, 0.13), Color("eee0bb"))
	wipe.commit(wiping, "GlassAndCloth")
	var wt := wiping.create_tween().set_loops()
	wt.tween_property(wiping, "position:x", gx + 1.18, 0.55)
	wt.tween_property(wiping, "position:x", gx + 0.9, 0.55)
	var dialogue := Life.new()
	dialogue.name = "PubDialogue"
	dialogue.remarks = [{"x": gx, "range": 10.0, "text": "Hostinský: Tomu ufonovi už nenalejvám. A on mi stejně nezaplatí."}]
	k.root.add_child(dialogue)

# A few pigeons pecking on the pavement behind the cover line; they fly off when the hero walks up.
static func _flock(k: Part2Kit, people: Node3D, x: float, count: int) -> void:
	var b := Batch.new(int(x))
	b.blob(Vector3(0, 0.1, 0), Vector3(0.18, 0.11, 0.11), Color("7d8189"), 6, 0.1)
	b.blob(Vector3(0.17, 0.25, 0), Vector3(0.07, 0.07, 0.07), Color("5d6a73"), 5, 0.05)
	b.box(Vector3(-0.21, 0.13, 0), Vector3(0.14, 0.03, 0.1), Color("4f545b"))
	var tmp := Node3D.new()
	var mi := b.commit(tmp, "Pigeon")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x) * 7
	for i in count:
		var p := Vector3(rng.randf_range(-2.2, 2.2), 0.05, rng.randf_range(-3.9, -2.7))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), p))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Pigeons%d" % int(x)
	mmi.multimesh = mm
	mmi.material_override = mi.material_override
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.position = Vector3(x, 0, 0)
	tmp.free()
	k.root.add_child(mmi)
	people.add_flock(mmi, x)

# Additional slabs are batched per 40 m for culling. Windows are single
# vertex-coloured quads; none of this geometry has collision or shadows.
static func _rear_infill(k: Part2Kit) -> void:
	var blocks := [
		[1020.0, -32.0, 5, Color("aaa698")],
		[1057.0, -36.0, 7, Color("ae9c8c")],
		[1080.0, -40.0, 9, Color("a5a8a4")],
		[1114.0, -36.0, 6, Color("9ba9a4")],
		[1158.0, -36.0, 8, Color("aaa698")],
	]
	for chunk in 4:
		var solid := Batch.new(3900 + chunk)
		var glow := Batch.new(4900 + chunk)
		solid.box(Vector3(1028.0 + chunk * 40.0, 0.045, -21.0), Vector3(40.0, 0.03, 2.0), PATH)
		for block in blocks:
			var x: float = block[0]
			if x < 1008.0 + chunk * 40.0 or x >= 1048.0 + chunk * 40.0:
				continue
			var z: float = block[1]
			var floors: int = block[2]
			var h := floors * 2.8
			var color: Color = block[3]
			solid.box(Vector3(x, h * 0.5, z), Vector3(13.0, h, 5.0), color)
			solid.box(Vector3(x, h + 0.15, z), Vector3(13.3, 0.3, 5.3), Color("6d6a64"))
			for floor in floors:
				for col in 6:
					var wx := x - 5.0 + col * 2.0
					var wy := 1.5 + floor * 2.8
					var face := z + 2.51
					var c := Color("e8c98a") if (floor * 7 + col + chunk) % 4 == 0 else Color("3d4852")
					glow.quad(Vector3(wx - 0.55, wy - 0.65, face), Vector3(wx + 0.55, wy - 0.65, face), Vector3(wx + 0.55, wy + 0.65, face), Vector3(wx - 0.55, wy + 0.65, face), c, Vector3(wx, wy, face - 1.0))
			# Small courtyard and the same low-poly tree shapes as the grove.
			solid.box(Vector3(x + 8.2, 0.02, z + 4.5), Vector3(3.0, 0.04, 5.0), PATH)
			var tp := Vector3(x + 8.5, 0, z + 5.0)
			solid.frustum(tp, 0.2, 0.15, 1.6, Color("4d3b2d"), 5, Vector3.UP, false)
			solid.blob(tp + Vector3(0, 4.0, 0), Vector3(2.2, 2.8, 2.2), Color("4f7a3f"), 12, 0.15)
		solid.commit(k.root, "EstateInfill%d" % chunk)
		glow.commit(k.root, "EstateInfillWindows%d" % chunk, "glow")
