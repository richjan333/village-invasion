extends Node
# Dev (temporary): walk the hero into the part-3 pond and watch what happens.
func run(main: Node) -> void:
	await get_tree().create_timer(3.0).timeout
	var p: Player = main.player
	p.bot = true
	p.god = true
	var pd: Array = Nature_PONDS[0]
	var args := OS.get_cmdline_user_args()
	var dir := 1.0
	var zpos := 0.0
	for a in args:
		if a.begins_with("--pondprobe="):
			var parts := a.substr(12).split(",")
			dir = float(parts[0])
			zpos = float(parts[1])
	var fx: float = (pd[0] - 7.0) if dir > 0.0 else (pd[1] + 7.0)
	var drop := dir == 0.0      # 0: drop the hero from above into the middle of the pond
	if drop:
		fx = (pd[0] + pd[1]) * 0.5
	p.global_position = Vector3(fx + (Part2.FRAME_B_X + Part2.FIELD_EXTRA), 1.5, zpos)
	p.velocity = Vector3.ZERO
	var dr = main.director      # the fights behind / around the pond are not part of this test
	while dr._next < dr._encs.size() and float(dr._encs[dr._next].x) < Part2.route_of(fx + 60.0):
		dr._next += 1
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	if drop:      # drop the hero at every metre of both waters: is he fished out every time?
		for pd2 in Nature_PONDS:
			var x := float(pd2[0]) - 5.0
			while x <= float(pd2[1]) + 5.0:
				p.global_position = Vector3(x + (Part2.FRAME_B_X + Part2.FIELD_EXTRA), 1.2, zpos)
				p.velocity = Vector3.ZERO
				var f0 := P3ForestRun.falls
				var tt := 0.0
				while tt < 1.5:
					await get_tree().physics_frame
					tt += get_physics_process_delta_time()
				var gx := p.global_position.x - (Part2.FRAME_B_X + Part2.FIELD_EXTRA)
				var inside := gx > float(pd2[0]) - 3.0 and gx < float(pd2[1]) + 3.0
				print("DROP pond@%.0f x=%.1f fell=%d -> x=%.1f y=%.2f floor=%s %s" % [pd2[0], x, P3ForestRun.falls - f0, gx, p.global_position.y, p.is_on_floor(), "STUCK IN WATER?" if inside and p.global_position.y < -0.2 else ""])
				x += 0.5
		get_tree().quit()
		return
	var falls0 := P3ForestRun.falls
	var t := 0.0
	var last := -1.0
	while t < 14.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		p.inp.move = dir if t < 9.0 else 0.0
		if drop:
			p.inp.move = 0.0
		if t - last >= 0.25:
			last = t
			print("POND t=%.2f x=%.2f y=%.2f z=%.2f vy=%.2f floor=%s falls=%d" % [t, p.global_position.x - (Part2.FRAME_B_X + Part2.FIELD_EXTRA), p.global_position.y, p.global_position.z, p.velocity.y, p.is_on_floor(), P3ForestRun.falls - falls0])
	print("WALKEND dir=%s x=%.2f y=%.2f floor=%s falls=%d" % [str(dir), p.global_position.x - (Part2.FRAME_B_X + Part2.FIELD_EXTRA), p.global_position.y, str(p.is_on_floor()), P3ForestRun.falls - falls0])
	get_tree().quit()

const Nature_PONDS := [[2344.0, 2368.0, -2.5, 7.0, 1.4, 3.5], [2491.0, 2497.0, -17.0, 23.0, 1.1, 1.8]]
