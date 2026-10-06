extends StaticBody3D
# Test target: takes damage, flashes, dies and respawns.

signal died

var max_health := 30
var health := 30
var _mat := StandardMaterial3D.new()
var _alive := true

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.8, 0.8)
	mi.mesh = box
	_mat.albedo_color = Color(0.8, 0.25, 0.3)
	mi.material_override = _mat
	mi.position.y = 0.9
	add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)

func take_damage(amount: int) -> void:
	if not _alive:
		return
	health -= amount
	_mat.albedo_color = Color.WHITE
	create_tween().tween_property(_mat, "albedo_color", Color(0.8, 0.25, 0.3), 0.15)
	if health <= 0:
		_die()

func _die() -> void:
	_alive = false
	died.emit()
	visible = false
	collision_layer = 0
	await get_tree().create_timer(2.0).timeout
	health = max_health
	_alive = true
	visible = true
	collision_layer = 4
