class_name JzdFinaleFx
extends Node3D
## Visual and audio layer of the farm finale: the saucer arrives, spins its rim lights and hovers; a lift beam carries the cows, with
## motes and a pulsing ring on the ground; the cows tumble slowly in it, and later waddle off. Pure presentation: no state, no damage.
## JzdFinale calls the on_* hooks; every effect is optional and safe to skip (tests run without it being visible).

const BEAM_COLOR := Color(0.16, 0.9, 0.78)
const CENTER_X := 1850.0
const COW_Z := -3.6
const REST_POS := Vector3(1850, 10.5, -1.0)

var finale: JzdFinale
var saucer: Node3D
var _t := 0.0
var _spin: Node3D
var _belly: Block
var _rim: Array[Block] = []
var _lift: MeshInstance3D
var _lift_mat: StandardMaterial3D
var _lift_on := 0.0            # 0..1 fade of the lift beam
var _lift_target := 0.0
var _motes: CPUParticles3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _last_saucer_x := 0.0
var _vel_x := 0.0
var _arrived := false
var _walking := false
var _smoke: CPUParticles3D
var _smoke_level := 0
var _cow_base := {}

func setup(f: JzdFinale) -> void:
	finale = f
	saucer = f.saucer
	name = "JzdFinaleFx"
	_build_saucer_details()
	_build_lift()
	_build_smoke()
	saucer.visible = false
	set_process(true)

func _mat_add(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m

func _build_saucer_details() -> void:
	# A spinning ring of running lights round the rim, a pulsing belly disc and a flat halo; they ride on the saucer node.
	_spin = Node3D.new()
	_spin.position = Vector3(0, -0.12, 0)
	saucer.add_child(_spin)
	var k := Part2Kit.new(_spin)
	for i in 14:
		var a := TAU * i / 14.0
		var b := k.box(Vector3(cos(a) * 5.1, 0, sin(a) * 5.1), Vector3(0.34, 0.2, 0.34), Color("ffe7a0"), Color("ffd070"), 2.0)
		_rim.append(b)
	_belly = Part2Kit.new(saucer).cyl(Vector3(0, -0.62, 0), 1.7, 0.1, Color("b8fff0"), false, Color("5ff4de"), 2.4)
	var halo := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 5.6
	torus.outer_radius = 5.8
	torus.rings = 40
	torus.ring_segments = 4
	halo.mesh = torus
	halo.material_override = _mat_add(Color(0.2, 0.8, 0.75, 0.22))
	halo.position = Vector3(0, -0.1, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	saucer.add_child(halo)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, -1.2, 0)
	glow.light_color = BEAM_COLOR
	glow.light_energy = 1.8
	glow.omni_range = 11.0
	glow.shadow_enabled = false
	saucer.add_child(glow)

func _build_lift() -> void:
	_lift = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.5
	cyl.bottom_radius = 3.6
	cyl.height = REST_POS.y - 0.4
	cyl.radial_segments = 28
	cyl.cap_top = false
	cyl.cap_bottom = false
	_lift.mesh = cyl
	_lift_mat = _mat_add(Color(BEAM_COLOR, 0.0))
	_lift.material_override = _lift_mat
	_lift.position = Vector3(CENTER_X, (REST_POS.y - 0.4) * 0.5 + 0.2, COW_Z)
	_lift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lift.visible = false
	add_child(_lift)
	_motes = CPUParticles3D.new()
	_motes.position = Vector3(CENTER_X, 0.3, COW_Z)
	_motes.amount = 60
	_motes.lifetime = 2.6
	_motes.preprocess = 2.6
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 3.0
	_motes.direction = Vector3.UP
	_motes.spread = 6.0
	_motes.initial_velocity_min = 3.0
	_motes.initial_velocity_max = 5.2
	_motes.gravity = Vector3.ZERO
	_motes.local_coords = false
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	bm.material = _mat_add(Color(0.6, 1, 0.9, 0.9))
	_motes.mesh = bm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.0))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1, 0.0))
	_motes.scale_amount_curve = curve
	_motes.emitting = false
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.92
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 36
	ring_mesh.ring_segments = 4
	_ring.mesh = ring_mesh
	_ring_mat = _mat_add(Color(BEAM_COLOR, 0.0))
	_ring.material_override = _ring_mat
	_ring.position = Vector3(CENTER_X, 0.1, COW_Z)
	_ring.visible = false
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

# A grey plume that trails the saucer once it is hit; every hit thickens it (CPUParticles, world space, so it hangs behind the craft).
func _build_smoke() -> void:
	_smoke = CPUParticles3D.new()
	_smoke.amount = 40
	_smoke.lifetime = 2.4
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 0.8
	_smoke.direction = Vector3.UP
	_smoke.spread = 25.0
	_smoke.initial_velocity_min = 0.8
	_smoke.initial_velocity_max = 1.8
	_smoke.gravity = Vector3(0.6, 0.5, 0)
	_smoke.local_coords = false
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	sm.radial_segments = 8
	sm.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	sm.material = mat
	_smoke.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.12, 0.12, 0.13, 0.85))
	ramp.set_color(1, Color(0.35, 0.35, 0.37, 0.0))
	_smoke.color_ramp = ramp
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 2.6))
	_smoke.scale_amount_curve = grow
	_smoke.emitting = false
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke)

# --- hooks --------------------------------------------------------------------------------------------------------------

