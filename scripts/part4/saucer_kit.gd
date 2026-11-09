class_name Part4Build
extends RefCounted
# Part 4 "Talíř" (docs/DESIGN_part3_talir.md §3.7–3.9): the inside of the mother ship as a grey-box with emissive panels, built from Part2Kit boxes.
# Route x 5000..5640, hero plane z = 0, scenery in negative z, the near side is open (cutaway) so the camera sees into every room.
# Rooms from the landing deck to the bridge: deck (open sky) → corridor A → laboratory (the beam gun) → corridor B → reactor tower (three floors,
# the way leads over the top) → cow hall → corridor C → bridge.
# Part4Story owns the logic; this file only builds things and keeps the nodes it has to move in static vars.

const X0 := 5000.0
const X1 := 5640.0
const DECK_X1 := 5060.0
const AIRLOCK_X := 5057.0
const LAB_X0 := 5150.0
const LAB_X1 := 5232.0
const WEAPON_X := 5176.0
const TOWER_X0 := 5300.0
const TOWER_X1 := 5400.0
const HALL_X0 := 5400.0
const HALL_X1 := 5502.0
const COW_PANEL_X := 5424.0
const DOOR_PANEL_X := 5484.0
const HALL_DOOR_X := 5502.0
const BRIDGE_X0 := 5540.0
const BRIDGE_DOOR_X := 5541.0
const BOSS_X := 5618.0      # the commander's desk (its centre is BOSS_X - 1.2)
const HELM_X := 5598.0
const HEAL_XS := [5142.0, 5290.0, 5536.0]
const WALL_H := 11.0

const HULL := Color("aeb6c2")
const PANEL := Color("7b8594")
const DARK := Color("2a313d")
const FLOOR := Color("39414f")
const TEAL := Color("49fff0")
const MAGENTA := Color("e8338f")
const AMBER := Color("ffb347")
const STRIPE := Color("d6a93c")

# The Earth in the bridge window: an unshaded marble of oceans, land and clouds with a bright limb (no textures).
const EARTH_SHADER := """
shader_type spatial;
render_mode unshaded;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 p = normalize(lp) * 3.0;
	float n = noise(p) * 0.6 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.1;
	vec3 c = mix(vec3(0.05, 0.2, 0.52), vec3(0.2, 0.42, 0.2), smoothstep(0.5, 0.56, n));
	float cl = noise(p * 2.6 + vec3(7.0)) * 0.7 + noise(p * 6.0) * 0.3;
	c = mix(c, vec3(0.95), smoothstep(0.55, 0.78, cl) * 0.75);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = c * (1.0 - 0.45 * fres) + vec3(0.25, 0.55, 1.0) * fres * 0.55;
}
"""

static var airlock_doors: Array[Node3D] = []
static var airlock_solid: Solid
static var hall_doors: Array[Node3D] = []
static var hall_solid: Solid
static var bridge_doors: Array[Node3D] = []
static var bridge_solid: Solid
static var weapon_case: Node3D
static var weapon_prop: Node3D
static var bubbles: Array[Node3D] = []      # bobbing cow bubbles of the hall
static var test_bubble: Node3D              # the one Kája lifts with the beam gun
static var test_cow: Node3D
static var helm: Node3D
static var door_panel_lamp: Block
static var cow_panel_lamp: Block

