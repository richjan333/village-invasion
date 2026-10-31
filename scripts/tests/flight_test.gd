extends Node
# Flight prototype of part 3 (docs/DESIGN_part3_talir.md §3.5–3.6), on its own, outside the walking game.
#   godot --path . res://scenes/tests/flight_test.tscn                          play it (arrows/WASD, LMB shoot, Shift/RMB spray, R reload)
#   ... -- --flightbot                                                            the autopilot flies the whole route
#   ... -- --flight-x=3700                                                        start at a route x (fields 0, clouds 1800, ship 3600, deck 5000)
#   ... -- --shot=/tmp/f.png --flight-x=600 [--shot-delay=3]                      screenshot (autopilot + a few enemies), needs a window
#   godot --headless --fixed-fps 60 --path . res://scenes/tests/flight_test.tscn -- --flighttest

var level: FlightLevel
var bot: FlightBot
var _args := OS.get_cmdline_user_args()
var _fails := 0

func _ready() -> void:
	level = FlightLevel.new()
	level.name = "Flight"
	level.process_physics_priority = 1      # the autopilot (here) writes the input before the level steps
	add_child(level)
	bot = FlightBot.new(level)
	if _flag("--flighttest"):
		level.plane.bot = true
		_run_tests.call_deferred()
		return
	var x := float(_opt("--flight-x=", "0"))
	level.reset_to(x, FlightRoute.floor_y(x) + 12.0)
	if _flag("--flightbot") or _opt("--shot=", "") != "":
		level.plane.bot = true
	if _opt("--shot=", "") != "":
		_shot.call_deferred()
	level.landed_on_ship.connect(func() -> void: print("FLIGHT landed at x=%.0f health=%d kills=%d" % [level.plane.position.x, level.plane.health, level.kills]))

func _physics_process(_delta: float) -> void:
	if level and level.plane.bot and not _manual:
		bot.drive()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ENTER and level.plane.landed:
		level.reset_to(0.0, FlightRoute.floor_y(0.0) + 8.0)

