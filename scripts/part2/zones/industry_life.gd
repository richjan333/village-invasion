extends Node3D
# Two distant, gentle welding glows. No collider, projectile or damaging effect;
# slow modulation avoids strobing and is suspended away from the player.
var welds: Array[OmniLight3D] = []
var _time := 0.0

func _process(delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or not is_instance_valid(Game.player):
		return
	_time += delta
	for i in welds.size():
		var lamp := welds[i]
		var near := absf(Game.player.global_position.x - lamp.global_position.x) < 24
		lamp.visible = near
		if near:
			lamp.light_energy = 0.15 + pow(maxf(0, sin(_time * 1.1 + i * 2)), 6) * 0.8
