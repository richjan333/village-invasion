class_name Part2EnvController
extends Node
## Part-2 lighting only. Boundaries come from Part2.ZONES; a reversible 40 m
## smoothstep blends every numeric/color/vector value, including sky uniforms.

const TRANSITION_METERS := 65.0
const APPLY_STEP := 0.75           # metres the hero walks before the blend between two zones is recomputed
const SKY_SHADER := preload("res://shaders/sky_p2.gdshader")
const SKY_KEYS := ["top_color", "mid_color", "horizon_color", "ground_color", "glow_color",
	"sun_direction", "cloud_amount", "sun_amount", "sun_disc_color", "night_amount",
	"moon_direction", "star_amount", "horizon_width", "hill_amount", "hill_color"]
const ENV_KEYS := ["ambient_light_color", "ambient_light_energy", "fog_light_color",
	"fog_depth_begin", "fog_depth_end", "fog_density", "fog_depth_curve",
	"adjustment_brightness", "adjustment_contrast", "adjustment_saturation",
	"glow_intensity", "glow_bloom"]

var _env: Environment
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _sky_material: ShaderMaterial
var _fixed_zone := ""
var _last_x := INF
var _applied := {}                 # the look that is on the environment now; an unchanged look is not written again
var _last_frame_b := false
var _p4_applied := false
var _presets: Array[Dictionary] = []
var _effects: Node3D
const FOREST_FIREFLIES := false
var _fireflies: CPUParticles3D
var _fly_lights: Array[OmniLight3D] = []      # three faint green glows that drift near the hero in the forest, like fireflies lighting the ferns
var _fly_t := 0.0