func on_start() -> void:
	# The saucer swoops in from up-right while the lift beam fades up under it.
	saucer.visible = true
	saucer.position = Vector3(1925, 34, -38)
	saucer.scale = Vector3.ONE * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(saucer, "position", REST_POS, 4.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(saucer, "scale", Vector3.ONE, 4.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func():
		_arrived = true
		Game.add_shake(0.25)
		Sfx.play("zap", -10, 0.45))
	Sfx.play("siren", -14, 0.7)
	for cow in finale.cows:
		_cow_base[cow] = cow.rotation_degrees

# The saucer starts pulling a cow: the lift beam and motes switch on under it and follow it.
func on_lift_start(cow: Node3D) -> void:
	_lift_target = 1.0
	_motes.emitting = true
	Sfx.play("zap", -12, 0.5)
	Game.add_shake(0.15)

# Hit (or rescue): the beam goes out and the cow is let go.
func on_lift_end() -> void:
	_lift_target = 0.0
	_motes.emitting = false

# Every hit thickens the smoke; the saucer reels from it.
func on_saucer_hit(count: int) -> void:
	_smoke_level = count
	_smoke.amount = 20 + count * 30
	_smoke.initial_velocity_max = 1.8 + count * 0.6
	_smoke.emitting = true
	var tw := create_tween()
	tw.tween_property(saucer, "rotation:z", 0.22, 0.12)
	tw.tween_property(saucer, "rotation:z", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC)

func on_rescue() -> void:
	_lift_target = 0.0
	_motes.emitting = false
	Game.add_shake(0.2)
	Sfx.play("door", -6, 0.6)

func on_cow_landed(cow: Node3D) -> void:
	Fx.burst(cow.global_position + Vector3(0, 0.1, 0), Color(0.62, 0.58, 0.5), 8, 2.4, 0.12, 0.6, 2.0)
	var base: Vector3 = _cow_base.get(cow, cow.rotation_degrees)
	cow.rotation_degrees = base
	var tw := cow.create_tween()
	tw.tween_property(cow, "scale", Vector3(1.12, 0.84, 1.12) * 0.9, 0.09)
	tw.tween_property(cow, "scale", Vector3.ONE * 0.9, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.add_shake(0.2)

func on_cows_walk() -> void:
	_walking = true

func on_depart() -> void:
	Fx.flash(saucer.global_position + Vector3(0, -1, 3), BEAM_COLOR, 6.0, 0.4)
	Game.add_shake(0.4)
	Sfx.play("zap", -6, 1.6)
	_lift_target = 0.0

# --- per-frame ------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not Game.part2 or saucer == null or not saucer.visible:
		return
	if finale.state == JzdFinale.State.DONE:      # only the far silhouette is left; its lights stay as they were (part 3 runs for ages after this)
		return
	_t += delta
	# Hover bob and a lean into the direction of travel.
	var dx := saucer.position.x - _last_saucer_x
	_last_saucer_x = saucer.position.x
	_vel_x = lerpf(_vel_x, dx / maxf(delta, 0.0001), 0.15)
	_spin.rotation.y = _t * 1.4
	for i in _rim.size():
		_rim[i].energy = 0.6 + 2.6 * maxf(0.0, sin(_t * 5.0 - i * 0.9))
	_belly.energy = 1.6 + 1.2 * sin(_t * 3.1)
	if _arrived and finale.state < JzdFinale.State.RESCUE:
		saucer.position.y = REST_POS.y + sin(_t * 1.1) * 0.22
		saucer.rotation.z = lerpf(saucer.rotation.z, clampf(-_vel_x * 0.035, -0.25, 0.25), 0.1)
		saucer.rotation.x = sin(_t * 0.8) * 0.02
	# Lift beam fade.
	_lift_on = move_toward(_lift_on, _lift_target, delta * 0.7)
	_lift.visible = _lift_on > 0.01
	_lift_mat.albedo_color.a = _lift_on * (0.09 + 0.04 * sin(_t * 6.0) + 0.02 * sin(_t * 17.0))
	_lift.position.x = saucer.position.x
	_motes.position.x = saucer.position.x
	_ring.position.x = saucer.position.x
	if _smoke_level > 0:
		_smoke.global_position = saucer.global_position + Vector3(-1.5, 0.3, 0)
	# Ground ring: expand and fade, repeating.
	_ring.visible = _lift_on > 0.01
	var ph := fmod(_t * 0.7, 1.0)
	_ring.scale = Vector3.ONE * lerpf(1.1, 4.2, ph)
	_ring_mat.albedo_color.a = _lift_on * (1.0 - ph) * 0.5
	# Cows hang in the beam: slow turn, drift and a gentle tumble while they are above the floor.
	for i in finale.cows.size():
		var cow := finale.cows[i]
		if not _cow_base.has(cow):
			continue
		var base: Vector3 = _cow_base[cow]
		if cow.position.y > 0.2 and not _walking:
			var h := clampf(cow.position.y / 2.8, 0.0, 1.0)
			cow.rotation_degrees = base + Vector3(sin(_t * 0.9 + i) * 10.0, _t * 16.0 * h + i * 40.0, cos(_t * 0.7 + i * 2.0) * 14.0) * h
		elif _walking and finale.state == JzdFinale.State.RESCUE:
			cow.rotation_degrees.z = base.z + sin(_t * 9.0 + i * 1.7) * 3.0
