class_name SideStreetLife
extends Node3D
# The invasion in one side street (milestone 4), so the four mouths between the houses do not repeat the same back-and-forth loop. Each street plays its own
# little scene on a loop; the action runs ACROSS the street where it can, because the camera sees that in profile:
#   0 crossfire  two neighbours on the left pavement shoot at an alien that dashes out between the cars; bolts both ways, muzzle flashes, ducking, hit flinches
#   1 abduction  the saucer's beam lifts a neighbour, spinning, up to the hull; a gunner on the pavement keeps shooting at the saucer
#   2 chase      a neighbour sprints deep into the street with an alien on his heels, dives through a garden gate; the alien overshoots, roars and comes back
#   3 hunt       a drone sweeps the street low with a searchlight, neighbours run ahead of it and turn when it turns
# Nothing here is baked into scenes/scenery.tscn and nothing counts as a villager (Game.npcs_*). Everything idles unless the hero is near (ACTIVE_M).

const ACTIVE_M := 55.0
const SIDE_HALF := Level.SIDE_HALF
const SIDE_OUT := Level.SIDE_OUT
const BOLT_ALIEN := Color(1.0, 0.25, 0.75)
const BOLT_HUMAN := Color(1.0, 0.85, 0.4)
const VARIANTS := 4

var gx := 0.0
var variant := 0
var beam_pos := Vector3.ZERO      # where the saucer's beam touches the ground (variant 1)
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _bolts: Array = []
var _fired: Dictionary = {}      # one-shot events of the current loop: key -> true
var _prev_t := 0.0
var _w := {}                      # named walkers of the scene
var _flash_cd := 0.0
var _activated := false           # the walkers are hidden until the hero first comes near (see _build)
var _xt := 0.0                    # free-running clock of the crossing aliens and the people behind the fences (variant 0)

# The streets are 82.8 m apart along the suburb: they play the scenes in route order (the first one a crossfire); the odd one in the town edge repeats one.
static func variant_for(street_x: float) -> int:
	return int(floorf(street_x / 82.8)) % VARIANTS

static func attach(level: Node3D, street_x: float, beam_at := Vector3.ZERO) -> SideStreetLife:
	var s := SideStreetLife.new()
	s.name = "SideStreetLife%d" % int(street_x)
	s.gx = street_x
	s.variant = variant_for(street_x)
	s.beam_pos = beam_at if beam_at != Vector3.ZERO else Vector3(street_x, 0.0, -34.0)
	s._rng.seed = int(street_x * 10.0) + 31
	level.add_child(s)
	s._build()
	return s

# ------------------------------------------------------------------ walkers

func _pick() -> String:
	return Level.VILLAGERS[_rng.randi() % Level.VILLAGERS.size()]

# Panicking neighbour: the baked textured Tripo sprint pose (one mesh), moved by rocking, leaning and bobbing.
func _panic() -> Dictionary:
	var holder := Node3D.new()
	var m := Art.model(_pick() + "_panic", true)
	if m == null:
		return {}
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(m)
	add_child(holder)
	return {"holder": holder, "model": m, "kind": "panic"}

# Armed neighbour: the rigged aim model with its gun; the legs stay put, the gun swings between the aim angles.
func _gunner() -> Dictionary:
	var holder := Node3D.new()
	var m := Art.model(_pick(), true, true)
	if m == null:
		return {}
	Art.set_civilian_pose(m, false)
	holder.add_child(m)
	add_child(holder)
	var gun := m.get_node_or_null("GunPivot") as Node3D
	var arm_b := m.get_node_or_null("ArmB") as Node3D
	return {"holder": holder, "model": m, "gun": gun, "arm_b": arm_b, "kind": "gunner", "aim": 0.08, "kick": 0.0, "duck": 0.0}

func _alien(kind: String) -> Dictionary:
	var holder := Node3D.new()
	var m := Art.model(kind, true)
	if m == null:
		return {}
	holder.add_child(m)
	add_child(holder)
	return {"holder": holder, "model": m, "kind": kind, "legs": [m.get_node_or_null("LegL"), m.get_node_or_null("LegR")],
		"arms": [m.get_node_or_null("ArmL"), m.get_node_or_null("ArmR")]}

func _face(w: Dictionary, dir: Vector3) -> void:
	# models look along +X: yaw -90 turns them toward +Z
	if w.is_empty():
		return
	(w.holder as Node3D).rotation.y = atan2(-dir.z, dir.x)

func _place(w: Dictionary, p: Vector3) -> void:
	if not w.is_empty():
		(w.holder as Node3D).position = p

