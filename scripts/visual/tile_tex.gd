class_name TileTex
extends RefCounted
# Tileable matte textures (assets/textures/world/*.png, generated with Codex, made seamless by tools/make_tiles.py)
# for the surfaces that are built from boxes in part 1. They are laid on in world space (shaders/visual/tile_tex.gdshaderinc),
# `metres` is the real size of one repeat, `amount` how strongly the texture modulates the colour the level asked for.
# Dev: `-- --no-tiles` renders without them (before/after pictures from the same build).
const DIR := "res://assets/textures/world/"
const PRESETS := {
	"plaster": {"file": "plaster_facade", "metres": 1.7, "amount": 1.7},
	"concrete": {"file": "panel_concrete", "metres": 1.9, "amount": 1.8},
	"roof": {"file": "roof_tiles", "metres": 1.6, "amount": 0.9},
	"brick": {"file": "brick", "metres": 1.2, "amount": 0.9},
	"wood": {"file": "fence_wood", "metres": 1.2, "amount": 0.9},
	"paving": {"file": "paving_slabs", "metres": 1.7, "amount": 0.95},
	"asphalt": {"file": "asphalt", "metres": 2.4, "amount": 1.2},
	"grass": {"file": "grass", "metres": 2.0, "amount": 1.2},
	"soil": {"file": "soil", "metres": 1.6, "amount": 1.2},
	"painted_sheet": {"file": "painted_sheet", "metres": 2.2, "amount": 0.55},
	"fiber_roof": {"file": "fiber_roof", "metres": 2.8, "amount": 0.65},
	"barn_boards": {"file": "barn_boards", "metres": 2.4, "amount": 0.65},
	"damp_plaster": {"file": "damp_plaster", "metres": 3.6, "amount": 0.55},
	"formwork_concrete": {"file": "formwork_concrete", "metres": 1.9, "amount": 1.6},
	"whitewash_lime": {"file": "whitewash_lime", "metres": 2.4, "amount": 1.4},
	"corrugated_metal": {"file": "corrugated_metal", "metres": 1.4, "amount": 1.0},
	"riveted_tank": {"file": "riveted_tank", "metres": 1.8, "amount": 1.1},
	"yard_concrete_muck": {"file": "yard_concrete_muck", "metres": 2.4, "amount": 1.3},
	"painted_steel": {"file": "painted_steel", "metres": 1.8, "amount": 1.2},
	"factory_window": {"file": "factory_window", "metres": 2.4, "amount": 1.0},
	"sooty_brick": {"file": "sooty_brick", "metres": 1.2, "amount": 1.0},
	"factory_floor": {"file": "factory_floor", "metres": 3.0, "amount": 1.2},
	"lodge_plaster_decay": {"file": "lodge_plaster_decay", "metres": 2.4, "amount": 1.3},
	"old_shingles": {"file": "old_shingles", "metres": 1.6, "amount": 1.0},
	"weathered_planks": {"file": "weathered_planks", "metres": 1.2, "amount": 1.0},
	"field_stone_wall": {"file": "field_stone_wall", "metres": 1.7, "amount": 1.0},
}
static var enabled := not OS.get_cmdline_user_args().has("--no-tiles")
static var _tex := {}
static var _mean := {}

static func texture(preset: String) -> Texture2D:
	if not _tex.has(preset):
		var path: String = DIR + String(PRESETS[preset].file) + ".png"
		_tex[preset] = null
		if ResourceLoader.exists(path):
			# mipmaps and the mean colour are made here, so the texture does not depend on its (git-ignored) .import settings
			var img := (load(path) as Texture2D).get_image()
			if img.is_compressed(): img.decompress()
			var small := img.duplicate() as Image
			small.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			var c := small.get_pixel(0, 0).srgb_to_linear()      # the shader samples the texture as linear (source_color)
			_mean[preset] = Vector3(c.r, c.g, c.b)
			img.generate_mipmaps()
			_tex[preset] = ImageTexture.create_from_image(img)
	return _tex[preset]

# Puts the preset on a ShaderMaterial whose shader includes tile_tex.gdshaderinc; returns the same material.
static func apply(mat: ShaderMaterial, preset: String, amount_scale := 1.0) -> ShaderMaterial:
	if not enabled or not PRESETS.has(preset):
		return mat
	var tex := texture(preset)
	if tex == null:
		return mat
	var p: Dictionary = PRESETS[preset]
	mat.set_shader_parameter("tile_tex", tex)
	mat.set_shader_parameter("tile_mean", _mean[preset])
	mat.set_shader_parameter("tile_metres", float(p.metres))
	mat.set_shader_parameter("tile_amount", float(p.amount) * amount_scale)
	return mat
