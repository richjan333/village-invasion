class_name Animals
extends Node3D
# Animals that live at fixed spots of the world and react locally (no physics, no shadows, one tiny MultiMesh each, posed in
# shaders/animals.gdshader from INSTANCE_CUSTOM like the birds). Nothing keeps station relative to the hero and nothing slides in
# towards him: every animal stands where it was put, is only shown / simulated while the hero is within ACT_R metres, and is reset to
# its home pose when he has walked away (so a cat that ran off is back on its car roof when he returns, never popping up on screen).
#
# Part 1 (the street, from the finished scenery: red wire fences, parked cars):
#   * cats walk slowly along the top rail of a garden fence (stepping over the posts), or sit on a car roof and wash themselves;
#     when the hero comes within ~3 m or a shot is heard they jump down and run off into the garden (the roof cats cross the pavement
#     and leap over the fence first);
#   * dogs patrol the front gardens behind the fences, sit down, sniff, and bark (quietly, rarely, with the existing amb_dog_*
#     sounds) at an alien that comes near, at a hero who walks right past, or at gunfire - then sit down again.
# Part 2: hares sit in the field and bolt away from the camera in zig-zags; deer graze at the far edge of the fields, lift their heads
#   on gunfire and trot off into the trees; in the night forest a deer crosses between the trees, a squirrel runs up a trunk and an owl
#   with faintly glowing eyes turns its head to follow the hero. (Own trunks carry the squirrel and the owl: the forest's trunks are
#   merged and too far from the lane to read.)
#
# Built from Level.build() by Animals.attach(self) (deferred, like Birds). Switch off with `-- --noanimals`; `-- --animals-log` prints
# the events, `-- --animals-calm` (dev) ignores bangs and aliens. Nothing is shown in the intro void, on the square's arena or in the other part.

const ENABLED := true
const Nature = preload("res://scripts/part2/zones/nature.gd")

const ACT_R := 62.0               # animals further than this from the hero (along x) are hidden and reset
const GARDEN_Y := 0.06            # the lawns behind the fences
const PAVE_Y := 0.07
const FENCE_Z := -0.7
const RAIL_Y := 1.40              # top of the fence's top rail (the posts' caps reach 1.55)
const NOISE_K := {"cat": 0.6, "dog": 0.7, "hare": 0.85, "deer": 1.05, "squirrel": 0.5, "owl": 0.9}

enum Sp { CAT_RAIL, CAT_ROOF, DOG, HARE, DEER, DEER_X, SQUIRREL, OWL }
enum { C_WALK, C_PAUSE, C_WASH, C_LOOK, C_JUMP, C_RUNF, C_LEAP, C_RUN, C_FADE }
enum { D_SIT, D_STAND, D_WALK, D_BARK }
enum { H_SIT, H_RUN }
enum { E_GRAZE, E_ALERT, E_TROT }
enum { X_WAIT, X_WALK, X_LOOK, X_TROT, X_DONE }
enum { Q_CLING, Q_CLIMB }

# Bark onsets (s) of the amb_dog_1..3 sounds: the head jerks up on each of them.
const BARKS := [[0.0, 1.02], [0.0, 0.42, 0.96, 1.7, 2.26], [0.0, 0.48, 1.02]]

class Critter extends RefCounted:
	var sp := 0
	var part2 := false
	var mmis: Array = []            # one MultiMeshInstance3D per mesh variant (walk / sit ...)
	var cur := 0
	var home := Vector3.ZERO        # world position the animal lives at (x decides when it is simulated)
	var pos := Vector3.ZERO
	var yaw := 0.0                  # 0 faces +X, PI faces -X
	var pitch := 0.0
	var sc := 1.0
	var base_sc := 1.0
	var st := 0
	var t := 0.0
	var dur := 1.0
	var ph := 0.0                   # gait phase
	var amp := 0.0                  # gait amplitude
	var hp := 0.0                   # head pitch (+ = nose down)
	var aux := 0.0                  # tail raise / paw lift / head yaw
	var dir := 1.0
	var x0 := 0.0
	var x1 := 0.0
	var posts := PackedFloat32Array()
	var p0 := Vector3.ZERO
	var p1 := Vector3.ZERO
	var p2 := Vector3.ZERO
	var h := 0.0
	var vel := Vector3.ZERO
	var cool := 0.0
	var seed := 0.0
	var alarm := NAN                # x of a bang / threat to react to
	var active := false
	var gone := false
	var flag := false
	var zig := 1.0
	var bark := 0
	var tag := ""

var level: Level
var _built := false
var _p2_built := false
var _crit: Array = []
var _trunks: Array = []
var _mats := {}
var _meshes := {}
var _time := 0.0
var _shown := false
var _mode2 := false
var _rng := RandomNumberGenerator.new()
var _log := false
var _bang := 0.0                    # dev: --animals-bang=seconds fires a shot-sized bang at the hero every so often (use with --animals-calm)
var _bang_t := 0.0
var _calm := false                  # dev: --animals-calm ignores bangs and aliens (screenshots of the idle poses)
var _runs: Array = []               # fence runs [{x0, x1, posts}]
var _cars: Array = []               # parked cars [{x, z, roof, xc}]
var _enemies := PackedVector3Array()
var _enemy_t := 0.0
var _dog_cool := 0.0

static func attach(lvl: Level) -> void:
	if not ENABLED or "--noanimals" in OS.get_cmdline_user_args():
		return
	var a := Animals.new()
	a.name = "Animals"
	a.level = lvl
	a.set_process(false)
	lvl.add_child(a)
	a._build.call_deferred()

# ------------------------------------------------------------------ meshes (forward +X, feet at the origin)

static func _cone(m: Ambient._MB, pos: Vector3, r: float, h: float, col: Color, part := 0, pivot := Vector3.ZERO, rot := Basis()) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 5
	cm.rings = 1
	m.prim(cm, Transform3D(rot, pos), col, part, pivot)

# A leg hanging from `hip` to the ground (the hip height is its length), with an optional paw.
static func _leg(m: Ambient._MB, part: int, hip: Vector3, r: float, col: Color, paw: Color, paw_r: float) -> void:
	Ambient._cap(m, Vector3(hip.x, hip.y * 0.5, hip.z), r, hip.y, col, part, hip)
	if paw_r > 0.0:
		Ambient._ball(m, Vector3(hip.x + paw_r * 0.35, paw_r * 0.5, hip.z), paw_r, paw, part, hip, Vector3(1.35, 0.6, 1.0))

static func _cat_head(m: Ambient._MB, c: Vector3, piv: Vector3, fur: Color, belly: Color) -> void:
	Ambient._ball(m, c, 0.062, fur, 1, piv, Vector3(1.0, 0.92, 1.08))
	Ambient._ball(m, c + Vector3(0.05, -0.014, 0.0), 0.028, belly, 1, piv, Vector3(1.1, 0.8, 1.1))
	m.box(c + Vector3(0.072, -0.004, 0.0), Vector3(0.012, 0.012, 0.018), Color(0.85, 0.5, 0.52), 1, piv)           # the nose
	for s_ in [-1.0, 1.0]:
		_cone(m, c + Vector3(-0.012, 0.062, s_ * 0.042), 0.027, 0.055, fur, 1, piv, Basis(Vector3.RIGHT, s_ * 0.25))     # ears
		Ambient._ball(m, c + Vector3(0.036, 0.016, s_ * 0.036), 0.0115, Color(0.1, 0.13, 0.06), 1, piv)                # eyes

static func cat_walk(fur: Color, belly: Color, paw: Color) -> ArrayMesh:
	var m := Ambient._MB.new()
	Ambient._cap(m, Vector3(0, 0.215, 0), 0.072, 0.42, fur, 0, Vector3.ZERO, Vector3(0.95, 1.0, 0.9), Vector3(0, 0, PI / 2.0))
	Ambient._ball(m, Vector3(0.0, 0.19, 0.0), 0.075, belly, 0, Vector3.ZERO, Vector3(2.0, 0.6, 0.85))
	Ambient._ball(m, Vector3(0.17, 0.205, 0.0), 0.05, belly, 0, Vector3.ZERO, Vector3(0.8, 1.0, 0.9))
	_cat_head(m, Vector3(0.255, 0.285, 0.0), Vector3(0.2, 0.26, 0.0), fur, belly)
	_leg(m, 3, Vector3(0.12, 0.19, -0.045), 0.024, fur, paw, 0.03)
	_leg(m, 4, Vector3(0.12, 0.19, 0.045), 0.024, fur, paw, 0.03)
	for s_ in [-1.0, 1.0]:
		var part := 5 if s_ < 0.0 else 6
		var hip := Vector3(-0.15, 0.19, s_ * 0.05)
		Ambient._ball(m, Vector3(-0.15, 0.2, s_ * 0.058), 0.055, fur, part, hip)
		_leg(m, part, hip, 0.024, fur, paw, 0.03)
	Ambient._cap(m, Vector3(-0.38, 0.25, 0.0), 0.017, 0.36, fur, 2, Vector3(-0.2, 0.25, 0.0), Vector3.ONE, Vector3(0, 0, PI / 2.0))
	return m.mesh()