static func preset(zone_id: String) -> Dictionary:
	# Estate deliberately matches Env.build, including its original sky colors.
	var p := {
		"sun_rotation": Vector3(-20, -55, 0), "sun_color": Color(1.0, 0.78, 0.55), "sun_energy": 1.15,
		"shadow_opacity": 0.82, "shadow_blur": 1.8,
		"fill_rotation": Vector3(-35, 125, 0), "fill_color": Color(0.45, 0.62, 0.95), "fill_energy": 0.3,
		"ambient_light_color": Color(0.55, 0.62, 0.80), "ambient_light_energy": 0.8,
		"fog_light_color": Color(0.58, 0.66, 0.66), "fog_depth_begin": 38.0,
		"fog_depth_end": 95.0, "fog_density": 0.35, "fog_depth_curve": 1.4,
		"adjustment_brightness": 0.7, "adjustment_contrast": 1.25, "adjustment_saturation": 1.4,
		"glow_intensity": 0.25, "glow_bloom": 0.05,
		"top_color": Color(0.16, 0.10, 0.42), "mid_color": Color(0.88, 0.30, 0.34),
		"horizon_color": Color(1.0, 0.55, 0.12), "ground_color": Color(0.28, 0.14, 0.22),
		"glow_color": Color(1.0, 0.82, 0.48), "sun_direction": Vector3(0.30, 0.2, -1.0),
		"cloud_amount": 0.62, "sun_amount": 1.0, "sun_disc_color": Color(1.0, 0.96, 0.78),
		"night_amount": 0.0, "moon_direction": Vector3(-0.38, 0.53, -0.76),
		"star_amount": 0.0, "horizon_width": 0.22, "hill_amount": 0.0, "hill_color": Color(0.30, 0.24, 0.39),
	}
	var overrides: Dictionary = {}
	match zone_id:
		"industry":
			overrides = {
				"sun_color": Color(1.0, 0.74, 0.46), "sun_energy": 0.97,
				"fill_color": Color(0.35, 0.54, 0.85), "fill_energy": 0.34,
				"ambient_light_color": Color(0.43, 0.56, 0.66), "ambient_light_energy": 0.74,
				"fog_light_color": Color(0.30, 0.46, 0.47), "fog_depth_begin": 38.0, "fog_depth_end": 95.0,
				"fog_density": 0.2, "mid_color": Color(0.55, 0.34, 0.39), "horizon_color": Color(0.81, 0.48, 0.24),
				"cloud_amount": 0.72, "adjustment_saturation": 1.24,
			}
		"fields":
			overrides = {
				"sun_rotation": Vector3(-5, -155, 0), "sun_color": Color(1.0, 0.31, 0.12), "sun_energy": 1.02,
				"shadow_opacity": 0.86, "shadow_blur": 1.5,
				"fill_color": Color(0.48, 0.53, 0.79), "fill_energy": 0.34,
				"ambient_light_color": Color(0.52, 0.55, 0.69), "ambient_light_energy": 0.72,
				"fog_light_color": Color(0.46, 0.35, 0.51), "fog_depth_begin": 45.0, "fog_depth_end": 110.0,
				"fog_density": 0.30, "top_color": Color(0.12, 0.075, 0.27), "mid_color": Color(0.47, 0.20, 0.36),
				"horizon_color": Color(0.98, 0.24, 0.065), "ground_color": Color(0.23, 0.12, 0.23),
				"glow_color": Color(1.0, 0.32, 0.08), "sun_disc_color": Color(1.0, 0.43, 0.16),
				"sun_direction": Vector3(-0.421, 0.087, -0.903), "cloud_amount": 0.43,
				"hill_amount": 1.0, "horizon_width": 0.13, "adjustment_saturation": 1.28, "glow_intensity": 0.3,
			}
		"forest", "jzd":
			overrides = {
				"sun_rotation": Vector3(-32, -153, 0), "sun_color": Color(0.43, 0.61, 1.0), "sun_energy": 0.66,
				"shadow_opacity": 0.78, "shadow_blur": 1.7,
				"fill_color": Color(0.35, 0.48, 0.67), "fill_energy": 0.22,
				"ambient_light_color": Color(0.32, 0.40, 0.57), "ambient_light_energy": 0.58,
				"fog_light_color": Color(0.20, 0.28, 0.34), "fog_depth_begin": 24.0, "fog_depth_end": 65.0,
				"fog_density": 0.46, "fog_depth_curve": 1.65,
				"top_color": Color(0.018, 0.026, 0.075), "mid_color": Color(0.09, 0.10, 0.19),
				"horizon_color": Color(0.07, 0.10, 0.14), "ground_color": Color(0.035, 0.055, 0.055),
				"glow_color": Color(0.3, 0.4, 0.6), "sun_amount": 0.0, "night_amount": 1.0,
				"sun_direction": Vector3(-0.421, -0.12, -0.903),
				"star_amount": 0.8, "cloud_amount": 0.40, "horizon_width": 0.16,
				"adjustment_brightness": 0.82, "adjustment_contrast": 1.16, "adjustment_saturation": 1.12,
				"glow_intensity": 0.32, "glow_bloom": 0.025,
			}
			if zone_id == "jzd":
				overrides.merge({
					"sun_color": Color(0.52, 0.58, 0.91), "sun_energy": 0.71,
					"ambient_light_color": Color(0.40, 0.41, 0.62), "ambient_light_energy": 0.63,
					"fog_light_color": Color(0.32, 0.33, 0.46), "fog_depth_begin": 35.0, "fog_depth_end": 85.0,
					"top_color": Color(0.035, 0.038, 0.12), "mid_color": Color(0.20, 0.17, 0.33),
					"horizon_color": Color(0.22, 0.18, 0.17), "horizon_width": 0.065,
					"star_amount": 0.35, "cloud_amount": 0.48,
				}, true)
	p.merge(overrides, true)
	# F3 physical response: preserve zone transitions/story timing without global oversaturation.
	p.adjustment_brightness=1.0
	p.adjustment_contrast=1.0
	p.adjustment_saturation=1.0
	p.glow_intensity=0.28
	p.glow_bloom=0.0
	match zone_id:
		"estate", "industry":
			p.sun_rotation=Vector3(-21,-55,0)
			p.sun_color=Color("ffe9d0")
			p.sun_energy=1.6 if zone_id=="estate" else 1.3
			p.fill_energy=0.12
			p.fill_color=Color("9cc4d8")
			p.ambient_light_color=Color("7c94ab")
			p.ambient_light_energy=0.32
			p.fog_light_color=Color("adbac0")
			p.fog_density=0.0015 if zone_id=="estate" else 0.002
			p.top_color=Color(.10,.23,.40)
			p.mid_color=Color(.45,.42,.34)
			p.horizon_color=Color(.66,.37,.19)
		"fields":
			# The low sunset sun (5 degrees) threw shadows so long and grazing that none were visible: a higher sun, a bit more to
			# the side, so the hero, the covers and the oaks leave readable shadows. The sky disc follows the light.
			p.sun_rotation=Vector3(-15,-140,0)
			p.sun_direction=Vector3(-0.621,0.259,-0.74)
			p.shadow_opacity=0.95
			p.hill_color=Color("56695e")
			p.top_color=Color("33445b")
			p.mid_color=Color("826e6a")
			p.horizon_color=Color("caa077")
			p.ground_color=Color("354238")
			p.glow_color=Color("efc6a1")
			p.sun_color=Color("e1b58d")
			p.sun_energy=.78
			p.ambient_light_color=Color("667486")
			p.fog_light_color=Color("8c8e83")
			p.ambient_light_energy=0.32
			p.fill_energy=0.12
			p.fog_density=0.002
		"forest", "jzd":
			p.sun_rotation=Vector3(-40,-125,0)
			p.sun_color=Color("8aafef")
			p.sun_energy=0.42 if zone_id=="forest" else 0.6      # JZD: a brighter moon and ambient (2026-11-23) so the textured walls and the yard read at night
			p.fill_energy=0.06
			p.ambient_light_color=Color("40516a")
			p.ambient_light_energy=0.20 if zone_id=="forest" else 0.34
			p.fog_light_color=Color("41627b")
			p.fog_density=0.004
			if zone_id=="forest":      # moonlight a little stronger, so the trees and the hero leave visible shadows on the track
				p.sun_energy=0.62
				p.shadow_opacity=0.95
		# Part 3 (docs/DESIGN_part3_talir.md): the morning after the last collection. Dawn on the field road, a misty forest,
		# a clear morning over the fields and full day at the airfield.
		"zetor", "les3", "pole3", "letiste":
			var dawn := zone_id == "zetor" or zone_id == "les3"
			p.sun_rotation = Vector3(-9, -150, 0) if zone_id == "zetor" else (Vector3(-16, -140, 0) if zone_id == "les3" else Vector3(-34, -58, 0))
			p.sun_color = Color("ffc79c") if dawn else Color("fff0d8")
			p.sun_energy = 0.95 if zone_id == "zetor" else (0.9 if zone_id == "les3" else (1.35 if zone_id == "pole3" else 1.5))
			p.fill_color = Color("9cc4d8")
			p.fill_energy = 0.12
			p.ambient_light_color = Color("6f7890") if dawn else Color("7c94ab")
			p.ambient_light_energy = 0.30 if dawn else 0.34
			p.fog_light_color = Color("c9aa9c") if zone_id == "zetor" else (Color("b9b4a0") if zone_id == "les3" else Color("b8c8d0"))
			p.fog_density = 0.0028 if zone_id == "zetor" else (0.0045 if zone_id == "les3" else 0.0016)
			p.top_color = Color("2c3d66") if dawn else Color("3a68a8")
			p.mid_color = Color("c08a8a") if dawn else Color("9ab0c0")
			p.horizon_color = Color("ffb070") if dawn else Color("e8d8b0")
			p.ground_color = Color("3b4638")
			p.glow_color = Color("ffcf9a") if dawn else Color("fff0d0")
			p.sun_disc_color = Color("ffe0b0")
			p.sun_direction = Vector3(-0.42, 0.06, -0.9) if dawn else Vector3(0.3, 0.35, -0.9)
			p.sun_amount = 1.0
			p.night_amount = 0.12 if zone_id == "zetor" else 0.0
			p.star_amount = 0.05 if zone_id == "zetor" else 0.0
			p.cloud_amount = 0.5 if dawn else 0.42
			p.hill_amount = 1.0
			p.hill_color = Color("54606a") if dawn else Color("5f7a68")
	return p

