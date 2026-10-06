class_name Fx
extends RefCounted
# Small procedural effects: particles, tracers, flashes.

static func _root() -> Node:
	return Game.get_tree().current_scene

static func _glow_mat(color: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func burst(pos: Vector3, color: Color, count := 12, speed := 4.0, size := 0.08, life := 0.5, gravity := 9.0) -> void:
	var root := _root()
	if root == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -gravity, 0)
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = _glow_mat(color)
	p.mesh = mesh
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)

static func explosion(pos: Vector3, color := Color(1.0, 0.45, 0.15), big := 1.0) -> void:
	burst(pos, color, int(22 * big), 6.5 * big, 0.12, 0.7)
	burst(pos, Color(1.0, 0.9, 0.5), int(10 * big), 4.0 * big, 0.07, 0.4)
	burst(pos, Color(0.35, 0.3, 0.4), int(8 * big), 2.5 * big, 0.18, 0.9, 1.0)
	flash(pos, color, 4.0 * big, 0.18)
	Sfx.play_at("explode", pos.x, -2.0)

static func flash(pos: Vector3, color: Color, energy := 3.0, secs := 0.06) -> void:
	var root := _root()
	if root == null:
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 7.0
	root.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, secs)
	tw.tween_callback(l.queue_free)

static func tracer(from: Vector3, to: Vector3, color := Color(1.0, 0.8, 0.35), width := 0.05, secs := 0.18) -> void:
	var root := _root()
	var len := from.distance_to(to)
	if root == null or len < 0.01:
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, width, len)
	mi.mesh = box
	var mat := _glow_mat(color, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	root.add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.look_at(to, Vector3.UP)
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, secs)
	tw.tween_callback(mi.queue_free)
