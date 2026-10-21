class_name Part2Setpieces
extends Node3D
## Small integration owner: field tutorial and the independent farm controller.
var field_beam: AbductionBeam
var finale: JzdFinale
var _player: Player
var _director: Part2Director
var _tractor: Node3D
var _lift: Tween
var _introduced := false
var _landed := false
var _spawner: Spawner
var _hud: Hud
var _camera: Camera3D
var _evidence: Part2Evidence
var _checkpoint := {}
var _saved_objective := ""

func setup(p: Player, d: Part2Director, s: Spawner, h: Hud, c: Camera3D, e: Part2Evidence) -> void:
	_spawner = s
	_hud = h
	_camera = c
	_evidence = e
	# D5 is a witnessed event, never an early claim of three already-saved cows.
	e.level.remove_interactable("clue_d5")
	_player = p
	_director = d
	var site := ZoneFields.beam_site()
	_tractor = site.tractor
	field_beam = AbductionBeam.new()
	add_child(field_beam)
	field_beam.global_position = Vector3(ZoneFields.CLUE_X - 0.8, 0, 0)
	field_beam.show_source = true      # the cone needs a visible source, not light from nowhere
	field_beam.height = 9.4             # ... low enough that the saucer sits inside the picture
	field_beam.setup(p, Vector3(ZoneFields.CLUE_X - 5, 2.5, 0))
	field_beam.disabled.connect(_land)
	field_beam.phase_changed.connect(_field_phase)
	finale = JzdFinale.new()
	Part2.root.get_node("FrameB").add_child(finale)      # the farm lives in frame B: local coordinates stay route x
	finale.setup(p, d, s, h, c, e)
	finale.started.connect(_save_checkpoint)

func _physics_process(_delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or _player.dead:
		return
	if not _introduced and _player.global_position.x >= ZoneFields.CLUE_X - 14 and _player.global_position.x < 1450 and not _director.is_fighting() and get_tree().get_nodes_in_group("enemy").is_empty():
		_introduced = true
		_director.set_physics_process(false)
		Game.say("Fanda: To není dobytek! To je základní prostředek!\nKája: Ten zářící válec je napájecí uzel. Tři zásahy a paprsek zhasne.", 6.5)
		_hud.show_hint("Paprsek ublíží jen v kruhu na zemi. Střílej do zářícího UZLU (3 zásahy).", 10.0)
		_saved_objective = _hud._objective.text.trim_prefix("◆ ")
		_hud.set_objective("Znič napájecí uzel – zářící válec u přívěsu (3 zásahy)")
		field_beam.start()
	if _introduced and not _landed and absf(_player.global_position.x - ZoneFields.CLUE_X) > 45:
		# Tutorial is optional; walking away safely releases the tractor.
		field_beam.shutdown()

func _field_phase(phase: int) -> void:
	if not is_instance_valid(_tractor):
		return
	if _lift:
		_lift.kill()
	_lift = create_tween()
	_lift.tween_property(_tractor, "position:y", 4.2 if phase == AbductionBeam.Phase.ACTIVE else 0.0, 2.5 if phase == AbductionBeam.Phase.ACTIVE else 1.0).set_trans(Tween.TRANS_SINE)

func _land() -> void:
	_landed = true
	if _lift:
		_lift.kill()
	if is_instance_valid(_tractor):
		_lift = create_tween()
		_lift.tween_property(_tractor, "position:y", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	_director.set_physics_process(true)
	Game.say("Fanda: Základní prostředek zachráněn. Krávy se dořeší.", 4)
	if _saved_objective != "":
		_hud.set_objective(_saved_objective)      # back to where the road leads

func _save_checkpoint() -> void:
	_checkpoint = {"kills": Game.kills, "time": Game.time}

# Main calls this before its generic scene reload on Enter after death.
func retry_finale() -> bool:
	if _checkpoint.is_empty() or Game.state != Game.State.LOSE:
		return false
	for group in ["enemy", "projectile"]:
		for actor in get_tree().get_nodes_in_group(group):
			actor.remove_from_group(group)
			actor.queue_free()
	finale.free()
	Game.kills = int(_checkpoint.kills)
	Game.time = float(_checkpoint.time)
	_player.dead = false
	_player.locked = false
	_player.invulnerable = false
	_player.in_cover = false
	_player.dashing = false
	_player.velocity = Vector3.ZERO
	_player.global_position = Vector3(Part2.world_x(1744.0), 0.05, 0)
	_player.heal(Player.MAX_HEALTH)
	_player.equip_weapon("e58")
	_player.stand_up(0.3)
	_camera.focus_active = false
	_camera.distance = 17.0
	_camera.snap()
	_hud.create_tween().tween_property(_hud._center, "modulate:a", 0.0, 0.2)
	_hud.create_tween().tween_property(_hud._dim, "color:a", 0.0, 0.2)
	finale = JzdFinale.new()
	Part2.root.get_node("FrameB").add_child(finale)
	finale.setup(_player, _director, _spawner, _hud, _camera, _evidence)
	finale.started.connect(_save_checkpoint)
	Game.set_state(Game.State.PLAY)
	_hud.set_objective("Zpět u vrátnice. Zastav poslední svoz za kravínem.")
	return true
