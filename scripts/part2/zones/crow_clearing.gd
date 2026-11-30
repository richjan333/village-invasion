class_name CrowClearing
extends Node3D
# „Vraní paseka“ (Rich 2026-11-30: a haunted stretch of the forest – fog, lightning, crows): the clearing in the second half of the part-2 night
# forest where the gamekeeper saw the cows rise into the saucer. Our own take on a spooky abandoned forest place: the ruin of an old forester's
# lodge with a light that should not be there, a broken fence, a well, crooked wooden crosses, dead trees, low fog, and a storm over it all.
#   - lightning: a cold flash (a directional light, the screen, a jagged bolt in the sky), thunder after it; in the clearing every 5-11 s,
#     elsewhere in the forest now and then a distant one. A flash shows dark figures standing deep among the trees; the next flash they are gone.
#   - crows on the roof, the fence, the crosses and the well; they burst up at a flash, a shot or the hero coming near, then circle over the
#     clearing cawing. A few circle from the start.
#   - the zone name „VRANÍ PASEKA“ while the hero is in it, a line from Kája the first time, creaks of the lodge's door.
# The fight in the clearing is ZoneForest.encounters() (x 1645). Built under the forest zone's kit: local x = route x.
# Dev: `--start=forest --shot-x=1650 --storm-flash` keeps flashing (screenshots).

const X0 := 1628.0
const X1 := 1704.0
const FOREST_X0 := 1548.0
const FOREST_X1 := 1728.0
const D = preload("res://scripts/part2/zones/detail_pass.gd")
const Nature = preload("res://scripts/part2/zones/nature.gd")
const Life = preload("res://scripts/part2/zones/estate_life.gd")
const PLASTER := Color("a39c8a")      # light enough to read in the moonlight
const DAMP := Color("7a7466")
const SHINGLE := Color("34302c")
const PLANK := Color("4a3e32")
const CROW := {"k": 2.6, "back": Color(0.07, 0.07, 0.09), "belly": Color(0.1, 0.1, 0.12), "head": Color(0.06, 0.06, 0.08), "bib": Color(0.08, 0.08, 0.1),
	"beak": Color(0.18, 0.18, 0.2), "wing": Color(0.06, 0.06, 0.08), "tip": Color(0.03, 0.03, 0.04), "tail": Color(0.05, 0.05, 0.07),
	"leg": Color(0.15, 0.15, 0.16), "wl": 1.45, "fork": false, "hs": 0.95}
const CENTRE := Vector3(1666.0, 9.5, -12.0)      # the crows circle over this (low enough to stay in the picture)

enum { PERCH, FLEE, CIRCLE }

var _crows: Array[Dictionary] = []      # {pos, perch, st, t, vel, ph, yaw, a, r, h}
var _mm: MultiMesh
var _flash: DirectionalLight3D
var _overlay: ColorRect
var _bolt: Node3D
var _bolt_mat: StandardMaterial3D
var _ghosts: Array[Node3D] = []
var _ghost_mat: StandardMaterial3D
var _door: Node3D
var _lamp: OmniLight3D
var _lamp_mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _next_strike := 3.0
var _strike_t := -1.0
var _thunder_at := -1.0
var _thunder_close := true
var _inside := false
var _said := false
var _creak_at := 6.0
var _force := false
var _scared := false      # the one-off scare by the lodge has happened
var _slam_t := -1.0       # time since the door slammed (it stays shut a while, then the wind opens it again)
var _dark_until := 0.0    # the lamp in the window is out until then

static func build(k: Part2Kit) -> void:
	var c := CrowClearing.new()
	c.name = "CrowClearing"
	k.root.add_child(c)
	c._build(k)

func _build(k: Part2Kit) -> void:
	_rng.seed = 6661
	_force = "--storm-flash" in OS.get_cmdline_user_args()
	var d := Life.chunk(k, "CrowClearingDressing")
	_lodge(d, k)
	_fence(d)
	_well(d)
	_crosses(d)
	_sign(d)
	Life.finish(d)
	_dead_trees(k)
	_fog(k)
	_storm()
	_build_crows()
	Game.noise.connect(_on_noise)

