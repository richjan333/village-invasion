class_name EstateDamage
extends RefCounted
# Stray alien bolts (the ones that miss the hero fly on across the street) also hit the housing-estate blocks: every hit leaves a pockmark, windows
# crack and spill glass, and a facade that keeps getting hit loses plaster (light patch, falling chunks) and finally gets a scorched hole.
# The facade is a plane (no collider needed): the bolt is tested by position, like FenceDamage.

const FACADE_Z := -5.2        # the front wall of the panel blocks (the model's AABB ends at -4.9 with the balconies)
const CELL := 5.0             # hits are counted per 5 m of facade
const MAX_Y := 16.0
const PLASTER := Color(0.8, 0.77, 0.7, 0.9)
const GLASS := Color(0.75, 0.9, 1.0, 0.9)
const SCORCH := Color(0.07, 0.06, 0.06, 0.95)

static var _cells := {}

static func in_estate(x: float) -> bool:
	return x >= Level.ES_START and x <= 215.0 + Level.EX + Level.ES

# True when the bolt at `pos` reached the facade (the caller removes the bolt).
static func hit(pos: Vector3, vel: Vector3, dmg: int) -> bool:
	if pos.z > FACADE_Z or vel.z >= 0.0 or pos.y < 0.2 or pos.y > MAX_Y or not in_estate(pos.x):
		return false
	strike(Vector3(pos.x, pos.y, FACADE_Z), dmg)
	return true

# One hit at a point on a facade (also called when the bolt's ray meets the wall collider first).
static func strike(at: Vector3, dmg: int) -> void:
	var pos := at
	var key := int(floor(pos.x / CELL)) * 100 + int(pos.y / 3.0)
	var n: int = int(_cells.get(key, 0)) + maxi(1, dmg / 8)
	_cells[key] = n
	var window := fposmod(pos.y, 3.0) > 0.9 and fposmod(pos.y, 3.0) < 2.2
	if window:
		HitMarks.add(at, Vector3.BACK, true, GLASS, 1.1)
		Fx.burst(at + Vector3(0, 0, 0.2), Color(0.8, 0.93, 1.0), 10, 3.0, 0.04, 0.6, 9.0)      # glass
	else:
		HitMarks.add(at, Vector3.BACK, true)
		Fx.burst(at + Vector3(0, 0, 0.2), Color(0.75, 0.72, 0.66), 6, 2.5, 0.06, 0.5, 8.0)
	if n >= 4 and n % 3 == 1 and n < 12:
		HitMarks.add(at + Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), 0.0), Vector3.BACK, true, PLASTER, 2.2)      # plaster knocked off
		Fx.debris(at + Vector3(0, 0, 0.3), 1.0)
	if n >= 12 and n % 4 == 0:
		HitMarks.add(at, Vector3.BACK, true, SCORCH, 2.6)      # a scorched hole
		Fx.burst(at + Vector3(0, 0, 0.3), Color(0.3, 0.3, 0.33), 5, 1.0, 0.2, 1.4, -1.0)      # smoke