func setup(world_environment: Environment, sun: DirectionalLight3D, fill: DirectionalLight3D) -> void:
	if _env != null or not Game.part2:
		return
	_env = world_environment
	_sun = sun
	_fill = fill
	if _env == null or _sun == null or _fill == null:
		push_warning("Part2EnvController: missing environment or directional lights")
		set_process(false)
		return
	name = "Part2EnvController"
	for z in Part2.ZONES:
		_presets.append(preset(String(z.id)))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--p2env="):
			var id := arg.trim_prefix("--p2env=")
			if Part2.ZONES.any(func(z): return z.id == id):
				_fixed_zone = id
			else:
				push_warning("Unknown --p2env preset: " + id)
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = _sky_material
	# Spread sky radiance updates over frames rather than rebuilding in one frame.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_env.sky = sky
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_env.fog_sky_affect = 0.0
	_env.volumetric_fog_enabled = false
	_env.adjustment_enabled = true
	_env.glow_enabled = "--no-fx-bloom" not in OS.get_cmdline_user_args()
	_env.glow_hdr_luminance_cap = 1.5      # a lone over-bright pixel (a sun glint on a small prop) must not bloom into a white ball
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 55.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_fill.shadow_enabled = false
	_build_atmosphere()
	_process(0.0)

# Same parent-descendant lookup as the level's environment handling; never
# relies on auto-generated light names. Kept here to keep Main's hook small.
func setup_from_level(level: Node) -> void:
	var parent := level.get_parent()
	var worlds := parent.find_children("*", "WorldEnvironment", true, false)
	var lights := parent.find_children("*", "DirectionalLight3D", true, false)
	var sun: DirectionalLight3D
	var fill: DirectionalLight3D
	for light in lights:
		if light.shadow_enabled and sun == null:
			sun = light
		elif fill == null:
			fill = light
	if not worlds.is_empty():
		setup((worlds[0] as WorldEnvironment).environment, sun, fill)

