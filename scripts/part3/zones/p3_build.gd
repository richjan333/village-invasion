class_name P3Build
extends RefCounted
const PowerLines = preload("res://scripts/part2/zones/power_line.gd")
# Shared pieces of the part-3 zones (docs/DESIGN_part3_talir.md): the field road, tree rows, rest huts, covers and telegraph poles.
# Same conventions as the part-2 zones: route x, hero plane z = 0, scenery in negative z, nothing solid in the lane except covers.

const Nature = preload("res://scripts/part2/zones/nature.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")
const ROAD := Color("8f7b5c")
const RUT := Color("5f5142")
const WOOD := Color("65563f")
const ROOF := Color("414e51")

# (The dirt road and its two wheel ruts are painted into the bumpy terrain: Dressing.road_path, see Nature.ground_material.)

# Rows of trees behind the lane, batched per 30 m chunk (like the night forest), with an opening around `gaps`.
# `spread` > 1 thins the rows (trunks further apart along x); `row_step` is the depth between rows; `z_first` where the first row stands;
# `keepouts` are Rect2 (x, z, width, depth) areas with no trunks (the pond).
static func tree_rows(k: Part2Kit, x0: float, x1: float, seed_base: int, models: Array, rows := 3, gaps: Array = [], spread := 1.0, row_step := 6.0, z_first := -6.5, keepouts: Array = []) -> void:
	var chunk := 0
	var x := x0
	while x < x1:
		var holder := Node3D.new()
		holder.name = "P3Trees%d_%d" % [seed_base, chunk]
		k.root.add_child(holder)
		var t := Part2Kit.new(holder)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_base + chunk
		for row in rows:
			var count := int((10 if row == 0 else 8) / spread)
			for i in count:
				var tx := x + i * (3.0 if row == 0 else 3.9) * spread + rng.randf_range(-1.3, 1.3) * spread
				if tx > x1:
					continue
				var skip := false
				for g in gaps:
					if row == 0 and absf(tx - float(g)) < 7.0:
						skip = true
				if skip:
					continue
				var tz := z_first - row * row_step + rng.randf_range(-2.2, 2.2)
				for ko in keepouts:
					if (ko as Rect2).has_point(Vector2(tx, tz)):
						skip = true
				if skip:
					continue
				var model: String = models[(i + row + chunk) % models.size()]
				var tree := t.prop(model, Vector3(tx, Nature.height(tx, tz, Dressing.AMP_W) - 0.05, tz), rng.randf_range(1.9, 2.8) + row * 0.14, rng.randf_range(0, 360), false, false)
				if tree:
					tree.scale.x *= rng.randf_range(0.85, 1.2)
		Art.merge_static(holder, [])
		for mesh in holder.find_children("Merged", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mesh as MeshInstance3D).visibility_range_end = 95.0
			(mesh as MeshInstance3D).visibility_range_end_margin = 10.0
		x += 30.0
		chunk += 1

