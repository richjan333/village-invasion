class_name Env
extends RefCounted
# Dusk lighting shared by the game and the gallery.

static func build(parent: Node3D) -> void:
	var env := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.80)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true       # a little more contrast and saturation: the reference is crisper and more saturated
	env.adjustment_brightness = 0.7
	env.adjustment_contrast = 1.25
	env.adjustment_saturation = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = float(OS.get_environment("FOGBEGIN")) if OS.get_environment("FOGBEGIN") != "" else 38.0
	env.fog_depth_end = 95.0
	env.fog_depth_curve = 1.4
	env.fog_density = 0.35
	env.fog_light_color = Color(0.58, 0.66, 0.66)
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-9, -55, 0)      # dusk: the sun just above the roofs, long shadows
	sun.light_color = Color(1.0, 0.66, 0.42)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_blur = 1.8          # soft edges: the hard black tree triangles on the facades are gone
	sun.shadow_opacity = 0.82
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS   # 4 splits redrew the whole street four times: ~35 % faster frames
	parent.add_child(sun)
	# cool fill from the opposite side: shaded faces turn teal/blue instead of just darker (the reference has blue-green shadows)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 125, 0)
	fill.light_color = Color(0.45, 0.62, 0.95)
	fill.light_energy = 0.3
	fill.shadow_enabled = false
	parent.add_child(fill)