func _process(delta: float) -> void:
	if not Game.part2 or _sky_material == null or not is_instance_valid(Game.player):
		if _effects != null:
			_effects.visible = false
		return
	if Part4Story.active:      # inside the saucer: one fixed look, no route lighting (Part4Story.env_preset)
		_effects.visible = false
		if not _p4_applied:
			_p4_applied = true
			_last_x = INF
			_apply(Part4Story.env_preset())
		return
	_effects.visible = true
	if _last_frame_b != Part2.frame_b:
		_last_frame_b = Part2.frame_b
		_last_x = INF
		_applied = {}
	var x: float = Part2.route_x(Game.player.global_position.x)
	if _fireflies != null:
		_fireflies.position.x = Part2.world_x(clampf(x, 1568.0, 1708.0))
		_fireflies.visible = x > 1528.0 and x < 1748.0
	_fireflies_step(delta, x)
	if _fixed_zone != "":
		if _last_x == INF:
			_apply(preset(_fixed_zone))
		_last_x = x
		return
	# Writing the sky shader's uniforms (even with the same values) makes the renderer regenerate the sky's radiance map, and every
	# environment / light write dirties its state: doing that on every frame of walking (inside a zone the look is constant) cost frames
	# that came back as soon as the hero stood still. So: only when he moved a bit, and only when the look really differs.
	if absf(x - _last_x) < APPLY_STEP:
		return
	_last_x = x
	var look := sample_at(x, _presets)
	if look != _applied:
		_apply(look)

static func sample_at(x: float, presets: Array[Dictionary] = []) -> Dictionary:
	var values: Array[Dictionary] = presets
	if values.is_empty():
		for z in Part2.ZONES:
			values.append(preset(String(z.id)))
	for i in range(1, Part2.ZONES.size()):
		var edge: float = Part2.ZONES[i].x0
		if x < edge - TRANSITION_METERS * 0.5:
			return values[i - 1]
		if x <= edge + TRANSITION_METERS * 0.5:
			var t := smoothstep(edge - TRANSITION_METERS * 0.5, edge + TRANSITION_METERS * 0.5, x)
			var out := {}
			for key in values[i - 1]:
				out[key] = lerp(values[i - 1][key], values[i][key], t)
			return out
	return values.back()

func _apply(p: Dictionary) -> void:
	_applied = p
	for key in ENV_KEYS:
		_env.set(key, p[key])
	for key in SKY_KEYS:
		_sky_material.set_shader_parameter(key, p[key])
	var night_amount:float=p.night_amount
	_env.volumetric_fog_enabled=night_amount>0.01
	_env.volumetric_fog_density=night_amount*0.006
	_env.volumetric_fog_length=80.0
	_env.volumetric_fog_albedo=Color("8aa5b6")
	_env.ssr_enabled = night_amount > 0.5 and "--no-fx-ssr" not in OS.get_cmdline_user_args()
	Art.visual.set_night(night_amount)
	_env.sky_rotation.y = -PI / 2.0 if Part2.frame_b else 0.0
	_sun.rotation_degrees = p.sun_rotation + Vector3(0, -90 if Part2.frame_b else 0, 0)
	_sun.light_color = p.sun_color
	_sun.light_energy = p.sun_energy
	_sun.shadow_opacity = p.shadow_opacity
	_sun.shadow_blur = p.shadow_blur
	_fill.rotation_degrees = p.fill_rotation + Vector3(0, -90 if Part2.frame_b else 0, 0)
	_fill.light_color = p.fill_color
	_fill.light_energy = p.fill_energy