# ------------------------------------------------------------ the place
# The forester's lodge, long abandoned: damp plaster walls, the roof fallen in on one side, dark windows – and one with a lamp burning.
func _lodge(d: Part2Kit, k: Part2Kit) -> void:
	var x := 1655.0      # beside the ranger's high seat (route_details, x 1640)
	var z := -11.5
	var y := _y(x, z)
	d.box(Vector3(x, y + 1.6, z - 2.0), Vector3(7.0, 3.2, 0.3), DAMP)      # back wall
	for sx in [-3.4, 3.4]:
		d.box(Vector3(x + sx, y + 1.6, z), Vector3(0.3, 3.2, 4.0), PLASTER)
	# the front wall with a door gap and two window holes
	d.box(Vector3(x - 2.55, y + 1.6, z + 2.0), Vector3(1.9, 3.2, 0.3), PLASTER)
	d.box(Vector3(x + 2.55, y + 1.6, z + 2.0), Vector3(1.9, 3.2, 0.3), PLASTER)
	d.box(Vector3(x, y + 2.75, z + 2.0), Vector3(3.2, 0.9, 0.3), PLASTER)
	d.box(Vector3(x - 0.9, y + 0.55, z + 2.0), Vector3(1.4, 1.1, 0.3), PLASTER)
	d.box(Vector3(x + 1.25, y + 0.9, z + 2.0), Vector3(0.7, 1.8, 0.3), PLASTER)
	d.box(Vector3(x - 0.9, y + 1.7, z + 1.9), Vector3(1.1, 1.0, 0.1), Color("0b0d10"))      # the dark window
	for i in 4:      # damp streaks and fallen plaster
		d.box(Vector3(x - 3.0 + i * 1.9, y + 2.4 - i * 0.2, z + 2.17), Vector3(0.5 + i * 0.1, 0.7, 0.03), DAMP.darkened(0.1))
	# the lit window on the right side: a warm flicker inside a house nobody lives in
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color("ffcf80")
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color("ffb050")
	_lamp_mat.emission_energy_multiplier = 1.4
	var win := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(0.9, 0.9, 0.06)
	win.mesh = wb
	win.material_override = _lamp_mat
	win.position = Vector3(x + 2.55, y + 1.75, z + 2.12)
	add_child(win)
	for i in 2:      # the window cross
		d.box(Vector3(x + 2.55, y + 1.75, z + 2.17), Vector3(0.06 if i == 0 else 0.95, 0.95 if i == 0 else 0.06, 0.04), PLANK)
	var moon := OmniLight3D.new()      # a cold wash of moonlight on the front, so the lodge reads through the night and the fog
	moon.light_color = Color(0.62, 0.72, 0.95)
	moon.light_energy = 0.9
	moon.omni_range = 9.0
	moon.position = Vector3(x - 1.0, y + 4.5, z + 5.5)
	add_child(moon)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ffb860")
	_lamp.light_energy = 0.8
	_lamp.omni_range = 4.5
	_lamp.position = Vector3(x + 2.55, y + 1.8, z + 1.0)
	add_child(_lamp)
	# the roof: one slope still on, the other fallen in, a leaning chimney
	var r1 := d.box(Vector3(x, y + 3.85, z - 1.0), Vector3(7.6, 0.18, 2.6), SHINGLE)
	r1.rotation.x = 0.55
	var r2 := d.box(Vector3(x + 1.6, y + 2.6, z + 0.3), Vector3(4.0, 0.18, 2.6), SHINGLE)      # kept behind the front wall (it cut the sign)
	r2.rotation = Vector3(-0.5, 0.0, 0.35)      # the fallen half, sagging into the room
	for i in 5:      # bare rafters where the shingles are gone
		var raf := d.box(Vector3(x - 3.0 + i * 0.7, y + 3.75, z + 1.0), Vector3(0.1, 0.1, 2.6), PLANK)
		raf.rotation.x = -0.55
	var ch := d.box(Vector3(x - 2.2, y + 4.6, z - 1.2), Vector3(0.55, 1.4, 0.55), DAMP)
	ch.rotation.z = 0.12
	# the door: hangs open on one hinge and swings now and then (it creaks)
	_door = Node3D.new()
	_door.position = Vector3(x + 0.6, y, z + 2.05)
	add_child(_door)
	var leaf := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.9, 1.95, 0.06)
	leaf.mesh = lb
	var lm := StandardMaterial3D.new()
	lm.albedo_color = PLANK
	leaf.material_override = lm
	leaf.position = Vector3(-0.45, 0.98, 0.0)
	_door.add_child(leaf)
	_door.rotation.y = 0.9
	var sign_board := d.box(Vector3(x - 0.5, y + 2.75, z + 2.2), Vector3(1.6, 0.45, 0.04), Color("2f4a34"))      # over the door (the mushroom sign of route_details stands at x 1652)
	sign_board.rotation.z = -0.09
	var lbl := d.label("HÁJOVNA", Vector3(x - 0.5, y + 2.75, z + 2.24), 40, 0.004, Color("d8d2b8"), Color("1a1612"))
	lbl.rotation.z = -0.09

