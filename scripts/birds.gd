class_name Birds
extends Node3D
# Close-up birds. Part 1: sparrows hop and peck on the pavement, the kerb, fence rails, gate pillars, bench backs and door canopies; pigeons walk on the
# squares and sit on roof ridges and gutters. They burst up and fly off into the background when the hero comes within a few metres or when a shot / explosion
# is heard (Game.noise, raised by Sfx), and are recycled onto other perches off screen ahead of (and behind) the hero.
# Part 2: a loose flock of starlings wheels over the fields, swallows dart low over the field road, finches flit between the trees at the forest edge.
#
# Cheap by construction: five MultiMeshes (one per species, vertex-coloured meshes posed in shaders/birds.gdshaderinc from INSTANCE_CUSTOM), a pool of
# a few dozen birds that is re-seated around the hero, no physics, no shadows, nothing runs while the intro is on. The perches are read from the finished
# scenery (fence rails, house ridges, benches, pavement slabs...), so the birds sit exactly on the surfaces that are there.
# Built from Level.build() by Birds.attach(self) (deferred, like Ambient). Switch off with `-- --nobirds`.

const ENABLED := true

enum { K_SPARROW, K_PIGEON, K_SWALLOW, K_STARLING, K_FINCH }
enum { S_FREE, S_PERCH, S_FLEE, S_FLY }
enum { A_IDLE, A_PECK, A_HOP, A_WALK, A_TURN }

const POOLS := [72, 20, 5, 11, 6]
const KIND_SCALE := [1.0, 1.0, 1.0, 0.7, 1.0]      # the field starlings read too big against the hero
const FLEE_TIME := 3.3
const WINDOW_AHEAD := 100.0       # perches further than this from the hero (along x) are released / not yet used
const WINDOW_BEHIND := 80.0
const NEAR_SKIP := 15.0           # re-seated birds never appear closer than this (they would pop up on screen)
const SCARE_GROUND := 3.4         # a hero this close (m) startles birds on the ground / low perches
const SCARE_RAIL := 2.8

# Per species: k (size), back, belly, head, bib, beak, wing, tip, tail, leg, wl (wing length), fork (forked tail), hs (head size)
const PARAMS := [
	{"k": 1.0, "back": Color(0.58, 0.40, 0.24), "belly": Color(0.86, 0.80, 0.68), "head": Color(0.52, 0.32, 0.19), "bib": Color(0.16, 0.13, 0.11),
		"beak": Color(0.34, 0.30, 0.26), "wing": Color(0.47, 0.29, 0.17), "tip": Color(0.28, 0.19, 0.13), "tail": Color(0.42, 0.29, 0.18),
		"leg": Color(0.72, 0.56, 0.5), "wl": 1.0, "fork": false, "hs": 1.0},
	{"k": 1.75, "back": Color(0.44, 0.46, 0.54), "belly": Color(0.52, 0.54, 0.62), "head": Color(0.32, 0.34, 0.42), "bib": Color(0.27, 0.52, 0.5),
		"beak": Color(0.33, 0.33, 0.35), "wing": Color(0.48, 0.5, 0.58), "tip": Color(0.16, 0.16, 0.2), "tail": Color(0.3, 0.31, 0.38),
		"leg": Color(0.86, 0.45, 0.5), "wl": 1.05, "fork": false, "hs": 0.82},
	{"k": 1.25, "back": Color(0.1, 0.13, 0.3), "belly": Color(0.92, 0.87, 0.77), "head": Color(0.1, 0.13, 0.3), "bib": Color(0.72, 0.3, 0.2),
		"beak": Color(0.08, 0.08, 0.08), "wing": Color(0.1, 0.13, 0.27), "tip": Color(0.07, 0.08, 0.18), "tail": Color(0.08, 0.09, 0.2),
		"leg": Color(0.2, 0.18, 0.18), "wl": 1.55, "fork": true, "hs": 0.9},
	{"k": 1.2, "back": Color(0.17, 0.15, 0.2), "belly": Color(0.22, 0.2, 0.25), "head": Color(0.17, 0.15, 0.2), "bib": Color(0.22, 0.22, 0.3),
		"beak": Color(0.9, 0.72, 0.2), "wing": Color(0.16, 0.14, 0.18), "tip": Color(0.09, 0.08, 0.1), "tail": Color(0.1, 0.09, 0.12),
		"leg": Color(0.6, 0.4, 0.3), "wl": 1.3, "fork": false, "hs": 0.95},
	{"k": 1.0, "back": Color(0.46, 0.33, 0.23), "belly": Color(0.9, 0.56, 0.46), "head": Color(0.5, 0.56, 0.66), "bib": Color(0.9, 0.56, 0.46),
		"beak": Color(0.76, 0.66, 0.6), "wing": Color(0.28, 0.24, 0.22), "tip": Color(0.14, 0.13, 0.13), "tail": Color(0.2, 0.2, 0.25),
		"leg": Color(0.7, 0.55, 0.5), "wl": 1.05, "fork": false, "hs": 1.0},
]

class Spot extends RefCounted:
	var pos := Vector3.ZERO         # centre of the perch, y = the surface the feet stand on
	var half := 0.5                 # birds stand within pos.x +- half
	var zr := 0.0                   # and within pos.z +- zr (pavement)
	var kind := 0
	var hi := false                 # a raised perch (rail, ridge): no pecking on the ground
	var scare := 0.0                # the hero this close startles them (0: only gunfire / explosions)
	var n := 2
	var w := 1.0                    # how readily the spot is chosen
	var cool := 0.0                 # not used again before this time
	var active := false
	var birds: Array = []

class Bird extends RefCounted:
	var kind := 0
	var idx := 0
	var st := 0
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var yaw := 0.0                  # 0 faces +X, PI faces -X
	var look := 0.0
	var look_to := 0.0
	var pitch := 0.0
	var bank := 0.0
	var sc := 1.0
	var wing := 0.0
	var head := 0.0
	var fold := 1.0
	var t := 0.0
	var dur := 1.0
	var act := 0
	var ph := 0.0
	var alert := -1.0
	var from_x := 0.0
	var spot: Spot = null
	var hop_from := Vector3.ZERO
	var hop_to := Vector3.ZERO
	var hop_h := 0.1
	var dir := 1.0
	var tvy := 4.0
	var wp := Vector3.ZERO          # flight waypoint (finches)
	var fspeed := 6.0
	var gone := 0.0                 # > 0: this bird is not (yet) in the scene; time until it may be

