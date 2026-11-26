class_name FlightLevel
extends Node3D
# Part 3 "Čmelák", the flight (grey box prototype, docs/DESIGN_part3_talir.md §3.5–3.6).
# Owns the plane, the camera, the scenery, the enemies and pickups, bullets, orbs, spray puffs, beams, checkpoints and the landing.
# Runs on its own (scenes/tests/flight_test.tscn) and does not touch the walking game; plugging it into Main comes later.

signal landed_on_ship
signal section_changed(index: int)

const SPRAY_EVERY := 0.06
const PUFF_LIFE := 2.6
const PUFF_R0 := 0.8
const PUFF_R1 := 3.2
const BULLET_SPEED := 110.0
const BULLET_LIFE := 0.9
const BULLET_DMG := 10
const ORB_LIFE := 4.0
const ORB_DMG := 8
const CRASH_DMG := 15
const BOUNCE_DMG := 10
const CLEARANCE := 0.9        # plane belly above the floor
const RESPAWN_DELAY := 2.2
const DESPAWN_DX := 90.0

var plane: FlightPlane
var cam: Camera3D
var scenery: FlightScenery
var hud_text: Label
var hud_msg: Label
var hud_section: Label
var env: Environment
var _sky_mat: ShaderMaterial
var _sun_light: DirectionalLight3D
var enemies: Array[FlightEnemy] = []
var auto_spawn := true
var clock := 0.0              # drives the beam rhythm; tests may set it
var kills := 0
var section := -1
var checkpoint_x := 0.0
var go_arounds := 0
var bounces := 0
var down := false             # shot down, waiting for the respawn
var _spawn_i := 0
var _radio_i := 0      # next line of FlightRoute.RADIO
var _bullets: Array[Dictionary] = []
var orbs: Array[Dictionary] = []
var _puffs: Array[Dictionary] = []
var _puff_pool: Array[MeshInstance3D] = []
var _bullet_pool: Array[MeshInstance3D] = []
var _orb_pool: Array[MeshInstance3D] = []
var _spray_t := 0.0
var _beam_tick := 0.0
var _msg_left := 0.0
var _section_left := 0.0
var _down_left := 0.0
var _cam_y := 0.0
var finale_t := -1.0          # seconds since touchdown (-1: still flying): the closing shot of part 3
var _stop_x := 0.0
var _hatch: Node3D
var _hatch_rim: Array[MeshInstance3D] = []
var _hatch_lamps: Array[StandardMaterial3D] = []
var _hatch_shaft: MeshInstance3D
var _hatch_wands: Array[MeshInstance3D] = []      # two marshallers at the hatch's front corners wave the plane onto the lift
var _dev_cam := Vector2.ZERO      # dev screenshots: --flight-cam=back,up pulls the camera back and up (overviews of the ship and the sea)