func _show(w: Dictionary, on: bool) -> void:
	if not w.is_empty():
		(w.holder as Node3D).visible = on

func _run_pose(w: Dictionary, ph: float, amp := 0.9) -> void:
	if w.is_empty():
		return
	var sw := sin(ph) * amp
	var legs: Array = w.get("legs", [])
	if legs.size() == 2:
		if legs[0]: (legs[0] as Node3D).rotation.z = sw
		if legs[1]: (legs[1] as Node3D).rotation.z = -sw
	var arms: Array = w.get("arms", [])
	if arms.size() == 2:
		if arms[0]: (arms[0] as Node3D).rotation.z = -sw * 0.6
		if arms[1]: (arms[1] as Node3D).rotation.z = sw * 0.6
	(w.model as Node3D).position.y = absf(cos(ph)) * 0.05

# Baked neighbour on the run: rocks side to side with the stride, leans into it, bobs.
func _sprint(w: Dictionary, ph: float, lean := 0.12) -> void:
	if w.is_empty():
		return
	var m: Node3D = w.model
	m.position.y = absf(sin(ph)) * 0.07
	m.rotation.x = sin(ph) * 0.07
	m.rotation.z = -lean + sin(ph * 2.0) * 0.03

func _aim_gun(w: Dictionary, angle: float) -> void:
	if w.is_empty() or w.gun == null:
		return
	w.aim = angle

func _flinch(w: Dictionary, secs: float) -> void:
	if not w.is_empty():
		w.duck = secs

# ------------------------------------------------------------------ bolts

func _bolt(from: Vector3, to: Vector3, col: Color, speed := 17.0, hit := Callable()) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.07, 0.5)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = from
	var d := to - from
	if d.length() < 0.01:
		mi.queue_free()
		return
	mi.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	LightFx.muzzle(from, col)
	_bolts.append({"n": mi, "to": to, "v": d.normalized() * speed, "col": col, "hit": hit})

func _update_bolts(delta: float) -> void:
	var i := _bolts.size() - 1
	while i >= 0:
		var b: Dictionary = _bolts[i]
		var n: Node3D = b.n
		var step: Vector3 = b.v * delta
		var left: Vector3 = (b.to as Vector3) - n.position
		if step.length() >= left.length():
			n.position = b.to
			LightFx.impact(b.to, b.col, 0.7)
			if (b.hit as Callable).is_valid():
				(b.hit as Callable).call()
			n.queue_free()
			_bolts.remove_at(i)
		else:
			n.position += step
		i -= 1

# One-shot event inside a loop: true on the frame the clock passes `at`.
func _at(at: float) -> bool:
	return _prev_t < at and _t >= at

# ------------------------------------------------------------------ build

func _build() -> void:
	match variant:
		0:
			_w["a"] = _gunner()
			_w["b"] = _gunner()
			_w["alien"] = _alien("runner")
			_place(_w.a, Vector3(gx - SIDE_HALF - 0.9, 0.0, -6.5))
			_place(_w.b, Vector3(gx - SIDE_HALF - 0.9, 0.0, -10.5))
			_face(_w.a, Vector3.RIGHT)
			_face(_w.b, Vector3.RIGHT)
			_face(_w.alien, Vector3.LEFT)
			# the first side street is the busy one (Rich's playtest): three more aliens keep crossing the street from pavement to pavement at different depths
			# and four neighbours run up and down the front gardens behind the fences
			for k in ["x1", "x2", "x3"]:
				_w[k] = _alien("runner" if k != "x3" else "heavy")
			for k in ["f1", "f2", "f3", "f4"]:
				_w[k] = _panic()
		1:
			_w["lift"] = _panic()
			_w["gun"] = _gunner()
			_place(_w.gun, Vector3(gx - SIDE_HALF - 0.9, 0.0, -7.5))
			_face(_w.gun, Vector3.RIGHT)
			_w["gun"].aim = 0.55
		2:
			_w["run"] = _panic()
			_w["alien"] = _alien("runner")
		3:
			_w["drone"] = _alien("drone")
			_w["cone"] = _search_cone()
			_w["a"] = _panic()
			_w["b"] = _panic()
	# Until the loop first runs (only while the hero is near) every walker would stand at the world origin - at the very start of the game, beside Kája's house,
	# "merged" with whoever else stands there (Rich: Milan merged with an alien at the start). They stay hidden until the street is first active.
	for k in _w:
		var w: Dictionary = _w[k]
		if not w.is_empty():
			(w.holder as Node3D).visible = false

