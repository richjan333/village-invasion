class_name MechLife
extends Node3D
# Small signs of life for two part-2 zones: the panel blocks of the estate behind the Committee and the industrial zone.
#
# Estate (MechLife.estate, called by ZoneEstate.build): every block gets a MultiMesh of quads laid over its recessed windows and loggias
# (shaders/mech_window.gdshader: lamp-lit rooms where somebody stands up and sits down, blue TV, a curtain that is pulled aside, a loggia
# door that opens and closes, a rug that is beaten over the railing, a watering can, a cigarette) and a MultiMesh of the part-1 background
# people (Ambient._person_mesh, shaders/ambient_figure.gdshader modes 15, 18, 19, 20) on a few loggias. Plus a playground roundabout
# and a swing that move with the shared breeze (shaders/wind.gdshaderinc, CPU twin Dust.gust).
#
# Industry (MechLife.industry, called by ZoneIndustry.build): orange rotating beacons on the gate and on a forklift, red aircraft-warning lights
# on the chimneys, the gantry hooks swinging in the breeze, a flickering fluorescent tube, an idle forklift with exhaust puffs.
#
# Cheap by construction: everything that moves is GPU work from TIME, or a handful of nodes updated only while the hero is within RANGE metres
# along x. Nothing here sits relative to the hero: each thing has a fixed place in the world. Nothing collides, casts shadows or can be hit.
# Real lights: at most two near the hero (a pooled pair: the gate beacon / the forklift beacon, and one tube in the first hall), no shadows.
# Switch everything off with `-- --nomech`.

const Life = preload("res://scripts/part2/zones/estate_life.gd")
const RANGE := 50.0

# Refined panelak models (assets/visual/panelak_t?_refined.glb), measured in model space: facade at z = 0, x -6..6.
const FLOORS := {"panelak_t5": 5, "panelak_t6": 6, "panelak_t7": 7}
const WIN_X := [-4.65, -2.26, 0.15]
const WIN_SIZE := Vector2(1.08, 1.1)
const FLOOR_Y := 1.55            # centre of the windows of the ground floor
const FLOOR_H := 3.0
const PANE_DZ := -0.154           # just in front of the glass, behind the frame bars
const LOGGIA_X := 4.27           # centre of the loggia (balcony 3.05..5.48)
const FIG_Z := -0.45             # a person stands in the middle of the 1.1 m deep loggia
const SLAB_DY := 0.05
const RAIL_H := 1.1

# Per block index: [floor, what]
const BALCONIES := {
	0: [[3, "smoke"], [1, "door"]],
	1: [[4, "watch"], [2, "water"]],
	2: [[5, "rug"], [3, "door"]],
	3: [[2, "smoke"], [4, "watch"]],
}

static var hook_sites: Array = []      # Vector3 world positions collected by ZoneIndustry._gantry, built in industry()
static var _win_shader: Shader
static var _fig_mat: ShaderMaterial

var _gates: Array = []      # {node, x, range}: switched off when the hero is far
var _beacons: Array = []    # {light: OmniLight3D, x, ph, speed}
var _tubes: Array = []      # {mat: StandardMaterial3D, light: OmniLight3D or null, x, ph, dead}
var _hooks: Array = []      # {node, x, ph, z}
var _puffs: Array = []      # {node: CPUParticles3D, x}
var _spinners: Array = []   # {node, x, kind, ...}
var _vel := {}              # roundabout angular velocity by node
var _t := 0.0

static func enabled() -> bool:
	return not "--nomech" in OS.get_cmdline_user_args()

static func ensure(parent: Node3D) -> MechLife:
	var m := parent.get_node_or_null("MechLife") as MechLife
	if m == null:
		m = MechLife.new()
		m.name = "MechLife"
		parent.add_child(m)
	return m

# ------------------------------------------------------------------ MultiMesh helpers

