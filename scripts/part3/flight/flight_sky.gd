class_name FlightSky
extends Node3D
# The sky of the flight (2026-11-06, round 8 of the part 3/4 density work), a child of FlightScenery. The middle section used to be a few flat
# translucent ellipsoids (about 5 objects per 100 m against ~2500 in part 1). Now: fluffy cloud masses made of soft puff sprites (chunked by
# route x so they cull), thin wisps that rush past the camera, high cirrus streaks, a rainbow, a storm wall with lightning
# and rain, an airliner with a contrail high above. The far cloud walls are fogged white on purpose (the section's fog is the cloud itself).
# Decoration only: the near banks are thin (alpha) so the plane and the enemies in them stay readable.

const X0 := 1500.0
const X1 := 6500.0      # the chunks reach over the cloud sea to the mother ship
const CLOUDS_END := 3950.0
const NEAR_END := 3500.0      # the near and mid veils stop here: over the cloud sea they laid a milky film between the camera and the sea
const CHUNK := 300.0
const STORM_X0 := 2300.0      # the storm wall along the middle section, behind its clouds
const STORM_X1 := 3350.0      # (3500 stood as a dark cliff right in front of the white cloud sea)
const STORM_PEAK := 2950.0
const STORM_Z := -290.0
const STORM_SEGS := 5
const RAINBOW_X := 2450.0
const LINER_PASS := Vector2(2380.0, 2740.0)      # camera x window of the airliner's close head-on pass (it was only ever a speck 380 m off); they meet in the second gap, where no clouds hide it

var _chunks: Dictionary = {}      # chunk index -> {"pos": Array[Transform3D], "col": Array[Color]}
var _chunk_nodes: Array[MultiMeshInstance3D] = []
var _wisps: MultiMeshInstance3D
var _wisp_base: Array[Vector3] = []
var _rainbow: MeshInstance3D
var _storm_light: OmniLight3D
var _bolt: Node3D
var _bolt_mat: StandardMaterial3D
var _rains: Array[MeshInstance3D] = []
var _storm_mats: Array[StandardMaterial3D] = []
var _flash_seg := 0
var _flash_bolt := false
var _force_flash := "--storm-flash" in OS.get_cmdline_user_args()      # dev: strike after strike, for screenshots
var _liner: Node3D
var _patrol: Array[Node3D] = []      # 2026-11-15: alien scouts and spires in the cloud sea (it was cloud and nothing else)
var _patrol_base: Array[Vector3] = []
var _sun: Node3D
var _next_flash := 3.0
var _flash := 0.0
var _puff_mat: StandardMaterial3D

func build() -> void:
	_puff_mat = StandardMaterial3D.new()
	_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_puff_mat.billboard_keep_scale = true
	_puff_mat.vertex_color_use_as_albedo = true
	_puff_mat.vertex_color_is_srgb = true      # (read as linear, every grey shadow came out near white and the clouds lost their form)
	_puff_mat.albedo_texture = _cloud_tex()
	_puff_mat.disable_fog = true      # sky objects keep their colour (the storm stays dark); the fog is for the ground
	_puff_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_puff_mat.proximity_fade_enabled = true      # soft where a puff meets the sea sheet, the ship or the plane
	_puff_mat.proximity_fade_distance = 9.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	_build_masses(rng)
	_build_cirrus(rng)
	_build_sea(rng)
	_build_sun()
	_flush_chunks()
	_build_wisps(rng)
	_build_rainbow()
	_build_storm()
	_build_rays(rng)
	_build_liner()
	_build_patrol()

