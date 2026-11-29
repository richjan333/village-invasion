class_name MilanScene
extends Node
# Kája leaves the house and meets uncle Milan (who already woke him by phone): one continuous take on the dusk street. Nobody is teleported and the camera
# never cuts - it glides in on the spot where the two meet, follows Kája out again and hands back to the normal follow cam while he walks. Enter / Space skips it.

const MEET_X := 4.3          # where the talk happens
const WALK := 2.6            # Kája's walking pace in m/s (the walk cycle is driven with the same number, so the feet do not slide)
const RUN := 6.0             # Milan's sprint in m/s

var _skip := false
var _tweens: Array[Tween] = []

func play(player: Player, cam: Camera3D, level: Level) -> void:
	_skip = false
	var milan := level.milan
	if not is_instance_valid(milan):      # e.g. a test that skipped the intro already removed him
		return
	player.facing = 1
	player.set_yaw(0.0)
	var start_x := player.global_position.x
	# the camera glides from the doorstep to the meeting place while Milan is still out of sight
	cam.focus_active = true
	_tween(cam, "focus_pos", Vector2(MEET_X - 0.3, 1.35), 2.4, Tween.TRANS_SINE)
	_tween(cam, "focus_dist", 6.4, 2.4, Tween.TRANS_SINE)
	# Milan sprints in from the right and brakes in front of the hero; Kája hears him and takes a few steps to meet him
	milan.position = Vector3(MEET_X + 14.0, 0.0, 0.2)
	milan.facing = -1
	milan.visible = true
	var arrive := 2.4
	_tween(milan, "position:x", MEET_X + 1.1, arrive, Tween.TRANS_QUAD, Tween.EASE_OUT)
	await _pause(0.7)
	_walk(player, MEET_X - 1.2, 1.2)
	await _pause(arrive - 0.7)
	_stop(player)
	# 1) Milan, out of breath, panics and points at the sky
	Game.say("STRÝC MILAN: Kájo! Vidíš je?! Já ti to říkal! Zamknu se doma a zabedním okna!", 4.0)
	milan.say("Američani!!!", 2.6)
	_flail(milan, 3.6)
	await _pause(4.2)
	# 2) Kája raises the flintlock, resolute
	Game.say("KÁJA: Strejdo?! Mě tu nikdo imperializovat nebude! Jdu na ÚV, ať mi řeknou, co dál.", 4.2)
	if player.has_gun:
		_tween(player._gun_pivot, "rotation:z", 1.1, 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
	await _pause(4.4)
	milan.say("Ať ti flinta pálí!", 2.0)
	_flail(milan, 1.6)
	await _pause(2.2)
	# 3) Kája marches on to the right, Milan turns and runs home the other way; the camera follows Kája out of the scene
	milan.facing = 1
	var march_to := MEET_X + 6.0
	var march := (march_to - player.global_position.x) / WALK
	_walk(player, march_to, march)
	_tween(cam, "focus_pos", Vector2(march_to - 1.0, 1.35), march, Tween.TRANS_SINE)
	_tween(cam, "focus_dist", 8.5, march, Tween.TRANS_SINE)
	_tween(milan, "position:x", MEET_X - 10.0, 2.6, Tween.TRANS_QUAD, Tween.EASE_IN)
	await _pause(march)
	_stop(player)
	if _skip:
		player.global_position.x = march_to
	for t in _tweens:
		if t.is_valid():
			t.kill()
	cam.focus_active = false      # hand back to the follow cam, which eases the focus out by itself
	milan.visible = false
	if player.has_gun:
		player._gun_pivot.rotation.z = 0.0
	queue_free()

func _input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or GameInput.is_joy_confirm(event):
		_skip = true

func _pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _skip:
		await get_tree().process_frame

func _tween(obj: Object, prop: String, to: Variant, secs: float, trans := Tween.TRANS_LINEAR, ease_ := Tween.EASE_IN_OUT) -> void:
	var tw := create_tween()
	tw.tween_property(obj, prop, to, secs).set_trans(trans).set_ease(ease_)
	_tweens.append(tw)

# Kája walks to x at the common pace; the walk cycle runs for exactly as long as he moves
func _walk(p: Player, x: float, secs: float) -> void:
	p.script_speed = WALK
	_tween(p, "global_position:x", x, secs)

func _stop(p: Player) -> void:
	p.script_speed = 0.0

# flailing arms: the standing NPC's body spring is kicked left and right (it tilts him like a wobbling puppet)
func _flail(m: Npc, seconds: float) -> void:
	var tw := create_tween()
	for i in int(seconds / 0.4):
		tw.tween_callback(func(): m._kick_v += (14.0 if i % 2 == 0 else -14.0))
		tw.tween_interval(0.4)
	_tweens.append(tw)
