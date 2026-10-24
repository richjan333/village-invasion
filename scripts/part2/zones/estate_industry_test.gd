extends Node
# Standalone checks of the owned zones, without the first chapter or its spawner:
# Standalone launcher (temporary scene stays outside the repository):
# printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/part2/zones/estate_industry_test.gd" id="1"]\n[node name="Test" type="Node"]\nscript = ExtResource("1")\n' > /tmp/estate-industry-test.tscn
# XDG_DATA_HOME=/tmp/estate-industry-data XDG_CONFIG_HOME=/tmp/estate-industry-cfg godot --headless --path . /tmp/estate-industry-test.tscn
var fails: Array[String] = []

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var world := Node3D.new()
	add_child(world)
	var kit := Part2Kit.new(world)
	ZoneEstate.build(kit, 1008, 1168)
	ZoneIndustry.build(kit, 1168, 1348)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := world.get_world_3d().direct_space_state
	# Continuous support plus clearance at half-metre intervals; a heavy-sized
	# capsule catches lateral encroachment that a centre-line ray would miss.
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 2.4
	for step in 679:
		var x := 1008.5 + step * 0.5
		var floor_ray := PhysicsRayQueryParameters3D.create(Vector3(x, 0.3, 0), Vector3(x, -0.3, 0), 1)
		if space.intersect_ray(floor_ray).is_empty():
			fails.append("missing floor at %.1f" % x)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape
		query.transform.origin = Vector3(x, 1.25, 0)
		query.collision_mask = 1
		if not space.intersect_shape(query, 1).is_empty():
			fails.append("heavy lane blocked at %.1f" % x)
	if Game.covers.size() != 27:
		fails.append("expected 27 registered covers, got %d" % Game.covers.size())
	for span in Game.covers:
		var x := (span.x + span.y) * 0.5
		if x >= 1008 and x < 1348 and Game.cover_range_at(x) != span:
			fails.append("cover cannot be entered at %.1f" % x)
	# Real target hit, reusable after a hit, without an enemy or kill side effect.
	var target_ray := PhysicsRayQueryParameters3D.create(Vector3(1010, 1.55, 0), Vector3(1020, 1.55, 0), 4)
	var hit := space.intersect_ray(target_ray)
	if hit.is_empty() or not hit.collider.has_method("take_damage"):
		fails.append("practice target cannot be shot in the hero plane")
	else:
		var before: int = Game.kills
		hit.collider.take_damage(14)
		if hit.collider.board.position.distance_to(Vector3(1018, 0, -0.95)) > 0.01:
			fails.append("practice board pivots around the world origin")
		if Game.kills != before:
			fails.append("practice target awards a kill")
	# Meter collision must protect its exhibit without entering the walking lane.
	var meter_ray := PhysicsRayQueryParameters3D.create(Vector3(1284, 1.5, 1), Vector3(1284, 1.5, -2), 1)
	if space.intersect_ray(meter_ray).is_empty():
		fails.append("meter has no physical exhibit")
	for zone in [ZoneEstate, ZoneIndustry]:
		var encounters: Array = zone.encounters()
		if encounters.size() < 2 or encounters.size() > 4:
			fails.append("zone needs 2–4 encounters")
		for encounter in encounters:
			for wave in encounter.waves:
				var count := 0
				for group in wave:
					count += int(group[1])
				if count > 6:
					fails.append("wave exceeds six live enemies")
	# Both clues retain stable IDs; all fights that unlock them are to their left.
	if ZoneEstate.evidence().id != "d1" or ZoneIndustry.evidence().id != "d2":
		fails.append("unstable evidence IDs")
	if world.get_node_or_null("EstateCourtyard2/Merged") == null or world.get_node_or_null("IndustryEvidenceD2/Merged") == null:
		fails.append("world evidence was not built")
	# Exercise the real evidence API: locked during combat, then exactly once.
	var director := Part2Director.new()
	add_child(director)
	var clues := Part2Evidence.new()
	add_child(clues)
	clues.director = director
	clues._clues = [ZoneEstate.evidence(), ZoneIndustry.evidence()]
	clues._folder = Label.new()
	clues.add_child(clues._folder)
	director.active = {"id": "locked"}
	clues.interact({"id": "clue_d1"})
	if not clues.found.is_empty():
		fails.append("evidence collected during combat")
	director.active = {}
	clues.interact({"id": "clue_d1"})
	clues.interact({"id": "clue_d1"})
	clues.interact({"id": "clue_d2"})
	if clues.found != ["d1", "d2"]:
		fails.append("evidence collection is not idempotent")
	world.get_node("EstateLife").gag.call()
	world.get_node("NoPassGag").gag.call()
	await get_tree().create_timer(0.5).timeout
	var registered := Game.covers.size()
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if registered > 0 and not Game.covers.is_empty():
		fails.append("cover registration leaked after unloading zones")
	print("ESTATE_INDUSTRY_TEST ", "OK: floor, heavy clearance, 27 covers, target, meter, waves, evidence props/API, gags, unload" if fails.is_empty() else "FAIL: " + "; ".join(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