static func build(k: Part2Kit) -> void:
	airlock_doors.clear()
	hall_doors.clear()
	bridge_doors.clear()
	bubbles.clear()
	k.solid(Vector3((X0 + X1) * 0.5, -0.5, 0.0), Vector3(X1 - X0 + 2.0, 1.0, 14.0))      # one floor under everything
	k.box(Vector3((X0 + X1) * 0.5, -4.1, -2.0), Vector3(X1 - X0 + 6.0, 7.6, 24.0), Color("141a26"))      # the ship's dark underside: nothing shows below the floor
	k.solid(Vector3(X0 - 1.5, 5.0, 0.0), Vector3(1.0, 10.0, 8.0))                         # the ends
	k.solid(Vector3(X1 + 1.5, 5.0, 0.0), Vector3(1.0, 10.0, 8.0))
	_deck(k)
	_corridor(k, 5060.0, 5150.0, "A")
	_lab(k)
	_corridor(k, LAB_X1, TOWER_X0, "B")
	ShipTower.build(k)
	_hall(k)
	_corridor(k, HALL_X1, BRIDGE_X0, "C")
	_bridge(k)
	_heal_panels(k)
	ShipDetails.build(k)      # the clutter, steam and blinking lamps (scripts/part4/ship_details.gd)
	ShipDensity2.build(k)      # deck, bridge, lab, hall, patrols (scripts/part4/ship_density2.gd)
	ShipDensity.build(k)      # textured plates, floor tiles, girders, catwalks and fittings as instanced batches (scripts/part4/ship_density.gd)

# ------------------------------------------------------------------------------------------------ helpers

static func _floor(k: Part2Kit, x0: float, x1: float, color: Color, depth := 14.0) -> void:
	k.box(Vector3((x0 + x1) * 0.5, -0.06, -2.0), Vector3(x1 - x0, 0.12, depth), color)

# The back wall with ribs and horizontal glowing strips.
static func _wall(k: Part2Kit, x0: float, x1: float, h: float, color: Color, strip: Color) -> void:
	var w := x1 - x0
	var mid := (x0 + x1) * 0.5
	k.box(Vector3(mid, h * 0.5, -6.0), Vector3(w, h, 0.3), color)
	FacadeDamage.add(x0, x1, 0.0, h, -5.84)
	var x := x0 + 3.0
	while x < x1 - 1.0:
		k.box(Vector3(x, h * 0.5, -5.8), Vector3(0.5, h, 0.35), DARK)      # ribs
		x += 6.0
	for y in [1.2, h - 1.6]:
		k.box(Vector3(mid, y, -5.78), Vector3(w, 0.1, 0.06), strip, strip, 1.8)

# A dark porthole with a faint star-blue glow.
static func _porthole(k: Part2Kit, x: float, y: float, r := 0.9) -> void:
	k.box(Vector3(x, y, -5.82), Vector3(r * 2.6, r * 1.9, 0.12), DARK)
	k.box(Vector3(x, y, -5.74), Vector3(r * 2.2, r * 1.5, 0.06), Color("0b1830"), Color("2a5fa8"), 0.5)

static func _light(k: Part2Kit, x: float, y := 5.6, color := Color("bfe9ff"), energy := 1.2, range_m := 12.0) -> void:
	k.box(Vector3(x, y + 0.4, -1.4), Vector3(2.4, 0.12, 0.5), color, color, 2.2)
	k.light(Vector3(x, y, 0.8), color, energy, range_m)

static func _sign(k: Part2Kit, x: float, y: float, alien: String, czech: String) -> void:
	AlienScript.apply(k.label(alien, Vector3(x, y + 0.34, -5.6), 64, 0.0055, TEAL))
	AlienScript.apply(k.label(czech, Vector3(x, y - 0.16, -5.6), 48, 0.0042, Color("f4efe0"), Color("1a1220")))

# A low alien crate in front of the lane (z = +1.5) that works as the hero's cover.
static func _cover(k: Part2Kit, x: float) -> void:
	k.box(Vector3(x, 0.46, 1.5), Vector3(2.6, 0.92, 0.85), Color("5c6778"))
	k.box(Vector3(x, 0.96, 1.5), Vector3(2.7, 0.08, 0.9), DARK)
	k.box(Vector3(x, 0.5, 1.93), Vector3(2.0, 0.1, 0.04), TEAL, TEAL, 1.6)
	k.solid(Vector3(x, 0.46, 1.5), Vector3(2.6, 0.92, 0.85))
	var span := Vector2(Part2.world_x(x - 1.3), Part2.world_x(x + 1.3))
	if not Game.covers.has(span):
		Game.covers.append(span)