func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	_ensure_actions()
	_build_world()
	plane = FlightPlane.new()
	plane.name = "Plane"
	add_child(plane)
	plane.hurt.connect(_on_hurt)
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 4000.0
	add_child(cam)
	cam.current = true
	_build_hud()
	reset_to(0.0, FlightRoute.ground(0.0) + 8.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--flight-cam="):
			var v := a.trim_prefix("--flight-cam=").split(",")
			_dev_cam = Vector2(float(v[0]), float(v[1]) if v.size() > 1 else 0.0)
	say("Míř myší, karabina střílí do všech stran. Shift = postřik.", 5.0)

# Puts the plane at route x / height with a clean sky: no enemies or shots, spawns continue from here.
func reset_to(x: float, y: float) -> void:
	for e in enemies:
		e.queue_free()
	enemies.clear()
	while not _bullets.is_empty():
		_drop(_bullets, _bullets.size() - 1, _bullet_pool)
	while not orbs.is_empty():
		_drop(orbs, orbs.size() - 1, _orb_pool)
	while not _puffs.is_empty():
		_drop(_puffs, _puffs.size() - 1, _puff_pool)
	plane.restore()
	plane.position = Vector3(x, y, 0.0)
	finale_t = -1.0
	plane.visible = true
	hud_text.visible = true
	if _hatch:
		_hatch.queue_free()
		_hatch = null
	down = false
	_spawn_i = 0
	while _spawn_i < FlightRoute.SPAWNS.size() and float(FlightRoute.SPAWNS[_spawn_i].x) < x:
		_spawn_i += 1
	_radio_i = 0
	while _radio_i < FlightRoute.RADIO.size() and float(FlightRoute.RADIO[_radio_i][0]) < x:
		_radio_i += 1
	section = -1
	_update_section()
	_cam_y = y
	_place_camera(1.0)

func spawn(kind: String, slot: Vector2) -> FlightEnemy:
	var e := FlightEnemy.new()
	var p := plane.position
	var at := Vector3(p.x + slot.x, p.y + slot.y, 0.0)
	var v := Vector2(FlightRoute.CRUISE, 0.0)
	match kind:
		"drone":
			at = Vector3(p.x + 40.0, p.y + slot.y + 6.0, 0.0)    # flies in from the right edge to its slot
		"saucer":
			v = Vector2(44.0, 0.0)
		"pickup":
			v = Vector2(28.0, -2.0)
	e.setup(kind, at, slot, v)
	add_child(e)
	enemies.append(e)
	return e

func _physics_process(delta: float) -> void:
	clock += delta
	if down:
		_down_left -= delta
		if _down_left <= 0.0:
			reset_to(checkpoint_x, FlightRoute.floor_y(checkpoint_x) + 12.0)
			plane.grant_immunity(1.5)
			say("Znovu od začátku úseku.", 2.0)
		_place_camera(delta)
		_update_hud(delta)
		return
	plane.read_player_input()
	if _reticle and not plane.bot and finale_t < 0.0 and DisplayServer.get_name() != "headless":      # (the closing shot keeps it hidden)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_reticle.position = get_viewport().get_mouse_position()
		_reticle.visible = true
	plane.step(delta)
	_apply_bounds()
	if plane.try_fire():
		_add_bullet()
	_spray(delta)
	if auto_spawn:
		while _spawn_i < FlightRoute.SPAWNS.size() and plane.position.x >= float(FlightRoute.SPAWNS[_spawn_i].x):
			var s: Dictionary = FlightRoute.SPAWNS[_spawn_i]
			spawn(String(s.kind), s.slot)
			_spawn_i += 1
	while _radio_i < FlightRoute.RADIO.size() and plane.position.x >= float(FlightRoute.RADIO[_radio_i][0]):
		say(String(FlightRoute.RADIO[_radio_i][1]), float(FlightRoute.RADIO[_radio_i][2]))
		_radio_i += 1
	_step_enemies(delta)
	_step_shots(delta)
	_step_puffs(delta)
	_beams(delta)
	_update_section()
	if plane.health <= 0 and not down:
		down = true
		_down_left = RESPAWN_DELAY
		say("Čmelák to schytal!", RESPAWN_DELAY)
	_place_camera(delta)
	_finale_tick(delta)
	scenery.update(cam.global_position, clock)
	_gap_tick()
	_dusk_tick()
	_update_hud(delta)

# Floor, ceiling, crashes, the deck and the go-around.
func _apply_bounds() -> void:
	var x := plane.position.x
	var top := FlightRoute.ceiling_y(x)
	if plane.position.y > top:
		plane.position.y = top
		plane.vy = minf(plane.vy, 0.0)
	var fl := FlightRoute.floor_y(x)
	if plane.position.y < fl + CLEARANCE:
		var on_deck := x >= FlightRoute.DECK_X0 and x <= FlightRoute.DECK_X1
		if plane.landed:
			if finale_t < FINALE_SINK_AT:      # (then the lift takes the plane down)
				plane.position.y = fl + CLEARANCE
		elif on_deck and plane.speed <= FlightRoute.LAND_SPEED and plane.vy >= -FlightRoute.LAND_SINK and x <= FlightRoute.DECK_X1 - 60.0:
			plane.position.y = fl + CLEARANCE
			plane.landed = true
			say("Dosednuto na talíři!", 2.5)
			_start_finale()
			landed_on_ship.emit()
		elif on_deck:
			plane.position.y = fl + CLEARANCE
			plane.vy = 7.0
			bounces += 1
			plane.take_damage(BOUNCE_DMG, "deck")
			say("Moc rychle! Zpomal (←) a klesej zvolna." if plane.speed > FlightRoute.LAND_SPEED else "Moc prudce! Klesej zvolna.", 2.5)
		elif FlightRoute.floor_hard(x):
			plane.position.y = fl + CLEARANCE
			plane.vy = 9.0
			plane.speed *= 0.85
			plane.crashes += 1
			plane.take_damage(CRASH_DMG, "ground")
			say("Au! Země je tvrdá.", 1.5)
		else:
			plane.position.y = fl + CLEARANCE
			plane.vy = maxf(plane.vy, 2.5)      # the cloud sea only lifts the plane back
	if not plane.landed and x > FlightRoute.DECK_X1 + 20.0:
		go_arounds += 1
		var keep := plane.health
		reset_to(FlightRoute.GO_AROUND_X, FlightRoute.DECK_Y + 30.0)
		plane.health = keep
		say("Přeletěl jsi palubu. Nový nájezd: zpomal a klesej!", 3.0)

func _spray(delta: float) -> void:
	if not plane.spraying:
		_spray_t = 0.0
		return
	_spray_t -= delta
	while _spray_t <= 0.0:
		_spray_t += SPRAY_EVERY
		var n := _take(_puff_pool, _puff_mesh)
		var at := plane.nozzle() + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), 0.0)
		n.position = at
		_puffs.append({"node": n, "pos": at, "vel": Vector3(plane.speed * 0.15, -0.8, 0.0), "age": 0.0})

