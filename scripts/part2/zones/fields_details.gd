extends RefCounted
const Scenery = preload("res://scripts/part2/zones/fields_scenery.gd")

static func build(k: Part2Kit, clue_x: float, junction: float, motion: Node3D) -> void:
	_clue(k, clue_x)
	_trailer_and_fanda(k, clue_x)
	_beam(k, clue_x, motion)
	_sign(k, junction)

static func _clue(k: Part2Kit, x: float) -> void:
	var ck := Scenery._chunk(k, "D3_Spaleny_kruh")
	# A real 8 m disc in the stubble; a pale ash edge separates it from soil.
	ck.cyl(Vector3(x, 0.155, -4.4), 4.1, 0.045, Color("a18f6c"), false)
	ck.cyl(Vector3(x, 0.185, -4.4), 3.95, 0.045, Color("302d31"), false)
	ck.cyl(Vector3(x + 0.15, 0.215, -4.4), 3.35, 0.025, Color("403833"), false)
	# Paired, split hoofprints enter from the LEFT and stop at the centre.
	# There is deliberately no continuation on the right or the far verge.
	for i in 11:
		var step := Vector3(x - 7.3 + i * 0.66, 0.25, -2.7 - i * 0.15)
		for foot in [-0.22, 0.22]:
			for cleft in [-0.045, 0.045]:
				var hoof := ck.box(step + Vector3(cleft, 0, foot), Vector3(0.065, 0.018, 0.22), Color("171e1c"))
				hoof.rotation_degrees.y = -14
	# A torn-out fence panel lies in the stubble, well behind the path (it used to hang in the air from a cable that ended in the sky: a levitating fence, Rich 2026-11-09).
	var fence := ck.prop("fence", Vector3(x + 1.0, 0.0, -6.3), 0.9, -12, false, false)
	if fence:
		fence.rotation_degrees = Vector3(-84.0, -12.0, 5.0)      # lying face up
		fence.position.y = 0.14
	Scenery._merge(ck)
	k.label("SPÁLENÝ KRUH", Vector3(x, 0.65, -1.9), 48, 0.004, Color("f1d59a"))

static func _trailer_and_fanda(k: Part2Kit, x: float) -> void:
	var tk := Scenery._chunk(k, "Fanda_a_prevraceny_prives")
	var center := Vector3(x + 7.5, 0, -4.5)
	# Overturned two-wheel farm trailer: tilted red bed, exposed axle, wheels up.
	var tripo_trailer := tk.prop("trailer", center + Vector3(0, 1.25, 0.2), 0.9, 0.0, false, true) if Art.has_tripo("trailer") else null      # assets/tripo/story/trailer.glb rolled over
	if tripo_trailer != null:
		tripo_trailer.rotation_degrees.x = 152.0
	else:
		var bed := tk.box(center + Vector3(0, 1.3, 0), Vector3(4.6, 0.23, 2.0), Color("954b3d"))
		bed.rotation_degrees.x = 24
		for z in [-0.95, 0.95]:
			var side := tk.box(center + Vector3(0, 1.62, z), Vector3(4.6, 0.6, 0.12), Color("b16b43"))
			side.rotation_degrees.x = 24
		for offset in [-1.5, 1.5]:
			var wheel := tk.cyl(center + Vector3(offset, 2.05, 0.2), 0.52, 0.28, Color("303437"), false)
			wheel.rotation_degrees.x = 90
			var hub := tk.cyl(center + Vector3(offset, 2.05, 0.36), 0.18, 0.03, Color("b7a482"), false)
			hub.rotation_degrees.x = 90
		Scenery.line(tk, center + Vector3(-1.5, 2.05, 0.2), center + Vector3(1.5, 2.05, 0.2), 0.17, Color("484d4a"))
		Scenery.line(tk, center + Vector3(-2, 1.2, 0), center + Vector3(-3.6, 0.5, 0), 0.18, Color("77735c"))
	# straw under the high side of the bed, Fanda lies in it (live actor, drunk)
	tk.box(center + Vector3(0.2, 0.05, -1.0), Vector3(3.0, 0.1, 1.2), Color("b59a52"))
	Scenery._merge(tk)
	preload("res://scripts/part2/zones/fanda_drunk.gd").attach(k.root, center + Vector3(-0.8, 0.12, -1.0))

static func _beam(k: Part2Kit, x: float, motion: Node3D) -> void:
	# Background only: no collider, Area3D, target or implied interact button.
	var center := Vector3(x - 0.8, 0, -15)
	var cone := k.cyl(center + Vector3(0, 7, 0), 4.0, 14, Color("78dbbf"), false)
	cone.name = "Dekorativni_paprsek"
	var mesh := cone.mesh as CylinderMesh
	mesh.top_radius = 0.65
	mesh.radial_segments = 24
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.38, 0.92, 0.77, 0.12)
	mat.emission_enabled = true
	mat.emission = Color("83e7cb")
	mat.emission_energy_multiplier = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	cone.material_override = mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motion.beam = cone
	# Small edge-on saucer prevents the beam from ending at an arbitrary point.
	var ufo := Scenery._chunk(k, "Zdroj_paprsku")
	ufo.cyl(center + Vector3(0, 14.2, 0), 3.2, 0.5, Color("525a65"), false)
	var dome := ufo.cyl(center + Vector3(0, 14.8, 0), 1.65, 0.9, Color("6e8790"), false)
	(dome.mesh as CylinderMesh).top_radius = 0.65
	ufo.cyl(center + Vector3(0, 13.9, 0), 1.0, 0.12, Color("a2ead8"), false, Color("80e5cb"), 1.4)
	Scenery._merge(ufo)
	var tractor := k.prop("tractor", center + Vector3(0, 4.2, 0), 1.1, 0, false, false)
	if tractor:
		Art.merge_static(tractor, [])
		motion.tractor = tractor

static func _sign(k: Part2Kit, junction: float) -> void:
	var sk := Scenery._chunk(k, "Rozcestnik")
	sk.cyl(Vector3(junction + 4.6, 1.55, -3.6), 0.11, 3.1, Color("65563f"), false)
	sk.box(Vector3(junction + 4.6, 2.7, -3.55), Vector3(5.4, 0.75, 0.14), Color("d1bd82"))
	sk.box(Vector3(junction + 4.6, 1.8, -3.55), Vector3(3.5, 0.52, 0.14), Color("b5aa7c"))
	Scenery._merge(sk)
	k.label("JZD Rudý říjen →", Vector3(junction + 4.6, 2.7, -3.43), 64, 0.004, Color("343e32"), Color("dbc999"))
	k.label("LES  •  1 km", Vector3(junction + 4.6, 1.8, -3.43), 48, 0.004, Color("343e32"), Color("c9bd91"))
