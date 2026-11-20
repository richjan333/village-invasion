class_name WaterReflect
extends Node
# A real mirror for the ponds of the part-3 forest: a second camera under the waterline looks at the world the way the game camera does, mirrored in the water
# plane, into a SubViewport at half resolution; the water shader (shaders/water_reflect.gdshader) lays that picture over the surface. No screen-space reflection
# (nothing to flicker at the edges of the screen, works in daylight) and the viewport only renders while a pond is in view.
# One reflector serves all water sheets of a forest, they share the waterline. `--no-water-reflect` keeps the flat water.
const LAYER_WATER := 1 << 19      # the mirror camera does not see the water itself
const SHADER = preload("res://shaders/water_reflect.gdshader")
const SCALE := 0.5      # reflection resolution against the game window; the soft edges hide the aliasing
const FAR := 110.0
const ENV_REFRESH := 0.5

var _vp: SubViewport
var _cam: Camera3D
var _sheets: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _extent: Array[Vector2] = []      # half size (x, z) of each sheet's footprint
var _water_y := 0.0
var _env_age := 99.0
var active := false      # a pond is in view (tests)

# The reflector of `root`; the first call builds it. `water` is turned into a mirror, `half` is its half footprint (x, z), `water_y` the waterline in the root.
static func attach(root: Node3D, water: MeshInstance3D, half: Vector2, water_y: float) -> void:
	if "--no-water-reflect" in OS.get_cmdline_user_args():
		return
	var r := root.get_node_or_null("WaterReflect") as WaterReflect
	if r == null:
		r = WaterReflect.new()
		r.name = "WaterReflect"
		root.add_child(r)
	r._add(water, half, water_y)

func _add(water: MeshInstance3D, half: Vector2, water_y: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("noise_tex", preload("res://scripts/part2/zones/nature.gd").noise_texture())
	mat.set_shader_parameter("reflection", _vp.get_texture())
	water.material_override = mat
	water.set_surface_override_material(0, mat)
	water.layers = LAYER_WATER
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheets.append(water)
	_mats.append(mat)
	_extent.append(half)
	_water_y = water_y

func _init() -> void:
	_vp = SubViewport.new()
	_vp.name = "Mirror"
	_vp.size = Vector2i(960, 540)
	_vp.use_hdr_2d = true      # the picture stays linear: the main view tone-maps it together with the water
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.positional_shadow_atlas_size = 0
	_vp.audio_listener_enable_3d = false
	_cam = Camera3D.new()
	_cam.name = "MirrorCamera"
	_cam.cull_mask = 0xFFFFF & ~LAYER_WATER
	_cam.far = FAR
	_vp.add_child(_cam)
	add_child(_vp)

func _process(delta: float) -> void:
	var main := get_viewport().get_camera_3d()
	if main == null or _sheets.is_empty():
		return
	var y := _sheets[0].global_position.y
	var seen := false
	for i in _sheets.size():
		if _in_view(main, _sheets[i], _extent[i]):
			seen = true
			break
	active = seen
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	for m in _mats:
		m.set_shader_parameter("mirror", 1.0 if seen else 0.0)
	if not seen:
		return
	var win := get_viewport().get_visible_rect().size
	var want := Vector2i(maxi(int(win.x * SCALE), 64), maxi(int(win.y * SCALE), 64))
	if _vp.size != want:
		_vp.size = want
	var t := main.global_transform
	var fwd := -t.basis.z
	var up := t.basis.y
	var pos := t.origin
	pos.y = 2.0 * y - pos.y
	fwd.y = -fwd.y
	up.y = -up.y
	_cam.global_transform = Transform3D(Basis.looking_at(fwd, up), pos)
	_cam.fov = main.fov
	_cam.keep_aspect = main.keep_aspect
	_cam.projection = main.projection
	_cam.size = main.size
	_cam.near = main.near
	_cam.far = minf(main.far, FAR)
	_env_age += delta
	if _env_age >= ENV_REFRESH:
		_env_age = 0.0
		_cam.environment = _mirror_env(main)

# The game's environment as it is now, without what the mirror must not repeat: the tone mapping (done once, by the main view), bloom and screen-space reflection.
func _mirror_env(main: Camera3D) -> Environment:
	var src: Environment = main.environment if main.environment != null else main.get_world_3d().environment
	if src == null:
		return null
	var e := src.duplicate() as Environment
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0
	e.glow_enabled = false
	e.ssr_enabled = false
	e.adjustment_enabled = false
	e.volumetric_fog_enabled = false
	return e

# A pond counts as in view when its middle or one of its corners lies in the game camera's frustum.
func _in_view(cam: Camera3D, sheet: MeshInstance3D, half: Vector2) -> bool:
	var c := sheet.global_position
	for o in [Vector2.ZERO, Vector2(half.x, half.y), Vector2(-half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y)]:
		if cam.is_position_in_frustum(c + Vector3(o.x, 0.0, o.y)):
			return true
	return false