func _step_puffs(delta: float) -> void:
	for i in range(_puffs.size() - 1, -1, -1):
		var p: Dictionary = _puffs[i]
		p.age += delta
		if p.age >= PUFF_LIFE:
			(p.node as Node3D).visible = false
			_puff_pool.append(p.node)
			_puffs.remove_at(i)
			continue
		p.pos += p.vel * delta
		p.vel *= 1.0 - 0.6 * delta
		var r := _puff_radius(p.age)
		var n: MeshInstance3D = p.node
		n.position = p.pos
		n.scale = Vector3.ONE * r
		for e in enemies:
			if not e.jammed and e.position.distance_to(p.pos) < r + e.radius:
				e.add_gunk(delta)

static func _puff_radius(age: float) -> float:
	return lerpf(PUFF_R0, PUFF_R1, sqrt(clampf(age / PUFF_LIFE, 0.0, 1.0)))

func _add_bullet() -> void:
	var n := _take(_bullet_pool, _bullet_mesh)
	var at := plane.muzzle()
	n.position = at
	var inherit := Vector3(plane.speed, plane.vy, 0.0)      # the bullet keeps the plane's own motion, whichever way Kája shoots
	_bullets.append({"node": n, "pos": at, "vel": plane.aim() * BULLET_SPEED + inherit, "age": 0.0})

func _step_shots(delta: float) -> void:
	for i in range(_bullets.size() - 1, -1, -1):
		var b: Dictionary = _bullets[i]
		var from: Vector3 = b.pos
		b.pos += b.vel * delta
		b.age += delta
		var hit := false
		for e in enemies:
			if e.kind != "pickup" and not e.dead and _segment_hits(from, b.pos, e.position, e.radius):
				e.take_hit(BULLET_DMG)
				hit = true
				break
		(b.node as Node3D).position = b.pos
		if hit or b.age > BULLET_LIFE:
			_drop(_bullets, i, _bullet_pool)
	for i in range(orbs.size() - 1, -1, -1):
		var o: Dictionary = orbs[i]
		o.pos += o.vel * delta
		o.age += delta
		(o.node as Node3D).position = o.pos
		if o.pos.distance_to(plane.position) < 1.1:
			plane.take_damage(ORB_DMG, "orb")
			_drop(orbs, i, _orb_pool)
		elif o.age > ORB_LIFE:
			_drop(orbs, i, _orb_pool)

