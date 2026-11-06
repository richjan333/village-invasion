class_name FacadeDamage
extends RefCounted
# Stray alien bolts that fly on into the depth hit the fronts of the buildings behind the JZD and in the ship (huts, the office, the tower's
# rooms, the hangar doors, the ship's walls): a pockmark and a puff of dust, and where a wall keeps getting hit a scorched patch with smoke.
# Builders register the front of a building as a rectangle (route x, height, the wall's z); the bolt is tested by position like EstateDamage.

const CELL := 2.0
const SCORCH := Color(0.07, 0.06, 0.06, 0.95)
const DUST := Color(0.75, 0.72, 0.66)

static var _walls := {}      # key -> [world x0, world x1, y0, y1, z]
static var _cells := {}

static func add(x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var key := "%d|%d|%d" % [int(x0), int(x1), int(z * 10.0)]
	if not _walls.has(key):
		_walls[key] = [Part2.world_x(x0), Part2.world_x(x1), y0, y1, z]

# True when the bolt at `pos` reached a registered wall (the caller removes the bolt).
static func hit(pos: Vector3, vel: Vector3, dmg: int) -> bool:
	if vel.z >= 0.0 or pos.y < 0.15:
		return false
	for w: Array in _walls.values():
		if pos.z <= w[4] and pos.z > w[4] - 1.5 and pos.x >= w[0] and pos.x <= w[1] and pos.y >= w[2] and pos.y <= w[3]:
			strike(Vector3(pos.x, pos.y, w[4] + 0.03), dmg)
			return true
	return false

static func strike(at: Vector3, dmg: int) -> void:
	var key := int(floor(at.x / CELL)) * 1000 + int(at.y / CELL) * 10 + int(absf(at.z))
	var n: int = int(_cells.get(key, 0)) + maxi(1, dmg / 8)
	_cells[key] = n
	HitMarks.add(at, Vector3.BACK, true)
	Fx.burst(at + Vector3(0, 0, 0.2), DUST, 6, 2.5, 0.06, 0.5, 8.0)
	if n >= 4 and n % 3 == 1:
		HitMarks.add(at + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0.0), Vector3.BACK, true, SCORCH, 2.4)      # a scorched patch
		Fx.burst(at + Vector3(0, 0, 0.3), Color(0.3, 0.3, 0.33), 5, 1.0, 0.2, 1.4, -1.0)      # smoke
