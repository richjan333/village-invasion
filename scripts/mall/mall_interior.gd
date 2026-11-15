class_name MallInterior
extends Node3D
# The inside of Obchodní dům Lhota (2026-11-14, docs/PLAN_obchodak_interier.md): a stage OFF the map (x 640+, z -400) that MallMission fades the hero into.
# The rooms stand in a row along +x, joined by short corridors, seen in the cutaway side view of the street camera (street_t, yaw 0): the front (+z)
# is open, there is no ceiling in the camera's field, the back wall is 8 m tall so the world never shows. MallMission switches the sun off while the hero is inside, so
# the rooms are lit by their own lamps. Everything is built from the plain kit (Part2Kit), merged per room (Art.merge_static), except
# the few things that move (fans, flickering screens, the shutters). Decoration and colliders only: nothing here counts as a neighbour or a score.

const OX := 640.0           # stage origin (x of the left outer wall)
const CZ := -400.0          # z of the hero lane
const HALF_D := 7.0         # half the depth of a room (the back wall is at CZ - HALF_D, the invisible front barrier at CZ + HALF_D)
const DOOR_HALF := 3.0      # half the width of a doorway / corridor
const WALL_H := 8.0
const BACK_Z := CZ - HALF_D
const LANE_BACK := CZ - 3.0       # the hero lane runs from here ...
const LANE_FRONT := CZ + 4.9      # ... to here
const GAP := 8.0            # corridor length between two rooms
const LEAD := 5.0           # the entrance vestibule in front of the first room

# kind, len = length of the room along x, queue = the aliens that come (max MallMission.MAX_ALIVE at once, a heavy only on a clear field)
const ROOMS := [
	{"id": "hall", "title": "Vstupní hala a samoobsluha", "len": 36.0,
		"queue": ["runner", "runner", "runner", "runner"]},
	{"id": "textil", "title": "Textil a obuv", "len": 34.0,
		"queue": ["runner", "runner", "drone", "runner", "drone"]},
	{"id": "elektro", "title": "Elektro a hračky", "len": 38.0,
		"queue": ["runner", "runner", "heavy", "runner", "runner"]},
	{"id": "sport", "title": "Sport a knihy", "len": 36.0,
		"queue": ["runner", "runner", "runner", "drone", "runner", "drone"]},
	{"id": "sklad", "title": "Sklad a nákladní výtah", "len": 28.0,
		"queue": ["runner", "runner", "runner", "runner", "runner", "runner", "runner"]},
	{"id": "machine", "title": "Strojovna", "len": 40.0,
		"queue": ["runner", "drone", "heavy", "drone", "runner", "heavy"]},
]

const WALL := Color("d9cfb0")
const WALL_LOW := Color("5f7a6b")       # the green painted dado of the shops
const CONCRETE := Color("8c8a84")
const DARK := Color("3b3f45")
const STEEL := Color("7d8791")

var anim_nodes: Array[Node3D] = []       # one per room: the moving parts (fans, bobbing lamps, shutters), toggled with the room
var kit_nodes: Array[Node3D] = []        # one root per room (merged static meshes), toggled by MallMission with the player's position
var item_counts: Array[int] = []        # kit pieces (boxes, cylinders, models, labels) per room before the merge: the number the density comparison uses
var lights: Array = []                  # per room: Array[OmniLight3D]
var shutters: Array = []                # per room (except the last): {"node": Node3D, "solid": Solid, "open": bool}
var _anim: Array = []                   # {"node", "kind", "rate", "phase"}
var _t := 0.0
var _screen_mats: Array[StandardMaterial3D] = []

# ------------------------------------------------------------------ the layout (static, shared with the mission)

static func room_x0(i: int) -> float:
	var x := OX + LEAD
	for k in i:
		x += float(ROOMS[k].len) + GAP
	return x

static func room_x1(i: int) -> float:
	return room_x0(i) + float(ROOMS[i].len)

static func stage_x1() -> float:
	return room_x1(ROOMS.size() - 1) + 1.0

