class_name Beams
extends Node3D
# Alien patrol saucers hovering over the route in the mid-ground (z -8 .. -19, 8-14 m up), each sweeping a searchlight: a soft additive
# shaft through the haze (shaders/beam_shaft.gdshader) and, for the two craft nearest the hero, a real shadowless SpotLight3D whose
# pool slides over facades, gardens and the street. The beam searches slowly (glides, pauses, glides on) and now and then one craft
# locks on the hero for a moment and drifts off again. Purely visual: nothing here touches gameplay.
# Pale in the part-1 daylight, stronger at dusk (fields) and properly dramatic in the night zones (forest, JZD).
#
# Occasionally (every 30-55 s) the sky behind the skyline has a light event of its own: a big saucer passing low with its underside
# glowing, or an illumination flare slowly sinking, which lights the clouds and the street and fades.
#
# Cheap by construction: four craft slots re-used along the route (a craft belongs to a slot every ~70 m and only exists while the
# hero is within ~90 m of it), 3 draw calls each, at most SPOTS + 1 real lights (2 spot pool + the flare's omni), no shadows.
# Nothing in the intro void, on the square's arena or in the house. Built from Level.build(): Beams.attach(self);
# switch it off with `-- --nobeams`. Dev: `-- --beamslock`, `-- --beamsflare`, `-- --beamspass` force that moment after ~2 s (screenshots).

const ENABLED := true

const CRAFT := 4                  # pooled craft
const SPOTS := 2                  # pooled real lights for the beams
const SLOT_GAP := 70.0            # route metres between craft slots
const WINDOW_IN := 86.0           # a slot gets a craft when the hero is this close ...
const WINDOW_OUT := 100.0         # ... and loses it beyond this
const LIGHT_RANGE := 45.0         # only beams this close to the hero get a SpotLight3D
const SAUCER_DIAMETER := 5.0
const FOREST_CRAFT_Y := 21.0      # base height of patrol craft over the forest zone (the treetops reach ~16 m)
const BEAM_RADIUS := 3.1          # at the far end
const SPOT_ENERGY := 16.0
const FLARE_ENERGY := 3.4
const SWEEP_SPEED := 3.2          # m/s the lit spot glides over the ground
const LOCK_SPEED := 8.0

enum S { SWEEP, PAUSE, LOCK_IN, LOCK_HOLD }

const TEAL := Color(0.62, 0.97, 1.0)
const VIOLET := Color(0.74, 0.52, 1.0)

static var inst: Beams

class Craft:
	var root: Node3D
	var saucer: MeshInstance3D
	var lens: MeshInstance3D
	var beam: MeshInstance3D
	var slot := -99999
	var base := Vector3.ZERO
	var pos := Vector3.ZERO
	var ph := 0.0
	var tint := TEAL
	var k := 0.0                  # 0..1 presence (fade in / out)
	var want := false
	var tp := Vector3.ZERO        # where the beam lands
	var vel := Vector3.ZERO
	var wp := Vector3.ZERO        # the next place it wants to look at
	var state := S.PAUSE
	var timer := 1.0
	var dirx := 1.0
	var flick := 1.0

class Spot:
	var light: SpotLight3D
	var owner_i := -1
	var k := 0.0

var level: Level
var _off := false
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _craft: Array[Craft] = []
var _spots: Array[Spot] = []
var _saucer_mesh: Mesh
var _saucer_bottom := -0.4
var _saucer_scale := 1.0
var _beam_mesh: ArrayMesh
var _quad: QuadMesh
var _shaft_mat: ShaderMaterial
var _glow_mat: ShaderMaterial
var _prop_mat: ShaderMaterial
var _live := false
var _zone_k := 0.5             # eased strength of the current zone
var _night := 0.0              # eased 0 day .. 1 night (flare colour, pass strength)
var _lock_cd := 20.0
var _force_lock := false
var _force_flare := false
var _force_pass := false

