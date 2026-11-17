extends RefCounted
class_name PowerLine

# All geometry is built in the caller's existing merge chunk. Wire endpoints
# coincide with the top of each insulator; height is the timber pole height.
const WOOD := Color("655347")
const CROSS := Color("51494b")
const PORCELAIN := Color("a6b4a1")
const WIRE := Color("494451")
const OFFSETS := [-1.4, 1.4]

static func pole(k: Part2Kit, x: float, z: float, height: float) -> void:
	k.cyl(Vector3(x, height * 0.5, z), 0.16, height, WOOD, false)
	for drop in [0.45, 1.05]:
		var y: float = height - drop
		k.box(Vector3(x, y - 0.275, z), Vector3(0.22, 0.2, 3.4), CROSS)
		for dz in OFFSETS:
			k.cyl(Vector3(x, y - 0.175, z + dz), 0.13, 0.35, PORCELAIN, false)

static func span(k: Part2Kit, x0: float, x1: float, z: float, height: float, sag := 0.7) -> void:
	for drop in [0.45, 1.05]:
		for dz in OFFSETS:
			for i in 6:
				var t0 := float(i) / 6.0
				var t1 := float(i + 1) / 6.0
				var a := Vector3(lerpf(x0, x1, t0), height - drop - sin(t0 * PI) * sag, z + dz)
				var b := Vector3(lerpf(x0, x1, t1), height - drop - sin(t1 * PI) * sag, z + dz)
				var rod := k.box((a + b) * 0.5, Vector3(0.035, a.distance_to(b), 0.035), WIRE)
				rod.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

# Depth batches use x-oriented crossarms because the line runs along z.
static func depth_pole(d, x: float, z: float, height: float) -> void:
	d.frustum(Vector3(x, 0, z), 0.16, 0.12, height, WOOD, 5, Vector3.UP, false)
	for drop in [0.45, 1.05]:
		var y: float = height - drop
		d.box(Vector3(x, y - 0.275, z), Vector3(3.4, 0.2, 0.22), CROSS)
		for dx in OFFSETS:
			d.frustum(Vector3(x + dx, y - 0.35, z), 0.13, 0.13, 0.35, PORCELAIN, 5)

static func depth_span(d, x: float, z0: float, z1: float, height: float) -> void:
	for drop in [0.45, 1.05]:
		for dx in OFFSETS:
			for i in 6:
				var t0 := float(i) / 6.0
				var t1 := float(i + 1) / 6.0
				var a := Vector3(x + dx, height - drop - sin(t0 * PI) * 0.7, lerpf(z0, z1, t0))
				var b := Vector3(x + dx, height - drop - sin(t1 * PI) * 0.7, lerpf(z0, z1, t1))
				var dir := b - a
				d.box((a + b) * 0.5, Vector3(0.09, dir.length(), 0.09), WIRE, 0.0, Basis(Quaternion(Vector3.UP, dir.normalized())))