func _fence(d: Part2Kit) -> void:
	var x := 1644.0
	var i := 0
	while x < 1661.0:
		if _rng.randf() < 0.22:      # a missing picket
			x += 0.45
			i += 1
			continue
		var y := _y(x, -6.6)
		var p := d.box(Vector3(x, y + 0.55, -6.6), Vector3(0.1, 1.1, 0.05), PLANK.lightened(_rng.randf_range(-0.05, 0.08)))
		p.rotation.z = _rng.randf_range(-0.25, 0.25) * (2.0 if i % 7 == 3 else 1.0)
		if i % 6 == 0:
			d.box(Vector3(x, y + 0.6, -6.62), Vector3(0.14, 1.2, 0.12), PLANK.darkened(0.2))      # a post
		x += 0.45
		i += 1
	for ry in [0.35, 0.8]:      # rails, one broken off
		d.box(Vector3(1648.5, _y(1648.5, -6.65) + ry, -6.65), Vector3(9.0, 0.08, 0.04), PLANK)
	var broken := d.box(Vector3(1657.5, _y(1657.5, -6.65) + 0.45, -6.65), Vector3(6.0, 0.08, 0.04), PLANK)
	broken.rotation.z = 0.12

func _well(d: Part2Kit) -> void:
	var x := 1648.0
	var z := -8.2
	var y := _y(x, z)
	d.cyl(Vector3(x, y + 0.45, z), 0.75, 0.9, Color("5e5a52"), false)
	d.cyl(Vector3(x, y + 0.92, z), 0.6, 0.06, Color("0a0b0d"), false)
	for sx in [-0.7, 0.7]:
		d.box(Vector3(x + sx, y + 1.3, z), Vector3(0.12, 1.8, 0.12), PLANK)
	var roof := d.box(Vector3(x, y + 2.3, z), Vector3(1.8, 0.1, 1.2), SHINGLE)
	roof.rotation.z = 0.08
	d.cyl(Vector3(x, y + 1.65, z), 0.08, 1.3, PLANK.darkened(0.1))      # the winch
	d.box(Vector3(x + 0.75, y + 1.5, z + 0.2), Vector3(0.05, 0.35, 0.05), Color("3a3a3a"))      # its crank

func _crosses(d: Part2Kit) -> void:
	for i in 4:
		var x := 1684.0 + i * 3.1 + _rng.randf_range(-0.4, 0.4)
		var z := -8.6 - (i % 2) * 1.4
		var y := _y(x, z)
		var h := _rng.randf_range(1.1, 1.5)
		var tilt := _rng.randf_range(-0.22, 0.22)
		var post := d.box(Vector3(x, y + h * 0.5, z), Vector3(0.12, h, 0.1), PLANK.darkened(0.15))
		post.rotation.z = tilt
		var arm := d.box(Vector3(x - sin(tilt) * h * 0.25, y + h * 0.72, z + 0.02), Vector3(0.6, 0.1, 0.1), PLANK.darkened(0.15))
		arm.rotation.z = tilt
		var mound := d.cyl(Vector3(x + 0.6, y + 0.06, z), 0.7, 0.16, Color("2a2f26"), false)
		mound.scale = Vector3(1.0, 1.0, 0.5)

func _sign(d: Part2Kit) -> void:
	var x := 1630.5
	var z := -3.0
	var y := _y(x, z)
	var post := d.box(Vector3(x, y + 0.95, z), Vector3(0.12, 1.9, 0.12), PLANK)
	post.rotation.z = 0.08
	var board := d.box(Vector3(x + 0.1, y + 1.7, z + 0.08), Vector3(1.7, 0.42, 0.05), Color("3a3025"))
	board.rotation.z = -0.14
	var l := d.label("VRANÍ PASEKA", Vector3(x + 0.1, y + 1.7, z + 0.12), 40, 0.0038, Color("d8d2b8"), Color("1a1612"))
	l.rotation.z = -0.14