# sky events
var _ev_cd := 30.0
var _ev_kind := 0
var _ev_t := -1.0
var _ev_dur := 1.0
var _ev_dir := 1.0
var _ev_x := 0.0
var _ev_y := 0.0
var _pass_saucer: MeshInstance3D
var _pass_scale := 1.0
var _pass_bottom := 0.0
var _pass_lens: MeshInstance3D
var _pass_beam: MeshInstance3D
var _flare_core: MeshInstance3D
var _flare_halo: MeshInstance3D
var _flare_sky: MeshInstance3D
var _flare_light: OmniLight3D

static func attach(lvl: Level) -> void:
	if not ENABLED or "--nobeams" in OS.get_cmdline_user_args():
		return
	var b := Beams.new()
	b.name = "Beams"
	b.level = lvl
	b._force_lock = "--beamslock" in OS.get_cmdline_user_args()
	b._force_flare = "--beamsflare" in OS.get_cmdline_user_args()
	b._force_pass = "--beamspass" in OS.get_cmdline_user_args()
	b.add_to_group("level_code")
	lvl.add_child(b)
	b._build()
	inst = b

func _exit_tree() -> void:
	if inst == self:
		inst = null

# ------------------------------------------------------------------ build

func _build() -> void:
	_rng.seed = 19841
	_beam_mesh = _make_beam_mesh()
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = load("res://shaders/beam_shaft.gdshader")
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = load("res://shaders/beam_glow.gdshader")
	_prop_mat = ShaderMaterial.new()
	_prop_mat.shader = load("res://shaders/ambient_prop.gdshader")
	_saucer_mesh = Ambient.bake("drone")
	if _saucer_mesh == null:
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 0.3
		_saucer_mesh = sm
	var ab := _saucer_mesh.get_aabb()
	_saucer_scale = SAUCER_DIAMETER / maxf(maxf(ab.size.x, ab.size.z), 0.01)
	_saucer_bottom = ab.position.y * _saucer_scale
	for i in CRAFT:
		_craft.append(_make_craft())
	for i in SPOTS:
		var s := Spot.new()
		var l := SpotLight3D.new()
		l.shadow_enabled = false
		l.light_specular = 0.0
		l.spot_range = 30.0
		l.spot_angle = 14.0
		l.spot_angle_attenuation = 1.6
		l.spot_attenuation = 0.8
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		s.light = l
		_spots.append(s)
	_build_sky_events()
	_hide_all()

func _make_craft() -> Craft:
	var c := Craft.new()
	c.root = Node3D.new()
	c.root.visible = false
	add_child(c.root)
	c.saucer = MeshInstance3D.new()
	c.saucer.mesh = _saucer_mesh
	c.saucer.material_override = _prop_mat
	c.saucer.scale = Vector3.ONE * _saucer_scale
	c.saucer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.root.add_child(c.saucer)
	c.lens = _glow_node(0.0)
	c.root.add_child(c.lens)
	c.beam = MeshInstance3D.new()
	c.beam.mesh = _beam_mesh
	c.beam.material_override = _shaft_mat
	c.beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.beam.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 1.2, 2.4))
	c.beam.top_level = true       # placed in world space, independent of the craft's wobble
	c.root.add_child(c.beam)
	return c

