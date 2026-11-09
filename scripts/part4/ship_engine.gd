class_name ShipEngine
extends Node3D
# The engine room of the mother ship (2026-11-09): the stretch of corridor C between the cow hall and the bridge that the ship gained when part 4 was
# made longer. Behind the lane stand the working machines of the drive: a tall energy core whose rings pulse in a wave, pistons that pump, flywheels
# that turn, steam from the pipe joints, signs of the crew's bureaucracy. Decoration only: nothing in the lane (|z| < 2.7), no colliders (the cover
# crates come from Part4Build._corridor, the corridor dressing from ShipDetails / ShipDensity). This node also animates the machines.

const X0 := Part4Build.ENG_X0
const X1 := Part4Build.ENG_X1
const METAL := Color("4b5666")
const METAL_DARK := Color("2a313d")
const CORE_Z := -4.7

var _t := 0.0
var _rings: Array[Dictionary] = []      # {mat, y}: the pulse runs up the core
var _pistons: Array[Dictionary] = []    # {node, y0, amp, rate, phase}
var _wheels: Array[Dictionary] = []     # {node, rate}
var _core_spin: Node3D

static func build(k: Part2Kit) -> void:
	var eng := ShipEngine.new()
	eng.name = "ShipEngine"
	k.root.add_child(eng)
	eng._build(k, Part2Kit.new(eng))

func _build(k: Part2Kit, ek: Part2Kit) -> void:
	var mid := (X0 + X1) * 0.5
	_core(k, ek, mid)
	# pistons and flywheels on both sides of the core
	for i in 4:
		var side := -1.0 if i < 2 else 1.0
		var px := mid + side * (17.0 + (i % 2) * 14.0)
		_piston(ek, px, i)
	_pipes(ek, k)
	_signs(k)
	_nook(ek)
	# the light of the machines: the core's teal glow, orange work lamps along the room
	k.light(Vector3(mid, 6.0, 0.6), Part4Build.TEAL, 2.2, 22.0)
	var x := X0 + 8.0
	var i := 0
	while x < X1:
		Part4Build._light(k, x, 8.4, Color("ffb27a") if i % 2 == 0 else Color("bfe9ff"), 0.9, 14.0)
		x += 20.0
		i += 1

