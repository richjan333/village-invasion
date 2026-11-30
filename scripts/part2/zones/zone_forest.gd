class_name ZoneForest
extends RefCounted
# Night forest. All scenery stays outside the open z=0 travel lane.
const Foreground = preload("res://scripts/part2/zones/forest_foreground.gd")
const Details = preload("res://scripts/part2/zones/forest_details.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	preload("res://scripts/part2/zones/route_details.gd").forest(k)
	k.ground(x0, x1, Color("182924"), -36.0, 12.0, Dressing.AMP_W).visible = false   # nature_dressing.gd paints the floor
	Dressing.forest(k, x0, x1)
	# The pale dirt track and its two wheel ruts guide the eye through the darkness: painted into the terrain (Dressing.FOREST_PATH).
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
				if row <= 1 and x > CrowClearing.X0 + 1.0 and x < CrowClearing.X1 - 2.0:      # Vraní paseka is a clearing: dead trees instead (CrowClearing)
					continue
				var model: String = ["pine", "pine2"][(i + row + chunk) % 2]      # conifers only; the oaks are gone
				var tree := t.prop(model, Vector3(x, 0, z), rng.randf_range(2.1, 3.1), rng.randf_range(0, 360), false, false)
				if tree:
					tree.scale.x *= rng.randf_range(0.8, 1.25)
				# Visible warm bark in the midground separates trunks from blue fog.
				if row == 0:
					t.cyl(Vector3(x, 4.2, z + 0.25), 0.18 + (i % 3) * 0.07, 8.4, Color("70685a"), false)      # taller trunks (playtest 2026-11-09)
			for i in range(4):
				t.prop("bush_round", Vector3(x0 + chunk * 30 + i * 8, 0, -4.4 - row * 7), 0.65, i * 71, false, false)
		Art.merge_static(trees, [])
		for mesh in trees.find_children("Merged", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON      # the moon throws the trunks' shadows across the track (the 55 m cascade range culls the far chunks)
			(mesh as MeshInstance3D).visibility_range_end = 95.0      # the 30 m tree chunks beyond the fog are culled: the heavy conifer meshes cost FPS at the forest start
			(mesh as MeshInstance3D).visibility_range_end_margin = 10.0
	Details.build(k)
	Foreground.build(k, x0, x1)
	CrowClearing.build(k)      # „Vraní paseka“: the haunted clearing (storm, crows, the old lodge)
	preload("res://scripts/part2/zones/forest_depth.gd").build(k, x0, x1)

static func encounters() -> Array:
	return [
		{"x": 1578.0, "waves": [[["burrower", 2, "R"], ["runner", 3, "both"]]], "label": "Kořeny se nehýbou. Tohle nejsou kořeny."},
		{"x": 1610.0, "waves": [[["burrower", 2, "both"], ["runner", 2, "R"]]], "label": "Něco ryje pod cestou!"},      # 3 → 2 burrowers: four fights in 110 m with Vraní paseka
		{"x": 1688.0, "waves": [[["burrower", 2, "both"], ["runner", 3, "R"], ["heavy", 1, "R"]]], "label": "Za přístřeškem už je družstvo. Ještě tenhle kus!"},
		# Vraní paseka (CrowClearing): they come out of the fog and the ground by the old lodge (kept last: forest_jzd_test reads index 2 as the hunter's fight)
		{"x": 1645.0, "waves": [[["burrower", 2, "both"], ["runner", 2, "both"]], [["runner", 3, "both"]]], "label": "Z mlhy u hájovny něco leze."},
	]

static func evidence() -> Dictionary:
	return {}
