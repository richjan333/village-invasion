extends Node3D
# Warning circles are only visible during a real, timed ship strike.
var _rings: Array[Node3D] = []
var _was_warning := [false, false]

func _ready() -> void:
	for center in Square.DANGER_ZONES:
		var marker := Node3D.new()
		marker.position = center + Vector3(0, .035, 0)
		add_child(marker)
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 2.97
		mesh.outer_radius = 3.12
		mesh.rings = 48
		mesh.ring_segments = 4
		ring.mesh = mesh
		ring.material_override = Art.visual.material(Color("ed7845"), .8, 0, 6, false, false, Color("d54626"), .5)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(ring)
		var label := Label3D.new()
		label.text = "DOPAD LODI\nUSTUP Z KRUHU"
		label.font_size = 40
		label.pixel_size = .009
		label.position.y = 1.0
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.add_child(label)
		marker.hide()
		_rings.append(marker)

func _process(_delta: float) -> void:
	var main := get_tree().current_scene
	if not is_instance_valid(main) or main.get("arena") == null: return
	var arena: Node = main.arena
	for i in _rings.size():
		var on: bool = not Game.part2 and arena._strike_warning.size() > i and arena._strike_warning[i] >= 0.0 and arena.state == arena.State.FIGHT
		_rings[i].visible = on
		if on:
			_rings[i].scale = Vector3.ONE * (1.0 + .025 * sin(Time.get_ticks_msec() * .018))
		elif _was_warning[i]:
			Fx.burst(Square.DANGER_ZONES[i] + Vector3(0, .2, 0), Color("a48b70"), 18, 3.2, .12, 1.1, 3.0)
		_was_warning[i] = on