func _step_enemies(delta: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		var shot := e.step(delta, plane)
		if not shot.is_empty():
			var n := _take(_orb_pool, _orb_mesh)
			n.position = shot.pos
			orbs.append({"node": n, "pos": shot.pos, "vel": shot.vel, "age": 0.0})
		var d := e.position.distance_to(plane.position)
		if e.kind == "pickup":
			if d < e.radius + 1.8:      # barrels are easy to catch
				plane.refill()
				say("Chemie doplněna.", 1.5)
				e.dead = true
		elif not e.dead and not e.jammed and d < e.radius + 1.0:
			plane.take_damage(FlightEnemy.RAM_DMG, "ram")
			e.dead = true
		var fallen := e.jammed and (e.position.y < FlightRoute.floor_y(e.position.x) or e.gunk > 0.0 and e.position.y < plane.position.y - 30.0)
		var gone := absf(e.position.x - plane.position.x) > DESPAWN_DX or e.position.y > FlightRoute.ceiling_y(e.position.x) + 40.0
		if e.dead or fallen or gone:
			if (e.dead or fallen) and e.kind != "pickup":
				kills += 1
			e.queue_free()
			enemies.remove_at(i)

func _beams(delta: float) -> void:
	_beam_tick = maxf(_beam_tick - delta, 0.0)
	for b in FlightRoute.BEAMS:
		if absf(plane.position.x - float(b.x)) < FlightRoute.BEAM_WIDTH * 0.5 + 1.0 and plane.position.y > FlightRoute.CLOUD_DECK_Y:
			if FlightRoute.beam_state(b, clock) == 2 and _beam_tick <= 0.0:
				_beam_tick = 0.5
				plane.take_damage(FlightRoute.BEAM_DMG, "beam", true)
				say("Paprsek! Počkej, až zhasne.", 1.2)

func _update_section() -> void:
	var i := FlightRoute.section_index(plane.position.x)
	if i == section:
		return
	section = i
	checkpoint_x = float(FlightRoute.SECTIONS[i].x0)
	hud_section.text = String(FlightRoute.SECTIONS[i].name)
	_section_left = 3.0
	match String(FlightRoute.SECTIONS[i].id):
		"fields":
			env.fog_density = 0.0009      # (0.0015 washed the fields out to pastel; 0.0011 still read as an overcast morning)
			env.fog_light_color = Color(0.75, 0.82, 0.9)
		"clouds":
			env.fog_density = 0.0038      # (0.0055 left a white-out with the ground gone)
			env.fog_light_color = Color(0.86, 0.88, 0.9)
		"ship":
			env.fog_density = 0.0008
			env.fog_light_color = Color(0.95, 0.85, 0.75)
	section_changed.emit(i)

# The flight runs from morning into dusk: from the clouds on the sky warms, the sun light goes orange and the fog follows. The mother ship floats
# in the cloud sea under a dusk sky (the shader's `space` stays 0: no stars, no planet).
# In a gap in the clouds the fog thins so the land below shows sharp and sunlit (0.0038 is the cloud itself).
func _gap_tick() -> void:
	if section == 1:
		env.fog_density = lerpf(0.0038, 0.0011, FlightRoute.gap_open(plane.position.x))

func _dusk_tick() -> void:
	var d := smoothstep(3000.0, 5200.0, plane.position.x)
	_sky_mat.set_shader_parameter("top_color", Color(0.26, 0.5, 0.88).lerp(Color(0.27, 0.3, 0.6), d))
	_sky_mat.set_shader_parameter("horizon_color", Color(0.74, 0.83, 0.92).lerp(Color(1.0, 0.6, 0.38), d))
	_sky_mat.set_shader_parameter("ground_color", Color(0.7, 0.68, 0.6).lerp(Color(1.0, 0.6, 0.38), d))
	_sky_mat.set_shader_parameter("space", 0.0)
	_sky_mat.set_shader_parameter("dusk", d)      # the shader's dusk: burning horizon, rose, indigo, the sun's glow, lit streaks of high cloud
	_sky_mat.set_shader_parameter("sun_dir", Vector3(0.37, 0.03, -0.93))
	_sun_light.light_color = Color(1.0, 0.94, 0.84).lerp(Color(1.0, 0.56, 0.3), d)
	_sun_light.rotation_degrees = Vector3(lerpf(-38.0, -14.0, d), lerpf(-30.0, -10.0, d), 0.0)      # the low sun skims the cloud tops
	env.ambient_light_energy = lerpf(0.8, 0.6, d)
	if d > 0.0:
		env.fog_light_color = Color(0.86, 0.88, 0.9).lerp(Color(0.82, 0.56, 0.62), d)      # the distance goes rose-violet, not beige
		env.fog_sky_affect = lerpf(0.08, 0.0, d)      # the rose fog laid over the sky paled the burning horizon into pastel
		if section == 2:
			env.fog_density = lerpf(0.0008, 0.0006, d)      # (0.0013 whitened the whole cloud sea into one cream sheet)
		env.adjustment_enabled = true      # filmic tonemapping greys the dusk colours; give them back some punch
		env.adjustment_saturation = lerpf(1.0, 1.12, d)
		env.adjustment_contrast = lerpf(1.0, 1.05, d)

# The closing shot of part 3 (2026-11-26, Rich: "závěrečný záběr přistání"; it cut to black 2.5 s after touchdown): the plane rolls out, the
# camera draws back and up to a wide shot of the deck in the dusk, a hatch lights up round the plane, the warning lamps blink and the lift
# takes the plane down into the ship, a cyan glow rising from the shaft. Part3Flight fades to black after FINALE_LEN.
const FINALE_HATCH_AT := 1.6
const FINALE_SINK_AT := 3.4
const FINALE_LEN := 7.5
const HATCH_SIZE := Vector2(17.0, 13.0)      # x by z; the deck's front edge is at z 6

func _start_finale() -> void:
	finale_t = 0.0
	_stop_x = plane.position.x + plane.speed * plane.speed / 18.0      # where the roll-out ends (FlightPlane.step brakes at 9 m/s²)
	hud_text.visible = false
	if _reticle:
		_reticle.visible = false
	for e in enemies:
		e.queue_free()
	enemies.clear()
	_build_hatch()

func _build_hatch() -> void:
	if _hatch:
		_hatch.queue_free()
	_hatch_rim.clear()
	_hatch_lamps.clear()
	_hatch = Node3D.new()
	_hatch.position = Vector3(_stop_x, FlightRoute.DECK_Y, -0.5)
	add_child(_hatch)
	var rim := FlightScenery._flat(Color(0.3, 1.0, 0.85), 3.0)
	var hx := HATCH_SIZE.x * 0.5
	var hz := HATCH_SIZE.y * 0.5
	for e in [[Vector3(0, 0.1, -hz), Vector3(HATCH_SIZE.x, 0.12, 0.35)], [Vector3(0, 0.1, hz), Vector3(HATCH_SIZE.x, 0.12, 0.35)],
			[Vector3(-hx, 0.1, 0), Vector3(0.35, 0.12, HATCH_SIZE.y)], [Vector3(hx, 0.1, 0), Vector3(0.35, 0.12, HATCH_SIZE.y)]]:
		var b := FlightPlane._box(_hatch, e[0], e[1], rim)
		b.visible = false
		_hatch_rim.append(b)
	for cx in [-hx - 0.8, hx + 0.8]:      # warning lamps on the corners
		for cz in [-hz, hz - 0.6]:
			var m := FlightScenery._flat(Color(1.0, 0.5, 0.1), 0.01)      # (glow 0 leaves emission off; the tick drives it)
			FlightPlane._box(_hatch, Vector3(cx, 0.4, cz), Vector3(0.7, 0.8, 0.7), m)
			_hatch_lamps.append(m)
	_hatch_wands.clear()
	var wand := FlightScenery._flat(Color(1.0, 0.45, 0.1), 4.0)
	for side: float in [-1.0, 1.0]:      # the deck crew at the hatch (the landing lane is free now)
		var crew := FlightScenery._fit_model("runner", 1.0)
		if crew == null:
			break
		crew.position += Vector3(side * (hx + 2.4), 1.15, hz - 1.5)
		crew.rotation_degrees.y = -side * 35.0
		_hatch.add_child(crew)
		for arm: float in [-1.0, 1.0]:
			var wd := FlightPlane._box(_hatch, Vector3(side * (hx + 2.4) + arm * 0.55, 2.6, hz - 1.0), Vector3(0.14, 0.9, 0.14), wand)
			_hatch_wands.append(wd)
	var hole := MeshInstance3D.new()      # the open shaft: dark, drawn over everything that sinks below the deck
	var pm := PlaneMesh.new()
	pm.size = HATCH_SIZE
	hole.mesh = pm
	hole.position.y = 0.1      # over the deck's stripes and chevrons (up to +0.07)
	hole.material_override = FlightScenery._flat(Color(0.02, 0.07, 0.09), 0.0)
	hole.visible = false
	hole.name = "Hole"
	_hatch.add_child(hole)
	_hatch_shaft = MeshInstance3D.new()      # the cyan glow rising out of it
	var q := QuadMesh.new()
	q.size = Vector2(HATCH_SIZE.x, 22.0)
	_hatch_shaft.mesh = q
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = RouteLife._puff()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_color = Color(0.3, 1.0, 0.85, 0.0)
	sm.disable_fog = true
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_hatch_shaft.material_override = sm
	_hatch_shaft.position = Vector3(0.0, 6.0, 0.5)
	_hatch.add_child(_hatch_shaft)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.4, 1.0, 0.9)
	glow.light_energy = 0.0
	glow.omni_range = 26.0
	glow.position.y = 3.0
	glow.name = "Glow"
	_hatch.add_child(glow)

