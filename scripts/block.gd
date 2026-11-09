@tool
class_name Block
extends MeshInstance3D
# A plain box or cylinder with a toon / patterned / soil / shiny material: the building brick of the static world (road, pavement, lawns, fences' plinths,
# poles, benches ...). It is stored in scenes/scenery.tscn with its parameters only; the mesh is built here, so you can move / scale / recolour it in the editor.

enum Shape { BOX, CYLINDER }
enum Look { TOON, PATTERN, SOIL, SHINY }

@export var shape: Shape = Shape.BOX:
	set(v):
		shape = v
		_rebuild()
@export var size := Vector3.ONE:                 # box: full size; cylinder: (radius, length, -)
	set(v):
		size = v
		_rebuild()
@export var along_x := false:                   # cylinders: lie along X instead of standing
	set(v):
		along_x = v
		_rebuild()
@export var look: Look = Look.TOON:
	set(v):
		look = v
		_rebuild()
@export var color := Color(0.5, 0.5, 0.5):
	set(v):
		color = v
		_rebuild()
@export var color_b := Color(0.4, 0.4, 0.4):     # pattern: the second colour
	set(v):
		color_b = v
		_rebuild()
@export var emission := Color.BLACK:
	set(v):
		emission = v
		_rebuild()
@export var energy := 0.0:
	set(v):
		var was := energy
		energy = v
		# Pulsing glows set this every frame: when it only changes the strength (not on <-> off) just feed the shader, no rebuild.
		if not _live_energy(was):
			_rebuild()
@export var outline := false:
	set(v):
		outline = v
		_rebuild()
@export_group("Pattern")
@export var pat_mode := 0
@export var pat_cell := 1.0
@export var pat_use_xz := false
@export var pat_origin := Vector2.ZERO
@export var pat_extent := Vector2.ONE
@export var pat_seed := 0.0
@export_group("Shiny")
@export var metallic := 0.6
@export var rough := 0.25
@export_group("")
@export var cast_shadows := true

var _suspend := false
var _live_mat: ShaderMaterial          # private copy of the material, made on the first live energy change

# Updates the glow strength in place. False = a full rebuild is needed (not built yet, glow switched on / off, other look).
func _live_energy(was: float) -> bool:
	if _suspend or not is_inside_tree() or mesh == null or (was > 0.0) != (energy > 0.0) or energy <= 0.0:
		return false
	if look != Look.TOON and look != Look.SHINY:
		return false
	if _live_mat == null:
		var base := material_override as ShaderMaterial
		if base == null:
			return false
		_live_mat = base.duplicate() as ShaderMaterial       # the cached material is shared by every block with the same look
		material_override = _live_mat
	_live_mat.set_shader_parameter("emission_energy" if look == Look.SHINY else "emission_power", energy)
	return true

func _validate_property(property: Dictionary) -> void:
	# the generated mesh and materials are never stored in the scene
	if property.name in ["mesh", "material_override", "material_overlay", "skeleton", "surface_material_override/0"]:
		property.usage = PROPERTY_USAGE_NONE

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if _suspend or not is_inside_tree():
		return
	_live_mat = null
	if shape == Shape.BOX:
		var bm := BoxMesh.new()
		bm.size = size
		mesh = bm
		rotation_degrees.z = rotation_degrees.z       # (the node's own rotation is the user's)
	else:
		var cm := CylinderMesh.new()
		cm.top_radius = size.x
		cm.bottom_radius = size.x
		cm.height = size.y
		cm.radial_segments = 12
		mesh = cm
	match look:
		Look.PATTERN:
			material_override = Art.pattern(color, color_b, pat_mode, pat_cell, pat_use_xz, pat_origin, pat_extent, pat_seed)
		Look.SOIL:
			material_override = Art.soil(color)
		Look.SHINY:
			material_override = Art.shiny(color, metallic, rough, emission, energy, outline)
		_:
			var kind := 6 if energy>0 else 0
			var roughness := 0.85
			if size.y<0.15 and color.g>color.r*1.06 and color.g>color.b*1.06:
				kind=4
				roughness=0.97
			elif size.y<0.15 and color.r<0.42 and size.x>4 and size.z>1:
				kind=3
				roughness=0.94
			var base := Art.visual.material(color.lerp(Color("596c42"),0.65) if kind==4 else color,roughness,0.0,kind,false,false,emission,energy)
			var tile := ""
			if energy <= 0.0 and shape == Shape.BOX:
				if kind == 4: tile = "grass"
				elif kind == 3: tile = "asphalt"
			var tile_scale := 1.0
			if tile == "" and energy <= 0.0 and shape == Shape.BOX and is_inside_tree():
				var pick: Dictionary = TileClassify.classify(color, size, global_position.x)
				tile = pick.preset
				tile_scale = pick.scale
			material_override = Art.visual.tiled(base, tile, tile_scale) if tile != "" else base
	VisualWorld.register_block(self)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ construction from code (properties are set while the node is outside the tree, one rebuild)

