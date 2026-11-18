class_name Fires
extends Node3D
# Fire and smoke in the middle depth (z -4 .. -25, behind the street, never on the hero's lane): a crashed car, a burning shed,
# a haystack, a bin, an oil drum, a smouldering crater ... about one every 60-120 m of the route, part 1 and part 2.
# The far horizon fires of Ambient (z -72..-95) stay as they are; these are the near ones that light the street.
#
# Every fire = the burnt thing (a scorched prop, always there, no collision, no shadow) + an effect node that only exists while
# the hero is within RANGE_ON metres (faded in and out): flame cards + embers + a warm halo (one MultiMesh, shaders/fire_flame),
# a smoke column (one MultiMesh, shaders/fire_smoke: lit warm at the foot, greying with height, leaning along +X with the same
# gust as the plants) and ONE shadowless OmniLight3D that flickers. At most two or three fires are ever on screen, so the whole
# thing costs ~2 draw calls per fire in view and 2-3 real lights. All motion runs in the shaders from TIME: no per-particle script work.
#
# Low smoke ("haze") drifts along +X in a few patches (shaders/fire_haze): thin wide bands that catch the light of the fires and the
# street lamps nearest to the hero, so lamps and flames read through them.
#
# Nothing is shown in the intro void (Kája in his house), on the square's arena or inside the house. Built from Level.build() by one
# line: Fires.attach(self); part 2 adds its own fires from the end of Part2.build (Fires.part2). Switch off with `-- --nofires`.
# Dev: `-- --fireshots=100,200 --fireshot=/tmp/f_%x.png --shot-delay=3` takes screenshots at several x in one run (part 1 or --part2=...).

const ENABLED := true
const RANGE_ON := 40.0           # effects switch on this close to the hero (x distance, m) ...
const RANGE_OFF := 46.0          # ... and off again here
const HAZE_RANGE := 70.0
const LIGHTS := 6                # lights handed to the haze shader
const FLAME_SCALE := 1.4         # the camera is 20-30 m from the middle depth: flames and smoke are drawn bigger than life
const LIGHT_GAIN := 1.9

# kind -> look. flames: [dx, dy, dz, width, height]; smoke: size / rise / count / opacity; light: energy / range / height;
# embers: count; halo: size; scorch: radius of the burnt patch on the ground.
const KINDS := {
	"car": {"flames": [[-1.15, 0.45, 0.1, 1.3, 1.8], [0.1, 0.75, 0.2, 1.7, 2.5], [1.2, 0.45, 0.0, 1.2, 1.7]],
		"smoke": [1.3, 14.0, 22, 0.62], "light": [2.6, 9.5, 1.4], "embers": 14, "halo": 5.0, "scorch": 3.2},
	"truck": {"flames": [[-1.8, 0.6, 0.1, 1.6, 2.2], [-0.4, 1.0, 0.2, 2.0, 3.0], [1.0, 0.8, 0.0, 1.8, 2.6], [2.2, 0.5, 0.1, 1.3, 1.8]],
		"smoke": [1.7, 16.0, 24, 0.66], "light": [3.0, 10.5, 1.8], "embers": 18, "halo": 7.0, "scorch": 4.2},
	"drone": {"flames": [[-0.55, 0.3, 0.1, 1.0, 1.5], [0.6, 0.25, 0.1, 0.9, 1.2]],
		"smoke": [1.0, 11.0, 18, 0.6], "light": [1.8, 8.0, 1.0], "embers": 12, "halo": 3.6, "scorch": 2.8},
	"shed": {"flames": [[-1.4, 0.1, 0.0, 1.8, 3.0], [-0.2, 0.2, 0.1, 2.3, 3.9], [1.2, 0.1, 0.0, 1.8, 2.8], [0.5, 1.9, -0.3, 2.0, 2.6]],
		"smoke": [2.0, 17.0, 26, 0.68], "light": [3.4, 11.0, 1.8], "embers": 20, "halo": 7.5, "scorch": 4.4},
	"hay": {"flames": [[-0.95, 0.4, 0.2, 1.6, 2.4], [0.3, 0.9, 0.3, 2.0, 3.1], [1.15, 0.3, 0.2, 1.5, 2.2]],
		"smoke": [1.8, 15.0, 24, 0.66], "light": [3.0, 10.0, 1.6], "embers": 18, "halo": 6.2, "scorch": 3.6},
	"bin": {"flames": [[0.0, 0.85, 0.0, 0.8, 1.35], [0.2, 0.9, 0.4, 0.6, 1.0]],
		"smoke": [0.7, 8.0, 14, 0.55], "light": [1.5, 6.5, 1.2], "embers": 8, "halo": 2.2, "scorch": 1.6},
	"drum": {"flames": [[0.0, 0.95, 0.0, 0.75, 1.6], [0.1, 0.95, 0.3, 0.5, 1.0]],
		"smoke": [0.75, 9.0, 14, 0.58], "light": [1.7, 7.0, 1.3], "embers": 9, "halo": 2.4, "scorch": 1.8},
	"crater": {"flames": [[-0.8, 0.15, 0.0, 0.75, 1.0], [0.9, 0.12, 0.2, 0.6, 0.8]],
		"smoke": [1.6, 12.0, 22, 0.7], "light": [1.3, 7.5, 0.8], "embers": 18, "halo": 3.4, "scorch": 4.4},
}

