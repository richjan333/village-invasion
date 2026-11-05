class_name Dust
extends Node3D
# Air that moves: street dust and skittering leaves / paper scraps when a gust passes (part 1, the estate and the industrial zone),
# floating fluff in the fields, slow specks in the forest, and puffs of dust under the hero's feet.
#
# Cheap by construction, like Ambient: three MultiMeshes (soft dust, additive motes, cut-out scraps) = three draw calls in all, a few
# dozen CPU-driven quads, no shadows, no collision, depth writes off. Everything is recycled around the hero (a window of about
# +-20 m), nothing is spread over the 2 km level. Gusts use the SAME formula as shaders/wind.gdshaderinc (wind_gust), so a puff
# of dust leaves the road exactly when the hedges and grass lean in the same gust, and rolls along +X like the gust does.
# The JZD already has its own drifting straw (ZoneJzd), so the yard gets only the step puffs.
#
# Nothing is shown in the intro void (Kája inside his house), on the square's top-down arena or while the hero is in the house.
# Built from Level.build() by one line: Dust.attach(self); switch it off with `-- --nodust` (the old step bursts of the
# hero come back then). `-- --drawcalls` shows the draw-call count.

const ENABLED := true

enum Z { NONE, STREET, ESTATE, INDUSTRY, FIELDS, FOREST, JZD }

const WINDOW := 20.0            # half width (m) of the strip around the hero in which everything lives
const PUFFS := 56               # wind-lifted dust wisps
const STEPS := 14               # pooled puffs under the hero's feet
const SCRAPS := 9
const MOTES := 48
const SOFT_STRIDE := 16         # floats per MultiMesh instance: transform 12 + colour 4
const SCRAP_STRIDE := 20        # + custom data 4

static var inst: Dust
static var run_test := false       # dev: `-- --dustrun` holds "move_right" from t = 1 s so a screenshot shows the step puffs
static var force_gust := false     # dev: `-- --dustgust` blows a full gust all the time (screenshots), not in step with the plants

class Wisp:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var age := 99.0
	var life := 1.0
	var size := 0.5
	var grow := 1.0
	var rise := 0.0
	var peak := 0.2
	var col := Color.WHITE
	var wind := false           # follows the gust (street dust) or flies on its own (step puffs)
	var hop := 0.0
	var spin := 0.0
	var yaw := 0.0
	var roll := 0.0
	var shape := 0.0

var level: Level
var _off := false
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _zone := Z.NONE
var _gy := 0.05                 # last floor height under the hero
var _k_street := 0.0            # eased intensities, so crossing a zone border fades instead of popping
var _k_scrap := 0.0
var _k_fluff := 0.0
var _k_forest := 0.0
var _acc_dust := 0.0
var _acc_scrap := 0.0
var _next_step := 0
var _puffs: Array[Wisp] = []    # PUFFS wind dust, then STEPS step puffs
var _scraps: Array[Wisp] = []
var _motes: Array[Wisp] = []
var _soft_mm: MultiMesh
var _mote_mm: MultiMesh
var _scrap_mm: MultiMesh
var _soft_buf := PackedFloat32Array()
var _mote_buf := PackedFloat32Array()
var _scrap_buf := PackedFloat32Array()
var _soft_node: MultiMeshInstance3D
var _mote_node: MultiMeshInstance3D
var _scrap_node: MultiMeshInstance3D

static func attach(lvl: Level) -> void:
	if not ENABLED or "--nodust" in OS.get_cmdline_user_args():
		return
	force_gust = "--dustgust" in OS.get_cmdline_user_args()
	run_test = "--dustrun" in OS.get_cmdline_user_args()
	var d := Dust.new()
	d.name = "Dust"
	d.level = lvl
	d.process_mode = Node.PROCESS_MODE_ALWAYS     # the plants sway on shader TIME even in the pause menu: stay in step with them
	d.add_to_group("level_code")
	lvl.add_child(d)
	d._build()
	inst = d

func _exit_tree() -> void:
	if inst == self:
		inst = null