# A door across the lane. It is seen edge-on from the camera (the lane runs left-right, the door stands across it), so it is a bulkhead: two leaves
# of 3.2 m that fill the corridor's depth and rise into the block above when it opens. Closed it blocks the lane (a Solid).
static func _door(k: Part2Kit, x: float, h: float, color: Color, doors: Array[Node3D]) -> Solid:
	for side in [-1, 1]:
		var leaf := Node3D.new()
		leaf.position = Vector3(x, 0.0, side * 1.6)
		leaf.set_meta("closed_y", 0.0)
		leaf.set_meta("lift", h - 0.1)
		k.root.add_child(leaf)
		var lk := Part2Kit.new(leaf)
		lk.box(Vector3(0, h * 0.5, 0), Vector3(0.7, h, 3.2), color)
		for face in [-1, 1]:      # the glowing seam and the hazard stripes on both faces
			lk.box(Vector3(face * 0.36, h * 0.5, -side * 1.5), Vector3(0.04, h * 0.92, 0.08), AMBER, AMBER, 1.4)
			for i in 5:
				lk.box(Vector3(face * 0.36, 0.4 + i * 0.5, 0.0), Vector3(0.03, 0.22, 2.8), STRIPE if i % 2 == 0 else DARK)
		lk.box(Vector3(0, h * 0.5, side * 1.6), Vector3(0.74, h * 0.96, 0.05), AMBER, AMBER, 0.5)      # the face towards the camera / the wall
		doors.append(leaf)
	var block_h := WALL_H - h
	k.box(Vector3(x, h + block_h * 0.5, 0.0), Vector3(1.1, block_h, 7.6), DARK)      # the block the leaves rise into
	k.box(Vector3(x, h + 0.12, 3.85), Vector3(1.1, 0.24, 0.3), AMBER, AMBER, 1.2)
	k.box(Vector3(x, h + 0.9, 3.86), Vector3(0.9, 0.5, 0.1), MAGENTA, MAGENTA, 2.0)      # a status lamp facing the camera
	for side in [-1, 1]:
		k.box(Vector3(x, h * 0.5, side * 3.5), Vector3(1.1, h, 0.4), DARK)      # the posts
	return k.solid(Vector3(x, h * 0.5, 0.0), Vector3(1.0, h, 6.4))

# Raises the two leaves into the block (open) or lowers them (closed) and switches the lane blocker.
static func set_door(doors: Array[Node3D], solid: Solid, open: bool, animate := true) -> void:
	if is_instance_valid(solid):
		solid.collision_layer = 0 if open else 1
	for leaf in doors:
		if not is_instance_valid(leaf):
			continue
		var to := float(leaf.get_meta("lift")) if open else 0.0
		if animate:
			leaf.create_tween().tween_property(leaf, "position:y", to, 0.9).set_trans(Tween.TRANS_SINE)
		else:
			leaf.position.y = to

# ------------------------------------------------------------------------------------------------ rooms