# Part 1 (world x = route x). [x, z, kind, model, yaw (deg), scale, tilt (deg)]
const P1 := [
	[82.0, -12.0, "car", "car_teal", 200.0, 1.0, 9.0],
	[164.0, -10.0, "bin", "", 0.0, 1.0, 0.0],
	[247.0, -13.0, "hay", "", 0.0, 1.0, 0.0],
	[331.0, -10.0, "drum", "", 0.0, 1.0, 0.0],
	[368.0, -10.0, "car", "car_pink", 160.0, 1.0, -10.0],
	[436.0, -12.0, "shed", "", 0.0, 1.0, 0.0],
	[506.0, -10.0, "crater", "", 0.0, 1.0, 0.0],
	[562.0, -10.0, "bin", "", 0.0, 1.0, 0.0],
	[608.0, -11.0, "drone", "drone", 25.0, 1.5, 18.0],
	[645.0, -11.0, "car", "car_wartburg", 20.0, 1.0, 8.0],
	[759.0, -10.0, "drum", "", 0.0, 1.0, 0.0],
	[845.0, -11.0, "hay", "", 0.0, 1.0, 0.0],
	[Level.SQ_X0 - 14.0, -6.5, "car", "car_teal", 18.0, 1.0, 8.0],
]
# Part 2 (route x; converted with Part2.world_x).
const P2 := [
	[1050.0, -10.0, "car", "car_wartburg", 15.0, 1.0, 8.0],
	[1135.0, -12.0, "bin", "", 0.0, 1.0, 0.0],
	[1227.0, -8.5, "drum", "", 0.0, 1.0, 0.0],
	[1284.0, -12.0, "truck", "tractor", 190.0, 1.0, 8.0],
	[1335.0, -12.0, "drum", "", 0.0, 1.0, 0.0],
	[1372.0, -10.0, "crater", "", 0.0, 1.0, 0.0],
	[1500.0, -12.0, "drone", "drone", 30.0, 1.6, 20.0],
	[1660.0, -12.0, "crater", "", 0.0, 1.0, 0.0],
	[1790.0, -12.0, "shed", "", 0.0, 1.0, 0.0],
	# part 3, the morning after: a downed drone on the field road, a crater in the forest, a burnt-out haystack by the airfield, a drum at the gate
	[2118.0, -12.0, "drone", "drone", -20.0, 1.5, 16.0],
	[2326.0, -10.5, "crater", "", 0.0, 1.0, 0.0],
	[2488.0, -14.0, "hay", "", 0.0, 1.0, 0.0],
	[2593.0, -9.0, "drum", "", 0.0, 1.0, 0.0],
]
# Haze patches [x, z, bands, length m, height m, y]. Part 1, then part 2.
const H1 := [[85.0, -9.0], [250.0, -9.0], [440.0, -10.0], [600.0, -10.0], [845.0, -9.0]]
const H2 := [[1065.0, -9.0], [1230.0, -9.0], [1420.0, -9.0], [1780.0, -9.0], [2120.0, -10.0], [2330.0, -9.0]]