# ------------------------------------------------------------------ the shared breeze (CPU twin of wind_gust() in shaders/wind.gdshaderinc)

static func gust(x: float, z: float, t: float) -> float:
	return clampf(0.55 + 0.25 * sin(x * 0.045 - t * 0.9) + 0.20 * sin(x * 0.11 + z * 0.07 - t * 1.7), 0.0, 1.0)

# 0 in the calm, 1 at the top of a gust: dust only lifts in the stronger part of the gust.
static func strength(x: float, z: float, t: float) -> float:
	if force_gust:
		return 1.0
	return smoothstep(0.62, 0.95, gust(x, z, t))

# ------------------------------------------------------------------ build

func _build() -> void:
	_rng.seed = 1984
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var big := AABB(Vector3(-200, -20, -80), Vector3(4400, 60, 160))     # the quads live anywhere along the route: never frustum-culled by a stale box
	_soft_mm = _make_mm(quad, PUFFS + STEPS, false)
	_mote_mm = _make_mm(quad, MOTES, false)
	_scrap_mm = _make_mm(quad, SCRAPS, true)
	_soft_buf.resize((PUFFS + STEPS) * SOFT_STRIDE)
	_mote_buf.resize(MOTES * SOFT_STRIDE)
	_scrap_buf.resize(SCRAPS * SCRAP_STRIDE)
	_soft_node = _make_node("DustSoft", _soft_mm, "res://shaders/dust_soft.gdshader", big)
	_mote_node = _make_node("DustMotes", _mote_mm, "res://shaders/dust_mote.gdshader", big)
	_scrap_node = _make_node("DustScraps", _scrap_mm, "res://shaders/dust_scrap.gdshader", big)
	for i in PUFFS + STEPS:
		_puffs.append(Wisp.new())
	for i in SCRAPS:
		_scraps.append(Wisp.new())
	for i in MOTES:
		var m := Wisp.new()
		m.pos = Vector3(_rng.randf_range(-WINDOW, WINDOW), _rng.randf_range(0.3, 5.0), _rng.randf_range(-9.0, 3.0))
		m.size = _rng.randf_range(0.09, 0.18)
		m.spin = _rng.randf_range(1.2, 3.2)           # twinkle rate
		m.yaw = _rng.randf() * TAU                    # twinkle phase
		m.roll = _rng.randf() * TAU                   # bob phase
		m.peak = _rng.randf_range(0.5, 1.0)
		_motes.append(m)
	_hide_all()

