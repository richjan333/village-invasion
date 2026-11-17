extends Node3D
# Collision-free background silhouettes, kept outside enemy/crowd systems.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const RUNS := [
	[1029.0, 1049.0, -20.0, 0, 0.0],
	[1054.0, 1076.0, -21.0, 1, 0.25],
	[1085.0, 1110.0, -20.5, 0, 0.45],
	[1125.0, 1147.0, -21.5, 1, 0.7],
]
var meshes: Array[MultiMesh] = []
var phases := [0.0, 0.25, 0.45, 0.7]

static func build(parent: Node3D) -> void:
	var life := new()
	life.name = "EstateBackgroundRunners"
	parent.add_child(life)
	life._make_meshes()

func _make_meshes() -> void:
	# Simplified versions of the villager and runner shapes used by ChaseGag:
	# one shared, vertex-coloured mesh per species, in a fixed running pose.
	for kind in 2:
		var b := Batch.new(5810 + kind)
		var coat := Color("536a72") if kind == 0 else Color("5c794c")
		var head := Color("d0ad8d") if kind == 0 else Color("87a66a")
		b.box(Vector3(0, 1.05, 0), Vector3(0.42, 0.68, 0.25), coat, 0, Basis(Vector3.FORWARD, -0.18))
		b.blob(Vector3(0.12, 1.65, 0), Vector3(0.22, 0.24, 0.19) if kind == 0 else Vector3(0.30, 0.24, 0.19), head, 6, 0.08)
		for side in [-1.0, 1.0]:
			b.box(Vector3(side * 0.21, 0.38, 0), Vector3(0.16, 0.72, 0.16), Color("394952"), 0, Basis(Vector3.FORWARD, side * 0.5))
			b.box(Vector3(side * 0.28, 1.12, 0), Vector3(0.13, 0.57, 0.13), coat, 0, Basis(Vector3.FORWARD, -side * 0.7))
		var tmp := Node3D.new()
		var source := b.commit(tmp, "Runner")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = source.mesh
		mm.instance_count = 2
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = source.material_override
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
		meshes.append(mm)
		tmp.free()
	_update_instances(0.0)

func _process(delta: float) -> void:
	_update_instances(delta)

func _update_instances(delta: float) -> void:
	var px := INF
	if is_instance_valid(Game.player):
		px = Part2.route_x(Game.player.global_position.x) if Game.part2 else Game.player.global_position.x
	var indices := [0, 0]
	for i in RUNS.size():
		var run: Array = RUNS[i]
		var a: float = run[0]
		var end: float = run[1]
		var kind: int = run[3]
		var old_x := lerpf(a, end, 1.0 - absf(1.0 - phases[i] * 2.0))
		if absf(px - old_x) < RouteLife.RANGE:
			phases[i] = fposmod(phases[i] + delta * 3.8 / (2.0 * (end - a)), 1.0)
		var t: float = phases[i]
		var x := lerpf(a, end, 1.0 - absf(1.0 - t * 2.0))
		var bob := absf(sin(t * (end - a) * 5.0)) * 0.08
		var facing := 0.0 if t < 0.5 else PI
		meshes[kind].set_instance_transform(indices[kind], Transform3D(Basis(Vector3.UP, facing), Vector3(x, bob, run[2])))
		indices[kind] += 1
