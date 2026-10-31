extends Node3D
# The civil-defence gate's barrier arm: it lifts when the hero walks up (the neighbours on duty wave him through) and drops again once he is past.
# Pure scenery, no collider; asleep when the hero is farther than ACTIVE along x.
const ACTIVE := 40.0
const OPEN := 1.25      # radians the arm swings up

var gate_x := 0.0
var arm: Node3D        # pivot at the post, the arm points +x (or -x with side = -1) when down
var side := 1.0
var _open := 0.0

func _process(delta: float) -> void:
	if arm == null or not Game.part2 or Game.state != Game.State.PLAY or not is_instance_valid(Game.player):
		return
	var dx: float = Game.player.global_position.x - gate_x
	if absf(dx) > ACTIVE:
		return
	var goal := 1.0 if absf(dx) < 7.0 else 0.0
	_open = move_toward(_open, goal, delta * 0.8)
	arm.rotation.z = side * _open * OPEN
