class_name SkyLife
extends Node
# Part 1 daylight that breathes: now and then a cloud slides over the low sun, the street dims a little and the
# shadows go soft, then the light comes back. The sky's clouds drift along +X with the same breeze as the plants
# (shaders/visual/sky.gdshader, shaders/wind.gdshaderinc). Part 2 has its own light (Part2EnvController), so this
# keeps its hands off the sun there. `-- --nosky` switches it off.

const DIM := 0.24          # how much of the sunlight a passing cloud takes away
const SOFT := 2.2          # extra shadow blur under a cloud

var sun: DirectionalLight3D
var _energy := 1.0
var _blur := 1.0
var _t := 0.0
var _off := false

static func attach(parent: Node, light: DirectionalLight3D) -> void:
	if light == null:
		return
	var s := SkyLife.new()
	s.name = "SkyLife"
	s.sun = light
	s._energy = light.light_energy
	s._blur = light.shadow_blur
	s._off = "--nosky" in OS.get_cmdline_user_args()
	parent.add_child(s)

# 0 = clear sun, 1 = fully behind a cloud. Clouds come every ~35 s, take ~9 s to pass; two overlapping
# periods keep the rhythm irregular. A pure function of time, so a screenshot run is reproducible.
static func cover(t: float) -> float:
	var a := smoothstep(0.55, 0.95, sin(t * 0.17) * 0.5 + 0.5)
	var b := smoothstep(0.7, 0.98, sin(t * 0.113 + 2.1) * 0.5 + 0.5)
	return clampf(maxf(a, b * 0.8), 0.0, 1.0)

func _process(delta: float) -> void:
	_t += delta
	if _off or not is_instance_valid(sun) or Game.part2:
		return
	var c := cover(_t)
	sun.light_energy = _energy * (1.0 - DIM * c)
	sun.shadow_blur = _blur + SOFT * c