class Fire:
	var kind := ""
	var pos := Vector3.ZERO
	var ph := 0.0
	var obj: Node3D
	var fx: Node3D
	var flame_mat: ShaderMaterial
	var smoke_mat: ShaderMaterial
	var light: OmniLight3D
	var energy := 2.0
	var fade := 0.0
	var on := false
	var flick := 1.0

class Patch:
	var x := 0.0
	var node: MultiMeshInstance3D

static var inst: Fires
static var _glow_tex: Texture2D
static var _soot: StandardMaterial3D
static var _scorch_mat: StandardMaterial3D
static var _mats := {}

var level: Level
var _off := false
var _t := 0.0
var _fires: Array[Fire] = []
var _patches: Array[Patch] = []
var _lamps: Array = []            # OmniLight3D nodes of the street (haze lights)
var _haze_mat: ShaderMaterial
var _flame_shader: Shader
var _smoke_shader: Shader
var _lt_pos := PackedVector4Array()
var _lt_col := PackedVector4Array()
var _lt_clock := 0.0
var _p1_built := false
var _p2_built := false
var _live_now := false

static func attach(lvl: Level) -> void:
	if not ENABLED or "--nofires" in OS.get_cmdline_user_args() or "--no-fx-fires" in OS.get_cmdline_user_args():
		return
	var f := Fires.new()
	f.name = "Fires"
	f.level = lvl
	f.process_mode = Node.PROCESS_MODE_ALWAYS     # TIME-driven shaders keep running in the pause menu: keep the lights in step
	f.add_to_group("level_code")
	lvl.add_child(f)
	inst = f
	f._build_p1.call_deferred()

# Called at the end of Part2.build(): the fires of the estate, the industry, the fields, the forest and the JZD.
static func part2(lvl: Level, root: Node3D) -> void:
	if inst == null or inst._p2_built:
		return
	inst._build_p2(root)

func _exit_tree() -> void:
	if inst == self:
		inst = null

# ------------------------------------------------------------------ build

func _prepare() -> void:
	if _flame_shader != null:
		return
	_flame_shader = load("res://shaders/fire_flame.gdshader")
	_smoke_shader = load("res://shaders/fire_smoke.gdshader")
	_haze_mat = ShaderMaterial.new()
	_haze_mat.shader = load("res://shaders/fire_haze.gdshader")
	for i in LIGHTS:
		_lt_pos.append(Vector4(0, -100, 0, 0))
		_lt_col.append(Vector4(0, 0, 0, 0))
	_haze_mat.set_shader_parameter("lt_pos", _lt_pos)
	_haze_mat.set_shader_parameter("lt_col", _lt_col)

func _build_p1() -> void:
	_prepare()
	for l in level.find_children("*", "OmniLight3D", true, false):
		_lamps.append(l)      # the street lamps (before our own fire lights exist)
	for e in P1:
		_add_fire(e, false)
	if "--no-housedamage" not in OS.get_cmdline_user_args():
		# Existing garden tree and shrub; reuse fire/smoke without adding another burnt prop.
		_add_fire([280.6, -3.48, "hay", "", 0.0, 1.0, 0.0], false, false)
		_add_fire([296.3, -3.15, "bin", "", 0.0, 1.0, 0.0], false, false)
	for h in H1:
		_add_haze(h, false)
	_p1_built = true
	_dev_tour()

