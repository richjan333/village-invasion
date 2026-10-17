@tool
class_name NeighbourSpot
extends Node3D
# A neighbour (milestone 6, editable): where one of the villagers stands - in a window, on a balcony, a roof or a scaffold. Stored in scenes/scenery.tscn;
# in the editor it shows the villager model, in the game the level turns it into a real Npc (the marker itself is removed).
# Move it to move the neighbour, change the model / mode / face in the inspector, duplicate it for another one, delete it to get rid of him.
# Position: x along the street, y the sill / floor height, z the depth (windows -1.15 - set-back).

@export var model := "villager_cap":
	set(v):
		model = v
		_preview()
@export var armed := true
@export_enum("window", "cover", "stand") var mode := "window"
@export_enum("right:1", "left:-1") var face := 1:
	set(v):
		face = v
		_preview()
@export var phase2 := false           # appears only when the barricades are done (after the first minute)
@export var open_window := true       # draw the lit open window pane behind him (window mode)

var _shown: Node3D

func _ready() -> void:
	_preview()

func _preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if _shown:
		_shown.queue_free()
	_shown = Art.model(model, false)
	if _shown:
		_shown.scale.x = float(face)
		add_child(_shown)
	update_gizmos()

func to_scene_node() -> NeighbourSpot:
	var n := NeighbourSpot.new()
	n.model = model
	n.armed = armed
	n.mode = mode
	n.face = face
	n.phase2 = phase2
	n.open_window = open_window
	n.position = position
	return n