func _finale_tick(delta: float) -> void:
	if finale_t < 0.0:
		return
	finale_t += delta
	var t := finale_t
	var lit := t >= FINALE_HATCH_AT
	for b in _hatch_rim:
		b.visible = lit and (t > FINALE_HATCH_AT + 0.6 or fmod(t, 0.2) < 0.12)      # the rim flickers on
	for i in _hatch_lamps.size():
		_hatch_lamps[i].emission_energy_multiplier = (4.0 if fmod(t * 2.5 + i * 0.5, 1.0) < 0.5 else 0.2) if lit else 0.0
	for i in _hatch_wands.size():      # wands crossing over the head, then pointing down at the lift
		var arm := -1.0 if i % 2 == 0 else 1.0
		var swing := 40.0 + 35.0 * sin(t * 5.0) if t < FINALE_SINK_AT else 150.0
		_hatch_wands[i].rotation_degrees.z = -arm * swing
	var sink := smoothstep(FINALE_SINK_AT, FINALE_SINK_AT + 3.2, t)
	if t >= FINALE_SINK_AT:
		plane.speed = 0.0
		plane.position.y = FlightRoute.DECK_Y + CLEARANCE - sink * 5.5      # deep enough to vanish under the hole (14 m showed a wing tip under the deck)
		plane.visible = sink < 0.97
	(_hatch.get_node("Hole") as MeshInstance3D).visible = t >= FINALE_SINK_AT + 0.15
	var g := smoothstep(FINALE_SINK_AT, FINALE_SINK_AT + 1.5, t)
	(_hatch_shaft.material_override as StandardMaterial3D).albedo_color.a = 0.45 * g
	(_hatch.get_node("Glow") as OmniLight3D).light_energy = 2.5 * g
	# the camera: from the chase position back and up to a wide shot of the deck, looking down at the hatch
	var f := smoothstep(0.0, 3.6, t)
	var wide := Vector3(_stop_x + 16.0, FlightRoute.DECK_Y + 24.0, 62.0)
	var look := Vector3(_stop_x - 4.0, FlightRoute.DECK_Y + 2.0, -6.0)
	var wide_b := Basis.looking_at(look - wide, Vector3.UP)
	cam.position = cam.position.lerp(wide, f)
	cam.basis = Basis(cam.basis.get_rotation_quaternion().slerp(wide_b.get_rotation_quaternion(), f))