func _build_p2(root: Node3D) -> void:
	_prepare()
	for l in root.find_children("*", "OmniLight3D", true, false):
		_lamps.append(l)
	for e in P2:
		_add_fire(e, true)
	for h in H2:
		_add_haze(h, true)
	_p2_built = true

static func _gradient_tex() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_glow_tex = t
	return _glow_tex

static func _soot_mat() -> StandardMaterial3D:
	if _soot == null:
		_soot = StandardMaterial3D.new()
		_soot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soot.albedo_color = Color(0.035, 0.028, 0.025, 0.6)
	return _soot

static func _scorch() -> StandardMaterial3D:
	if _scorch_mat == null:
		_scorch_mat = StandardMaterial3D.new()
		_scorch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_scorch_mat.albedo_texture = _gradient_tex()
		_scorch_mat.albedo_color = Color(0.03, 0.022, 0.02, 0.72)
		_scorch_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_scorch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _scorch_mat

static func _wood(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		_mats[key] = m
	return _mats[key]

func _add_fire(e: Array, p2: bool, burnt_thing := true) -> void:
	var f := Fire.new()
	f.kind = e[2]
	var x: float = Part2.world_x(e[0]) if p2 else e[0]
	f.pos = Vector3(x, 0.0, e[1])
	f.ph = fmod(x * 0.731, 6.283)
	var spec: Dictionary = KINDS[f.kind]
	var holder := Node3D.new()
	holder.name = "Fire_%s_%d" % [f.kind, int(e[0])]
	holder.position = f.pos
	add_child(holder)
	f.obj = holder
	if burnt_thing:
		_burnt_thing(holder, f.kind, e[3], e[4], e[5], e[6], spec)
	# the effects node
	f.fx = Node3D.new()
	f.fx.name = "Fx"
	f.fx.visible = false
	holder.add_child(f.fx)
	_effects(f, spec)
	_fires.append(f)

# ------------------------------------------------------------------ the burnt things

func _burnt_thing(holder: Node3D, kind: String, model: String, yaw: float, scale_f: float, tilt: float, spec: Dictionary) -> void:
	var r: float = spec.scorch
	var decal := MeshInstance3D.new()
	decal.name = "Scorch"
	var q := QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 1.5)
	decal.mesh = q
	decal.rotation_degrees = Vector3(-90, 0, 0)
	decal.position = Vector3(0, 0.035, 0.3)
	decal.material_override = _scorch()
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(decal)
	match kind:
		"car", "truck", "drone":
			var m := Art.model(model, false)
			if m != null:
				holder.add_child(m)
				m.scale = Vector3.ONE * scale_f
				m.rotation_degrees = Vector3(0, yaw, 0)
				_settle(m, tilt, 0.12 if kind == "drone" else 0.0)
				_sooty(m)
		"hay":
			var m := Art.model("hay", false)
			if m != null:
				holder.add_child(m)
				m.scale = Vector3.ONE * 1.1
				m.rotation_degrees.y = 20.0
				_sooty(m)
		"bin":
			var m := Art.model("trash_bin", false)
			if m != null:
				holder.add_child(m)
				m.scale = Vector3.ONE * 1.1
				m.rotation_degrees = Vector3(0, 30, 6)
				_sooty(m)
		"drum":
			var m := Art.model("barrel", false)
			if m != null:
				holder.add_child(m)
				m.scale = Vector3.ONE * 1.1
				_sooty(m)
				var d2 := Art.model("barrel", false)     # a second one, knocked over beside it
				if d2 != null:
					holder.add_child(d2)
					d2.scale = Vector3.ONE * 1.1
					d2.position = Vector3(1.0, 0.0, 0.5)
					d2.rotation_degrees = Vector3(0, 70, 90)
					d2.position.y = 0.34
					_sooty(d2)
		"shed":
			_shed(holder)
		"crater":
			_crater(holder)
	_no_shadow(holder)

