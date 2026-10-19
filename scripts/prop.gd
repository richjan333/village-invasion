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

# In the editor the Model field offers every model in assets/models (you can still type a name).
static var _model_names := PackedStringArray()

static func model_names() -> PackedStringArray:
	if _model_names.is_empty():
		var names := PackedStringArray()
		for f in DirAccess.get_files_at("res://assets/models"):
			var f2 := f.trim_suffix(".import")
			if f2.ends_with(".glb") and not names.has(f2.get_basename()):
				names.append(f2.get_basename())
		names.sort()
		_model_names = names
	return _model_names

func _validate_property(property: Dictionary) -> void:
	if property.name == "model":
		property.hint = PROPERTY_HINT_ENUM_SUGGESTION
		property.hint_string = ",".join(model_names())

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
	update_gizmos()           # editor: the click box (addons/village_editor/pick_gizmo.gd) follows the model

func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)