var level: Level
var _built := false
var _mms: Array = []
var _pool: Array = []
var _spots: Array = [[], []]       # per kind (sparrow, pigeon): Spot sorted by x
var _time := 0.0
var _mgr_t := 0.0
var _mode := 0                     # 0 nothing yet, 1 part 1, 2 part 2
var _fresh := true
var _shown := false
var _rng := RandomNumberGenerator.new()
var _walk_to := NAN                # dev: --birds-walk=x moves the hero there (screenshots of the take-off)
var _walk_at := 3.0
var _noise_at := NAN               # dev: --birds-noise=seconds fires a shot-sized Game.noise at the hero then
var _stats := false
var _fa := 70.0                    # part 2: world offset of the flock's centre from the hero (anchored at FLOCK_AT)
# The depth the flock wheels at, per FLOCK_AT spot: over the open fields deep behind the lane; by part 3's field road the roadside grove
# stands at z -9..-18 (zone_zetor.gd), so there the flock keeps in front of it (2026-11-30: it wheeled through the crowns).
const FLOCK_Z := [-13.0, -13.0, -6.6, -13.0, -13.0]
const FLOCK_ZR := [5.0, 5.0, 1.4, 5.0, 5.0]
var _fz := -13.0
var _fzr := 5.0
const FLOCK_AT := [1395.0, 1505.0, 2085.0, 2500.0, 2700.0]   # route x the field starlings wheel over: each side of the junction, then part 3's field road, the fields by the airfield and the airfield
var _flock: Array = []
var _swallows: Array = []
var _finches: Array = []
var _p2_t := 0.0

static func attach(lvl: Level) -> void:
	if not ENABLED or "--nobirds" in OS.get_cmdline_user_args():
		return
	var b := Birds.new()
	b.name = "Birds"
	b.level = lvl
	b.set_process(false)
	lvl.add_child(b)
	b._build.call_deferred()

static func _fract(x: float) -> float:
	return x - floorf(x)

static func _step(edge: float, x: float) -> float:
	return 1.0 if x >= edge else 0.0

# ------------------------------------------------------------------ meshes

# A bird with its feet at the origin, facing +X: two-tone body, head (part 6) with beak, eyes and bib, wings (parts 1 / 2) and tail.
static func bird_mesh(kind: int) -> ArrayMesh:
	return bird_mesh_p(PARAMS[kind])

# The same bird from a parameter set of its own (CrowClearing's crows).
static func bird_mesh_p(p: Dictionary) -> ArrayMesh:
	var k: float = p.k
	var m := Ambient._MB.new()
	var wl: float = p.wl
	for sz in [-1.0, 1.0]:
		m.box(Vector3(0.0, 0.026 * k, sz * 0.03 * k), Vector3(0.016 * k, 0.056 * k, 0.016 * k), p.leg)
		m.box(Vector3(0.012 * k, 0.003 * k, sz * 0.03 * k), Vector3(0.04 * k, 0.008 * k, 0.014 * k), p.leg)       # the foot
	_body(m, Vector3(0.0, 0.118 * k, 0.0), 0.07 * k, p.back, p.belly, Vector3(1.45, 1.0, 0.92))
	var piv := Vector3(0.075 * k, 0.15 * k, 0.0)       # neck base: the head dips about this point
	var hs: float = p.hs
	Ambient._ball(m, Vector3(0.105 * k, 0.172 * k, 0.0), 0.046 * k * hs, p.head, 6, piv)
	Ambient._ball(m, Vector3(0.112 * k, 0.142 * k, 0.0), 0.032 * k * hs, p.bib, 6, piv, Vector3(1.0, 0.75, 1.1))
	m.box(Vector3(0.152 * k, 0.166 * k, 0.0), Vector3(0.05 * k, 0.02 * k * hs, 0.02 * k * hs), p.beak, 6, piv, Basis(Vector3.BACK, 0.12))
	for sz in [-1.0, 1.0]:
		Ambient._ball(m, Vector3(0.122 * k, 0.18 * k, sz * 0.036 * k * hs), 0.0115 * k, Color(0.05, 0.04, 0.04), 6, piv)
	# wings: drawn spread (the shader folds them); the shoulder is the pivot
	for s_ in [-1.0, 1.0]:
		var part := 1 if s_ < 0.0 else 2
		var sh := Vector3(0.0, 0.138 * k, s_ * 0.05 * k)
		m.box(Vector3(-0.012 * k, 0.138 * k, s_ * (0.05 + 0.1 * wl) * k), Vector3(0.15 * k, 0.012 * k, 0.2 * wl * k), p.wing, part, sh)
		m.box(Vector3(-0.07 * k, 0.138 * k, s_ * (0.05 + 0.2 * wl + 0.05) * k), Vector3(0.1 * k * (1.2 if wl > 1.2 else 1.0), 0.01 * k, 0.1 * wl * k), p.tip, part, sh)
	# tail
	if p.fork:
		for s_ in [-1.0, 1.0]:
			m.box(Vector3(-0.19 * k, 0.122 * k, s_ * 0.02 * k), Vector3(0.18 * k, 0.01 * k, 0.03 * k), p.tail, 0, Vector3.ZERO, Basis(Vector3.UP, -s_ * 0.2))
		m.box(Vector3(-0.15 * k, 0.122 * k, 0.0), Vector3(0.08 * k, 0.012 * k, 0.05 * k), p.tail)
	else:
		m.box(Vector3(-0.16 * k, 0.122 * k, 0.0), Vector3(0.15 * k, 0.012 * k, 0.065 * k), p.tail, 0, Vector3.ZERO, Basis(Vector3.BACK, 0.16))
	return m.mesh()