static func box(pos: Vector3, box_size: Vector3, col: Color, emit := Color.BLACK, emit_energy := 0.0, outlined := false) -> Block:
	var b := Block.new()
	b._suspend = true
	b.size = box_size
	b.color = col
	b.emission = emit
	b.energy = emit_energy
	b.outline = outlined
	b.position = pos
	b._suspend = false
	return b

static func cyl(pos: Vector3, radius: float, length: float, col: Color, lie_along_x := true, emit := Color.BLACK, emit_energy := 0.0, shiny := false) -> Block:
	var b := Block.new()
	b._suspend = true
	b.shape = Shape.CYLINDER
	b.size = Vector3(radius, length, 0.0)
	b.color = col
	b.emission = emit
	b.energy = emit_energy
	if shiny:
		b.look = Look.SHINY
		b.metallic = 0.7
		b.rough = 0.28
	b.along_x = lie_along_x
	if lie_along_x:
		b.rotation_degrees.z = 90.0
	b.position = pos
	b._suspend = false
	return b

func set_pattern(a: Color, b: Color, mode: int, cell: float, use_xz := false, origin := Vector2.ZERO, extent := Vector2.ONE, seed_v := 0.0) -> Block:
	_suspend = true
	look = Look.PATTERN
	color = a
	color_b = b
	pat_mode = mode
	pat_cell = cell
	pat_use_xz = use_xz
	pat_origin = origin
	pat_extent = extent
	pat_seed = seed_v
	_suspend = false
	_rebuild()
	return self

func set_soil(c: Color) -> Block:
	_suspend = true
	look = Look.SOIL
	color = c
	_suspend = false
	_rebuild()
	return self

func set_shiny(c: Color, metal := 0.6, rgh := 0.25, emit := Color.BLACK, emit_energy := 0.0, outlined := false) -> Block:
	_suspend = true
	look = Look.SHINY
	color = c
	metallic = metal
	rough = rgh
	emission = emit
	energy = emit_energy
	outline = outlined
	_suspend = false
	_rebuild()
	return self

func set_toon(c: Color, emit := Color.BLACK, emit_energy := 0.0, outlined := false) -> Block:
	_suspend = true
	look = Look.TOON
	color = c
	emission = emit
	energy = emit_energy
	outline = outlined
	_suspend = false
	_rebuild()
	return self

# A fresh node with the same parameters and transform (what goes into the scene file).
func to_scene_node() -> Block:
	var b := Block.new()
	b._suspend = true
	for p in ["shape", "size", "along_x", "look", "color", "color_b", "emission", "energy", "outline", "pat_mode", "pat_cell", "pat_use_xz", "pat_origin", "pat_extent", "pat_seed", "metallic", "rough", "cast_shadows"]:
		b.set(p, get(p))
	b.transform = transform
	b._suspend = false
	return b