# Stands a model on the ground (lowest point at y = -sink), tipped over by `tilt` degrees around the lengthwise axis.
func _settle(m: Node3D, tilt: float, sink: float) -> void:
	m.rotation_degrees.z = tilt
	var bb := _aabb(m, m)
	m.position.y = -bb.position.y - sink

static func _aabb(n: Node3D, root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var inst_n := mi as MeshInstance3D
		if inst_n.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var p: Node = inst_n
		while p != null and p != root.get_parent():
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var bb := xf * inst_n.mesh.get_aabb()
		out = bb if first else out.merge(bb)
		first = false
	return out

func _sooty(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_overlay = _soot_mat()
	for c in n.get_children():
		_sooty(c)

func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)

func _box(parent: Node3D, pos: Vector3, size: Vector3, c: Color, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _wood(c)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)

# What is left of a garden shed: a charred back wall, one side standing, a collapsed corrugated roof, burnt beams.
func _shed(h: Node3D) -> void:
	var ok := Color(0.30, 0.21, 0.14)
	var burnt := Color(0.12, 0.09, 0.075)
	var tin := Color(0.23, 0.23, 0.25)
	_box(h, Vector3(0, 0.65, -1.4), Vector3(3.8, 1.3, 0.12), ok)
	_box(h, Vector3(-1.2, 1.7, -1.4), Vector3(1.3, 1.0, 0.1), burnt)
	_box(h, Vector3(0.05, 1.45, -1.4), Vector3(1.2, 0.6, 0.1), burnt)
	_box(h, Vector3(1.25, 1.85, -1.4), Vector3(1.2, 1.3, 0.1), burnt)
	_box(h, Vector3(-1.9, 0.8, 0.0), Vector3(0.12, 1.6, 2.9), burnt)
	_box(h, Vector3(1.9, 0.4, -0.5), Vector3(0.12, 0.8, 1.7), burnt)
	for px in [-1.9, 1.9]:
		_box(h, Vector3(px, 1.0, 1.4), Vector3(0.14, 2.0 if px < 0.0 else 1.2, 0.14), burnt)
	_box(h, Vector3(-0.3, 1.5, -0.3), Vector3(4.0, 0.06, 1.7), tin, Vector3(14, 0, -32))
	_box(h, Vector3(0.9, 0.45, 0.9), Vector3(1.8, 0.05, 1.2), tin, Vector3(-8, 20, 14))
	_box(h, Vector3(0.0, 1.1, 0.4), Vector3(0.1, 0.1, 3.0), burnt, Vector3(0, 90, 38))
	_box(h, Vector3(-0.8, 0.3, 1.1), Vector3(2.0, 0.1, 0.14), burnt, Vector3(0, 15, 6))

# A smouldering crater: churned earth rim, a black pit and a dull red glow in the bottom.
func _crater(h: Node3D) -> void:
	var earth := Color(0.2, 0.15, 0.11)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.45
	tm.outer_radius = 2.7
	tm.rings = 18
	tm.ring_segments = 8
	ring.mesh = tm
	ring.scale = Vector3(1.0, 0.32, 0.8)
	ring.position = Vector3(0, 0.12, 0.2)
	ring.material_override = _wood(earth)
	h.add_child(ring)
	var pit := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.9
	cm.bottom_radius = 1.9
	cm.height = 0.05
	cm.radial_segments = 20
	pit.mesh = cm
	pit.scale = Vector3(1.0, 1.0, 0.8)
	pit.position = Vector3(0, 0.05, 0.2)
	pit.material_override = _wood(Color(0.045, 0.035, 0.03))
	h.add_child(pit)
	var glow := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 2.2)
	glow.mesh = q
	glow.rotation_degrees = Vector3(-90, 0, 0)
	glow.position = Vector3(0, 0.1, 0.2)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_texture = _gradient_tex()
	gm.albedo_color = Color(0.9, 0.28, 0.07, 0.5)
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.material_override = gm
	h.add_child(glow)
	_box(h, Vector3(2.2, 0.3, 0.9), Vector3(1.2, 0.5, 0.6), Color(0.28, 0.27, 0.27), Vector3(10, 30, 22))
	_box(h, Vector3(-2.3, 0.25, 0.6), Vector3(0.9, 0.35, 0.5), Color(0.22, 0.21, 0.2), Vector3(-6, -25, 14))

