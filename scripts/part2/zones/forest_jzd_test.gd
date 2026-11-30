extends Node
# Focused zone contract + real physics clearance test, independent of other zones.
# godot --headless --path . res://scripts/part2/zones/forest_jzd_test.tscn
var failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _run() -> void:
	var world := Node3D.new()
	add_child(world)
	var kit := Part2Kit.new(world)
	ZoneForest.build(kit, 1548, 1728)
	ZoneJzd.build(kit, 1728, 1948)
	for zone in [ZoneForest, ZoneJzd]:
		var encounters: Array = zone.encounters()
		check(encounters.size() >= 2 and encounters.size() <= (4 if zone == ZoneForest else 3), "encounter count")      # the forest: + the fight in Vraní paseka (CrowClearing)
		for enc in encounters:
			for wave in enc.waves:
				var count := 0
				for group in wave:
					count += int(group[1])
					check(group[0] != "drone", "drone in forest/farm")
				check(count <= 7, "wave over live enemy cap")
	check(ZoneForest.evidence().is_empty(), "forest has no notebook clue")
	check(ZoneJzd.evidence().is_empty(), "farm has no notebook clue")
	check(ZoneForest.encounters()[2].x - 1668 >= 20, "hunter encounter interrupted")
	for i in range(3):
		var node := world.get_node_or_null("BeamNode%d" % (i + 1)) as Node3D
		check(node != null, "missing beam marker")
		if node:
			check(node.get_child_count() == 0 and node.get_script() == null, "active finale on marker")
			check(node.position.is_equal_approx(Vector3(1850 + i * 30, 3, 0)), "beam marker coordinates")
	check(world.find_children("ForestCheckpoint", "Node3D", true, false).size() == 1, "forest checkpoint staging")
	check(world.find_children("JzdCheckpoint", "Node3D", true, false).size() == 1, "farm checkpoint staging")
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Sweep a heavy-sized capsule along the actual travel plane, above the floor.
	var shape := CapsuleShape3D.new()
	shape.radius = 0.65
	shape.height = 2.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	# the bumpy lane's own ground (LaneCollider) rises above the capsule's foot here and there: that is the floor, not an obstacle (2026-11-30:
	# the sweep reported 24 "blocked" spots, all of them this collider)
	var floors: Array[RID] = []
	for n in world.find_children("LaneCollider", "CollisionObject3D", true, false):
		floors.append((n as CollisionObject3D).get_rid())
	query.exclude = floors
	for x in range(1549, 1948):
		query.transform = Transform3D(Basis.IDENTITY, Vector3(x, 1.36, 0))
		check(world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), "heavy blocked at %d" % x)
	print("FOREST_JZD_TEST ", "OK" if failures.is_empty() else "FAIL: " + "; ".join(failures))
	world.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)
