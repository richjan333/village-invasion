class_name HouseDamage
extends RefCounted
# Stray alien bolts that miss the hero fly on into the front gardens and the facades of the family houses (no colliders on the models: the front is a plane
# registered by Level._house, the bolt is tested by position like EstateDamage). Every hit leaves a scorch; a house that keeps getting hit gets a charred hole.

const HALF_W := 5.0          # half of the facade width around the house's x
const TOP_Y := 7.5
const SCORCH := Color(0.07, 0.06, 0.06, 0.95)
const PLASTER := Color(0.8, 0.77, 0.7, 0.9)
const CELL := 2.5

static var _houses := {}     # int(x) -> [x, facade z]
static var _cells := {}

static func add(x: float, facade_z: float) -> void:
	_houses[int(round(x))] = [x, facade_z]

static func clear() -> void:
	_houses.clear()
	_cells.clear()

# True when the bolt at `pos` reached a facade (the caller removes the bolt).
static func hit(pos: Vector3, vel: Vector3, dmg: int, color: Color) -> bool:
	if vel.z >= 0.0 or pos.y < 0.15 or pos.y > TOP_Y:
		return false
	for h: Array in _houses.values():
		if absf(pos.x - h[0]) <= HALF_W and pos.z <= h[1] and pos.z > h[1] - 1.5:
			strike(Vector3(pos.x, pos.y, h[1] + 0.03), dmg, color)
			return true
	return false

static func strike(at: Vector3, dmg: int, color: Color) -> void:
	var key := int(floor(at.x / CELL)) * 1000 + int(at.y / CELL)
	var n: int = int(_cells.get(key, 0)) + maxi(1, dmg / 8)
	_cells[key] = n
	HitMarks.add(at, Vector3.BACK, true, SCORCH, 1.2)
	Fx.burst(at + Vector3(0, 0, 0.2), Color(0.75, 0.72, 0.66), 6, 2.5, 0.06, 0.5, 8.0)
	if n >= 4 and n % 3 == 1:
		HitMarks.add(at + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0.0), Vector3.BACK, true, PLASTER, 2.0)      # plaster knocked off
		Fx.debris(at + Vector3(0, 0, 0.3), 1.0)
	if n >= 8 and n % 4 == 0:
		HitMarks.add(at, Vector3.BACK, true, SCORCH, 2.6)      # a charred hole
		Fx.burst(at + Vector3(0, 0, 0.3), Color(0.3, 0.3, 0.33), 5, 1.0, 0.2, 1.4, -1.0)      # smoke
