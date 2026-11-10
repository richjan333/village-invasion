extends RefCounted
# Collision-free dressing grouped in short batches along the same authored route.
# All coordinates below are route coordinates; FrameB carries its own 1000 m offset.
static func apply(level: Level, route: Node3D) -> void:
	_trim_old_ground(level, route)
	var second := route.get_node("FrameB") as Node3D
	var estate := _chunk(route, "EstateStreetFinish")
	for i in 8:
		var x := 1018.0 + i * 19.0
		estate.box(Vector3(x, .025, -5.8), Vector3(13, .05, 4.2), Color("596c42"))
		# (a second lawn slab at z 4.8 lay across the road and the pavement in front of the blocks: grass on grey, Rich 2026-11-09)
		estate.prop("bush_round", Vector3(x - 4, 0, -6.5), .65, i * 27, false, false)
		if i % 2 == 0:
			var bench := (load("res://assets/visual/bench_slats.glb") as PackedScene).instantiate() as Node3D
			bench.position = Vector3(x, 0, -4.2)
			estate.root.add_child(bench)
			Art.visual.restyle(bench, "bench")
			estate.prop("trash_bin", Vector3(x + 2, 0, -4.2), .8, 0, false, false)
		# Broken kerbs and a short service path make the courtyards legible.
		estate.box(Vector3(x, .04, -8.8), Vector3(1.6, .08, 8), Color("9b998d"))
	_finish(estate)
	# Change ground materials over several short strips, rather than at one line.
	for boundary in [1168.0, 1348.0, 1548.0, 1728.0]:
		var parent := second if boundary > Part2.JUNCTION_X else route
		var k := _chunk(parent, "Transition_%d" % int(boundary))
		var before := Color("8b8a7e")
		var after := Color("8c7d62")
		if boundary == 1548:
			before = Color("9a8860")
			after = Color("635e50")
		elif boundary == 1728:
			before = Color("635e50")
			after = Color("777569")
		for i in 12:
			var x: float = boundary - 18.0 + (i + .5) * 3.0
			k.box(Vector3(x, .073, -.5), Vector3(3.01, .014, 5.7), before.lerp(after, float(i) / 11))
		for i in 6:
			var x: float = boundary - 20 + i * 8
			k.prop("bush_round", Vector3(x, 0, -4.5 - (i % 2)), .65, i * 41, false, false)
		if boundary >= 1548:
			# Mixed trees on both sides soften the hard forest/farm silhouette.
			for i in 4:
				var x: float = boundary - 22 + i * 12
				k.prop("oak2" if i % 2 == 0 else "pine", Vector3(x,0,-7-(i%2)*3), .95+i*.08, i*47, false, false)
		_finish(k)
	for a in range(1168, 1348, 30):
		var k := _chunk(route, "IndustryDetail_%d" % a)
		for i in 3:
			var x := a + 4 + i * 9
			k.box(Vector3(x, .04, -4.6), Vector3(6.5, .08, 2.0), Color("6d7460"))
			for j in 3:
				k.box(Vector3(x + j * .55, .10, -3.4), Vector3(.4, .12, .32), Color("8a6c51"))
			if i == 1:
				k.prop("trash_bin", Vector3(x, 0, -4), .8, 0, false, false)
		_finish(k)
	# Farmyard clutter is kept outside the combat lane and all clue interaction sites.
	for a in range(1730, 1940, 30):
		var k := _chunk(second, "FarmDetail_%d" % a)
		for i in 3:
			var x := a + 5 + i * 8
			k.box(Vector3(x, .025, -5.4), Vector3(4, .05, 2.5), Color("4f5e43"))
			for j in 4:
				k.box(Vector3(x, .12 + j * .12, -4), Vector3(1.3, .09, .7), Color("806044"))
			k.cyl(Vector3(x + 1.3, .42, -4.6), .30, .84, Color("696e66"), false)
		_finish(k)

static func _trim_old_ground(level: Level, route: Node3D) -> void:
	for block: Block in level.find_children("*", "Block", true, false):
		if route.is_ancestor_of(block) or block.shape != Block.Shape.BOX: continue
		if block.size.y > .5 or block.size.x < 25 or block.global_position.y > .15: continue
		if absf(block.global_rotation.y) > .01: continue
		var right := block.global_position.x + block.size.x * .5
		if right <= 1008: continue
		var left := block.global_position.x - block.size.x * .5
		if left >= 1008:
			block.hide()
		else:
			block.size.x = 1008 - left
			block.global_position.x = (left + 1008) * .5

static func _chunk(parent: Node3D, title: String) -> Part2Kit:
	var node := Node3D.new()
	node.name = title
	parent.add_child(node)
	return Part2Kit.new(node)

static func _finish(k: Part2Kit) -> void:
	Art.merge_static(k.root, [])
	for mi: MeshInstance3D in k.root.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 65
