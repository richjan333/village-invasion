class_name Env
extends RefCounted
# Dusk lighting shared by the game and the gallery.

static func build(parent: Node3D) -> void:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.14, 0.40)
	sky_mat.sky_horizon_color = Color(0.98, 0.50, 0.32)
	sky_mat.sky_curve = 0.18
	sky_mat.ground_horizon_color = Color(0.55, 0.30, 0.34)
	sky_mat.ground_bottom_color = Color(0.15, 0.10, 0.20)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.50, 0.75)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = float(OS.get_environment("FOGBEGIN")) if OS.get_environment("FOGBEGIN") != "" else 24.0
	env.fog_depth_end = 95.0
	env.fog_depth_curve = 1.4
	env.fog_density = 0.45
	env.fog_light_color = Color(0.85, 0.45, 0.4)
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-20, -55, 0)
	sun.light_color = Color(1.0, 0.68, 0.45)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_blur = 1.8          # soft edges: the hard black tree triangles on the facades are gone
	sun.shadow_opacity = 0.82
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS   # 4 splits redrew the whole street four times: ~35 % faster frames
	parent.add_child(sun)
