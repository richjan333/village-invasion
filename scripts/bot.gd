class_name Bot
extends Node
# Dev-only autopilot used to smoke-test and balance the level without a human.

var player: Player
var _jump_pulse := 0.0
var _log_t := 0.0
var _crouch_until := 0.0
var _elapsed := 0.0

var _legacy_arena := "--navtest" in OS.get_cmdline_user_args()      # navtest drops the hero into the arena flag but expects the side-view bot

func _physics_process(delta: float) -> void:
	if player == null:
		return
	_elapsed += delta
	_log_t += delta
	if _log_t >= 15.0 or Game.state == Game.State.WIN or Game.state == Game.State.LOSE:
		if _log_t >= 15.0 or not _final_logged:
			_log_t = 0.0
			print("t=%5.1f x=%6.1f hp=%3d kills=%3d villagers=%d/%d enemies=%d state=%d" % [
				_elapsed, player.global_position.x, player.health, Game.kills, Game.npcs_alive, Game.npcs_total,
				get_tree().get_nodes_in_group("enemy").size(), Game.state])
	if Game.state == Game.State.WIN or Game.state == Game.State.LOSE:
		_final_logged = true
		print("BOT RESULT: %s in %.1fs, kills=%d, villagers=%d/%d, hp=%d" % [
			"WIN" if Game.state == Game.State.WIN else "LOSE", _elapsed, Game.kills, Game.npcs_alive, Game.npcs_total, player.health])
		get_tree().quit()
		return
	if _elapsed > 900.0:
		print("BOT RESULT: TIMEOUT at x=%.1f" % player.global_position.x)
		get_tree().quit()
		return
	if player.arena and not _legacy_arena:
		_arena_step()
		return
	var px := player.global_position.x
	var pivot := player.global_position + Vector3(0, 1.1, 0)
	# nearest enemy
	var best: Enemy = null
	var best_d := 18.0
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead:
			continue
		var d := absf(e.global_position.x - px)
		if d < best_d and _los(pivot, e):
			best_d = d
			best = e
	# anti-stall: if we have not progressed for a while, just push forward
	if px > _best_x + 0.5:
		_best_x = px
		_stall = 0.0
	else:
		_stall += delta
	var forced := _stall > 5.0
	if forced:
		best = null
		best_d = 99.0
	if _stall > 9.0:
		_stall = 0.0
	var inp := player.inp
	inp.shoot = false
	inp.reload = false
	inp.jump_pressed = false
	inp.jump_held = false
	inp.cover_pressed = false
	var move := 1.0
	if best:
		var to := best.aim_point() - pivot
		var ang := atan2(to.y, to.x) + randf_range(-0.07, 0.07)
		player.aim_dir = Vector2(cos(ang), sin(ang))
		inp.shoot = best_d < 11.0 and player.ammo > 0
		var stop_dist := 5.0 if best.kind == "runner" else (9.0 if best.kind == "heavy" else 6.0)
		if best_d < stop_dist:
			move = 0.0
		if best.global_position.x < px and best_d < 6.0:
			move = 0.0   # turn and fight instead of running into the horde
	else:
		player.aim_dir = Vector2.RIGHT
	if player.ammo <= 0 and not player.reloading:
		inp.reload = true
	inp.move = move
	# jump over obstacles
	_jump_pulse -= delta
	if player.is_on_wall() and player.is_on_floor() and _jump_pulse <= 0.0 and move != 0.0:
		inp.jump_pressed = true
		_jump_pulse = 0.4
	if _jump_pulse > 0.2:
		inp.jump_held = true
	# when hurt, walk back to the nearest barricade and heal behind it
	if player.health < 60:
		_healing = true
	elif player.health >= 95:
		_healing = false
	inp.crouch = false
	if _healing:
		var target_x := _nearest_cover(px)
		if player.in_cover:
			inp.move = 0.0
			inp.shoot = best != null and best_d < 11.0 and player.ammo > 0
		elif Game.cover_range_at(px) != Vector2.ZERO and player.is_on_floor():
			inp.move = 0.0
			inp.cover_pressed = true
		elif absf(target_x - px) > 0.6:
			inp.move = signf(target_x - px)
		if forced:
			_healing = false
	elif player.in_cover:
		inp.move = 0.0
		inp.cover_pressed = true

var _final_logged := false
var _healing := false
var _best_x := -99.0
var _stall := 0.0

var _arena_logged := false

func _arena_step() -> void:
	if not _arena_logged:
		_arena_logged = true
		print("BOT ARENA: entered at t=%.1f x=%.1f z=%.1f" % [_elapsed, player.global_position.x, player.global_position.z])
	var inp := player.inp
	inp.shoot = false
	inp.reload = player.ammo <= 0 and not player.reloading
	inp.jump_pressed = false
	inp.jump_held = false
	inp.cover_pressed = false
	inp.crouch = false
	var best: Enemy = null
	var best_d := INF
	var pivot := player.global_position + Vector3(0, 1.05, 0)
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead:
			continue
		var d := Vector2(e.global_position.x - pivot.x, e.global_position.z - pivot.z).length()
		if d < best_d:
			best_d = d
			best = e
	var move := Vector2.RIGHT if BackStreet.bot_dir == Vector2.ZERO else BackStreet.bot_dir      # (BackStreet shows the way through the streets behind the village)
	if best:
		var to := best.aim_point() - pivot
		to.y = 0.0
		if to.length_squared() > 0.0001:
			player.arena_aim = to.normalized()
		var toward := Vector2(player.arena_aim.x, player.arena_aim.z)
		var distance_goal := 8.0 if player.reloading else 5.5
		var radial := clampf((best_d - distance_goal) * 0.7, -1.0, 1.0)
		# Circle the target and reverse the dodge periodically.
		var dodge := 1.0 if fmod(_elapsed, 5.0) < 2.5 else -1.0
		move = toward * radial + Vector2(-toward.y, toward.x) * dodge * 0.65
		inp.shoot = best_d < 11.0 and player.ammo > 0 and _los(pivot, best)
	# Turn back before reaching the arena bounds.
	var pos := Vector2(player.global_position.x, player.global_position.z)
	for axis in 2:
		if pos[axis] < player.arena_min[axis] + 2.0:
			move[axis] = maxf(move[axis], 0.8)
		elif pos[axis] > player.arena_max[axis] - 2.0:
			move[axis] = minf(move[axis], -0.8)
	move = move.limit_length()
	inp.move = move.x
	inp.move_z = move.y

func _los(from: Vector3, e: Enemy) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, e.aim_point(), 1)
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _nearest_cover(px: float) -> float:
	var best := px
	var best_d := 1e9
	for c in Game.covers:
		var mid := (c.x + c.y) / 2.0
		var d := absf(mid - px)
		if d < best_d:
			best_d = d
			best = mid
	return best
