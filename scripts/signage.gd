class_name Signage
# 1984 ČSSR signage: shop signs, propaganda, warnings, bus numbers, etc.
# Deterministic placement on houses, posts, fences and bus stops.

const ENABLED := true

# Shop and public building signs: text labels for facades
const SHOP_SIGNS := [
	"MASO", "ZELENINA", "POTRAVINY", "SPOŘITELNA",
	"NÁRODNÍ VÝBOR", "PIONÝR", "DRUŽSTVO", "ELEKTRIKA",
	"HOKEJ", "TĚLOVÝCHOVA"
]

# Warning and info signs (short slogans)
const WARNING_SIGNS := [
	"Vstup jen pro zaměstnance", "Pozor, zlý pes",
	"Zákaz parkování", "Zákaz kouření",
	"Prádlo nesušit na balkonech!", "Pozor, vetřelci!"
]

# Propaganda: slogans on banners and walls
const SLOGANS := [
	"Za socialismus a mír", "Pracujeme pro mír", "Plán splníme!",
	"Věrni učení Marxe-Lenina", "Přátelství se SSSR"
]

# Bus line numbers (2-digit Czech bus routes)
const BUS_ROUTES := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "11", "12", "13", "14", "15"]

static func attach(level: Node3D) -> void:
	if not ENABLED:
		return

	# Create signage for each house, density by zone
	for house in level._houses:
		var model: String = house[0]
		var hx: float = house[1]
		var label: String = house[2] if len(house) > 2 else ""
		var mir: bool = house[3] if len(house) > 3 else false

		var zone_idx: int = level.zone_at(hx)
		var zone_name: String = level.ZONES[zone_idx]["name"]

		if Level.FAMILY.has(model):
			continue      # family houses stay clean
		# Skip intro house and very far locations
		if hx < 0.0 or hx > 440.0 + Level.EX + Level.ES:
			continue

		# Density: 0.8 in urban areas (sídliště, náměstí), 0.5 in housing, 0.3 in villas
		var density: float = 0.5
		if zone_name in ["SÍDLIŠTĚ", "STARÁ OBEC", "SÍDLIŠTĚ II", "TUZEX A HASIČI"]:
			density = 0.8
		elif zone_name in ["RODINNÉ DOMKY"]:
			density = 0.0      # the family-house streets stay clean like the reference picture
		else:  # villas
			density = 0.0

		var rng := RandomNumberGenerator.new()
		rng.seed = int(hx * 13.0 + 7)  # deterministic seed per house

		# Sign on house facade
		if rng.randf() < density:
			var sgn: float = -1.0 if mir else 1.0
			var zf: float = -1.5 - level._sb(hx) + 0.03
			var house_info: Array = level.HOUSE_INFO.get(model, [6.0, 2.1]) if level.HOUSE_INFO.has(model) else [6.0, 2.1]
			var facade_x: float = hx + house_info[1] * sgn if len(house_info) > 1 else hx

			# Only what is logical on a facade: a shop's own name (once), a red slogan banner on a panel block. Family houses, the post office, the chapel,
			# the fire station ... carry their own signs from the level generator (POŠTA, HASIČI, KINO ...), warnings do not belong on walls.
			if model == "shop_a" and label == "":
				_add_facade_sign(level, facade_x + 0.2 * sgn, 3.4, zf, SHOP_SIGNS[int(hx * 3.7) % SHOP_SIGNS.size()], Color(0.16, 0.0, 0.14), Color(1.0, 0.95, 0.85))
			elif "panelak" in model and rng.randf() < 0.6:
				# across the window bays, between the ground floor and the first floor (the balconies stick out at the other end)
				_add_banner(level, hx - 2.0, 3.3, zf + 0.05, SLOGANS[int(hx * 1.7) % SLOGANS.size()])

	# Add bus stop signs (if they exist and need decoration)
	# The main bus stop is at x=77.5, add route signs
	# one route plate on each post of the shelter (the shelter stands on the pavement, Level.BUS_STOP_Z)
	var routes := [BUS_ROUTES[0], BUS_ROUTES[int(level.bus_stop_x * 0.3) % BUS_ROUTES.size()]]
	for i in 2:
		_add_sign_on_post(level, level.bus_stop_x + (-1.3 if i == 0 else 1.3), 1.95, Level.BUS_STOP_Z + 0.07, routes[i], Color(0.2, 0.2, 0.2), Color(0.95, 0.9, 0.5))

	# Pole-mounted signs in the square and near shops
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 42
	rng2.randf()      # two draws for the old "Zákaz parkování" / "Zákaz stání" posts in the family-house street (removed, the street stays clean)
	rng2.randf()
	var pole_locations := [
		{x = 225.0 + Level.EX + Level.ES, name = "STARÁ OBEC"},
	]
	for pole in pole_locations:
		if rng2.randf() < 0.7:
			_add_sign_on_post(level, pole.x, 2.3, -0.7, pole.name, Color(0.1, 0.1, 0.1), Color(0.95, 0.94, 0.9))

# Add a painted sign/label on a building facade
static func _add_facade_sign(level: Node3D, x: float, y: float, z: float, text: String, fg: Color, bg: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = Vector3(x, y, z)
	label.font_size = 80
	label.pixel_size = 0.0035
	label.modulate = fg
	label.outline_modulate = bg
	label.outline_size = 8
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(label)
	level._street_signs.append([label, null])

# A red cloth banner with a white slogan, hung on a panel block.
static func _add_banner(level: Node3D, x: float, y: float, z: float, text: String) -> void:
	var width := clampf(0.36 * text.length() * 0.6 + 0.6, 2.6, 7.0)
	var cloth := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(width, 0.8)
	cloth.mesh = q
	cloth.material_override = Art.toon(Color(0.78, 0.1, 0.13), Color.BLACK, 0.0, false)
	cloth.position = Vector3(x, y, z)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(cloth)
	var label := Label3D.new()
	label.text = text
	label.position = Vector3(x, y, z + 0.02)
	label.font_size = 64
	label.pixel_size = 0.0042
	label.modulate = Color(0.98, 0.96, 0.9)
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(label)
	level._street_signs.append([label, cloth])

# Add a sign mounted on a pole or post
static func _add_sign_on_post(level: Node3D, x: float, y: float, z: float, text: String, fg: Color, bg: Color) -> void:
	# Small enamel-style sign
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.4, 0.03)
	mi.mesh = bm
	mi.material_override = Art.toon(bg, Color.BLACK, 0.0, false)
	mi.position = Vector3(x, y, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(mi)

	# Text on sign
	var label := Label3D.new()
	label.text = text
	label.position = Vector3(x, y, z + 0.025)
	label.font_size = 60
	label.pixel_size = 0.0032
	label.modulate = fg
	label.outline_modulate = bg.darkened(0.3)
	label.outline_size = 6
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(label)
	level._street_signs.append([label, mi])
