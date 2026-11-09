class_name AbductionBeam
extends Node3D
## Reusable, finite-damage hazard. Position is the centre of its ground footprint.
signal disabled
signal phase_changed(phase: int)

enum Phase { OFF, WARNING, ACTIVE, REST }
const WARNING_TIME := 1.2
const ACTIVE_TIME := 2.5
const REST_TIME := 3.5
const DPS := 10.0
const NODE_HP := 42
const HIT := 14            # one carbine hit: the node has three "cells"
const RADIUS := 3.5
const HEIGHT := 11.0

class Hurtbox extends StaticBody3D:
	var beam: AbductionBeam
	func take_damage(amount: int, _kind := "") -> void:
		beam.take_damage(amount)

var phase := Phase.OFF
var hp := NODE_HP
## HP of one "node" (the saucer): the field tutorial takes three carbine hits, the finale one hit per stage.
var max_hp := NODE_HP
## The little power-node cylinder is not drawn any more: the saucer is the target. Set before setup().
var node_hidden := true
var vulnerable := true
var remaining := 0.0
var player: Player
var hurtbox: Hurtbox
var node_visual: Node3D
var cone: MeshInstance3D
var ring: MeshInstance3D
var target_x := INF # sampled only on entry to WARNING, never tracks during damage
var _pulse := 0.0
var _exposure := 0.0
var _tone := 0.0
var _core: Block
var _mat: StandardMaterial3D
var _node_label: Label3D
var _cells: Array[Block] = []      # three lit cells over the node: one goes dark per hit
var _marker: MeshInstance3D        # a bobbing amber arrow over the node that is the target now
var _flash := 0.0
var _last_shield_msg := -9.0
var _dead_fx := false
var _clock := 0.0
## A small saucer hovering on top of the cone (set before setup()). The field tutorial uses it so
## the beam has a visible source; the farm finale has its own transport saucer.
var show_source := false
## The finale draws its own shield, label and target ring on its transport saucer; it switches the node's floating label, cells,
## arrow and amber bubble off so that no second "ŠTÍT" hangs in the air next to the cage. Set before setup().
var node_hud := true
## Cone height (set before setup()); the field beam is a little shorter so its saucer is in the picture.
var height := HEIGHT
var source: Node3D
var _source_tween: Tween
var _shield: MeshInstance3D
var _shield_mat: StandardMaterial3D

func setup(p: Player, node_position: Vector3) -> void:
	player = p
	hp = max_hp
	var k := Part2Kit.new(self)
	node_visual = Node3D.new()
	add_child(node_visual)
	node_visual.position = node_position - global_position
	var nk := Part2Kit.new(node_visual)
	nk.cyl(Vector3.ZERO, 0.55, 1.35, Color("264b58"), false)
	_core = nk.cyl(Vector3.ZERO, 0.36, 1.5, Color("8effe2"), false, Color("36eddb"), 2.2)
	_core.name = "PowerCore"
	for y in [-0.72, 0.72]:
		nk.cyl(Vector3(0, y, 0), 0.64, 0.14, Color("d4d6b5"), false)
	_node_label = nk.label("NAPÁJECÍ UZEL", Vector3(0, 1.45, 0), 56, 0.009, Color("a7ffdf"))
	for i in 3:
		_cells.append(nk.box(Vector3((i - 1) * 0.34, 1.05, 0.0), Vector3(0.26, 0.17, 0.14), Color("8effe2"), Color("36eddb"), 2.0))
	_marker = MeshInstance3D.new()
	var arrow := CylinderMesh.new()
	arrow.top_radius = 0.3
	arrow.bottom_radius = 0.0
	arrow.height = 0.55
	_marker.mesh = arrow
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow_mat.albedo_color = Color(1.0, 0.78, 0.25)
	arrow_mat.no_depth_test = true
	_marker.material_override = arrow_mat
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.position = Vector3(0, 2.3, 0)
	node_visual.add_child(_marker)
	_shield = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.05
	sph.height = 2.1
	sph.radial_segments = 20
	sph.rings = 10
	_shield.mesh = sph
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_mat.albedo_color = Color(1.0, 0.72, 0.3, 0.2)
	_shield.material_override = _shield_mat
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node_visual.add_child(_shield)
	hurtbox = Hurtbox.new()
	hurtbox.beam = self
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.65
	cylinder.height = 1.65
	shape.shape = cylinder
	hurtbox.add_child(shape)
	node_visual.add_child(hurtbox)
	cone = k.cyl(Vector3(0, height / 2, 0), RADIUS, height, Color.WHITE, false)
	var mesh := cone.mesh as CylinderMesh
	mesh.top_radius = 0.35
	mesh.radial_segments = 24
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = Color(0.12, 0.85, 0.72, 0.1)
	cone.material_override = _mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = RADIUS - 0.1
	torus.outer_radius = RADIUS
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = _mat
	ring.position.y = 0.12
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	if show_source:
		_build_source()
	else:
		hurtbox.collision_layer = 0      # no saucer of its own: the owner (the finale) forwards the hits of its saucer
	_refresh()

