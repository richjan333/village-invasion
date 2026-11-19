class_name Env
extends RefCounted
# Graphics F3 daylight profile; part-2 controller blends the forest profile.
static func build(parent: Node3D) -> void:
	Art.visual.set_night(0.0)
	var night := false
	var environment: Environment
	environment = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/visual/sky.gdshader")
	sm.set_shader_parameter("night",night)
	sky.sky_material = sm
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL     # the clouds drift (TIME), spread the radiance updates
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
	environment.fog_density = 0.004 if night else 0.0032
	environment.fog_aerial_perspective = 0.0 if night else 0.45   # the far panel blocks melt into the sky colour
	environment.fog_sky_affect = 0.2
	environment.volumetric_fog_enabled = night
	environment.volumetric_fog_density = 0.006
	environment.volumetric_fog_albedo = Color("8aa5b6")
	environment.volumetric_fog_length = 80.0
	environment.ssr_enabled = night and "--no-fx-ssr" not in OS.get_cmdline_user_args()
	var world := WorldEnvironment.new()
	world.environment = environment
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Moon" if night else "LateSun"
	sun.rotation_degrees = Vector3(-40,-125,0) if night else Vector3(-21,-55,0)
	sun.light_color = Color("8aafef") if night else Color("ffe9d0")
	sun.light_energy = 0.42 if night else 1.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.light_angular_distance = 0.8
	sun.directional_shadow_max_distance = 55
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	parent.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.name = "CoolFill"
	fill.rotation_degrees = Vector3(-40,130,0)
	fill.light_color = Color("9cc4d8")
	fill.light_energy = 0.06 if night else 0.12
	parent.add_child(fill)
