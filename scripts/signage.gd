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
	"Za socialismus a mír", "Brigáda 2000", "Aktivní člen SSM",
	"Věrni učení Marxe-Lenina", "Svoboda-Rovnost-Bratství"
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

			# Choose sign type based on house model and zone
			var sign_text: String = ""
			var sign_y: float = 3.2
			var sign_color: Color = Color(1, 1, 1)
			var sign_bg: Color = Color(0.95, 0.94, 0.9)

			if model == "shop_a":
				sign_text = SHOP_SIGNS[int(hx * 3.7) % SHOP_SIGNS.size()]
				sign_color = Color(0.16, 0.0, 0.14)
				sign_bg = Color(1.0, 0.95, 0.85)
				sign_y = 3.4
			elif model in ["house_a", "house_b", "house_c"]:
				# Residential building signs
				sign_text = SLOGANS[int(hx * 2.3) % SLOGANS.size()]
				sign_color = Color(0.85, 0.1, 0.1)
				sign_bg = Color(0.95, 0.9, 0.85)
				sign_y = 3.6
			elif "panel" in model or "panelak" in model:
				# Panel blocks - propaganda
				sign_text = SLOGANS[int(hx * 1.7) % SLOGANS.size()] if rng.randf() < 0.6 else "PIONÝR"
				sign_color = Color(0.95, 0.95, 0.95)
				sign_bg = Color(0.2, 0.3, 0.65)
				sign_y = 4.0
			else:
				# Generic building
				sign_text = SHOP_SIGNS[int(hx * 2.9) % SHOP_SIGNS.size()] if rng.randf() < 0.5 else WARNING_SIGNS[int(hx * 3.1) % WARNING_SIGNS.size()]
				sign_color = Color(0.1, 0.1, 0.1)
				sign_bg = Color(0.9, 0.85, 0.75)
				sign_y = 3.3

			# Create label on facade
			if sign_text != "":
				_add_facade_sign(level, facade_x + 0.2 * sgn, sign_y, zf, sign_text, sign_color, sign_bg)

		# Warning sign on house
		if rng.randf() < 0.3:
			var sgn: float = -1.0 if mir else 1.0
			var zf: float = -1.5 - level._sb(hx) + 0.03
			var warning: String = WARNING_SIGNS[int(hx * 5.3 + 3) % WARNING_SIGNS.size()]
			_add_facade_sign(level, hx + sgn * 1.8, 2.5, zf, warning, Color(0.85, 0.1, 0.1), Color(1, 1, 0.9))

	# Add bus stop signs (if they exist and need decoration)
	# The main bus stop is at x=77.5, add route signs
	for route in [BUS_ROUTES[0], BUS_ROUTES[int(level.bus_stop_x * 0.3) % BUS_ROUTES.size()]]:
		_add_sign_on_post(level, level.bus_stop_x - 1.4, 1.2, -0.9, route, Color(0.2, 0.2, 0.2), Color(0.95, 0.9, 0.5))
		_add_sign_on_post(level, level.bus_stop_x + 1.4, 1.2, -0.9, route, Color(0.2, 0.2, 0.2), Color(0.95, 0.9, 0.5))

	# Pole-mounted signs in the square and near shops
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 42
	var pole_locations := [
		{x = 120.0, name = "Zákaz parkování"},
		{x = 240.0, name = "Zákaz stání"},
		{x = 160.0 + Level.EX, name = "Orientace"},
		{x = 230.0 + Level.EX + Level.ES, name = "STARÁ OBEC"},
		{x = 250.0 + Level.EX + Level.ES, name = "Zákaz kouření"},
		{x = 310.0 + Level.EX + Level.ES, name = "TUZEX"},
		{x = 370.0 + Level.EX + Level.ES, name = "Brigáda 2000"},
	]
	for pole in pole_locations:
		if rng2.randf() < 0.7:
			_add_sign_on_post(level, pole.x, 1.5, -0.7, pole.name, Color(0.1, 0.1, 0.1), Color(0.95, 0.94, 0.9))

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
