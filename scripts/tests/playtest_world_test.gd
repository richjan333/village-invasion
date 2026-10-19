extends Node
var fails: Array[String] = []
func check(ok: bool, message: String) -> void:
	if not ok: fails.append(message); push_error(message)
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await get_tree().create_timer(.5).timeout
	if Game.state != Game.State.PLAY: main.story.skip()
	main.spawner.active = false
	var visual: VisualWorld = VisualWorld.current
	var surfaces := Node3D.new()
	main.level.add_child(surfaces)
	var kit := Part2Kit.new(surfaces)
	var path := kit.box(Vector3(3200,0,0),Vector3(10,.05,5),Color("8a8070"))
	Art.visual.set_night(1.0)
	check(path.material_override.get_shader_parameter("wetness") == 0.0, "Forest dirt becomes wet asphalt at night")
	Art.visual.set_night(0.0)
	var beam := kit.box(Vector3(3200,3,-4),Vector3(.4,6,.4),Color("925e45"))
	check(beam.material_override.get_shader_parameter("metal") > .3, "Rusty factory steel loses its metal response")
	surfaces.queue_free()
	var group := Node3D.new()
	main.level.add_child(group)
	var lawn := Block.box(Vector3(3100, -.03, -10), Vector3(12,.08,12), Color("596c42"))
	group.add_child(lawn)
	var road := Block.box(Vector3(3100, .025, -10), Vector3(12,.04,2), Color("28292a"))
	group.add_child(road)
	road.rotation.y = PI / 2
	var custom := Art.visual.material(Color("92784c"), .82, 0, 1)
	road.material_override = custom
	Art.merge_static(group, [])
	await get_tree().process_frame
	var preserved := false
	var merged := group.get_node("Merged") as MeshInstance3D
	for i in merged.mesh.get_surface_count():
		if merged.get_active_material(i) == custom: preserved = true
	check(preserved, "Static merge discarded per-instance material")
	visual._refresh_masks()
	var rotated := false
	for bounds: AABB in visual._paths:
		if absf(bounds.get_center().x - 3100) < .1 and bounds.size.z > 11:
			rotated = true
			check(absf(bounds.size.x - 2) < .01, "Road mask captured pre-rotation dimensions")
	check(rotated, "Dark asphalt was not registered after merging")
	visual._build_tile(Vector2i(774,-3))
	var chunk: Node3D = visual._tiles[Vector2i(774,-3)]
	var tufts := 0
	for mi: MultiMeshInstance3D in chunk.get_children():
		for i in mi.multimesh.instance_count:
			var p := mi.multimesh.get_instance_transform(i).origin
			check(p.x < 3098.9 or p.x > 3101.1, "Grass grows through rotated asphalt")
			tufts += 1
	check(tufts > 0, "Grass missing beside rotated asphalt")
	main.player.set_gun(false)
	check(not main.player._gun_pivot.visible and is_instance_valid(main.player._civil_arm) and main.player._civil_arm.visible, "Civilian Kaja loses his near arm")
	main.player.set_gun(true)
	check(not main.player._civil_arm.visible and main.player._gun_pivot.visible, "Weapon restore duplicates civilian arm")
	for sign_: StreetSign in main.level.find_children("*", "StreetSign", true, false):
		if sign_.text == "P": check(sign_.plate_size.x > 0, "Parking P has no backing plate")
	for solid: Solid in main.level.find_children("*", "Solid", true, false):
		if absf(solid.global_position.x - 723) < .1 and absf(solid.size.y - .9) < .1:
			check(solid.global_position.z < -2, "Memorial collider blocks walking lane")
	var site := BarricadeSite.new()
	site.level = main.level
	main.level.add_child(site)
	site.set_process(false)
	var carrier: Node3D = site._make_carrier("beam")
	var model: Node3D = carrier.get_meta("model")
	site._hold_pose(model, false)
	check(model.get_node("GunPivot").visible and model.get_node("ArmB").visible, "Empty-handed carrier loses both arms")
	for weapon in BarricadeSite.GUN_PARTS:
		var part: Node3D = model.get_node("GunPivot").find_child(weapon, true, false)
		if part: check(not part.visible, "Carrier returns with a visible weapon")
	carrier.queue_free()
	site.queue_free()
	var time_before: float = Game.time
	var solids_before: int = main.level.find_children("*", "Solid", true, false).size()
	Game.time = 61.0
	var damage: Node = null
	for child in visual.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("progressive_damage.gd"): damage = child
	check(damage != null, "Progressive damage controller missing")
	if damage:
		damage._process(1.1)
		check(not damage._made.is_empty(), "Damage never appears as the invasion progresses")
	check(main.level.find_children("*", "Solid", true, false).size() == solids_before, "Cosmetic damage adds gameplay colliders")
	Game.time = time_before
	var rider := Enemy.new()
	rider.setup("rider")
	rider.position = main.player.global_position + Vector3(3, 0, 0)
	main.level.add_child(rider)
	await get_tree().physics_frame
	var eye: Node3D = rider._model.find_child("Eye", true, false)
	var scale_before := eye.scale
	rider._part2_ai.state = "tell"
	rider._part2_ai.timer = 1.0
	rider._part2_ai.tick(.016)
	check(eye.scale.x <= scale_before.x * 1.23 and eye.scale.y <= scale_before.y * 1.23, "Eye animation inflates the rider into a ball")
	var ally := Node3D.new()
	main.level.add_child(ally)
	rider._part2_ai.facing = 1.0
	var hp_before: int = rider.hp
	ally.global_position = rider.global_position + Vector3(10,0,0)
	rider.take_damage(14, "npc", ally)
	check(rider.hp == hp_before, "Ally shots ignore the rider's front shield")
	ally.global_position = rider.global_position - Vector3(10,0,0)
	rider.take_damage(14, "npc", ally)
	check(rider.hp == hp_before - 14 and rider.velocity.x > 0, "Ally shots use the hero's side for shield or knockback")
	ally.queue_free()
	rider.queue_free()
	main.begin_part2()
	await get_tree().process_frame
	for block: Block in main.level.find_children("*", "Block", true, false):
		if Part2.root.is_ancestor_of(block) or not block.visible: continue
		if block.size.y > .5 or block.size.x < 25 or block.global_position.y > .15: continue
		check(block.global_position.x + block.size.x * .5 <= 1008.01, "Part-1 terrain overlaps part-2 floor")
	Part2.set_frame_b(true)
	main.player.global_position.x = Part2.world_x(1665.8)
	main.hud._process(0.0)
	check(main.hud._stats_label.text.contains("VZDÁLENOST 1666 m"), "HUD distance jumps by the technical frame offset after the turn")
	print("PLAYTEST_WORLD ", "PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails), " grass=", tufts)
	get_tree().quit(0 if fails.is_empty() else 1)