func _dead_trees(k: Part2Kit) -> void:
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	for p in [[1634.0, -8.5], [1647.0, -14.0], [1658.0, -9.5], [1676.0, -12.0], [1681.0, -6.4], [1698.0, -13.5], [1690.0, -16.5]]:
		var s := _rng.randf_range(3.2, 4.4)
		xf.append(Nature.xform(Vector3(p[0], _y(p[0], p[1]) - 0.1, p[1]), _rng.randf() * TAU, s, s * _rng.randf_range(1.0, 1.25)))
		tints.append(Color(0.55, 0.55, 0.6))
	Nature.scatter(k.root, "tree_dead", xf, tints, "CrowClearingDeadTrees", 0.03)

# Low fog lying over the clearing: wide soft sheets near the ground, a few deeper ones between the trunks.
func _fog(k: Part2Kit) -> void:
	var x := X0 - 6.0
	while x < X1 + 4.0:
		for z in [-3.6, -7.0, -15.0, 3.2]:      # (not over the lodge at z -9.5..-13.5: it hid the building)
			var a := 0.22 if z != 3.2 else 0.12
			if z == -7.0 and x > 1646.0 and x < 1664.0:
				a = 0.1      # thinner in front of the lodge
			D.fog_sheet(k, Vector3(x + _rng.randf_range(-3.0, 3.0), 0.55 + _rng.randf_range(0.0, 0.5), z + _rng.randf_range(-0.6, 0.6)),
				Vector2(_rng.randf_range(10.0, 16.0), _rng.randf_range(1.6, 2.6)), Color(0.55, 0.62, 0.7, a))
		x += _rng.randf_range(7.0, 10.0)

# ------------------------------------------------------------ the storm
func _storm() -> void:
	_flash = DirectionalLight3D.new()
	_flash.light_color = Color(0.72, 0.8, 1.0)
	_flash.light_energy = 0.0
	_flash.shadow_enabled = true
	_flash.rotation = Vector3(deg_to_rad(-62.0), deg_to_rad(25.0), 0.0)
	_flash.visible = false
	add_child(_flash)
	var layer := CanvasLayer.new()
	layer.layer = 5      # under the HUD
	add_child(layer)
	_overlay = ColorRect.new()
	_overlay.color = Color(0.78, 0.84, 1.0, 0.0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_overlay)
	_bolt = Node3D.new()
	_bolt.visible = false
	add_child(_bolt)
	_bolt_mat = StandardMaterial3D.new()
	_bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bolt_mat.albedo_color = Color(0.85, 0.9, 1.0)
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.albedo_color = Color(0.02, 0.02, 0.03)
	for i in 3:      # the figures a flash shows between the trees
		var g := Art.model("runner", false)
		if g == null:
			break
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = _ghost_mat
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visible = false
		add_child(g)
		_ghosts.append(g)

static func _zone_name(rx: float) -> String:
	for z: Dictionary in Level.ZONES:
		if rx >= float(z.x0) and rx < float(z.x1):
			return String(z.name)
	return "LES"

static func _y(x: float, z: float) -> float:      # the forest floor (ZoneForest's ground: Dressing.AMP_W)
	return Nature.height(x, z, preload("res://scripts/part2/zones/nature_dressing.gd").AMP_W)

func _hero_route_x() -> float:
	var p := Game.player as Node3D
	return Part2.route_x(p.global_position.x) if p != null else -1.0