# The landing deck on the saucer's back: open sky, hazard stripes, landing lights, the parked Čmelák, the airlock at the far end.
static func _deck(k: Part2Kit) -> void:
	_floor(k, X0, DECK_X1 + 1.0, FLOOR, 18.0)
	for i in 10:
		k.box(Vector3(X0 + 4.0 + i * 6.0, 0.012, 1.2), Vector3(3.0, 0.02, 0.5), STRIPE)
	for i in 14:
		var lx := X0 + 2.0 + i * 4.4
		k.box(Vector3(lx, 0.04, -2.6), Vector3(0.5, 0.06, 0.5), AMBER if i % 2 else TEAL, AMBER if i % 2 else TEAL, 2.4)
	k.box(Vector3(X0 + 29.0, 1.1, -9.0), Vector3(DECK_X1 - X0 + 4.0, 2.2, 0.5), PANEL)      # the low hull parapet behind the deck
	k.box(Vector3(X0 + 29.0, 2.3, -9.0), Vector3(DECK_X1 - X0 + 4.0, 0.1, 0.16), TEAL, TEAL, 1.6)
	k.box(Vector3(DECK_X1 - 4.0, 5.0, -6.0), Vector3(10.0, 10.0, 6.0), HULL)                 # the dome's base that holds the airlock
	k.box(Vector3(DECK_X1 + 4.0, 5.0, -6.0), Vector3(8.0, 10.0, 6.0), HULL)
	# the Čmelák: the Tripo plane (assets/tripo/story/cmelak.glb); the grey boxes below are the fallback
	var px := X0 + 20.0
	var parked := k.prop("cmelak", Vector3(px, 0.0, -4.2), 1.2, 0.0, false, true)
	if parked:
		Art.cmelak_blade(parked)
	if parked == null:
		k.cyl(Vector3(px, 1.0, -4.2), 0.62, 6.0, Color("e6c53a"), true)
		k.box(Vector3(px + 0.4, 1.7, -4.2), Vector3(1.6, 0.7, 1.0), Color("efd96a"))
		k.box(Vector3(px + 0.2, 1.45, -4.2), Vector3(1.6, 0.09, 9.0), Color("e6c53a"))
		k.box(Vector3(px - 3.2, 1.55, -4.2), Vector3(0.8, 1.2, 0.09), Color("d9533a"))
		k.box(Vector3(px - 3.1, 1.15, -4.2), Vector3(0.9, 0.08, 2.6), Color("e6c53a"))
		k.box(Vector3(px + 3.2, 1.0, -4.2), Vector3(0.08, 1.4, 0.16), Color("42464c"))
		k.label("ČMELÁK", Vector3(px - 0.4, 1.05, -3.55), 56, 0.005, Color("2a2a2a"), Color("f4e8a0"))
		for wx in [px - 0.6, px + 0.6]:
			k.cyl(Vector3(wx, 0.28, -3.0), 0.28, 0.1, Color("1c1c1e"), false)
	_cover(k, X0 + 38.0)
	_cover(k, X0 + 48.0)
	airlock_solid = _door(k, AIRLOCK_X, 5.0, Color("8a94a4"), airlock_doors)
	AlienScript.apply(k.label("VSTUP DO LODI", Vector3(AIRLOCK_X, 6.2, 0.3), 60, 0.005, TEAL))
	_light(k, X0 + 12.0, 6.5, Color("9fc8ff"), 0.9, 16.0)
	_light(k, X0 + 40.0, 6.5, Color("9fc8ff"), 0.9, 16.0)

static func _corridor(k: Part2Kit, x0: float, x1: float, tag: String) -> void:
	_floor(k, x0, x1, FLOOR)
	_wall(k, x0, x1, WALL_H, PANEL, TEAL)
	var x := x0 + 9.0
	var i := 0
	while x < x1 - 6.0:
		_porthole(k, x, 4.4)
		_light(k, x + 3.0, 6.2)
		if i % 2 == 1:
			_cover(k, x + 7.0)
		x += 14.0
		i += 1
	k.box(Vector3((x0 + x1) * 0.5, 0.02, 0.6), Vector3(x1 - x0, 0.03, 0.14), TEAL, TEAL, 1.4)      # a guide strip along the floor
	if tag == "A":
		_sign(k, x0 + 14.0, 7.6, "KZZRT AD-12", "NEKOUŘIT")
		_sign(k, x1 - 20.0, 7.6, "OO-7 VÝTAH", "NEFUNGUJE – POUŽÍT SCHODY")
	elif tag == "B":
		_sign(k, x0 + 20.0, 7.6, "ZZT-3 DOBYTEK", "SMĚR SKLAD – STAV ODPOVÍDÁ EVIDENCI")

