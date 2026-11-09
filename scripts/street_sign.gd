@tool
class_name StreetSign
extends Node3D
# A painted sign or label in scenes/scenery.tscn (shop name, bus stop, banner text, enamel plate ...): text and colours are stored here and drawn
# by a Label3D, optionally on a flat plate behind it. Move / rotate / duplicate it in the Godot editor like any other scenery node.

@export_multiline var text := "NÁPIS":
	set(v):
		text = v
		_rebuild()
@export var font_px := 96:
	set(v):
		font_px = v
		_rebuild()
@export var pixel_size := 0.0035:      # metres per font pixel (bigger = bigger letters)
	set(v):
		pixel_size = v
		_rebuild()
@export var color := Color(1, 1, 1):
	set(v):
		color = v
		_rebuild()
@export var outline_color := Color(0.1, 0.05, 0.1):
	set(v):
		outline_color = v
		_rebuild()
@export var outline_px := 12:
	set(v):
		outline_px = v
		_rebuild()
@export var shaded := false:
	set(v):
		shaded = v
		_rebuild()
@export var depth_test := true:      # off: the text is drawn over everything (like the car-park P)
	set(v):
		depth_test = v
		_rebuild()
@export_group("Plate")
@export var plate_size := Vector2.ZERO:      # 0 = no plate; otherwise width x height of the board behind the text (m)
	set(v):
		plate_size = v
		_rebuild()
@export var plate_color := Color(0.95, 0.94, 0.9):
	set(v):
		plate_color = v
		_rebuild()
@export var plate_offset := Vector3(0, 0, -0.025):      # where the plate sits relative to the text
	set(v):
		plate_offset = v
		_rebuild()
@export_group("")

var _kids: Array[Node] = []

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for k in _kids:
		if is_instance_valid(k):
			k.queue_free()
	_kids.clear()
	var own: MeshInstance3D = null
	if plate_size.x > 0.0 and plate_size.y > 0.0:
		var mi := MeshInstance3D.new()
		own = mi
		var bm := BoxMesh.new()
		bm.size = Vector3(plate_size.x, plate_size.y, 0.03)
		mi.mesh = bm
		mi.material_override = Art.toon(plate_color, Color.BLACK, 0.0, false)
		mi.position = plate_offset
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)      # no owner: only this node is saved into the scene
		_kids.append(mi)
	var l := Label3D.new()
	l.text = text
	l.font_size = font_px
	l.pixel_size = pixel_size
	l.modulate = color
	l.outline_modulate = outline_color
	l.outline_size = outline_px
	l.shaded = shaded
	l.double_sided = false
	l.no_depth_test = not depth_test
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	_kids.append(l)
	var fitted := SignFit.fit(l, self, Vector2.ZERO, own)
	if fitted:
		_kids.append(fitted)
	update_gizmos()      # editor: the click box follows the text

# Turns a Label3D made by the level generator (and the plate behind it, if any) into a StreetSign with the same look.
static func from_label(l: Label3D, plate: MeshInstance3D = null) -> StreetSign:
	var s := StreetSign.new()
	s.transform = l.transform
	s.text = l.text
	s.font_px = l.font_size
	s.pixel_size = l.pixel_size
	s.color = l.modulate
	s.outline_color = l.outline_modulate
	s.outline_px = l.outline_size
	s.shaded = l.shaded
	s.depth_test = not l.no_depth_test
	if plate != null:
		var size := Vector2.ONE
		if plate.mesh is BoxMesh:
			var b := (plate.mesh as BoxMesh).size
			size = Vector2(b.x, b.y)
		elif plate.mesh is QuadMesh:
			size = (plate.mesh as QuadMesh).size
		s.plate_size = size
		var mat := plate.material_override
		if mat is ShaderMaterial and (mat as ShaderMaterial).get_shader_parameter("albedo") != null:
			s.plate_color = (mat as ShaderMaterial).get_shader_parameter("albedo")
		elif mat is StandardMaterial3D:
			s.plate_color = (mat as StandardMaterial3D).albedo_color
		s.plate_offset = l.transform.affine_inverse() * plate.position
	return s
