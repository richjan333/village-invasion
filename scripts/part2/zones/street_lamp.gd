extends RefCounted
# Shared pole and road-facing arm. The caller merges these primitives into its chunk.
static func build(k: Part2Kit, p: Vector3, direction: float = 1.0) -> void:
	var steel := Color("3a3f45")
	var warm := Color("f4bd72")
	k.cyl(p + Vector3(0, 2.85, 0), 0.09, 5.7, steel, false)
	k.box(p + Vector3(0, 5.7, direction * 0.65), Vector3(0.16, 0.15, 1.3), steel)
	k.box(p + Vector3(0, 5.62, direction * 1.3), Vector3(0.45, 0.16, 0.6), warm, warm, 0.65)
