extends Node
# Parts 2-4: the first part's villagers and the sewer mice (~300 nodes with a per-frame script, a target scan, a bubble check ...) are still in the tree,
# hundreds of metres behind the hero. Nothing there needs to think, so anything far from the hero in x is frozen (process mode DISABLED) and woken
# again when he comes back. Costs ~10 ms per frame on the walk through the fields; the frozen nodes stay visible and keep their group.
const FAR := 90.0
const NEAR := 70.0          # hysteresis: wakes up a bit closer than it falls asleep
const PERIOD := 0.5
const GROUPS: Array[String] = ["npc", "far_critter"]
var _t := 0.0

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = PERIOD
	var player := Game.player as Node3D
	if not Game.part2 or not is_instance_valid(player):
		_wake_all()
		return
	var px := player.global_position.x
	for g in GROUPS:
		for n in get_tree().get_nodes_in_group(g):
			var n3 := n as Node3D
			if n3 == null or not n3.is_inside_tree():
				continue
			var dx := absf(n3.global_position.x - px)
			var asleep := n3.has_meta("gate_mode")
			if not asleep and dx > FAR:
				n3.set_meta("gate_mode", n3.process_mode)
				n3.process_mode = Node.PROCESS_MODE_DISABLED
			elif asleep and dx < NEAR:
				_wake(n3)

func _wake(n: Node) -> void:
	n.process_mode = n.get_meta("gate_mode") as Node.ProcessMode
	n.remove_meta("gate_mode")

func _wake_all() -> void:
	for g in GROUPS:
		for n in get_tree().get_nodes_in_group(g):
			if n.has_meta("gate_mode"):
				_wake(n)

func _wake_all_forced() -> void:      # dev probe: everything runs, as before the gate existed
	_wake_all()