func _make_mm(mesh: Mesh, count: int, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	return mm

func _make_node(node_name: String, mm: MultiMesh, shader_path: String, aabb: AABB) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.name = node_name
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load(shader_path)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = aabb
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	return mi

func _hide_all() -> void:
	_soft_node.visible = false
	_mote_node.visible = false
	_scrap_node.visible = false

# ------------------------------------------------------------------ hooks for the hero

# One step / landing puff at the hero's feet. Returns false when this system is not showing (off, intro void, arena),
# so the caller keeps its old burst. `heading` is the direction the hero runs in (+1 / -1), `power` 0..1.5 (step ~ 0.7, landing 1.3).
static func puff(pos: Vector3, heading: float, power: float, landing := false) -> bool:
	if inst == null or not inst._live():
		return false
	inst._step_puff(pos, heading, power, landing)
	return true

func _live() -> bool:
	return _zone != Z.NONE and _soft_node.visible

func _step_puff(pos: Vector3, heading: float, power: float, landing: bool) -> void:
	var street := _zone == Z.STREET or _zone == Z.ESTATE or _zone == Z.INDUSTRY
	var n := 2 if landing else 1
	for i in n:
		var w := _puffs[PUFFS + _next_step]
		_next_step = (_next_step + 1) % STEPS
		var side := 1.0 if i == 0 else -1.0
		var s := _rng.randf_range(0.85, 1.15)
		w.age = 0.0
		w.wind = false
		w.life = _rng.randf_range(0.5, 0.8) * (1.0 if street else 1.25)
		w.size = (0.26 if street else 0.34) * s * (0.8 + 0.3 * power) * (1.35 if landing else 1.0)
		w.grow = 2.6 if street else 3.0
		w.peak = (0.34 if street else 0.42) * clampf(power, 0.5, 1.2)
		w.rise = 0.22
		w.pos = pos + Vector3(-heading * 0.12 + (side * 0.15 if landing else 0.0), maxf(0.0, w.size * 0.34), _rng.randf_range(-0.06, 0.1))
		w.vel = Vector3(-heading * _rng.randf_range(0.3, 0.9) + (side * 1.1 if landing else 0.0), 0.0, 0.0)
		w.col = _ground_col()

func _ground_col() -> Color:
	var c: Color
	match _zone:
		Z.STREET, Z.ESTATE: c = Color(0.62, 0.59, 0.54)       # grey pavement dust (white would vanish on pale slabs)
		Z.INDUSTRY: c = Color(0.66, 0.63, 0.58)               # concrete and cinders
		Z.FIELDS: c = Color(0.80, 0.69, 0.52)                 # dry field earth
		Z.FOREST: c = Color(0.42, 0.41, 0.38)                 # dark forest litter
		_: c = Color(0.5, 0.46, 0.4)                         # the JZD yard
	return c

# ------------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	if run_test and _t > 1.0 and not Input.is_action_pressed("move_right"):
		Input.action_press("move_right")
	_t += delta                    # raw, like the shader's TIME: the gusts must stay in step with the plants
	delta = minf(delta, 0.12)
	var hero := Game.player as Node3D
	if hero == null or not is_instance_valid(hero) or level == null:
		_hide_all()
		_zone = Z.NONE
		return
	var hx := hero.global_position.x
	_zone = _pick_zone(hx, hero)
	if _zone == Z.NONE or Game.state == Game.State.LOSE:
		_hide_all()
		_zone = Z.NONE
		_reset_pools()
		return
	if hero is CharacterBody3D and (hero as CharacterBody3D).is_on_floor():
		_gy = hero.global_position.y
	_ease_intensities(delta)
	_soft_node.visible = true
	_scrap_node.visible = _k_scrap > 0.01 or _scraps.any(func(w: Wisp) -> bool: return w.age < w.life)
	_mote_node.visible = maxf(_k_fluff, _k_forest) > 0.01          # an idle layer costs no draw call
	var s := hx
	_update_dust(delta, s)
	_update_scraps(delta, s)
	_update_motes(delta, s)
	_write_soft()
	_write_scraps()
	_write_motes()

func _pick_zone(hx: float, hero: Node3D) -> int:
	if level.void_on:
		return Z.NONE
	if "arena" in hero and hero.arena:
		return Z.NONE
	if Game.part2:
		match Part2.zone_id(Part2.route_x(hx)):
			"estate": return Z.ESTATE
			"industry": return Z.INDUSTRY
			"fields": return Z.FIELDS
			"forest": return Z.FOREST
			"jzd": return Z.JZD
			"zetor", "pole3", "letiste": return Z.FIELDS      # part 3: seed fluff over the morning fields
			"les3": return Z.FOREST
		return Z.NONE
	if hx < 0.5 or hx >= Level.SQ_X0 - 8.0:
		return Z.NONE
	return Z.STREET

func _ease_intensities(delta: float) -> void:
	var st := 0.0
	var sc := 0.0
	var fl := 0.0
	var fo := 0.0
	match _zone:
		Z.STREET: st = 1.0; sc = 1.0
		Z.ESTATE: st = 0.7; sc = 0.6
		Z.INDUSTRY: st = 1.25; sc = 0.9
		Z.FIELDS: fl = 1.0
		Z.FOREST: fo = 1.0
	var r := 0.5 * delta
	_k_street = move_toward(_k_street, st, r)
	_k_scrap = move_toward(_k_scrap, sc, r)
	_k_fluff = move_toward(_k_fluff, fl, r)
	_k_forest = move_toward(_k_forest, fo, r)

func _reset_pools() -> void:
	for w in _puffs:
		w.age = 99.0
	for w in _scraps:
		w.age = 99.0
	_k_street = 0.0
	_k_scrap = 0.0
	_k_fluff = 0.0
	_k_forest = 0.0

# --- street dust

func _update_dust(delta: float, hx: float) -> void:
	# spawn: where the gust is strong enough, mostly upwind of the hero so the dust rolls into the picture from the left
	if _k_street > 0.01:
		_acc_dust += delta * 32.0 * _k_street
		var tries := 0
		while _acc_dust >= 1.0 and tries < 12:
			_acc_dust -= 1.0
			tries += 1
			var x := hx + _rng.randf_range(-WINDOW + 2.0, WINDOW * 0.6)
			var z := _rng.randf_range(-0.3, 6.0)          # pavement and road (the pavement ends about z 3)
			var s := strength(x, z, _t)
			if s < 0.1 or _rng.randf() > s + 0.15:
				continue
			_spawn_dust(x, z, s)
	for i in PUFFS:
		var w := _puffs[i]
		if w.age >= w.life:
			continue
		w.age += delta
		var s := strength(w.pos.x, w.pos.z, _t)
		var target := 7.0 * s * w.hop                     # w.hop = how light this wisp is
		w.vel.x = lerpf(w.vel.x, target, minf(delta * 2.2, 1.0))
		w.pos += Vector3(w.vel.x, w.rise * (0.4 + s), w.vel.z) * delta
		if absf(w.pos.x - hx) > WINDOW + 4.0:
			w.age = 99.0
	for i in STEPS:
		var w := _puffs[PUFFS + i]
		if w.age >= w.life:
			continue
		w.age += delta
		w.vel.x = lerpf(w.vel.x, 0.0, minf(delta * 3.0, 1.0))
		w.pos += Vector3(w.vel.x, w.rise, 0.0) * delta

func _spawn_dust(x: float, z: float, s: float) -> void:
	for i in PUFFS:
		var w := _puffs[i]
		if w.age < w.life:
			continue
		var big := _rng.randf() < 0.3
		w.age = 0.0
		w.wind = true
		w.life = _rng.randf_range(2.2, 3.6)
		w.size = _rng.randf_range(0.8, 1.4) * (1.5 if big else 1.0)
		w.grow = _rng.randf_range(1.6, 2.4)
		w.peak = _rng.randf_range(0.2, 0.32) * (0.55 + 0.45 * s) * (_zone_dust_tint())
		w.rise = _rng.randf_range(0.04, 0.16)
		w.hop = _rng.randf_range(0.55, 1.0)
		w.pos = Vector3(x, _gy + w.size * 0.3, z)
		w.vel = Vector3(0.0, 0.0, _rng.randf_range(-0.1, 0.1))
		w.col = _dust_col()
		return

func _zone_dust_tint() -> float:
	return 1.05 if _zone == Z.INDUSTRY else 1.0

func _dust_col() -> Color:
	var c := Color(0.78, 0.72, 0.62) if _zone != Z.INDUSTRY else Color(0.72, 0.68, 0.63)
	var v := _rng.randf_range(0.92, 1.05)
	return Color(c.r * v, c.g * v, c.b * v)

# --- leaves and paper scraps

func _update_scraps(delta: float, hx: float) -> void:
	if _k_scrap > 0.01:
		_acc_scrap += delta * 1.6 * _k_scrap
		var tries := 0
		while _acc_scrap >= 1.0 and tries < 3:
			_acc_scrap -= 1.0
			tries += 1
			var x := hx + _rng.randf_range(-WINDOW + 2.0, WINDOW * 0.5)
			var z := _rng.randf_range(0.2, 6.0)
			if strength(x, z, _t) > 0.2:
				_spawn_scrap(x, z)
	for w in _scraps:
		if w.age >= w.life:
			continue
		w.age += delta
		var s := strength(w.pos.x, w.pos.z, _t)
		var target := 4.2 * s * w.size * 6.0                 # light scraps outrun heavy ones
		w.vel.x = lerpf(w.vel.x, target, minf(delta * 1.8, 1.0))
		w.vel.z = lerpf(w.vel.z, 0.25 * s * sin(w.yaw * 3.0 + _t), minf(delta, 1.0))
		w.vel.y -= 9.0 * delta
		w.pos += w.vel * delta
		var floor_y := _gy + 0.02
		if w.pos.y <= floor_y:
			w.pos.y = floor_y
			# a hop whenever the wind has it: the faster, the higher
			if w.vel.x > 0.8 and _rng.randf() < 0.18 + 0.1 * s:
				w.vel.y = _rng.randf_range(0.7, 1.9) * minf(w.vel.x / 3.0, 1.4)
			else:
				w.vel.y = 0.0
		w.spin += delta * (1.0 + w.vel.x * 2.2)
		if absf(w.pos.x - hx) > WINDOW + 4.0:
			w.age = 99.0

func _spawn_scrap(x: float, z: float) -> void:
	for w in _scraps:
		if w.age < w.life:
			continue
		var kind := _rng.randf()
		w.age = 0.0
		w.life = _rng.randf_range(6.0, 10.0)
		w.shape = 0.0 if kind < 0.5 else (1.0 if kind < 0.85 else 2.0)
		w.size = _rng.randf_range(0.17, 0.26) if w.shape < 0.5 else _rng.randf_range(0.16, 0.28)
		match int(w.shape):
			0: w.col = [Color(0.55, 0.38, 0.17), Color(0.62, 0.45, 0.2), Color(0.45, 0.3, 0.14), Color(0.68, 0.52, 0.22)][_rng.randi() % 4]
			1: w.col = [Color(0.86, 0.83, 0.74), Color(0.78, 0.76, 0.68), Color(0.9, 0.86, 0.7)][_rng.randi() % 3]
			_: w.col = [Color(0.8, 0.28, 0.2), Color(0.3, 0.45, 0.7)][_rng.randi() % 2]
		w.pos = Vector3(x, _gy + 0.02, z)
		w.vel = Vector3.ZERO
		w.spin = _rng.randf() * TAU
		w.yaw = _rng.randf() * TAU
		w.roll = _rng.randf_range(0.6, 1.4)
		return

# --- floating motes (fields: sun-lit fluff, forest: slow specks)

func _update_motes(delta: float, hx: float) -> void:
	var k := maxf(_k_fluff, _k_forest)
	if k <= 0.01:
		return
	var windy := strength(hx, 0.0, _t)
	for m in _motes:
		var g := gust(m.pos.x, m.pos.z, _t)
		var drift_x := 0.12 + 1.6 * g * g if _k_fluff >= _k_forest else 0.04 + 0.25 * g
		m.pos.x += (drift_x * m.peak + 0.05 * sin(_t * 0.7 + m.roll)) * delta
		m.pos.y += (0.12 * sin(_t * 0.9 + m.roll) + (0.0 if _k_fluff >= _k_forest else -0.03)) * delta
		m.pos.z += 0.08 * sin(_t * 0.5 + m.yaw) * delta
		if _k_fluff >= _k_forest:
			m.pos.y += (0.08 + 0.12 * windy) * delta * sin(_t * 0.37 + m.yaw)   # fluff rises and sinks on the thermals
		if m.pos.x < hx - WINDOW:
			m.pos.x += WINDOW * 2.0
		elif m.pos.x > hx + WINDOW:
			m.pos.x -= WINDOW * 2.0
		if m.pos.y > 5.2:
			m.pos.y = 0.3
		elif m.pos.y < 0.25:
			m.pos.y = 5.0

# ------------------------------------------------------------------ buffers

static func _put(arr: PackedFloat32Array, i: int, stride: int, b: Basis, o: Vector3, c: Color) -> void:
	var k := i * stride
	arr[k] = b.x.x
	arr[k + 1] = b.y.x
	arr[k + 2] = b.z.x
	arr[k + 3] = o.x
	arr[k + 4] = b.x.y
	arr[k + 5] = b.y.y
	arr[k + 6] = b.z.y
	arr[k + 7] = o.y
	arr[k + 8] = b.x.z
	arr[k + 9] = b.y.z
	arr[k + 10] = b.z.z
	arr[k + 11] = o.z
	arr[k + 12] = c.r
	arr[k + 13] = c.g
	arr[k + 14] = c.b
	arr[k + 15] = c.a

func _write_soft() -> void:
	var dead := Basis.from_scale(Vector3(0.0, 0.0, 0.0))
	for i in _puffs.size():
		var w := _puffs[i]
		if w.age >= w.life:
			_put(_soft_buf, i, SOFT_STRIDE, dead, Vector3.ZERO, Color(0, 0, 0, 0))
			continue
		var f := w.age / w.life
		var env := smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.35, 1.0, f))      # in fast, out slowly
		var sz := w.size * (1.0 + (w.grow - 1.0) * sqrt(f))
		var stretch := 1.0 + 0.1 * absf(w.vel.x)                # a wisp blown along the road is drawn out
		var b := Basis.from_scale(Vector3(sz * stretch, sz * 0.5, 1.0))
		_put(_soft_buf, i, SOFT_STRIDE, b, w.pos, Color(w.col.r, w.col.g, w.col.b, w.peak * env))
	_soft_mm.buffer = _soft_buf