static func room_of(x: float) -> int:
	for i in ROOMS.size():
		if x < room_x1(i) + GAP * 0.5:
			return i
	return ROOMS.size() - 1

# ------------------------------------------------------------------ build

static func build(parent: Node) -> MallInterior:
	var m := MallInterior.new()
	m.name = "MallInterior"
	parent.add_child(m)
	m._build()
	return m

func _build() -> void:
	add_to_group("level_code")
	for i in ROOMS.size():
		var root := Node3D.new()
		root.name = "Room_%s" % ROOMS[i].id
		add_child(root)
		kit_nodes.append(root)
		var anim := Node3D.new()
		anim.name = "Anim_%s" % ROOMS[i].id
		add_child(anim)
		anim_nodes.append(anim)
		var k := Part2Kit.new(root)
		var ak := Part2Kit.new(anim)
		_shell(i, k, ak)
		var ls: Array = []
		MallDress.dress(ROOMS[i].id, i, k, ak, self, ls)
		lights.append(ls)
		item_counts.append(root.find_children("*", "Node3D", true, false).size())
		Art.merge_static(root, [])
	_surround()
	set_active_room(0)

# A dark ground and far walls around the whole stage, so that the camera never sees the empty world beyond the end walls and the front edge.
func _surround() -> void:
	var cx := (OX + stage_x1()) * 0.5
	var w := stage_x1() - OX + 120.0
	var dk := Color("17181c")
	var k := Part2Kit.new(self)
	k.box(Vector3(cx, -0.4, CZ), Vector3(w, 0.2, 140.0), dk)
	k.box(Vector3(OX - 30.0, 15.0, CZ), Vector3(2.0, 30.0, 140.0), dk)
	k.box(Vector3(stage_x1() + 30.0, 15.0, CZ), Vector3(2.0, 30.0, 140.0), dk)
	k.box(Vector3(cx, 15.0, CZ - 40.0), Vector3(w, 30.0, 2.0), dk)

# Floor, back wall, the walls with doorways, the corridors, the skirting, the lamps, the invisible colliders.
func _shell(i: int, k: Part2Kit, ak: Part2Kit) -> void:
	var x0 := room_x0(i)
	var x1 := room_x1(i)
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var last := i == ROOMS.size() - 1
	var lobby := i == 0
	# floor: one slab in the room's base colour; the pattern (lino chequer, carpet tiles, parquet, court lines ...) is laid on it by MallDress.floor
	var rid: String = ROOMS[i].id
	k.box(Vector3(cx, -0.04, CZ + 0.5), Vector3(w, 0.1, HALF_D * 2.0 + 1.0), MallDress.floor_base(rid))
	MallDress.floor_pattern(k, rid, x0, x1)
	k.solid(Vector3(cx, -0.5, CZ), Vector3(w + 2.0, 1.0, HALF_D * 2.0 + 3.0))
	# back wall: dado + plaster + a cornice band
	k.box(Vector3(cx, WALL_H * 0.5, CZ - HALF_D - 0.3), Vector3(w + 0.8, WALL_H, 0.6), WALL)
	k.box(Vector3(cx, 0.55, CZ - HALF_D + 0.02), Vector3(w, 1.1, 0.06), WALL_LOW if rid != "machine" else Color("4a5a66"))
	k.box(Vector3(cx, 1.12, CZ - HALF_D + 0.04), Vector3(w, 0.06, 0.1), Color("e8e0c6"))
	k.box(Vector3(cx, 6.6, CZ - HALF_D + 0.1), Vector3(w, 0.16, 0.2), CONCRETE)
	MallDress.wall_detail(k, rid, x0, x1)
	k.box(Vector3(cx, 0.09, CZ - HALF_D + 0.06), Vector3(w, 0.18, 0.1), DARK)
	# invisible blocks: the back zone (shelves, machines, the booth stand there) is not walkable, nor is the strip at the very front edge; the lane between is
	k.solid(Vector3(cx, 3.0, (BACK_Z + LANE_BACK) * 0.5), Vector3(w + 2.0, 6.0, LANE_BACK - BACK_Z))
	k.solid(Vector3(cx, 3.0, (LANE_FRONT + CZ + HALF_D + 1.5) * 0.5), Vector3(w + 2.0, 6.0, CZ + HALF_D + 1.5 - LANE_FRONT))
	k.box(Vector3(cx, 0.08, CZ + HALF_D + 0.55), Vector3(w + 0.4, 0.2, 0.3), DARK)
	# end walls with doorways (the shutter is in the doorway at the right end, built in _shutter)
	_end_wall(k, x0, not lobby, i)
	_end_wall(k, x1, not last, i)
	if not last:
		_corridor(k, ak, x1, i)
	MallDress.dress_walls(i, k, x0, x1, last)
	# lamps: a row of hanging fluorescent tubes (emissive) and two real lights
	var tube := Color("fff3d0") if ROOMS[i].id != "machine" else Color("d6f3ff")
	var nt := int(w / 6.0)
	for t in nt:
		var tx := x0 + 3.0 + t * (w - 6.0) / maxf(float(nt - 1), 1.0)
		for tz in [-3.4, 2.4]:
			k.box(Vector3(tx, 6.6, CZ + tz), Vector3(2.4, 0.08, 0.3), tube, tube, 1.8)
			k.box(Vector3(tx, 6.75, CZ + tz), Vector3(2.5, 0.05, 0.4), DARK)
			for rod in [-1.0, 1.0]:
				k.box(Vector3(tx + rod * 1.0, 6.7, CZ + tz), Vector3(0.04, 1.6, 0.04), DARK)