func update(cam: Vector3, clock: float) -> void:
	visible = cam.x > X0 - 300.0 and cam.x < X1 + 300.0
	if not visible:
		return
	_sun_tick(cam)
	for i in _chunk_nodes.size():
		_chunk_nodes[i].visible = absf(X0 + (i + 0.5) * CHUNK - cam.x) < 900.0
	# wisps: slow drift so they pass the camera quickly (the camera is fast, the wisps are not)
	var mm := _wisps.multimesh
	for i in mm.instance_count:
		var b := _wisp_base[i]
		var x := b.x + sin(clock * 0.2 + i) * 4.0
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (4.0 + 5.0 * fposmod(b.z * 3.7, 1.0))), Vector3(x, b.y + sin(clock * 0.3 + i * 1.7) * 1.2, 10.0 + 12.0 * fposmod(b.z * 1.9, 1.0))))
	_rainbow.visible = absf(cam.x - RAINBOW_X) < 900.0
	_liner.visible = cam.x > 1700.0 and cam.x < 3700.0
	_patrol_tick(cam, clock)
	if cam.x > LINER_PASS.x and cam.x < LINER_PASS.y:      # the close pass: head-on along the route, by the second gap, so the two planes meet
		var lx := 2.0 * 2560.0 - cam.x      # closing at twice the plane's speed, level with the camera at 2560
		_liner.position = Vector3(lx, FlightRoute.cruise_y(lx) + 20.0, -160.0)      # (+40 ran along the top edge under the HUD)
		_liner.rotation.y = PI
	else:
		_liner.position = Vector3(cam.x + lerpf(-420.0, 420.0, fposmod(clock / 70.0, 1.0)), FlightRoute.cruise_y(cam.x) + 120.0, -380.0)
		_liner.rotation.y = 0.0
	_flash_tick(cam, clock)

# ------------------------------------------------------------ cloud masses
# A cumulus puff: a few overlapping blobs cut with a soft threshold (lumpy edge), shaded light on top and blue-grey underneath.
static func _cloud_tex() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var blobs: Array[Vector3] = []
	for i in 9:
		var a := rng.randf() * TAU
		var r := 0.28 * sqrt(rng.randf())
		blobs.append(Vector3(0.5 + cos(a) * r, 0.5 + sin(a) * r * 0.8, rng.randf_range(0.14, 0.24)))
	for y in n:
		for x in n:
			var u := Vector2(float(x) / n, float(y) / n)
			var f := 0.0
			for b in blobs:
				f += exp(-pow(u.distance_to(Vector2(b.x, b.y)) / b.z, 2.0))
			var a := smoothstep(0.35, 0.95, f)
			var shade := lerpf(1.0, 0.72, smoothstep(0.35, 0.85, u.y))
			img.set_pixel(x, y, Color(shade, shade, lerpf(shade, 1.0, 0.15), a))
	return ImageTexture.create_from_image(img)

func _build_masses(rng: RandomNumberGenerator) -> void:
	var x := X0
	while x < CLOUDS_END:
		var layer := rng.randf()
		var cy := FlightRoute.cruise_y(x)
		if (FlightRoute.gap_open(x) > 0.05 or x > NEAR_END) and layer < 0.8:      # a gap: nothing near or in the middle distance, only the far towers frame it
			x += rng.randf_range(20.0, 46.0)
			continue
		if layer < 0.45:      # the near banks: thin, in and around the flight plane
			_mass(x, cy + rng.randf_range(-18.0, 12.0), rng.randf_range(-30.0, 4.0), rng.randf_range(8.0, 15.0), 14, 0.3, rng)
		elif layer < 0.8:      # mid distance
			_mass(x, cy + rng.randf_range(-40.0, 40.0), rng.randf_range(-130.0, -50.0), rng.randf_range(22.0, 40.0), 22, 0.65, rng)
		else:      # big towers far back
			_mass(x, cy + rng.randf_range(-60.0, 70.0), rng.randf_range(-320.0, -190.0), rng.randf_range(50.0, 90.0), 30, 0.9, rng)
		x += rng.randf_range(20.0, 46.0)
	for g in FlightRoute.GAPS:      # the gap's walls: bright dense banks at both edges, a little lower and higher than the flight plane
		for side: float in [-1.0, 1.0]:
			var ex: float = float(g[0]) + side * (float(g[1]) * 0.5 + 25.0)
			var ecy := FlightRoute.cruise_y(ex)
			_mass(ex, ecy + rng.randf_range(10.0, 25.0), rng.randf_range(-60.0, -20.0), rng.randf_range(26.0, 34.0), 26, 0.95, rng)
			_mass(ex + side * 30.0, ecy - rng.randf_range(20.0, 35.0), rng.randf_range(-90.0, -40.0), rng.randf_range(28.0, 38.0), 26, 0.95, rng)

