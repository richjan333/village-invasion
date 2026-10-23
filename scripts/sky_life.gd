class_name SkyLife
extends Node
# The sky keeps moving. Part 1: now and then a cloud slides over the low sun, the street dims a little and the
# shadows go soft, then the light comes back (part 2 has its own light, Part2EnvController, so the sun is left
# alone there). Everywhere: every so often something alien flares up inside the clouds behind the skyline, a
# violet double flash that lights the clouds (shaders/sky_clouds.gdshaderinc, both sky shaders read `flash`),
# tints the whole scene for a moment and is followed by a far rumble. `-- --nosky` switches it off.

const DIM := 0.24          # how much of the sunlight a passing cloud takes away
const SOFT := 2.2          # extra shadow blur under a cloud
const FLASH_GAP := Vector2(7.0, 16.0)     # seconds between flashes
const FLASH_LIGHT := Color(0.62, 0.45, 1.0)

var sun: DirectionalLight3D
var _env: Environment
var _energy := 1.0
var _blur := 1.0
var _t := 0.0
var _off := false
var _rng := RandomNumberGenerator.new()
var _next_flash := 5.0
var _flash_t := -100.0      # when the current flash started
var _flash_gain := 1.0
var _flash_dir := Vector3(0.3, 0.12, -1.0)
var _rumble_at := -1.0
var _flash_light: DirectionalLight3D

static func attach(parent: Node, light: DirectionalLight3D) -> void:
	if light == null:
		return
	var s := SkyLife.new()
	s.name = "SkyLife"
	s.sun = light
	s._energy = light.light_energy
	s._blur = light.shadow_blur
	s._off = "--nosky" in OS.get_cmdline_user_args()
	s._rng.seed = 51984
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--skyflash="):      # dev: the first flash at this many seconds (screenshots)
			s._next_flash = float(arg.trim_prefix("--skyflash="))
	for c in parent.get_children():
		if c is WorldEnvironment:
			s._env = (c as WorldEnvironment).environment
	# a shadowless violet light from the flash's side of the sky: the street catches the glow for a moment
	s._flash_light = DirectionalLight3D.new()
	s._flash_light.name = "FlashLight"
	s._flash_light.light_color = FLASH_LIGHT
	s._flash_light.light_energy = 0.0
	s._flash_light.shadow_enabled = false
	s._flash_light.visible = false
	parent.add_child(s)
	parent.add_child.call_deferred(s._flash_light)

# 0 = clear sun, 1 = fully behind a cloud. Clouds come every ~35 s, take ~9 s to pass; two overlapping
# periods keep the rhythm irregular. A pure function of time, so a screenshot run is reproducible.
static func cover(t: float) -> float:
	var a := smoothstep(0.55, 0.95, sin(t * 0.17) * 0.5 + 0.5)
	var b := smoothstep(0.7, 0.98, sin(t * 0.113 + 2.1) * 0.5 + 0.5)
	return clampf(maxf(a, b * 0.8), 0.0, 1.0)

# Brightness of a flash `u` seconds after it started: a bright stroke, a weaker second one, a slow afterglow.
static func flash_shape(u: float) -> float:
	if u < 0.0 or u > 1.6:
		return 0.0
	return exp(-u * 14.0) + 0.65 * exp(-maxf(u - 0.2, 0.0) * 11.0) * float(u >= 0.2) + 0.18 * exp(-u * 2.2)

func _hidden() -> bool:
	var lvl := get_parent().get_node_or_null("Level")
	return lvl != null and bool(lvl.get("void_on"))

func _process(delta: float) -> void:
	_t += delta
	if _off or not is_instance_valid(sun):
		return
	if not Game.part2:
		var c := cover(_t)
		sun.light_energy = _energy * (1.0 - DIM * c)
		sun.shadow_blur = _blur + SOFT * c
	_step_flash()

func _step_flash() -> void:
	if _t >= _next_flash:
		_next_flash = _t + _rng.randf_range(FLASH_GAP.x, FLASH_GAP.y)
		if not _hidden():
			_flash_t = _t
			_flash_gain = _rng.randf_range(0.55, 1.0)
			# somewhere behind the skyline, left or right of the view, low over the horizon
			_flash_dir = Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(0.05, 0.16), -1.0).normalized()
			_rumble_at = _t + _rng.randf_range(1.2, 2.6)      # the sound comes later: it is kilometres away
	var f := flash_shape(_t - _flash_t) * _flash_gain
	if _env != null and _env.sky != null and _env.sky.sky_material is ShaderMaterial:
		var m := _env.sky.sky_material as ShaderMaterial
		m.set_shader_parameter("flash", f)
		m.set_shader_parameter("flash_dir", _flash_dir)
	if is_instance_valid(_flash_light):
		_flash_light.visible = f > 0.01
		_flash_light.light_energy = f * 0.55
		if f > 0.01:
			_flash_light.look_at_from_position(Vector3.ZERO, -_flash_dir, Vector3.UP)
	if _rumble_at > 0.0 and _t >= _rumble_at:
		_rumble_at = -1.0
		Sfx.play("explode", -27.0 + 6.0 * _flash_gain, 0.42, 0.08)
