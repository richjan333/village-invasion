class_name FlightShip
extends Node3D
# The mother ship the flight ends on (2026-11-06, round 9 of the part 3/4 density work), a child of FlightScenery. The hull used to be a bare grey
# disc with a deck box on it. Now the top of the hull is dressed: hundreds of instanced hatches, boxes, vents and panel seams, antenna masts with
# red lamps, turning radar dishes, light poles, parked fighters, crates and a fuel bowser at the deck's back edge, deck markings with a text,
# PAPI lamps, a "rabbit" of flashing lamps leading over the cloud sea to the deck, tractor beams with cows going up, and fighters circling.
# Decoration only: nothing within the landing lane (z > -26 over the deck is left free; everything stands at z < -28 or on the far hull).

const CENTER := Vector3(FlightScenery.SHIP_X, FlightRoute.DECK_Y - 16.0, FlightScenery.SHIP_Z)
const HULL_TOP := FlightRoute.DECK_Y - 1.0
const FIGHTERS := 8
const BEAMS := []      # (the cyan tractor-beam columns with cows are gone: Rich, 2026-11-06, columns nobody understood)

var _dishes: Array[Node3D] = []
var _rabbit: Array[StandardMaterial3D] = []
var _beacons: Array[StandardMaterial3D] = []
var _fighters: Array[Node3D] = []
var _cows: Array[Dictionary] = []

func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8080
	_greebles(rng)
	_seams(rng)
	_vents(rng)
	_masts()
	_poles()
	_deck_dressing()
	_rabbit_lamps()
	_beams()
	_fighters_ring()

func update(cam: Vector3, clock: float) -> void:
	var near := cam.x > 3400.0
	visible = near
	if not near:
		return
	for i in _dishes.size():
		_dishes[i].rotation.y = clock * (0.7 + 0.25 * i)
	var on := int(clock * 7.0) % _rabbit.size()
	for i in _rabbit.size():
		_rabbit[i].emission_energy_multiplier = 5.0 if i == on or i == (on + 1) % _rabbit.size() else 0.25
	for i in _beacons.size():
		_beacons[i].emission_energy_multiplier = 4.0 if sin(clock * 2.0 + i * 1.1) > 0.3 else 0.3
	for i in _fighters.size():
		var a := clock * (0.09 + 0.02 * (i % 3)) + i * TAU / FIGHTERS
		var r := 330.0 + 45.0 * (i % 4)
		_fighters[i].position = Vector3(CENTER.x + cos(a) * r, FlightRoute.DECK_Y + 22.0 + 12.0 * (i % 3) + 6.0 * sin(clock * 0.5 + i), CENTER.z + 170.0 + sin(a) * r * 0.45)
		_fighters[i].rotation.y = -a + PI
	for c in _cows:
		var n: Node3D = c.node
		var t := fposmod(clock * 0.06 + float(c.phase), 1.0)
		n.position.y = lerpf(float(c.y0), float(c.y1), t)
		n.rotation.y = clock * 0.7 + float(c.phase) * 6.0
		n.scale = Vector3.ONE * 5.0 * (1.0 - 0.7 * t)

# ------------------------------------------------------------ the hull
func _mm(mesh: Mesh, mat: Material, n: int, tinted := true) -> MultiMesh:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tinted
	mm.mesh = mesh
	mm.instance_count = n
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm

func _mat(c: Color, glow := 0.0, vertex := false) -> StandardMaterial3D:
	var m := FlightScenery._flat(c, glow)
	m.vertex_color_use_as_albedo = vertex
	return m

# A point on the visible top of the hull, away from the landing deck lane.
func _hull_point(rng: RandomNumberGenerator, rmax := 268.0) -> Vector3:
	while true:
		var x := rng.randf_range(CENTER.x - rmax, CENTER.x + rmax)
		var z := rng.randf_range(CENTER.z - rmax * 0.9, FlightScenery.SHIP_Z + rmax * 0.9)
		if z > -40.0 or Vector2(x - CENTER.x, z - CENTER.z).length() > rmax:
			continue
		if z > -220.0 or rng.randf() < 0.3:      # far rows matter less
			return Vector3(x, HULL_TOP, z)
	return Vector3.ZERO

