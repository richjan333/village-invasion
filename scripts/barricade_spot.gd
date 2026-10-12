@tool
class_name BarricadeSpot
extends Node3D
# A barricade the neighbours build in the first minute (milestone 6, editable). Stored in scenes/scenery.tscn; in the game the level creates a BarricadeSite (the
# junk pile, built piece by piece), the cover range and the neighbours behind it, and removes the marker. Move it along x to move the whole barricade.
# `models` are the villagers who hide behind it ("villager_old" is unarmed, the others carry a gun).

@export_enum("sandbags", "hay", "panels") var kind := "sandbags":
	set(v):
		kind = v
		_preview()
@export var models := PackedStringArray(["villager_cap"]):
	set(v):
		models = v
		_preview()

var _box: MeshInstance3D
var _label: Label3D

func _ready() -> void:
	_preview()

func _preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if _box == null:
		_box = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.9, 1.0, 0.8)
		_box.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.7, 0.3, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_box.material_override = m
		_box.position = Vector3(0, 0.5, 0.95)
		add_child(_box)
		_label = Label3D.new()
		_label.position = Vector3(0, 1.6, 0.95)
		_label.pixel_size = 0.01
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(_label)
	_label.text = "%s (%d)" % [kind, models.size()]

func half_width() -> float:
	return 1.5 if kind == "hay" else (1.35 if kind not in ["sandbags", "panels"] else 1.45)

func to_scene_node() -> BarricadeSpot:
	var n := BarricadeSpot.new()
	n.kind = kind
	n.models = models
	n.position = position
	return n