func _glow_mat(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()      # its own material: the pulse changes it every frame
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

func _core(k: Part2Kit, ek: Part2Kit, cx: float) -> void:
	# base plate and head
	ek.cyl(Vector3(cx, 0.45, CORE_Z), 3.3, 0.9, METAL_DARK, false)
	ek.cyl(Vector3(cx, 10.2, CORE_Z), 2.7, 0.9, METAL_DARK, false)
	ek.cyl(Vector3(cx, 0.95, CORE_Z), 2.5, 0.2, Part4Build.AMBER, false, Part4Build.AMBER, 1.2)
	# the shell: dark ribs round a glowing glass column
	var glass := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 1.45
	gm.bottom_radius = 1.45
	gm.height = 9.2
	gm.radial_segments = 20
	glass.mesh = gm
	var gmat := _glow_mat(Color(0.2, 0.9, 0.95, 0.55), 0.9)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.material_override = gmat
	glass.position = Vector3(cx, 5.5, CORE_Z)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	for a in 8:
		var ang := a * TAU / 8.0
		ek.box(Vector3(cx + cos(ang) * 1.85, 5.5, CORE_Z + sin(ang) * 1.85), Vector3(0.28, 9.4, 0.28), METAL)
	# an inner twisted rod that turns slowly
	_core_spin = Node3D.new()
	_core_spin.position = Vector3(cx, 5.5, CORE_Z)
	add_child(_core_spin)
	var sk := Part2Kit.new(_core_spin)
	for a in 3:
		var ang := a * TAU / 3.0
		sk.box(Vector3(cos(ang) * 0.7, 0.0, sin(ang) * 0.7), Vector3(0.22, 8.6, 0.22), Color("a8fff6"), Color("a8fff6"), 2.2)
	# pulsing rings
	for r in 6:
		var y := 1.8 + r * 1.6
		var ring := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 2.05
		rm.bottom_radius = 2.05
		rm.height = 0.34
		rm.radial_segments = 24
		ring.mesh = rm
		var mat := _glow_mat(Part4Build.TEAL, 1.0)
		ring.material_override = mat
		ring.position = Vector3(cx, y, CORE_Z)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append({"mat": mat, "y": y})
	# cables from the head up into the dark, a warning plate
	for a in 4:
		ek.cyl(Vector3(cx - 1.2 + a * 0.8, 10.9, CORE_Z - 0.4), 0.13, 1.4, Color("1c2028"), false)
	AlienScript.apply(k.label("ZZR-1", Vector3(cx, 1.5, CORE_Z + 2.0), 52, 0.0045, Part4Build.AMBER))

# A pumping piston in its housing with a flywheel beside it.
func _piston(ek: Part2Kit, px: float, i: int) -> void:
	ek.cyl(Vector3(px, 3.4, -4.6), 0.95, 6.4, METAL, false)
	ek.cyl(Vector3(px, 6.7, -4.6), 1.1, 0.4, METAL_DARK, false)
	ek.box(Vector3(px, 0.4, -4.6), Vector3(3.0, 0.8, 2.6), METAL_DARK)
	var rod := Node3D.new()
	rod.position = Vector3(px, 7.6, -4.6)
	add_child(rod)
	var rk := Part2Kit.new(rod)
	rk.cyl(Vector3(0, 0.0, 0.0), 0.34, 3.4, Color("c9d0da"), false, Color.BLACK, 0.0, true)
	rk.box(Vector3(0, 1.8, 0), Vector3(1.8, 0.5, 1.2), Part4Build.DARK)
	_pistons.append({"node": rod, "y0": 7.6, "amp": 1.3, "rate": 1.6 + 0.35 * i, "phase": i * 1.7})
	# flywheel: a disc facing the camera with spokes and a hub light
	var wheel := Node3D.new()
	wheel.position = Vector3(px + 2.6, 2.6, -3.9)
	add_child(wheel)
	var wk := Part2Kit.new(wheel)
	var disc := wk.cyl(Vector3.ZERO, 1.7, 0.4, METAL, false)
	disc.rotation_degrees.x = 90.0
	for s in 4:
		var spoke := wk.box(Vector3.ZERO, Vector3(3.2, 0.2, 0.48), Part4Build.AMBER if s == 0 else METAL_DARK)
		spoke.rotation_degrees.z = s * 45.0
	wk.cyl(Vector3(0, 0, 0.3), 0.3, 0.3, Part4Build.MAGENTA, false, Part4Build.MAGENTA, 1.6).rotation_degrees.x = 90.0
	_wheels.append({"node": wheel, "rate": (0.9 + 0.2 * i) * (1.0 if i % 2 == 0 else -1.0)})

func _pipes(ek: Part2Kit, k: Part2Kit) -> void:
	var len := X1 - X0
	var mid := (X0 + X1) * 0.5
	# two long horizontal mains with collars, a third low one
	for p in [[8.4, 0.42], [7.1, 0.3]]:
		ek.cyl(Vector3(mid, float(p[0]), -5.0), float(p[1]), len, Color("5d6878"))
	var x := X0 + 4.0
	while x < X1:
		ek.cyl(Vector3(x, 8.4, -5.0), 0.5, 0.35, Part4Build.AMBER, true, Part4Build.AMBER, 0.6)
		ek.box(Vector3(x, 7.8, -5.0), Vector3(0.2, 1.4, 0.3), METAL_DARK)
		x += 12.0
	# steam from the joints between the machines
	var plumes := RouteLife.ensure(k.root)
	var px := X0 + 9.0
	while px < X1 - 4.0:
		plumes.plume(Vector3(px, 6.6, -4.2), "steam", 0.9)
		px += 23.0

func _signs(k: Part2Kit) -> void:
	Part4Build._sign(k, X0 + 12.0, 7.6, "ZZR-1 POHON", "NEOTVÍRAT ZA CHODU")
	Part4Build._sign(k, (X0 + X1) * 0.5 + 24.0, 7.6, "ODEČET: LHOTA", "SPOTŘEBA OBCE: ZA 3 MĚSÍCE")
	Part4Build._sign(k, X1 - 10.0, 7.6, "ÚDRŽBA", "POSLEDNÍ KONTROLA: NIKDY")

# A crew corner at the far end: a vending machine that sells only hay, a stool and a mug.
func _nook(ek: Part2Kit) -> void:
	var nx := X1 - 4.0
	ek.box(Vector3(nx, 1.2, -4.4), Vector3(1.5, 2.4, 1.0), Color("6a4a8a"))
	ek.box(Vector3(nx, 1.5, -3.86), Vector3(1.1, 1.3, 0.06), Color("0c1a22"), Part4Build.AMBER, 0.6)
	AlienScript.apply(ek.label("AUTOMAT\nJEN SENO", Vector3(nx, 1.5, -3.8), 30, 0.0028, Part4Build.AMBER, Color("0c1a22")))
	ek.cyl(Vector3(nx - 2.0, 0.28, -4.2), 0.32, 0.56, Color("7b8594"), false)
	ek.cyl(Vector3(nx - 2.0, 0.62, -4.2), 0.1, 0.16, Color("e4eef4"), false)

func _process(delta: float) -> void:
	_t += delta
	if _core_spin:
		_core_spin.rotation.y += delta * 0.9
	for r in _rings:
		var wave := sin(_t * 2.4 - float(r.y) * 0.7) * 0.5 + 0.5
		(r.mat as StandardMaterial3D).emission_energy_multiplier = 0.3 + wave * 2.6
	for p in _pistons:
		(p.node as Node3D).position.y = float(p.y0) + sin(_t * float(p.rate) + float(p.phase)) * float(p.amp)
	for w in _wheels:
		(w.node as Node3D).rotation.z += delta * float(w.rate)