func _greebles(rng: RandomNumberGenerator) -> void:
	var mm := _mm(BoxMesh.new(), _mat(Color.WHITE, 0.0, true), 900)
	var grey := [Color(0.5, 0.53, 0.58), Color(0.42, 0.45, 0.5), Color(0.62, 0.64, 0.68), Color(0.35, 0.38, 0.44), Color(0.55, 0.5, 0.45)]
	for i in 900:
		var p := _hull_point(rng)
		var near := p.z > -120.0
		var sx := rng.randf_range(1.5, 9.0)
		var sz := rng.randf_range(1.5, 7.0)
		var sy := rng.randf_range(0.3, 2.8 if near else 4.5)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * PI).scaled(Vector3(sx, sy, sz)), p + Vector3(0, sy * 0.5, 0)))
		mm.set_instance_color(i, grey[rng.randi() % grey.size()].lightened(rng.randf_range(-0.05, 0.08)))

func _seams(rng: RandomNumberGenerator) -> void:
	var mm := _mm(BoxMesh.new(), _mat(Color(0.2, 0.22, 0.27)), 160, false)
	for i in 160:
		var p := _hull_point(rng)
		var along_x := i % 2 == 0
		var len := rng.randf_range(30.0, 120.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(len if along_x else 0.35, 0.05, 0.35 if along_x else len)), p + Vector3(0, 0.03, 0)))

func _vents(rng: RandomNumberGenerator) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.7
	cm.bottom_radius = 0.9
	cm.height = 0.6
	cm.radial_segments = 8
	var mm := _mm(cm, _mat(Color(0.15, 0.9, 0.8), 1.8), 140, false)
	for i in 140:
		var p := _hull_point(rng)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 2.4)), p + Vector3(0, 0.3, 0)))