# A wall across the room at x with a doorway (open = there is a doorway, else a solid wall with a glass front door in the lobby).
func _end_wall(k: Part2Kit, x: float, doorway: bool, room: int) -> void:
	var th := 0.5
	var seg := HALF_D - DOOR_HALF
	if doorway:
		for sgn in [-1.0, 1.0]:
			var zc: float = CZ + sgn * (DOOR_HALF + seg * 0.5)
			var hh := WALL_H if sgn < 0.0 else 1.2      # the front half of a wall is a low partition: the camera looks in over it
			k.box(Vector3(x, hh * 0.5, zc), Vector3(th, hh, seg + 0.6), WALL)
			if sgn > 0.0:
				k.box(Vector3(x, hh + 0.03, zc), Vector3(th + 0.12, 0.08, seg + 0.7), DARK)      # a dark capping rail
			k.solid(Vector3(x, 3.0, zc), Vector3(th + 0.3, 6.0, seg + 1.0))
		k.box(Vector3(x, 5.9 + (WALL_H - 5.9) * 0.5, CZ - DOOR_HALF * 0.5), Vector3(th, WALL_H - 5.9, DOOR_HALF), WALL)      # the lintel above the back half of the doorway
	else:
		k.box(Vector3(x, WALL_H * 0.5, CZ - HALF_D * 0.5), Vector3(th, WALL_H, HALF_D + 0.6), WALL)      # (the front half is a low partition, see above)
		k.box(Vector3(x, 0.6, CZ + HALF_D * 0.5), Vector3(th, 1.2, HALF_D + 0.6), WALL)
		k.solid(Vector3(x, 3.0, CZ), Vector3(th + 0.3, 6.0, HALF_D * 2.0 + 1.0))