# One cloud: puffs scattered in a flat ellipsoid, shaded dark underneath and white on top.
func _mass(cx: float, cy: float, cz: float, size: float, n: int, alpha: float, rng: RandomNumberGenerator) -> void:
	for i in n:
		var u := Vector3(rng.randfn(0.0, 0.5), rng.randf_range(-0.5, 0.7), rng.randfn(0.0, 0.35)).limit_length(1.0)
		var p := Vector3(cx + u.x * size * 1.7, cy + u.y * size * 0.55, cz + u.z * size * 0.8)
		var s := size * rng.randf_range(0.55, 1.0) * (1.0 - 0.35 * absf(u.x))
		var shade := clampf(0.5 + u.y * 0.7, 0.0, 1.0)
		var c := Color(0.7, 0.74, 0.86).lerp(Color(1.0, 0.99, 0.96), shade)
		c.a = minf(1.0, alpha * 1.25) * rng.randf_range(0.8, 1.0)
		if c.a < 0.03:
			continue
		_add_puff(p, s, c)

func _build_cirrus(rng: RandomNumberGenerator) -> void:
	var x := X0 - 200.0
	while x < X1 + 200.0:
		var cy := FlightRoute.cruise_y(x) + rng.randf_range(110.0, 220.0)
		for i in 7:
			var p := Vector3(x + i * rng.randf_range(10.0, 26.0), cy + rng.randf_range(-4.0, 4.0), rng.randf_range(-520.0, -300.0))
			var k := clampi(int(floor((p.x - X0) / CHUNK)), 0, int((X1 - X0) / CHUNK))
			if not _chunks.has(k):
				_chunks[k] = {"pos": [] as Array[Transform3D], "col": [] as Array[Color]}
			_chunks[k].pos.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(40.0, 70.0), rng.randf_range(5.0, 9.0), 1.0)), p))
			var dk := smoothstep(3600.0, 5200.0, p.x)      # at dusk the high streaks catch the sun: rose-gold, and more of them show
			var cc := Color(1, 1, 1).lerp(Color(1.0, 0.6, 0.5), dk)
			cc.a = rng.randf_range(0.18, 0.32) + 0.2 * dk
			_chunks[k].col.append(cc)
		x += rng.randf_range(80.0, 160.0)

func _flush_chunks() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for k in _chunks.keys():
		var d: Dictionary = _chunks[k]
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = d.pos.size()
		for i in d.pos.size():
			mm.set_instance_transform(i, d.pos[i])
			mm.set_instance_color(i, d.col[i])
		mi.multimesh = mm
		mi.material_override = _puff_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "Clouds%d" % k
		add_child(mi)
		while _chunk_nodes.size() <= k:
			_chunk_nodes.append(null)
		_chunk_nodes[k] = mi
	for i in range(_chunk_nodes.size() - 1, -1, -1):
		if _chunk_nodes[i] == null:
			_chunk_nodes.remove_at(i)      # (every chunk of the section has clouds, this only guards a hole)

func _build_wisps(rng: RandomNumberGenerator) -> void:
	_wisps = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mm.mesh = quad
	mm.instance_count = 70
	for i in mm.instance_count:
		var x := rng.randf_range(X0 + 300.0, CLOUDS_END - 200.0)
		while FlightRoute.gap_open(x) > 0.0:      # no wisps rushing past in a gap
			x = rng.randf_range(X0 + 300.0, CLOUDS_END - 200.0)
		_wisp_base.append(Vector3(x, FlightRoute.cruise_y(x) + rng.randf_range(-12.0, 10.0), rng.randf()))
		mm.set_instance_color(i, Color(1, 1, 1, rng.randf_range(0.1, 0.2)))
	_wisps.multimesh = mm
	_wisps.material_override = _puff_mat
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wisps.custom_aabb = AABB(Vector3(X0, 0, -50), Vector3(X1 - X0, 300, 100))
	add_child(_wisps)

