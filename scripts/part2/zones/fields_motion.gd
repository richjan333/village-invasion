extends Node3D
# Local lifetime for cover registrations and the purely decorative beam.
# No damage, hit points, triggers or camera changes are attached to the beam.
var tractor: Node3D
var beam: Node3D
var _time := 0.0
var _covers: Array[Vector2] = []
var _marks: Array[Label3D] = []

func register_cover(span: Vector2) -> void:
	_covers.append(span)
	if not Game.covers.has(span):
		Game.covers.append(span)
	var k := Part2Kit.new(self)
	var mark := k.label("[C]", Vector3((span.x + span.y) * 0.5, 1.65, 1.8), 48, 0.004, Color("a5ebc6"))
	mark.visible = false
	_marks.append(mark)

func finish() -> void:
	set_process(true)

func _exit_tree() -> void:
	for span in _covers:
		Game.covers.erase(span)

func _process(delta: float) -> void:
	if not Game.part2:
		return
	_time += delta
	if is_instance_valid(tractor):
		tractor.position.y = 4.2 + sin(_time * 0.65) * 0.28
		tractor.rotation.y = _time * 0.16
		tractor.rotation.z = sin(_time * 0.4) * 0.07
	if is_instance_valid(beam):
		beam.transparency = 0.06 + (sin(_time * 1.4) + 1.0) * 0.04
	var player := Game.player as Node3D
	for i in _marks.size():
		_marks[i].visible = player != null and absf(player.global_position.x - (_covers[i].x + _covers[i].y) * 0.5) < 2.3