# An egg-shaped body: the colour passes from the back to the belly colour by the normal's height.
static func _body(m: Ambient._MB, pos: Vector3, r: float, back: Color, belly: Color, scl: Vector3) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = 2.0 * r
	sm.radial_segments = 10
	sm.rings = 6
	var arr := sm.get_mesh_arrays()
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cols := PackedColorArray()
	for n in nr:
		cols.append(belly if n.y < -0.18 else back)
	arr[Mesh.ARRAY_COLOR] = cols
	m.add(arr, Transform3D(Basis.from_scale(scl), pos), Color(1, 1, 1), 0, Vector3.ZERO, true)

# ------------------------------------------------------------------ build

func _build() -> void:
	var t0 := Time.get_ticks_msec()
	_rng.seed = 19841
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--birds-walk="):
			_walk_to = float(a.get_slice("=", 1))
		elif a.begins_with("--birds-noise="):
			_noise_at = float(a.get_slice("=", 1))
		elif a.begins_with("--birds-walk-at="):
			_walk_at = float(a.get_slice("=", 1))
		elif a == "--drawcalls":
			_stats = true
	var shader := load("res://shaders/birds.gdshader") as Shader
	var oshader := load("res://shaders/birds_outline.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var omat := ShaderMaterial.new()
	omat.shader = oshader
	mat.next_pass = omat
	for kind in POOLS.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = bird_mesh(kind)
		mm.instance_count = POOLS[kind]
		mm.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(3400, 80, 300))      # birds are moved on the CPU: never cull by the static bounds
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Birds_%d" % kind
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_mms.append(mm)
		var arr: Array = []
		for i in POOLS[kind]:
			var b := Bird.new()
			b.kind = kind
			b.idx = i
			b.ph = _rng.randf() * TAU
			arr.append(b)
			_hide(b)
		_pool.append(arr)
	_scan()
	Game.noise.connect(_on_noise)
	_built = true
	set_process(true)
	if _stats:
		print("BIRDS build %d ms, perches sparrow %d pigeon %d" % [Time.get_ticks_msec() - t0, _spots[0].size(), _spots[1].size()])

func _hide(b: Bird) -> void:
	b.st = S_FREE
	_mms[b.kind].set_instance_transform(b.idx, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -500, 0)))

func _write(b: Bird) -> void:
	var bs := Basis(Vector3.UP, b.yaw + b.look) * Basis(Vector3.BACK, b.pitch) * Basis(Vector3.RIGHT, b.bank)
	bs = bs.scaled(Vector3.ONE * b.sc * float(KIND_SCALE[b.kind]))
	var mm: MultiMesh = _mms[b.kind]
	mm.set_instance_transform(b.idx, Transform3D(bs, b.pos))
	mm.set_instance_custom_data(b.idx, Color(b.wing, b.head, b.fold, 0.0))

# ------------------------------------------------------------------ the perches (read from the finished scenery)

func _scan() -> void:
	var root: Node = level
	if level._scene_root != null and is_instance_valid(level._scene_root) and level._scene_root.is_inside_tree():
		root = level._scene_root
	var obstacles: Array = []        # x ranges on the pavement that are taken (lamps, bins, benches, phone boxes)
	var pave: Array = []             # [x0, x1, top]
	var curbs: Array = []
	var blocks: Array = root.find_children("*", "Block", true, false)
	if root != level:
		for c in level.get_children():
			if c is Block:
				blocks.append(c)
	for blk: Block in blocks:
		if blk.shape != Block.Shape.BOX:
			continue
		var s := blk.size
		var p := blk.global_position
		if s.x > 20.0 and s.y < 0.1 and s.z > 1.5 and s.z < 2.6 and absf(p.z - 0.55) < 0.3:
			pave.append([p.x - s.x / 2.0, p.x + s.x / 2.0, p.y + s.y / 2.0])
		elif s.x > 20.0 and s.y > 0.08 and s.y < 0.25 and s.z > 0.1 and s.z < 0.35 and absf(p.z - 1.64) < 0.12:
			curbs.append([p.x - s.x / 2.0, p.x + s.x / 2.0, p.y + s.y / 2.0])
		elif s.x > 1.2 and s.x < 2.4 and s.y > 0.28 and s.y < 0.42 and s.z < 0.09 and p.y > 0.7 and p.y < 0.9 and p.z < -0.5 and p.z > -0.8:
			obstacles.append(Vector2(p.x - s.x / 2.0 - 0.2, p.x + s.x / 2.0 + 0.2))
			_add_spot(K_SPARROW, Vector3(p.x, p.y + s.y / 2.0, p.z), s.x / 2.0 - 0.25, 0.0, true, SCARE_RAIL, 2, 1.0)       # a bench back
			_add_spot(K_PIGEON, Vector3(p.x, p.y + s.y / 2.0, p.z), s.x / 2.0 - 0.3, 0.0, true, SCARE_RAIL, 1, 0.35)
	var props: Array = root.find_children("*", "Prop", true, false)
	for pr: Prop in props:
		var m := pr.model
		if m in ["lamp", "lamp2", "trash_bin", "phonebooth", "gate_pillar"] and pr.global_position.z > -1.5 and pr.global_position.z < 2.2:
			obstacles.append(Vector2(pr.global_position.x - 0.55, pr.global_position.x + 0.55))
	for pr: Prop in props:
		var m := pr.model
		var gp := pr.global_position
		if gp.x < 4.0 or gp.x > 1010.0 or absf(gp.z) > 6.0:
			continue
		if m == "fence_wire":
			var bb := _mesh_box(pr, "SM_post_cap_red")
			if bb.size.x > 0.0:
				_add_spot(K_SPARROW, Vector3(bb.get_center().x, bb.end.y, bb.get_center().z), bb.size.x / 2.0 - 0.3, 0.0, true, SCARE_RAIL, 2, 1.0)
		elif m == "gate_pillar":
			var bb := _mesh_box(pr, "SM_pillar_cap_stone_hi")
			if bb.size.x > 0.0:
				_add_spot(K_SPARROW, Vector3(bb.get_center().x, bb.end.y, bb.get_center().z), 0.1, 0.0, true, SCARE_RAIL, 1, 0.7)
		elif m.begins_with("house_") or m == "shop_a":
			_scan_house(pr)
		elif m == "kaple":
			var bb := _mesh_box(pr, "SM_chapel_gable_wall")
			if bb.size.x > 0.0:
				_add_spot(K_PIGEON, Vector3(bb.get_center().x, bb.end.y - 0.04, bb.get_center().z), 0.05, 0.0, true, 0.0, 1, 1.0)
	# the ground: pavement slabs and kerbs
	for sg in pave:
		var x: float = maxf(sg[0] + 2.0, 4.0)
		while x < minf(sg[1] - 2.0, 1010.0):
			var blocked := false
			for o: Vector2 in obstacles:
				if x > o.x - 1.0 and x < o.y + 1.0:
					blocked = true
			if not blocked:
				_add_spot(K_SPARROW, Vector3(x, sg[2], 0.55), 1.1, 0.8, false, SCARE_GROUND, _rng.randi_range(1, 3), 1.0)
				if (x > 340.0 and x < 860.0) and _rng.randf() < 0.5:
					_add_spot(K_PIGEON, Vector3(x + 2.5, sg[2], 0.55), 1.6, 0.8, false, SCARE_GROUND + 0.4, _rng.randi_range(2, 4), 1.0)
			x += _rng.randf_range(3.5, 7.5)
	for sg in curbs:
		var x: float = maxf(sg[0] + 2.0, 4.0)
		while x < minf(sg[1] - 2.0, 1010.0):
			_add_spot(K_SPARROW, Vector3(x, sg[2], 1.64), 1.0, 0.0, true, SCARE_GROUND, _rng.randi_range(1, 2), 0.5)
			x += _rng.randf_range(9.0, 16.0)
	# the plaza (the arena): pigeons and sparrows on the paving between the cover
	var x0 := Square.X0 + 4.0
	var tries := 0
	var made := 0
	while made < 48 and tries < 600:
		tries += 1
		var px := _rng.randf_range(x0, Square.X1 - 4.0)
		var pz := _rng.randf_range(-33.0, 8.0)
		if _plaza_taken(px, pz):
			continue
		var pk := K_PIGEON if made % 3 != 2 else K_SPARROW
		_add_spot(pk, Vector3(px, 0.03, pz), 1.4, 1.2, false, SCARE_GROUND + 0.8, _rng.randi_range(2, 4) if pk == K_PIGEON else _rng.randi_range(1, 3), 1.0)
		made += 1
	for kind in 2:
		(_spots[kind] as Array).sort_custom(func(a: Spot, b: Spot) -> bool: return a.pos.x < b.pos.x)