func _write_scraps() -> void:
	var dead := Basis.from_scale(Vector3(0.0, 0.0, 0.0))
	for i in _scraps.size():
		var w := _scraps[i]
		var k := i * SCRAP_STRIDE
		if w.age >= w.life:
			_put(_scrap_buf, i, SCRAP_STRIDE, dead, Vector3.ZERO, Color(0, 0, 0, 0))
			_scrap_buf[k + 16] = 0.0
			continue
		var f := w.age
		var sc := w.size * smoothstep(0.0, 0.35, f) * (1.0 - smoothstep(w.life - 0.9, w.life, f))
		var air := clampf((w.pos.y - _gy - 0.02) / 0.12, 0.0, 1.0)
		var moving := clampf(w.vel.x / 3.0, 0.0, 1.0)
		var tilt := (0.25 + 0.9 * air + 0.5 * moving) * sin(w.spin * w.roll)
		var b := Basis(Vector3.UP, w.yaw + 0.5 * sin(w.spin * 0.7)) * Basis(Vector3.RIGHT, -PI * 0.5 + tilt) * Basis(Vector3.BACK, 0.9 * air * sin(w.spin * 1.3))
		b = b.scaled_local(Vector3(sc, sc, sc))
		_put(_scrap_buf, i, SCRAP_STRIDE, b, w.pos, Color(w.col.r, w.col.g, w.col.b, 1.0))
		_scrap_buf[k + 16] = w.shape
		_scrap_buf[k + 17] = 0.0
		_scrap_buf[k + 18] = 0.0
		_scrap_buf[k + 19] = 0.0
	_scrap_mm.buffer = _scrap_buf