static func _mm_node(title: String, mesh: Mesh, mat: Material, items: Array, aabb := AABB(Vector3(-40, -2, -6), Vector3(80, 30, 12))) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_custom_data(i, items[i][1])
	mm.custom_aabb = aabb      # figures and the beaten rug move in the vertex shader
	var mi := MultiMeshInstance3D.new()
	mi.name = title
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _figure_material() -> ShaderMaterial:
	if _fig_mat == null:
		_fig_mat = ShaderMaterial.new()
		_fig_mat.shader = load("res://shaders/ambient_figure.gdshader")
		# people on the loggias stand in shade: tint everything evenly towards the silhouette colour
		_fig_mat.set_shader_parameter("dim_near", 0.0)
		_fig_mat.set_shader_parameter("dim_far", 1.0)
		_fig_mat.set_shader_parameter("dim_amount", 0.45)
		var outline := ShaderMaterial.new()
		outline.shader = load("res://shaders/ambient_figure_outline.gdshader")
		_fig_mat.next_pass = outline
	return _fig_mat

# ------------------------------------------------------------------ estate

# blocks: [{x, z, model, i}] of the panel blocks as placed by ZoneEstate. skip: [[block index, floor, column]] windows that are hidden behind something.
static func estate(k: Part2Kit, blocks: Array, skip := []) -> void:
	if not enabled():
		return
	var m := ensure(k.root)
	if _win_shader == null:
		_win_shader = load("res://shaders/mech_window.gdshader")
	var win_mat := ShaderMaterial.new()
	win_mat.shader = _win_shader
	for b in blocks:
		m._block(win_mat, b, skip)
	m._playground(k)

func _block(win_mat: ShaderMaterial, b: Dictionary, skip: Array) -> void:
	var model: String = b.model
	var n: int = FLOORS.get(model, 5)
	var bx: float = b.x
	var bz: float = b.z
	var idx: int = b.i
	var holder := Node3D.new()
	holder.name = "MechBlock%d" % idx
	holder.position = Vector3(bx, 0.0, bz)
	add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8800 + idx * 31
	var quads: Array = []
	var busy := {}
	for bal in BALCONIES.get(idx, []):
		if int(bal[0]) < n:
			busy[int(bal[0])] = true
	# windows: a few rooms are lit, one in ten has the TV on, one in eight a curtain that moves
	for f in range(1, n):
		for c in WIN_X.size():
			if [idx, f, c] in skip:
				continue
			var r := rng.randf()
			var kind := -1
			if r < 0.24:
				kind = 0
			elif r < 0.38:
				kind = 1
			elif r < 0.5:
				kind = 2
			var ph := rng.randf()
			var period := rng.randf_range(9.0, 24.0)
			var share := rng.randf_range(0.5, 0.75)
			if kind < 0:
				continue
			var pos := Vector3(WIN_X[c], FLOOR_Y + FLOOR_H * f, PANE_DZ)
			quads.append([Transform3D(Basis.from_scale(Vector3(WIN_SIZE.x, WIN_SIZE.y, 1.0)), pos), Color(kind, ph, period, share)])
	var figs_man: Array = []
	var figs_woman: Array = []
	for bal in BALCONIES.get(idx, []):
		var f: int = bal[0]
		if f >= n:
			continue
		var slab := FLOOR_H * f + SLAB_DY
		var ph := rng.randf()
		var variant := float(rng.randi() % 8) + ph
		var what: String = bal[1]
		match what:
			"door":
				quads.append([Transform3D(Basis.from_scale(Vector3(0.7, 1.95, 1.0)), Vector3(3.63, slab + 1.0, -0.97)), Color(3, ph, rng.randf_range(16.0, 26.0), 0.0)])
			"smoke":
				# profile, leaning on the railing, the cigarette held out over it
				var at := Vector3(3.9, slab, FIG_Z)
				figs_man.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.95), at), Color(18, variant, 1, 0)])
				var ember := Vector3(at.x + 0.78, slab + 1.12 + 0.02, 0.2)
				var s := 0.8
				quads.append([Transform3D(Basis.from_scale(Vector3(s, s, 1.0)), ember + Vector3(0.3 * s, 0.3 * s, 0)), Color(6, ph, 1, 0)])
			"water":
				var at := Vector3(3.95, slab, FIG_Z)
				figs_woman.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.95), at), Color(20, variant, 1, 0)])
				var hand := Vector3(at.x + 0.62, slab + 1.12, 0.2)
				var s := 0.9
				quads.append([Transform3D(Basis.from_scale(Vector3(s, s, 1.0)), hand + Vector3((0.5 - 0.3) * s + 0.05, (0.5 - 0.55) * s, 0)), Color(5, ph, 1, 0)])
			"watch":
				# profile, looking up at the saucers through binoculars, turning his head
				var at := Vector3(3.95, slab, FIG_Z)
				figs_man.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.95), at), Color(15, variant, 1, 0)])
			"rug":
				var at := Vector3(4.0, slab, FIG_Z)
				figs_man.append([Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.95), at), Color(19, variant, 1, 0)])
				var top := slab + RAIL_H + 0.03
				quads.append([Transform3D(Basis.from_scale(Vector3(1.3, 1.35, 1.0)), Vector3(4.3, top - 0.675, 0.24)), Color(4, ph, 1, 0)])
	if not quads.is_empty():
		holder.add_child(_mm_node("Panes", QuadMesh.new(), win_mat, quads))
	if not figs_man.is_empty():
		holder.add_child(_mm_node("Men", Ambient._person_mesh("man"), _figure_material(), figs_man))
	if not figs_woman.is_empty():
		holder.add_child(_mm_node("Women", Ambient._person_mesh("woman"), _figure_material(), figs_woman))
	_gates.append({"node": holder, "x": bx, "range": 62.0})