# The laboratory: glass tubes with specimens, tables, and the case with the beam gun on a pedestal.
static func _lab(k: Part2Kit) -> void:
	var x0 := LAB_X0
	var x1 := LAB_X1
	_floor(k, x0, x1, Color("3d4558"))
	_wall(k, x0, x1, WALL_H, Color("6f7c91"), MAGENTA)
	_light(k, x0 + 14.0, 6.4, Color("ffd2f0"), 1.1, 14.0)
	_light(k, x0 + 42.0, 6.4, Color("ffd2f0"), 1.1, 14.0)
	_light(k, x0 + 70.0, 6.4, Color("ffd2f0"), 1.0, 14.0)
	_sign(k, x0 + 6.0, 7.6, "LAB-9 VZORKY", "VZORKY NEDOTÝKAT")
	_sign(k, x0 + 54.0, 7.6, "ZZZ DRŽÁK", "ZBRAŇ NEPŮJČUJEME, VRAŤTE DO 15:00")
	# specimen tubes along the back wall
	for i in 5:
		var tx := x0 + 12.0 + i * 8.5
		if absf(tx - WEAPON_X) < 6.0:
			continue
		if k.prop("specimen_tube", Vector3(tx, 0.0, -4.2), 1.0, 0.0, false, false) != null:      # assets/tripo/story/specimen_tube.glb
			continue
		k.cyl(Vector3(tx, 2.2, -4.2), 0.9, 4.4, Color("25303f"), false)
		var liquid := k.cyl(Vector3(tx, 2.2, -4.2), 0.78, 3.8, Color("1a4a58"), false, TEAL, 0.7)
		liquid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.box(Vector3(tx, 4.5, -4.2), Vector3(2.0, 0.3, 2.0), DARK)
		k.box(Vector3(tx, 2.0 + (i % 2) * 0.4, -4.2), Vector3(0.5, 1.0, 0.35), Color("c46aa8"), MAGENTA, 0.4)      # something floating in it
	# the pedestal with the beam gun in a glass case
	k.box(Vector3(WEAPON_X, 0.55, -1.4), Vector3(1.6, 1.1, 1.2), DARK)
	k.box(Vector3(WEAPON_X, 1.12, -1.4), Vector3(1.7, 0.06, 1.3), TEAL, TEAL, 1.2)
	weapon_case = Node3D.new()
	weapon_case.position = Vector3(WEAPON_X, 0.0, -1.4)
	k.root.add_child(weapon_case)
	var ck := Part2Kit.new(weapon_case)
	var glass := ck.box(Vector3(0, 1.8, 0), Vector3(1.5, 1.3, 1.1), Color("9fd8e8"))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.6, 0.95, 1.0, 0.18)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.emission_enabled = true
	gm.emission = Color(0.3, 0.8, 0.9)
	gm.emission_energy_multiplier = 0.3
	glass.material_override = gm
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	weapon_prop = Node3D.new()
	weapon_prop.position = Vector3(0, 1.75, 0)
	weapon_case.add_child(weapon_prop)
	var wk := Part2Kit.new(weapon_prop)
	wk.box(Vector3(0, 0, 0), Vector3(0.9, 0.22, 0.16), Color("c9d0da"))
	wk.box(Vector3(0.52, 0, 0), Vector3(0.14, 0.3, 0.2), TEAL, TEAL, 2.4)
	wk.box(Vector3(0.4, 0, 0), Vector3(0.06, 0.34, 0.24), TEAL, TEAL, 2.0)
	wk.box(Vector3(-0.1, -0.24, 0), Vector3(0.14, 0.32, 0.1), Color("33404d"))
	wk.box(Vector3(0.0, 0.14, 0), Vector3(0.26, 0.07, 0.17), TEAL, TEAL, 2.0)
	k.light(Vector3(WEAPON_X, 2.4, 0.4), TEAL, 1.5, 6.0)
	for cx in [x0 + 24.0, x0 + 64.0]:
		_cover(k, cx)
	# work tables
	for tx in [x0 + 32.0, x0 + 74.0]:
		k.box(Vector3(tx, 0.75, -3.4), Vector3(3.0, 0.14, 1.2), Color("c3cad6"))
		k.box(Vector3(tx, 0.37, -3.4), Vector3(2.6, 0.74, 0.9), DARK)
		k.box(Vector3(tx - 0.6, 1.0, -3.4), Vector3(0.7, 0.36, 0.5), TEAL, TEAL, 0.9)

