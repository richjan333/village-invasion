extends Node
# Real authored window and character; deterministic presentation samples.
var fails: Array[String] = []
func _ready() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok: fails.append(message); push_error(message)
func check_wall(npc: Npc) -> void:
	check(absf(npc._window_yaw - Npc.WINDOW_YAW_CENTER) <= PI/4 + .001, "%s turns more than 45 degrees from the window normal" % npc.model_name)
	if npc._arm_b:
		check(absf(npc._arm_b.position.z - npc._window_arm_z*.35) < .001, "%s swaps its support arm across the body" % npc.model_name)
	if npc._gun_pivot:
		check(absf(npc._gun_pivot.position.z - npc._window_gun_z*.65) < .001 and absf(npc._gun_pivot.rotation.y) < .001, "%s swaps its gun between hands" % npc.model_name)
		for mesh: MeshInstance3D in npc._gun_pivot.find_children("*", "MeshInstance3D", true, false):
			for corner in 8:
				var point: Vector3 = mesh.global_transform * mesh.get_aabb().get_endpoint(corner)
				check(absf(point.x - npc.global_position.x) < .60, "%s gun crosses a window jamb" % npc.model_name)
	# Pre-posed Tripo bodies carry the gun in the torso mesh: check the measured weapon points and belly slab the same way.
	if npc._model.has_meta("weapon_points"):
		for point in npc._window_weapon_points:
			var placed: Vector3 = npc._model.global_transform * point
			check(absf(placed.x - npc.global_position.x) < .60, "%s muzzle crosses a window jamb" % npc.model_name)
	if npc._model.has_meta("waist_box"):
		var slab: PackedVector3Array = npc._model.get_meta("waist_box")
		for a_local in slab:
			var a: Vector3 = npc._model.transform * a_local
			if a.y <= .04:
				check(a.z <= npc._window_wall_z - .05, "%s belly crosses facade below sill" % npc.model_name)
	# Independently sample the imported mesh bounds and all sill crossings.
	for part in npc._model.get_children():
		if not part is MeshInstance3D: continue
		var corners: Array[Vector3] = []
		var bottom := INF
		var top := -INF
		for corner in 8:
			var point: Vector3 = part.transform * part.get_aabb().get_endpoint(corner)
			bottom = minf(bottom, point.y)
			top = maxf(top, point.y)
			corners.append(npc._model.transform * point)
		if bottom >= npc._window_hip.y + .15 or top <= npc._window_hip.y - .2: continue
		for a in corners:
			if a.y <= .04:
				check(a.z <= npc._window_wall_z - .05, "%s body crosses facade below sill" % npc.model_name)
			for b in corners:
				if a.y < .04 and b.y > .04:
					var crossing := a.lerp(b, (.04-a.y)/(b.y-a.y))
					check(crossing.z <= npc._window_wall_z - .05, "%s body edge cuts sill" % npc.model_name)
