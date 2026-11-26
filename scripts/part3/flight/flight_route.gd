class_name FlightRoute
extends RefCounted
# Part 3 "Čmelák", the crop-duster flight (grey box). All numbers of the route in one place: sections, the flight band,
# the spawn table, the mothership beams and the landing deck. Route x = metres flown from the airfield.
# Design: docs/DESIGN_part3_talir.md §3.5–3.6.

const CRUISE := 30.0          # m/s, what the enemies keep pace with; the plane flies 18–40
const MIN_SPEED := 18.0
const MAX_SPEED := 40.0
const LAND_SPEED := 22.0      # touch the deck at or below this
const LAND_SINK := 6.0        # and sinking no faster than this (m/s)

const SECTIONS := [
	{"id": "fields", "name": "NAD POLI", "x0": 0.0, "x1": 1800.0},
	{"id": "clouds", "name": "V MRACÍCH", "x0": 1800.0, "x1": 3600.0},
	{"id": "ship", "name": "U LODI", "x0": 3600.0, "x1": 6000.0},
]

const CLOUD_DECK_Y := 70.0    # top of the cloud sea in the last section (soft floor)
const DECK_X0 := 5250.0       # landing deck on the back of the mothership
const DECK_X1 := 5650.0
const DECK_Y := 80.0
const GO_AROUND_X := 5000.0   # missed the deck: a new approach from here

# Enemies by the route x at which they appear: drone = enters ahead and holds a slot while it fires,
# saucer = comes from behind, overtakes and rams. "pickup" = a chemical barrel on a parachute (refills the tank).
const SPAWNS := [
	{"x": 250.0, "kind": "drone", "slot": Vector2(18, 4)},
	{"x": 420.0, "kind": "drone", "slot": Vector2(14, -3)},
	{"x": 600.0, "kind": "drone", "slot": Vector2(20, 6)},
	{"x": 620.0, "kind": "drone", "slot": Vector2(12, -5)},
	{"x": 820.0, "kind": "pickup", "slot": Vector2(24, 12)},
	{"x": 950.0, "kind": "saucer", "slot": Vector2(-30, 2)},
	{"x": 1100.0, "kind": "drone", "slot": Vector2(16, 3)},
	{"x": 1120.0, "kind": "saucer", "slot": Vector2(-30, -4)},
	{"x": 1300.0, "kind": "drone", "slot": Vector2(20, -2)},
	{"x": 1310.0, "kind": "drone", "slot": Vector2(13, 6)},
	{"x": 1330.0, "kind": "drone", "slot": Vector2(17, 10)},
	{"x": 1500.0, "kind": "pickup", "slot": Vector2(24, 10)},
	{"x": 1620.0, "kind": "saucer", "slot": Vector2(-30, 0)},
	{"x": 1650.0, "kind": "drone", "slot": Vector2(18, 5)},
	{"x": 1900.0, "kind": "saucer", "slot": Vector2(-30, 3)},
	{"x": 2100.0, "kind": "saucer", "slot": Vector2(-30, -3)},
	{"x": 2130.0, "kind": "saucer", "slot": Vector2(-34, 6)},
	{"x": 2250.0, "kind": "drone", "slot": Vector2(16, 0)},
	{"x": 2450.0, "kind": "saucer", "slot": Vector2(-30, 4)},
	{"x": 2500.0, "kind": "pickup", "slot": Vector2(24, 12)},
	{"x": 2650.0, "kind": "drone", "slot": Vector2(18, -4)},
	{"x": 2670.0, "kind": "drone", "slot": Vector2(14, 7)},
	{"x": 2800.0, "kind": "saucer", "slot": Vector2(-30, -2)},
	{"x": 2830.0, "kind": "saucer", "slot": Vector2(-34, 5)},
	{"x": 3050.0, "kind": "saucer", "slot": Vector2(-30, 0)},
	{"x": 3070.0, "kind": "saucer", "slot": Vector2(-34, 6)},
	{"x": 3090.0, "kind": "saucer", "slot": Vector2(-38, -5)},
	{"x": 3250.0, "kind": "drone", "slot": Vector2(18, 3)},
	{"x": 3350.0, "kind": "pickup", "slot": Vector2(24, 12)},
	{"x": 3900.0, "kind": "drone", "slot": Vector2(18, 6)},
	{"x": 4350.0, "kind": "saucer", "slot": Vector2(-30, 4)},
	{"x": 4600.0, "kind": "drone", "slot": Vector2(16, -2)},
	{"x": 4620.0, "kind": "pickup", "slot": Vector2(24, 12)},
	{"x": 4850.0, "kind": "saucer", "slot": Vector2(-30, 0)},
]