func _place_camera(delta: float) -> void:
	var p := plane.position
	var t := 1.0 - exp(-4.0 * delta)
	_cam_y = lerpf(_cam_y, p.y + 1.5, t)
	cam.position = Vector3(p.x + 9.0 + (plane.speed - FlightRoute.CRUISE) * 0.25, _cam_y + _dev_cam.y, 32.0 + _dev_cam.x)
	cam.rotation_degrees = Vector3(-4.0, 0.0, 0.0)

func say(text: String, seconds: float) -> void:
	hud_msg.text = text
	_msg_left = seconds
	HudStyle.fit(hud_msg, 1300.0)      # the strip shrinks round its text instead of spanning the screen

func _on_hurt(_amount: int, _why: String) -> void:
	pass

func _update_hud(delta: float) -> void:
	hud_text.text = "ZDRAVÍ  %d %%\nKARABINA  %s\nCHEMIE  %d %%\nRYCHLOST  %d km/h   VÝŠKA  %d m" % [
		plane.health, "přebíjí…" if plane.reloading else "%d / %d" % [plane.ammo, FlightPlane.CLIP],
		int(plane.tank), int(plane.speed * 3.6), int(plane.position.y - FlightRoute.floor_y(plane.position.x))]
	_msg_left -= delta
	hud_msg.visible = _msg_left > 0.0
	_section_left -= delta
	hud_section.visible = _section_left > 0.0