static func cat_sit(fur: Color, belly: Color, paw: Color) -> ArrayMesh:
	var m := Ambient._MB.new()
	Ambient._ball(m, Vector3(-0.04, 0.1, 0.0), 0.105, fur, 0, Vector3.ZERO, Vector3(1.15, 0.95, 0.92))
	Ambient._cap(m, Vector3(0.04, 0.21, 0.0), 0.075, 0.34, fur, 0, Vector3.ZERO, Vector3(1, 1, 0.9), Vector3(0, 0, -0.3))
	Ambient._ball(m, Vector3(0.085, 0.2, 0.0), 0.05, belly, 0, Vector3.ZERO, Vector3(0.8, 1.2, 0.9))
	_cat_head(m, Vector3(0.115, 0.38, 0.0), Vector3(0.07, 0.33, 0.0), fur, belly)
	Ambient._cap(m, Vector3(0.1, 0.12, 0.05), 0.024, 0.25, fur, 0, Vector3.ZERO)                              # the right foreleg (static)
	Ambient._ball(m, Vector3(0.115, 0.014, 0.05), 0.03, paw, 0, Vector3.ZERO, Vector3(1.35, 0.6, 1.0))
	var sh := Vector3(0.09, 0.26, -0.05)
	Ambient._cap(m, Vector3(0.1, 0.13, -0.05), 0.024, 0.25, fur, 8, sh)                                         # the washing paw
	Ambient._ball(m, Vector3(0.115, 0.014, -0.05), 0.03, paw, 8, sh, Vector3(1.35, 0.6, 1.0))
	for s_ in [-1.0, 1.0]:
		m.box(Vector3(0.06, 0.02, s_ * 0.085), Vector3(0.12, 0.04, 0.045), paw)
	for p in [Vector3(-0.15, 0.025, 0.09), Vector3(-0.07, 0.025, 0.15), Vector3(0.04, 0.025, 0.155), Vector3(0.13, 0.025, 0.115)]:
		Ambient._ball(m, p, 0.024, fur, 0, Vector3.ZERO, Vector3(1.3, 1.0, 1.0))
	return m.mesh()

static func _dog_head(m: Ambient._MB, c: Vector3, piv: Vector3, fur: Color, dark: Color, light: Color) -> void:
	Ambient._ball(m, c, 0.105, fur, 1, piv)
	Ambient._ball(m, c + Vector3(0.115, -0.04, 0.0), 0.062, light, 1, piv, Vector3(1.3, 0.8, 0.9))
	Ambient._ball(m, c + Vector3(0.175, -0.025, 0.0), 0.025, Color(0.05, 0.04, 0.04), 1, piv)
	m.box(c + Vector3(0.12, -0.075, 0.0), Vector3(0.1, 0.022, 0.07), dark, 8, c + Vector3(0.08, -0.06, 0.0))      # the lower jaw opens on a bark
	for s_ in [-1.0, 1.0]:
		Ambient._cap(m, c + Vector3(-0.02, 0.04, s_ * 0.085), 0.04, 0.17, dark, 1, piv, Vector3(0.7, 1.0, 1.0), Vector3(s_ * 0.4, 0, 0.25))
		m.box(c + Vector3(0.085, 0.035, s_ * 0.05), Vector3(0.02, 0.02, 0.02), Color(0.05, 0.04, 0.04), 1, piv)

static func dog_walk(fur: Color, dark: Color, light: Color, saddle: bool) -> ArrayMesh:
	var m := Ambient._MB.new()
	Ambient._cap(m, Vector3(0, 0.46, 0), 0.14, 0.62, fur, 0, Vector3.ZERO, Vector3(1.0, 1.0, 0.88), Vector3(0, 0, PI / 2.0))
	Ambient._ball(m, Vector3(0.0, 0.42, 0.0), 0.15, light, 0, Vector3.ZERO, Vector3(1.4, 0.6, 0.8))
	if saddle:
		Ambient._ball(m, Vector3(-0.02, 0.55, 0.0), 0.13, dark, 0, Vector3.ZERO, Vector3(2.1, 0.5, 0.82))
	var piv := Vector3(0.28, 0.52, 0.0)
	Ambient._cap(m, Vector3(0.34, 0.6, 0.0), 0.075, 0.26, fur, 1, piv, Vector3.ONE, Vector3(0, 0, -0.7))
	m.box(Vector3(0.33, 0.58, 0.0), Vector3(0.05, 0.05, 0.2), Color(0.8, 0.2, 0.2), 1, piv)
	_dog_head(m, Vector3(0.42, 0.67, 0.0), piv, fur, dark, light)
	for s_ in [-1.0, 1.0]:
		var pf := 3 if s_ < 0.0 else 4
		var pb := 5 if s_ < 0.0 else 6
		_leg(m, pf, Vector3(0.24, 0.34, s_ * 0.09), 0.042, fur, light, 0.05)
		var hip := Vector3(-0.26, 0.34, s_ * 0.09)
		Ambient._ball(m, Vector3(-0.25, 0.38, s_ * 0.105), 0.085, fur, pb, hip)
		_leg(m, pb, hip, 0.04, fur, light, 0.05)
	Ambient._cap(m, Vector3(-0.45, 0.64, 0.0), 0.03, 0.34, fur, 2, Vector3(-0.37, 0.55, 0.0), Vector3.ONE, Vector3(0, 0, 0.9))
	return m.mesh()

static func dog_sit(fur: Color, dark: Color, light: Color, saddle: bool) -> ArrayMesh:
	var m := Ambient._MB.new()
	Ambient._ball(m, Vector3(-0.2, 0.2, 0.0), 0.17, fur, 0, Vector3.ZERO, Vector3(1.1, 1.05, 0.95))
	Ambient._cap(m, Vector3(-0.02, 0.4, 0.0), 0.13, 0.55, fur, 0, Vector3.ZERO, Vector3(1, 1, 0.9), Vector3(0, 0, -0.45))
	Ambient._ball(m, Vector3(0.1, 0.4, 0.0), 0.1, light, 0, Vector3.ZERO, Vector3(0.8, 1.2, 0.85))
	if saddle:
		Ambient._ball(m, Vector3(-0.14, 0.4, 0.0), 0.12, dark, 0, Vector3.ZERO, Vector3(0.7, 1.5, 0.8))
	var piv := Vector3(0.14, 0.58, 0.0)
	Ambient._cap(m, Vector3(0.18, 0.66, 0.0), 0.075, 0.2, fur, 1, piv, Vector3.ONE, Vector3(0, 0, -0.35))
	m.box(Vector3(0.16, 0.62, 0.0), Vector3(0.05, 0.05, 0.2), Color(0.8, 0.2, 0.2), 1, piv)
	_dog_head(m, Vector3(0.27, 0.76, 0.0), piv, fur, dark, light)
	for s_ in [-1.0, 1.0]:
		Ambient._cap(m, Vector3(0.14, 0.225, s_ * 0.085), 0.042, 0.45, fur, 0, Vector3.ZERO)
		Ambient._ball(m, Vector3(0.165, 0.025, s_ * 0.085), 0.05, light, 0, Vector3.ZERO, Vector3(1.35, 0.6, 1.0))
		m.box(Vector3(0.0, 0.03, s_ * 0.14), Vector3(0.22, 0.06, 0.09), light)
	Ambient._cap(m, Vector3(-0.52, 0.05, 0.0), 0.028, 0.34, fur, 2, Vector3(-0.36, 0.06, 0.0), Vector3.ONE, Vector3(0, 0, PI / 2.0))
	return m.mesh()

static func hare_sit() -> ArrayMesh:
	var m := Ambient._MB.new()
	var fur := Color(0.6, 0.44, 0.27)
	var light := Color(0.9, 0.82, 0.68)
	var dark := Color(0.16, 0.12, 0.09)
	Ambient._ball(m, Vector3(0, 0.18, 0), 0.16, fur, 0, Vector3.ZERO, Vector3(1.15, 1.05, 0.88))
	Ambient._ball(m, Vector3(0.05, 0.12, 0), 0.13, light, 0, Vector3.ZERO, Vector3(1.0, 0.7, 0.8))
	for s_ in [-1.0, 1.0]:
		Ambient._ball(m, Vector3(-0.07, 0.13, s_ * 0.095), 0.1, fur)
		m.box(Vector3(0.03, 0.018, s_ * 0.095), Vector3(0.24, 0.036, 0.055), fur)
		Ambient._cap(m, Vector3(0.12, 0.1, s_ * 0.04), 0.022, 0.2, light)
		Ambient._ball(m, Vector3(0.135, 0.012, s_ * 0.04), 0.026, fur, 0, Vector3.ZERO, Vector3(1.4, 0.5, 1.0))
	var piv := Vector3(0.1, 0.27, 0.0)
	Ambient._ball(m, Vector3(0.19, 0.34, 0.0), 0.072, fur, 1, piv, Vector3(1.15, 1.0, 0.95))
	Ambient._ball(m, Vector3(0.25, 0.32, 0.0), 0.035, light, 1, piv, Vector3(1.1, 0.8, 1.0))
	Ambient._ball(m, Vector3(0.283, 0.327, 0.0), 0.014, Color(0.85, 0.5, 0.5), 1, piv)
	for s_ in [-1.0, 1.0]:
		Ambient._ball(m, Vector3(0.22, 0.358, s_ * 0.052), 0.017, dark, 1, piv)
		var ep := Vector3(0.15, 0.4, s_ * 0.03)
		Ambient._cap(m, Vector3(0.135, 0.53, s_ * 0.035), 0.026, 0.28, fur, 7, ep, Vector3(1.5, 1.0, 0.5), Vector3(s_ * 0.1, 0, 0.12))
		Ambient._cap(m, Vector3(0.14, 0.52, s_ * 0.032), 0.016, 0.2, Color(0.9, 0.62, 0.58), 7, ep, Vector3(1.3, 1.0, 0.6), Vector3(s_ * 0.1, 0, 0.12))
	Ambient._ball(m, Vector3(-0.2, 0.16, 0.0), 0.042, light)
	return m.mesh()

