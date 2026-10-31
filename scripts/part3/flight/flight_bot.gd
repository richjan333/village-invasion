class_name FlightBot
extends RefCounted
# Autopilot for tests, screenshots and --flightbot: holds a safe height, lines up with drones ahead and shoots them,
# sprays when a saucer is behind, waits out active beams, and flies the landing approach (slow down, sink gently).

var level: FlightLevel

func _init(l: FlightLevel) -> void:
	level = l

func drive() -> void:
	var p := level.plane
	var x := p.position.x
	var fl := FlightRoute.floor_y(x)
	var top := FlightRoute.ceiling_y(x)
	var want_y := clampf(FlightRoute.cruise_y(x), fl + 4.0, top - 4.0)
	var throttle := 0.0
	var shoot := false
	var spray := false
	var nearest_ahead: FlightEnemy = null
	for e in level.enemies:
		if e.jammed or e.dead:
			continue
		var dx := e.position.x - x
		if e.kind == "pickup":
			if p.tank < 60.0 and dx > -2.0 and dx < 30.0:
				want_y = e.position.y
			continue
		if e.kind == "saucer" and dx < 0.0 and dx > -50.0:
			spray = true
			if absf(e.position.y - p.position.y) < 3.0 and dx > -12.0:
				want_y = p.position.y + (6.0 if p.position.y - fl < 10.0 else -6.0)   # dodge a ram
		if e.kind == "drone" and dx > 2.0 and dx < 40.0 and (nearest_ahead == null or dx < nearest_ahead.position.x - x):
			nearest_ahead = e
	if nearest_ahead:
		want_y = clampf(nearest_ahead.position.y, fl + 3.0, top - 2.0)
		shoot = absf(nearest_ahead.position.y - p.position.y) < 1.6
	for o in level.orbs:
		var d: Vector3 = o.pos - p.position
		if d.x > -2.0 and d.x < 10.0 and absf(d.y) < 2.0:
			want_y = p.position.y + (4.0 if d.y <= 0.0 else -4.0)
	# Beams: arrive at a column only while it is calm.
	for b in FlightRoute.BEAMS:
		var dx := float(b.x) - x
		if dx > -4.0 and dx < 70.0 and p.position.y > FlightRoute.CLOUD_DECK_Y - 2.0:
			var eta := maxf(dx, 0.0) / maxf(p.speed, 1.0)
			var s_arrive := FlightRoute.beam_state(b, level.clock + eta)
			var s_leave := FlightRoute.beam_state(b, level.clock + eta + 0.5)
			if s_arrive != 0 or s_leave != 0:
				throttle = -1.0 if dx > 8.0 else 1.0
			break
	# Landing: line up above the deck, slow down, then sink gently onto the touchdown zone.
	if x > FlightRoute.DECK_X0 - 400.0 and x < FlightRoute.DECK_X1:
		throttle = -1.0
		want_y = FlightRoute.DECK_Y + (8.0 if x < FlightRoute.DECK_X0 - 30.0 else 0.0)
	var climb := clampf((want_y - p.position.y) / 4.0, -1.0, 1.0)
	if x > FlightRoute.DECK_X0 - 30.0 and x < FlightRoute.DECK_X1:
		climb = clampf(climb, -0.3, 1.0)        # sink no faster than ~4 m/s over the deck
	p.inp.throttle = throttle
	p.inp.climb = climb
	p.inp.shoot = shoot
	p.inp.spray = spray
	p.inp.reload = p.ammo == 0