# ------------------------------------------------------------------ the effects (flames, embers, smoke, light)

func _effects(f: Fire, spec: Dictionary) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f.pos.x * 31.0) + 7
	# flames + embers + halo: one MultiMesh
	var flames: Array = spec.flames
	var n_emb: int = spec.embers
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 1 + flames.size() + n_emb
	var k := 0
	var halo: float = spec.halo
	halo *= FLAME_SCALE
	mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(halo, halo * 0.85, 1.0)), Vector3(0, halo * 0.3, 0.2)))
	mm.set_instance_custom_data(k, Color(2.0, rng.randf(), 0, 0))
	k += 1
	for fl in flames:
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(fl[3] * FLAME_SCALE, fl[4] * FLAME_SCALE, 1.0)), Vector3(fl[0] * FLAME_SCALE, fl[1], fl[2])))
		mm.set_instance_custom_data(k, Color(0.0, rng.randf(), 0, 0))
		k += 1
	for i in n_emb:
		var s := rng.randf_range(0.09, 0.17)
		var top: float = rng.randf_range(2.5, 6.0) * (0.6 + 0.4 * (spec.smoke[1] / 14.0))
		var life := rng.randf_range(1.8, 3.4)
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(s, s, 1.0)), Vector3(0, spec.flames[0][1], 0)))
		mm.set_instance_custom_data(k, Color(1.0, float(i) / n_emb + rng.randf() * 0.03, top, life))
		k += 1
	var fm := MultiMeshInstance3D.new()
	fm.name = "Flames"
	fm.multimesh = mm
	f.flame_mat = ShaderMaterial.new()
	f.flame_mat.shader = _flame_shader
	fm.material_override = f.flame_mat
	fm.custom_aabb = AABB(Vector3(-8, -1, -6), Vector3(26, 20, 12))
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fm.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	f.fx.add_child(fm)
	# smoke column: one MultiMesh of N puffs, each a phase of the same cycle
	var sm: Array = spec.smoke
	var n_smoke: int = sm[2]
	var mm2 := MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.use_custom_data = true
	mm2.mesh = quad
	mm2.instance_count = n_smoke
	for i in n_smoke:
		var s: float = sm[0] * FLAME_SCALE * rng.randf_range(0.85, 1.2)
		mm2.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s, 1.0)), Vector3(0, float(spec.flames[0][1]) + 0.4, 0)))
		mm2.set_instance_custom_data(i, Color(float(i) / n_smoke, rng.randf_range(0.8, 1.25), rng.randf(), 0))
	var smi := MultiMeshInstance3D.new()
	smi.name = "Smoke"
	smi.multimesh = mm2
	f.smoke_mat = ShaderMaterial.new()
	f.smoke_mat.shader = _smoke_shader
	f.smoke_mat.set_shader_parameter("rise", sm[1])
	f.smoke_mat.set_shader_parameter("life", 6.5 + sm[1] * 0.28)
	f.smoke_mat.set_shader_parameter("opacity", minf(float(sm[3]) + 0.18, 0.85))
	f.smoke_mat.set_shader_parameter("growth", 3.0 + sm[0] * 0.5)
	f.smoke_mat.set_shader_parameter("tone", _tone(f.pos.x))
	if f.kind == "crater":
		f.smoke_mat.set_shader_parameter("low_col", Color(0.13, 0.12, 0.12))
		f.smoke_mat.set_shader_parameter("foot_col", Color(0.5, 0.2, 0.09))
	smi.material_override = f.smoke_mat
	smi.custom_aabb = AABB(Vector3(-10, -1, -8), Vector3(34, float(sm[1]) + 10.0, 16))
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	f.fx.add_child(smi)
	# the light: warm, no shadows, in front of the flames so it tints the faces the camera sees
	var li: Array = spec.light
	f.light = OmniLight3D.new()
	f.light.name = "FireLight"
	f.light.light_color = Color(1.0, 0.5, 0.2)
	f.energy = li[0] * LIGHT_GAIN
	f.light.light_energy = 0.0
	f.light.omni_range = li[1]
	f.light.omni_attenuation = 1.4
	f.light.shadow_enabled = false
	f.light.light_specular = 0.0
	f.light.position = Vector3(0.0, li[2], 1.8)
	f.fx.add_child(f.light)

