extends Area3D
# The volume under the waterline of a pond / brook of the part-3 forest (P3ForestRun._water). Entering it fishes the hero out (`on_fish`); as a net,
# a hero who is still in the water after SOAK seconds (the entry signal missed, a bank he cannot climb ...) is fished out as well, so he can never be stuck in it.
const SOAK := 0.6
var on_fish: Callable
var water_y := -0.42
var _soaked := 0.0

func _physics_process(delta: float) -> void:
	var wet := false
	for b in get_overlapping_bodies():
		if b is Player and (b as Player).global_position.y < water_y - 0.15:
			wet = true
			_soaked += delta
			if _soaked >= SOAK:
				_soaked = 0.0
				on_fish.call(b)
			break
	if not wet:
		_soaked = 0.0
