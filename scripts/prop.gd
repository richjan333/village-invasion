@tool
class_name Prop
extends Node3D
# One piece of scenery (house, tree, fence, lamp, ...) in scenes/scenery.tscn. Only the model name is stored in the scene; the toon-styled
# model is built here, so the scene stays a small text file and you can move / rotate / scale / duplicate / delete props in the Godot editor.
# To add something new: duplicate a Prop (Ctrl+D) or add a new Prop node and type the model name (file name in assets/models/ without .glb).

@export var model := "":
	set(v):
		model = v
		_rebuild()
@export var outline := true:
	set(v):
		outline = v
		_rebuild()
@export var shadow := true:
	set(v):
		shadow = v
		_rebuild()

var _inst: Node3D

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _inst != null and is_instance_valid(_inst):
		_inst.queue_free()
		_inst = null
	if model == "":
		return
	_inst = Art.model(model, outline)
	if _inst == null:
		return
	if not shadow or model in Art.NO_SHADOW_MODELS:
		_no_shadow(_inst)
	add_child(_inst)          # no owner: the model is not saved into the scene, only this node is

func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)