# The cloud sea of the last section (it reaches the ship, which sits in it): a carpet of lumpy cumulus tops that rise from the soft floor, towers on the horizon, all warming into dusk.
func _build_sea(rng: RandomNumberGenerator) -> void:
	var x := 3250.0
	var base := FlightRoute.CLOUD_DECK_Y
	while x < X1 - 100.0:      # the carpet runs on under the mother ship
		var dusk := smoothstep(3200.0, 5000.0, x)      # a little ahead of the sky's dusk (3000-5200), so the puffs never stay white under a rose sky
		for i in 7:      # the carpet: 7 mounds per step, in rows from the flight plane to the far horizon
			var z: float = [rng.randf_range(-30.0, 6.0), rng.randf_range(-60.0, -25.0), rng.randf_range(-110.0, -55.0), rng.randf_range(-190.0, -100.0), rng.randf_range(-300.0, -180.0), rng.randf_range(-450.0, -280.0), rng.randf_range(-600.0, -420.0)][i]
			var size := rng.randf_range(10.0, 18.0) * (1.0 + 0.9 * i)
			var sink: float = size * float([0.35, 0.3, 0.38, 0.48, 0.58, 0.64, 0.7][i])      # tops stay near the flight plane: the far rows (up to ~110 m) stood 10 deg over the horizon and hid the sky
			_sea_mass(x + rng.randf_range(-25.0, 25.0), base + rng.randf_range(-4.0, 2.0) - sink, z, size, 8 + i, dusk, rng)
		if rng.randf() < 0.25:      # a broad hump standing out of the sea (wide, never a column)
			var hs := rng.randf_range(45.0, 80.0)
			_sea_mass(x, base + rng.randf_range(4.0, 14.0) - hs * 0.45, rng.randf_range(-400.0, -150.0), hs, 24, dusk, rng)
		x += rng.randf_range(14.0, 26.0)

func _sea_mass(cx: float, cy: float, cz: float, size: float, n: int, dusk: float, rng: RandomNumberGenerator) -> void:
	for i in n:
		var u := Vector3(rng.randfn(0.0, 0.5), rng.randf_range(-0.2, 0.8), rng.randfn(0.0, 0.35)).limit_length(1.0)
		var p := Vector3(cx + u.x * size * 1.6, cy + u.y * size * 0.5, cz + u.z * size * 0.7)
		var s := size * rng.randf_range(0.5, 0.95)
		var shade := clampf(0.2 + u.y * 1.0, 0.0, 1.0)      # (from 0.4: nearly every puff came out lit and the sea read as a white wall)
		var lit := Color(0.95, 0.95, 0.96).lerp(Color(0.98, 0.74, 0.6), dusk)      # unshaded: at full 1.0 red the dusk tops burnt out to cream (red channel at 255)
		var dark := Color(0.66, 0.71, 0.85).lerp(Color(0.5, 0.4, 0.62), dusk)      # (day: 1.0 white tops and pale shadows made a white-out where the sea begins)
		var c := dark.lerp(lit, shade)
		c.a = rng.randf_range(0.85, 1.0)
		if c.a < 0.03:
			continue
		if Vector2(p.x - FlightScenery.SHIP_X, p.z - FlightScenery.SHIP_Z).length() < FlightScenery.SHIP_R + s * 0.6:
			continue      # inside the hull of the ship
		if p.x > FlightRoute.DECK_X0 - 60.0 and p.x < FlightRoute.DECK_X1 + 60.0 and p.z > -80.0 and p.y > FlightRoute.CLOUD_DECK_Y - 2.0 + s * 0.2:
			continue      # nothing grows through the landing deck
		_add_puff(p, s, c)

func _add_puff(p: Vector3, s: float, c: Color) -> void:
	var k := clampi(int(floor((p.x - X0) / CHUNK)), 0, int((X1 - X0) / CHUNK))
	if not _chunks.has(k):
		_chunks[k] = {"pos": [] as Array[Transform3D], "col": [] as Array[Color]}
	_chunks[k].pos.append(Transform3D(Basis.from_scale(Vector3.ONE * s), p))
	_chunks[k].col.append(c)