func _build_atmosphere() -> void:
	_effects = Node3D.new()
	_effects.name = "Part2Atmosphere"
	add_child(_effects)
	# Sparse, shadowless sodium pools; zone builders own the actual fixtures.
	for x in [1190.0, 1250.0, 1310.0, 1750.0, 1810.0, 1870.0, 1930.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(Part2.world_x(x), 1.1, -3.8)
		lamp.light_color = Color(1.0, 0.61, 0.22)
		lamp.light_energy = 1.3
		lamp.omni_range = 8.0
		lamp.shadow_enabled = false
		_effects.add_child(lamp)
	# Cool openings illuminate the route, leaving the background trunks dark.
	for x in range(1564, 1728, 32):
		var pool := SpotLight3D.new()
		pool.position = Vector3(Part2.world_x(x), 7, 0)
		pool.rotation_degrees.x = -90
		pool.light_color = Color(0.47, 0.66, 0.86)
		pool.light_energy = 0.85
		pool.spot_range = 10.0
		pool.spot_angle = 52.0
		pool.shadow_enabled = false
		_effects.add_child(pool)
	# Two transparent ground-hugging wisps behind combat (two draw calls,
	# no volumetric pass). Radial alpha softens both their tops and ends.
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color(0.34, 0.45, 0.53, 0.13), Color(0.34, 0.45, 0.53, 0.09), Color(0.34, 0.45, 0.53, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.albedo_texture = texture
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for span in [Vector2(1568, 1728), Vector2(1728, 1948)]:
		var mist := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(span.y - span.x, 1.8)
		mist.mesh = quad
		mist.material_override = mist_mat
		mist.position = Vector3(Part2.world_x((span.x + span.y) * 0.5), 0.8, -5.5)
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_effects.add_child(mist)
	if not FOREST_FIREFLIES:
		return      # playtest 2026-11-09: the drifting particles and pulsing green lights read as odd flashes in the forest
	_fireflies = CPUParticles3D.new()
	_fireflies.name = "SparseFireflies"
	_fireflies.amount = 12
	_fireflies.lifetime = 7.0
	_fireflies.preprocess = 7.0
	_fireflies.position = Vector3(Part2.world_x(1638), 0.8, -2.7)
	_fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fireflies.emission_box_extents = Vector3(15, 0.6, 1.6)
	_fireflies.direction = Vector3.UP
	_fireflies.spread = 75.0
	_fireflies.initial_velocity_min = 0.06
	_fireflies.initial_velocity_max = 0.15
	_fireflies.gravity = Vector3.ZERO
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(0.65, 1, 0.46, 0), Color(0.65, 1, 0.46, 0.8), Color(0.65, 1, 0.46, 0.65), Color(0.65, 1, 0.46, 0)])
	_fireflies.color_ramp = fade
	var mote := SphereMesh.new()
	mote.radius = 0.025
	mote.height = 0.05
	mote.radial_segments = 4
	mote.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(0.65, 1, 0.46)
	mat.emission_energy_multiplier = 1.4
	mote.material = mat
	_fireflies.mesh = mote
	_fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_effects.add_child(_fireflies)
	for i in 3:
		var fl := OmniLight3D.new()
		fl.light_color = Color(0.65, 1.0, 0.46)
		fl.light_energy = 0.0
		fl.omni_range = 2.2
		fl.omni_attenuation = 1.3
		fl.shadow_enabled = false
		_effects.add_child(fl)
		_fly_lights.append(fl)

# Slow pulsing glows round the hero while he is in the forest (full strength mid-forest, gone at the edges).
func _fireflies_step(delta: float, x: float) -> void:
	_fly_t += delta
	var k := clampf(minf(x - 1540.0, 1736.0 - x) / 24.0, 0.0, 1.0)
	var hx: float = Game.player.global_position.x
	for i in _fly_lights.size():
		var l := _fly_lights[i]
		l.visible = k > 0.01
		if not l.visible:
			continue
		var a := _fly_t * (0.21 + 0.07 * i) + i * 2.1
		l.global_position = Vector3(hx + cos(a) * (3.0 + 2.0 * i) + 1.5 * sin(_fly_t * 0.37 + i), 0.9 + 0.45 * sin(a * 1.7 + i), -2.4 + 1.2 * sin(a * 0.9))
		l.light_energy = k * 0.4 * smoothstep(-0.2, 0.9, sin(_fly_t * (0.9 + 0.3 * i) + i * 1.7))