func run() -> void:
	seed(1984)
	var film := OS.get_cmdline_user_args().has("--window-film")
	var review_x := 16.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window-x="): review_x = float(arg.trim_prefix("--window-x="))
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await get_tree().create_timer(.5).timeout
	if Game.state != Game.State.PLAY: main.story.skip()
	main.spawner.active = false
	main.player.locked = true
	main.player.god = true
	main.arena.set_physics_process(false)
	var subject: Npc
	var best := INF
	for npc: Npc in get_tree().get_nodes_in_group("npc"):
		npc.set_physics_process(false)
		if npc.mode == "window" and npc.armed and (npc.weapon == "rifle" or review_x > 340) and (npc.global_position.y < 6 or review_x > 340) and not npc.dormant:
			if review_x > 340 and absf(fposmod(npc.global_position.y, 3) - .9) > .02: continue
			var distance := absf(npc.global_position.x - review_x)
			if distance < best: best = distance; subject = npc
	check(subject != null, "No authored window neighbour found")
	if subject == null: get_tree().quit(1); return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window-model="):
			var replacement := Npc.new()
			var model_name := arg.trim_prefix("--window-model=")
			replacement.setup(model_name, model_name != "villager_old", "window", 1)
			replacement.position = subject.position
			main.level.add_child(replacement)
			replacement._window_wall_z = subject._window_wall_z
			replacement.set_physics_process(false)
			subject.hide()
			subject = replacement
	var aperture_found := false
	for node in main.level.find_children("*", "Node3D", true, false):
		if not node.has_meta("neighbour_holes"): continue
		for hole: Vector4 in node.get_meta("neighbour_holes"):
			if absf(hole.x-subject.global_position.x) < .01 and absf(hole.y-subject.global_position.y) < .01: aperture_found = true
	check(aperture_found, "Occupied window has no opening in the actual facade")
	subject.style = "reactive"
	print("WINDOW_REVIEW subject=",subject.model_name," weapon=",subject.weapon," at=",subject.global_position)
	var camera := Camera3D.new()
	main.add_child(camera)
	camera.fov = 42
	camera.position = subject.global_position + Vector3(2.1,1.4,6)
	camera.look_at(subject.global_position + Vector3(0,.65,.1))
	camera.current = true
	if film or OS.get_cmdline_user_args().has("--window-visual-only"): main.hud.hide()
	var target := Enemy.new()
	target.setup("drone" if review_x > 340 else "runner")
	main.level.add_child(target)
	target.set_physics_process(false)
	target.hide()
	target.global_position = Vector3(subject.global_position.x+9,maxf(.1, subject.global_position.y-4),0)
	var directory := ""
	var prefix := "window"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--window-review="): directory = arg.trim_prefix("--window-review=")
		if arg.begins_with("--window-prefix="): prefix = arg.trim_prefix("--window-prefix=")
	for state in ["idle","peek","duck","reload","left"]:
		subject._state = "peek" if state == "left" else state
		target.global_position.x = subject.global_position.x + (-9 if state == "left" else 9)
		subject._target = target
		subject._timer = 1000
		subject._scan_in = 1000
		subject._ammo = subject._max_ammo
		subject._reload_t = 0
		for i in (120 if state == "left" else 45):
			subject._physics_process(1.0/60)
			check_wall(subject)
			if film: await get_tree().process_frame
		await get_tree().create_timer(.15).timeout
		if directory != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(directory.path_join("%s_%s.png" % [prefix,state]))
	if film or OS.get_cmdline_user_args().has("--window-visual-only"):
		print("WINDOW_FILM done")
		get_tree().quit()
		return
	# Find and engage a street target through the actual authored window.
	target.global_position = Vector3(subject.global_position.x+9,maxf(.1, subject.global_position.y-4),0)
	target.hp = 1000
	subject._state = "idle"
	subject._target = null
	subject._timer = 0
	subject._scan_in = 0
	var fired_from_window := false
	for step in 600:
		var ammo_before := subject._ammo
		subject._physics_process(1.0/60)
		if subject._ammo < ammo_before: fired_from_window = true
	check(fired_from_window or not subject.armed, "The neighbour cannot find/fire at a street target through the actual window")
	print("WINDOW_STREET fired=",fired_from_window)
	var wall := Solid.make(Vector3(subject.global_position.x+4,maxf(4,subject.global_position.y),0), Vector3(1,10,30))
	main.level.add_child(wall)
	await get_tree().physics_frame
	subject._state = "idle"
	subject._target = null
	subject._scan_in = 0
	subject._ammo = subject._max_ammo
	var blocked_ammo := subject._ammo
	for step in 180: subject._physics_process(1.0/60)
	check(subject._ammo == blocked_ammo, "The window neighbour fires through an intervening wall")
	wall.queue_free()
	await get_tree().physics_frame
	# Exercise every authored body proportion, both firing directions and withdrawal.
	for model_name in ["villager_cap","villager_scarf","villager_m3","villager_f2","villager_f3","villager_old"]:
		var armed: bool = model_name != "villager_old"
		var npc := Npc.new()
		npc.setup(model_name, armed, "window", 1)
		npc.position = Vector3(3100,4,0)
		main.level.add_child(npc)
		npc.set_physics_process(false)
		check(npc._window_body_points.size() >= 8, "%s has no torso geometry bounds" % model_name)
		npc._window_wall_z = subject._window_wall_z
		npc.style = "reactive"
		npc._state = "peek"
		npc._timer = 1000
		npc._scan_in = 1000
		npc._target = target
		target.global_position = Vector3(3108,1,0)
		target.hp = 1000
		for step in 120:
			npc._physics_process(1.0/60)
			check_wall(npc)
		check(npc._pitch < .11, "%s bends too far over the sill" % model_name)
		var hip := npc._model.transform * npc._window_hip
		check(absf(hip.y - (.08 - npc._duck_depth*npc._duck)) < .001 and absf(hip.x) < .001, "%s hips drift off the sill" % model_name)
		check(npc._model.basis.determinant() > .9, "%s uses a mirrored or collapsed body" % model_name)
		if armed:
			print("WINDOW_CLEARANCE ", model_name, " muzzle=", npc._window_muzzle().z - npc.global_position.z, " wall=", npc._window_wall_z, " hip=",hip)
			check(npc._window_muzzle().z - npc.global_position.z > npc._window_wall_z + .10, "%s muzzle stays behind the open sash" % model_name)
			var hand_world := npc._arm_b.global_transform * npc._window_hand
			var grip_world := npc._gun_pivot.global_transform * Vector3(.5,-.04,0)
			check(hand_world.distance_to(grip_world) < .14, "%s support hand floats away from the gun" % model_name)
			check(npc._window_ready(), "%s never finishes leaning out" % model_name)
			target.global_position.x = 3092
			npc._timer = 0
			npc._shots_left = 1
			var shot := false
			var max_step := 0.0
			for step in 180:
				var before := npc._model.quaternion
				var ready_before := absf(npc._window_yaw - npc._window_left_yaw) < .025 and npc._window_exposure > .88
				var ammo_before := npc._ammo
				npc._physics_process(1.0/60)
				check_wall(npc)
				max_step = maxf(max_step, before.angle_to(npc._model.quaternion))
				if npc._ammo < ammo_before:
					shot = true
					check(ready_before, "%s shoots before turning and emerging" % model_name)
			check(shot, "%s never fires after changing sides" % model_name)
			check(max_step < .12, "%s turns abruptly (%.2f rad/frame)" % [model_name,max_step])
			check(npc._window_muzzle().z > npc.global_position.z + npc._window_wall_z + .10, "%s leaves the muzzle inside the wall when facing left" % model_name)
			print("WINDOW_MOTION ",model_name," max_turn_step=",max_step," fired=",shot)
		npc._state = "duck"
		npc._timer = 1000
		npc._target = null
		for step in 90:
			npc._physics_process(1.0/60)
			check_wall(npc)
		check(not npc.can_be_hit(), "%s stays exposed after withdrawing" % model_name)
		if armed:
			for direction in [1,-1,1]:
				npc._state = "peek"
				npc._target = target
				npc._timer = 1000
				target.global_position.x = npc.global_position.x + 8*direction
				for step in 12:
					var at := npc._model.position
					npc._physics_process(1.0/60)
					check(npc._model.position.is_finite() and npc._model.position.distance_to(at) < .06, "%s snaps during an interrupted turn" % model_name)
		npc.queue_free()
	print("WINDOW_TEST ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
