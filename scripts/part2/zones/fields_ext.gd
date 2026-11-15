extends RefCounted
# The longer fields (docs/pole_stodoly): the stretch FIELD_EXTRA metres long between the old end of the fields and the forest, built in frame B's physical x
# (Part2._build_fields). Dressing, hay shed, timber barn, cottage, the hall for the combine harvester, hay stacks, a power line, fences and copses.

const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const Scenery = preload("res://scripts/part2/zones/fields_scenery.gd")
const Motion = preload("res://scripts/part2/zones/fields_motion.gd")
const Barns = preload("res://scripts/part2/zones/fields_barns.gd")

# [kind, x, z]; x is frame B's physical x (route 1548 .. 1748 of the stretch), z is the depth behind the lane.
const PLAN := [["shed", 1574.0, -12.5], ["barn", 1613.0, -14.5], ["cottage", 1640.0, -11.5], ["hall", 1690.0, -14.0], ["stacks", 1722.0, -11.0],
	["fence", 1553.0, -6.6, 1566.0], ["fence", 1582.0, -6.9, 1607.0], ["fence", 1621.0, -6.6, 1634.0], ["fence", 1736.0, -6.8, 1746.0], ["foreground", 1550.0, 0.0, 1748.0],
	["pen", 1650.0, -9.0, 1672.0], ["pyramid", 1596.0, -9.5], ["lean_to", 1596.0, -14.0], ["pyramid", 1709.0, -9.0]]
const COVER_X := [1560.0, 1574.0, 1588.0, 1602.0, 1616.0, 1630.0, 1644.0, 1658.0, 1672.0, 1686.0, 1700.0, 1714.0, 1728.0]
const POLE_Z := -19.0

static func build(holder: Node3D, x0: float, x1: float) -> void:
	var world := Motion.new()
	world.name = "FieldsExt"
	holder.add_child(world)
	var kit := Part2Kit.new(world)
	Dressing.fields(kit, x0, x1, -1000.0, Dressing.FIELD_PATH, true)
	Barns.build(world, PLAN)
	_hall_sign(kit)
	_animals_and_machines(kit)
	_covers(kit, world)
	_fences_and_trees(kit)
	_powerline(kit)

# Low cover on the near verge, the same 14 m spacing the cover dash reaches; sandbags, bale walls, a loaded cart and pallet stacks take turns.
static func _covers(kit: Part2Kit, world: Motion) -> void:
	var custom := []
	for i in COVER_X.size():
		var x: float = COVER_X[i]
		match i % 4:
			1: custom.append(["cover_bales", x, 1.5])
			2: custom.append(["cover_cart", x, 1.5])
			3: custom.append(["cover_pallets", x, 1.5])
			_:
				var prop := kit.prop("sandbags", Vector3(x, Nature.height(x, 1.5, Dressing.AMP_F), 1.5), 1.0, 0, false)
				if prop:
					Art.merge_static(prop, [])
		kit.solid(Vector3(x, 0.46, 1.5), Vector3(2.6, 0.92, 0.85))
		var span := Vector2(x - 1.3 + Part2.FRAME_B_X, x + 1.3 + Part2.FRAME_B_X)      # Game.covers are in world x (the fields' holder sits at FRAME_B_X)
		Game.covers.append(span)
		world._covers.append(span)
		var mark := kit.label("[C]", Vector3(x, 1.65, 1.8), 64, 0.006, Color("a5ebc6"))
		mark.visible = false
		world._marks.append(mark)
	if not custom.is_empty():
		var cover_root := Node3D.new()
		cover_root.name = "Kryty_pole2"
		world.add_child(cover_root)
		Barns.build(cover_root, custom)
	world.finish()

# Two cows in the pen (the story is about missing cows), a parked Zetor in front of the hall and a milk-churn rack on the pen's corner.
static func _animals_and_machines(kit: Part2Kit) -> void:
	var ck := _chunk(kit, "Pole2_zvirata")
	ck.prop("cow", Vector3(1656.0, 0, -11.5), 1.0, 20.0, false, false)
	ck.prop("cow2", Vector3(1664.0, 0, -12.8), 1.0, -35.0, false, false)
	ck.prop("tractor", Vector3(1706.0, 0, -5.4), 1.0, 175.0, false, false)
	Scenery._merge(ck)

static func _hall_sign(kit: Part2Kit) -> void:
	var hall: Array = PLAN[3]
	kit.label("STŘEDISKO MECHANIZACE", Vector3(float(hall[1]), 6.3, float(hall[2]) + 6.2), 64, 0.0055, Color("3a3834"), Color("d9cfa8"))
	kit.label("KOMBAJNY E 512", Vector3(float(hall[1]), 5.85, float(hall[2]) + 6.2), 48, 0.005, Color("3a3834"), Color("d9cfa8"))

static func _chunk(kit: Part2Kit, title: String) -> Part2Kit:
	var root := Node3D.new()
	root.name = title
	kit.root.add_child(root)
	return Part2Kit.new(root)

# Wooden fences between the yards and copses behind them; a windbreak across the end of the stretch hides the seam to the forest terrain.
static func _fences_and_trees(kit: Part2Kit) -> void:
	var tk := _chunk(kit, "Remizky_pole2")
	var models := ["oak", "fruit_tree", "oak2", "pine", "fruit_tree", "oak"]
	var spots := [[1552.0, -24.0], [1566.0, -27.0], [1596.0, -26.0], [1628.0, -25.0], [1660.0, -29.0], [1668.0, -25.0], [1708.0, -27.0], [1738.0, -17.0], [1744.0, -9.0], [1742.0, -23.0], [1736.0, -12.0]]
	for i in spots.size():
		tk.prop(models[i % models.size()], Vector3(float(spots[i][0]), 0, float(spots[i][1])), 1.1 + (i % 3) * 0.17, i * 39, false, false)
	Scenery._merge(tk)

static func _powerline(kit: Part2Kit) -> void:
	var pk := _chunk(kit, "Vedeni_pole2")
	for i in 7:
		var x := 1566.0 + i * 30.0
		pk.cyl(Vector3(x, 4.2, POLE_Z), 0.16, 8.4, Color("655347"), false)
		pk.box(Vector3(x, 7.7, POLE_Z), Vector3(0.22, 0.2, 3.4), Color("51494b"))
		for z in [POLE_Z - 1.4, POLE_Z + 1.4]:
			pk.cyl(Vector3(x, 7.95, z), 0.13, 0.35, Color("a6b4a1"), false)
	# the wires, starting at the last pole of the old line (x 1536) and running to the end of the stretch
	var xs := [1536.0]
	for i in 7:
		xs.append(1566.0 + i * 30.0)
	for i in xs.size() - 1:
		for z in [POLE_Z - 1.4, POLE_Z + 1.4]:
			for segment in 6:
				var a := Vector3(xs[i] + segment * 5.0, 7.95 - sin(segment * PI / 6.0) * 0.7, z)
				var b := Vector3(xs[i] + (segment + 1) * 5.0, 7.95 - sin((segment + 1) * PI / 6.0) * 0.7, z)
				Scenery.line(pk, a, b, 0.035, Color("494451"))
	Scenery._merge(pk)