# The cow hall: tall room, racks of cow bubbles, two panels (one lifts a cow, one opens the bridge door), the locked door.
static func _hall(k: Part2Kit) -> void:
	var x0 := HALL_X0
	var x1 := HALL_X1
	_floor(k, x0, x1, Color("434c5e"))
	_wall(k, x0, x1, 16.0, Color("69758a"), TEAL)
	for i in 6:
		_light(k, x0 + 10.0 + i * 17.0, 9.0 + (i % 2) * 0.8, Color("c2f3ff"), 1.0, 16.0)
	_sign(k, x0 + 8.0, 12.0, "HALA Ž-1 DOBYTEK", "PROSÍM NEKRMIT, NEROZPTYLOVAT")
	_sign(k, x0 + 58.0, 12.0, "CHOV ZEMĚ-ÚSEK 3", "STAV DOBYTKA ODPOVÍDÁ EVIDENCI")
	# racks: three tiers of bubbles on shelves behind the lane
	for tier in 3:
		var y := 2.2 + tier * 3.6
		k.box(Vector3((x0 + x1) * 0.5, y - 1.5, -4.6), Vector3(x1 - x0 - 6.0, 0.24, 2.8), DARK)
		k.box(Vector3((x0 + x1) * 0.5, y - 1.38, -3.2), Vector3(x1 - x0 - 6.0, 0.06, 0.06), TEAL, TEAL, 1.6)
		var n := 12
		for i in n:
			var bx := x0 + 5.0 + i * ((x1 - x0 - 10.0) / float(n - 1))
			var bz := -4.7 + ((i + tier) % 2) * 0.4
			_bubble(k, Vector3(bx, y, bz), 1.25, (tier * 7 + i) % 5 == 0, 0.9)
	# the foreground bubble Kája tests the gun on (floor level, in the lane's depth)
	test_bubble = _bubble(k, Vector3(COW_PANEL_X + 8.0, 1.5, -1.6), 1.45, false, 1.05)
	test_cow = test_bubble.get_child(0) as Node3D
	# the panels
	for px in [COW_PANEL_X, DOOR_PANEL_X]:
		k.box(Vector3(px, 0.6, -1.0), Vector3(1.4, 1.2, 0.8), DARK)
		k.box(Vector3(px, 1.35, -1.0), Vector3(1.2, 0.9, 0.12), Color("1a2230"))
	cow_panel_lamp = k.box(Vector3(COW_PANEL_X, 1.4, -0.92), Vector3(0.9, 0.55, 0.06), AMBER, AMBER, 1.6)
	door_panel_lamp = k.box(Vector3(DOOR_PANEL_X, 1.4, -0.92), Vector3(0.9, 0.55, 0.06), MAGENTA, MAGENTA, 1.6)
	AlienScript.apply(k.label("BUBLINY", Vector3(COW_PANEL_X, 2.1, -0.9), 48, 0.0042, AMBER))
	AlienScript.apply(k.label("MŮSTEK", Vector3(DOOR_PANEL_X, 2.1, -0.9), 48, 0.0042, MAGENTA))
	for cx in [x0 + 18.0, x0 + 40.0, x0 + 66.0, x0 + 82.0]:
		_cover(k, cx)
	hall_solid = _door(k, HALL_DOOR_X, 5.0, Color("8a3a58"), hall_doors)
	AlienScript.apply(k.label("MŮSTEK – VSTUP JEN PRO VELITELE", Vector3(HALL_DOOR_X - 1.0, 6.2, 0.3), 52, 0.0045, MAGENTA))

