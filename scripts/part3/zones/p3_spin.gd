class_name P3Spin
extends Node3D
# A part that moves on its own in the part-3 scenery: the airfield radar and the anemometer cups turn (swing = 0), the windsock
# swings on its pole in the gusts (swing = amplitude in radians). Children are the moving geometry; only a few exist.

var axis := Vector3.UP
var speed := 1.0       # rad/s when turning; the swing's tempo otherwise
var swing := 0.0
var _t := 0.0
var _base: Basis

static func make(parent: Node3D, at: Vector3, speed_v: float, swing_v := 0.0, axis_v := Vector3.UP) -> P3Spin:
	var s := P3Spin.new()
	s.position = at
	s.speed = speed_v
	s.swing = swing_v
	s.axis = axis_v.normalized()
	parent.add_child(s)
	return s

func _ready() -> void:
	_base = transform.basis
	_t = position.x * 0.37      # neighbours do not move in step

func _process(delta: float) -> void:
	_t += delta
	if swing > 0.0:
		var a := swing * (sin(_t * speed) + 0.45 * sin(_t * speed * 2.3 + 1.1))
		transform.basis = _base * Basis(axis, a)
	else:
		rotate(axis, speed * delta)
