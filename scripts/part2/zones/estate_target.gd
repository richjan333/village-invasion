extends Solid
# Reusable wooden practice target: accepts the same ray hits as combat targets,
# but never counts as an enemy, blocks progression or awards a kill.
var board: Node3D
var _cooldown := false
var _explained := false

func take_damage(_amount: int, _kind := "") -> void:
	if _cooldown or not is_instance_valid(board):
		return
	_cooldown = true
	var rest := board.rotation.z
	var tween := create_tween()
	tween.tween_property(board, "rotation:z", rest + 0.18, 0.09)
	tween.tween_property(board, "rotation:z", rest, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): _cooldown = false)
	if not _explained:
		_explained = true
		Game.say("Kája: Osm ran. A teď zkusit přebít za pytli. [R]", 4.0)