static func hare_run() -> ArrayMesh:
	var m := Ambient._MB.new()
	var fur := Color(0.6, 0.44, 0.27)
	var light := Color(0.9, 0.82, 0.68)
	var dark := Color(0.16, 0.12, 0.09)
	Ambient._cap(m, Vector3(0.0, 0.2, 0.0), 0.078, 0.46, fur, 0, Vector3.ZERO, Vector3(0.95, 1.0, 0.95), Vector3(0, 0, PI / 2.0))
	Ambient._ball(m, Vector3(0.02, 0.16, 0.0), 0.08, light, 0, Vector3.ZERO, Vector3(1.6, 0.6, 0.8))
	var piv := Vector3(0.2, 0.24, 0.0)
	Ambient._ball(m, Vector3(0.285, 0.265, 0.0), 0.062, fur, 1, piv, Vector3(1.2, 1.0, 0.95))
	Ambient._ball(m, Vector3(0.34, 0.25, 0.0), 0.03, light, 1, piv, Vector3(1.1, 0.8, 1.0))
	Ambient._ball(m, Vector3(0.365, 0.256, 0.0), 0.013, Color(0.85, 0.5, 0.5), 1, piv)
	for s_ in [-1.0, 1.0]:
		Ambient._ball(m, Vector3(0.3, 0.282, s_ * 0.045), 0.015, dark, 1, piv)
		var ep := Vector3(0.24, 0.31, s_ * 0.03)
		Ambient._cap(m, Vector3(0.22, 0.43, s_ * 0.035), 0.026, 0.28, fur, 7, ep, Vector3(1.5, 1.0, 0.5), Vector3(s_ * 0.1, 0, 0.1))
		var pf := 3 if s_ < 0.0 else 4
		var pb := 5 if s_ < 0.0 else 6
		_leg(m, pf, Vector3(0.15, 0.2, s_ * 0.04), 0.02, light, fur, 0.026)
		var hip := Vector3(-0.17, 0.2, s_ * 0.065)
		Ambient._ball(m, Vector3(-0.16, 0.2, s_ * 0.07), 0.085, fur, pb, hip)
		_leg(m, pb, hip, 0.03, fur, fur, 0.05)
	Ambient._ball(m, Vector3(-0.27, 0.22, 0.0), 0.04, light)
	return m.mesh()