# A transparent bubble with a cow inside (child 0 of the returned node). `suit` puts a little helmet on the cow.
static func _bubble(k: Part2Kit, pos: Vector3, r: float, suit: bool, cow_scale: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.set_meta("y0", pos.y)
	holder.set_meta("phase", randf() * TAU)
	k.root.add_child(holder)
	var suited := false
	var cow: Node3D = null
	if suit:      # assets/tripo/story/cow_suit.glb: the helmet and the tank are part of the model
		cow = Part2Kit.new(holder).prop("cow_suit", Vector3(0, -r * 0.62, 0), cow_scale, 90.0 + randf_range(-25.0, 25.0), false, false)
		suited = cow != null
	if cow == null:
		cow = Part2Kit.new(holder).prop("cow" if int(pos.x) % 2 == 0 else "cow2", Vector3(0, -r * 0.62, 0), cow_scale, 90.0 + randf_range(-25.0, 25.0), false, false)
	if cow == null:
		cow = Node3D.new()
		holder.add_child(cow)
	holder.move_child(cow, 0)
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	sphere.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.95, 1.0, 0.16)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.7, 0.8)
	mat.emission_energy_multiplier = 0.35
	mat.roughness = 0.1
	sphere.material_override = mat
	sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sphere)
	if suit and not suited:      # the cow in the space suit (gag): a helmet over the head end and an oxygen tank on its back
		var hk := Part2Kit.new(holder)
		var helmet := hk.box(Vector3(r * 0.45, -r * 0.1, 0), Vector3(0.55, 0.55, 0.55), Color("e4eef4"), Color("9fe8ff"), 0.4)
		helmet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hk.cyl(Vector3(-r * 0.2, r * 0.0, 0.0), 0.16, 0.7, Color("d9533a"), false)
	bubbles.append(holder)
	return holder

# Heal panels: a first-aid-like alien panel that Part4Story turns into a rest point.
static func _heal_panels(k: Part2Kit) -> void:
	for x in HEAL_XS:
		if k.prop("heal_station", Vector3(x, 0.0, -1.3), 1.0, 0.0, false, false) == null:      # assets/tripo/story/heal_station.glb; boxes as the fallback
			k.box(Vector3(x, 0.9, -1.3), Vector3(1.1, 1.8, 0.6), Color("d6dce6"))
			k.box(Vector3(x, 1.2, -0.98), Vector3(0.5, 0.5, 0.06), Color("e04a4a"), Color("ff6a6a"), 1.0)
			k.box(Vector3(x, 1.2, -0.97), Vector3(0.14, 0.5, 0.07), Color("f4f4f4"))
			k.box(Vector3(x, 1.2, -0.97), Vector3(0.5, 0.14, 0.07), Color("f4f4f4"))
		AlienScript.apply(k.label("OŠETŘOVNA", Vector3(x, 2.15, -0.95), 44, 0.004, Color("f4efe0")))
		k.light(Vector3(x, 2.2, 0.6), Color("ffd8d8"), 0.9, 6.0)

