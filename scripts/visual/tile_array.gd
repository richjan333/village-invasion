class_name TileArray
extends RefCounted
# All matte tile textures as one Texture2DArray, for meshes that carry only a vertex colour (the background batches of parts 2-4: barns, sheds, hangars,
# yards, fields). shaders/visual/batch_detail.gdshader picks the layer from the colour (grey = concrete, red = roof, brown = timber, ...) and lays it on in
# world space, so a far barn gets the same grain as a part-1 house without a single extra polygon. Dev: `-- --no-tiles` / `--no-tile-blocks` switch it off.
const DIR := "res://assets/textures/world/"
# layer order = the numbers in batch_detail.gdshader
const LAYERS := [
	["panel_concrete", 1.9], ["plaster_facade", 1.7], ["roof_tiles", 1.6], ["brick", 1.2], ["fence_wood", 1.2], ["corrugated_metal", 1.4],
	["straw", 1.2], ["gravel", 1.8], ["soil", 1.6], ["grass", 2.0], ["rust_metal", 1.5], ["asphalt", 2.4],
	["painted_sheet", 2.2], ["fiber_roof", 2.8], ["barn_boards", 2.4], ["damp_plaster", 3.6],
]
const SIZE := 512
static var enabled := not OS.get_cmdline_user_args().has("--no-tiles") and not OS.get_cmdline_user_args().has("--no-tile-blocks")
static var _tex: Texture2DArray = null
static var _means := PackedVector3Array()
static var _metres := PackedFloat32Array()

static func _build() -> void:
	var images: Array[Image] = []
	for l in LAYERS:
		var path: String = DIR + String(l[0]) + ".png"
		var img: Image
		if ResourceLoader.exists(path):
			img = (load(path) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			if img.get_width() != SIZE or img.get_height() != SIZE:
				img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		else:
			img = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
			img.fill(Color(0.5, 0.5, 0.5))      # a missing file: flat grey = no detail (the mean divides it out)
		var small := img.duplicate() as Image
		small.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		var c := small.get_pixel(0, 0).srgb_to_linear()
		_means.append(Vector3(c.r, c.g, c.b))
		_metres.append(float(l[1]))
		img.generate_mipmaps()
		images.append(img)
	_tex = Texture2DArray.new()
	_tex.create_from_images(images)

# Gives `mat` (a ShaderMaterial of batch_detail.gdshader) the texture array; `amount` scales the detail strength.
static func apply(mat: ShaderMaterial, amount := 1.0) -> ShaderMaterial:
	if not enabled:
		return mat
	if _tex == null:
		_build()
	mat.set_shader_parameter("tiles", _tex)
	var m: Array[Vector3] = []
	for v in _means:
		m.append(v)
	mat.set_shader_parameter("tile_means", PackedVector3Array(_means))
	mat.set_shader_parameter("tile_metres_arr", PackedFloat32Array(_metres))
	mat.set_shader_parameter("tile_amount", amount)
	return mat
