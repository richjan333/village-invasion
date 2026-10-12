@tool
class_name Solid
extends StaticBody3D
# An invisible box collider (layer 1: the hero, the aliens and their bolts stop at it). Stored in scenes/scenery.tscn; the debug box is only drawn in the editor.

@export var size := Vector3.ONE:
	set(v):
		size = v
		_rebuild()

func _ready() -> void:
	collision_layer = 1
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		c.queue_free()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)

static func make(center: Vector3, box_size: Vector3) -> Solid:
	var s := Solid.new()
	s.size = box_size
	s.position = center
	return s

func to_scene_node() -> Solid:
	var s := Solid.new()
	s.size = size
	s.transform = transform
	return s
