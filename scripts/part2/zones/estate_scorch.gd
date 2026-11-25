extends RefCounted
# The aftermath on the estate behind the Central Committee (Rich 2026-11-25: "více ožehnutých fasád po zásazích"): baked-in battle damage,
# not the dynamic hits of FacadeDamage / EstateDamage. Decals projected onto whatever wall is there (the Tripo panel blocks, the Committee's
# rear, the middle-layer buildings), so they follow the real surface:
#  - scorch: a sooty blast mark where a bolt hit, a burnt core fading out through brown to nothing,
#  - plume: the tall soot streak a fire leaves above a window, darkest at the bottom,
#  - pocks: a tight cluster of small dark pits around a scorch.
# About 40 decals for the whole estate, deterministic (seeded). Dev: --no-scorch leaves them out.

static var _scorch_tex: GradientTexture2D
static var _plume_tex: GradientTexture2D

static func build(k: Part2Kit, blocks: Array) -> void:
	if "--no-scorch" in OS.get_cmdline_user_args():
		return
	var root := Node3D.new()
	root.name = "EstateScorch"
	k.root.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2511
	# the panel blocks: 12 m wide (x +-6), the wall about 0.8 m in front of the block's z (balconies reach +1.1, measured)
	for b in blocks:
		var bx: float = b.x
		var bz: float = b.z + 0.8
		for i in rng.randi_range(8, 11):
			var p := Vector3(bx + rng.randf_range(-5.2, 5.2), rng.randf_range(2.0, 16.0), bz)
			_scorch(root, p, rng.randf_range(1.8, 3.6), rng)
			if rng.randf() < 0.6:
				_pocks(root, p, rng)
		for i in rng.randi_range(2, 3):      # a window that burnt out: the streak climbs the floor above it
			_plume(root, Vector3(bx + rng.randf_range(-4.5, 4.5), rng.randf_range(4.0, 11.0), bz), rng)
	# the rear of the Central Committee (front at z -3.6, x 986..1014)
	for p in [Vector3(992.0, 6.8, -3.4), Vector3(1003.5, 10.4, -3.4), Vector3(997.0, 2.6, -3.4), Vector3(1010.0, 8.0, -3.4), Vector3(988.5, 11.5, -3.4), Vector3(1006.0, 4.4, -3.4), Vector3(1000.5, 13.2, -3.4)]:
		_scorch(root, p, rng.randf_range(1.8, 2.8), rng)
		_pocks(root, p, rng)
	_plume(root, Vector3(1000.0, 7.0, -3.4), rng)
	_plume(root, Vector3(989.5, 3.4, -3.4), rng)
	# the middle layer: the nursery, the shopping centre and the boiler house took a few too
	for p in [Vector3(1082.0, 3.5, -29.3), Vector3(1094.0, 2.0, -29.3), Vector3(1077.0, 5.2, -29.3), Vector3(1121.0, 2.4, -27.3), Vector3(1131.0, 3.4, -27.3), Vector3(1043.0, 4.5, -30.3), Vector3(1049.0, 2.0, -30.3), Vector3(1146.0, 1.4, -32.8), Vector3(1158.0, 1.8, -32.8)]:
		_scorch(root, p, rng.randf_range(1.8, 2.6), rng)
	_plume(root, Vector3(1131.0, 1.6, -27.3), rng)

# A decal that projects backwards (-z) onto the wall just behind `front`: size x/z on the wall, y the projection depth.
static func _decal(root: Node3D, front: Vector3, w: float, h: float, tex: Texture2D, tint: Color, rot := 0.0) -> Decal:
	var d := Decal.new()
	d.texture_albedo = tex
	d.modulate = Color(1, 0, 0, 1) if "--scorch-debug" in OS.get_cmdline_user_args() else tint
	d.size = Vector3(w, 6.0, h)
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.normal_fade = 0.6      # only the faces turned toward the camera, not the reveals and sills at the side
	d.cull_mask = 0xFFFFF      # every visual layer: the Tripo blocks are not on layer 1 only
	root.add_child(d)
	d.position = front + Vector3(0, 0, 1.0)      # the box reaches 2 m behind the estimated wall (the block fronts sit deeper than their balconies) to 4 m in front
	# tip the decal over (local -Y, the projection, points to -Z into the wall), then spin the mark about that axis: composed as bases, since
	# Euler angles applied the spin first and tilted the projection sideways
	d.basis = Basis(Vector3(0, 0, 1), rot) * Basis(Vector3(1, 0, 0), PI * 0.5)
	return d

static func _scorch(root: Node3D, p: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	_decal(root, p, r * rng.randf_range(0.85, 1.25), r, _scorch_texture(), Color(1, 1, 1, rng.randf_range(0.75, 0.95)), rng.randf_range(0.0, TAU))

static func _plume(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(3.5, 5.5)
	_decal(root, p + Vector3(0, h * 0.5, 0), rng.randf_range(1.6, 2.2), h, _plume_texture(), Color(1, 1, 1, 0.9))
	_scorch(root, p, 1.4, rng)      # the burnt window itself

static func _pocks(root: Node3D, p: Vector3, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(4, 7):
		var o := Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(-1.1, 1.1), 0)
		var s := rng.randf_range(0.12, 0.24)
		_decal(root, p + o, s, s, _scorch_texture(), Color(0.6, 0.55, 0.5, 0.95))

# Burnt core, brown char ring, a soft edge.
static func _scorch_texture() -> GradientTexture2D:
	if _scorch_tex == null:
		var g := Gradient.new()
		g.set_offset(0, 0.0)
		g.set_color(0, Color(0.04, 0.035, 0.03, 0.95))
		g.set_offset(1, 1.0)
		g.set_color(1, Color(0.2, 0.15, 0.11, 0.0))
		g.add_point(0.35, Color(0.07, 0.06, 0.05, 0.85))
		g.add_point(0.7, Color(0.22, 0.17, 0.12, 0.35))
		_scorch_tex = GradientTexture2D.new()
		_scorch_tex.gradient = g
		_scorch_tex.fill = GradientTexture2D.FILL_RADIAL
		_scorch_tex.fill_from = Vector2(0.5, 0.5)
		_scorch_tex.fill_to = Vector2(0.5, 0.0)
		_scorch_tex.width = 128
		_scorch_tex.height = 128
	return _scorch_tex

# A soot streak: dark at the bottom (the window), thinning upward; the sides fade too (radial from the bottom centre, stretched tall).
static func _plume_texture() -> GradientTexture2D:
	if _plume_tex == null:
		var g := Gradient.new()
		g.set_offset(0, 0.0)
		g.set_color(0, Color(0.05, 0.045, 0.04, 0.9))
		g.set_offset(1, 1.0)
		g.set_color(1, Color(0.15, 0.13, 0.12, 0.0))
		g.add_point(0.5, Color(0.1, 0.09, 0.08, 0.5))
		_plume_tex = GradientTexture2D.new()
		_plume_tex.gradient = g
		_plume_tex.fill = GradientTexture2D.FILL_RADIAL
		_plume_tex.fill_from = Vector2(0.5, 1.0)
		_plume_tex.fill_to = Vector2(0.5, 0.0)
		_plume_tex.width = 64
		_plume_tex.height = 128
	return _plume_tex
