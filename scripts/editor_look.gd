@tool
class_name EditorLook
extends Node3D
# Only in the Godot editor: the game's dusk sky, light and colours (Env.build) while you edit scenes/scenery.tscn, so the street looks like in
# the game. Fog is off in the editor (it would hide everything a few dozen metres away). In the game this node does nothing: main.gd lights the world.

func _ready() -> void:
	if not Engine.is_editor_hint():
		return
	Env.build(self)
	for c in get_children():
		if c is WorldEnvironment and (c as WorldEnvironment).environment != null:
			(c as WorldEnvironment).environment.fog_enabled = false