# The low sun ahead of the ship: a hard core and a big warm halo, visible over the sea of clouds.
func _build_sun() -> void:
	_sun = Node3D.new()
	add_child(_sun)
	for p in [[140.0, Color(1.0, 0.97, 0.85, 1.0), 0.0], [900.0, Color(1.0, 0.55, 0.25, 0.35), -1.0], [380.0, Color(1.0, 0.8, 0.5, 0.45), -0.5]]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(float(p[0]), float(p[0]))
		mi.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = RouteLife._puff()
		m.albedo_color = p[1]
		m.disable_fog = true
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = m
		mi.position.z = float(p[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sun.add_child(mi)

func _sun_tick(cam: Vector3) -> void:
	_sun.visible = cam.x > 3300.0
	_sun.position = Vector3(cam.x + 700.0, FlightRoute.CLOUD_DECK_Y + 46.0, -1700.0)      # low, just over the cloud sea
	_sun.scale = Vector3.ONE * lerpf(1.0, 1.5, smoothstep(3600.0, 5200.0, cam.x))

# ------------------------------------------------------------ rainbow, storm, airliner
func _build_rainbow() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := [Color(0.9, 0.2, 0.2), Color(0.95, 0.55, 0.15), Color(0.97, 0.9, 0.25), Color(0.35, 0.75, 0.3), Color(0.3, 0.55, 0.9), Color(0.4, 0.3, 0.75)]
	var r0 := 300.0
	var w := 7.0
	var seg := 40
	for b in cols.size():
		st.set_color(cols[b])
		var ra := r0 + b * w
		var rb := ra + w
		for i in seg:
			var a := PI * i / seg
			var a2 := PI * (i + 1) / seg
			var p1 := Vector3(cos(a) * ra, sin(a) * ra, 0)
			var p2 := Vector3(cos(a2) * ra, sin(a2) * ra, 0)
			var p3 := Vector3(cos(a2) * rb, sin(a2) * rb, 0)
			var p4 := Vector3(cos(a) * rb, sin(a) * rb, 0)
			for p in [p1, p3, p2, p1, p4, p3]:
				st.add_vertex(p)
	_rainbow = MeshInstance3D.new()
	_rainbow.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1, 1, 1, 0.3)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	_rainbow.material_override = m
	_rainbow.position = Vector3(RAINBOW_X, FlightRoute.cruise_y(RAINBOW_X) - 150.0, -620.0)
	_rainbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rainbow)

# The storm wall (2026-11-26, Rich: "bouřková stěna s blesky"; it was one 300 m cell): a long bank of cumulonimbus behind the clouds of the
# middle section, dark at the foot, sunlit at the crests, an anvil spreading round its peak and curtains of rain beneath. It is cut into
# segments, each with its own material, so a flash lights the wall from inside where the bolt is and only a little round it.
func _build_storm() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var seg_pos: Array = []
	var seg_col: Array = []
	for i in STORM_SEGS:
		seg_pos.append([] as Array[Transform3D])
		seg_col.append([] as Array[Color])
	var x := STORM_X0
	while x < STORM_X1:
		var t := (x - STORM_X0) / (STORM_X1 - STORM_X0)
		var k := clampi(int(t * STORM_SEGS), 0, STORM_SEGS - 1)
		var base := FlightRoute.cruise_y(x) - 55.0
		var taper := smoothstep(STORM_X0, STORM_X0 + 180.0, x) * (1.0 - smoothstep(STORM_X1 - 220.0, STORM_X1, x))      # the wall thins out at both ends
		var height := (40.0 + 70.0 * taper) + 120.0 * exp(-pow((x - STORM_PEAK) / 260.0, 2.0)) + rng.randf_range(-15.0, 20.0)
		var z := STORM_Z + rng.randf_range(-40.0, 40.0)
		for j in 7:      # a column from the dark foot to the crest
			var f := float(j) / 6.0
			var p := Vector3(x + rng.randf_range(-12.0, 12.0), base + f * height + rng.randf_range(-8.0, 8.0), z + rng.randf_range(-25.0, 25.0))
			var c := Color(0.24, 0.25, 0.32).lerp(Color(0.6, 0.62, 0.7), f)
			if j == 6:
				c = Color(0.62, 0.62, 0.68).lerp(Color(0.92, 0.88, 0.84), rng.randf())      # the crests catch the sun
			c.a = 0.95
			seg_pos[k].append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(55.0, 90.0) * (1.0 - 0.25 * f)), p))
			seg_col[k].append(c)
		x += rng.randf_range(14.0, 22.0)
	for i in 70:      # the anvil: a flat spread of grey puffs over the peak, overhanging the wall on both sides
		var ax := STORM_PEAK + rng.randfn(0.0, 220.0)
		var k := clampi(int((ax - STORM_X0) / (STORM_X1 - STORM_X0) * STORM_SEGS), 0, STORM_SEGS - 1)
		var ay := FlightRoute.cruise_y(STORM_PEAK) - 55.0 + 230.0 + rng.randf_range(-12.0, 14.0)
		var c := Color(0.5, 0.52, 0.6).lerp(Color(0.78, 0.76, 0.78), rng.randf())
		c.a = 0.9
		seg_pos[k].append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(40.0, 65.0)), Vector3(ax, ay, STORM_Z + rng.randf_range(-30.0, 30.0))))
		seg_col[k].append(c)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var rm := StandardMaterial3D.new()
	rm.albedo_texture = RouteLife._puff()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.3, 0.32, 0.4, 0.55)
	rm.disable_fog = true
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in STORM_SEGS:
		var mat := _puff_mat.duplicate() as StandardMaterial3D
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = seg_pos[k].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, seg_pos[k][i])
			mm.set_instance_color(i, seg_col[k][i])
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_storm_mats.append(mat)
		var sx := lerpf(STORM_X0, STORM_X1, (k + 0.5) / STORM_SEGS)
		for r in 2:      # curtains of rain under the wall's foot
			var rain := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(rng.randf_range(140.0, 200.0), 110.0)
			rain.mesh = q
			rain.material_override = rm
			rain.position = Vector3(sx + (r - 0.5) * 130.0 + rng.randf_range(-20.0, 20.0), FlightRoute.cruise_y(sx) - 95.0, STORM_Z + 45.0)
			add_child(rain)
			_rains.append(rain)
	_storm_light = OmniLight3D.new()
	_storm_light.omni_range = 600.0
	_storm_light.light_energy = 0.0
	_storm_light.light_color = Color(0.8, 0.85, 1.0)
	add_child(_storm_light)
	_bolt = Node3D.new()
	_bolt.visible = false
	add_child(_bolt)
	_bolt_mat = StandardMaterial3D.new()
	_bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bolt_mat.albedo_color = Color(1.6, 1.7, 2.0)      # over 1.0 on purpose: the bolt outshines everything
	_bolt_mat.disable_fog = true

