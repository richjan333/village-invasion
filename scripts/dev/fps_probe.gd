extends Node
# Dev: `godot --disable-vsync --path . -- --skipintro --part3=zetor --p3ride --fpsprobe[=seconds]` (needs a window): logs once a second the frame time, the script / physics time, the
# node count, draw calls and how many enemies / particles are alive while the hero drives or walks - to find what slows a stretch of the route down.

func run(main: Node) -> void:
	await get_tree().create_timer(4.0).timeout
	var secs := 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hitchab="):
			await _hitch_ab(main, a.substr(10).split(","))
			get_tree().quit()
			return
	if OS.get_cmdline_user_args().has("--bisect"):
		await _bisect(main)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--listproc"):
		var by := {}
		for d in main.find_children("*", "", true, false):
			if d.is_processing() or d.is_physics_processing():
				var sc: Script = d.get_script()
				var key := "%s (%s)" % [sc.resource_path.get_file() if sc else "-", d.get_class()]
				by[key] = int(by.get(key, 0)) + 1
		var keys := by.keys()
		keys.sort_custom(func(a, b): return by[a] > by[b])
		for k in keys:
			print("PROC %5d  %s" % [by[k], k])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--listnodes"):
		for c in main.get_children():
			var processing := 0
			for d in c.find_children("*", "", true, false):
				if d.is_processing() or d.is_physics_processing():
					processing += 1
			print("NODES %-34s %-22s desc=%6d processing=%4d" % [c.name, c.get_class(), c.find_children("*", "", true, false).size(), processing])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--shadowdump"):
		shadow_dump(main, main.player.global_position.x)
		get_tree().quit()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fpsprobe="):
			secs = float(a.substr(11))
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var ab := OS.get_cmdline_user_args().has("--fpsab")      # alternate: 0 as it is, 1 ProcessGate off (everything far away runs), 2 sun shadow off, 3 as it is
	var env := main.get_node("Part2EnvController") as Part2EnvController
	var sun_on: bool = env._sun.shadow_enabled
	var sums := [0.0, 0.0, 0.0, 0.0]
	var counts := [0, 0, 0, 0]
	var t := 0.0
	var acc := 0.0
	var n := 0
	var gpu := 0.0
	var worst := 0.0
	var proc := 0.0
	var phys := 0.0
	while t < secs:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		if ab:
			var v := int(t / 4.0) % 4
			var gate := main.get_node_or_null("ProcessGate")
			if gate:
				gate.set_process(v != 1)
				if v == 1:
					gate._wake_all_forced()
			env._sun.shadow_enabled = sun_on and v != 2
			if fmod(t, 4.0) > 1.0:      # settle after a switch
				sums[v] += d
				counts[v] += 1
		acc += d
		n += 1
		worst = maxf(worst, d)
		if OS.get_cmdline_user_args().has("--hitches") and d > 0.03:
			print("HITCH t=%.2f dt=%.0fms x=%.1f script=%.0f phys=%.0f draws=%d objs=%d" % [t, d * 1000.0, Part2.route_x(main.player.global_position.x), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.OBJECT_COUNT))])
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		if acc >= 1.0:
			var x: float = Part2.route_x(main.player.global_position.x)
			print("FPSPROBE t=%4.1f x=%6.1f y=%5.2f frame=%5.1fms worst=%5.1fms script=%5.1fms phys=%5.1fms gpu=%4.1fms nodes=%d objs=%d draws=%d enemies=%d" % [t, x, main.player.global_position.y, acc / n * 1000.0, worst * 1000.0, proc / n * 1000.0, phys / n * 1000.0, gpu / n, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), get_tree().get_nodes_in_group("enemy").size()])
			acc = 0.0
			n = 0
			worst = 0.0
			proc = 0.0
			phys = 0.0
			gpu = 0.0
	if ab:
		for v in 4:
			print("FPSAB variant %d (%s): %.1f ms avg over %d frames" % [v, ["as it is", "ProcessGate off", "no sun shadow", "as it is"][v], sums[v] / maxi(counts[v], 1) * 1000.0, counts[v]])
	get_tree().quit()

