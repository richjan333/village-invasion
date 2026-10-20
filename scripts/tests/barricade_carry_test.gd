extends Node
var main: Node3D
var site: BarricadeSite
var film := false
var fails: Array[String] = []
var samples := 0
var max_stretch := 0.0
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	seed(1984)
	film = OS.get_cmdline_user_args().has("--carry-film")
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene = main
	await get_tree().create_timer(.5).timeout
	if Game.state != Game.State.PLAY: main.story.skip()
	main.spawner.active = false
	for npc in get_tree().get_nodes_in_group("npc"):
		npc.set_physics_process(false)
	main.player.locked = true
	main.player.god = true
	main.arena.set_physics_process(false)
	for s: BarricadeSite in main.level.sites:
		s.set_process(false)
		s.started = true
	site = main.level.sites[0]
	var camera := Camera3D.new()
	main.add_child(camera)
	camera.fov = 43
	camera.position = Vector3(site.site_x+1.8,2.4,5.2)
	camera.look_at(Vector3(site.site_x-.9,.85,.5))
	camera.current = true
	main.hud.hide()
	Game.set_process(false)
	if not film or OS.get_cmdline_user_args().has("--carry-gallery"):
		await gallery()
	if OS.get_cmdline_user_args().has("--carry-gallery"):
		finish()
		return
	if OS.get_cmdline_user_args().has("--carry-stress"):
		await placements()
		finish()
		return
	await demonstrate("beam", 2,"villager_scarf")
	await demonstrate("bucket", 3,"villager_old")
	await demonstrate("barrow",4,"villager_cap")
	if not film:
		await interruption()
	finish()
func finish() -> void:
	if max_stretch > 1.6: fails.append("Arm stretches more than 60 percent")
	print("CARRY_REVIEW ","PASS" if fails.is_empty() else str(fails)," samples=",samples," max_stretch=",max_stretch)
	get_tree().quit(0 if fails.is_empty() else 1)
func demonstrate(kind: String, slot: int, model_name: String) -> void:
	var c := site._make_carrier(kind,model_name)
	c.position = Vector3(site.site_x-2.8,0,-1.0)
	c.set_meta("slot", slot)
	await site._walk(c, Vector3(site.site_x-2.8,0,.5), site._carry_speed(kind))
	await site._walk(c, Vector3(site.site_x+BarricadeSite.SLOTS[slot].x-.45,0,.6), site._carry_speed(kind))
	await site._put_down(c,slot,kind)
	await site._walk(c, Vector3(site.site_x-2.8,0,.5), BarricadeSite.EMPTY_SPEED)
	site._dismiss(c)
	await get_tree().create_timer(.25).timeout

func _process(_delta: float) -> void:
	if site == null: return
	for c in site._carriers:
		if not is_instance_valid(c): continue
		var pose: CarrierPose = c.get_meta("pose")
		if pose.model.has_meta("carry_anchor"): continue      # pre-posed Tripo body: its hands are part of the mesh
		if pose.arms.size() != 2:
			if not fails.has("Missing imported hands"): fails.append("Missing imported hands")
		if not pose.holding or not is_instance_valid(pose.junk): continue
		for arm in pose.arms:
			if pose.kind == "bucket" and arm.side < 0: continue
			var expected := pose.junk.to_global(pose.grips[arm.grip])
			var hand: Vector3 = arm.node.to_global(arm.hand)
			if hand.distance_to(expected) > .035 and not fails.has("Hand leaves load"): fails.append("Hand leaves load")
			if arm.node.basis.determinant() > max_stretch and arm.node.basis.determinant() > 1.5:
				print("CARRY_REACH ",pose.model.name," ",pose.kind," stretch=",arm.node.basis.determinant()," shoulder=",arm.node.global_position," hand=",hand)
			max_stretch = maxf(max_stretch,arm.node.basis.determinant())
			samples += 1

func gallery() -> void:
	var directory := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--carry-review="): directory = arg.trim_prefix("--carry-review=")
	for model_name in BarricadeSite.CARRIERS:
		for kind in BarricadeSite.BOTTOM + BarricadeSite.TOP:
			var c := site._make_carrier(kind,model_name)
			c.position = Vector3(site.site_x-.6,0,.6)
			c.rotation.y = -PI/2-.25
			var pose: CarrierPose = c.get_meta("pose")
			for i in 15: pose.apply(1.0/60,c.get_meta("loco"),1.1)
			_process(0)
			if directory != "" and kind in ["beam","door","barrow"] and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(directory.path_join(model_name+"-"+kind+".png"))
			site._dismiss(c)
	print("CARRY_GRIPS all 6 models / 12 loads checked")
func interruption() -> void:
	var c := site._make_carrier("door","villager_f2")
	c.position = Vector3(site.site_x+BarricadeSite.SLOTS[5].x-.45,0,.6)
	c.set_meta("slot",5)
	site._put_down(c,5,"door")
	await get_tree().create_timer(.75).timeout
	main.player.position.x = site.site_x-5
	site.finish(false)
	await get_tree().create_timer(8).timeout
	if not site._carriers.is_empty(): fails.append("Carriers remain after interrupted placement")
	for piece in site._pieces:
		if not is_instance_valid(piece): fails.append("Missing piece after phase change")

func placements() -> void:
	for model_name in BarricadeSite.CARRIERS:
		for kind in BarricadeSite.BOTTOM + BarricadeSite.TOP:
			var slot := 10 if kind in ["beam","ladder","chair","gnome"] else 2
			var c := site._make_carrier(kind,model_name)
			c.position = Vector3(site.site_x+BarricadeSite.SLOTS[slot].x-.45,0,.6)
			c.set_meta("slot",slot)
			site._placed = 0
			await site._put_down(c,slot,kind)
			var piece: Node3D = site._pieces[slot]
			if piece == null: fails.append("Load did not reach pile")
			else:
				var bottom := INF
				for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
					for surface in mesh.mesh.get_surface_count():
						for vertex in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
							bottom = minf(bottom,(mesh.global_transform*vertex).y)
				if absf(bottom-BarricadeSite.SLOTS[slot].y) > .025: fails.append("%s %s resting layer error %.3f" % [model_name,kind,bottom-BarricadeSite.SLOTS[slot].y])
				piece.queue_free()
				site._pieces[slot] = null
			site._dismiss(c)
	print("CARRY_PLACEMENT all 6 models / 12 loads checked")
