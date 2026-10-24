class_name MilanScene
extends Node
# Kája leaves the house and meets uncle Milan (who already woke him by phone): a short animated talk on the dusk street, shot close up. Enter / Space skips it.

const STAGE_X := 4.6

var _skip := false

func play(player: Player, cam: Camera3D, level: Level) -> void:
	_skip = false
	var milan := level.milan
	if not is_instance_valid(milan):      # e.g. a test that skipped the intro already removed him
		return
	player.global_position = Vector3(2.4, 0.05, 0.0)
	player.facing = 1
	player.set_yaw(0.0)
	cam.focus_active = true
	cam.focus_pos = Vector2(STAGE_X - 0.5, 1.25)   # close up on the two of them
	cam.focus_dist = 5.2
	cam.snap()
	# Milan comes running from the right, hopping, and stops in front of the hero
	milan.position = Vector3(STAGE_X + 5.0, 0.0, 0.2)
	milan.facing = -1
	milan.visible = true
	var run := create_tween()
	run.tween_property(milan, "position:x", STAGE_X + 0.4, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	run.tween_callback(func():      # he skids to a halt: a puff of dust from the heels and a little hop
		Fx.burst(milan.global_position + Vector3(0.3, 0.05, 0.0), Color(0.8, 0.66, 0.52), 6, 1.6, 0.07, 0.4, 2.5)
		_hop(milan, 1, 0.12))
	await _pause(1.4)
	player.script_speed = 3.0
	var step := create_tween()
	step.tween_property(player, "global_position:x", 3.3, 0.7)
	await _pause(0.7)
	player.script_speed = 0.0
	# 1) Milan: panic, waves his arms, points at the sky
	Game.say("STRÝC MILAN: Kájo! Vidíš je?! Já ti to říkal! Zamknu se doma a zabedním okna!", 3.4)
	milan.say("Američani!!!", 2.6)
	_flail(milan, 3.2)
	_wave(milan, 3.2)
	await _pause(3.5)
	# 2) Kája: raises the flintlock, resolute
	Game.say("KÁJA: Strejdo?! Mě tu nikdo imperializovat nebude! Jdu na ÚV, ať mi řeknou, co dál.", 4.0)
	if player.has_gun:
		create_tween().tween_property(player._gun_pivot, "rotation:z", 1.1, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.5).timeout.connect(func(): milan._kick_v += 18.0)      # Milan flinches at the raised gun
	await _pause(2.2)
	milan.facing = -1
	milan.say("Ať ti flinta pálí!", 2.0)
	_flail(milan, 1.6)
	milan.gesture_r = 2.7
	await _pause(2.0)
	milan.gesture_r = 0.0
	# 3) Kája marches off to the right, Milan gives way and runs away down the street
	player.script_speed = 3.0
	create_tween().tween_property(player, "global_position:x", STAGE_X + 2.6, 1.5)
	milan.facing = -1      # he steps back out of the way, facing Kája, then turns and bolts
	var away := create_tween()
	away.tween_property(milan, "position:x", STAGE_X + 1.1, 0.5).set_trans(Tween.TRANS_SINE)
	away.tween_callback(func(): milan.facing = 1)
	away.tween_property(milan, "position:x", STAGE_X + 8.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _pause(1.9)
	player.script_speed = 0.0
	cam.focus_active = false
	milan.visible = false
	queue_free()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_skip = true

func _pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _skip:
		await get_tree().process_frame

# little jumps on the spot: n hops of the given height over about `n * 0.2` seconds
func _hop(n: Node3D, count: int, height: float) -> void:
	var base := n.position.y
	var tw := create_tween()
	for i in count:
		tw.tween_property(n, "position:y", base + height, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "position:y", base, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

# arms thrown up: one points at the sky, the other waves (ArmL / ArmR gestures, used while he stands still), then they drop again
func _wave(m: Npc, seconds: float) -> void:
	m.gesture_r = 2.7
	var tw := create_tween()
	for i in int(seconds / 0.35):
		tw.tween_callback(func(): m.gesture_l = 2.0 if i % 2 == 0 else 2.9)
		tw.tween_interval(0.35)
	tw.tween_callback(func():
		m.gesture_l = 0.0
		m.gesture_r = 0.0)

# flailing arms: the standing NPC's body spring is kicked left and right (it tilts him like a wobbling puppet)
func _flail(m: Npc, seconds: float) -> void:
	var tw := create_tween()
	for i in int(seconds / 0.4):
		tw.tween_callback(func(): m._kick_v += (14.0 if i % 2 == 0 else -14.0))
		tw.tween_interval(0.4)