func _search_cone() -> Dictionary:
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = 1.5
	cone.height = 3.4
	cone.radial_segments = 12
	mi.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.45, 0.85, 0.16)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return {"holder": mi}

# ------------------------------------------------------------------ the loop

func _process(delta: float) -> void:
	var pl := Game.player as Node3D
	if pl == null or absf(pl.global_position.x - gx) > ACTIVE_M:
		return
	if not _activated:
		_activated = true
		for k in _w:
			var w: Dictionary = _w[k]
			if not w.is_empty():
				(w.holder as Node3D).visible = true
	_prev_t = _t
	_t += delta
	_xt += delta
	if variant == 0:
		_crossers()
	match variant:
		0: _crossfire(delta)
		1: _abduction(delta)
		2: _chase(delta)
		3: _hunt(delta)
	_update_bolts(delta)
	for k in _w:
		_update_gunner(_w[k], delta)

func _loop(period: float) -> void:
	if _t >= period:
		_t -= period
		_prev_t = -0.001
		_fired.clear()

func _update_gunner(w: Dictionary, delta: float) -> void:
	if w.is_empty() or w.get("kind", "") != "gunner":
		return
	w.kick = lerpf(w.kick, 0.0, minf(delta * 9.0, 1.0))
	w.duck = maxf(0.0, w.duck - delta)
	var model: Node3D = w.model
	var d: float = clampf(w.duck / 0.5, 0.0, 1.0) if w.duck > 0.0 else 0.0
	model.scale.y = lerpf(model.scale.y, 1.0 - 0.32 * minf(w.duck * 4.0, 1.0), minf(delta * 14.0, 1.0))
	model.rotation.z = lerpf(model.rotation.z, 0.18 * d, minf(delta * 10.0, 1.0))
	if w.gun != null:
		var ang: float = w.aim + w.kick
		(w.gun as Node3D).rotation.z = ang
		if w.arm_b != null:
			(w.arm_b as Node3D).rotation.z = ang + PI / 2.0

func _muzzle_pos(w: Dictionary) -> Vector3:
	var p: Vector3 = (w.holder as Node3D).position
	var f := Vector3(cos((w.holder as Node3D).rotation.y), 0.0, -sin((w.holder as Node3D).rotation.y))
	return p + f * 1.0 + Vector3(0, 1.15 + sin(w.aim) * 0.9, 0)

func _fire(w: Dictionary, at: Vector3, col: Color, hit := Callable()) -> void:
	w.kick = 0.22
	_bolt(_muzzle_pos(w), at, col, 17.0, hit)

# ---- 0, the busy street: aliens crossing it and neighbours racing along the gardens behind the fences
func _crossers() -> void:
	var x0 := gx - SIDE_OUT + 0.4
	var x1 := gx + SIDE_OUT - 0.4
	var span := x1 - x0
	# [walker, depth z, speed m/s, phase offset m]
	for d in [["x1", -14.5, 3.6, 0.0], ["x2", -21.0, 3.0, 4.4], ["x3", -29.0, 1.9, 2.0]]:
		var w: Dictionary = _w.get(d[0], {})
		if w.is_empty():
			continue
		var p := fposmod(_xt * float(d[2]) + float(d[3]), 2.0 * span)
		var right := p < span
		_place(w, Vector3(x0 + (p if right else 2.0 * span - p), 0.0, float(d[1])))
		_face(w, Vector3.RIGHT if right else Vector3.LEFT)
		_run_pose(w, _xt * float(d[2]) * 2.4, 0.9 if d[0] != "x3" else 0.5)
	# [walker, side (-1 left, +1 right), x behind the fence, z from, z to, speed, phase]
	for d in [["f1", -1.0, 3.9, -12.0, -34.0, 3.4, 0.0], ["f2", 1.0, 4.1, -16.0, -40.0, 3.0, 9.0], ["f3", -1.0, 4.5, -26.0, -52.0, 3.6, 5.0], ["f4", 1.0, 3.8, -30.0, -58.0, 3.2, 15.0]]:
		var w: Dictionary = _w.get(d[0], {})
		if w.is_empty():
			continue
		var span_z := absf(float(d[4]) - float(d[3]))
		var q := fposmod(_xt * float(d[5]) + float(d[6]), 2.0 * span_z)
		var away := q < span_z
		var z := float(d[3]) - (q if away else 2.0 * span_z - q)
		_place(w, Vector3(gx + float(d[1]) * float(d[2]), 0.0, z))
		_face(w, Vector3(0, 0, -1) if away else Vector3(0, 0, 1))
		_sprint(w, _xt * float(d[5]) * 2.2)