# ------------------------------------------------------------------ playground: a swing and a roundabout that move with the breeze

const PLAY_BLUE := Color("3d7a8c")
const PLAY_RED := Color("b84a3a")
const PLAY_WOOD := Color("976b52")
const SWING_AT := Vector3(1058.4, 0.0, -7.0)
const ROUND_AT := Vector3(1054.6, 0.0, -9.2)

func _playground(k: Part2Kit) -> void:
	var c := Life.chunk(k, "MechPlayground")
	# a swing frame seen from the side: an A at both ends of a bar along Z, so the seats swing across the picture
	var top := 2.35
	for z in [-0.95, 0.95]:
		Life.beam(c, SWING_AT + Vector3(-0.85, 0, z), SWING_AT + Vector3(0, top, z), 0.07, PLAY_BLUE)
		Life.beam(c, SWING_AT + Vector3(0.85, 0, z), SWING_AT + Vector3(0, top, z), 0.07, PLAY_BLUE)
		c.box(SWING_AT + Vector3(-0.85, 0.03, z), Vector3(0.22, 0.06, 0.16), Color("8d8c84"))
		c.box(SWING_AT + Vector3(0.85, 0.03, z), Vector3(0.22, 0.06, 0.16), Color("8d8c84"))
	c.cyl(SWING_AT + Vector3(0, top, 0), 0.05, 2.1, PLAY_BLUE, false).rotation_degrees.x = 90
	# the roundabout: a post and a base now, the disc with its rails is the part that turns
	c.cyl(ROUND_AT + Vector3(0, 0.2, 0), 0.12, 0.4, Color("56616f"), false)
	Life.finish(c)
	for i in 2:
		var pivot := Node3D.new()
		pivot.name = "MechSwing%d" % i
		pivot.position = SWING_AT + Vector3(0, top, -0.4 + i * 0.8)
		add_child(pivot)
		var kit := Part2Kit.new(pivot)
		for dz in [-0.2, 0.2]:
			kit.box(Vector3(0, -0.82, dz), Vector3(0.025, 1.64, 0.025), Color("56616f"))
		kit.box(Vector3(0, -1.66, 0), Vector3(0.38, 0.05, 0.5), PLAY_WOOD)
		_no_shadow(pivot)
		_spinners.append({"node": pivot, "x": SWING_AT.x, "z": SWING_AT.z, "kind": 0, "ph": i * 1.9 + 0.7})
	var disc := Node3D.new()
	disc.name = "MechRoundabout"
	disc.position = ROUND_AT + Vector3(0, 0.42, 0)
	add_child(disc)
	var rk := Part2Kit.new(disc)
	rk.cyl(Vector3.ZERO, 0.95, 0.07, PLAY_RED, false)
	for ang in [0.0, PI / 2.0]:
		var bar := rk.box(Vector3(0, 0.5, 0), Vector3(1.9, 0.04, 0.04), PLAY_BLUE)
		bar.rotation.y = ang
	for i in 4:
		var a := i * PI / 2.0
		var p := Vector3(cos(a), 0, sin(a)) * 0.92
		rk.box(p + Vector3(0, 0.25, 0), Vector3(0.04, 0.5, 0.04), PLAY_BLUE)
		rk.box(p + Vector3(0, 0.52, 0), Vector3(0.14, 0.14, 0.14), Color("e2b24a") if i % 2 == 0 else Color("f0ede4"))
	_no_shadow(disc)
	_spinners.append({"node": disc, "x": ROUND_AT.x, "z": ROUND_AT.z, "kind": 1, "ph": 0.0, "w": 0.0})

