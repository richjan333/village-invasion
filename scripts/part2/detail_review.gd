extends Node
# Opakovatelná obrazová kontrola a měření, bez úprav hlavního spouštěče.
# godot --disable-vsync --path . res://scripts/part2/detail_review.tscn -- --p2-review=/tmp/p2-review
# V headless režimu provede pouze strukturální kontroly; FPS nepředstírá.
const STOPS := [1048.0, 1100.0, 1158.0, 1190.0, 1248.0, 1284.0,
	1348.0, 1410.0, 1450.0, 1538.0, 1600.0, 1668.0, 1728.0, 1798.0, 1850.0, 1910.0]
var failures: Array[String] = []
var output := "/tmp/p2-review"
var main: Node3D
var rendered := false

func _ready() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--p2-review="):
			output = arg.trim_prefix("--p2-review=")
	rendered = DisplayServer.get_name() != "headless"
	if rendered:
		check(DirAccess.make_dir_recursive_absolute(output) == OK, "Nelze vytvořit adresář snímků")
	main = get_node("Main")
	if Game.state != Game.State.PLAY:
		main.story.skip()
	main.player.god = true
	main.spawner.active = false
	main.begin_part2()
	main.director.set_physics_process(false)
	main.director._next = main.director._encs.size()
	main.get_node("Part2Setpieces").set_physics_process(false)
	main.get_node("Part2Setpieces").finale.set_physics_process(false)
	main.player.set_physics_process(false)
	await get_tree().process_frame
	_material_check()
	var jzd: JzdFinale = main.get_node("Part2Setpieces").finale
	check(jzd.report_edit(2).contains("zahraniční stáž"), "Zpráva při 2 důkazech")
	check(jzd.report_edit(3).contains("směrem vzhůru"), "Zpráva při 3 důkazech")
	check(jzd.report_edit(4).contains("Příčina vyšetřována"), "Zpráva při 4 důkazech")
	check(jzd.report_edit(5).contains("mimozemskou technikou"), "Úplná zpráva")
	check(not Part2.root.get_node("FrameB/JzdDistantShip").visible, "Předčasně viditelná mateřská loď")
	for x in STOPS:
		main.cam.turning = false
		main.cam._turn_shot = false
		main.cam.view_yaw = 0.0
		main.player.locked = false
		Part2.set_frame_b(x >= Part2.JUNCTION_X)
		main.cam.turn_finished = Part2.frame_b
		main.player.global_position = Vector3(Part2.world_x(x), 0.05, 0)
		main.cam.snap()
		await get_tree().create_timer(0.15).timeout
		if rendered:
			await _sample("%s_%d" % [Part2.zone_id(x), int(x)])
			if x == Part2.JUNCTION_X:
				Part2.set_frame_b(false)
				for fraction in [0.0, 0.5, 1.0]:
					main.cam.preview_turn(fraction)
					await _sample("junction_%03d" % int(fraction * 100))
	if rendered:
		# Stejná kamera a prostředí pro klid, boj i trosky; šest doprovodů je strop finále.
		for i in 6:
			var enemy := Enemy.new()
			enemy.setup(["runner", "drone", "heavy"][i % 3])
			enemy.position = main.player.global_position + Vector3(-8 + i * 3, 4 if i % 3 == 1 else 0.1, 0)
			main.add_child(enemy)
		await get_tree().create_timer(0.5).timeout
		var combat := await _sample("jzd_1910_fight")
		for enemy in get_tree().get_nodes_in_group("enemy"):
			enemy.take_damage(9999)
		await get_tree().create_timer(0.5).timeout
		var rubble := await _sample("jzd_1910_rubble")
		print("P2DETAIL navýšení proti klidu: boj=%d trosky=%d" % [combat - _calm_calls, rubble - _calm_calls])
		main.player.global_position.x = Part2.world_x(1850)
		main.cam.snap()
		var finale: JzdFinale = main.get_node("Part2Setpieces").finale
		finale.start()
		await get_tree().create_timer(7.2).timeout
		await _sample("finale_abduction")
		finale.rescue()
		await get_tree().create_timer(2).timeout
		await _sample("finale_rescue")
	else:
		print("P2DETAIL HEADLESS: obraz, FPS a draw calls vyžadují desktopový běh.")
	print("P2DETAIL ", "OK" if failures.is_empty() else "FAIL: " + "; ".join(failures))
	get_tree().quit(0 if failures.is_empty() else 1)

var _calm_calls := 0

func _sample(title: String) -> int:
	# Nezapočítávat první snímky po přesunu / kompilaci shaderů.
	for i in 30:
		await get_tree().process_frame
	var sum_calls := 0
	var max_calls := 0
	var sum_ms := 0.0
	var max_ms := 0.0
	for i in 120:
		await get_tree().process_frame
		var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var ms := get_process_delta_time() * 1000
		sum_calls += calls
		max_calls = maxi(max_calls, calls)
		sum_ms += ms
		max_ms = maxf(max_ms, ms)
	var avg := sum_calls / 120
	print("P2DETAIL %s calls_avg=%d calls_max=%d frame_avg=%.2fms frame_max=%.2fms" % [title, avg, max_calls, sum_ms / 120, max_ms])
	await RenderingServer.frame_post_draw
	check(get_viewport().get_texture().get_image().save_png(output.path_join(title + ".png")) == OK, "Uložení snímku " + title)
	if title == "jzd_1910":
		_calm_calls = avg
	elif title in ["jzd_1910_fight", "jzd_1910_rubble"]:
		check(max_calls - _calm_calls <= 400, "Překročen rozpočet +400 draw calls: " + title)
	return avg

func _material_check() -> void:
	# Skutečné sloučení dvou různých materiálů včetně emise.
	var node := Node3D.new()
	add_child(node)
	var k := Part2Kit.new(node)
	var a := k.box(Vector3.ZERO, Vector3.ONE, Color("8a443c"))
	var b := k.cyl(Vector3(2, 0, 0), 0.3, 1, Color("dfcfaa"), false, Color("dfcfaa"), 0.7)
	var expected := [a.material_override, b.material_override]
	Art.merge_static(node, [])
	var merged := node.get_node("Merged") as MeshInstance3D
	check(merged.mesh.get_surface_count() == 2, "Slučování ztratilo rozdílné materiály")
	for surface in merged.mesh.get_surface_count():
		check(merged.get_active_material(surface) in expected, "Slučování ztratilo barvu nebo emisi")
	node.queue_free()
	var foliage := Part2.root.find_children("*", "MultiMeshInstance3D", true, false)
	check(foliage.size() >= 10, "Chybí instancovaný podrost")
	for item in foliage:
		# Tree canopies (VisualTrees: "FineCanopy", renamed when a model has several leaf surfaces; 80 m range, no shadows) are exempt; they are not undergrowth.
		if item.name.begins_with("FineCanopy") or (item.visibility_range_end == 80.0 and item.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
			continue
		check(item.multimesh.instance_count <= 160, "Příliš dlouhá skupina podrostu: %s (%d)" % [item.get_path(), item.multimesh.instance_count])
