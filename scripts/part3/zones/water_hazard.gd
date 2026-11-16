extends Area3D
# The volume under the waterline of a pond / brook of the part-3 forest (P3ForestRun._water). Entering it fishes the hero out (`on_fish`); as a net,
# a hero who is still in the water after SOAK seconds (the entry signal missed, a bank he cannot climb ...) is fished out as well, so he can never be stuck in it.
# The net does not rely on the area's overlap signal: it tests the hero's position against the pond's footprint (plus the banks), so a missed overlap cannot leave him stuck.
const SOAK := 0.6
const BANK := 2.5
const WADE := 0.1       # feet this far above the waterline already count as in the water (the fish-out starts on the entry ramp, a hero can never wade about)
var on_fish: Callable
var water_y := -0.42
var half := Vector2(10.0, 7.0)      # half footprint (x, z) of the water, set by P3ForestRun._water
var _soaked := 0.0

func _physics_process(delta: float) -> void:
	var wet := false
	for b in get_tree().get_nodes_in_group("player"):
		var p := b as Player
		if p == null:
			continue
		var l := to_local(p.global_position)
		if p.global_position.y < water_y + WADE and absf(l.x) < half.x + BANK and absf(l.z) < half.y + 1.0:
			wet = true
			_soaked += delta
			if _soaked >= SOAK:
				_soaked = 0.0
				on_fish.call(p)
			break
	if not wet:
		_soaked = 0.0