# A new bolt for each flash: a jagged line from the dark of the wall down to the ground, with a branch or two.
func _make_bolt(top: Vector3, rng: RandomNumberGenerator) -> void:
	for c in _bolt.get_children():
		c.queue_free()
	var p := top
	for i in 11:
		var q := p + Vector3(rng.randf_range(-10.0, 10.0), -rng.randf_range(10.0, 15.0), rng.randf_range(-3.0, 3.0))      # from the dark mass down to the ground
		_bolt_seg(p, q, 2.6 if i < 6 else 1.8)
		if i in [3, 6] and rng.randf() < 0.8:      # a branch that dies out
			var b := p
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			for j in 4:
				var bq := b + Vector3(side * rng.randf_range(6.0, 12.0), -rng.randf_range(5.0, 9.0), 0.0)
				_bolt_seg(b, bq, 1.3 - j * 0.2)
				b = bq
		p = q

func _bolt_seg(a: Vector3, b: Vector3, w: float) -> void:
	var seg := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, a.distance_to(b), w * 0.5)
	seg.mesh = bm
	seg.material_override = _bolt_mat
	var up := (a - b).normalized()
	var side := up.cross(Vector3.BACK).normalized()
	seg.transform = Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5)
	_bolt.add_child(seg)

func _flash_tick(cam: Vector3, clock: float) -> void:
	var near := cam.x > STORM_X0 - 700.0 and cam.x < STORM_X1 + 500.0
	for r in _rains:
		r.visible = near
	if not near:
		_storm_light.light_energy = 0.0
		_bolt.visible = false
		return
	if (clock > _next_flash or _force_flash) and _flash <= 0.0:
		_flash = 0.4
		_next_flash = clock + randf_range(1.6, 4.5)
		var sx := clampf(cam.x + randf_range(-120.0, 260.0), STORM_X0 + 20.0, STORM_X1 - 20.0)      # where the player sees it (anywhere on the 1.2 km wall was mostly off screen)
		_flash_seg = clampi(int((sx - STORM_X0) / (STORM_X1 - STORM_X0) * STORM_SEGS), 0, STORM_SEGS - 1)
		_flash_bolt = randf() < 0.65      # otherwise only the cloud lights up from inside
		if _flash_bolt:
			_make_bolt(Vector3(sx, FlightRoute.cruise_y(sx) + 35.0, STORM_Z + 95.0), RandomNumberGenerator.new())      # in front of the wall: inside it the puffs drew over the bolt
		_storm_light.position = Vector3(sx, FlightRoute.cruise_y(sx) + 10.0, STORM_Z + 90.0)
	var glow := 0.0
	if _flash > 0.0:
		_flash -= get_process_delta_time()
		var on := fposmod(_flash * 14.0, 1.0) > 0.35 or _flash > 0.3      # a strike flickers
		glow = 1.0 if on else 0.25
		_storm_light.light_energy = 3.0 * glow
		_bolt.visible = on and _flash_bolt
	else:
		_storm_light.light_energy = 0.0
		_bolt.visible = false
	for k in _storm_mats.size():
		var g := glow * (1.0 if k == _flash_seg else (0.25 if absi(k - _flash_seg) == 1 else 0.0))
		_storm_mats[k].albedo_color = Color(1.0 + 0.8 * g, 1.0 + 0.9 * g, 1.0 + 1.3 * g)      # (x3 burnt the whole segment out to white)

