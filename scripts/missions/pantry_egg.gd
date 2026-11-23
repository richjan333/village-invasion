class_name PantryEgg
extends StaticBody3D
# One alien egg from the neighbour's shed (PantryMission): lies in the hero's plane so his shots hit it (layer 4, like the enemies),
# glows and throbs faster as it gets ready to hatch, bursts in green slime when shot.

var mission: Node
var hp := 6
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.32
	cs.shape = sp
	add_child(cs)
	_mesh = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.26
	m.height = 0.62
	_mesh.mesh = m
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color("5a3a6a")
	_mat.emission_enabled = true
	_mat.emission = Color(0.35, 1.0, 0.45)
	_mat.emission_energy_multiplier = 0.4
	_mat.roughness = 0.25
	_mesh.material_override = _mat
	add_child(_mesh)

# ready: 0..1 how close it is to hatching - the throb quickens and brightens
func pulse(ready: float) -> void:
	var f := 2.0 + 10.0 * ready
	var s := 1.0 + (0.06 + 0.12 * ready) * sin(Time.get_ticks_msec() * 0.001 * f)
	_mesh.scale = Vector3(s, 2.0 - s, s)
	_mat.emission_energy_multiplier = 0.4 + 2.2 * ready * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * f))

func take_damage(amount: int, _kind := "", _attacker: Node3D = null) -> void:
	hp -= amount
	Fx.burst(global_position, Color(0.4, 1.0, 0.5), 6, 2.5, 0.05, 0.3)
	if hp <= 0:
		Fx.burst(global_position, Color(0.4, 1.0, 0.5), 16, 3.5, 0.07, 0.5)
		Sfx.play_at("enemy_death", global_position.x, -6.0, 1.6)
		if mission:
			mission.egg_destroyed(self)
		queue_free()
