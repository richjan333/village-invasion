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
	p.global_position = Vector3(fx + Part2.FRAME_B_X, 1.5, zpos)
	p.velocity = Vector3.ZERO
	var falls0 := P3ForestRun.falls
	var t := 0.0
	var last := -1.0
	while t < 14.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		p.inp.move = dir if t < 9.0 else 0.0
		if t - last >= 0.25:
			last = t
			print("POND t=%.2f x=%.2f y=%.2f z=%.2f vy=%.2f floor=%s falls=%d" % [t, p.global_position.x - Part2.FRAME_B_X, p.global_position.y, p.global_position.z, p.velocity.y, p.is_on_floor(), P3ForestRun.falls - falls0])
	get_tree().quit()

const Nature_PONDS := [[2344.0, 2368.0, -2.5, 7.0, 1.4, 3.5], [2491.0, 2497.0, -17.0, 23.0, 1.1, 1.8]]
