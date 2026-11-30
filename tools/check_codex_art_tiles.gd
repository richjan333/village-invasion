extends SceneTree
# Run in the isolated project made by tools/check_codex_art_tiles.py.
const Classifier = preload("res://scripts/visual/tile_classify.gd")
const Tiles = preload("res://scripts/visual/tile_tex.gd")
const TileLayers = preload("res://scripts/visual/tile_array.gd")
const Style = preload("res://scripts/visual/visual_style.gd")
var failures := 0

func expect(col: String, size: Vector3, x: float, preset: String) -> void:
	var actual: String = Classifier.classify(Color(col), size, x).preset
	if actual != preset:
		push_error("%s at %s: %s != %s" % [col, x, actual, preset])
		failures += 1

func expect_color(col: Color, size: Vector3, x: float, preset: String) -> void:
	var actual: String = Classifier.classify(col, size, x).preset
	if actual != preset:
		push_error("%s at %s: %s != %s" % [col, x, actual, preset])
		failures += 1

func _initialize() -> void:
	var style := Style.new()
	for test: Array in [["eternit", "house_a", "fiber_roof"], ["wood", "barn", "barn_boards"],
		["wall", "shed", "damp_plaster"], ["paint", "hangar", "painted_sheet"],
		["wall", "house_a", "plaster"], ["wood", "hero", ""]]:
		if style._tile_preset(test[0], test[1]) != test[2]:
			push_error("Semantic material selection failed: " + str(test))
			failures += 1
	var large := Vector3(8, 4, 3)
	expect("b8423a", large, 100, "") # part 1 untouched by automatic classification
	expect("b8423a", large, 5000, "") # ship untouched
	expect("b8423a", Vector3.ONE * 0.1, 1750, "")
	expect("ff0000", large, 1750, "") # sign / warning paint
	expect("ffcc00", large, 1750, "")
	expect("ffffff", large, 1750, "")
	if Classifier.enabled:
		# Route-local coordinates, real thin clearing pieces, colour ramps and boundaries.
		for item: Array in [
			["a39c8a", "lodge_plaster_decay"], ["7a7466", "lodge_plaster_decay"],
			["34302c", "old_shingles"], ["4a3e32", "weathered_planks"],
			["5e5a52", "field_stone_wall"],
		]:
			var base := Color(item[0])
			expect_color(base, large, 1655, item[1])
			expect_color(base.lightened(0.1), large, 1655, item[1])
			expect_color(base.darkened(0.1), large, 1655, item[1])
		expect_color(Color("4a3e32").darkened(0.2), Vector3(0.14, 1.2, 0.12), 1644, "weathered_planks")
		expect_color(Color("4a3e32").darkened(0.15), Vector3(0.12, 1.4, 0.1), 1684, "weathered_planks")
		expect_color(Color("4a3e32").lightened(-0.05), Vector3(0.1, 1.1, 0.05), 1644, "weathered_planks")
		expect("3a3025", Vector3(1.7, 0.42, 0.05), 1630.6, "weathered_planks")
		expect("2f4a34", Vector3(1.6, 0.45, 0.04), 1654.5, "weathered_planks")
		expect("a39c8a", large, 1622, "lodge_plaster_decay")
		expect("a39c8a", large, 1621.9, "damp_plaster")
		expect("a39c8a", large, 1710, "damp_plaster")
		expect("34302c", large, 1621.9, "concrete")
		expect("34302c", large, 1710, "concrete")
		expect("a39c8a", large, 100, "")
		expect("a39c8a", large, 4000, "")
		for col: String in ["8f9a96", "6d7774", "5f655f", "414e51"]:
			expect(col, large, 2750, "corrugated_metal")
		for col: String in ["93a39d", "6a7771", "7d8b86"]:
			expect(col, Vector3(20, 0.5, 0.02), 2750, "painted_sheet")
		expect("8d8f88", Vector3(210, 0.05, 5.4), 2695, "concrete")
		expect("777a74", Vector3(42, 0.04, 17), 2751, "factory_floor")
		for col: String in ["a9a69a", "b8b19a", "b9b39b", "b7b19d"]:
			expect(col, large, 2660, "damp_plaster")
		for col: String in ["6b5d45", "976b52"]:
			expect(col, large, 2718, "barn_boards")
		expect("8f9a96", large, 2590, "corrugated_metal")
		expect("8f9a96", large, 2589.9, "concrete")
		expect("8f9a96", large, 2800, "concrete")
		expect("7d8b86", large, 0, "") # door-local x does not identify the airfield
		expect("93a39d", Vector3(20, 0.5, 0.01), 2750, "")
		expect("d6a93c", Vector3(4, 0.12, 0.02), 2750, "")
		expect("8f9a96", large, 100, "")
		expect("8f9a96", large, 4000, "")
		expect("5b6466", large, 1168, "painted_steel")
		expect("6d7a74", large, 1250, "corrugated_metal")
		expect("7e4638", large, 1250, "sooty_brick")
		expect("3a4a50", large, 1250, "factory_window")
		expect("5d5f58", Vector3(180, 0.04, 10), 1250, "factory_floor")
		expect("5b6466", large, 1167.9, "concrete")
		expect("5b6466", large, 1348, "concrete")
		for col: Color in Classifier.MACHINE_PAINT:
			expect(col.to_html(false), large, 1750, "painted_sheet")
		expect("4d4448", large, 1905, "fiber_roof")
		expect("56606a", Vector3(20, 0.3, 10), 1752, "corrugated_metal")
		expect("56606a", Vector3(20, 0.3, 10), 1727.9, "fiber_roof")
		expect("56606a", Vector3(20, 0.3, 10), 1948, "fiber_roof")
		expect("56606a", large, 1752, "concrete")
		expect("6b4f3c", large, 1905, "barn_boards")
		expect("b9b5a4", large, 1800, "whitewash_lime")
		expect("b9b5a4", large, 1727.9, "damp_plaster")
		expect("b9b5a4", large, 1948, "damp_plaster")
		expect("89928a", Vector3(10, 2, 0.4), 1837, "formwork_concrete")
		expect("89928a", large, 1727.9, "concrete")
		expect("89928a", large, 1948, "concrete")
		expect("5d7a77", Vector3(4.2, 2, 4.2), 1905, "riveted_tank")
		expect("777b76", Vector3(220, 0.04, 5.5), 1838, "yard_concrete_muck")
		expect("777b76", large, 1838, "concrete")
		expect("89928a", large, 100, "")
		expect("89928a", large, 5000, "")
		expect("7e867f", Vector3(10, 0.1, 10), 1750, "concrete")
	else:
		expect("b8423a", large, 1750, "")
		expect("b9b5a4", large, 1800, "")
	for preset: String in Tiles.PRESETS:
		var tex: Texture2D = Tiles.texture(preset)
		if tex == null or tex.get_width() != 512 or not tex.get_image().has_mipmaps():
			push_error("Texture missing, wrong size or missing mipmaps: " + preset)
			failures += 1
	if TileLayers.enabled:
		TileLayers._build()
		if TileLayers._tex.get_layers() != 16 or TileLayers._means.size() != 16:
			push_error("Batch layer/mean count must match the shader's 16 layers")
			failures += 1
	print("CODEX ART TILES: ", "PASS" if failures == 0 else "FAIL", " (", failures, " failures)")
	quit(0 if failures == 0 else 1)