# ---- 0: crossfire (loop 9 s)
func _crossfire(delta: float) -> void:
	var alien: Dictionary = _w.alien
	var a: Dictionary = _w.a
	var b: Dictionary = _w.b
	var xr := gx + SIDE_OUT - 0.3
	var xs := gx - 0.2
	var z := -8.6
	var ph := _t * 11.0
	if _t < 1.0:           # the alien dashes out from behind the right house corner
		_show(alien, true)
		_face(alien, Vector3.LEFT)
		_place(alien, Vector3(lerpf(xr + 0.8, xs, _t), 0.0, z))
		_run_pose(alien, ph, 1.0)
	elif _t < 4.6:         # it stands its ground, firing now and then
		_face(alien, Vector3.LEFT)
		_place(alien, Vector3(xs, 0.0, z))
		_run_pose(alien, 0.0, 0.0)
		(alien.model as Node3D).rotation.x = -sin(_t * 9.0) * 0.04
	elif _t < 6.0:         # and backs off
		_face(alien, Vector3.RIGHT)
		_place(alien, Vector3(lerpf(xs, xr + 0.8, (_t - 4.6) / 1.4), 0.0, z))
		_run_pose(alien, ph, 1.0)
	else:
		_show(alien, false)
	if _at(1.0) or _at(2.1) or _at(3.2):
		var shooter: Dictionary = a if _fired.size() % 2 == 0 else b
		_fired["s%d" % _fired.size()] = true
		_fire(shooter, Vector3(xs - 0.3, 1.1, z), BOLT_HUMAN, func(): _flinch_alien(alien))
	if _at(1.6) or _at(2.7) or _at(3.9):
		var target: Dictionary = b if _fired.size() % 2 == 0 else a
		_fired["t%d" % _fired.size()] = true
		_alien_fire(alien, (target.holder as Node3D).position + Vector3(0.4, 1.1, 0.0), func(): _flinch(target, 0.6))
	_loop(9.0)

func _flinch_alien(alien: Dictionary) -> void:
	if not alien.is_empty():
		(alien.model as Node3D).rotation.z = 0.22

func _alien_fire(alien: Dictionary, at: Vector3, hit := Callable()) -> void:
	var p: Vector3 = (alien.holder as Node3D).position + Vector3(0, 1.2, 0)
	var arm: Node3D = (alien.arms[1] if alien.arms.size() == 2 else null)
	if arm:
		arm.rotation.z = 1.2
	_bolt(p, at, BOLT_ALIEN, 15.0, hit)

# ---- 1: abduction (loop 18 s)
func _abduction(delta: float) -> void:
	var lift: Dictionary = _w.lift
	if lift.is_empty():
		return
	var base := Vector3(clampf(beam_pos.x, gx - 1.3, gx + 1.3), 0.0, beam_pos.z)
	var xs := gx + SIDE_OUT - 0.4
	var h: Node3D = lift.holder
	if _t < 3.0:           # strolls into the light
		h.visible = true
		var k := _t / 3.0
		h.position = Vector3(lerpf(xs, base.x, k), 0.0, base.z)
		h.rotation.y = atan2(0.0, base.x - xs) if base.x > xs else PI
		h.scale = Vector3.ONE
		_sprint(lift, _t * 7.0, 0.05)
	elif _t < 4.5:         # stops, stares up
		h.position = base
		(lift.model as Node3D).rotation.z = lerpf(-0.05, 0.25, minf((_t - 3.0) / 0.8, 1.0))
		(lift.model as Node3D).position.y = 0.0
	elif _t < 11.0:        # up the beam, turning slowly
		var k := (_t - 4.5) / 6.5
		var e := k * k * (3.0 - 2.0 * k)
		h.position = base + Vector3(0, e * 14.0, 0)
		h.rotation.y = e * TAU * 2.0
		h.scale = Vector3.ONE * lerpf(1.0, 0.45, e)
		(lift.model as Node3D).rotation.z = 0.25 + sin(_t * 3.0) * 0.12
	else:
		h.visible = false
		if _at(11.0):
			LightFx.flash(base + Vector3(0, 14.5, 0), Color(0.5, 1.0, 0.8), 3.0, 0.25, 8.0)
	var gun: Dictionary = _w.gun
	if _at(2.5) or _at(5.0) or _at(7.5) or _at(10.0) or _at(13.0) or _at(15.5):
		var top := Vector3(base.x - 1.5, 15.0, base.z + 2.0)
		_fire(gun, top, BOLT_HUMAN, func(): LightFx.flash(top, Color(0.5, 1.0, 0.8), 2.0, 0.12, 5.0))
	_loop(18.0)

