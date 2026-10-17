extends StaticBody3D
# Separate ray target: the existing weapon sends damage without an impact position.
var enemy: Enemy

func take_damage(amount: int, _kind := "") -> void:
	if is_instance_valid(enemy):
		enemy.take_damage(amount, "eye")
