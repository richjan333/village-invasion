extends Node3D
# Bounded, collision-free damage. Only the player's neighbourhood is dressed;
# pooled static batches do not leave an ever-growing trail of loose RigidBodies.
var level: Level
var _made := {}
var _clock := 0.0

func _process(delta: float) -> void:
	_clock += delta
	if _clock < 1.0 or not is_instance_valid(Game.player) or Game.state != Game.State.PLAY: return
	_clock = 0
	var stage := 2 if Game.time > 180 else (1 if Game.time > 60 else 0)
	if stage == 0 or Game.part2: return
	var px: float = Game.player.global_position.x
	for house in level._houses:
		var x: float = house[1]
		if x < 1 or absf(x - px) > 24: continue
		var key := str([x, stage])
		if _made.has(key): continue
		_made[key] = true
		var root := Node3D.new()
		root.position.x = x
		add_child(root)
		var k := Part2Kit.new(root)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(x * 31) + stage
		for i in 10 * stage:
			var brick := k.box(Vector3(rng.randf_range(-2.4,2.4), .05, rng.randf_range(1.9,2.9)), Vector3(.25,.10,.16), Color("866347"))
			brick.rotation.y = rng.randf() * TAU
		# Chipped plaster at the foot of the facade, below windows and faces.
		for i in stage * 2:
			k.box(Vector3(-1.2+i*.38, .32, -1.39-level._sb(x)), Vector3(.31,.28,.014), Color("6f6559"))
		Art.merge_static(root, [])
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 65