# A small wooden hut whose door faces the lane (z ≈ -3.1): the rest spots of Part2Checkpoints walk the hero in here.
static func hut(k: Part2Kit, x: float, title: String, lamp := true, phys := false) -> void:      # phys: x is a physical x of the longer forest, not a route x
	k.box(Vector3(x, 1.4, -4.4), Vector3(4.5, 2.8, 2.5), Color("6b5d45"))
	# a gabled roof (ridge along the lane) with eaves, a chimney and a lit window: it used to be a flat slab on a plain box
	var front := k.box(Vector3(x, 3.18, -3.55), Vector3(5.2, 0.16, 1.85), ROOF)
	front.rotation_degrees.x = 17.0
	var back := k.box(Vector3(x, 3.18, -5.25), Vector3(5.2, 0.16, 1.85), ROOF)
	back.rotation_degrees.x = -17.0
	k.box(Vector3(x + 1.5, 3.7, -4.9), Vector3(0.5, 1.1, 0.5), Color("5a4e40"))
	k.box(Vector3(x + 1.5, 1.55, -3.14), Vector3(0.95, 0.75, 0.05), Color("2a2118"))
	k.box(Vector3(x + 1.5, 1.55, -3.11), Vector3(0.8, 0.6, 0.04), Color("f2c978"), Color("e8b25a"), 0.9)
	k.box(Vector3(x + 1.5, 1.55, -3.1), Vector3(0.06, 0.62, 0.05), Color("2a2118"))
	k.box(Vector3(x, 1.1, -3.13), Vector3(1.1, 2.2, 0.04), Color("141a1a"))
	k.box(Vector3(x - 0.55, 1.1, -3.08), Vector3(0.1, 2.2, 0.08), Color("293a3c"))
	# the name on a small enamel plate beside the door (over the door it ran into the checkpoint's ODPOČÍVADLO above the eaves)
	k.box(Vector3(x - 1.3, 1.75, -3.1), Vector3(1.1, 0.36, 0.03), Color("e8e4d8"))
	k.box(Vector3(x - 1.3, 1.75, -3.115), Vector3(1.18, 0.44, 0.02), Color("2f4a3a"))
	k.label(title, Vector3(x - 1.3, 1.75, -3.075), 40, 0.0032, Color("1e2a22"), Color(0, 0, 0, 0))
	if lamp:
		k.box(Vector3(x, 2.35, -3.0), Vector3(0.3, 0.14, 0.2), Color("ffd28a"), Color("ffc46a"), 2.0)
	# board battens, shutters and a sill, a door handle and step, a bench, a rain barrel and a crate: the hut front was a bare wall
	for i in 9:
		k.box(Vector3(x - 2.1 + i * 0.52, 1.4, -3.135), Vector3(0.05, 2.7, 0.02), Color("4c3e2c"))
	k.box(Vector3(x + 1.5, 1.08, -3.07), Vector3(1.15, 0.08, 0.14), Color("8a7a60"))
	for sx in [0.88, 2.12]:
		k.box(Vector3(x + sx, 1.55, -3.1), Vector3(0.34, 0.74, 0.04), Color("3f5a4a"))
	k.box(Vector3(x + 0.38, 1.05, -3.07), Vector3(0.08, 0.08, 0.07), Color("c9a23a"))
	k.box(Vector3(x, 0.05, -2.85), Vector3(1.5, 0.1, 0.5), Color("8a8a80"))
	k.box(Vector3(x + 1.0, 0.42, -2.62), Vector3(1.5, 0.07, 0.38), Color("7a5a3a"))
	for lx in [0.4, 1.6]:
		k.box(Vector3(x + lx, 0.2, -2.62), Vector3(0.08, 0.4, 0.3), Color("5a4630"))
	k.cyl(Vector3(x - 2.0, 0.42, -2.8), 0.34, 0.84, Color("3f5a78"), false)
	k.box(Vector3(x - 2.0, 0.86, -2.8), Vector3(0.74, 0.05, 0.74), Color("2b3a4c"))
	k.prop("crate_small", Vector3(x - 1.1, 0, -2.75), 0.8, 14.0, false, false)
	k.solid(Vector3(x, 1.4, -4.4), Vector3(4.5, 2.8, 2.5))
	FacadeDamage.add(Part2.route_of(x - 2.25) if phys else x - 2.25, Part2.route_of(x + 2.25) if phys else x + 2.25, 0.0, 2.8, -3.15)      # stray bolts leave marks on its front

# Low covers in front of the lane (z = +1.5), registered with Game.covers (world x) like the fields' sandbags.
static func covers(k: Part2Kit, xs: Array, model := "sandbags", phys := false) -> void:
	for x in xs:
		if model == "logs":      # a pile of three logs (the forest has no sandbags)
			var lie := Nature.along_slope(float(x), 1.5, 2.6, Dressing.AMP_W)      # the pile lies along the slope, not level
			for i in 3:
				k.cyl(Vector3(float(x), lie.x + 0.26 + (0.42 if i == 2 else 0.0), 1.3 + (0.42 if i == 1 else 0.0) - (0.0 if i == 2 else 0.0) + (0.21 if i == 2 else 0.0)), 0.26, 2.6, Color("6d5338")).rotation_degrees.z = 90.0 + lie.y
		else:
			var prop := k.prop(model, Vector3(float(x), Nature.height(float(x), 1.5, Dressing.AMP_F), 1.5), 1.0, 0, false)
			if prop:
				Art.merge_static(prop, [])
		k.solid(Vector3(float(x), 0.46, 1.5), Vector3(2.6, 0.92, 0.85))
		var span := Vector2(Part2.world_x(Part2.route_of(float(x) - 1.3) if phys else float(x) - 1.3), Part2.world_x(Part2.route_of(float(x) + 1.3) if phys else float(x) + 1.3))
		if not Game.covers.has(span):
			Game.covers.append(span)

# Wooden telegraph poles with a sagging wire, far enough back to stay out of the fight.
static func poles(k: Part2Kit, x0: float, x1: float, z := -11.0, step := 32.0) -> void:
	var x := x0
	while x <= x1:
		PowerLines.pole(k, x, z, 7.2)
		if x + step <= x1:
			PowerLines.span(k, x, x + step, z, 7.2)
		x += step

const Life = preload("res://scripts/part2/zones/estate_life.gd")

# A sign on two legs facing the camera.
static func signpost(k: Part2Kit, x: float, z: float, text: String, board := Color("d1bd82"), ink := Color("343e32")) -> void:
	k.cyl(Vector3(x - 1.2, 1.2, z - 0.13), 0.08, 2.4, WOOD, false)      # behind the board: in front they cut through the text
	k.cyl(Vector3(x + 1.2, 1.2, z - 0.13), 0.08, 2.4, WOOD, false)
	k.box(Vector3(x, 2.1, z), Vector3(3.2, 0.9, 0.1), board)
	k.label(text, Vector3(x, 2.1, z + 0.07), 52, 0.0038, ink, board.lightened(0.15))