func _write_motes() -> void:
	var dead := Basis.from_scale(Vector3(0.0, 0.0, 0.0))
	var fluff := _k_fluff >= _k_forest
	var k := maxf(_k_fluff, _k_forest)
	var hx := (Game.player as Node3D).global_position.x
	var tint := Color(1.0, 0.86, 0.58) if fluff else Color(0.6, 0.78, 0.66)
	var gain := 0.9 if fluff else 0.5
	for i in _motes.size():
		var m := _motes[i]
		if k <= 0.01:
			_put(_mote_buf, i, SOFT_STRIDE, dead, Vector3.ZERO, Color(0, 0, 0, 0))
			continue
		var edge := 1.0 - smoothstep(WINDOW - 5.0, WINDOW, absf(m.pos.x - hx))
		var twinkle := 0.45 + 0.55 * pow(0.5 + 0.5 * sin(_t * m.spin + m.yaw), 2.0)
		var a := gain * m.peak * twinkle * edge * k
		var sz := m.size * (1.0 if fluff else 0.75)
		_put(_mote_buf, i, SOFT_STRIDE, Basis.from_scale(Vector3(sz, sz, 1.0)), Vector3(m.pos.x, _gy + m.pos.y, m.pos.z), Color(tint.r, tint.g, tint.b, a))
	_mote_mm.buffer = _mote_buf