func _glow_node(mode: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _quad
	m.material_override = _glow_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_instance_shader_parameter("glow_mode", mode)
	m.set_instance_shader_parameter("glow_power", 0.0)
	m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	return m

static func _make_beam_mesh() -> ArrayMesh:
	var seg := 16
	var rings := 10
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in rings + 1:
		var t := j / float(rings)
		var r := lerpf(0.05, 1.0, t)
		for i in seg + 1:
			var a := i / float(seg) * TAU
			v.append(Vector3(cos(a) * r, t, sin(a) * r))
			uv.append(Vector2(i / float(seg), t))
			n.append(Vector3(cos(a), -0.95, sin(a)).normalized())
	for j in rings:
		for i in seg:
			var a0 := j * (seg + 1) + i
			var a1 := a0 + 1
			var b0 := a0 + seg + 1
			var b1 := b0 + 1
			idx.append_array(PackedInt32Array([a0, b0, a1, a1, b0, b1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

func _build_sky_events() -> void:
	_pass_saucer = MeshInstance3D.new()
	var mother := Ambient.bake("mothership")
	_pass_saucer.mesh = mother if mother != null else _saucer_mesh
	_pass_saucer.material_override = _prop_mat
	var pab := _pass_saucer.mesh.get_aabb()
	_pass_scale = 18.0 / maxf(maxf(pab.size.x, pab.size.z), 0.01)
	_pass_bottom = pab.position.y * _pass_scale
	_pass_saucer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pass_saucer)
	_pass_lens = _glow_node(0.0)
	add_child(_pass_lens)
	_pass_beam = MeshInstance3D.new()
	_pass_beam.mesh = _beam_mesh
	_pass_beam.material_override = _shaft_mat
	_pass_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pass_beam.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 1.2, 2.4))
	add_child(_pass_beam)
	_flare_core = _glow_node(1.0)
	add_child(_flare_core)
	_flare_halo = _glow_node(0.0)
	add_child(_flare_halo)
	_flare_sky = _glow_node(2.0)
	add_child(_flare_sky)
	_flare_light = OmniLight3D.new()
	_flare_light.shadow_enabled = false
	_flare_light.light_specular = 0.0
	_flare_light.omni_range = 80.0
	_flare_light.omni_attenuation = 1.2
	_flare_light.light_energy = 0.0
	_flare_light.visible = false
	add_child(_flare_light)

func _hide_all() -> void:
	for c in _craft:
		c.root.visible = false
		c.k = 0.0
		c.slot = -99999
	for s in _spots:
		s.light.visible = false
		s.light.light_energy = 0.0
		s.owner_i = -1
		s.k = 0.0
	_end_event()

func _end_event() -> void:
	_ev_t = -1.0
	for n in [_pass_saucer, _pass_lens, _pass_beam, _flare_core, _flare_halo, _flare_sky]:
		(n as Node3D).visible = false
	_flare_light.visible = false
	_flare_light.light_energy = 0.0

# ------------------------------------------------------------------ where we are

func _hero_ok(hero: Node3D) -> bool:
	if level == null or level.void_on:
		return false
	if "arena" in hero and hero.arena:
		return false
	if Game.state == Game.State.LOSE:
		return false
	var hx := hero.global_position.x
	if Game.part2:
		return Part2.zone_id(Part2.route_x(hx)) != ""
	return hx >= 4.0 and hx < Level.SQ_X0 - 8.0

# strength of the beams in this place (0..1.5) and how night-like it is (0..1)
func _zone_values(rx: float) -> Vector2:
	if not Game.part2:
		return Vector2(0.85, 0.0)
	match Part2.zone_id(rx):
		"estate": return Vector2(0.62, 0.15)
		"industry": return Vector2(0.72, 0.2)
		"fields": return Vector2(0.95, 0.45)
		"forest": return Vector2(1.35, 1.0)
		"jzd": return Vector2(1.5, 1.0)
	return Vector2(0.5, 0.0)

static func _h(k: int, salt: float) -> float:
	return fposmod(sin(float(k) * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

func _slot_range() -> Vector2:
	return Vector2(1030.0, 1930.0) if Game.part2 else Vector2(26.0, Level.SQ_X0 - 30.0)

# ------------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	_t += delta
	delta = minf(delta, 0.1)
	var hero := Game.player as Node3D
	var ok := hero != null and is_instance_valid(hero) and _hero_ok(hero)
	if not ok:
		if _live:
			_hide_all()
			_live = false
		return
	var was_live := _live
	_live = true
	var hx := hero.global_position.x
	var rx := Part2.route_x(hx) if Game.part2 else hx
	var zv := _zone_values(rx)
	if not was_live:
		_zone_k = zv.x          # a jump into a zone (or the end of the intro) starts at its strength, no ramp
		_night = zv.y
	_zone_k = move_toward(_zone_k, zv.x, delta * 0.35)
	_night = move_toward(_night, zv.y, delta * 0.35)
	_assign_slots(rx)
	var hero_chest := hero.global_position + Vector3(0, 0.9, 0)
	_update_lock(delta, hero_chest, hx)
	for i in CRAFT:
		_update_craft(_craft[i], delta, hero_chest)
	_update_spots(delta, hero.global_position)
	_update_events(delta, hx)

func _assign_slots(rx: float) -> void:
	var rng := _slot_range()
	# release craft that are out of the window (or whose slot is gone)
	for c in _craft:
		if c.slot != -99999:
			var d := absf(_slot_route_x(c.slot) - rx)
			if d > WINDOW_OUT or not _slot_valid(c.slot, rng):
				c.want = false
		if not c.want and c.k <= 0.001 and c.slot != -99999:
			c.slot = -99999
			c.root.visible = false
	var kmin := int(floor((rx - WINDOW_IN) / SLOT_GAP))
	var kmax := int(ceil((rx + WINDOW_IN) / SLOT_GAP))
	for k in range(kmin, kmax + 1):
		if not _slot_valid(k, rng) or absf(_slot_route_x(k) - rx) > WINDOW_IN:
			continue
		var held := false
		for c in _craft:
			if c.slot == k and c.want:
				held = true
		if held:
			continue
		for c in _craft:
			if c.slot == -99999:
				_claim(c, k)
				break

func _slot_route_x(k: int) -> float:
	return k * SLOT_GAP + (_h(k, 1.0) - 0.5) * 26.0

func _slot_valid(k: int, rng: Vector2) -> bool:
	var x := _slot_route_x(k)
	if x < rng.x or x > rng.y:
		return false
	# the junction between the two frames of part 2 is not a place for anything
	if Game.part2 and absf(x - Part2.JUNCTION_X) < 25.0:
		return false
	return true

func _claim(c: Craft, k: int) -> void:
	c.slot = k
	c.want = true
	var rx := _slot_route_x(k)
	var wx := Part2.world_x(rx) if Game.part2 else rx
	c.base = Vector3(wx, 9.0 + _h(k, 2.0) * 4.0, -8.0 - _h(k, 3.0) * 8.0)
	# The forest conifers are 11-16 m tall: a craft at 9-13 m hung inside the canopy. There they cruise above the treetops (the beam still reaches the ground through the branches).
	if Game.part2 and (Part2.zone_id(rx - 10.0) == "forest" or Part2.zone_id(rx + 10.0) == "forest"):
		c.base.y = FOREST_CRAFT_Y + _h(k, 2.0) * 5.0
	c.ph = _h(k, 4.0) * TAU
	var violet := _h(k, 5.0) < (0.6 if _night > 0.5 else 0.35)
	c.tint = VIOLET if violet else TEAL
	c.pos = c.base
	c.tp = Vector3(wx + (_h(k, 6.0) - 0.5) * 20.0, 0.05, -2.0)
	c.wp = c.tp
	c.vel = Vector3.ZERO
	c.state = S.PAUSE
	c.timer = 0.5 + _h(k, 7.0) * 1.5
	c.dirx = 1.0 if _h(k, 8.0) > 0.5 else -1.0
	c.k = 0.0
	c.root.visible = true
	c.beam.set_instance_shader_parameter("beam_tint", Vector3(c.tint.r, c.tint.g, c.tint.b))
	c.beam.set_instance_shader_parameter("beam_seed", _h(k, 9.0) * 3.0)
	c.lens.set_instance_shader_parameter("glow_tint", Vector3(c.tint.r, c.tint.g, c.tint.b))

func _update_lock(delta: float, chest: Vector3, hx: float) -> void:
	_lock_cd -= delta
	if _force_lock and _t > 2.0:
		_force_lock = false
		_lock_cd = 0.0
	if _lock_cd > 0.0:
		return
	var best: Craft = null
	var bd := 34.0
	for c in _craft:
		if c.slot != -99999 and c.want and c.k > 0.8 and c.state != S.LOCK_IN and c.state != S.LOCK_HOLD:
			var d := absf(c.pos.x - hx)
			if d < bd:
				bd = d
				best = c
	if best == null:
		_lock_cd = 2.5
		return
	best.state = S.LOCK_IN
	best.timer = 0.0
	best.wp = chest
	_lock_cd = _rng.randf_range(24.0, 42.0)

func _pick_waypoint(c: Craft) -> void:
	var step := _rng.randf_range(6.0, 16.0)
	if _rng.randf() < 0.22:
		c.dirx = -c.dirx
	var x := c.tp.x + c.dirx * step
	var cx := c.base.x
	if absf(x - cx) > 22.0:                       # keep the search around its own stretch of street
		c.dirx = -signf(x - cx)
		x = cx + c.dirx * _rng.randf_range(4.0, 16.0)
	var z := _rng.randf_range(-9.0, 2.0)
	var y := 0.05 if z > -5.5 else _rng.randf_range(0.0, 3.8)     # sometimes the beam climbs a facade
	c.wp = Vector3(x, y, z)

func _update_craft(c: Craft, delta: float, chest: Vector3) -> void:
	if c.slot == -99999:
		return
	c.k = move_toward(c.k, 1.0 if c.want else 0.0, delta * 0.7)
	# the craft: a slow drift, a gentle bob, a bank into its sweep
	var w := _t
	c.pos = c.base + Vector3(sin(w * 0.11 + c.ph) * 6.0, sin(w * 0.65 + c.ph) * 0.3, sin(w * 0.08 + c.ph * 2.0) * 1.4)
	# the searching state machine
	match c.state:
		S.SWEEP:
			var to := c.wp - c.tp
			var dist := to.length()
			var want_v := to.normalized() * minf(SWEEP_SPEED, dist * 1.1 + 0.2)
			c.vel = c.vel.lerp(want_v, 1.0 - exp(-delta * 2.2))
			c.tp += c.vel * delta
			if dist < 0.7:
				c.state = S.PAUSE
				c.timer = _rng.randf_range(0.8, 2.6)
		S.PAUSE:
			c.vel = c.vel.lerp(Vector3.ZERO, 1.0 - exp(-delta * 3.0))
			c.tp += c.vel * delta
			c.tp += Vector3(sin(w * 3.1 + c.ph), 0.0, cos(w * 2.3 + c.ph)) * 0.01
			c.timer -= delta
			if c.timer <= 0.0:
				_pick_waypoint(c)
				c.state = S.SWEEP
		S.LOCK_IN:
			c.wp = chest
			var to2 := c.wp - c.tp
			var dist2 := to2.length()
			var want2 := to2.normalized() * minf(LOCK_SPEED, dist2 * 2.2 + 0.3)
			c.vel = c.vel.lerp(want2, 1.0 - exp(-delta * 5.0))
			c.tp += c.vel * delta
			c.timer += delta
			if dist2 < 0.9 or c.timer > 6.0:
				c.state = S.LOCK_HOLD
				c.timer = _rng.randf_range(1.0, 1.6)
		S.LOCK_HOLD:
			var to3 := chest - c.tp
			c.tp += to3 * (1.0 - exp(-delta * 7.0))
			c.tp += Vector3(sin(w * 23.0 + c.ph), sin(w * 31.0) * 0.5, cos(w * 19.0)) * 0.03      # a nervous tremble
			c.timer -= delta
			if c.timer <= 0.0:
				c.state = S.SWEEP
				c.dirx = 1.0 if _rng.randf() < 0.5 else -1.0
				c.wp = c.tp + Vector3(c.dirx * _rng.randf_range(9.0, 15.0), 0.0, _rng.randf_range(-6.0, 0.0))
				c.wp.y = 0.05
				c.vel = Vector3(c.dirx * 1.0, 0.0, 0.0)
	# soft flicker, never a hard blink
	c.flick = 0.93 + 0.07 * sin(w * 9.0 + c.ph) * sin(w * 4.3 + c.ph * 3.0)
	var power := c.k * _zone_k * c.flick
	var origin := c.pos + Vector3(0, _saucer_bottom + 0.1, 0)
	c.root.position = c.pos
	var look := (c.tp - origin)
	var bank := clampf(look.x * 0.01, -0.22, 0.22)
	c.saucer.rotation = Vector3(clampf(look.z * -0.004, -0.1, 0.1), w * 0.35 + c.ph, bank)
	c.lens.position = Vector3(0, _saucer_bottom + 0.1, 0)
	c.lens.scale = Vector3.ONE * (5.0 + 0.4 * sin(w * 1.7 + c.ph))
	c.lens.set_instance_shader_parameter("glow_power", 0.6 * power)
	# the shaft: apex at the saucer's underside, base at the lit spot
	var len := maxf(look.length(), 1.0)
	var y := look / len
	var xa := y.cross(Vector3(0, 0, 1))
	if xa.length() < 0.2:
		xa = y.cross(Vector3(1, 0, 0))
	xa = xa.normalized()
	var za := xa.cross(y)
	var r := BEAM_RADIUS * (1.0 + 0.12 * sin(w * 0.9 + c.ph)) * (1.15 if c.state == S.LOCK_HOLD else 1.0)
	c.beam.global_transform = Transform3D(Basis(xa * r, y * len, za * r), origin)
	c.beam.set_instance_shader_parameter("beam_power", 0.85 * power)
	c.beam.visible = power > 0.004

func _update_spots(delta: float, hero_pos: Vector3) -> void:
	# the two craft nearest the hero (within LIGHT_RANGE) own the real lights; a change fades out, hands over, fades in
	var cand: Array[int] = []
	for i in CRAFT:
		var c := _craft[i]
		if c.slot != -99999 and c.want and c.k > 0.3 and absf(c.pos.x - hero_pos.x) < LIGHT_RANGE:
			cand.append(i)
	cand.sort_custom(func(a: int, b: int) -> bool: return absf(_craft[a].pos.x - hero_pos.x) < absf(_craft[b].pos.x - hero_pos.x))
	var owned := {}
	for s in _spots:
		if s.owner_i >= 0:
			if cand.has(s.owner_i) and not owned.has(s.owner_i):
				owned[s.owner_i] = true
				s.k = move_toward(s.k, 1.0, delta * 1.6)
			else:
				s.k = move_toward(s.k, 0.0, delta * 2.0)
				if s.k <= 0.0:
					s.owner_i = -1
	for s in _spots:
		if s.owner_i < 0:
			for i in cand:
				if not owned.has(i):
					s.owner_i = i
					owned[i] = true
					s.k = 0.0
					break
		var l := s.light
		if s.owner_i < 0 or s.k <= 0.001:
			l.visible = false
			l.light_energy = 0.0
			continue
		var c := _craft[s.owner_i]
		var origin := c.pos + Vector3(0, _saucer_bottom + 0.1, 0)
		var dir := c.tp - origin
		var dist := maxf(dir.length(), 1.0)
		l.visible = true
		l.global_transform = Transform3D(Basis.looking_at(dir / dist, Vector3.UP if absf(dir.y / dist) < 0.95 else Vector3.RIGHT), origin)
		l.spot_range = dist + 7.0
		l.spot_angle = rad_to_deg(atan(BEAM_RADIUS / dist)) * 1.18
		l.light_color = c.tint.lerp(Color.WHITE, 0.25)
		var boost := 1.35 if c.state == S.LOCK_HOLD else 1.0
		l.light_energy = SPOT_ENERGY * _zone_k * s.k * c.k * c.flick * boost

# ------------------------------------------------------------------ light events in the sky

func _update_events(delta: float, hx: float) -> void:
	if _ev_t < 0.0:
		_ev_cd -= delta
		var go := _ev_cd <= 0.0 and Game.state == Game.State.PLAY
		if (_force_flare or _force_pass) and _t > 2.0:
			go = true
			_ev_kind = 1 if _force_flare else 0
			_force_flare = false
			_force_pass = false
		elif go:
			_ev_kind = (_ev_kind + 1) % 2 if _rng.randf() < 0.65 else _rng.randi() % 2
		if go:
			_start_event(hx)
		return
	_ev_t += delta
	if _ev_t >= _ev_dur:
		_end_event()
		_ev_cd = _rng.randf_range(30.0, 55.0)
		return
	if _ev_kind == 0:
		_step_pass(hx)
	else:
		_step_flare()

func _start_event(hx: float) -> void:
	_ev_t = 0.0
	_ev_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	if _ev_kind == 0:
		_ev_dur = 8.5
		_ev_x = hx
		_ev_y = _rng.randf_range(27.0, 35.0)
		var tint := VIOLET if (_night > 0.5 or _rng.randf() < 0.4) else TEAL
		var tv := Vector3(tint.r, tint.g, tint.b)
		_pass_lens.set_instance_shader_parameter("glow_tint", tv)
		_pass_beam.set_instance_shader_parameter("beam_tint", tv)
		_pass_beam.set_instance_shader_parameter("beam_seed", _rng.randf() * 3.0)
		_pass_saucer.visible = true
		_pass_lens.visible = true
		_pass_beam.visible = true
	else:
		_ev_dur = 16.0
		_ev_x = hx + _rng.randf_range(-30.0, 30.0)
		_ev_y = _rng.randf_range(32.0, 37.0)
		var warm := Color(1.0, 0.88, 0.66).lerp(Color(0.8, 1.0, 0.9), 0.0)
		_flare_core.set_instance_shader_parameter("glow_tint", Vector3(1.0, 0.93, 0.78))
		_flare_halo.set_instance_shader_parameter("glow_tint", Vector3(warm.r, warm.g * 0.9, warm.b * 0.8))
		_flare_sky.set_instance_shader_parameter("glow_tint", Vector3(0.95, 0.8, 0.62))
		_flare_light.light_color = warm
		_flare_core.visible = true
		_flare_halo.visible = true
		_flare_sky.visible = true
		_flare_light.visible = true

func _step_pass(hx: float) -> void:
	var u := _ev_t / _ev_dur
	var env := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.88, 1.0, u))
	var x := hx + _ev_dir * lerpf(-140.0, 140.0, u)
	var y := _ev_y + sin(_ev_t * 0.9) * 0.8
	var pos := Vector3(x, y, -88.0)
	_pass_saucer.position = pos
	_pass_saucer.scale = Vector3.ONE * _pass_scale * maxf(env, 0.01)
	_pass_saucer.rotation = Vector3(0, 0.0 if _ev_dir > 0.0 else PI, sin(_ev_t * 1.3) * 0.05)
	var bottom := pos + Vector3(0, _pass_bottom, 0)
	_pass_lens.position = bottom
	_pass_lens.scale = Vector3.ONE * 16.0
	_pass_lens.set_instance_shader_parameter("glow_power", 0.75 * env * lerpf(0.55, 1.0, _night))
	# a wide faint shaft raking down and forwards from its underside
	var tp := Vector3(x + _ev_dir * 14.0, 0.0, -84.0)
	var look := tp - bottom
	var len := look.length()
	var yv := look / len
	var xa := yv.cross(Vector3(0, 0, 1)).normalized()
	var za := xa.cross(yv)
	_pass_beam.global_transform = Transform3D(Basis(xa * 7.0, yv * len, za * 7.0), bottom)
	_pass_beam.set_instance_shader_parameter("beam_power", 0.5 * env * lerpf(0.5, 1.0, _night))

func _step_flare() -> void:
	var u := _ev_t / _ev_dur
	var env := smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.72, 1.0, u))
	env *= 0.9 + 0.1 * sin(_ev_t * 11.0) * sin(_ev_t * 6.1 + 1.0)       # an illumination round sputters a little
	var y := lerpf(_ev_y, 12.0, smoothstep(0.0, 1.0, u * 0.9 + 0.1 * u * u))
	var x := _ev_x + sin(_ev_t * 0.5) * 2.2 + _ev_dir * u * 6.0
	var pos := Vector3(x, y, -70.0)
	_flare_core.position = pos
	_flare_core.scale = Vector3.ONE * 8.0
	_flare_core.set_instance_shader_parameter("glow_power", env * 0.95)
	_flare_halo.position = pos
	_flare_halo.scale = Vector3.ONE * 36.0
	_flare_halo.set_instance_shader_parameter("glow_power", env * 0.32)
	_flare_sky.position = pos + Vector3(0, 0, -40.0)
	_flare_sky.scale = Vector3.ONE * 120.0
	_flare_sky.set_instance_shader_parameter("glow_power", env * lerpf(0.18, 0.27, _night))
	_flare_light.position = Vector3(x, y + 4.0, -20.0)
	_flare_light.light_energy = FLARE_ENERGY * env * lerpf(0.75, 1.1, _night)