# Anti-aircraft beams of the mothership in the last section: same rhythm as the abduction beam (warning → active → calm).
const BEAM_WARN := 1.2
const BEAM_ACTIVE := 2.5
const BEAM_CALM := 3.5
const BEAMS := []      # (the cyan columns of the mother ship were removed: they stood in the clouds and nobody understood them)
const BEAM_WIDTH := 6.0
const BEAM_DMG := 10

static func section_index(x: float) -> int:
	for i in SECTIONS.size():
		if x < SECTIONS[i].x1:
			return i
	return SECTIONS.size() - 1

# Ground height of the fields and forest under the plane (rolling hills, a few metres).
static func ground(x: float) -> float:
	return 2.5 + 2.2 * sin(x * 0.011) + 1.4 * sin(x * 0.027 + 1.3) + 0.6 * sin(x * 0.071 + 0.4)

# Lowest the plane may fly: the ground, then the cloud sea, then the deck.
static func floor_y(x: float) -> float:
	if x >= DECK_X0 and x <= DECK_X1:
		return DECK_Y
	if x >= SECTIONS[2].x0:
		return CLOUD_DECK_Y
	if x > CLIMB_X:   # end of the clouds: the floor rises with the plane up to the cloud sea (soft, it only pushes)
		return lerpf(ground(x), CLOUD_DECK_Y, smoothstep(CLIMB_X, SECTIONS[2].x0, x))
	return ground(x)

const CLIMB_X := 3100.0

# The radio along the route (2026-11-26): the operator at the tower and the pilot's own remarks, once each as the plane passes x.
const RADIO := [
	[900.0, "Operátor: Vidíš ten vlak? Osobák do Pardubic. Zase má zpoždění.", 3.5],
	[1720.0, "Operátor: Stoupej do mraků, Čmeláku. Tam tě talíře hůř uvidí.", 3.5],
	[2110.0, "Díra v mracích! Dole je vidět celé družstvo.", 3.0],
	[2330.0, "Operátor: Na jihu je bouřka. Do té nelez!", 3.0],
	[2470.0, "Pozor, dopravák! Ten má štěstí, letí do Prahy.", 3.0],
	[2930.0, "Pod bouřkou je zase vidět zem. Drž kurz!", 3.0],
	[3480.0, "Nad mraky! Talíř musí být někde před tebou.", 3.5],
	[4300.0, "Operátor: Slunce zapadá. Na talíř to stihneš akorát.", 3.5],
	[4980.0, "Na palubě mávají světly. Zpomal (←) a klesej zvolna!", 4.0],
]

# Gaps in the clouds of the middle section (2026-11-26, Rich: "mezery v mracích s výhledem na krajinu"): no near clouds, the fog thins and the
# land below comes out sharp and sunlit, framed by bright banks. Centre x and width.
const GAPS := [[2150.0, 170.0], [2560.0, 190.0], [2960.0, 200.0]]

# How open the clouds are at x: 1 in the middle of a gap, 0 outside, a smooth edge.
static func gap_open(x: float) -> float:
	var o := 0.0
	for g in GAPS:
		var d := absf(x - float(g[0])) - float(g[1]) * 0.5
		o = maxf(o, 1.0 - smoothstep(-40.0, 30.0, d))
	return o

# Is this floor soft (cloud) or hard (ground, deck)? Hitting a hard floor costs health.
static func floor_hard(x: float) -> bool:
	return x < CLIMB_X or (x >= DECK_X0 and x <= DECK_X1)

# Highest the plane may fly: low over the fields, rising through the clouds, high above the cloud sea.
static func ceiling_y(x: float) -> float:
	if x < 1700.0:
		return 42.0
	if x < SECTIONS[2].x0:
		return lerpf(42.0, 120.0, clampf((x - 1700.0) / (SECTIONS[2].x0 - 1700.0), 0.0, 1.0))
	return 125.0

# Where a sensible pilot flies: low over the fields, climbing through the cloud banks, above the cloud sea.
# The cloud banks of the middle section are placed around this height, the autopilot follows it.
static func cruise_y(x: float) -> float:
	var low := ground(x) + 13.0
	if x < SECTIONS[1].x0:
		return low
	if x < SECTIONS[2].x0:
		return lerpf(low, CLOUD_DECK_Y + 14.0, smoothstep(SECTIONS[1].x0, SECTIONS[2].x0 - 200.0, x))
	return CLOUD_DECK_Y + 14.0

# Beam state at time t: 0 calm, 1 warning, 2 active.
static func beam_state(b: Dictionary, t: float) -> int:
	var cycle := BEAM_WARN + BEAM_ACTIVE + BEAM_CALM
	var u := fposmod(t + float(b.phase), cycle)
	if u < BEAM_WARN:
		return 1
	if u < BEAM_WARN + BEAM_ACTIVE:
		return 2
	return 0