static func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)

# ------------------------------------------------------------------ industry

const ORANGE := Color("e0701a")
const RED := Color("d8262a")
const STEEL := Color("394b54")
const YELLOW := Color("c2a158")
const STACKS := [1188.0, 1223.0, 1258.0, 1293.0, 1328.0]      # the chimneys of ZoneIndustry._skyline: z -35, top at y 21
const FORKLIFT := Vector3(1311.0, 0.0, -2.6)
const BEACON_SPEED := 4.2

# Called by ZoneIndustry.build after the halls (their gantries have reported where the hook hangs: hook_sites).
static func industry(k: Part2Kit) -> void:
	if not enabled():
		hook_sites.clear()
		return
	var m := ensure(k.root)
	m._industry(k)
	hook_sites.clear()

func _industry(k: Part2Kit) -> void:
	var props := Life.chunk(k, "MechProps")
	var glow: Array = []        # [Transform3D, Color(kind, phase, speed, 0)]
	# the gate: a beacon on the roof of the gatehouse and one on the post of the barrier, turning in turn
	var gate_a := Vector3(1171.3, 3.2, -5.3)
	var gate_b := Vector3(1174.0, 2.0, -6.0)
	_beacon_body(props, gate_a)
	_beacon_body(props, gate_b)
	glow.append(_glow_item(gate_a + Vector3(0, 0.3, 0.1), 1.3, 0, 0.0, BEACON_SPEED))
	glow.append(_glow_item(gate_b + Vector3(0, 0.3, 0.1), 1.2, 0, 0.5, BEACON_SPEED))
	_beacon_light(gate_a + Vector3(0, 0.7, 0.8), 0.0, 1170.0)
	# the forklift idling in hall 03 with its own beacon on the overhead guard
	# the forklift itself is the Tripo model of ZoneIndustry._machines (the box one stood two metres in front of it, playtest 2026-11-15); the beacon sits on its guard
	var fork_top := Vector3(1312.6, 2.1, -6.3)
	glow.append(_glow_item(fork_top + Vector3(0, 0.3, 0.1), 1.2, 0, 0.27, BEACON_SPEED * 1.15))
	_beacon_light(fork_top + Vector3(0, 0.7, 0.8), 0.27, FORKLIFT.x)
	# the loading doors of hall 03
	for bx in [1303.6, 1322.4]:
		var wp := Vector3(bx, 5.3, -7.55)
		_beacon_body(props, wp)
		glow.append(_glow_item(wp + Vector3(0, 0.3, 0.1), 1.2, 0, 0.13 + (bx - 1303.0) * 0.01, BEACON_SPEED * 0.9))
	# chimney lights: a dim steady lamp and a flash, on top and half way up
	var air: Array = []
	for i in STACKS.size():
		var x: float = STACKS[i]
		for y in [21.15, 14.2]:
			props.box(Vector3(x, y, -35.0), Vector3(0.22, 0.22, 0.22), RED, RED, 1.0)
			air.append(_glow_item(Vector3(x, y, -34.7), 3.4 if y > 20.0 else 2.4, 1, fmod(i * 0.37 + (0.0 if y > 20.0 else 0.18), 1.0), 0.0))
	# fluorescent tubes: a lively one in hall 01 (with a real light), a nearly dead one in hall 03 (emissive only)
	_tube(k, props, Vector3(1194.5, 6.62, -3.6), 0.3, false, true)
	_tube(k, props, Vector3(1312.5, 6.62, -3.9), 0.71, true, false)
	Life.finish(props)
	var glow_mat := ShaderMaterial.new()
	glow_mat.shader = load("res://shaders/mech_glow.gdshader")
	var big := AABB(Vector3(1100, -2, -50), Vector3(300, 40, 60))
	var g1 := _mm_node("MechBeacons", QuadMesh.new(), glow_mat, glow, big)
	add_child(g1)
	_gates.append({"node": g1, "x": 1240.0, "range": 140.0})
	var g2 := _mm_node("MechChimneyLights", QuadMesh.new(), glow_mat, air, big)
	add_child(g2)
	_gates.append({"node": g2, "x": 1258.0, "range": 190.0})
	# the gantry hooks
	for site in hook_sites:
		_hook(site)