# ---- 2: chase (loop 15 s): toward the street mouth, through the garden gate of the left house
func _chase(delta: float) -> void:
	var run: Dictionary = _w.run
	var alien: Dictionary = _w.alien
	if run.is_empty() or alien.is_empty():
		return
	var xl := gx - SIDE_OUT + 0.7        # left pavement, by the gate
	var z_far := -30.0
	var z_gate := -6.5
	var rh: Node3D = run.holder
	var ah: Node3D = alien.holder
	if _t < 6.0:           # the neighbour sprints toward the mouth, the alien 3.5 m behind
		var k := _t / 6.0
		rh.visible = true
		rh.scale = Vector3.ONE
		rh.position = Vector3(lerpf(gx + 0.9, xl, minf(k * 1.6, 1.0)), 0.0, lerpf(z_far, z_gate, k))
		rh.rotation.y = -PI / 2.0
		_sprint(run, _t * 9.0)
		ah.visible = true
		ah.position = Vector3(rh.position.x + 0.5, 0.0, rh.position.z - 3.5)
		ah.rotation.y = -PI / 2.0
		_run_pose(alien, _t * 12.0, 1.0)
		if _at(2.0) or _at(3.5) or _at(5.0):
			_alien_fire(alien, rh.position + Vector3(0, 1.1, 0))
	elif _t < 7.0:         # dives through the gate into the garden
		var k := _t - 6.0
		rh.position = Vector3(xl - k * 1.7, 0.0, z_gate)
		rh.rotation.y = PI
		rh.scale = Vector3.ONE * (1.0 - k * 0.9)
		_sprint(run, _t * 9.0)
		ah.position.z = minf(ah.position.z + 5.0 * delta, z_gate + 1.8)
		_run_pose(alien, _t * 12.0, 1.0)
	elif _t < 9.2:         # the alien overshoots, stops, throws its arms up
		rh.visible = false
		for a in alien.arms:
			if a: (a as Node3D).rotation.z = 1.4 + sin(_t * 8.0) * 0.8
		for l in alien.legs:
			if l: (l as Node3D).rotation.z = 0.0
		ah.rotation.y = -PI / 2.0 + sin(_t * 3.0) * 0.6
	elif _t < 14.5:        # and walks off the way it came
		ah.rotation.y = PI / 2.0
		ah.position.z -= 4.0 * delta
		_run_pose(alien, _t * 6.0, 0.6)
	else:
		ah.visible = false
	_loop(15.0)

# ---- 3: drone hunt (loop 16 s)
func _hunt(delta: float) -> void:
	var drone: Dictionary = _w.drone
	var cone: Dictionary = _w.cone
	if drone.is_empty():
		return
	var tri := absf(fmod(_t, 16.0) - 8.0) / 8.0         # 1 .. 0 .. 1: the drone's lap down the street and back
	var z := lerpf(-46.0, -6.0, 1.0 - tri)
	var dh: Node3D = drone.holder
	dh.position = Vector3(gx + sin(_t * 0.8) * 0.7, 3.4 + sin(_t * 2.0) * 0.12, z)
	dh.rotation.y = PI / 2.0 if fmod(_t, 16.0) < 8.0 else -PI / 2.0
	dh.scale = Vector3.ONE * 1.4
	var spin := (drone.model as Node3D).get_node_or_null("Spin") as Node3D
	if spin:
		spin.rotation.y += delta * 25.0
	(cone.holder as Node3D).position = dh.position + Vector3(0, -1.9, 0)
	var going_in := fmod(_t, 16.0) < 8.0
	# the neighbours run ahead of the drone, one on each pavement, and turn with it
	for i in 2:
		var w: Dictionary = _w["a" if i == 0 else "b"]
		if w.is_empty():
			continue
		var lead := -9.0 + i * 3.0
		var tz := clampf(z + (lead if not going_in else lead * -1.0), -24.0, -5.0)
		var h: Node3D = w.holder
		var side := -1.0 if i == 0 else 1.0
		h.position.x = gx + side * (SIDE_HALF + 0.9)
		h.position.z = lerpf(h.position.z if h.position.z != 0.0 else tz, tz, minf(delta * 3.2, 1.0))
		var moving := absf(h.position.z - tz) > 0.15
		h.rotation.y = -PI / 2.0 if (tz > h.position.z) else PI / 2.0
		_sprint(w, _t * (9.0 if moving else 3.0), 0.12 if moving else 0.0)
	_loop(16.0)
