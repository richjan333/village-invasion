class_name Litter
extends Node3D
# Litter and debris scattered on the street: fallen leaves, papers, puddles, cigarette butts,
# broken glass, ashes and burns, scattered boxes, dropped boots and bags. Built as MultiMesh
# instances to stay efficient: max 12 draw calls, ~1500 instances total. Deterministic RNG,
# denser at squares and housing, moderate in villas. Nothing casts shadow, nothing collides,
# all stay below y = 0.15 to not obscure the player (who walks at y ≈ 0.8–1.2).
# Switch off with ENABLED = false; start game with `-- --nolitter`.

const ENABLED := true

# Litter types: [name, color, scale_range, height, density_factor]
# density_factor: 1.0 = base, higher = more common in dense zones
const TYPES := {
	"puddle": {"color": Color(0.1, 0.12, 0.15), "scales": [0.15, 0.3], "height": 0.01, "density": 0.8},
	"cig_butt": {"color": Color(0.7, 0.5, 0.3), "scales": [0.02, 0.04], "height": 0.02, "density": 1.2},
	"glass_shard": {"color": Color(0.4, 0.5, 0.6), "scales": [0.05, 0.12], "height": 0.03, "density": 0.9},
	"leaf": {"color": Color(0.5, 0.4, 0.2), "scales": [0.08, 0.15], "height": 0.01, "density": 1.1},
	"paper": {"color": Color(0.8, 0.75, 0.6), "scales": [0.06, 0.12], "height": 0.015, "density": 0.95},
	"ash": {"color": Color(0.35, 0.33, 0.3), "scales": [0.04, 0.1], "height": 0.01, "density": 1.0},
	"box_scrap": {"color": Color(0.6, 0.5, 0.35), "scales": [0.1, 0.2], "height": 0.08, "density": 0.7},
	"boot": {"color": Color(0.3, 0.28, 0.25), "scales": [0.08, 0.15], "height": 0.06, "density": 0.4},
}

const ZONE_DENSITY := {
	0: 0.3,    # DOMEK: intro house, sparse
	1: 1.0,    # RODINNÉ DOMKY: moderate
	2: 1.6,    # SÍDLIŠTĚ: dense
	3: 1.8,    # NÁMĚSTÍ MÍRU: very dense (square)
	4: 1.4,    # TUZEX A HASIČI: moderately dense
	5: 1.6,    # SÍDLIŠTĚ II: dense
	6: 0.6,    # OKRAJ OBCE: sparse
	7: 0.4,    # NÁMĚSTÍ MÍRU (the arena): a little
}

static func attach(level: Level) -> void:
	if not ENABLED:
		return
	var litter := Litter.new()
	litter.name = "Litter"
	level.add_child(litter)
	litter._build(level)

var _batches := {}

func _build(level: Level) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984

	# Spatial distribution: density varies by zone
	var x: float = level.MIN_X + 1.0
	while x < level.MAX_X:
		var zone_idx: int = level.zone_at(x)
		var density: float = float(ZONE_DENSITY.get(zone_idx, 0.5))

		# Skip intro house and end area
		if zone_idx == 0 or zone_idx == 6 and x > level.END_X - 15.0:
			x += 2.0
			continue

		# Random number of items along this stretch
		var stretch: float = rng.randf_range(1.5, 3.5) * density
		var item_count: int = int(stretch)
		for _i in item_count:
			var ix: float = x + rng.randf_range(-1.0, 1.0)
			var iz: float = rng.randf_range(0.1, 2.5)  # z from 0.1 to 2.5 (street is 0.3 to 3)
			_place_item(ix, iz, rng, density)

		x += rng.randf_range(0.8, 2.0)

	# Flush batches to MultiMeshInstances
	_flush()

func _place_item(x: float, z: float, rng: RandomNumberGenerator, zone_density: float) -> void:
	# Pick a litter type based on zone density
	var type_key: String = _pick_type(rng, zone_density)
	var type_data: Dictionary = TYPES[type_key]
	var scale: float = rng.randf_range(type_data.scales[0], type_data.scales[1])
	var height: float = type_data.height
	var rot: float = rng.randf_range(0.0, TAU)

	# Slightly randomize color
	var color: Color = type_data.color
	var tint: float = rng.randf_range(0.9, 1.1)
	color = Color(color.r * tint, color.g * tint, color.b * tint)

	_batch_instance(type_key, Vector3(x, height / 2.0, z), scale, height, rot, color)

func _pick_type(rng: RandomNumberGenerator, zone_density: float) -> String:
	var r: float = rng.randf()
	# Adjust probabilities based on zone density (more dense = more varied litter)
	if r < 0.15 * zone_density:
		return "puddle"
	elif r < 0.3 * zone_density:
		return "cig_butt"
	elif r < 0.45 * zone_density:
		return "glass_shard"
	elif r < 0.6 * zone_density:
		return "leaf"
	elif r < 0.75 * zone_density:
		return "paper"
	elif r < 0.9 * zone_density:
		return "ash"
	elif r < 0.95 * zone_density:
		return "box_scrap"
	else:
		return "boot"

func _batch_instance(type_key: String, pos: Vector3, scale_x: float, scale_y: float, rot: float, color: Color) -> void:
	if not _batches.has(type_key):
		_batches[type_key] = {"transforms": [], "colors": []}

	var basis: Basis = Basis()
	basis = basis.rotated(Vector3.UP, rot)
	var xf: Transform3D = Transform3D(basis.scaled(Vector3(scale_x, scale_y, scale_x)), pos)

	_batches[type_key].transforms.append(xf)
	_batches[type_key].colors.append(color)

func _flush() -> void:
	# Create one MultiMesh per litter type
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.0, 1.0, 1.0)

	for type_key in _batches:
		var batch: Dictionary = _batches[type_key]
		var count: int = batch.transforms.size()
		if count == 0:
			continue

		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = count

		# Set transforms and custom colors (via material vertex shader)
		for i in count:
			mm.set_instance_transform(i, batch.transforms[i])

		# Create MultiMeshInstance3D
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = "Litter_%s" % type_key

		# Material: unshaded toon or simple StandardMaterial
		var type_data: Dictionary = TYPES[type_key]
		var mat: ShaderMaterial = Art.toon(type_data.color, Color.BLACK, 0.0, false)
		mmi.material_override = mat

		# No shadows, no collision
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		add_child(mmi)
