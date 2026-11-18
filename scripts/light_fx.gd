class_name LightFx
extends RefCounted
# Short-lived dynamic lights for the alien bolts, their impacts, muzzle flashes and the embers of an explosion. Everything is shadowless
# and counted: only a few lights of each kind exist at once, so a firefight in the dark zones costs a handful of cheap omnis.

const MAX_BOLT_LIGHTS := 3          # bolts that carry their own light (the rest fly as plain glowing balls)
const MAX_FLASHES := 8              # flashes and embers alive at the same time

static var _bolt_lights := 0
static var _flashes := 0

static func take_bolt_light() -> bool:
	if "--no-fx-bolt-light" in OS.get_cmdline_user_args() or _bolt_lights >= MAX_BOLT_LIGHTS:
		return false
	_bolt_lights += 1
	return true

static func release_bolt_light() -> void:
	_bolt_lights = maxi(0, _bolt_lights - 1)

# A light that stays with the bolt: a warm-edged core that pulses while it flies.
static func bolt_light(color: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 2.8
	l.omni_range = 6.0
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	return l

# A hit: a white-hot instant in the bolt's colour that falls off quickly, then a dim afterglow on the wall that lingers.
static func impact(pos: Vector3, color: Color, scale := 1.0) -> void:
	flash(pos, color.lerp(Color.WHITE, 0.35), 4.5 * scale, 0.1, 5.5)
	ember(pos, color, 1.1 * scale, 0.55, 4.0, 0.0)

# The muzzle of a shooter: a brief kick of colour round the barrel.
static func muzzle(pos: Vector3, color: Color) -> void:
	flash(pos, color, 2.6, 0.08, 4.5)

static func flash(pos: Vector3, color: Color, energy := 3.0, secs := 0.08, range_m := 6.0) -> void:
	var l := _spawn(pos, color, energy, range_m)
	if l == null:
		return
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, secs).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_free.bind(l))

# A glow that fades over `secs`, with a flicker of the given strength (0 = steady): the embers after a blast, the scorch of a bolt.
static func ember(pos: Vector3, color: Color, energy: float, secs: float, range_m := 6.0, flicker := 0.35) -> void:
	var l := _spawn(pos, color, energy, range_m)
	if l == null:
		return
	var tw := l.create_tween()
	if flicker > 0.0:
		var steps := maxi(2, int(secs / 0.07))
		for i in steps:
			var k := 1.0 - float(i + 1) / float(steps)
			tw.tween_property(l, "light_energy", energy * k * (1.0 - flicker * randf()), secs / steps)
	else:
		tw.tween_property(l, "light_energy", 0.0, secs)
	tw.tween_callback(_free.bind(l))

static func _spawn(pos: Vector3, color: Color, energy: float, range_m: float) -> OmniLight3D:
	var root := Fx._root()
	if root == null or "--no-fx-flash-lights" in OS.get_cmdline_user_args() or _flashes >= MAX_FLASHES:
		return null
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	root.add_child(l)
	l.global_position = pos
	_flashes += 1
	l.tree_exited.connect(_gone)      # counted until it leaves the tree, however it goes (also on a scene change)
	return l

static func _gone() -> void:
	_flashes = maxi(0, _flashes - 1)

static func _free(l: Light3D) -> void:
	if is_instance_valid(l):
		l.queue_free()