func _build_source() -> void:
	source = Node3D.new()
	source.name = "BeamSource"
	source.position.y = height - 0.5
	add_child(source)
	var sk := Part2Kit.new(source)
	sk.cyl(Vector3.ZERO, 3.1, 0.5, Color("526979"), false)
	var dome := sk.cyl(Vector3(0, 0.6, 0), 1.6, 0.8, Color("88aaa9"), false)
	(dome.mesh as CylinderMesh).top_radius = 0.7
	sk.cyl(Vector3(0, -0.32, 0), 1.2, 0.16, Color("81ffe0"), false, Color("50e8d5"), 1.5)
	for i in 8:
		var a := TAU * i / 8
		sk.box(Vector3(cos(a) * 2.75, -0.1, sin(a) * 2.75), Vector3(0.3, 0.14, 0.3), Color("ffe08a"), Color("ffd070"), 1.6)
	Art.merge_static(source, [])
	for mesh in source.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node_visual.remove_child(hurtbox)
	source.add_child(hurtbox)
	hurtbox.position = Vector3.ZERO
	(hurtbox.get_child(0) as CollisionShape3D).shape = BoxShape3D.new()
	((hurtbox.get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(6.4, 2.2, 3.0)
	source.visible = false

func start() -> void:
	if hp > 0 and phase == Phase.OFF:
		_enter(Phase.WARNING)

func _enter(next: int) -> void:
	phase = next
	remaining = WARNING_TIME if phase == Phase.WARNING else (ACTIVE_TIME if phase == Phase.ACTIVE else REST_TIME)
	_exposure = 0.0
	_tone = 0.0
	if phase == Phase.WARNING and is_finite(target_x):
		# Keep the elevated node fixed while the footprint changes between cycles.
		var fixed := node_visual.global_position
		var from := source.global_position if source else Vector3.ZERO
		global_position.x = target_x
		node_visual.global_position = fixed
		if source and source.visible:
			# The saucer glides over to the new footprint instead of jumping with it.
			source.global_position = from
			if _source_tween:
				_source_tween.kill()
			_source_tween = create_tween()
			_source_tween.tween_property(source, "position:x", 0.0, WARNING_TIME * 0.8).set_trans(Tween.TRANS_SINE)
	_refresh()
	phase_changed.emit(phase)

func set_vulnerable(value: bool) -> void:
	vulnerable = value
	_refresh()

func _refresh() -> void:
	if cone == null:
		return
	cone.visible = phase in [Phase.WARNING, Phase.ACTIVE]
	ring.visible = cone.visible
	node_visual.visible = not node_hidden
	if source and hp > 0 and phase != Phase.OFF:
		source.visible = true
	hurtbox.collision_layer = 4 if source and source.visible and hp > 0 else 0
	_node_label.text = "TALÍŘ" if vulnerable and hp > 0 else ("VYPNUTO" if hp <= 0 else "ŠTÍT – nejdřív doprovod")
	_node_label.modulate = Color("a7ffdf") if vulnerable and hp > 0 else (Color("a0a8a0") if hp <= 0 else Color("edbb79"))
	if _shield:
		_shield.visible = not vulnerable and hp > 0
	_core.color = Color("8effe2") if vulnerable and hp > 0 else Color("59616b")
	_core.energy = 2.2 if vulnerable and hp > 0 else 0.0
	var lit := ceili(float(hp) / HIT) if vulnerable else 0
	for i in _cells.size():
		var on := i < lit
		_cells[i].color = Color("8effe2") if on else Color("3a4448")
		_cells[i].energy = 2.0 if on else 0.0
	_marker.visible = vulnerable and hp > 0
	if not node_hud:
		_node_label.visible = false
		_marker.visible = false
		_shield.visible = false
		for c in _cells:
			c.visible = false

# Where a hit lands: on the saucer when the beam has one, else on the (hidden) node position.
func hit_point() -> Vector3:
	return source.global_position if source and source.visible else node_visual.global_position

func contains(point: Vector3) -> bool:
	var local := point - global_position
	var radius := lerpf(RADIUS, 0.35, clampf(local.y / height, 0.0, 1.0))
	return local.y >= 0 and local.y <= height and Vector2(local.x, local.z).length() <= radius

# Presentation only: the live node turns and pulses, hotter while its beam charges, and jolts on a hit; a sleeping node's shield flickers amber.
func _process(delta: float) -> void:
	_clock += delta
	if node_visual == null:
		return
	if _marker and _marker.visible:
		_marker.position.y = 2.3 + sin(_clock * 4.0) * 0.14
	_flash = maxf(_flash - delta * 3.5, 0.0)
	var rate := 2.0 if phase == Phase.ACTIVE else (6.0 if phase == Phase.WARNING else 1.0)
	if hp > 0:
		node_visual.rotation.y += delta * (1.2 + rate * 0.5)
	if _core:
		_core.energy = (2.2 + sin(_clock * rate * 2.0) if vulnerable and hp > 0 else 0.0) + 9.0 * _flash
	node_visual.scale = Vector3.ONE * ((1.0 if hp > 0 else 0.8) + 0.22 * _flash)
	node_visual.rotation.z = sin(_clock * 60.0) * 0.12 * _flash
	if _shield and _shield.visible:
		_shield_mat.albedo_color.a = 0.13 + 0.08 * sin(_clock * 5.0) + 0.05 * sin(_clock * 23.0)

func _physics_process(delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or not is_instance_valid(player) or player.dead:
		return
	advance(delta)

func advance(delta: float) -> void:
	if phase == Phase.OFF:
		return
	# Slice large steps at phase boundaries, also used by deterministic tests.
	var left := delta
	while left > 0.00001 and phase != Phase.OFF:
		var step := minf(minf(left, remaining), 1.0 / 60.0)
		if phase == Phase.ACTIVE:
			if contains(player.global_position + Vector3.UP * 0.8):
				_exposure += step
				# Player has 0.4 s hit immunity. Five damage every 0.5 s honours
				# that API and delivers 10 HP/s, without bypassing god/cover/death.
				if _exposure >= 0.5 - 0.00001:
					player.take_damage(int(DPS * 0.5), "beam")
					_exposure = fmod(_exposure, 0.5)
			else:
				_exposure = 0.0
		elif phase == Phase.WARNING:
			_tone -= step
			if _tone <= 0:
				Sfx.play_at("siren", global_position.x, -22, lerpf(0.8, 1.8, 1.0 - remaining / WARNING_TIME))
				_tone = 0.22
		_pulse += step
		remaining -= step
		left -= step
		if remaining <= 0.00001:
			_enter(Phase.ACTIVE if phase == Phase.WARNING else (Phase.REST if phase == Phase.ACTIVE else Phase.WARNING))
	# the weaker the node, the weaker the light: the hits are seen in the beam as well
	var power := 0.45 + 0.55 * float(hp) / max_hp
	_mat.albedo_color.a = (0.23 if phase == Phase.ACTIVE else 0.07 + 0.06 * absf(sin(_pulse * 9))) * power

func take_damage(amount: int, _kind := "") -> void:
	if hp <= 0:
		return
	if not vulnerable:
		deflect(hit_point())
		if _clock - _last_shield_msg > 3.0:
			_last_shield_msg = _clock
			_float_text("ŠTÍT – nejdřív doprovod", Color("edbb79"))
		return
	hp = maxi(0, hp - maxi(0, amount))
	Fx.burst(hit_point(), Color("8affe6"), 8, 3.5, 0.07, 0.4)
	Fx.flash(hit_point(), Color("8affe6"), 3.0, 0.08)
	Sfx.play_at("hit", hit_point().x, -8)
	_flash = 1.0
	if source:
		var tw := create_tween()
		tw.tween_property(source, "scale", Vector3.ONE * 1.12, 0.06)
		tw.tween_property(source, "scale", Vector3.ONE, 0.2)
	_refresh()
	if hp == 0:
		shutdown()
	else:
		_float_text("ZÁSAH – zbývá %d z 3" % ceili(float(hp) / HIT), Color("a7ffdf"))

# A line of text that rises over the node and fades: the feedback of a hit, a shield or the shutdown.
func _float_text(text: String, color: Color) -> void:
	if node_visual == null:
		return
	var l := Label3D.new()
	l.text = text
	l.font_size = 44
	l.pixel_size = 0.007
	l.outline_size = 10
	l.modulate = color
	l.outline_modulate = Color(0.02, 0.1, 0.12)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	l.no_depth_test = true
	l.position = hit_point() + Vector3(0, 2.0, 0.6)
	get_tree().current_scene.add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.1, 1.1)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)

func shutdown() -> void:
	var was_alive := not _dead_fx
	_dead_fx = true
	hp = 0
	phase = Phase.OFF
	_exposure = 0.0
	hurtbox.set_deferred("collision_layer", 0)
	_refresh()
	if was_alive:
		Fx.explosion(hit_point(), Color("62f0dc"), 0.7)
		Fx.burst(hit_point(), Color(0.5, 0.5, 0.55), 6, 1.2, 0.2, 1.4, -1.0)      # a wisp of smoke from the dead node
		_float_text("VYPNUTO – paprsek zhasl", Color("c8ffe8"))
	if source and source.visible and is_inside_tree():
		# Beaten (or left behind): the saucer climbs away out of the picture.
		if _source_tween:
			_source_tween.kill()
		_source_tween = create_tween()
		_source_tween.tween_property(source, "position", source.position + Vector3(14, 22, -30), 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_source_tween.tween_callback(source.hide)
	disabled.emit()

static func deflect(point: Vector3) -> void:
	Fx.burst(point, Color("ffdf8f"), 6, 4, 0.04, 0.25)
	Sfx.play_at("hit", point.x, -10, 1.7)