# The bridge: a wide window on the Earth, the commander's desk, the helm, a door that closes behind the hero.
static func _bridge(k: Part2Kit) -> void:
	var x0 := BRIDGE_X0
	var x1 := X1
	_floor(k, x0, x1, Color("2f3646"))
	# back wall with one huge window (no wall there: the sky behind is the starfield) and the Earth hanging in it
	k.box(Vector3((x0 + x1) * 0.5, 0.9, -6.0), Vector3(x1 - x0, 1.8, 0.4), PANEL)
	k.box(Vector3((x0 + x1) * 0.5, 9.7, -6.0), Vector3(x1 - x0, 2.6, 0.4), PANEL)
	for px in [x0 + 0.5, x0 + 28.0, x0 + 56.0, x1 - 0.5]:
		k.box(Vector3(px, 5.5, -6.0), Vector3(1.0, 11.0, 0.5), DARK)
	k.box(Vector3((x0 + x1) * 0.5, 8.6, -5.8), Vector3(x1 - x0, 0.12, 0.08), MAGENTA, MAGENTA, 1.8)
	var earth := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 46.0
	es.height = 92.0
	es.radial_segments = 48
	es.rings = 24
	earth.mesh = es
	var shader := Shader.new()
	shader.code = EARTH_SHADER
	var em := ShaderMaterial.new()
	em.shader = shader
	earth.material_override = em
	earth.position = Vector3(x0 + 62.0, -32.0, -90.0)
	earth.rotation_degrees = Vector3(18, 35, 10)
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.root.add_child(earth)
	for lx in [x0 + 12.0, x0 + 36.0, x0 + 60.0, x0 + 84.0]:
		_light(k, lx, 8.0, Color("ffd2f0"), 1.0, 16.0)
	# the commander's desk and control consoles (the desk is the boss's cover in phase 1)
	if k.prop("command_desk", Vector3(BOSS_X - 1.2, 0.0, -0.6), 1.0, 0.0, false, false) == null:      # assets/tripo/story/command_desk.glb; boxes as the fallback
		k.box(Vector3(BOSS_X - 1.2, 0.7, -0.6), Vector3(3.6, 1.4, 1.4), Color("55425a"))
		k.box(Vector3(BOSS_X - 1.2, 1.46, -0.6), Vector3(3.7, 0.12, 1.5), Color("c8a65a"))
		AlienScript.apply(k.label("VELITEL", Vector3(BOSS_X - 1.2, 0.8, 0.12), 48, 0.0045, Color("f4e0a0")))
	k.solid(Vector3(BOSS_X - 1.2, 0.7, 0.0), Vector3(3.6, 1.4, 1.4))      # the desk is a real cover for his shots too
	for cx in [x0 + 20.0, x0 + 50.0]:
		if k.prop("console_bank", Vector3(cx, 0.0, -3.4), 1.0, 0.0, false, false) != null:      # assets/tripo/story/console_bank.glb
			continue
		k.box(Vector3(cx, 0.7, -3.4), Vector3(8.0, 1.4, 1.4), DARK)
		for i in 5:
			k.box(Vector3(cx - 3.0 + i * 1.5, 1.45, -3.4), Vector3(0.9, 0.08, 0.5), TEAL if i % 2 else AMBER, TEAL if i % 2 else AMBER, 1.4)
	_cover(k, x0 + 14.0)
	_cover(k, x0 + 36.0)
	_cover(k, x0 + 62.0)
	# the helm: a chair and a lever-bar in front of the window
	helm = Node3D.new()
	helm.position = Vector3(HELM_X, 0.0, -1.2)
	k.root.add_child(helm)
	var hk := Part2Kit.new(helm)
	if hk.prop("helm", Vector3(0.2, 0.0, 0.0), 1.0, 0.0, false, false) == null:      # assets/tripo/story/helm.glb; boxes as the fallback
		hk.box(Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 1.2), Color("3a2f45"))
		hk.box(Vector3(-0.5, 1.2, 0), Vector3(0.2, 1.6, 1.2), Color("3a2f45"))
		hk.box(Vector3(0.5, 1.15, 0.3), Vector3(0.7, 0.1, 0.4), AMBER, AMBER, 1.6)
		hk.cyl(Vector3(0.85, 1.4, 0.3), 0.07, 0.7, Color("c9d0da"), false)
		hk.box(Vector3(0.85, 1.8, 0.3), Vector3(0.22, 0.22, 0.22), MAGENTA, MAGENTA, 1.4)
	bridge_solid = _door(k, BRIDGE_DOOR_X, 5.0, Color("8a3a58"), bridge_doors)
	set_door(bridge_doors, bridge_solid, true, false)      # open: it closes behind the hero when the commander's fight starts
