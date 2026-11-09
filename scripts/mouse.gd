class_name Mouse
extends Node3D
# A sewer mouse scurrying back and forth along a stretch of tunnel floor; bolts when shots ring out.

var x_min := 0.0
var x_max := 10.0
var speed := 1.2
var windows: Array[Vector2] = []
var _dir := 1.0
var _pause := 0.0
var _panic := 0.0
var _t := randf() * 10.0
var _tail: Node3D
var _body: Node3D

func _ready() -> void:
	add_to_group("far_critter")      # ProcessGate freezes it while the hero is far away (parts 2-4)
	var fur := Color(0.42, 0.38, 0.40)
	var pink := Color(0.85, 0.55, 0.60)
	scale = Vector3.ONE * 1.3
	_body = Node3D.new()
	add_child(_body)
	_part(_body, SphereMesh.new(), Vector3(0, 0.08, 0), Vector3(0.26, 0.15, 0.15), fur)
	_part(_body, SphereMesh.new(), Vector3(0.14, 0.09, 0), Vector3(0.14, 0.11, 0.11), fur)
	_part(_body, SphereMesh.new(), Vector3(0.22, 0.085, 0), Vector3(0.04, 0.04, 0.04), pink)
	for s in [-1.0, 1.0]:
		_part(_body, SphereMesh.new(), Vector3(0.1, 0.17, s * 0.045), Vector3(0.06, 0.07, 0.02), pink)
		_part(_body, SphereMesh.new(), Vector3(0.18, 0.11, s * 0.04), Vector3(0.022, 0.022, 0.022), Color(0.02, 0.02, 0.02))
	_tail = Node3D.new()
	_tail.position = Vector3(-0.12, 0.07, 0)
	_body.add_child(_tail)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008
	cm.bottom_radius = 0.016
	cm.height = 0.3
	_part(_tail, cm, Vector3(-0.15, 0, 0), Vector3.ONE, pink, Vector3(0, 0, 90))
	if not Engine.is_editor_hint():      # the sewer (Underground) draws its mice in the editor too, where the Game autoload has no signals
		Game.shake.connect(func(a: float): _panic = minf(_panic + a * 4.0, 2.0))

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, scl: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Art.toon(col, Color.BLACK, 0.0, false)
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot
	parent.add_child(mi)

func _process(delta: float) -> void:
	_t += delta
	if not windows.is_empty():
		var seen := false
		for w in windows:
			if position.x > w.x + 0.1 and position.x < w.y - 0.1:
				seen = true
		visible = seen
	_panic = maxf(_panic - delta, 0.0)
	if _pause > 0.0:
		_pause -= delta
		_body.position.y = 0.0
		_tail.rotation.z = sin(_t * 3.0) * 0.25
		_body.rotation.z = sin(_t * 5.0) * 0.05
		return
	var v := speed * (3.0 if _panic > 0.0 else 1.0)
	position.x += _dir * v * delta
	if position.x > x_max or position.x < x_min:
		position.x = clampf(position.x, x_min, x_max)
		_dir = -_dir
		rotation.y = 0.0 if _dir > 0 else PI
		_pause = randf_range(0.4, 2.0)
	elif randf() < 0.004:
		_pause = randf_range(0.3, 1.2)
	_body.position.y = absf(sin(_t * 18.0)) * 0.025
	_tail.rotation.z = sin(_t * 14.0) * 0.4
