class_name JzdTower
extends Node3D
# JZD v2 grey box (docs/DESIGN_jzd_v2.md, act 2 and 3): the climb as a stepped, solid hill with four levels, every step a jump.
# Solid down to the ground everywhere, so nothing can be reached from below and a fall never leaves the hero in a pit; the only gap is the final
# leap to the loading arm, and a fall into it puts the hero back on the top floor. Proxy boxes only: models come after the route feels right.
# Off by default: `--jzdv2` (or any `--jzd=` spot of the tower) turns it on, the current farm and finale are untouched without it.
const X0 := 1832.0
const LEVELS := 4            # floors above the ground floor
const LEVEL_H := 4.2         # 5 rises of 0.84 m: four steps and then the next floor
const RISES := 5
const FLOOR_W := 12.0
const TREAD := 2.4
const STEPS := 4
const LEVEL_LEN := FLOOR_W + STEPS * TREAD
const LEAP_GAP := 2.4
const LEAP_W := 4.6
const DEPTH := 5.0
const MAX_RISE := 1.1        # the hero jumps 1.31 m
const MAX_GAP := 2.6         # a running jump reaches about 3.2 m
const CONCRETE := Color("5d6468")
const TOP := Color("7b8588")
const STEP := Color("c2a158")
const NODE := Color("62f0dc")
const GOLD := Color("e5af68")

static var active := false

var player: Player
var _rescue_x0 := 0.0
var _rescue_x1 := 0.0
var _rescue_to := Vector3.ZERO

static func floor_x(level: int) -> float:
	return X0 + level * LEVEL_LEN

static func floor_y(level: int) -> float:
	return level * LEVEL_H

# Walkable surfaces in route order: {x0, x1, y, kind}.
static func surfaces() -> Array:
	var out: Array = []
	for k in LEVELS + 1:
		var fx := floor_x(k)
		out.append({"x0": fx, "x1": fx + FLOOR_W, "y": floor_y(k), "kind": "floor", "level": k})
		if k == LEVELS:
			break
		for i in STEPS:
			var sx := fx + FLOOR_W + i * TREAD
			out.append({"x0": sx, "x1": sx + TREAD, "y": floor_y(k) + (i + 1) * LEVEL_H / RISES, "kind": "step", "level": k})
	var lx := floor_x(LEVELS) + FLOOR_W + LEAP_GAP
	out.append({"x0": lx, "x1": lx + LEAP_W, "y": floor_y(LEVELS), "kind": "leap", "level": LEVELS})
	return out

# Reachability by the numbers (the physical bot test is --jzdclimbtest): returns the rule violations, empty when the route is fair.
static func validate() -> Array[String]:
	var problems: Array[String] = []
	var s := surfaces()
	for i in range(1, s.size()):
		var a: Dictionary = s[i - 1]
		var b: Dictionary = s[i]
		var rise: float = b.y - a.y
		var gap: float = b.x0 - a.x1
		if rise > MAX_RISE:
			problems.append("rise %.2f m before x=%.1f" % [rise, b.x0])
		if gap > MAX_GAP:
			problems.append("gap %.2f m before x=%.1f" % [gap, b.x0])
		if gap < -0.001:
			problems.append("surfaces overlap at x=%.1f" % b.x0)
		if b.kind == "leap" and gap < 1.0:
			problems.append("the leap is not a leap")
	return problems

static func spot(name: String) -> Vector2:
	match name:
		"t1": return Vector2(floor_x(1) + 1.0, floor_y(1))
		"t2": return Vector2(floor_x(2) + 1.0, floor_y(2))
		"t3": return Vector2(floor_x(3) + 1.0, floor_y(3))
		"t4": return Vector2(floor_x(4) + 1.0, floor_y(4))
		"leap": return Vector2(floor_x(LEVELS) + FLOOR_W - 1.0, floor_y(LEVELS))
	return Vector2(-1.0, 0.0)