func _glow_item(pos: Vector3, size: float, kind: int, ph: float, speed: float) -> Array:
	return [Transform3D(Basis.from_scale(Vector3.ONE * size), pos), Color(kind, ph, speed, 0.0)]

# base plate and an orange lens; pos = the foot of the beacon
func _beacon_body(c: Part2Kit, pos: Vector3) -> void:
	c.box(pos + Vector3(0, 0.05, 0), Vector3(0.32, 0.1, 0.32), STEEL)
	c.cyl(pos + Vector3(0, 0.22, 0), 0.14, 0.24, ORANGE, false, Color(1.0, 0.4, 0.05), 0.9)

func _beacon_light(pos: Vector3, ph: float, x: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.52, 0.12)
	l.light_energy = 0.0
	l.omni_range = 7.0
	l.shadow_enabled = false
	add_child(l)
	_beacons.append({"light": l, "x": x, "ph": ph, "speed": BEACON_SPEED if x < 1200.0 else BEACON_SPEED * 1.15})

# A swinging crane hook: chain, block and hook hang from a pivot at the trolley and lean with the shared breeze.
func _hook(site: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.name = "MechHook"
	pivot.position = site
	add_child(pivot)
	var c := Part2Kit.new(pivot)
	c.box(Vector3(0, -0.55, 0), Vector3(0.045, 1.1, 0.045), STEEL)
	c.box(Vector3(0, -1.2, 0), Vector3(0.4, 0.28, 0.24), YELLOW)
	Life.beam(c, Vector3(0, -1.3, 0), Vector3(0.2, -1.6, 0), 0.09, STEEL)
	Life.beam(c, Vector3(0.2, -1.6, 0), Vector3(0.35, -1.4, 0), 0.09, STEEL)
	for ch in pivot.get_children():
		if ch is GeometryInstance3D:
			(ch as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hooks.append({"node": pivot, "x": site.x, "z": site.z, "ph": fmod(site.x * 0.173, 6.28)})

# One fluorescent tube under a steel housing (the housing merges with the static chunk, the tube is its own emissive mesh).
func _tube(k: Part2Kit, props: Part2Kit, pos: Vector3, ph: float, dead: bool, lit: bool) -> void:
	props.box(pos + Vector3(0, 0.1, 0), Vector3(2.3, 0.08, 0.24), STEEL)
	for dx in [-0.9, 0.9]:
		props.box(pos + Vector3(dx, 0.75, 0), Vector3(0.02, 1.3, 0.02), STEEL)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.82, 0.93, 1.0)
	mat.emission_energy_multiplier = 2.0
	var tube := MeshInstance3D.new()
	tube.name = "MechTube"
	var bm := BoxMesh.new()
	bm.size = Vector3(2.1, 0.06, 0.06)
	tube.mesh = bm
	tube.material_override = mat
	tube.position = pos
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tube)
	var l: OmniLight3D = null
	if lit:
		l = OmniLight3D.new()
		l.position = pos + Vector3(0, -0.5, 0.6)
		l.light_color = Color(0.8, 0.92, 1.0)
		l.light_energy = 0.0
		l.omni_range = 7.0
		l.shadow_enabled = false
		add_child(l)
	_tubes.append({"mat": mat, "light": l, "node": tube, "x": pos.x, "ph": ph, "dead": dead})

