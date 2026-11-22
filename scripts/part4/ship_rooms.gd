class_name ShipRooms
# Gives the ship's rooms a face of their own (2026-11-22, Codex's review: the ship read as one long corridor of the same panels):
# a coloured light wash per room (matching ShipDensity.ROOM_TONE) and a few "exhibits" the aliens took from the village,
# each with a readable museum label. Built at the end of Part4Build.build; decorative only (no collision), along the back wall
# (z -3.6 .. -4.8) so the lane stays free.

const WASH := {"A": Color(0.55, 0.72, 1.0), "LAB": Color(0.45, 1.0, 0.72), "B": Color(0.78, 0.62, 1.0),
	"TOWER": Color(1.0, 0.45, 0.35), "HALL": Color(1.0, 0.8, 0.5), "C": Color(1.0, 0.62, 0.32)}
const WASH_STEP := 16.0

# [model, route x, z, yaw, width it is fitted to, label]
const EXHIBITS := [
	["car_pink", 5134.0, -4.0, 0.0, 3.6, "EXPONÁT 1: POZEMSKÉ VOZIDLO\nrychlost: pomalá · hluk: velký"],
	["phonebooth", 5244.0, -4.3, 0.0, 1.2, "EXPONÁT 2: KABINA PRO MLUVENÍ DO ZDI\nfunkce: neznámá"],
	["trash_bin", 5248.0, -4.0, 0.4, 0.7, ""],
	["haystack", 5492.0, -4.2, 0.0, 3.0, "KRMIVO PRO VZORKY\n(vzorky ho nejedí, když se na ně díváme)"],
	["lamp", 5658.0, -4.4, 0.0, 0.9, "EXPONÁT 3: POZEMSKÉ SLUNCE, MALÉ\nvypínač nenalezen"],
]

static func build(k: Part2Kit) -> void:
	var root := Node3D.new()
	root.name = "ShipRooms"
	k.root.add_child(root)
	for r in ShipDensity.ROOMS:
		_wash(root, float(r[0]), float(r[1]), float(r[2]), String(r[3]))
	for e in EXHIBITS:
		_exhibit(root, e)

static func _wash(parent: Node3D, x0: float, x1: float, h: float, tag: String) -> void:
	var col: Color = WASH.get(tag, Color.WHITE)
	var x := x0 + WASH_STEP * 0.5
	while x < x1:
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 3.0
		l.omni_range = 17.0
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		l.light_specular = 0.2
		l.position = Vector3(x, h - 3.0, -3.2)
		parent.add_child(l)
		x += WASH_STEP

static func _exhibit(parent: Node3D, e: Array) -> void:
	var m := FlightScenery._fit_model(String(e[0]), float(e[4]))      # scaled to the width, centred on its origin
	if m == null:
		return
	m.position.y += _half_height(m)      # stands on the floor
	var x := float(e[1])      # the ship kit works in its own x (like ShipDensity)
	var holder := Node3D.new()
	holder.position = Vector3(x, 0.0, float(e[2]))
	holder.rotation.y = float(e[3])
	parent.add_child(holder)
	holder.add_child(m)
	if String(e[5]) == "":
		return
	# a low plinth ring and a museum label above it
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = float(e[4]) * 0.62
	cyl.bottom_radius = float(e[4]) * 0.66
	cyl.height = 0.06
	ring.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.9, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.9, 0.85)
	mat.emission_energy_multiplier = 0.35
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(x, 0.03, float(e[2]))
	parent.add_child(ring)
	var lbl := Label3D.new()
	lbl.text = String(e[5])
	lbl.font_size = 72
	lbl.pixel_size = 0.005
	lbl.outline_size = 18
	lbl.modulate = Color(0.85, 1.0, 0.95)
	lbl.outline_modulate = Color(0.02, 0.06, 0.08)
	lbl.shaded = false
	lbl.position = Vector3(x, 2.7, float(e[2]) + 1.4)      # in front of the wall pipes and pillars
	parent.add_child(lbl)

static func _half_height(n: Node3D) -> float:
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	var lo := INF
	var hi := -INF
	for mi: MeshInstance3D in meshes:
		var b := mi.get_aabb()
		var t := Transform3D.IDENTITY if mi == n else mi.transform
		var p := mi.get_parent()
		while mi != n and p != n and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		b = t * b
		lo = minf(lo, b.position.y)
		hi = maxf(hi, b.end.y)
	return (hi - lo) * 0.5 * n.scale.y if hi > lo else 0.0
