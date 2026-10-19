extends Node3D

@export var night := false
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var environment: Environment
var material_cache := {}
var surface_shader = preload("res://surface.gdshader")
var _frames := 0
var _saved := false
var _times: Array[float] = []
var out_path := ""
var save_scene := false
var wide := false
var capture_frames := 240
var grass_detail := false

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_window().content_scale_size = Vector2i(1920,1080)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	rng.seed = 1984
	for arg in OS.get_cmdline_user_args():
		if arg == "--night": night = true
		if arg == "--wide": wide = true
		if arg == "--grass-detail": grass_detail = true
		if arg == "--save-scene": save_scene = true
		if arg.begins_with("--frames="): capture_frames = maxi(45,int(arg.trim_prefix("--frames=")))
		if arg.begins_with("--out="): out_path = arg.trim_prefix("--out=")
	build_lighting()
	if night: build_forest()
	else: build_village()
	build_camera()
	if save_scene: persist_scene.call_deferred()
	print("LAB_READY ", "forest" if night else "village", " instances=", get_tree().get_node_count())

func material(col: Color, r := 0.85, m := 0.0, kind := 0, vcol := false, linearize := false, emit := Color.BLACK, power := 0.0, foliage := false) -> ShaderMaterial:
	var key := str([col,r,m,kind,vcol,linearize,emit,power,foliage])
	if material_cache.has(key): return material_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://foliage.gdshader") if foliage else surface_shader
	mat.set_shader_parameter("base_color", col)
	mat.set_shader_parameter("rough", r)
	mat.set_shader_parameter("metal", m)
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("vertex_color", vcol)
	mat.set_shader_parameter("vertex_linearize", linearize)
	mat.set_shader_parameter("emission_color", Vector3(emit.r,emit.g,emit.b))
	mat.set_shader_parameter("emission_power", power)
	mat.set_shader_parameter("variation", 0.13 if kind in [1,3,4] else 0.055)
	mat.set_shader_parameter("bump_strength", 0.25 if kind in [0,2,3,4] else 0.07)
	material_cache[key] = mat
	return mat