# An idle forklift, forks pointing -X, with a pallet of crates. Returns the top of its overhead guard (for the beacon).
func _forklift(c: Part2Kit, at: Vector3) -> Vector3:
	var body := Color("c98a1e")
	var dark := Color("23272b")
	var wood := Color("976b52")
	c.box(at + Vector3(0.2, 0.62, 0), Vector3(1.5, 0.62, 1.0), body)                 # chassis
	c.box(at + Vector3(0.95, 0.95, 0), Vector3(0.55, 0.9, 1.0), body)                # counterweight
	c.box(at + Vector3(-0.2, 1.05, 0), Vector3(0.55, 0.3, 0.8), STEEL)               # dash
	c.box(at + Vector3(0.35, 0.98, 0), Vector3(0.45, 0.1, 0.45), dark)               # seat
	c.box(at + Vector3(0.2, 1.3, 0), Vector3(0.1, 0.5, 0.4), dark)                   # seat back
	for sz in [-0.55, 0.55]:
		var w := c.cyl(at + Vector3(-0.38, 0.32, sz), 0.32, 0.2, dark, false)
		w.rotation_degrees.x = 90
		var w2 := c.cyl(at + Vector3(0.75, 0.27, sz), 0.27, 0.2, dark, false)
		w2.rotation_degrees.x = 90
	for sz in [-0.3, 0.3]:
		c.box(at + Vector3(-0.98, 1.2, sz), Vector3(0.1, 2.3, 0.1), STEEL)           # mast
		c.box(at + Vector3(-1.4, 0.1, sz), Vector3(1.1, 0.06, 0.13), STEEL)          # forks
	c.box(at + Vector3(-0.98, 2.1, 0), Vector3(0.1, 0.1, 0.7), STEEL)
	c.box(at + Vector3(-0.98, 0.5, 0), Vector3(0.1, 0.1, 0.7), STEEL)
	for gx in [-0.3, 0.55]:                                                            # overhead guard
		for gz in [-0.45, 0.45]:
			c.box(at + Vector3(gx, 1.65, gz), Vector3(0.05, 1.1, 0.05), STEEL)
	c.box(at + Vector3(0.12, 2.2, 0), Vector3(1.0, 0.05, 1.0), STEEL)
	c.box(at + Vector3(-1.45, 0.2, 0), Vector3(0.95, 0.12, 0.85), wood)               # pallet
	c.box(at + Vector3(-1.45, 0.62, 0.0), Vector3(0.8, 0.72, 0.7), Color("a48563"))   # crate
	c.cyl(at + Vector3(1.12, 1.2, 0.32), 0.035, 0.7, dark, false)                       # exhaust pipe
	var puff := CPUParticles3D.new()
	puff.name = "MechExhaust"
	puff.position = at + Vector3(1.12, 1.6, 0.32)
	puff.amount = 8
	puff.lifetime = 2.2
	puff.local_coords = false
	puff.direction = Vector3(0.25, 1, 0)
	puff.spread = 10.0
	puff.initial_velocity_min = 0.7
	puff.initial_velocity_max = 1.1
	puff.gravity = Vector3(0.45, 0.25, 0)
	puff.angle_min = -180
	puff.angle_max = 180
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.vertex_color_use_as_albedo = true
	pm.albedo_texture = RouteLife._puff()
	pm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = pm
	puff.mesh = quad
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.3))
	curve.add_point(Vector2(1, 2.0))
	puff.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	ramp.colors = PackedColorArray([Color(0.55, 0.56, 0.6, 0.0), Color(0.58, 0.59, 0.63, 0.4), Color(0.72, 0.73, 0.76, 0.0)])
	puff.color_ramp = ramp
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.preprocess = 2.2
	puff.emitting = true
	add_child(puff)
	_puffs.append({"node": puff, "x": at.x})
	var top := at + Vector3(0.12, 2.25, 0)
	_beacon_body(c, top)
	return top + Vector3(0, 0.05, 0)