static func _segment_hits(a: Vector3, b: Vector3, c: Vector3, r: float) -> bool:
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return (a + ab * t).distance_to(c) < r

func _drop(list: Array[Dictionary], i: int, pool: Array[MeshInstance3D]) -> void:
	var n: MeshInstance3D = list[i].node
	n.visible = false
	pool.append(n)
	list.remove_at(i)

func _take(pool: Array[MeshInstance3D], make: Callable) -> MeshInstance3D:
	var n: MeshInstance3D = pool.pop_back() if not pool.is_empty() else make.call()
	n.visible = true
	n.scale = Vector3.ONE
	return n

func _puff_mesh() -> MeshInstance3D:
	return _pooled(0.5, Color(0.75, 0.85, 0.6, 0.45), false)

func _bullet_mesh() -> MeshInstance3D:
	return _pooled(0.12, Color(1.0, 0.9, 0.5), true)

func _orb_mesh() -> MeshInstance3D:
	return _pooled(0.35, Color(0.4, 1.0, 0.6), true)

var _pool_mats := {}
func _pooled(r: float, c: Color, glow: bool) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 4
	n.mesh = s
	if not _pool_mats.has(c):
		var m := FlightScenery._flat(c, 2.5 if glow else 0.0)
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool_mats[c] = m
	n.material_override = _pool_mats[c]
	add_child(n)
	return n

func _build_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()      # shaders/flight_sky.gdshader: the day gradient, then space with stars and the planet's limb
	sm.shader = load("res://shaders/flight_sky.gdshader")
	sky.sky_material = sm
	_sky_mat = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.08      # a clear summer morning: 0.2 greyed the blue sky
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	add_child(sun)
	_sun_light = sun
	scenery = FlightScenery.new()
	scenery.name = "Scenery"
	add_child(scenery)
	scenery.build()

# The same yellow reticle as on foot (Hud._draw_reticle), because the carbine now follows the mouse.
class Reticle extends Control:
	func _draw() -> void:
		var c := Color(1.0, 0.9, 0.15, 1.0)
		var d := Color(0.0, 0.0, 0.0, 0.9)
		for pass_i in 2:
			var col := d if pass_i == 0 else c
			var w := 7.0 if pass_i == 0 else 3.5
			draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 36, col, w, true)
			for a in 4:
				var v := Vector2.RIGHT.rotated(a * PI * 0.5)
				draw_line(v * 25.0, v * 38.0, col, w, true)
		draw_circle(Vector2.ZERO, 6.0, d)
		draw_circle(Vector2.ZERO, 3.8, c)

var _reticle: Reticle

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_reticle = Reticle.new()
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_reticle)
	hud_text = HudStyle.strip(_hud_label(28, Vector2(24, 24)), 28, Color(0.8, 1.0, 0.9))
	layer.add_child(hud_text)
	hud_msg = HudStyle.strip(_hud_label(32, Vector2(0, 0)), 32, Color(0.95, 0.98, 1.0))
	hud_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_msg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud_msg.position.y = 24.0
	hud_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_msg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(hud_msg)
	hud_section = _hud_label(66, Vector2(0, 0))
	hud_section.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud_section.position.y = 90.0
	hud_section.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_section.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(hud_section)

static func _hud_label(size: int, at: Vector2) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 9)
	return l

# Flight controls next to the game's own (GameInput keeps move/shoot/reload): W/S or the stick for height, Shift / right mouse / LB to spray.
static func _ensure_actions() -> void:
	var defs := {
		"fly_up": [KEY_W, KEY_UP],
		"fly_down": [KEY_S, KEY_DOWN],
		"spray": [KEY_SHIFT, KEY_Q],
	}
	if InputMap.has_action("spray"):
		return
	for a in defs:
		InputMap.add_action(a, 0.25)
		for k in defs[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	var pad := {"fly_up": -1.0, "fly_down": 1.0}
	for a in pad:
		var j := InputEventJoypadMotion.new()
		j.axis = JOY_AXIS_LEFT_Y
		j.axis_value = pad[a]
		InputMap.action_add_event(a, j)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("spray", m)
	var lb := InputEventJoypadButton.new()
	lb.button_index = JOY_BUTTON_LEFT_SHOULDER
	InputMap.action_add_event("spray", lb)
