extends Node
# Run: godot --headless --path . res://scripts/part2/zones/fields_test.tscn
# Exercises the built geometry, real cover registration and decoration lifetime.
var failures: Array[String] = []

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _run() -> void:
	var world := Node3D.new()
	add_child(world)
	var before := Game.covers.duplicate()
	ZoneFields.build(Part2Kit.new(world), 1348.0, 1548.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := world.get_world_3d().direct_space_state
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.4, 1.2)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	# Continuous lane and floor coverage, including the D3 and junction areas.
	for i in 399:
		var x := 1348.5 + i * 0.5
		query.transform.origin = Vector3(x, 1.25, 0)
		check(space.intersect_shape(query).is_empty(), "blocked walking lane at %.1f" % x)
		var floor_ray := PhysicsRayQueryParameters3D.create(Vector3(x, 0.3, 0), Vector3(x, -0.3, 0), 1)
		check(not space.intersect_ray(floor_ray).is_empty(), "missing floor at %.1f" % x)
	for i in ZoneFields.COVER_X.size():
		var x: float = ZoneFields.COVER_X[i]
		check(Game.cover_range_at(x) != Vector2.ZERO, "cover not registered at %.1f" % x)
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 0.45, 3), Vector3(x, 0.45, 0.6), 1)
		check(not space.intersect_ray(ray).is_empty(), "cover has no physical protection at %.1f" % x)
		if i > 0:
			var gap: float = x - ZoneFields.COVER_X[i - 1]
			check(gap >= 12 and gap <= 16, "cover gap outside 12–16 m")
			check(Game.next_cover(ZoneFields.COVER_X[i - 1], 1, Game.cover_range_at(ZoneFields.COVER_X[i - 1])) != Vector2.ZERO, "cover dash unavailable")
	var riders := 0
	var drones := 0
	for encounter in ZoneFields.encounters():
		check(absf(encounter.x - ZoneFields.JUNCTION_X) > 25, "fight trigger inside junction buffer")
		for wave in encounter.waves:
			var live := 0
			for group in wave:
				live += group[1]
				if group[0] == "rider": riders += group[1]
				if group[0] == "drone": drones += group[1]
			check(live <= 7, "wave exceeds seven live enemies")
	check(riders == 2 and drones == 4, "wrong field encounter mix")
	check(ZoneFields.evidence().id == "d3" and ZoneFields.evidence().x == 1410.0, "D3 contract changed")
	var motion := world.get_node("Fields")
	check(is_instance_valid(motion.tractor) and is_instance_valid(motion.beam), "beam scenery missing")
	if is_instance_valid(motion.tractor):
		Game.part2 = true
		var angle: float = motion.tractor.rotation.y
		motion._process(1.0)
		check(motion.tractor.rotation.y != angle, "floating tractor does not rotate")
	world.queue_free()
	await get_tree().process_frame
	check(Game.covers == before, "cover registrations leaked after freeing the zone")
	print("FIELDSTEST ", "OK" if failures.is_empty() else "FAIL: " + "; ".join(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