# ------------------------------------------------------------------ per-frame work (only while the hero is near)

func _process(delta: float) -> void:
	if not Game.part2 or not is_instance_valid(Game.player):
		return
	var px: float = Part2.route_x(Game.player.global_position.x)
	_t = Time.get_ticks_msec() * 0.001      # the same clock as TIME in the shaders
	for g in _gates:
		var near: bool = absf(px - float(g.x)) < float(g.range)
		if (g.node as Node3D).visible != near:
			(g.node as Node3D).visible = near
	for b in _beacons:
		var l: OmniLight3D = b.light
		var near: bool = absf(px - float(b.x)) < 40.0
		l.visible = near
		if near:
			var a: float = _t * float(b.speed) + float(b.ph) * TAU
			l.light_energy = 0.1 + 1.5 * (0.3 + 0.7 * pow(maxf(sin(a), 0.0), 3.0))
	for tb in _tubes:
		var near: bool = absf(px - float(tb.x)) < RANGE
		(tb.node as Node3D).visible = near
		if tb.light != null:
			(tb.light as OmniLight3D).visible = near
		if near:
			var level := tube_level(_t, float(tb.ph), bool(tb.dead))
			(tb.mat as StandardMaterial3D).emission_energy_multiplier = 0.15 + 2.0 * level
			if tb.light != null:
				(tb.light as OmniLight3D).light_energy = 1.3 * level
	for h in _hooks:
		var near: bool = absf(px - float(h.x)) < RANGE
		var n: Node3D = h.node
		n.visible = near
		if near:
			# leans towards +X with the gust (Dust.gust is the CPU twin of wind_gust) and sways about that lean
			var g := Dust.gust(float(h.x), float(h.z), _t)
			n.rotation.z = 0.05 + 0.2 * g * (0.55 + 0.45 * sin(_t * 1.5 + float(h.ph))) + 0.035 * sin(_t * 0.8 + float(h.ph) * 3.0)
	for sp in _spinners:
		var near: bool = absf(px - float(sp.x)) < RANGE
		var n: Node3D = sp.node
		n.visible = near
		if not near:
			continue
		var g := Dust.gust(float(sp.x), float(sp.z), _t)
		if int(sp.kind) == 0:
			# an empty swing in the breeze: leans to +X with the gust and rocks about that lean, every seat on its own beat
			n.rotation.z = 0.03 + 0.17 * g * (0.5 + 0.5 * sin(_t * 1.25 + float(sp.ph))) + 0.04 * sin(_t * 0.9 + float(sp.ph) * 2.0)
		else:
			# the roundabout creeps round while a gust blows and coasts to a stop in the calm
			var goal := 0.38 * maxf(0.0, g - 0.6) / 0.4
			sp.w = lerpf(float(sp.w), goal, 1.0 - exp(-delta / 2.2))
			n.rotation.y += float(sp.w) * delta
	for pf in _puffs:
		var near: bool = absf(px - float(pf.x)) < RANGE
		var p: CPUParticles3D = pf.node
		p.visible = near

# A fluorescent tube that is mostly steady, now and then stutters for a second (a dead one is mostly out and only buzzes on in bursts).
static func tube_level(t: float, ph: float, dead: bool) -> float:
	var u := fmod(t + ph * 11.0, 9.0)
	var flick := 1.0 if fmod(sin(floorf(t * 17.0) * 12.9898) * 43758.5453, 1.0) > 0.0 else 0.06
	if dead:
		return flick if u < 1.6 else 0.05
	if u < 1.0:
		return flick
	return 0.96 + 0.04 * sin(t * 50.0)