func _process(delta: float) -> void:
	if not Game.part2 or Game.player == null:
		return
	_t += delta
	var hx := _hero_route_x()
	var in_forest := hx > FOREST_X0 - 10.0 and hx < FOREST_X1 + 6.0
	var inside := hx >= X0 and hx < X1
	if inside != _inside:
		_inside = inside
		Game.zone_changed.emit("VRANÍ PASEKA" if inside else _zone_name(hx))      # out of it: wherever the hero is now (a respawn can be far away)
		if inside:
			_next_strike = minf(_next_strike, _rng.randf_range(1.5, 4.0))      # a distant strike just before must not delay the first close one
			Game.say("VRANÍ PASEKA", 2.0)
			if not _said:
				_said = true
				get_tree().create_timer(2.4).timeout.connect(func(): Game.say("Kája: Vraní paseka. Děda sem nechodil ani na houby. Teď vím proč.", 3.6))
	_step_crows(delta, hx)
	if not in_forest:
		if _strike_t >= 0.0 or _thunder_at > 0.0:      # left (or respawned away) during a strike: put the storm out
			_strike_t = -1.0
			_thunder_at = -1.0
			_flash.visible = false
			_flash.light_energy = 0.0
			_overlay.color.a = 0.0
			_bolt.visible = false
			for g in _ghosts:
				g.visible = false
		return
	# the first time the hero passes the lodge: a strike right overhead, the door slams, the lamp goes out (and later burns again)
	if not _scared and hx > 1651.0 and hx < X1:
		_scared = true
		_next_strike = 0.0
		_slam_t = 0.0
		_dark_until = _t + 7.0
		Sfx.play_at("door", Part2.world_x(1655.0), -2.0, 0.8)
		get_tree().create_timer(1.6).timeout.connect(func(): Game.say("Kája: …Je tam někdo? Haló?!", 2.4))
	# the lamp in the lodge flickers like a candle
	_lamp.light_energy = 0.0 if _t < _dark_until else 0.55 + 0.35 * sin(_t * 13.0) * sin(_t * 3.7) + _rng.randf_range(-0.1, 0.1)
	_lamp_mat.emission_energy_multiplier = 0.0 if _t < _dark_until else 0.9 + _lamp.light_energy * 0.6
	# the door swings in the wind (after the slam it stays shut a while, then creaks open again)
	var swing := 0.9 + 0.25 * sin(_t * 0.7) * maxf(0.0, sin(_t * 0.23))
	if _slam_t >= 0.0:
		_slam_t += delta
		if _slam_t < 0.12:
			swing = lerpf(0.9, 0.0, _slam_t / 0.12)
		elif _slam_t < 9.0:
			swing = 0.0
		elif _slam_t < 12.0:
			swing *= (_slam_t - 9.0) / 3.0
			if _slam_t - delta < 9.0:
				Sfx.play("creak", -10.0, 0.8)
		else:
			_slam_t = -1.0
	_door.rotation.y = swing
	if inside and _t > _creak_at:
		_creak_at = _t + _rng.randf_range(7.0, 14.0)
		Sfx.play("creak", -16.0, _rng.randf_range(0.85, 1.1))
	# lightning
	_next_strike -= delta
	if _next_strike <= 0.0:
		_thunder_close = inside or _force
		_next_strike = _rng.randf_range(1.6, 2.4) if _force else (_rng.randf_range(5.0, 11.0) if inside else _rng.randf_range(14.0, 26.0))
		_strike(hx)
	if _strike_t >= 0.0:
		_strike_t += delta
		var a := 0.0      # two quick pulses, then a slow fade
		if _strike_t < 0.07:
			a = 1.0
		elif _strike_t < 0.13:
			a = 0.25
		elif _strike_t < 0.2:
			a = 0.85
		else:
			a = maxf(0.0, 0.85 - (_strike_t - 0.2) * 2.6)
		var k := 1.0 if _thunder_close else 0.35
		_flash.visible = a > 0.0
		_flash.light_energy = a * 2.6 * k
		_overlay.color.a = a * 0.12 * k      # a touch only: a strong wash greyed the crows and the figures (real lightning leaves silhouettes dark)
		_bolt.visible = _strike_t < 0.24 and _thunder_close
		for g in _ghosts:
			g.visible = _thunder_close and inside and a > 0.15
		if a <= 0.0:
			_strike_t = -1.0
	if _thunder_at > 0.0 and _t >= _thunder_at:
		_thunder_at = -1.0
		if _thunder_close:
			Sfx.play("thunder", -4.0, _rng.randf_range(0.9, 1.05))
		else:
			Sfx.play("thunder_far", -9.0, _rng.randf_range(0.9, 1.1))