# `--shadowdump`: who casts shadows around the hero (counts by the name of the node's parent, instances of multimeshes included).
static func shadow_dump(root: Node, x_world: float, radius := 70.0) -> void:
	var groups := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		if absf(g.global_position.x - x_world) > radius and not (g is MultiMeshInstance3D):
			continue
		var key := "%s/%s [%s]" % [g.get_parent().get_parent().name if g.get_parent().get_parent() else "", g.get_parent().name, g.get_class()]
		var cnt := 1
		var tris := 0
		if g is MultiMeshInstance3D:
			cnt = (g as MultiMeshInstance3D).multimesh.visible_instance_count if (g as MultiMeshInstance3D).multimesh.visible_instance_count >= 0 else (g as MultiMeshInstance3D).multimesh.instance_count
			if (g as MultiMeshInstance3D).multimesh.mesh:
				tris = cnt * (g as MultiMeshInstance3D).multimesh.mesh.get_faces().size() / 3
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh:
			tris = (g as MeshInstance3D).mesh.get_faces().size() / 3
		if not groups.has(key):
			groups[key] = [0, 0]
		groups[key][0] += cnt
		groups[key][1] += tris
	var rows := groups.keys()
	rows.sort_custom(func(a, b): return groups[a][1] > groups[b][1])
	var total := 0
	for k in rows:
		total += groups[k][1]
	print("SHADOWDUMP total triangles in shadow casters: ", total)
	for i in mini(rows.size(), 30):
		print("SHADOWDUMP %8d tris %6d inst  %s" % [groups[rows[i]][1], groups[rows[i]][0], rows[i]])


# `--bisect` (use --part3=zetor, no --p3ride): the hero walks on; for each group of processing nodes (by script) alternately everything runs / the group is switched off.
func _bisect(main: Node) -> void:
	var p: Player = main.player
	p.bot = true
	p.god = true
	var groups := {}
	for d in main.find_children("*", "", true, false):
		if d.is_processing() or d.is_physics_processing():
			var sc: Script = d.get_script()
			if sc and d != self and d != p:
				var key := sc.resource_path.get_file()
				if not groups.has(key):
					groups[key] = []
				groups[key].append(d)
	var keys := groups.keys()
	keys.sort_custom(func(a, b): return groups[a].size() > groups[b].size())
	var base_sum := 0.0
	var base_n := 0
	print("BISECT groups: ", keys.size())
	for key in keys:
		for phase in 2:
			var off: Array = groups[key] if phase == 1 else []
			var saved := []
			for n in off:
				saved.append([n, n.is_processing(), n.is_physics_processing()])
				n.set_process(false)
				n.set_physics_process(false)
			var t := 0.0
			var sum := 0.0
			var cnt := 0
			var worst := 0.0
			while t < 2.5:
				await get_tree().process_frame
				p.inp.move = 1.0
				var d := get_process_delta_time()
				t += d
				if t > 0.5:
					sum += d
					cnt += 1
					worst = maxf(worst, d)
			for e in saved:
				if is_instance_valid(e[0]):
					e[0].set_process(e[1])
					e[0].set_physics_process(e[2])
			if phase == 0:
				base_sum = sum / maxi(cnt, 1)
			else:
				print("BISECT %-28s n=%3d  off: %.1f ms (worst %.0f)   base before: %.1f ms   x=%.0f" % [key, off.size(), sum / maxi(cnt, 1) * 1000.0, worst * 1000.0, base_sum * 1000.0, Part2.route_x(p.global_position.x)])


# `--hitchab=a,b,c` (with --p3ride): 3 s windows, each with one thing switched off (env | shadow | a script file name); counts the frames over 30 ms.
func _hitch_ab(main: Node, keys: PackedStringArray) -> void:
	var env := main.get_node("Part2EnvController") as Part2EnvController
	var sun_on: bool = env._sun.shadow_enabled
	var all := {}
	for d in main.find_children("*", "", true, false):
		if d.is_processing() or d.is_physics_processing():
			var sc: Script = d.get_script()
			if sc and d != self:
				var k := sc.resource_path.get_file()
				if not all.has(k):
					all[k] = []
				all[k].append(d)
	var list := ["base"]
	list.append_array(keys)
	list.append("base")
	for key in list:
		var saved := []
		match key:
			"env":
				env.set_process(false)
			"shadow":
				env._sun.shadow_enabled = false
			"base":
				pass
			_:
				for n in all.get(key, []):
					saved.append([n, n.is_processing(), n.is_physics_processing()])
					n.set_process(false)
					n.set_physics_process(false)
		var t := 0.0
		var hit := 0
		var cnt := 0
		var sum := 0.0
		while t < 3.0:
			await get_tree().process_frame
			var d := get_process_delta_time()
			t += d
			if t > 0.4:
				cnt += 1
				sum += d
				if d > 0.03:
					hit += 1
		env.set_process(true)
		env._sun.shadow_enabled = sun_on
		for e in saved:
			if is_instance_valid(e[0]):
				e[0].set_process(e[1])
				e[0].set_physics_process(e[2])
		print("HITCHAB %-22s hitches=%2d of %3d frames  avg %.1f ms  x=%.0f" % [key, hit, cnt, sum / maxi(cnt, 1) * 1000.0, Part2.route_x(main.player.global_position.x)])