# Smoke is unshaded: darken it where the scene is dark (the forest and the JZD are lit like night, the fields like sunset).
func _tone(x: float) -> float:
	if x < 1004.0:
		return 1.0
	match Part2.zone_id(Part2.route_x(x)):
		"forest": return 0.4
		"jzd": return 0.45
		"fields": return 0.8
		"zetor", "les3": return 0.85      # part 3 at dawn
	return 1.0

# ------------------------------------------------------------------ haze

func _add_haze(h: Array, p2: bool) -> void:
	var x: float = Part2.world_x(h[0]) if p2 else h[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 13.0) + 3
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	var bands := 4
	mm.instance_count = bands
	for i in bands:
		var len := rng.randf_range(16.0, 26.0)
		var hgt := rng.randf_range(1.6, 3.0)
		var y := rng.randf_range(0.6, 1.9)
		var z := rng.randf_range(-3.0, 3.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(len, hgt, 1.0)), Vector3(rng.randf_range(-3.0, 3.0), y, z)))
		mm.set_instance_custom_data(i, Color(float(i) / bands + rng.randf() * 0.1, 1.0 / rng.randf_range(55.0, 80.0), 44.0, rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Haze_%d" % int(h[0])
	mi.multimesh = mm
	mi.material_override = _haze_mat
	mi.position = Vector3(x, 0, h[1])
	mi.custom_aabb = AABB(Vector3(-32, -1, -8), Vector3(64, 8, 16))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visible = false
	add_child(mi)
	var p := Patch.new()
	p.x = x
	p.node = mi
	_patches.append(p)

# ------------------------------------------------------------------ per frame

func _live_hero() -> Node3D:
	var hero := Game.player as Node3D
	if hero == null or not is_instance_valid(hero) or level == null:
		return null
	if level.void_on or Game.state == Game.State.LOSE:
		return null
	if "arena" in hero and hero.arena:
		return null
	if not Game.part2 and hero.global_position.x < 0.5:
		return null
	return hero

func _process(delta: float) -> void:
	_t += delta                # raw, like the shader's TIME
	delta = minf(delta, 0.12)
	var hero := _live_hero()
	var hx := hero.global_position.x if hero != null else INF
	_live_now = hero != null
	for f in _fires:
		var d := absf(f.pos.x - hx)
		var want := hero != null and (d < RANGE_OFF if f.on else d < RANGE_ON)
		f.on = want
		var target := 1.0 if want else 0.0
		if f.fade != target:
			f.fade = move_toward(f.fade, target, delta / (1.2 if want else 0.8))
		var show := f.fade > 0.003
		if f.fx.visible != show:
			f.fx.visible = show
		if not show:
			continue
		f.flick = 0.92 + 0.11 * sin(_t * 11.3 + f.ph) + 0.07 * sin(_t * 23.9 + f.ph * 2.0) + 0.05 * sin(_t * 4.1 + f.ph * 3.0)
		f.light.light_energy = f.energy * f.fade * f.flick
		f.flame_mat.set_shader_parameter("fade", f.fade)
		f.flame_mat.set_shader_parameter("flicker", f.flick)
		f.smoke_mat.set_shader_parameter("fade", f.fade)
	var any := false
	for p in _patches:
		var near := hero != null and absf(p.x - hx) < HAZE_RANGE
		if p.node.visible != near:
			p.node.visible = near
		any = any or near
	if any:
		_lt_clock -= delta
		if _lt_clock <= 0.0:
			_lt_clock = 0.12
			_update_lights(hx)

# The lights nearest to the hero (burning first, then street lamps) go to the haze shader.
func _update_lights(hx: float) -> void:
	var cand: Array = []
	for f in _fires:
		if f.fade > 0.05:
			cand.append([absf(f.pos.x - hx) - 20.0, f.light.global_position + Vector3(0, 0.3, 0), f.light.light_color, f.energy * f.fade * f.flick * 0.5])
	for l in _lamps:
		if not is_instance_valid(l):
			continue
		var lamp := l as OmniLight3D
		if not lamp.is_visible_in_tree() or lamp.light_energy < 0.2:
			continue
		var gp := lamp.global_position
		var dx := absf(gp.x - hx)
		if dx < 40.0:
			cand.append([dx, gp, lamp.light_color, lamp.light_energy * 0.32])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	for i in LIGHTS:
		if i < cand.size():
			var c: Array = cand[i]
			var p: Vector3 = c[1]
			var col: Color = c[2]
			_lt_pos[i] = Vector4(p.x, p.y, p.z, c[3])
			_lt_col[i] = Vector4(col.r, col.g, col.b, 1.0)
		else:
			_lt_pos[i] = Vector4(0, -100, 0, 0)
			_lt_col[i] = Vector4(0, 0, 0, 0)
	_haze_mat.set_shader_parameter("lt_pos", _lt_pos)
	_haze_mat.set_shader_parameter("lt_col", _lt_col)

# ------------------------------------------------------------------ dev: screenshots at several x

func _dev_tour() -> void:
	var xs := ""
	var shot := ""
	var delay := 3.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fireshots="):
			xs = a.substr(12)
		elif a.begins_with("--fireshot="):
			shot = a.substr(11)
		elif a.begins_with("--shot-delay="):
			delay = float(a.substr(13))
	if xs == "" or shot == "":
		return
	var scene := get_tree().current_scene
	await get_tree().create_timer(delay + 1.5).timeout
	var player = scene.get("player")
	var cam = scene.get("cam")
	var sp = scene.get("spawner")
	if sp != null:
		sp.active = false
	for entry in xs.split(","):
		var sx := entry.get_slice("@", 0)      # "x" or "x@y": the floor to stand on (the inside of the tower)
		var sy := float(entry.get_slice("@", 1)) if "@" in entry else (ZoneLetiste.height_at(float(sx)) if Game.part2 else 0.0)
		for e in get_tree().get_nodes_in_group("enemy"):
			e.queue_free()
		if Game.part2:
			Part2.set_frame_b(float(sx) >= Part2.JUNCTION_X)
			cam.turn_finished = Part2.frame_b
		player.global_position = Vector3(Part2.world_x(float(sx)) if Game.part2 else float(sx), 0.05 + sy, 0.0)
		player.velocity = Vector3.ZERO
		cam.snap()
		await get_tree().create_timer(delay).timeout
		get_viewport().get_texture().get_image().save_png(shot.replace("%x", entry.replace("@", "_")))
		print("FIRESHOT %s draws=%d objects=%d lights_on=%d fps=%d" % [entry,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			_fires.filter(func(f: Fire) -> bool: return f.fx.visible).size(), int(Performance.get_monitor(Performance.TIME_FPS))])
	get_tree().quit()