func _strike(hx: float) -> void:
	_strike_t = 0.0
	_thunder_at = _t + (_rng.randf_range(0.25, 0.8) if _thunder_close else _rng.randf_range(1.5, 3.0))
	# a new bolt: a jagged line from the clouds to the hills behind the clearing
	for c in _bolt.get_children():
		c.queue_free()
	var p := Vector3(hx + _rng.randf_range(-25.0, 25.0), 70.0, -95.0)
	var end_y := 6.0
	while p.y > end_y:
		var q := p + Vector3(_rng.randf_range(-5.0, 5.0), -_rng.randf_range(5.0, 10.0), 0.0)
		_segment(p, q, 0.55)
		if _rng.randf() < 0.25:      # a short side branch
			_segment(q, q + Vector3(_rng.randf_range(-7.0, 7.0), -_rng.randf_range(4.0, 8.0), 0.0), 0.3)
		p = q
	# the figures stand somewhere else each time, deep in the fog between the trunks
	for g in _ghosts:
		var gx := hx + _rng.randf_range(-14.0, 14.0)
		gx = clampf(gx, X0, X1)
		var gz := _rng.randf_range(-12.5, -9.5)      # in front of the deep fog layer (z -15), between the dead trees
		g.position = Vector3(gx, _y(gx, gz), gz)
		g.rotation.y = -PI * 0.5 + _rng.randf_range(-0.6, 0.6)
		g.scale = Vector3.ONE * _rng.randf_range(0.95, 1.15)
	if _thunder_close:
		_scare_all(hx)