static func deer(antlers: bool) -> ArrayMesh:
	var m := Ambient._MB.new()
	var fur := Color(0.58, 0.37, 0.2)
	var belly := Color(0.82, 0.68, 0.5)
	var dark := Color(0.16, 0.11, 0.08)
	var white := Color(0.94, 0.9, 0.82)
	Ambient._cap(m, Vector3(0, 0.74, 0), 0.2, 0.92, fur, 0, Vector3.ZERO, Vector3(0.95, 1.0, 0.82), Vector3(0, 0, PI / 2.0))
	Ambient._ball(m, Vector3(0.0, 0.62, 0.0), 0.2, belly, 0, Vector3.ZERO, Vector3(1.8, 0.5, 0.72))
	Ambient._ball(m, Vector3(-0.4, 0.75, 0.0), 0.2, fur, 0, Vector3.ZERO, Vector3(0.95, 1.0, 0.85))
	Ambient._ball(m, Vector3(-0.56, 0.74, 0.0), 0.1, white, 0, Vector3.ZERO, Vector3(0.5, 1.0, 1.0))
	Ambient._ball(m, Vector3(0.36, 0.75, 0.0), 0.19, fur, 0, Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	var piv := Vector3(0.4, 0.8, 0.0)
	Ambient._cap(m, Vector3(0.54, 0.99, 0.0), 0.085, 0.5, fur, 1, piv, Vector3(1.0, 1.0, 0.9), Vector3(0, 0, -0.67))
	Ambient._ball(m, Vector3(0.74, 1.22, 0.0), 0.09, fur, 1, piv, Vector3(1.5, 0.95, 0.9))
	Ambient._ball(m, Vector3(0.86, 1.18, 0.0), 0.06, belly, 1, piv, Vector3(1.1, 0.9, 0.9))
	Ambient._ball(m, Vector3(0.925, 1.19, 0.0), 0.03, dark, 1, piv)
	for s_ in [-1.0, 1.0]:
		Ambient._ball(m, Vector3(0.79, 1.255, s_ * 0.07), 0.015, dark, 1, piv)
		Ambient._cap(m, Vector3(0.68, 1.32, s_ * 0.1), 0.04, 0.17, fur, 1, piv, Vector3(0.6, 1.0, 1.0), Vector3(s_ * 0.8, 0, 0.3))
		if antlers:
			Ambient._cap(m, Vector3(0.64, 1.45, s_ * 0.07), 0.013, 0.34, dark, 1, piv, Vector3.ONE, Vector3(s_ * 0.3, 0, 0.35))
			Ambient._cap(m, Vector3(0.7, 1.55, s_ * 0.1), 0.011, 0.2, dark, 1, piv, Vector3.ONE, Vector3(s_ * 0.5, 0, -0.55))
			Ambient._cap(m, Vector3(0.6, 1.58, s_ * 0.11), 0.01, 0.16, dark, 1, piv, Vector3.ONE, Vector3(s_ * 0.5, 0, 0.5))
	Ambient._cap(m, Vector3(-0.6, 0.86, 0.0), 0.03, 0.15, white, 2, Vector3(-0.57, 0.92, 0.0), Vector3.ONE, Vector3(0, 0, 0.5))
	for s_ in [-1.0, 1.0]:
		var pf := 3 if s_ < 0.0 else 4
		var pb := 5 if s_ < 0.0 else 6
		var hf := Vector3(0.34, 0.66, s_ * 0.085)
		_leg(m, pf, hf, 0.034, fur, dark, 0.0)
		m.box(Vector3(0.345, 0.03, s_ * 0.085), Vector3(0.07, 0.06, 0.055), dark, pf, hf)
		var hip := Vector3(-0.4, 0.66, s_ * 0.09)
		Ambient._ball(m, Vector3(-0.4, 0.7, s_ * 0.105), 0.12, fur, pb, hip)
		_leg(m, pb, hip, 0.034, fur, dark, 0.0)
		m.box(Vector3(-0.395, 0.03, s_ * 0.09), Vector3(0.07, 0.06, 0.055), dark, pb, hip)
	return m.mesh()

static func squirrel() -> ArrayMesh:
	var m := Ambient._MB.new()
	var fur := Color(0.66, 0.32, 0.12)
	var light := Color(0.9, 0.8, 0.66)
	var tail := Color(0.74, 0.4, 0.15)
	Ambient._cap(m, Vector3(0, 0.1, 0), 0.047, 0.26, fur, 0, Vector3.ZERO, Vector3(1.0, 1.0, 0.95), Vector3(0, 0, PI / 2.0))
	Ambient._ball(m, Vector3(0.05, 0.085, 0.0), 0.04, light, 0, Vector3.ZERO, Vector3(1.4, 0.8, 0.8))
	var piv := Vector3(0.1, 0.12, 0.0)
	Ambient._ball(m, Vector3(0.145, 0.14, 0.0), 0.043, fur, 1, piv)
	Ambient._ball(m, Vector3(0.185, 0.128, 0.0), 0.02, light, 1, piv)
	Ambient._ball(m, Vector3(0.2, 0.134, 0.0), 0.009, Color(0.05, 0.04, 0.04), 1, piv)
	for s_ in [-1.0, 1.0]:
		_cone(m, Vector3(0.125, 0.195, s_ * 0.025), 0.016, 0.04, fur, 1, piv)
		Ambient._ball(m, Vector3(0.165, 0.15, s_ * 0.032), 0.011, Color(0.05, 0.04, 0.04), 1, piv)
		var pf := 3 if s_ < 0.0 else 4
		var pb := 5 if s_ < 0.0 else 6
		_leg(m, pf, Vector3(0.07, 0.085, s_ * 0.032), 0.012, fur, light, 0.014)
		var hip := Vector3(-0.07, 0.085, s_ * 0.036)
		Ambient._ball(m, Vector3(-0.07, 0.09, s_ * 0.04), 0.036, fur, pb, hip)
		_leg(m, pb, hip, 0.014, fur, fur, 0.018)
	var tp := Vector3(-0.11, 0.1, 0.0)
	Ambient._cap(m, Vector3(-0.2, 0.25, 0.0), 0.05, 0.3, tail, 2, tp, Vector3(0.9, 1.0, 1.0), Vector3(0, 0, 0.55))
	Ambient._ball(m, Vector3(-0.275, 0.4, 0.0), 0.05, tail, 2, tp, Vector3(0.9, 1.2, 1.0))
	return m.mesh()

static func owl() -> ArrayMesh:
	var m := Ambient._MB.new()
	var fur := Color(0.44, 0.34, 0.24)
	var belly := Color(0.74, 0.64, 0.5)
	var disc := Color(0.84, 0.76, 0.62)
	var dark := Color(0.26, 0.19, 0.14)
	var eye := Color(1.0, 0.78, 0.18, 0.4)      # alpha < 0.5: the eyes glow (eye_glow in the shader)
	Ambient._ball(m, Vector3(0, 0.17, 0), 0.11, fur, 0, Vector3.ZERO, Vector3(0.95, 1.25, 0.9))
	Ambient._ball(m, Vector3(0.05, 0.15, 0.0), 0.08, belly, 0, Vector3.ZERO, Vector3(0.7, 1.4, 0.95))
	for s_ in [-1.0, 1.0]:
		Ambient._ball(m, Vector3(-0.03, 0.17, s_ * 0.085), 0.08, dark, 0, Vector3.ZERO, Vector3(1.0, 1.5, 0.55))     # a folded wing
		m.box(Vector3(0.03, 0.012, s_ * 0.045), Vector3(0.07, 0.024, 0.03), Color(0.75, 0.65, 0.45))                  # the feet
	m.box(Vector3(-0.1, 0.07, 0.0), Vector3(0.1, 0.03, 0.06), dark, 0, Vector3.ZERO, Basis(Vector3.BACK, -0.4))      # the tail
	var piv := Vector3(0.0, 0.3, 0.0)
	Ambient._ball(m, Vector3(0.0, 0.36, 0.0), 0.095, fur, 1, piv, Vector3(0.95, 0.9, 1.1))
	Ambient._ball(m, Vector3(0.062, 0.36, 0.0), 0.07, disc, 1, piv, Vector3(0.4, 1.0, 1.25))
	for s_ in [-1.0, 1.0]:
		Ambient._ball(m, Vector3(0.088, 0.372, s_ * 0.04), 0.024, eye, 1, piv)
		Ambient._ball(m, Vector3(0.1, 0.372, s_ * 0.04), 0.011, Color(0.05, 0.04, 0.03), 1, piv)
		_cone(m, Vector3(-0.005, 0.445, s_ * 0.06), 0.022, 0.06, fur, 1, piv, Basis(Vector3.RIGHT, s_ * 0.3))
	_cone(m, Vector3(0.105, 0.348, 0.0), 0.014, 0.04, Color(0.9, 0.75, 0.3), 1, piv, Basis(Vector3.BACK, -PI / 2.0))
	return m.mesh()

# A tapering trunk with a few branch stubs (the squirrel's and the owl's tree); branch = [y, length, direction (+1 right, -1 left)]
static func trunk(h: float, r0: float, r1: float, col: Color, branches: Array, crown := Color(0, 0, 0, 0)) -> ArrayMesh:
	var m := Ambient._MB.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r0
	cm.top_radius = r1
	cm.height = h
	cm.radial_segments = 9
	cm.rings = 4
	m.prim(cm, Transform3D(Basis(), Vector3(0, h * 0.5, 0)), col)
	for b: Array in branches:
		var y: float = b[0]
		var ln: float = b[1]
		var d: float = b[2]
		var bm := CylinderMesh.new()
		bm.bottom_radius = 0.07
		bm.top_radius = 0.035
		bm.height = ln
		bm.radial_segments = 6
		bm.rings = 1
		m.prim(bm, Transform3D(Basis(Vector3.BACK, -d * (PI / 2.0 - 0.18)), Vector3(d * ln * 0.49, y + ln * 0.09, 0.0)), col.darkened(0.08))
	for i in 3:
		var a := float(i) * 2.1
		Ambient._ball(m, Vector3(sin(a) * r0 * 0.85, 0.12, cos(a) * r0 * 0.85), r0 * 0.55, col, 0, Vector3.ZERO, Vector3(0.8, 1.3, 0.8))
	if crown.a > 0.0:      # a bare 14 m trunk standing among crowned trees read as a pole holding the canopy up: it gets a crown of lumps like its neighbours
		for blob: Array in [[0.0, -1.2, 0.0, 2.7], [-1.8, -2.6, 0.5, 2.1], [1.9, -2.4, -0.4, 2.2], [0.4, 0.6, 0.2, 2.0], [-0.9, -0.6, -0.9, 1.9]]:
			Ambient._ball(m, Vector3(blob[0], h + blob[1], blob[2]), blob[3], crown.lightened(0.05 * (blob[1] + 3.0)), 0, Vector3.ZERO, Vector3(1.0, 0.72, 1.0))
	return m.mesh()

# ------------------------------------------------------------------ materials / critters

func _material(kind: int, gallop: float, wag: float, wag_speed: float, glow: float, outline := 0.012, base := 0.12) -> ShaderMaterial:
	var key := "%d|%.2f|%.2f|%.1f|%.1f|%.3f|%.2f" % [kind, gallop, wag, wag_speed, glow, outline, base]
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/animals.gdshader") as Shader
	var om := ShaderMaterial.new()
	om.shader = load("res://shaders/animals_outline.gdshader") as Shader
	om.set_shader_parameter("width", outline)
	for sm: ShaderMaterial in [mat, om]:
		sm.set_shader_parameter("kind", kind)
		sm.set_shader_parameter("gallop", gallop)
		sm.set_shader_parameter("wag", wag)
		sm.set_shader_parameter("wag_speed", wag_speed)
		sm.set_shader_parameter("eye_glow", glow)
		sm.set_shader_parameter("base_glow", base)
	mat.next_pass = om
	_mats[key] = mat
	return mat

func _mesh(key: String, maker: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		_meshes[key] = maker.call()
	return _meshes[key]

func _spawn(sp: int, part2: bool, home: Vector3, meshes: Array, mat: ShaderMaterial, scale := 1.0) -> Critter:
	var c := Critter.new()
	c.sp = sp
	c.part2 = part2
	c.home = home
	c.pos = home
	c.base_sc = scale
	c.sc = scale
	c.seed = _rng.randf() * TAU
	for mesh in meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = 1
		mm.custom_aabb = AABB(Vector3(-1.6, -0.5, -1.6), Vector3(3.2, 3.2, 3.2))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visible = false
		add_child(mmi)
		c.mmis.append(mmi)
	_crit.append(c)
	return c

func _use(c: Critter, i: int) -> void:
	c.cur = i
	for k in c.mmis.size():
		(c.mmis[k] as MultiMeshInstance3D).visible = c.active and not c.gone and k == i

func _write(c: Critter) -> void:
	var bs := Basis(Vector3.UP, c.yaw) * Basis(Vector3.BACK, c.pitch)
	bs = bs.scaled(Vector3.ONE * c.sc)
	var mmi: MultiMeshInstance3D = c.mmis[c.cur]
	mmi.position = c.pos
	mmi.multimesh.set_instance_transform(0, Transform3D(bs, Vector3.ZERO))
	mmi.multimesh.set_instance_custom_data(0, Color(c.ph, c.amp, c.hp, c.aux))

# ------------------------------------------------------------------ build

func _build() -> void:
	_rng.seed = 19841
	_log = "--animals-log" in OS.get_cmdline_user_args()
	_calm = "--animals-calm" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--animals-bang="):
			_bang = float(a.get_slice("=", 1))
	_scan()
	_build_p1()
	Game.noise.connect(_on_noise)
	_built = true
	set_process(true)
	if _log:
		print("ANIMALS built: %d fence runs, %d cars, %d critters (part 1)" % [_runs.size(), _cars.size(), _crit.size()])

# Fence runs and car roofs from the finished scenery, so the animals stand on what is really there.
func _scan() -> void:
	var root: Node = level
	if level._scene_root != null and is_instance_valid(level._scene_root) and level._scene_root.is_inside_tree():
		root = level._scene_root
	var pieces := PackedFloat32Array()
	for pr: Prop in root.find_children("*", "Prop", true, false):
		var gp := pr.global_position
		if gp.x < 4.0 or gp.x > Level.SQ_X0 - 12.0:
			continue
		if pr.model == "fence_wire" and absf(gp.z - FENCE_Z) < 0.25:
			pieces.append(gp.x)
		elif pr.model.begins_with("car_") and absf(pr.rotation.y) < 0.2 and absf(gp.z - 2.15) < 0.6:
			var roof := {"car_pink": [1.43, -0.40], "car_teal": [1.41, -0.20], "car_wartburg": [1.45, -0.15]}.get(pr.model, [1.36, -0.2]) as Array
			_cars.append({"x": gp.x, "z": gp.z, "roof": roof[0], "xc": roof[1]})
	var xs := Array(pieces)
	xs.sort()
	var run: Dictionary = {}
	for x: float in xs:
		if run.is_empty() or x - float(run.x1) > 2.3:
			if not run.is_empty():
				_runs.append(run)
			run = {"x0": x, "x1": x, "posts": PackedFloat32Array()}
		run.x1 = x
		for px in [x - 1.0, x + 1.0]:
			var seen := false
			for q in run.posts:
				if absf(q - px) < 0.15:
					seen = true
			if not seen:
				run.posts.append(px)
	if not run.is_empty():
		_runs.append(run)

func _run_near(x: float) -> Dictionary:
	var best: Dictionary = {}
	var bd := 1e9
	for r: Dictionary in _runs:
		var d := 0.0 if (x >= float(r.x0) - 0.9 and x <= float(r.x1) + 0.9) else minf(absf(x - float(r.x0)), absf(x - float(r.x1)))
		if d < bd:
			bd = d
			best = r
	return best

func _car_near(x: float) -> Dictionary:
	var best: Dictionary = {}
	var bd := 1e9
	for c: Dictionary in _cars:
		var d := absf(float(c.x) - x)
		if d < bd:
			bd = d
			best = c
	return best

const CATS := [
	[Color(0.82, 0.5, 0.22), Color(0.96, 0.9, 0.8), Color(0.96, 0.9, 0.8)],      # ginger
	[Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.9), Color(0.92, 0.92, 0.9)],     # black and white
	[Color(0.5, 0.5, 0.55), Color(0.86, 0.85, 0.82), Color(0.7, 0.7, 0.72)],     # grey
]
const DOGS := [
	[Color(0.62, 0.42, 0.22), Color(0.22, 0.14, 0.09), Color(0.88, 0.76, 0.58), true, 1.0],
	[Color(0.16, 0.14, 0.14), Color(0.1, 0.09, 0.09), Color(0.72, 0.5, 0.3), false, 1.05],
	[Color(0.8, 0.72, 0.58), Color(0.45, 0.3, 0.2), Color(0.95, 0.92, 0.85), false, 0.8],
	[Color(0.55, 0.36, 0.2), Color(0.2, 0.13, 0.08), Color(0.9, 0.8, 0.62), true, 0.9],
	[Color(0.58, 0.56, 0.52), Color(0.25, 0.22, 0.2), Color(0.92, 0.9, 0.84), false, 0.95],
]

func _cat_meshes(i: int) -> Array:
	var cc: Array = CATS[i % CATS.size()]
	return [_mesh("cw%d" % (i % CATS.size()), func(): return cat_walk(cc[0], cc[1], cc[2])),
		_mesh("cs%d" % (i % CATS.size()), func(): return cat_sit(cc[0], cc[1], cc[2]))]

func _build_p1() -> void:
	var cat_mat := _material(0, 0.0, 0.2, 2.4, 0.0, 0.011)
	var csit_mat := _material(2, 0.0, 0.0, 1.0, 0.0, 0.011)
	var dog_mat := _material(0, 0.0, 0.5, 9.0, 0.0, 0.013)
	var n := 0
	# walkers on a fence's top rail
	for tx in [26.0, 123.0, 220.0]:
		var run := _run_near(tx)
		if run.is_empty():
			continue
		var c := _spawn(Sp.CAT_RAIL, false, Vector3(clampf(tx, float(run.x0), float(run.x1)), RAIL_Y, FENCE_Z), [_cat_meshes(n)[0]], cat_mat, 1.5)
		c.x0 = float(run.x0) - 0.4
		c.x1 = float(run.x1) + 0.4
		c.posts = run.posts
		c.dir = 1.0 if n % 2 == 0 else -1.0
		n += 1
	# washing on a car roof (the fence behind the car is the way into the garden)
	for tx in [52.0, 150.9, 233.7]:
		var car := _car_near(tx)
		var run := _run_near(tx)
		if car.is_empty() or run.is_empty() or absf(float(car.x) - tx) > 3.0:
			continue
		var ms := _cat_meshes(n)
		var c := _spawn(Sp.CAT_ROOF, false, Vector3(float(car.x) + float(car.xc), float(car.roof), float(car.z)), ms, cat_mat, 1.5)
		(c.mmis[1] as MultiMeshInstance3D).material_override = csit_mat      # the sitting mesh poses its washing paw
		c.x0 = float(run.x0) - 0.4
		c.x1 = float(run.x1) + 0.4
		c.dir = 1.0 if n % 2 == 0 else -1.0
		n += 1
	# dogs in the front gardens
	var di := 0
	for tx in [66.0, 138.0, 180.0, 262.0, 302.0]:
		var run := _run_near(tx)
		if run.is_empty():
			continue
		var key := di % DOGS.size()
		var d: Array = DOGS[key]
		var ms := [_mesh("dw%d" % key, func(): return dog_walk(d[0], d[1], d[2], d[3])), _mesh("ds%d" % key, func(): return dog_sit(d[0], d[1], d[2], d[3]))]
		var c := _spawn(Sp.DOG, false, Vector3(clampf(tx, float(run.x0) + 1.0, float(run.x1) - 1.0), GARDEN_Y, -1.55), ms, dog_mat, float(d[4]) * 1.15)
		c.x0 = float(run.x0) + 0.2
		c.x1 = float(run.x1) - 0.2
		c.dir = 1.0 if di % 2 == 0 else -1.0
		di += 1

func _build_p2() -> void:
	_p2_built = true
	var hare_mat := _material(1, 1.0, 0.0, 1.0, 0.0, 0.011)
	var deer_mat := _material(0, 0.0, 0.12, 5.0, 0.0, 0.03)
	var night_deer_mat := _material(0, 0.0, 0.12, 5.0, 0.0, 0.02, 0.3)
	var sq_mat := _material(0, 0.0, 0.35, 4.0, 0.0, 0.008, 0.3)
	var owl_mat := _material(3, 0.0, 0.0, 1.0, 1.1, 0.01, 0.3)
	var hm := [_mesh("hs", func(): return hare_sit()), _mesh("hr", func(): return hare_run())]
	# hares in the field, just behind the lane (route x, z)
	for hs in [[1370.0, -10.5], [1392.0, -9.5], [1500.0, -10.0], [1527.0, -11.0]]:
		var c := _spawn(Sp.HARE, true, Vector3(Part2.world_x(hs[0]), _ground(hs[0], hs[1], true), hs[1]), hm, hare_mat, 1.6)
		c.yaw = 0.0 if int(hs[0]) % 2 == 0 else PI
	# deer at the far edge of the fields: a buck with a fawn each side of the junction
	var dm := [_mesh("de1", func(): return deer(true)), _mesh("de0", func(): return deer(false))]
	for dd in [[1372.0, -26.5, true], [1376.0, -27.8, false], [1519.0, -27.0, true], [1523.2, -28.4, false]]:
		var buck: bool = dd[2]
		var c := _spawn(Sp.DEER, true, Vector3(Part2.world_x(dd[0]), _ground(dd[0], dd[1], true), dd[1]), [dm[0] if buck else dm[1]], deer_mat, 1.5 if buck else 1.0)
		c.yaw = 0.0 if buck else 0.4
		c.tag = "buck" if buck else "fawn"
	# part 3 (the morning after): hares on the field road and by the airfield, a doe with a fawn at the far edge, a squirrel in the dawn forest
	for hs in [[1996.0, -9.8], [2061.0, -10.6], [2138.0, -9.6], [2452.0, -10.2], [2547.0, -10.8]]:
		var c := _spawn(Sp.HARE, true, Vector3(Part2.world_x(hs[0]), _ground(hs[0], hs[1], true), hs[1]), hm, hare_mat, 1.6)
		c.yaw = 0.0 if int(hs[0]) % 2 == 0 else PI
	for dd in [[2100.0, -26.0, true], [2104.2, -27.4, false], [2492.0, -27.0, false], [2495.5, -28.0, false]]:
		var buck: bool = dd[2]
		var c := _spawn(Sp.DEER, true, Vector3(Part2.world_x(dd[0]), _ground(dd[0], dd[1], true), dd[1]), [dm[0] if buck else dm[1]], deer_mat, 1.5 if buck else 1.0)
		c.yaw = 0.0 if buck else 0.4
		c.tag = "buck" if buck else "fawn"
	_trunk_prop(2336.0, -5.2, 14.0, 0.3, 0.16, [[6.4, 1.1, 1.0], [8.4, 0.9, -1.0]], Color(0.035, 0.09, 0.03))
	_spawn(Sp.SQUIRREL, true, Vector3(Part2.world_x(2336.0) - 0.31, _ground(2336.0, -5.2, false) + 0.9, -5.2), [_mesh("sq", func(): return squirrel())], _material(0, 0.0, 0.35, 4.0, 0.0, 0.008), 1.7)
	# the night forest: a deer crossing between the trees, a squirrel's tree, an owl's tree
	var cross := _spawn(Sp.DEER_X, true, Vector3(Part2.world_x(1627.0), 0.0, -5.0), [dm[0]], night_deer_mat, 1.1)
	cross.p0 = Vector3(Part2.world_x(1612.0), 0.0, -5.4)
	cross.p1 = Vector3(Part2.world_x(1642.0), 0.0, -4.7)
	_trunk_prop(1618.0, -5.4, 14.0, 0.3, 0.16, [[6.4, 1.1, 1.0], [8.4, 0.9, -1.0]], Color(0.01, 0.035, 0.03))
	var sq_x := Part2.world_x(1618.0)
	_spawn(Sp.SQUIRREL, true, Vector3(sq_x - 0.31, _ground(1618.0, -5.4, false) + 0.9, -5.4), [_mesh("sq", func(): return squirrel())], sq_mat, 1.7)
	var ox := 1640.0
	_trunk_prop(ox, -5.9, 14.0, 0.34, 0.16, [[3.3, 2.0, 1.0], [5.6, 1.2, -1.0]], Color(0.01, 0.035, 0.03))
	var oy := _ground(ox, -5.9, false) + 3.3 + 1.2 * tan(0.18) + 0.05
	var owl_c := _spawn(Sp.OWL, true, Vector3(Part2.world_x(ox) + 1.2, oy, -5.9), [_mesh("ow", func(): return owl())], owl_mat, 1.7)
	owl_c.yaw = -PI / 2.0
	if _log:
		print("ANIMALS part 2 built: %d critters" % _crit.size())

func _trunk_prop(rx: float, z: float, h: float, r0: float, r1: float, branches: Array, crown := Color(0, 0, 0, 0)) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = trunk(h, r0, r1, Color(0.09, 0.06, 0.04), branches, crown)      # vertex colours are linear in this shader: these values read as dark brown bark
	mi.material_override = _material(9, 0.0, 0.0, 1.0, 0.0, 0.02, 0.05)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(Part2.world_x(rx), _ground(rx, z, false), z)
	mi.visible = false
	add_child(mi)
	_trunks.append(mi)

# Terrain height of part 2 at route x (the same noise + ridge the zone's terrain mesh was built from).
func _ground(rx: float, z: float, in_fields: bool) -> float:
	var r0: float = Nature.ridge
	var f0: float = Nature.ridge_far
	Nature.ridge = 2.2 if in_fields else 1.6
	Nature.ridge_far = 47.0 if in_fields else 34.0
	var forest3 := rx >= Part2.P3_FOREST_X0 and rx < 2420.0      # the part-3 forest is longer and hilly: route x -> its physical x, with the hills on
	Nature.forest3 = forest3
	var h: float = Nature.height(Part2.phys_x(rx) if forest3 else rx, z, 0.85 if in_fields else 1.0) - 0.02
	Nature.forest3 = false
	Nature.ridge = r0
	Nature.ridge_far = f0
	return h

# ------------------------------------------------------------------ frame loop

func _process(delta: float) -> void:
	var hero := Game.player as Node3D
	if not _built or hero == null or not is_instance_valid(hero) or Game.state == Game.State.INTRO or (hero is Player and (hero as Player).arena):
		if _shown:
			_hide_all()
		return
	delta = minf(delta, 0.1)
	var hp := hero.global_position
	var mode2 := Game.part2
	if mode2 and not _p2_built:
		_build_p2()
	if mode2 != _mode2:
		_hide_all()
		_mode2 = mode2
	_shown = true
	_time += delta
	_dog_cool -= delta
	if _bang > 0.0 and _time - _bang_t > _bang:
		_bang_t = _time
		_on_noise(hp, 32.0, true)
	_enemy_t -= delta
	if _enemy_t <= 0.0:
		_enemy_t = 0.5
		_refresh_enemies()
	for mi: MeshInstance3D in _trunks:
		mi.visible = mode2 and absf(mi.position.x - hp.x) < ACT_R + 20.0
	for c: Critter in _crit:
		if c.part2 != mode2:
			continue
		if absf(c.home.x - hp.x) > ACT_R:
			if c.active:
				_deactivate(c)
			continue
		if not c.active:
			_activate(c)
		if c.gone and c.sp == Sp.DEER_X and c.st == X_WAIT:
			_cross_wait(c, hp)
		if c.gone:
			continue
		_step(c, delta, hp)
		_write(c)

func _hide_all() -> void:
	for c: Critter in _crit:
		if c.active:
			_deactivate(c)
	for mi: MeshInstance3D in _trunks:
		mi.visible = false
	_shown = false

func _deactivate(c: Critter) -> void:
	c.active = false
	c.gone = false
	_use(c, c.cur)

# (Re)starts an animal at its home pose: runs when the hero comes within ACT_R, i.e. while it is still far off screen.
func _activate(c: Critter) -> void:
	c.active = true
	c.gone = false
	c.alarm = NAN
	c.pos = c.home
	c.sc = c.base_sc
	c.t = 0.0
	c.ph = 0.0
	c.amp = 0.0
	c.hp = 0.0
	c.aux = 0.0
	c.pitch = 0.0
	c.cool = 0.0
	c.flag = false
	match c.sp:
		Sp.CAT_RAIL:
			c.st = C_WALK
			c.dur = _rng.randf_range(4.0, 8.0)
			c.yaw = 0.0 if c.dir > 0.0 else PI
			_use(c, 0)
		Sp.CAT_ROOF:
			c.st = C_WASH
			c.dur = _rng.randf_range(2.0, 6.0)
			c.yaw = 0.0 if c.dir > 0.0 else PI
			_use(c, 1)
		Sp.DOG:
			c.st = D_SIT
			c.dur = _rng.randf_range(2.0, 8.0)
			c.yaw = 0.0 if c.dir > 0.0 else PI
			_use(c, 1)
		Sp.HARE:
			c.st = H_SIT
			_use(c, 0)
		Sp.DEER:
			c.st = E_GRAZE
			c.dur = _rng.randf_range(3.0, 9.0)
			c.hp = 1.9
			_use(c, 0)
		Sp.DEER_X:
			c.st = X_WAIT
			c.gone = true
			_use(c, 0)
		Sp.SQUIRREL:
			c.st = Q_CLING
			c.pitch = PI / 2.0
			c.yaw = 0.0
			_use(c, 0)
		Sp.OWL:
			c.st = 0
			c.dur = _rng.randf_range(6.0, 12.0)
			c.p1 = c.home
			_use(c, 0)
	if not c.gone:
		_write(c)

func _finish(c: Critter) -> void:
	c.gone = true
	_use(c, c.cur)
	if _log:
		print("ANIMALS %s at x=%.0f is gone" % [Sp.keys()[c.sp], c.home.x])

# ------------------------------------------------------------------ events

func _on_noise(at: Vector3, radius: float, force := false) -> void:
	if not _built or not _shown or (_calm and not force):
		return
	for c: Critter in _crit:
		if not c.active or c.gone:
			continue
		var k: float = NOISE_K[_species_key(c)]
		var dx := c.pos.x - at.x
		var dz := (c.pos.z - at.z) * 0.5
		if dx * dx + dz * dz < radius * radius * k * k:
			c.alarm = at.x
			if _log:
				print("ANIMALS noise at x=%.1f alarms %s at x=%.1f" % [at.x, Sp.keys()[c.sp], c.pos.x])

func _species_key(c: Critter) -> String:
	match c.sp:
		Sp.CAT_RAIL, Sp.CAT_ROOF:
			return "cat"
		Sp.DOG:
			return "dog"
		Sp.HARE:
			return "hare"
		Sp.DEER, Sp.DEER_X:
			return "deer"
		Sp.SQUIRREL:
			return "squirrel"
	return "owl"

func _refresh_enemies() -> void:
	_enemies.clear()
	if _calm:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		var n3 := e as Node3D
		if n3 != null and is_instance_valid(n3) and n3.visible and n3.global_position.y < 5.0:
			_enemies.append(n3.global_position)

# x of the nearest alien within `r` metres (along x, and not far in depth) of `p`; NAN when there is none
func _enemy_near(p: Vector3, r: float) -> float:
	var best := NAN
	var bd := r
	for e in _enemies:
		var d := absf(e.x - p.x)
		if d < bd and absf(e.z - p.z) < 12.0:
			bd = d
			best = e.x
	return best

func _near(c: Critter, hp: Vector3) -> float:
	var dx := c.pos.x - hp.x
	var dz := (c.pos.z - hp.z) * 0.4
	return sqrt(dx * dx + dz * dz)

func _turn(c: Critter, target: float, dt: float, rate := 7.0) -> void:
	c.yaw = lerp_angle(c.yaw, target, 1.0 - exp(-rate * dt))

func _step(c: Critter, dt: float, hp: Vector3) -> void:
	match c.sp:
		Sp.CAT_RAIL, Sp.CAT_ROOF:
			_step_cat(c, dt, hp)
		Sp.DOG:
			_step_dog(c, dt, hp)
		Sp.HARE:
			_step_hare(c, dt, hp)
		Sp.DEER:
			_step_deer(c, dt, hp)
		Sp.DEER_X:
			_step_cross(c, dt)
		Sp.SQUIRREL:
			_step_squirrel(c, dt, hp)
		Sp.OWL:
			_step_owl(c, dt, hp)

# ------------------------------------------------------------------ cats

func _step_cat(c: Critter, dt: float, hp: Vector3) -> void:
	var rail := c.sp == Sp.CAT_RAIL
	if c.st <= C_LOOK and (_near(c, hp) < 3.0 or not is_nan(c.alarm)):
		_cat_flee(c, hp.x if is_nan(c.alarm) else c.alarm)
		c.alarm = NAN
		return
	c.alarm = NAN
	c.t += dt
	match c.st:
		C_WALK:
			c.pos.x += c.dir * 0.34 * dt
			if c.pos.x > c.x1 or c.pos.x < c.x0:
				c.pos.x = clampf(c.pos.x, c.x0, c.x1)
				c.dir = -c.dir
			_turn(c, 0.0 if c.dir > 0.0 else PI, dt, 4.0)
			var hop := 0.0
			for px in c.posts:
				var d := absf(c.pos.x - px)
				if d < 0.22:
					hop = maxf(hop, 0.17 * (1.0 - d * d / 0.0484))      # steps over a fence post
			c.pos.y = RAIL_Y + hop
			c.ph += dt * 5.0
			c.amp = lerpf(c.amp, 0.45, 0.2)
			c.hp = lerpf(c.hp, 0.12, 0.1)
			c.aux = lerpf(c.aux, -0.9, 0.05)
			if c.t > c.dur:
				c.st = C_PAUSE
				c.t = 0.0
				c.dur = _rng.randf_range(2.0, 4.5)
		C_PAUSE:
			c.amp = lerpf(c.amp, 0.0, 0.2)
			c.hp = 0.1 * sin(c.t * 1.3 + c.seed)
			c.aux = -0.3 + 0.3 * sin(c.t * 1.7)
			if c.t > c.dur:
				c.st = C_WALK
				c.t = 0.0
				c.dur = _rng.randf_range(4.0, 9.0)
				if _rng.randf() < 0.4:
					c.dir = -c.dir
		C_WASH:
			c.hp = 0.5 + 0.3 * sin(c.t * 8.0)
			c.aux = 1.75 + 0.15 * sin(c.t * 8.0 + 1.0)
			if c.t > c.dur:
				c.st = C_LOOK
				c.t = 0.0
				c.dur = _rng.randf_range(2.0, 4.0)
		C_LOOK:
			c.hp = lerpf(c.hp, -0.05 + 0.08 * sin(c.t * 0.9 + c.seed), 0.1)
			c.aux = lerpf(c.aux, 0.0, 0.12)
			if c.t > c.dur:
				c.st = C_WASH
				c.t = 0.0
				c.dur = _rng.randf_range(5.0, 10.0)
		C_JUMP:
			var u := clampf(c.t / c.dur, 0.0, 1.0)
			c.pos = c.p0.lerp(c.p1, u)
			c.pos.y += 4.0 * c.h * u * (1.0 - u)
			c.pitch = lerpf(0.5, -0.55, u)
			c.ph += dt * 13.0
			c.amp = 0.8
			c.hp = -0.15
			c.aux = -0.5
			_turn(c, 0.0 if c.dir > 0.0 else PI, dt, 14.0)
			if u >= 1.0:
				c.pos = c.p1
				c.pitch = 0.0
				c.t = 0.0
				c.st = C_RUN if rail else C_RUNF
		C_RUNF:
			# along the pavement to the fence, then over it
			var goal := Vector3(c.p2.x, PAVE_Y, -0.45)
			var to := goal - c.pos
			var step := 5.2 * dt
			if to.length() <= step:
				c.pos = goal
				c.st = C_LEAP
				c.t = 0.0
				c.dur = 0.8
				c.h = 1.65
				c.p0 = goal
				c.p1 = Vector3(c.p2.x + c.dir * 0.9, GARDEN_Y, -1.9)
			else:
				c.pos += to.normalized() * step
				c.pos.y = PAVE_Y
				c.yaw = atan2(-to.z, to.x)
			c.ph += dt * 24.0
			c.amp = 0.85
			c.hp = -0.1
		C_LEAP:
			var u := clampf(c.t / c.dur, 0.0, 1.0)
			c.pos = c.p0.lerp(c.p1, u)
			c.pos.y += 4.0 * c.h * u * (1.0 - u)
			c.pitch = lerpf(0.9, -0.9, u)
			c.ph += dt * 12.0
			c.amp = 0.8
			_turn(c, 0.0 if c.dir > 0.0 else PI, dt, 14.0)
			if u >= 1.0:
				c.pos = c.p1
				c.pitch = 0.0
				c.st = C_RUN
				c.t = 0.0
		C_RUN:
			c.pos.x += c.dir * 5.4 * dt
			c.pos.z = maxf(c.pos.z - 0.65 * dt, -3.4)
			c.pos.y = GARDEN_Y
			c.pitch = lerpf(c.pitch, 0.0, 0.2)
			c.ph += dt * 24.0
			c.amp = 0.85
			c.hp = -0.05
			_turn(c, 0.0 if c.dir > 0.0 else PI, dt, 14.0)
			if c.t > 2.1:
				c.st = C_FADE
				c.t = 0.0
		C_FADE:
			c.pos.x += c.dir * 5.0 * dt
			c.ph += dt * 24.0
			c.sc = c.base_sc * clampf(1.0 - c.t / 0.35, 0.0, 1.0)
			if c.t > 0.35:
				_finish(c)

func _cat_flee(c: Critter, from_x: float) -> void:
	var away := signf(c.pos.x - from_x)
	if absf(c.pos.x - from_x) < 0.5:
		away = c.dir
	c.dir = away
	_use(c, 0)
	c.t = 0.0
	c.st = C_JUMP
	c.p0 = c.pos
	if c.sp == Sp.CAT_RAIL:
		c.p1 = Vector3(clampf(c.pos.x + away * 1.3, c.x0 - 1.0, c.x1 + 1.0), GARDEN_Y, -1.9)
		c.dur = 0.6
		c.h = 0.55
	else:
		c.p1 = Vector3(c.pos.x + away * 1.1, PAVE_Y, 0.85)
		c.dur = 0.55
		c.h = 0.45
		c.p2 = Vector3(clampf(c.pos.x + away * 3.0, c.x0 + 0.6, c.x1 - 0.6), 0.0, 0.0)
	if _log:
		print("ANIMALS cat flees at x=%.1f (from %.1f)" % [c.pos.x, from_x])

# ------------------------------------------------------------------ dogs

func _step_dog(c: Critter, dt: float, hp: Vector3) -> void:
	c.t += dt
	c.cool -= dt
	if c.st != D_BARK and c.cool <= 0.0 and _dog_cool <= 0.0:
		var at := c.alarm
		if is_nan(at) and absf(hp.x - c.pos.x) < 5.0:
			at = hp.x
		if is_nan(at):
			at = _enemy_near(c.pos, 13.0)
		if not is_nan(at):
			_dog_bark(c, at)
	c.alarm = NAN
	match c.st:
		D_SIT:
			c.amp = 0.0
			c.hp = 0.06 + 0.05 * sin(c.t * 0.8 + c.seed)
			c.aux = 0.0
			if c.t > c.dur:
				c.st = D_STAND
				c.t = 0.0
				c.dur = _rng.randf_range(1.5, 3.0)
				_use(c, 0)
		D_STAND:
			c.amp = lerpf(c.amp, 0.0, 0.2)
			c.hp = 0.3 * maxf(sin(c.t * 2.0 + c.seed), 0.0)
			c.aux = 0.0
			if c.t > c.dur:
				c.t = 0.0
				if _rng.randf() < 0.65:
					c.st = D_WALK
					c.dur = _rng.randf_range(3.0, 7.0)
					if _rng.randf() < 0.5:
						c.dir = -c.dir
				else:
					c.st = D_SIT
					c.dur = _rng.randf_range(6.0, 14.0)
					_use(c, 1)
		D_WALK:
			c.pos.x += c.dir * 0.9 * dt
			if c.pos.x > c.x1 or c.pos.x < c.x0:
				c.pos.x = clampf(c.pos.x, c.x0, c.x1)
				c.dir = -c.dir
			_turn(c, 0.0 if c.dir > 0.0 else PI, dt, 5.0)
			c.ph += dt * 7.0
			c.amp = lerpf(c.amp, 0.5, 0.2)
			c.hp = 0.2 + 0.1 * sin(c.t * 3.0)
			c.aux = -0.15
			if c.t > c.dur:
				c.st = D_STAND
				c.t = 0.0
				c.dur = _rng.randf_range(1.5, 3.0)
		D_BARK:
			var on: Array = BARKS[c.bark]
			var pulse := 0.0
			for o: float in on:
				pulse = maxf(pulse, exp(-pow((c.t - 0.06 - o) / 0.1, 2.0)))
			_turn(c, 0.0 if c.dir > 0.0 else PI, dt, 12.0)
			c.amp = lerpf(c.amp, 0.0, 0.3)
			c.hp = -0.16 - 0.2 * pulse
			c.pitch = 0.06 * pulse
			c.aux = -0.45
			if c.t > float(on[on.size() - 1]) + 0.9:
				c.pitch = 0.0
				c.st = D_SIT
				c.t = 0.0
				c.dur = _rng.randf_range(8.0, 14.0)
				_use(c, 1)

func _dog_bark(c: Critter, at_x: float) -> void:
	c.st = D_BARK
	c.t = 0.0
	c.bark = _rng.randi() % BARKS.size()
	c.cool = _rng.randf_range(28.0, 50.0)
	_dog_cool = 12.0
	c.dir = 1.0 if at_x > c.pos.x else -1.0
	_use(c, 0)
	Sfx.play_at("amb_dog_%d" % (c.bark + 1), c.pos.x, -14.0, _rng.randf_range(0.92, 1.08))
	if _log:
		print("ANIMALS dog barks at x=%.1f (target %.1f)" % [c.pos.x, at_x])

# ------------------------------------------------------------------ hares

func _step_hare(c: Critter, dt: float, hp: Vector3) -> void:
	if c.st == H_SIT:
		c.t += dt
		c.amp = 0.0
		c.hp = 0.05 * sin(c.t * 9.0 + c.seed)
		var from := c.alarm
		if is_nan(from) and _near(c, hp) < 7.5:
			from = hp.x
		if is_nan(from):
			from = _enemy_near(c.pos, 7.0)
		c.alarm = NAN
		if not is_nan(from):
			c.st = H_RUN
			c.t = 0.0
			c.dur = 0.0
			c.zig = 1.0 if _rng.randf() < 0.5 else -1.0
			c.dir = signf(c.pos.x - from)
			if absf(c.pos.x - from) < 0.4:
				c.dir = 1.0 if _rng.randf() < 0.5 else -1.0
			_use(c, 1)
			if _log:
				print("ANIMALS hare bolts at x=%.1f" % c.pos.x)
		return
	c.alarm = NAN
	c.t += dt
	c.dur -= dt
	if c.dur <= 0.0:
		c.dur = _rng.randf_range(0.4, 0.8)
		c.zig = -c.zig
	var d := Vector2(c.dir * 0.3 + 0.8 * c.zig, -1.0).normalized()
	c.vel = Vector3(d.x, 0.0, d.y) * 7.2
	c.pos.x += c.vel.x * dt
	c.pos.z += c.vel.z * dt
	c.ph += dt * 17.0
	c.amp = 1.0
	c.pos.y = _ground(Part2.route_x(c.pos.x), c.pos.z, true) + 0.2 * pow(maxf(sin(c.ph), 0.0), 0.8)
	c.pitch = 0.28 * cos(c.ph)
	c.hp = 0.0
	_turn(c, atan2(-c.vel.z, c.vel.x), dt, 12.0)
	if c.pos.z < -30.0 or c.t > 5.5:
		_finish(c)

# ------------------------------------------------------------------ deer

func _step_deer(c: Critter, dt: float, hp: Vector3) -> void:
	c.t += dt
	match c.st:
		E_GRAZE:
			var up := c.t > c.dur and c.t < c.dur + 2.0
			if c.t >= c.dur + 2.0:
				c.t = 0.0
				c.dur = _rng.randf_range(5.0, 11.0)
			if c.tag == "buck" and absf(hp.x - c.pos.x) < 10.0 and c.t < c.dur:
				c.t = c.dur + 0.01                  # the buck lifts his head as the hero passes
			var tgt := -0.05 if up else 1.9 + 0.05 * sin(c.t * 5.0)
			c.hp = lerpf(c.hp, tgt, 1.0 - exp(-2.5 * dt))
			c.amp = 0.0
			c.aux = 0.0
			if not is_nan(c.alarm):
				c.vel.x = signf(c.pos.x - c.alarm)
				c.st = E_ALERT
				c.t = 0.0 if c.tag == "buck" else -0.25
				c.alarm = NAN
				if _log:
					print("ANIMALS deer alert at x=%.1f" % c.pos.x)
		E_ALERT:
			c.hp = lerpf(c.hp, -0.12, 1.0 - exp(-9.0 * dt))
			c.aux = -0.6
			if c.t > 0.9:
				c.st = E_TROT
				c.t = 0.0
				if c.vel.x == 0.0:
					c.vel.x = 1.0
		E_TROT:
			var d := Vector2(c.vel.x * 0.5, -1.0).normalized()
			c.pos.x += d.x * 3.3 * dt
			c.pos.z += d.y * 3.3 * dt
			c.pos.y = _ground(Part2.route_x(c.pos.x), c.pos.z, true) + 0.03 * absf(sin(c.ph))
			c.ph += dt * 10.0
			c.amp = lerpf(c.amp, 0.55, 0.2)
			c.hp = lerpf(c.hp, 0.0, 0.2)
			c.aux = -0.8
			_turn(c, atan2(-d.y, d.x), dt, 6.0)
			c.sc = c.base_sc * clampf((c.pos.z + 39.0) / 3.0, 0.0, 1.0)      # lost among the trees of the far edge
			if c.sc <= c.base_sc * 0.03 or c.t > 9.0:
				_finish(c)

# The crossing deer waits hidden until the hero is on his way; then it appears at its start and walks across.
func _cross_wait(c: Critter, hp: Vector3) -> void:
	if hp.x > c.p0.x - 34.0 and hp.x < c.p1.x - 4.0 and not c.flag:
		c.gone = false
		c.pos = c.p0
		c.st = X_WALK
		c.t = 0.0
		c.amp = 0.0
		c.hp = 0.3
		c.sc = c.base_sc
		c.yaw = atan2(-(c.p1.z - c.p0.z), c.p1.x - c.p0.x)
		_use(c, 0)
		if _log:
			print("ANIMALS the forest deer starts across")

func _step_cross(c: Critter, dt: float) -> void:
	c.t += dt
	if _log and fmod(c.t, 2.0) < dt:
		print("ANIMALS cross deer st=%d at %s sc=%.2f" % [c.st, c.pos, c.sc])
	match c.st:
		X_WALK:
			var to := Vector2(c.p1.x - c.pos.x, c.p1.z - c.pos.z)
			var dd := to.normalized()
			c.pos.x += dd.x * 1.4 * dt
			c.pos.z += dd.y * 1.4 * dt
			c.ph += dt * 6.0
			c.amp = lerpf(c.amp, 0.42, 0.2)
			c.hp = lerpf(c.hp, 0.3 + 0.1 * sin(c.t * 1.5), 0.1)
			c.aux = 0.0
			_turn(c, atan2(-dd.y, dd.x), dt, 5.0)
			if not c.flag and c.pos.x > (c.p0.x + c.p1.x) * 0.5:
				c.flag = true                    # (also marks the crossing as done for this visit)
				c.st = X_LOOK
				c.t = 0.0
			elif to.length() < 0.4:
				_finish(c)
				return
		X_LOOK:
			c.amp = lerpf(c.amp, 0.0, 0.2)
			c.hp = lerpf(c.hp, -0.1, 0.12)
			_turn(c, -1.1, dt, 3.0)              # glances towards the camera, then walks on
			if c.t > 3.0:
				c.st = X_WALK
				c.t = 0.0
		X_TROT:
			c.pos.x += 1.4 * dt
			c.pos.z -= 3.0 * dt
			c.ph += dt * 10.0
			c.amp = lerpf(c.amp, 0.55, 0.2)
			c.hp = 0.0
			_turn(c, atan2(3.0, 1.4), dt, 8.0)
			c.sc = c.base_sc * clampf((c.pos.z + 24.0) / 3.0, 0.0, 1.0)
			if c.sc <= c.base_sc * 0.03:
				_finish(c)
	c.pos.y = _ground(Part2.route_x(c.pos.x), c.pos.z, false)
	if not is_nan(c.alarm) and c.st != X_TROT:
		c.st = X_TROT
		c.t = 0.0
		c.flag = true
		c.alarm = NAN

# ------------------------------------------------------------------ squirrel and owl

func _step_squirrel(c: Critter, dt: float, hp: Vector3) -> void:
	c.t += dt
	var tx := c.home.x + 0.31          # the trunk's axis
	c.pos.x = tx - lerpf(0.3, 0.2, clampf((c.pos.y - c.home.y + 0.9) / 6.2, 0.0, 1.0)) - 0.02      # paws on the trunk's left edge
	match c.st:
		Q_CLING:
			c.amp = 0.0
			c.hp = 0.15 * sin(c.t * 2.2 + c.seed) + (0.2 if fmod(c.t, 3.0) < 0.6 else 0.0)
			if absf(hp.x - tx) < 8.5 or not is_nan(c.alarm):
				c.st = Q_CLIMB
				c.t = 0.0
				c.alarm = NAN
				if _log:
					print("ANIMALS squirrel climbs")
		Q_CLIMB:
			if fmod(c.t, 1.0) < 0.66:
				c.pos.y += 3.8 * dt
				c.ph += dt * 21.0
				c.amp = lerpf(c.amp, 0.7, 0.3)
			else:
				c.amp = lerpf(c.amp, 0.0, 0.3)
			c.hp = -0.2
			if c.pos.y > c.home.y + 4.0:
				_finish(c)

func _step_owl(c: Critter, dt: float, hp: Vector3) -> void:
	c.t += dt
	# The head follows the hero; a bang snaps it round, and now and then it looks about on its own.
	var look_x := hp.x
	if not is_nan(c.alarm):
		c.p1.x = c.alarm
		c.cool = 1.8
		c.flag = true
		c.alarm = NAN
	c.cool -= dt
	if c.flag and c.cool > 0.0:
		look_x = c.p1.x
	elif c.flag:
		c.flag = false
	elif c.t > c.dur:
		c.dur = c.t + _rng.randf_range(7.0, 13.0)
		c.p1.x = c.pos.x + _rng.randf_range(-14.0, 14.0)
		c.cool = 1.6
		c.flag = true
	var face := atan2(-(hp.z - c.pos.z), look_x - c.pos.x)      # world heading of the face
	var rel := clampf(wrapf(face + PI / 2.0, -PI, PI), -2.4, 2.4)    # relative to the body, which faces the camera
	c.aux = lerpf(c.aux, rel, 1.0 - exp(-(7.0 if c.flag else 2.2) * dt))
	c.hp = 0.04 * sin(c.t * 1.2)