static func build(k: Part2Kit) -> JzdTower:
	var t := JzdTower.new()
	t.name = "JzdTower"
	k.root.add_child(t)
	var c := Part2Kit.new(t)
	# the stepped hill: one solid block per floor and per step, all the way down to the ground
	for s in surfaces():
		if s.kind == "floor" and s.level == 0:
			continue
		var h: float = s.y
		var mid := Vector3((s.x0 + s.x1) * 0.5, h * 0.5, 0.0)
		if s.kind == "leap":
			c.solid(mid, Vector3(s.x1 - s.x0, h, DEPTH + 1.0))
			c.box(mid, Vector3(s.x1 - s.x0, h, DEPTH), CONCRETE)
			c.box(Vector3(mid.x, h + 0.04, 0), Vector3(s.x1 - s.x0, 0.08, DEPTH), GOLD)
			continue
		c.solid(mid, Vector3(s.x1 - s.x0, h, DEPTH + 1.0))
		c.box(mid, Vector3(s.x1 - s.x0, h, DEPTH), CONCRETE)
		c.box(Vector3(mid.x, h + 0.04, 0), Vector3(s.x1 - s.x0, 0.08, DEPTH), STEP if s.kind == "step" else TOP)
	for lv in range(1, LEVELS + 1):
		var fx := floor_x(lv)
		var fy := floor_y(lv)
		c.label("PATRO %d" % lv, Vector3(fx + 3.0, fy + 2.6, 1.0), 48, 0.006, GOLD)
		c.label("CHECKPOINT", Vector3(fx + 3.0, fy + 1.4, 1.0), 40, 0.004, Color("93c7ba"))
		c.box(Vector3(fx + 1.0, fy + 0.07, 0), Vector3(1.2, 0.06, DEPTH - 0.4), Color("93c7ba"))
		if lv < LEVELS:
			# stand-in for a power node: where the three nodes of the finale will hang (cyan, pulsing later)
			c.box(Vector3(fx + FLOOR_W * 0.5, fy + 0.9, -1.0), Vector3(0.9, 1.8, 0.9), NODE, NODE, 1.4)
			c.label("UZEL %d/3" % lv, Vector3(fx + FLOOR_W * 0.5, fy + 2.5, -1.0), 48, 0.005, NODE)
			c.light(Vector3(fx + FLOOR_W * 0.5, fy + 2.4, 1.2), NODE, 1.0, 9.0)
	var lx := floor_x(LEVELS) + FLOOR_W + LEAP_GAP
	c.box(Vector3(lx + 2.0, floor_y(LEVELS) + 0.9, -0.6), Vector3(0.8, 1.8, 0.8), Color("e07a8a"))
	c.label("BOŽENKA", Vector3(lx + 2.0, floor_y(LEVELS) + 2.4, -0.6), 48, 0.005, Color("f6c1ca"))
	c.label("SKOK ↗", Vector3(floor_x(LEVELS) + FLOOR_W - 2.0, floor_y(LEVELS) + 1.5, 1.0), 48, 0.005, GOLD)
	c.label("STOUPÁNÍ · v2 šedý box", Vector3(X0 + 6.0, 2.2, 1.0), 48, 0.005, GOLD)
	t._rescue_x0 = floor_x(LEVELS) + FLOOR_W
	t._rescue_x1 = lx
	t._rescue_to = Vector3(floor_x(LEVELS) + 2.0, floor_y(LEVELS) + 0.1, 0.0)
	return t

# A fall into the leap gap puts the hero back on the top floor (the design: retry the leap, never the whole climb).
func _physics_process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
	if player == null or not Game.part2:
		return
	var p := player.global_position
	var x := Part2.route_x(p.x)
	if p.y < floor_y(LEVELS) - 1.0 and x > _rescue_x0 - 0.3 and x < _rescue_x1 + 0.3 and p.y > 0.5:
		player.global_position = Vector3(Part2.world_x(_rescue_to.x), _rescue_to.y, 0.0)
		player.velocity = Vector3.ZERO