func _masts() -> void:
	var steel := FlightScenery._flat(Color(0.5, 0.53, 0.58), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 14:
		var p := _hull_point(rng, 255.0)
		var h := rng.randf_range(8.0, 22.0)
		FlightPlane._box(self, p + Vector3(0, h * 0.5, 0), Vector3(0.5, h, 0.5), steel)
		FlightPlane._box(self, p + Vector3(0, h * 0.8, 0), Vector3(rng.randf_range(2.0, 5.0), 0.2, 0.2), steel)
		var lamp := FlightScenery._flat(Color(1.0, 0.15, 0.1), 4.0)
		FlightPlane._box(self, p + Vector3(0, h + 0.4, 0), Vector3(0.7, 0.7, 0.7), lamp)
		_beacons.append(lamp)
		if i % 4 == 0:      # a radar dish on a stalk
			var dish := Node3D.new()
			dish.position = p + Vector3(0, h + 2.0, 0)
			add_child(dish)
			var d := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 3.0
			sm.height = 1.2
			d.mesh = sm
			d.material_override = FlightScenery._flat(Color(0.82, 0.85, 0.9), 0.0)
			d.position = Vector3(1.6, 0, 0)
			d.rotation_degrees.z = 60.0
			dish.add_child(d)
			_dishes.append(dish)

# Light poles along both edges of the landing deck and an arrester-wire look at its start.
func _poles() -> void:
	var steel := FlightScenery._flat(Color(0.45, 0.48, 0.52), 0.0)
	var x := FlightRoute.DECK_X0
	var i := 0
	while x <= FlightRoute.DECK_X1:
		FlightPlane._box(self, Vector3(x, FlightRoute.DECK_Y + 2.5, -29.0), Vector3(0.35, 5.0, 0.35), steel)
		var lamp := FlightScenery._flat(Color(1.0, 0.85, 0.5), 3.0)
		FlightPlane._box(self, Vector3(x, FlightRoute.DECK_Y + 5.2, -28.6), Vector3(1.1, 0.4, 0.9), lamp)
		x += 40.0
		i += 1

func _deck_dressing() -> void:
	var top := FlightRoute.DECK_Y
	var x0 := FlightRoute.DECK_X0
	var white := FlightScenery._flat(Color(0.93, 0.93, 0.9), 0.0)
	var yellow := FlightScenery._flat(Color(0.95, 0.8, 0.15), 0.3)
	for i in 22:      # centre line dashes and edge stripes
		FlightPlane._box(self, Vector3(x0 + 20.0 + i * 17.0, top + 0.04, -12.0), Vector3(8.0, 0.04, 0.5), white)
	FlightPlane._box(self, Vector3(x0 + 200.0, top + 0.04, 4.8), Vector3(380.0, 0.04, 0.3), yellow)
	FlightPlane._box(self, Vector3(x0 + 200.0, top + 0.04, -28.0), Vector3(380.0, 0.04, 0.3), yellow)
	for i in 5:      # chevrons before the touchdown zone
		var c := FlightPlane._box(self, Vector3(x0 + 6.0 + i * 5.0, top + 0.05, -12.0), Vector3(0.6, 0.04, 14.0), white)
		c.rotation.y = 0.5
	var lbl := Label3D.new()
	lbl.text = "PALUBA 1  ·  PŘISTÁNÍ POVOLENO"
	lbl.font_size = 220
	lbl.pixel_size = 0.04
	lbl.modulate = Color(0.95, 0.85, 0.2)
	lbl.outline_size = 0
	lbl.rotation_degrees = Vector3(-90, 0, 0)
	lbl.position = Vector3(x0 + 215.0, top + 0.06, -17.0)
	AlienScript.apply(lbl)
	add_child(lbl)
	# PAPI: four lamps at the near edge, red-white-white-white the pilot reads the glide slope from
	for i in 4:
		FlightPlane._box(self, Vector3(x0 + 55.0 + i * 1.6, top + 0.35, 5.6), Vector3(1.0, 0.7, 0.7), FlightScenery._flat(Color(1, 0.15, 0.1) if i == 0 else Color(1, 1, 0.95), 3.0))
	# the back edge of the deck: crates, a fuel bowser and parked fighters
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in 7:
		var crate := FlightScenery._fit_model("alien_crate", 2.4)
		if crate:
			crate.position += Vector3(x0 + 70.0 + (i % 4) * 2.6 + (i / 4) * 40.0, top + 1.2, -31.0 - (i / 4) * 3.0)
			crate.rotation.y = rng.randf() * TAU
			add_child(crate)
	var bowser := FlightScenery._fit_model("fuel_bowser", 7.5)
	if bowser:
		bowser.position += Vector3(x0 + 260.0, top + 2.2, -33.0)
		add_child(bowser)
	for i in 5:
		var f := FlightScenery._fit_model("saucer_fighter", 11.0)
		if f:
			f.position += Vector3(x0 + 90.0 + i * 62.0, top + 3.0, -44.0 - 14.0 * (i % 2))
			f.rotation.y = i * 0.9
			add_child(f)

# The approach: a line of lamps on posts in the cloud sea ahead of the deck, flashing in sequence towards the touchdown zone.
func _rabbit_lamps() -> void:
	var steel := FlightScenery._flat(Color(0.5, 0.53, 0.58), 0.0)
	for i in 18:
		var x := FlightRoute.DECK_X0 - 420.0 + i * 22.0
		var y := FlightRoute.CLOUD_DECK_Y
		var h := 3.0 + i * 0.35
		FlightPlane._box(self, Vector3(x, y + h * 0.5 - 5.0, -6.0), Vector3(0.3, h + 10.0, 0.3), steel)      # the post rises out of the sea (the lowered puffs bared its foot)
		var m := FlightScenery._flat(Color(1.0, 0.5, 0.16), 5.0)      # amber: a white head (even 1.8 m) read as a white box from the chase camera
		FlightPlane._box(self, Vector3(x, y + h + 0.45, -6.0), Vector3(1.1, 0.8, 1.1), m)
		FlightPlane._box(self, Vector3(x, y + h - 0.05, -6.0), Vector3(1.6, 0.2, 1.6), steel)
		_rabbit.append(m)

func _beams() -> void:
	var mat := FlightScenery._flat(Color(0.45, 1.0, 0.9, 0.2), 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var i := 0
	for b in BEAMS:
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 5.0
		cm.bottom_radius = 11.0
		cm.height = 120.0
		col.mesh = cm
		col.material_override = mat
		col.position = Vector3(b[0], HULL_TOP - 60.0, b[1])
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(col)
		var cow := Art.model("cow" if i % 2 == 0 else "cow2", false)
		if cow:
			add_child(cow)
			_cows.append({"node": cow, "y0": FlightRoute.CLOUD_DECK_Y - 8.0, "y1": HULL_TOP - 6.0, "phase": i * 0.37})
			cow.position.x = b[0]
			cow.position.z = b[1]
		i += 1

func _fighters_ring() -> void:
	for i in FIGHTERS:
		var f := FlightScenery._fit_model("saucer_fighter", 12.0)
		if f == null:
			return
		var holder := Node3D.new()
		holder.add_child(f)
		add_child(holder)
		_fighters.append(holder)