func _segment(a: Vector3, b: Vector3, w: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var d := b - a
	bm.size = Vector3(w, d.length() + w, w)
	mi.mesh = bm
	mi.material_override = _bolt_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = (a + b) * 0.5
	mi.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	_bolt.add_child(mi)

# ------------------------------------------------------------ crows
func _build_crows() -> void:
	var perches: Array[Vector3] = []
	var ly := _y(1655.0, -11.5)
	for i in 3:      # the ridge of the lodge's roof
		perches.append(Vector3(1652.6 + i * 1.3, ly + 4.55, -12.5))
	for px in [1644.0, 1646.7, 1652.1, 1657.5]:      # fence posts (every sixth picket has one, 0.45 m apart)
		perches.append(Vector3(px, _y(px, -6.6) + 1.2, -6.6))
	perches.append(Vector3(1648.0, _y(1648.0, -8.2) + 2.36, -8.2))      # the well's roof
	for i in [0, 2, 3]:      # the crosses
		var cx: float = 1684.0 + i * 3.1
		perches.append(Vector3(cx, _y(cx, -8.6 - (i % 2) * 1.4) + 1.45, -8.6 - (i % 2) * 1.4))
	perches.append(Vector3(1630.6, _y(1630.6, -3.0) + 1.93, -3.0))      # the sign
	for px in Birds.FOREST_POLES:      # the tops of the trail's marker poles: crows here, the finches keep away from the clearing (Birds._finch_next)
		if px > X0 and px < X1:
			perches.append(Vector3(px, 5.2, -5.0))
	for i in 3:      # on the ground by the path, pecking
		var gx := 1660.0 + i * 7.0
		perches.append(Vector3(gx, _y(gx, -4.2), -4.2))
	var shader := load("res://shaders/birds.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var omat := ShaderMaterial.new()
	omat.shader = load("res://shaders/birds_outline.gdshader") as Shader
	mat.next_pass = omat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = Birds.bird_mesh_p(CROW)
	_mm.instance_count = perches.size() + 4
	_mm.custom_aabb = AABB(Vector3(1540.0, -10.0, -60.0), Vector3(200.0, 80.0, 80.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Crows"
	mmi.multimesh = _mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	for p in perches:
		_crows.append({"pos": p, "perch": p, "st": PERCH, "t": 0.0, "vel": Vector3.ZERO, "ph": _rng.randf() * TAU, "yaw": 0.0 if _rng.randf() < 0.5 else PI,
			"a": 0.0, "r": 0.0, "h": 0.0, "caw": _rng.randf_range(3.0, 12.0)})
	for i in 4:      # a few already circling
		_crows.append({"pos": CENTRE, "perch": Vector3.ZERO, "st": CIRCLE, "t": 0.0, "vel": Vector3.ZERO, "ph": _rng.randf() * TAU, "yaw": 0.0,
			"a": _rng.randf() * TAU, "r": _rng.randf_range(7.0, 12.0), "h": _rng.randf_range(-1.0, 2.5), "caw": _rng.randf_range(4.0, 14.0)})

func _scare_all(hx: float) -> void:
	for c in _crows:
		if c.st == PERCH:
			_launch(c, hx)

func _launch(c: Dictionary, from_x: float) -> void:
	var away := signf(c.pos.x - from_x)
	if away == 0.0:
		away = 1.0
	c.st = FLEE
	c.t = 0.0
	c.vel = Vector3(away * _rng.randf_range(2.0, 4.0), _rng.randf_range(4.0, 6.0), _rng.randf_range(-1.5, 0.5))      # up out of the clearing
	if _rng.randf() < 0.6:
		Sfx.play_at("amb_crow_%d" % (1 + _rng.randi() % 2), Part2.world_x(c.pos.x), -10.0, _rng.randf_range(0.9, 1.1))

func _on_noise(at: Vector3, radius: float) -> void:
	var rx := Part2.route_x(at.x)
	if rx < X0 - radius or rx > X1 + radius:
		return
	for c in _crows:
		if c.st == PERCH and absf(c.pos.x - rx) < radius:
			_launch(c, rx)

func _step_crows(dt: float, hx: float) -> void:
	var active := hx > X0 - 60.0 and hx < X1 + 60.0
	for i in _crows.size():
		var c: Dictionary = _crows[i]
		if not active:
			_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -500, 0)))
			continue
		var wing := 0.0
		var fold := 1.0
		var head := 0.0
		var pitch := 0.0
		match c.st:
			PERCH:
				c.t += dt
				head = 0.4 * maxf(sin(c.t * 2.2 + c.ph), 0.0)      # looks round, dips its head
				if absf(c.pos.x - hx) < 5.0:
					_launch(c, hx)
				c.caw -= dt
				if c.caw <= 0.0:
					c.caw = _rng.randf_range(6.0, 16.0)
					if absf(c.pos.x - hx) < 30.0:
						Sfx.play_at("amb_crow_%d" % (1 + _rng.randi() % 2), Part2.world_x(c.pos.x), -14.0, _rng.randf_range(0.85, 1.05))
			FLEE:
				c.t += dt
				c.pos += c.vel * dt
				c.vel.y = lerpf(c.vel.y, 2.0, dt)
				fold = 0.0
				wing = sin(c.t * 18.0 + c.ph) * 0.9
				c.yaw = 0.0 if c.vel.x >= 0.0 else PI
				pitch = 0.35
				if c.t > 2.2:      # joins the ones circling over the clearing
					c.st = CIRCLE
					c.a = atan2(c.pos.z - CENTRE.z, c.pos.x - CENTRE.x)
					c.r = clampf(Vector2(c.pos.x - CENTRE.x, c.pos.z - CENTRE.z).length(), 6.0, 13.0)
					c.h = clampf(c.pos.y - CENTRE.y, -1.0, 2.5)
			CIRCLE:
				c.t += dt
				c.a += dt * 0.45 * (1.0 if i % 3 else -1.0)
				var target := Vector3(CENTRE.x + cos(c.a) * c.r * 1.6, CENTRE.y + c.h + sin(c.t * 0.7 + c.ph) * 1.2, CENTRE.z + sin(c.a) * c.r * 0.45)
				var v: Vector3 = (target - c.pos)
				c.pos += v * minf(dt * 1.5, 1.0)
				fold = 0.0
				var glide := sin(c.t * 0.9 + c.ph) > 0.3      # crows glide a lot between bursts of flapping
				wing = 0.15 if glide else sin(c.t * 15.0 + c.ph) * 0.85
				c.yaw = 0.0 if v.x >= 0.0 else PI
				c.caw -= dt
				if c.caw <= 0.0:
					c.caw = _rng.randf_range(5.0, 14.0)
					if absf(c.pos.x - hx) < 35.0:
						Sfx.play_at("amb_crow_%d" % (1 + _rng.randi() % 2), Part2.world_x(c.pos.x), -12.0, _rng.randf_range(0.85, 1.05))
		var bs := (Basis(Vector3.UP, c.yaw) * Basis(Vector3.BACK, pitch)).scaled(Vector3.ONE * 1.8)
		_mm.set_instance_transform(i, Transform3D(bs, c.pos))
		_mm.set_instance_custom_data(i, Color(wing, head, fold, 0.0))
