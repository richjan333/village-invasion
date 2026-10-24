class_name ZoneForest
extends RefCounted
# Night forest. All scenery stays outside the open z=0 travel lane.
const Foreground = preload("res://scripts/part2/zones/forest_foreground.gd")
const Details = preload("res://scripts/part2/zones/forest_details.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	preload("res://scripts/part2/zones/route_details.gd").forest(k)
	k.ground(x0, x1, Color("182924"), -36.0, 12.0).visible = false   # nature_dressing.gd paints the floor
	Dressing.forest(k, x0, x1)
	# A pale dirt ribbon and two wheel ruts guide the eye through the darkness.
	k.box(Vector3(1638, 0.015, -0.6), Vector3(180, 0.05, 5.4), Color("8a8070"))
	for z in [-1.85, 0.8]:
		k.box(Vector3(1638, 0.048, z), Vector3(180, 0.018, 0.24), Color("4b4945"))
	for chunk in range(6):
		var trees := Node3D.new()
		trees.name = "ForestLayer%d" % chunk
		k.root.add_child(trees)
		var t := Part2Kit.new(trees)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1989 + chunk
		for row in range(3):
			for i in range(8 if row == 0 else 6):
				var x := x0 + chunk * 30.0 + i * (3.8 if row == 0 else 5.0) + rng.randf_range(-1.3, 1.3)
				var z := -7.0 - row * 7.0 + rng.randf_range(-2.0, 2.0)
				# Opening for Hajny and the shelter; distant treeline stays intact.
				if row == 0 and (absf(x - 1668) < 10 or absf(x - 1708) < 7):
					continue
				var model: String = ["pine", "pine2"][(i + row + chunk) % 2]      # conifers only; the oaks are gone
				var tree := t.prop(model, Vector3(x, 0, z), rng.randf_range(2.1, 3.1), rng.randf_range(0, 360), false, false)
				if tree:
					tree.scale.x *= rng.randf_range(0.8, 1.25)
				# Visible warm bark in the midground separates trunks from blue fog.
				if row == 0:
					t.cyl(Vector3(x, 2.1, z + 0.25), 0.18 + (i % 3) * 0.07, 4.2, Color("70685a"), false)
			for i in range(4):
				t.prop("bush_round", Vector3(x0 + chunk * 30 + i * 8, 0, -4.4 - row * 7), 0.65, i * 71, false, false)
		Art.merge_static(trees, [])
		for mesh in trees.find_children("Merged", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mesh as MeshInstance3D).visibility_range_end = 95.0      # the 30 m tree chunks beyond the fog are culled: the heavy conifer meshes cost FPS at the forest start
			(mesh as MeshInstance3D).visibility_range_end_margin = 10.0
	Details.build(k)
	Foreground.build(k, x0, x1)
	preload("res://scripts/part2/zones/forest_depth.gd").build(k, x0, x1)

static func encounters() -> Array:
	return [
		{"x": 1578.0, "waves": [[["burrower", 2, "R"], ["runner", 3, "both"]]], "label": "Kořeny se nehýbou. Tohle nejsou kořeny."},
		{"x": 1610.0, "waves": [[["burrower", 3, "both"], ["runner", 2, "R"]]], "label": "Něco ryje pod cestou!"},
		{"x": 1688.0, "waves": [[["burrower", 2, "both"], ["runner", 3, "R"], ["heavy", 1, "R"]]], "label": "Za přístřeškem už je družstvo. Ještě tenhle kus!"},
	]

static func evidence() -> Dictionary:
	return {"id": "d4", "x": 1668.0, "y": 0.0, "prop": "Fotka lesníka",
		"text": "D4 – Fotka. Kruhový stroj, světelný kužel, krávy stoupají.",
		"line": "Talíř. S kuželem. A krávy v něm.",
		"next": "Za lesem je JZD Rudý Říjen. Odtud šla poslední zpráva."}