func _shot() -> void:
	var x := level.plane.position.x
	if x < FlightRoute.SECTIONS[2].x0 - 200.0:
		level.spawn("drone", Vector2(18, 3))
		level.spawn("drone", Vector2(13, -4))
		level.spawn("saucer", Vector2(-22, 1))
	await get_tree().create_timer(float(_opt("--shot-delay=", "3"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_opt("--shot=", ""))
	print("SHOT x=%.0f y=%.1f enemies=%d" % [level.plane.position.x, level.plane.position.y, level.enemies.size()])
	get_tree().quit()

# --- tests -------------------------------------------------------------------------------------------------------------

func _run_tests() -> void:
	var p := level.plane
	level.auto_spawn = false
	p.bot = true

	# 1. Hitting the ground costs health but does not kill; the plane bounces back up.
	_place(200.0, FlightRoute.ground(200.0) + 6.0)
	_hold(0.0, -1.0)
	await _sec(1.2)
	_check(p.health < 100 and p.health > 0 and p.crashes >= 1, "ground crash hurts but does not kill (health %d, crashes %d)" % [p.health, p.crashes])
	_check(p.position.y >= FlightRoute.ground(p.position.x) + FlightLevel.CLEARANCE - 0.01, "plane stays above the ground after the crash")

	# 2. The ceiling holds.
	_place(300.0, 30.0)
	_hold(0.0, 1.0)
	await _sec(3.0)
	_check(p.position.y <= FlightRoute.ceiling_y(p.position.x) + 0.01, "ceiling holds (y %.1f)" % p.position.y)

	# 3. Throttle range.
	_place(400.0, 20.0)
	_hold(1.0, 0.0)
	await _sec(2.0)
	var fast := p.speed
	_hold(-1.0, 0.0)
	await _sec(3.0)
	_check(is_equal_approx(fast, FlightRoute.MAX_SPEED) and is_equal_approx(p.speed, FlightRoute.MIN_SPEED), "throttle 18–40 m/s (got %.1f / %.1f)" % [fast, p.speed])

	# 4. The carbine shoots down a drone holding its slot ahead.
	_place(500.0, 20.0)
	var d := level.spawn("drone", Vector2(15, 0))
	_hold(0.0, 0.0)
	await _sec(3.0)
	_check(absf(d.position.x - p.position.x - 15.0) < 4.0, "drone keeps its slot ahead of the plane (dx %.1f)" % (d.position.x - p.position.x))
	var k0 := level.kills
	p.inp.shoot = true
	await _sec(2.0)
	p.inp.shoot = false
	_check(level.kills > k0, "carbine shoots the drone down")

	# 5. The spray cloud jams a saucer coming from behind before it can ram.
	_place(700.0, 20.0)
	var h0 := p.health
	p.inp.spray = true
	await _sec(1.0)
	var s := level.spawn("saucer", Vector2(-30, 0))
	await _sec(0.8)
	_check(s.jammed, "saucer flying into the spray gets jammed")
	await _sec(2.2)
	p.inp.spray = false
	_check(p.health == h0 and not is_instance_valid(s), "jammed saucer falls without ramming (health %d -> %d)" % [h0, p.health])
	_check(p.tank < FlightPlane.TANK, "spraying uses the tank (%.0f)" % p.tank)

	# 6. Saucer without spray rams the plane.
	_place(900.0, 20.0)
	level.spawn("saucer", Vector2(-20, 0))
	await _sec(3.0)
	_check(p.health < 100, "unsprayed saucer rams (health %d)" % p.health)

	# 7. A chemical barrel refills the tank.
	_place(1000.0, 20.0)
	p.tank = 10.0
	level.spawn("pickup", Vector2(6, 1.5))
	await _sec(2.0)
	_check(is_equal_approx(p.tank, FlightPlane.TANK), "barrel refills the tank (%.0f)" % p.tank)

	# 8. Beams: a warning beam does nothing, an active one hurts.
	var b: Dictionary = FlightRoute.BEAMS[0]
	_place(float(b.x) - 6.0, 90.0)
	level.clock = 0.05 - float(b.phase)
	_hold(-1.0, 0.0)
	p.speed = FlightRoute.MIN_SPEED
	await _sec(0.7)
	_check(p.health == 100, "warning beam is harmless (health %d)" % p.health)
	_place(float(b.x) - 6.0, 90.0)
	level.clock = FlightRoute.BEAM_WARN + 0.1 - float(b.phase)
	p.speed = FlightRoute.MIN_SPEED
	await _sec(0.7)
	_check(p.health < 100, "active beam hurts (health %d)" % p.health)

	# 9. Landing too fast bounces off the deck.
	_place(FlightRoute.DECK_X0 + 10.0, FlightRoute.DECK_Y + 3.0)
	p.speed = 35.0
	_hold(1.0, -1.0)
	await _sec(1.0)
	_check(not p.landed and level.bounces >= 1, "too fast: bounce, no landing")

	# 10. Missing the deck brings a new approach.
	_place(FlightRoute.DECK_X1 - 10.0, FlightRoute.DECK_Y + 25.0)
	_hold(1.0, 0.0)
	var g0 := level.go_arounds
	await _sec(2.0)
	_check(level.go_arounds == g0 + 1 and p.position.x < FlightRoute.DECK_X0, "overshoot: go-around from x %.0f" % p.position.x)

	# 11. Slow and gentle: landed.
	_place(FlightRoute.DECK_X0 + 10.0, FlightRoute.DECK_Y + 2.5)
	p.speed = FlightRoute.MIN_SPEED
	_hold(-1.0, -0.3)
	await _sec(3.0)
	_check(p.landed, "slow, gentle touchdown lands")

	# 12. Shot down: respawn at the start of the section with full health.
	_place(2000.0, 30.0)
	_hold(0.0, 0.0)
	p.health = 5
	p.take_damage(10, "test", true)
	await _sec(FlightLevel.RESPAWN_DELAY + 0.5)
	_check(p.health == 100 and absf(p.position.x - 1800.0) < 40.0, "respawn at section start (x %.0f, health %d)" % [p.position.x, p.health])

	# 13. The whole route with the autopilot: god mode first (route must be flyable and landable), then for real.
	_manual = false
	for god in [true, false]:
		level.auto_spawn = true
		level.reset_to(0.0, FlightRoute.ground(0.0) + 8.0)
		level.kills = 0
		level.bounces = 0
		level.go_arounds = 0
		level.clock = 0.0
		p.god = god
		p.damage_taken = 0
		var deaths := 0
		var t := 0.0
		var was_down := false
		while not p.landed and t < 420.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if level.down and not was_down:
				deaths += 1
			was_down = level.down
		print("  route god=%s: landed=%s in %.0f s, damage taken %d, deaths %d, kills %d, bounces %d, go-arounds %d" % [
			god, p.landed, t, p.damage_taken, deaths, level.kills, level.bounces, level.go_arounds])
		if god:
			_check(p.landed and t < 300.0, "autopilot flies the whole route and lands (god, %.0f s)" % t)
		else:
			_check(p.landed, "autopilot lands without god mode (deaths %d)" % deaths)
		p.god = false

	print("FLIGHTTEST %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)

func _place(x: float, y: float) -> void:
	level.reset_to(x, y)
	level.plane.bot = true
	_hold(0.0, 0.0)

func _hold(throttle: float, climb: float) -> void:
	var p := level.plane
	p.inp.throttle = throttle
	p.inp.climb = climb
	p.inp.shoot = false
	p.inp.spray = false
	p.inp.reload = false
	_manual = true

var _manual := false

func _sec(s: float) -> Signal:
	return get_tree().create_timer(s, true, true).timeout

func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_fails += 1

func _flag(name: String) -> bool:
	return name in _args

func _opt(prefix: String, default: String) -> String:
	for a in _args:
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return default