# A corridor between room i and i + 1: walls on both sides, a darker floor, a door frame at both ends, and the rolling shutter at the room's exit.
func _corridor(k: Part2Kit, ak: Part2Kit, x: float, i: int) -> void:
	var cx := x + GAP * 0.5
	for sgn in [-1.0, 1.0]:
		var zc: float = CZ + sgn * (DOOR_HALF + 0.3)
		var hh := WALL_H if sgn < 0.0 else 1.1      # the front wall of a corridor is a low partition (the camera looks in over it)
		k.box(Vector3(cx, hh * 0.5, zc), Vector3(GAP, hh, 0.6), WALL)
		if sgn > 0.0:
			k.box(Vector3(cx, hh + 0.03, zc), Vector3(GAP, 0.08, 0.72), DARK)
		k.box(Vector3(cx, 0.55, zc - sgn * 0.31), Vector3(GAP, 1.1, 0.04), WALL_LOW)
		k.solid(Vector3(cx, 3.0, zc), Vector3(GAP + 0.4, 6.0, 0.9))
	k.box(Vector3(cx, -0.04, CZ + 0.5), Vector3(GAP, 0.1, HALF_D * 2.0 + 1.0), Color("7d7766"))      # (as deep as the rooms: the camera sees the floor over the low front wall)
	k.box(Vector3(cx, 0.02, CZ), Vector3(GAP, 0.03, DOOR_HALF * 2.0), Color("8a8372"))
	k.solid(Vector3(cx, -0.5, CZ), Vector3(GAP + 1.0, 1.0, HALF_D * 2.0 + 3.0))      # the corridor floor (the rooms' own floors stop at their end walls)
	# the shutter: a slatted roller door in the doorway at x (down while the room is being fought, rolls up when it is clear)
	var node := Node3D.new()
	node.name = "Shutter_%d" % i
	node.position = Vector3(x, 0.0, CZ)
	ak.root.add_child(node)
	var sk := Part2Kit.new(node)
	for s in 14:
		var y := 0.25 + s * 0.23
		sk.box(Vector3(0.0, y, 0.0), Vector3(0.12, 0.2, DOOR_HALF * 2.0 - 0.1), Color("8d949b") if s % 2 == 0 else Color("7b838b"))
	sk.box(Vector3(0.0, 3.45, 0.0), Vector3(0.3, 0.3, DOOR_HALF * 2.0), DARK)
	var solid := Solid.make(Vector3(x, 2.0, CZ), Vector3(0.6, 4.0, DOOR_HALF * 2.0))
	add_child(solid)
	shutters.append({"node": node, "solid": solid, "open": false})
	set_shutter(i, true, false)

# ------------------------------------------------------------------ run time

func set_shutter(i: int, open: bool, animate := true) -> void:
	if i < 0 or i >= shutters.size():
		return
	var s: Dictionary = shutters[i]
	s.open = open
	(s.solid as Solid).collision_layer = 0 if open else 1
	var node: Node3D = s.node
	var y := 3.4 if open else 0.0
	if animate and is_inside_tree():
		var tw := create_tween()
		tw.tween_property(node, "position:y", y, 0.9).set_trans(Tween.TRANS_SINE)
	else:
		node.position.y = y

# Only the active room and its neighbours are drawn / lit.
func set_active_room(i: int) -> void:
	for r in kit_nodes.size():
		var near := absi(r - i) <= 1
		kit_nodes[r].visible = near
		anim_nodes[r].visible = near
		for l in lights[r]:
			(l as Light3D).visible = r == i or absi(r - i) == 1

func _process(delta: float) -> void:
	_t += delta
	for a in _anim:
		var n: Node3D = a.node
		match a.kind:
			"spin":
				n.rotate_object_local(a.axis, a.rate * delta)
			"bob":
				n.position.y = a.y0 + sin(_t * a.rate + a.phase) * a.amp
	var flick := 0.8 + 0.25 * sin(_t * 9.0) + 0.1 * sin(_t * 23.0)
	for m in _screen_mats:
		m.emission_energy_multiplier = flick * 1.4

func add_anim(node: Node3D, kind: String, rate: float, extra := {}) -> void:
	var d := {"node": node, "kind": kind, "rate": rate, "axis": Vector3.UP, "y0": node.position.y, "amp": 0.1, "phase": randf() * TAU}
	d.merge(extra, true)
	_anim.append(d)

func add_screen_mat(m: StandardMaterial3D) -> void:
	_screen_mats.append(m)