# Shafts of sunlight falling through each gap to the fields: long soft additive quads leaning with the sun.
func _build_rays(rng: RandomNumberGenerator) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = RouteLife._puff()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.9, 0.65, 0.22)
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for g in FlightRoute.GAPS:
		var gx: float = float(g[0])
		var top := FlightRoute.cruise_y(gx) + 70.0
		var bottom := FlightRoute.ground(gx)
		for i in 4:
			var ray := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(rng.randf_range(12.0, 26.0), top - bottom)
			ray.mesh = q
			ray.material_override = m
			ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ray.position = Vector3(gx + rng.randf_range(-0.35, 0.35) * float(g[1]), (top + bottom) * 0.5, rng.randf_range(-140.0, -50.0))
			ray.rotation.z = deg_to_rad(18.0)      # leaning with the sun (high, behind the camera's left)
			add_child(ray)

func _build_liner() -> void:
	_liner = Node3D.new()
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.96, 0.98)
	white.disable_fog = true
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(0.15, 0.3, 0.6)
	blue.disable_fog = true
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 2.6
	cm.height = 48.0
	body.mesh = cm
	body.rotation_degrees.z = 90.0
	body.material_override = white
	_liner.add_child(body)
	var stripe := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(30.0, 0.5, 5.4)
	stripe.mesh = sb
	stripe.position = Vector3(2.0, 0.3, 0)
	stripe.material_override = blue
	_liner.add_child(stripe)
	var wing := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(9.0, 0.4, 44.0)
	wing.mesh = wb
	wing.position = Vector3(2.0, -0.8, 0)
	wing.material_override = white
	_liner.add_child(wing)
	var tail := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(6.0, 8.0, 0.5)
	tail.mesh = tb
	tail.position = Vector3(-21.0, 4.0, 0)
	tail.material_override = blue
	_liner.add_child(tail)
	var tailplane := MeshInstance3D.new()
	var tpb := BoxMesh.new()
	tpb.size = Vector3(4.0, 0.3, 14.0)
	tailplane.mesh = tpb
	tailplane.position = Vector3(-22.0, 1.0, 0)
	tailplane.material_override = white
	_liner.add_child(tailplane)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.16, 0.22)
	glass.disable_fog = true
	for i in 16:      # a row of cabin windows on each side
		for zs: float in [-2.45, 2.45]:
			var w := MeshInstance3D.new()
			var wbm := BoxMesh.new()
			wbm.size = Vector3(0.7, 0.55, 0.2)
			w.mesh = wbm
			w.position = Vector3(15.0 - i * 1.9, 1.0, zs)
			w.material_override = glass
			_liner.add_child(w)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.62, 0.64, 0.68)
	grey.disable_fog = true
	for e in 4:      # four engines at the tail, two on each side
		var eng := MeshInstance3D.new()
		var em := CylinderMesh.new()
		em.top_radius = 1.0
		em.bottom_radius = 1.0
		em.height = 6.0
		eng.mesh = em
		eng.rotation_degrees.z = 90.0
		eng.position = Vector3(-14.0, 1.4 + (e / 2) * 2.1, (-1.0 if e % 2 == 0 else 1.0) * 3.8)
		eng.material_override = grey
		_liner.add_child(eng)
	var trail := MeshInstance3D.new()
	var trb := BoxMesh.new()
	trb.size = Vector3(500.0, 1.4, 1.4)
	trail.mesh = trb
	trail.position = Vector3(-275.0, 0, 0)
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.albedo_color = Color(1, 1, 1, 0.45)
	tm.disable_fog = true
	trail.material_override = tm
	_liner.add_child(trail)
	add_child(_liner)