func _plaza_taken(x: float, z: float) -> bool:
	if Vector2(x, z).distance_to(Vector2(Square.ROCKET.x, Square.ROCKET.z)) < 13.0:
		return true
	for c in Square.COVER:
		if absf(x - float(c[1])) < 4.0 and absf(z - float(c[2])) < 3.0:
			return true
	if x > Square.X0 + 6.0 and x < Square.X0 + 26.0 and z < -28.0:      # the buildings' front
		return true
	return z < -36.0 or (x > Square.UV_X - 8.0 and x < Square.UV_X + 8.0 and z < -12.0)

func _add_spot(kind: int, pos: Vector3, half: float, zr: float, hi: bool, scare: float, n: int, w: float) -> void:
	var s := Spot.new()
	s.kind = kind
	s.pos = pos
	s.half = maxf(half, 0.05)
	s.zr = zr
	s.hi = hi
	s.scare = scare
	s.n = clampi(n, 1, maxi(1, int(2.0 * s.half / 0.42)))
	s.w = w
	(_spots[kind] as Array).append(s)

# The global box of the first mesh of a prop whose name starts with `mesh_name` (zero box when it has none).
func _mesh_box(pr: Node3D, mesh_name: String) -> AABB:
	for mi in pr.find_children(mesh_name + "*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh != null:
			return m.global_transform * m.mesh.get_aabb()
	return AABB()

func _scan_house(pr: Prop) -> void:
	if pr.global_transform.basis.z.z < 0.7:      # only houses that face the street
		return
	var ridge := _mesh_box(pr, "SM_ridge_roof")
	if ridge.size.x > 0.0:
		# the free stretches of the ridge between the chimney and the aerial
		var cuts: Array = []
		for nm in ["SM_chimney_cap_stone", "SM_aerial_steel"]:
			var bb := _mesh_box(pr, nm)
			if bb.size.x > 0.0:
				cuts.append(Vector2(bb.position.x - 0.35, bb.end.x + 0.35))
		cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var segs: Array = []
		var cur := ridge.position.x + 0.25
		for c: Vector2 in cuts:
			if c.x > cur:
				segs.append(Vector2(cur, minf(c.x, ridge.end.x - 0.25)))
			cur = maxf(cur, c.y)
		if cur < ridge.end.x - 0.25:
			segs.append(Vector2(cur, ridge.end.x - 0.25))
		for sg: Vector2 in segs:
			if sg.y - sg.x > 0.9:
				var cx := (sg.x + sg.y) / 2.0
				_add_spot(K_PIGEON, Vector3(cx, ridge.end.y - 0.03, ridge.get_center().z), (sg.y - sg.x) / 2.0 - 0.1, 0.0, true, 0.0, _rng.randi_range(1, 3), 1.0)
				_add_spot(K_SPARROW, Vector3(cx, ridge.end.y - 0.03, ridge.get_center().z), (sg.y - sg.x) / 2.0 - 0.1, 0.0, true, 0.0, _rng.randi_range(1, 3), 0.35)
	var gut := _mesh_box(pr, "SM_gutter_steel")
	if gut.size.x > 0.0:
		_add_spot(K_PIGEON, Vector3(gut.get_center().x + _rng.randf_range(-1.5, 1.5), gut.end.y, gut.end.z - 0.1), 1.0, 0.0, true, 0.0, _rng.randi_range(1, 2), 0.55)
		_add_spot(K_SPARROW, Vector3(gut.get_center().x + _rng.randf_range(-2.0, 2.0), gut.end.y, gut.end.z - 0.1), 1.2, 0.0, true, 0.0, _rng.randi_range(2, 3), 0.8)
	var can := _mesh_box(pr, "SM_canopy_tiles_roof")
	if can.size.x > 0.0:
		_add_spot(K_SPARROW, Vector3(can.get_center().x, can.end.y, can.get_center().z + 0.1), 0.6, 0.1, true, SCARE_GROUND + 0.4, _rng.randi_range(1, 2), 0.8)

# ------------------------------------------------------------------ frame loop

func _process(delta: float) -> void:
	var hero := Game.player as Node3D
	if not _built or hero == null or Game.state == Game.State.INTRO or not is_instance_valid(hero):
		if _shown:
			_clear_all()
		return
	delta = minf(delta, 0.1)
	var hp := hero.global_position
	var mode := 2 if Game.part2 else 1
	if mode != _mode:
		_clear_all()
		_mode = mode
	_shown = true
	_time += delta
	if not is_nan(_walk_to) and _time > _walk_at:
		hero.global_position.x = move_toward(hero.global_position.x, _walk_to, delta * 5.0)
		hp = hero.global_position
	if not is_nan(_noise_at) and _time > _noise_at:
		_noise_at = NAN
		Game.noise.emit(hp, 32.0)
	if mode == 1:
		_step_p1(delta, hp)
	else:
		_step_p2(delta, hp)

func _clear_all() -> void:
	for arr: Array in _pool:
		for b: Bird in arr:
			if b.st != S_FREE:
				_hide(b)
	for sp: Array in _spots:
		for s: Spot in sp:
			s.active = false
			s.birds.clear()
			s.cool = 0.0
	_flock.clear()
	_swallows.clear()
	_finches.clear()
	_fresh = true
	_shown = false
	_fa = 70.0
	_mode = 0

func _on_noise(at: Vector3, radius: float) -> void:
	if not _built or not _shown:
		return
	if _stats:
		print("BIRDS noise r=%.0f at x=%.1f" % [radius, at.x])
	for kind in POOLS.size():
		for b: Bird in _pool[kind]:
			if b.st != S_PERCH or b.alert >= 0.0:
				continue
			var dx := b.pos.x - at.x
			var dz := (b.pos.z - at.z) * 0.5
			if b.kind == K_PIGEON:      # every pigeon takes off at a bang, however far: the further, the later (the flock rises like a wave)
				b.alert = _rng.randf() * 0.2 + minf(absf(dx) * 0.006, 0.9)
				b.from_x = at.x
			elif dx * dx + dz * dz < radius * radius:
				if b.spot != null:
					_scare_spot(b.spot, at.x)
				else:
					b.alert = _rng.randf() * 0.15
					b.from_x = at.x

# ------------------------------------------------------------------ part 1: sparrows and pigeons

func _step_p1(dt: float, hp: Vector3) -> void:
	_mgr_t -= dt
	if _mgr_t <= 0.0:
		_mgr_t = 0.3
		_manage(hp)
	for kind in 2:
		for b: Bird in _pool[kind]:
			if b.st == S_PERCH:
				_perch_step(b, dt, hp)
				_write(b)
			elif b.st == S_FLEE:
				_flee_step(b, dt)
				if b.st == S_FLEE:
					_write(b)

# Releases perches that fell out of the window and seats free birds on perches off screen ahead of (and behind) the hero.
func _manage(hp: Vector3) -> void:
	var lo := hp.x - WINDOW_BEHIND
	var hi := hp.x + WINDOW_AHEAD
	for kind in 2:
		var free := 0
		for b: Bird in _pool[kind]:
			if b.st == S_PERCH and (b.pos.x < lo - 10.0 or b.pos.x > hi + 10.0) and b.alert < 0.0:
				_hide(b)
			if b.st == S_FREE:
				free += 1
		var list: Array = _spots[kind]
		for s: Spot in list:
			if s.active:
				if s.pos.x < lo - 10.0 or s.pos.x > hi + 10.0:
					s.active = false
					s.birds.clear()
		if free == 0 or list.is_empty():
			continue
		var tries := 60 if _fresh else 25
		var seats := 60 if _fresh else 5
		while tries > 0 and seats > 0 and free > 0:
			tries -= 1
			var ahead := _fresh or _rng.randf() < 0.65
			var x := hp.x + (_rng.randf_range(-40.0, 95.0) if _fresh else (_rng.randf_range(NEAR_SKIP, WINDOW_AHEAD - 10.0) if ahead else -_rng.randf_range(NEAR_SKIP, WINDOW_BEHIND - 10.0)))
			var s: Spot = _spot_near(list, x)
			if s == null or s.active or s.cool > _time or _rng.randf() > s.w:
				continue
			var d := absf(s.pos.x - hp.x)
			if d < NEAR_SKIP and not _fresh:
				continue
			if _fresh and d < s.scare + 2.0 and s.scare > 0.0:
				continue
			free -= _seat(s)
			seats -= 1
	_fresh = false

func _spot_near(list: Array, x: float) -> Spot:
	var lo := 0
	var hi := list.size() - 1
	while lo < hi:
		var mid := (lo + hi) / 2
		if (list[mid] as Spot).pos.x < x:
			lo = mid + 1
		else:
			hi = mid
	var i := clampi(lo + _rng.randi_range(-1, 1), 0, list.size() - 1)
	return list[i]

func _take_free(kind: int) -> Bird:
	for b: Bird in _pool[kind]:
		if b.st == S_FREE:
			return b
	return null

func _seat(s: Spot) -> int:
	var seated := 0
	s.birds.clear()
	var n := s.n
	var slot := 2.0 * s.half / maxf(float(n), 1.0)
	var faced := 1.0 if _rng.randf() < 0.5 else -1.0
	for i in n:
		var b := _take_free(s.kind)
		if b == null:
			break
		var x := s.pos.x - s.half + slot * (float(i) + _rng.randf_range(0.3, 0.7))
		if n == 1:
			x = s.pos.x + _rng.randf_range(-s.half, s.half) * 0.5
		b.pos = Vector3(x, s.pos.y, s.pos.z + _rng.randf_range(-s.zr, s.zr))
		b.st = S_PERCH
		b.spot = s
		b.act = A_IDLE
		b.t = 0.0
		b.dur = _rng.randf_range(0.2, 1.4)
		b.alert = -1.0
		b.yaw = 0.0 if (faced > 0.0) == (_rng.randf() < 0.8) else PI
		b.look = 0.0
		b.look_to = 0.0
		b.pitch = 0.0
		b.bank = 0.0
		b.fold = 1.0
		b.wing = 0.0
		b.head = 0.0
		b.sc = _rng.randf_range(0.93, 1.07) * (1.5 if s.pos.x > Square.X0 - 2.0 else 1.0)      # the plaza is seen from higher up
		s.birds.append(b)
		_write(b)
		seated += 1
	s.active = seated > 0
	return seated

func _scare_spot(s: Spot, from_x: float) -> void:
	for b: Bird in s.birds:
		if b.st == S_PERCH and b.alert < 0.0:
			b.alert = _rng.randf() * 0.2
			b.from_x = from_x

func _perch_step(b: Bird, dt: float, hp: Vector3) -> void:
	var s: Spot = b.spot
	if b.alert >= 0.0:
		b.alert -= dt
		b.fold = lerpf(b.fold, 0.2, minf(dt * 14.0, 1.0))      # looks up, wings half open
		b.pitch = lerpf(b.pitch, 0.25, minf(dt * 14.0, 1.0))
		b.head = 0.0
		if b.alert < 0.0:
			_launch(b, b.from_x)
		return
	if s.scare > 0.0:
		var dx := b.pos.x - hp.x
		var dz := b.pos.z - hp.z
		var zw := 1.0 if Game.player != null and (Game.player as Player).arena else 0.35
		if dx * dx + dz * dz * zw < s.scare * s.scare:
			_scare_spot(s, hp.x)
			return
	b.t += dt
	b.look = lerpf(b.look, b.look_to, minf(dt * 8.0, 1.0))
	match b.act:
		A_IDLE:
			b.pitch = lerpf(b.pitch, 0.05 + 0.03 * sin(b.t * 1.7 + b.ph), 0.2)
			b.head = lerpf(b.head, 0.0, 0.25)
			b.fold = lerpf(b.fold, 1.0, 0.3)
			if b.t > b.dur:
				_next_act(b)
		A_PECK:
			var amp := 0.3 if s.hi else (0.72 if b.kind == K_SPARROW else 0.6)
			var rate := 10.0 if b.kind == K_SPARROW else 7.5
			var p := maxf(sin(b.t * rate + b.ph), 0.0)
			b.pitch = -amp * p
			b.head = amp * 0.7 * p
			b.fold = 1.0
			if b.t > b.dur:
				_next_act(b)
		A_HOP:
			var u := clampf(b.t / 0.24, 0.0, 1.0)
			b.pos = b.hop_from.lerp(b.hop_to, u)
			b.pos.y = b.hop_from.y + 4.0 * b.hop_h * u * (1.0 - u)
			b.fold = 0.35
			b.wing = 0.5
			b.pitch = 0.3 * sin(u * PI)
			if u >= 1.0:
				b.pos = b.hop_to
				b.pitch = 0.0
				b.wing = 0.0
				b.act = A_IDLE
				b.t = 0.0
				b.dur = _rng.randf_range(0.3, 1.0)
		A_WALK:
			b.pos.x += b.dir * 0.5 * dt
			if b.pos.x < s.pos.x - s.half or b.pos.x > s.pos.x + s.half:
				b.pos.x = clampf(b.pos.x, s.pos.x - s.half, s.pos.x + s.half)
				b.dir = -b.dir
				b.yaw = 0.0 if b.dir > 0.0 else PI
			b.head = 0.22 * sin(b.t * 9.0 + b.ph)
			b.pitch = lerpf(b.pitch, 0.02, 0.3)
			b.fold = 1.0
			if b.t > b.dur:
				_next_act(b)
		A_TURN:
			b.fold = 1.0
			if b.t > 0.25:
				b.yaw = PI - b.yaw if absf(b.yaw) < 0.1 or absf(b.yaw - PI) < 0.1 else 0.0
				b.act = A_IDLE
				b.t = 0.0
				b.dur = _rng.randf_range(0.4, 1.4)

func _next_act(b: Bird) -> void:
	var s: Spot = b.spot
	var r := _rng.randf()
	b.t = 0.0
	b.look_to = _rng.randf_range(-0.3, 0.3)
	b.ph = _rng.randf() * TAU
	if not s.hi:
		if b.kind == K_PIGEON:
			if r < 0.45:
				b.act = A_WALK
				b.dur = _rng.randf_range(0.8, 2.4)
				b.dir = 1.0 if _rng.randf() < 0.5 else -1.0
				b.yaw = 0.0 if b.dir > 0.0 else PI
			elif r < 0.85:
				b.act = A_PECK
				b.dur = _rng.randf_range(0.9, 2.0)
			else:
				b.act = A_IDLE
				b.dur = _rng.randf_range(0.5, 1.5)
		else:
			if r < 0.4:
				b.act = A_PECK
				b.dur = _rng.randf_range(0.7, 1.7)
			elif r < 0.78:
				_start_hop(b, 0.45)
			elif r < 0.88:
				b.act = A_TURN
			else:
				b.act = A_IDLE
				b.dur = _rng.randf_range(0.5, 1.5)
	else:
		if r < 0.4:
			b.act = A_IDLE
			b.dur = _rng.randf_range(0.8, 2.6)
		elif r < 0.62:
			b.act = A_TURN
		elif r < 0.82:
			_start_hop(b, 0.35 if b.kind == K_SPARROW else 0.25)
		else:
			b.act = A_PECK
			b.dur = _rng.randf_range(0.6, 1.2)

func _start_hop(b: Bird, reach: float) -> void:
	var s: Spot = b.spot
	var dx := _rng.randf_range(-reach, reach)
	if absf(dx) < 0.12:
		dx = 0.2 if dx >= 0.0 else -0.2
	var tx := clampf(b.pos.x + dx, s.pos.x - s.half, s.pos.x + s.half)
	var tz := b.pos.z
	if s.zr > 0.0:
		tz = clampf(b.pos.z + _rng.randf_range(-0.2, 0.2), s.pos.z - s.zr, s.pos.z + s.zr)
	b.act = A_HOP
	b.hop_from = b.pos
	b.hop_to = Vector3(tx, s.pos.y, tz)
	b.hop_h = 0.09 if b.kind == K_SPARROW else 0.07
	if absf(tx - b.pos.x) > 0.05:
		b.yaw = 0.0 if tx > b.pos.x else PI

func _launch(b: Bird, from_x: float) -> void:
	var away := signf(b.pos.x - from_x)
	if absf(b.pos.x - from_x) < 0.4:
		away = 1.0 if _rng.randf() < 0.5 else -1.0
	b.st = S_FLEE
	b.t = 0.0
	b.vel = Vector3(away * _rng.randf_range(2.6, 5.2) + _rng.randf_range(-0.8, 0.8), 1.2, -_rng.randf_range(2.0, 4.4))
	if b.pos.z > -3.0:      # from the pavement, a kerb or a fence: off along the street, not back into the gardens' trees (2026-11-30)
		b.vel.z = _rng.randf_range(0.2, 1.4)
	b.tvy = _rng.randf_range(3.2, 5.0)
	b.yaw = 0.0 if b.vel.x > 0.0 else PI
	b.look = 0.0
	b.fold = 0.0
	b.ph = _rng.randf() * TAU

func _flee_step(b: Bird, dt: float) -> void:
	b.t += dt
	b.vel.y = lerpf(b.vel.y, b.tvy, minf(dt * 5.0, 1.0))
	b.vel.x *= 1.0 + 0.12 * dt
	b.pos += b.vel * dt
	b.fold = 0.0
	b.head = 0.0
	b.wing = sin(b.t * 27.0 + b.ph) * 0.95
	b.pitch = atan2(b.vel.y, absf(b.vel.x) + 0.6) * 0.75
	if b.t > FLEE_TIME:
		var s: Spot = b.spot
		_hide(b)
		if s != null and s.active:
			var all_gone := true
			for o: Bird in s.birds:
				if o.st != S_FREE:
					all_gone = false
			if all_gone:
				s.active = false
				s.birds.clear()
				s.cool = _time + _rng.randf_range(50.0, 110.0)
		b.spot = null

# ------------------------------------------------------------------ part 2: starlings, swallows, finches

func _step_p2(dt: float, hp: Vector3) -> void:
	_p2_t += dt
	var rx := Part2.route_x(hp.x)
	var in_fields := (rx > 1338.0 and rx < 1558.0) or (rx > 1948.0 and rx < 2215.0) or (rx > 2420.0 and rx < 2800.0)
	var in_forest := rx > 1538.0 and rx < 1738.0
	if _flock.is_empty():
		_init_p2()
	# The flock wheels over fixed spots of the fields (route x FLOCK_AT), it never homes in on the hero: an earlier
	# version kept station ahead of him and slid in from the horizon, which read as "something is always coming".
	# The swallows that darted along the road are gone for the same reason.
	var anchor_r: float = FLOCK_AT[0]
	for ai in FLOCK_AT.size():
		var a: float = FLOCK_AT[ai]
		if absf(rx - a) < absf(rx - anchor_r) or ai == 0:
			anchor_r = a
			_fz = FLOCK_Z[ai]
			_fzr = FLOCK_ZR[ai]
	_fa = anchor_r - rx      # world offset of the flock's centre from the hero
	var show_f := in_fields
	for i in _flock.size():
		var b: Bird = _flock[i]
		if not show_f:
			if b.st != S_FREE:
				_hide(b)
			continue
		b.st = S_FLY
		var t := _p2_t
		var p0 := _flock_pos(i, t, hp)
		var p1 := _flock_pos(i, t + 0.06, hp)
		var v := (p1 - p0) / 0.06
		b.pos = p0
		b.yaw = 0.0 if v.x >= 0.0 else PI
		b.pitch = clampf(atan2(v.y, absf(v.x) + 0.5), -0.6, 0.6)
		b.bank = clampf(-v.z * 0.08, -0.5, 0.5) * (1.0 if v.x >= 0.0 else -1.0)
		var beat := 0.35 + 0.65 * _step(0.3, _fract(t * 0.21 + b.ph * 0.37))
		b.wing = sin(t * 22.0 + b.ph) * 0.8 * beat
		b.fold = 0.0
		b.head = 0.0
		b.sc = 2.0 * (0.9 + 0.2 * _fract(b.ph * 3.1))
		_write(b)
	for b: Bird in _swallows:      # retired (see above): kept hidden
		if b.st != S_FREE:
			_hide(b)
	_step_finches(dt, hp, in_forest)

func _init_p2() -> void:
	for kind in [K_STARLING, K_SWALLOW]:
		for b: Bird in _pool[kind]:
			b.ph = _rng.randf() * TAU
			b.st = S_FREE
			(_flock if kind == K_STARLING else _swallows).append(b)
	for b: Bird in _pool[K_FINCH]:
		_finches.append(b)

# One starling of the flock: an ellipse that drifts along with the hero, every bird on its own phase and radius so the flock breathes.
func _flock_pos(i: int, t: float, hp: Vector3) -> Vector3:
	var b: Bird = _flock[i]
	var w := t * 0.55
	var a := w + float(i) * 0.42 + sin(t * 0.3 + b.ph) * 0.3
	var cx := hp.x + _fa + 6.0 * sin(t * 0.09)
	var cy := 8.0 + 1.6 * sin(t * 0.17)
	var rx := 7.5 * (0.85 + 0.3 * _fract(b.ph * 1.7)) + 2.0 * sin(t * 0.4 + float(i))
	var ry := 2.4 * (0.8 + 0.4 * _fract(b.ph * 2.3))
	return Vector3(cx + rx * cos(a), cy + ry * sin(a * 1.0 + b.ph) + 0.8 * sin(t * 1.3 + float(i)), _fz + _fzr * sin(a) - float(i % 3) * 1.2 * _fzr / 5.0)

func _step_finches(dt: float, hp: Vector3, active: bool) -> void:
	if _stats and fmod(_p2_t, 2.0) < dt:
		var parts: Array = []
		for f: Bird in _finches:
			parts.append("%d@(%.0f,%.1f,%.1f)" % [f.st, f.pos.x - hp.x, f.pos.y, f.pos.z])
		print("BIRDS finches active=%s %s fa=%.0f" % [active, " ".join(parts), _fa])
	for b: Bird in _finches:
		match b.st:
			S_FREE:
				if active and _p2_t > b.gone:
					# appears off screen, then flies to a perch near the hero
					b.pos = Vector3(hp.x + (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(32.0, 40.0), _rng.randf_range(2.5, 5.0), FINCH_FRONT_Z + _rng.randf_range(-0.3, 0.3))      # in front of the trees
					b.sc = 2.7
					_finch_next(b, hp)
					b.st = S_FLY
					b.t = 0.0
			S_PERCH:
				if b.alert >= 0.0:      # startled by a shot: the finch bursts out of the tree
					b.alert -= dt
					if b.alert < 0.0:
						_launch(b, b.from_x)
						b.vel.z = _rng.randf_range(1.2, 2.6)      # out of the trees towards the path, not into the crowns behind
					continue
				b.t += dt
				b.look = lerpf(b.look, b.look_to, minf(dt * 8.0, 1.0))
				var hop := 0.0
				if _fract(b.t * 0.9 + b.ph) < 0.12:
					hop = sin(_fract(b.t * 0.9 + b.ph) / 0.12 * PI) * 0.12
				b.fold = 1.0
				b.wing = 0.0
				b.head = 0.35 * maxf(sin(b.t * 6.0 + b.ph), 0.0) if _fract(b.t * 0.3 + b.ph) < 0.4 else 0.0
				var pos := b.pos
				pos.y += hop
				var save := b.pos
				b.pos = pos
				_write(b)
				b.pos = save
				if b.t > b.dur or not active:
					_finch_next(b, hp)
					b.st = S_FLY
					b.t = 0.0
					b.fold = 0.0
			S_FLY:
				var d := _finch_leg(b) - b.pos
				var dist := (b.wp - b.pos).length()
				if dist < 0.4:
					b.pos = b.wp
					if not active:
						_hide(b)
						b.gone = _p2_t + 6.0
						continue
					b.st = S_PERCH
					b.t = 0.0
					b.dur = _rng.randf_range(1.5, 4.5)
					b.pitch = 0.0
					b.bank = 0.0
					b.look_to = _rng.randf_range(-0.3, 0.3)
					b.yaw = 0.0 if _rng.randf() < 0.5 else PI
				else:
					var v := d.normalized() * b.fspeed
					b.pos += v * dt
					b.yaw = 0.0 if v.x >= 0.0 else PI
					b.pitch = clampf(atan2(v.y, absf(v.x) + 0.3), -0.8, 0.8)
					b.bank = 0.0
					b.fold = 0.0
					b.wing = sin(_p2_t * 30.0 + b.ph) * 0.9
					b.head = 0.0
					_write(b)
			S_FLEE:
				_flee_step(b, dt)
				if b.st == S_FLEE:
					_write(b)
				else:
					b.gone = _p2_t + 14.0

# The trees' first row stands at z -9..-5 and its crowns reach out to about -4 (zone_forest.gd): a finch never flies straight from perch to
# perch through them (2026-11-30, Rich: the birds flew through the trees). It first comes out to FINCH_FRONT_Z, flies along the path in front
# of the trees and turns in to the perch (a marker pole top or a log, both in clearings) only for the last metre.
const FINCH_FRONT_Z := -1.9

func _finch_leg(b: Bird) -> Vector3:
	var dx := b.wp.x - b.pos.x
	if absf(dx) < 1.4 or b.wp.z > FINCH_FRONT_Z - 0.2:
		return b.wp      # the last stretch: straight in
	if b.pos.z < FINCH_FRONT_Z - 0.4:      # still among the trees: out to the front first, barely moving along
		return Vector3(b.pos.x + signf(dx) * 0.6, maxf(b.pos.y, 2.2), FINCH_FRONT_Z)
	return Vector3(b.wp.x, clampf(b.wp.y, 2.2, 5.5), FINCH_FRONT_Z)

# The next perch of a finch: near the hero (the forest edge, in front of the first row of trees); away off screen when the zone is left.
func _finch_next(b: Bird, hp: Vector3) -> void:
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	if not _forest_active(hp):
		b.wp = Vector3(hp.x + 60.0, _rng.randf_range(4.0, 8.0), -5.0)
		b.fspeed = 11.0
		return
	# only real perches: the tops of the marker poles (forest_details.gd) and the log covers beside the path, never an empty spot in the air
	# the perches are listed in route x; the birds fly in world x (frame B of the forest lies ~1200 m further: 2026-11-30 the finches
	# headed for the route x, never arrived and crossed the whole forest through the trees)
	var want := hp.x + side * _rng.randf_range(3.0, 20.0)
	var best := Vector3(Part2.world_x(FOREST_POLES[0]), 5.2, -5.0)
	var best_d := 1e9
	for rx: float in FOREST_POLES:
		if rx > CrowClearing.X0 and rx < CrowClearing.X1:
			continue      # Vraní paseka: crows sit on these
		var px := Part2.world_x(rx)
		var d := absf(px - want)
		if d < best_d:
			best_d = d
			best = Vector3(px, 5.2, -5.0)
	for rx: float in FOREST_LOGS:
		if rx > CrowClearing.X0 and rx < CrowClearing.X1:
			continue
		var lx := Part2.world_x(rx)
		var d := absf(lx - want) + 4.0
		if d < best_d:
			best_d = d
			best = Vector3(lx, 0.98, -2.3)
	b.wp = best + Vector3(_rng.randf_range(-0.18, 0.18), 0.0, _rng.randf_range(-0.08, 0.08))      # two finches on one pole sit side by side
	b.fspeed = _rng.randf_range(7.0, 10.0)

const FOREST_POLES := [1556.0, 1569.0, 1582.0, 1595.0, 1608.0, 1621.0, 1634.0, 1647.0, 1660.0, 1673.0, 1686.0, 1699.0, 1712.0]
const FOREST_LOGS := [1564.0, 1576.0, 1588.0, 1600.0, 1612.0, 1624.0, 1636.0, 1648.0, 1680.0, 1694.0]

func _forest_active(hp: Vector3) -> bool:
	var rx := Part2.route_x(hp.x)
	return rx > 1538.0 and rx < 1738.0