func model(asset: String, pos: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var inst := (load("res://assets/"+asset+".glb") as PackedScene).instantiate() as Node3D
	inst.name = asset + "_" + str(get_child_count())
	add_child(inst)
	inst.position = pos
	inst.scale = Vector3.ONE*size
	inst.rotation.y = yaw
	restyle(inst, asset)
	if asset == "hero":
		var rest := inst.find_child("RestArm",true,false) as Node3D
		if rest: rest.hide()
	return inst

func restyle(node: Node, asset: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for surface in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(surface) as StandardMaterial3D
			if src == null: continue
			var label := src.resource_name.to_lower()
			var col := src.albedo_color
			var rough := 0.78
			var metal := 0.0
			var kind := 0
			var vcol := src.vertex_color_use_as_albedo or "vertex" in label
			var em := Color.BLACK
			var power := 0.0
			if src.emission_enabled:
				em = src.emission
				power = minf(src.emission_energy_multiplier, 2.0)
			if "wall" in label: col = Color("d8c7a3")
			elif "roof" in label:
				col = Color("9c4d36").lightened(0.10 if "hi" in label else 0.0).darkened(0.12 if "dark" in label else 0.0)
				kind = 2
			elif "wood" in label or "walnut" in label or "bark" in label:
				kind = 1
				rough = 0.82
				if "world" in label: col = Color("73513b").lightened(0.08 if "hi" in label else 0.0)
			elif "trim" in label: col = Color("e7dcc5")
			elif "stone" in label: col = Color("88867c")
			elif label == "hill": col = Color("6c817b")
			elif "brick" in label: col = Color("865642") if not "mortar" in label else Color("a29b89")
			elif "steel" in label or "brass" in label or "chrome" in label:
				rough = 0.27
				metal = 0.8
				kind = 6
			elif "glass" in label:
				col = Color("263d45")
				rough = 0.12
				metal = 0.25
				kind = 6
			elif "body_car" in label:
				col = Color("39736e")
				rough = 0.29
				metal = 0.4
				kind = 6
			elif "rubber" in label: rough = 0.95
			elif "leaf" in label or "foliage" in label or "needles" in label:
				rough = 0.93
				if "needles" not in label:
					col = Color("386039")
					vcol = false
			elif "jacket" in label or "denim" in label or "jeans" in label or "shirt" in label:
				kind = 5
				rough = 0.9
			elif "skin" in label or "ear_" in label:
				kind = 6
				rough = 0.63
			elif "hair" in label:
				kind = 6
				rough = 0.52
			if "signal" in label or "lens" in label:
				em = Color("c94aff")
				power = 2.5
			if "light" in label and asset in ["lamp","house_a","house_c","house_bungalow","panelak3"]:
				em = Color("ffc17d")
				power = 2.5 if night else 0.35
			var mat := material(col,rough,metal,kind,vcol,src.vertex_color_is_srgb,em,power,"leaf" in label or "foliage" in label or "needles" in label)
			if "needles" in label and src.albedo_texture != null:
				mat.set_shader_parameter("base_color",Color.WHITE)
				mat.set_shader_parameter("alpha_leaves",true)
				mat.set_shader_parameter("foliage_tex",src.albedo_texture)
			mi.set_surface_override_material(surface,mat)
	for child in node.get_children(): restyle(child,asset)

func box(label: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	mi.position = pos
	return mi

func build_lighting() -> void:
	environment = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://sky.gdshader")
	sm.set_shader_parameter("night",night)
	sky.sky_material = sm
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("40516a") if night else Color("7c94ab")
	environment.ambient_light_energy = 0.20 if night else 0.32
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.ssao_enabled = true
	environment.ssao_radius = 0.65
	environment.ssao_intensity = 1.15
	environment.ssil_enabled = true
	environment.ssil_intensity = 0.65
	environment.glow_enabled = true
	environment.glow_intensity = 0.28
	environment.glow_hdr_threshold = 1.3
	environment.fog_enabled = true
	environment.fog_light_color = Color("41627b") if night else Color("adbac0")
	environment.fog_density = 0.004 if night else 0.0015
	environment.fog_sky_affect = 0.2
	environment.volumetric_fog_enabled = night
	environment.volumetric_fog_density = 0.006
	environment.volumetric_fog_albedo = Color("8aa5b6")
	environment.volumetric_fog_length = 80.0
	environment.ssr_enabled = night
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Moon" if night else "LateSun"
	sun.rotation_degrees = Vector3(-40,-125,0) if night else Vector3(-21,-55,0)
	sun.light_color = Color("8aafef") if night else Color("ffe0ad")
	sun.light_energy = 0.42 if night else 1.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.light_angular_distance = 0.8
	sun.directional_shadow_max_distance = 85
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.name = "CoolFill"
	fill.rotation_degrees = Vector3(-40,130,0)
	fill.light_color = Color("9cc4d8")
	fill.light_energy = 0.06 if night else 0.12
	add_child(fill)

func point_light(pos: Vector3, col: Color, energy: float, radius: float, shadows := false) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = col
	lamp.light_energy = energy
	lamp.omni_range = radius
	lamp.omni_attenuation = 1.4
	lamp.shadow_enabled = shadows
	lamp.light_size = 0.3
	add_child(lamp)

func probe(pos: Vector3, size: Vector3) -> void:
	var rp := ReflectionProbe.new()
	rp.position = pos
	rp.size = size
	rp.max_distance = 65.0
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.box_projection = true
	rp.enable_shadows = true
	add_child(rp)

func build_village() -> void:
	box("Ground",Vector3(0,-0.25,-8),Vector3(100,0.5,80),material(Color("6a7350"),0.98,0,4))
	box("Asphalt",Vector3(0,0.005,2.7),Vector3(60,0.08,8),material(Color("414144"),0.91,0,3))
	var pave := material(Color("aaa490"),0.91,0,0)
	for x in range(-30,31):
		for z in range(2):
			box("Paving",Vector3(x*0.93,0.10,-0.5-z*0.78),Vector3(0.917,0.20,0.765),pave)
		box("Curb",Vector3(x*0.93,0.14,0.01),Vector3(0.917,0.28,0.20),pave)
	for x in [-24,-17,-10,-3,4,11,18,25]:
		box("RoadPaint",Vector3(x,0.05,3.0),Vector3(2.3,0.007,0.085),material(Color("c1bca2"),0.97,0,6))
	model("house_bungalow",Vector3(-4.2,0,-6.5),1.0)
	model("house_c",Vector3(7.8,0,-8.0),0.77)
	model("house_a",Vector3(-16,0,-10),0.8)
	model("house_bungalow",Vector3(19,0,-9),0.95)
	for x in range(-12,13):
		model("fence",Vector3(x*2.3,0.17,-2.65))
	model("car_teal",Vector3(7.4,0.05,0.95),1.12)
	model("hero",Vector3(-4.1,0.05,1.2))
	model("runner",Vector3(5,0.05,2.1),0.9,PI)
	model("drone",Vector3(9.2,4.9,-0.3),1.05)
	model("lamp",Vector3(1.1,0,-1.1))
	for dz in [-0.18,0.18]:
		for side in [-1.0,1.0]:
			var last := Vector3(1.1,5.6,-1.1+dz)
			for i in range(1,13):
				var t := i/12.0
				var next := Vector3(1.1+side*t*24.0,5.6-sin(t*PI)*0.35,-1.1+dz)
				cable(last,next)
				last = next
	for data in [[2.0,-6.0,1.5],[-11.0,-5.0,1.65],[14.0,-7.0,1.8],[-20.0,-9.0,2.1]]:
		model("oak" if data[0] > 0 else "oak2",Vector3(data[0],0,data[1]),data[2],rng.randf_range(-0.5,0.5))
	for x in [-13,-8,0,5,12,17]:
		model("bush_round",Vector3(x,0,-3.4),rng.randf_range(0.8,1.3))
	for x in [-30,-13,14,31]:
		model("panelak3",Vector3(x,0,-60),0.85)
	for data in [[-37,-100,1.7],[-8,-110,2.0],[35,-115,2.6]]:
		var hill := model("hill",Vector3(data[0],-3,data[1]))
		hill.scale = Vector3(data[2]*1.8,data[2]*1.6,data[2])
	grass(1600,Vector2(-28,28),Vector2(-5.5,-2.9),0.19,Color("637849"))
	verge_ground(Vector2(-28,28),Vector2(6.68,10.0),Color("4b5b2c"))
	grass(22000,Vector2(-28,28),Vector2(6.76,10.0),0.23,Color("526632"))
	# Distant tree line keeps the skyline local and avoids a hard empty horizon.
	for i in 18:
		model("pine",Vector3(-40+i*4.7,0,-28-rng.randf()*10),rng.randf_range(1.2,2.0))
	probe(Vector3(1,2,0),Vector3(30,12,24))

func build_forest() -> void:
	box("ForestSoil",Vector3(0,-0.28,-15),Vector3(110,0.55,120),material(Color("323d32"),0.98,0,4))
	var road := material(Color("414b4b"),0.88,0,3).duplicate() as ShaderMaterial
	road.set_shader_parameter("wetness",0.97)
	box("WetForestRoad",Vector3(0,0.01,2),Vector3(80,0.08,7.5),road)
	for x in range(-16,17):
		box("FadedPaint",Vector3(x*4.0,0.056,2.0),Vector3(1.8,0.006,0.06),material(Color("8a948c"),0.75,0,6))
	for layer in 4:
		for i in 17:
			var x := -33.0+i*4.2+rng.randf_range(-1.6,1.6)
			var z := -3.5-layer*7.0+rng.randf_range(-1.0,1.0)
			if layer == 0 and x > -11 and x < 11: continue
			model("pine" if i%2 == 0 else "pine2",Vector3(x,0,z),rng.randf_range(1.6,2.8),rng.randf()*TAU)
	for x in [-17,-10,14,23]:
		model("oak",Vector3(x,0,-4),1.55,rng.randf()*TAU)
	for i in 22:
		model("bush_round",Vector3(rng.randf_range(-27,27),0,rng.randf_range(-5,-2.0)),rng.randf_range(0.8,1.8))
	grass(10000,Vector2(-35,35),Vector2(-5,-1.8),0.29,Color("425237"))
	verge_ground(Vector2(-35,35),Vector2(5.80,10.0),Color("344432"))
	grass(26000,Vector2(-35,35),Vector2(5.92,10.0),0.31,Color("3d5437"))
	model("hero",Vector3(-4.0,0.05,1.2))
	model("runner",Vector3(6.0,0.05,0.8),0.95,PI)
	model("drone",Vector3(5.7,4.4,-1.0),1.1)
	model("car_teal",Vector3(-7.7,0.05,1.2),1.0)
	model("lamp",Vector3(-6.4,0,-1.8))
	point_light(Vector3(-4.9,4.9,1.6),Color("ffc17b"),11.0,10.0,true)
	point_light(Vector3(-4.0,2.6,3.0),Color("ffc994"),1.5,5.0)
	point_light(Vector3(5.7,3.1,0.6),Color("c45bff"),5.0,8.0)
	point_light(Vector3(-3.8,2.7,5),Color("a4d8eb"),1.0,9.0)
	probe(Vector3(0,2,0),Vector3(40,15,30))

func cable(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "OverheadWire"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.012
	mesh.bottom_radius = 0.012
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 5
	mi.mesh = mesh
	mi.material_override = material(Color("313633"),0.8,0.1,6)
	mi.position = (a+b)*0.5
	mi.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func verge_height(x: float, z: float) -> float:
	return 0.008+0.017*sin(x*1.1+z*2.5)+0.009*sin(x*3.7-z*1.8)

func verge_ground(xrange: Vector2, zrange: Vector2, tint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := int(ceil((xrange.y-xrange.x)/0.35))
	var nz := int(ceil((zrange.y-zrange.x)/0.3))
	for x in nx:
		for z in nz:
			var corners: Array[Vector3] = []
			for delta in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var px := lerpf(xrange.x,xrange.y,(x+delta.x)/nx)
				var pz := lerpf(zrange.x,zrange.y,(z+delta.y)/nz)
				corners.append(Vector3(px,verge_height(px,pz),pz))
			for i in [0,2,1,0,3,2]: st.add_vertex(corners[i])
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://verge.gdshader")
	mat.set_shader_parameter("grass_color",tint)
	mat.set_shader_parameter("soil_color",Color("514535") if not night else Color("30342d"))
	var mi := MeshInstance3D.new()
	mi.name = "IrregularSoilVerge"
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)

func grass_mesh(height: float, variant: int) -> ArrayMesh:
	var local := RandomNumberGenerator.new()
	local.seed = 8931+variant*713
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each tuft has six individual curved ribbons, not three upright triangles.
	for blade in 6:
		var angle := local.randf()*TAU
		var along := Vector3(cos(angle),0,sin(angle))
		var across := Vector3(-sin(angle),0,cos(angle))
		var base := along*local.randf_range(0.0,0.065)
		var tall := height*local.randf_range(0.62,1.3)
		var lean := along*tall*local.randf_range(0.25,0.9)
		var width := local.randf_range(0.006,0.014)
		if variant == 3:
			tall *= 0.42
			lean = along*height*local.randf_range(0.32,0.65)
			width *= 2.4
		for segment in 4:
			var points: Array[Vector3] = []
			var colors: Array[Color] = []
			for step in [segment,segment+1]:
				var t := float(step)/4.0
				var center := base+Vector3(0,tall*t,0)+lean*t*t
				var w := width*(1.0-t)*(0.75+sin(t*PI)*0.55)
				var shade := lerpf(0.62,1.18,smoothstep(0.0,1.0,t))
				var color := Color(shade*1.02,shade,shade*0.87)
				points.append(center-across*w)
				points.append(center+across*w)
				colors.append(color)
				colors.append(color)
			for i in [0,1,3,0,3,2]:
				st.set_color(colors[i])
				st.add_vertex(points[i])
	st.generate_normals()
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://grass.gdshader")
	mesh.surface_set_material(0,mat)
	return mesh

func grass(count: int, xrange: Vector2, zrange: Vector2, height: float, color: Color) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 29418
	noise.frequency = 0.65
	var buckets := {}
	var meshes: Array[ArrayMesh] = []
	for variant in 4: meshes.append(grass_mesh(height,variant))
	# Scatter by organic density patches and leave a ragged, shorter road edge.
	for i in count:
		var x := rng.randf_range(xrange.x,xrange.y)
		var z := rng.randf_range(zrange.x,zrange.y)
		var n := noise.get_noise_2d(x,z)
		var density := clampf(0.76+n*1.3,0.18,1.0)
		if rng.randf() > density: continue
		var edge := smoothstep(zrange.x,zrange.x+0.55+rng.randf()*0.28,z)
		var size := rng.randf_range(0.65,1.25)*(0.35+edge*0.65)*(0.8+n*0.45)
		var variant := rng.randi_range(0,3)
		var tile := int(floor(x/4.0))
		var key := Vector2i(tile,variant)
		if not buckets.has(key): buckets[key] = []
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size*rng.randf_range(0.8,1.2),size,size))
		var y := verge_height(x,z) if z > 5.75 else 0.01
		var transform := Transform3D(basis,Vector3(x,y,z))
		var tint := color.lerp(Color("8b824e"),rng.randf()*0.22).lightened(rng.randf_range(-0.025,0.06)).srgb_to_linear()
		buckets[key].append([transform,tint])
	var cluster_count := 0
	for key in buckets:
		var items: Array = buckets[key]
		var mult := MultiMesh.new()
		mult.transform_format = MultiMesh.TRANSFORM_3D
		mult.use_colors = true
		mult.mesh = meshes[key.y]
		mult.instance_count = items.size()
		for i in items.size():
			mult.set_instance_transform(i,items[i][0])
			mult.set_instance_color(i,items[i][1])
		var mi := MultiMeshInstance3D.new()
		mi.name = "GrassTufts_%d_%d" % [key.x,key.y]
		mi.multimesh = mult
		# Fine blades receive light / shadows; avoid another cascade pass per blade.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		cluster_count += items.size()
	print("LAB_GRASS tufts=",cluster_count," blades=",cluster_count*6," culling_batches=",buckets.size())

func build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "RenderCamera"
	camera.fov = 38.0 if not wide else 52.0
	camera.position = Vector3(0,3.2,15.8) if not wide else Vector3(0,4.6,22.0)
	add_child(camera)
	camera.look_at(Vector3(0,1.7,-3.0))
	if grass_detail:
		camera.position = Vector3(-1.6,1.0,11.2)
		camera.fov = 42.0
		camera.look_at(Vector3(0,0.12,7.8))
	camera.current = true

func persist_scene() -> void:
	# A second scene contains the full generated hierarchy for direct editor inspection.
	var scene_root := Node3D.new()
	scene_root.name = "ForestRender" if night else "VillageRender"
	add_child(scene_root)
	for node in get_children():
		if node != scene_root: node.reparent(scene_root)
	for node in scene_root.find_children("*","",true,false): node.owner = scene_root
	var packed := PackedScene.new()
	var error := packed.pack(scene_root)
	if error == OK: error = ResourceSaver.save(packed,"res://forest_baked.tscn" if night else "res://village_baked.tscn")
	print("LAB_SCENE_SAVED ",error)

func _process(delta: float) -> void:
	_frames += 1
	if _frames > capture_frames/2: _times.append(delta)
	if out_path == "" or _saved or _frames < capture_frames: return
	_saved = true
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(out_path)
	var total := 0.0
	for t in _times: total += t
	var metrics := {"scene":"forest" if night else "village","wide":wide,"width":image.get_width(),"height":image.get_height(),"gpu":RenderingServer.get_video_adapter_name(),"engine":Engine.get_version_info().string,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"mean_process_delta_ms":1000.0*total/maxi(_times.size(),1),"frames":capture_frames,"sample_frames":_times.size(),"note":"Static render study, vsync disabled. Process delta is not a GPU timestamp or gameplay benchmark."}
	var file := FileAccess.open(out_path.get_basename()+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(metrics,"\t"))
	file.close()
	print("LAB_CAPTURE ",JSON.stringify(metrics)," error=",error)
	# Release scene-owned reflection targets before shutting down RenderingDevice.
	for node in get_children(): node.queue_free()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().quit(error)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE: get_tree().quit()