# ------------------------------------------------------------ the approach to the ship (2026-11-15, rated 2-5/10: "only clouds")
# Alien scout saucers drift at different depths and heights, and a few lamp-lit spires stand in the cloud sea: landmarks that give the clouds a scale and
# say where the mother ship is. Decoration only, nothing near the plane (z < -40).
func _build_patrol() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5511
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.2, 0.2, 0.3)
	hull.metallic = 0.4
	hull.roughness = 0.5
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.3, 0.9, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.3, 0.9, 1.0)
	glow.emission_energy_multiplier = 2.0
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color(1.0, 0.3, 0.6)
	pink.emission_enabled = true
	pink.emission = Color(1.0, 0.3, 0.6)
	pink.emission_energy_multiplier = 2.0
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.4, 0.42, 0.5)
	for m in [hull, glow, pink, steel]:      # the fog is thick in the cloud sea: landmarks keep their colour
		m.disable_fog = true
	for i in 9:      # scouts
		var x := 3300.0 + i * 220.0 + rng.randf_range(-40.0, 40.0)
		var sc := Node3D.new()
		var disc := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		disc.mesh = sm
		disc.scale = Vector3(7.0, 1.3, 7.0)
		disc.material_override = hull
		sc.add_child(disc)
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 1.0
		dm.height = 2.0
		dome.mesh = dm
		dome.scale = Vector3(2.6, 1.6, 2.6)
		dome.position.y = 1.0
		dome.material_override = glow
		sc.add_child(dome)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 6.0
		tm.outer_radius = 6.6
		ring.mesh = tm
		ring.scale = Vector3(1.0, 0.5, 1.0)
		ring.material_override = pink if i % 2 == 0 else glow
		sc.add_child(ring)
		var base := Vector3(x, FlightRoute.cruise_y(x) + rng.randf_range(-6.0, 26.0), -rng.randf_range(40.0, 100.0))
		sc.position = base
		sc.scale = Vector3.ONE * rng.randf_range(1.3, 2.2)
		add_child(sc)
		_patrol.append(sc)
		_patrol_base.append(base)
	# (2026-11-26: the 120 m spires stood in the cloud sea like factory chimneys) - alien navigation buoys: a dark spindle hovering over the sea,
	# glowing rings round its waist, a pink beacon on top and a faint beam down into the clouds, in a line that leads on to the mother ship
	var beam := StandardMaterial3D.new()
	beam.albedo_color = Color(1.0, 0.45, 0.75, 0.16)
	beam.emission_enabled = true
	beam.emission = Color(1.0, 0.45, 0.75)
	beam.emission_energy_multiplier = 0.8
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.disable_fog = true
	for i in 6:
		var x := 3500.0 + i * 280.0 + rng.randf_range(-50.0, 50.0)
		var buoy := Node3D.new()
		buoy.position = Vector3(x, FlightRoute.CLOUD_DECK_Y + 34.0 + rng.randf_range(-4.0, 8.0), -rng.randf_range(170.0, 250.0))
		add_child(buoy)
		for half in [-1.0, 1.0]:      # the spindle: two cones tip to tip
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.2 if half > 0.0 else 3.2
			cm.bottom_radius = 3.2 if half > 0.0 else 0.2
			cm.height = 11.0 if half > 0.0 else 7.0
			cm.radial_segments = 8
			cone.mesh = cm
			cone.material_override = hull
			cone.position.y = half * (5.5 if half > 0.0 else 3.5)
			buoy.add_child(cone)
		for r in 2:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 4.2 + r * 1.6
			tm.outer_radius = 4.6 + r * 1.6
			ring.mesh = tm
			ring.material_override = glow if r == 0 else pink
			ring.position.y = 0.4 - r * 0.9
			ring.rotation_degrees.x = 8.0 - r * 14.0
			buoy.add_child(ring)
		var lamp := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 1.4
		lm.height = 2.8
		lamp.mesh = lm
		lamp.material_override = pink
		lamp.position.y = 11.8
		buoy.add_child(lamp)
		var col := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 1.2
		bm.bottom_radius = 5.0
		bm.height = 40.0
		col.mesh = bm
		col.material_override = beam
		col.position.y = -7.0 - 20.0
		buoy.add_child(col)
		_patrol.append(buoy)
		_patrol_base.append(buoy.position)

func _patrol_tick(cam: Vector3, clock: float) -> void:
	for i in _patrol.size():
		var b := _patrol_base[i]
		_patrol[i].visible = absf(b.x - cam.x) < 900.0
		_patrol[i].position = b + Vector3(sin(clock * 0.15 + i) * 14.0, sin(clock * 0.4 + i * 1.3) * 2.0, 0.0)
		_patrol[i].rotation.y = clock * 0.5 + i
