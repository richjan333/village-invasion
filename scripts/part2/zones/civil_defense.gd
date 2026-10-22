extends Node3D
# Civil defence behind the Committee: neighbours with armbands hold barricades closed with red-and-white tape, and in the transition to the
# industrial zone a fight rages far in the background (muzzle flashes, tracers, smoke) that never reaches the hero's lane.
# Static dressing is built by the static helpers (Part2Kit boxes, merged per chunk by the caller); the live part of this node is only the
# distant fight, which sleeps when the hero is farther than ACTIVE along x. Nothing here collides, shoots at the hero or can be hit.
const Batch = preload("res://scripts/part2/zones/depth_batch.gd")
const TAPE_RED := Color("c4382f")
const TAPE_WHITE := Color("e8e3d4")
const BAND := Color("d33a2c")
const SAND := Color("a89570")
const ACTIVE := 55.0

var spots: Array = []     # {x, y, z, next, left}: a muzzle flash that blinks at random
var tracers: Array = []   # {node, vel, life}
var _flash_mat: StandardMaterial3D
var _tracer_mat: StandardMaterial3D
var _rng := RandomNumberGenerator.new()

# A red armband with a white civil-defence cross on the near sleeve, added once the actor's model is in the tree.
static func armband(actor: StageActor) -> void:
	if actor.is_node_ready():
		_attach_band(actor)
	else:
		actor.ready.connect(_attach_band.bind(actor), CONNECT_ONE_SHOT)

static func _attach_band(actor: StageActor) -> void:
	for arm_name in ["ArmL", "ArmR"]:
		var arm := actor.model.get_node_or_null(arm_name) as Node3D if actor.model else null
		if arm == null:
			continue
		var band := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.085
		mesh.bottom_radius = 0.085
		mesh.height = 0.09
		mesh.radial_segments = 10
		band.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = BAND
		mat.roughness = 0.9
		band.material_override = mat
		band.position = Vector3(0, -0.2, 0)
		band.name = "CivilDefenceBand"
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.add_child(band)
		var cross := MeshInstance3D.new()
		var quad := BoxMesh.new()
		quad.size = Vector3(0.05, 0.05, 0.02)
		cross.mesh = quad
		var white := StandardMaterial3D.new()
		white.albedo_color = TAPE_WHITE
		cross.material_override = white
		cross.position = Vector3(0, 0, 0.085)
		cross.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		band.add_child(cross)
		return

# Red-and-white cordon tape stretched between two points (alternating stripes along a thin box).
static func tape(k: Part2Kit, a: Vector3, b: Vector3, stripes := 8) -> void:
	var dir := b - a
	for i in stripes:
		var p0 := a + dir * (float(i) / stripes)
		var p1 := a + dir * (float(i + 1) / stripes)
		var piece := k.box((p0 + p1) * 0.5, Vector3(p0.distance_to(p1), 0.09, 0.02), TAPE_RED if i % 2 == 0 else TAPE_WHITE)
		piece.rotation.z = atan2(dir.y, dir.x)

# A barricade across the pavement gap: sandbag wall, a pushed-over car or panel, crates, a tape-marked gap in the middle and a CO sign.
static func barricade(k: Part2Kit, gx: float, z: float, width := 12.0, car := "") -> void:
	var half := width * 0.5
	for row in 3:
		for j in int(width / 1.3):
			var x := gx - half + 0.7 + j * 1.3 + (row % 2) * 0.55
			if absf(x - gx) < 1.4:
				continue      # the passage for neighbours stays open between the two walls
			if x > gx + half:
				continue
			k.box(Vector3(x, 0.17 + row * 0.3, z), Vector3(1.15, 0.3, 0.55), SAND.darkened(0.04 * row))
	if car != "":
		k.prop(car, Vector3(gx + half - 2.6, 0, z + 0.4), 1.0, 78, false, false)
	for j in 3:
		k.prop("crate", Vector3(gx - half + 1.0 + j * 0.9, 1.0 + (j % 2) * 0.45, z - 0.2), 0.7, j * 17, false, false)
	for side in [-1.0, 1.0]:
		k.box(Vector3(gx + side * 1.6, 0.8, z + 0.5), Vector3(0.1, 1.6, 0.1), Color("56616f"))
	tape(k, Vector3(gx - 1.6, 1.25, z + 0.5), Vector3(gx + 1.6, 1.25, z + 0.5), 8)
	tape(k, Vector3(gx - 1.6, 0.95, z + 0.5), Vector3(gx + 1.6, 0.95, z + 0.5), 8)
	k.box(Vector3(gx, 2.1, z + 0.3), Vector3(2.4, 0.6, 0.06), Color("2a4a66"))
	k.label("CIVILNÍ OBRANA", Vector3(gx, 2.1, z + 0.35), 56, 0.0036, Color("e8e3d4"))

# Distant fight: spots (flashes) plus smoke columns, in the far depth plane (z <= -20). Call add_spot for each; smoke() for the plumes.
func add_spot(x: float, y: float, z: float) -> void:
	var node := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.1, 1.1)
	node.mesh = mesh
	node.material_override = _flash()
	node.position = Vector3(x, y, z)
	node.visible = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	spots.append({"node": node, "x": x, "y": y, "z": z, "next": _rng.randf_range(0.2, 3.0), "left": 0.0})

func smoke(x: float, z: float, height: float) -> void:
	var b := Batch.new(int(x) + 11)
	for i in 6:
		var y := 1.0 + i * height / 6.0
		var r := 1.2 + i * 0.45
		b.blob(Vector3(sin(i * 1.7) * 0.8, y, 0), Vector3(r, height / 6.0 * 0.8, r * 0.8), Color("4b4a4a").lightened(i * 0.025), 6, 0.1)
	var tmp := Node3D.new()
	var mi := b.commit(tmp, "Smoke")
	tmp.remove_child(mi)
	mi.position = Vector3(x, 0, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	tmp.free()

func _flash() -> StandardMaterial3D:
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.albedo_color = Color("ffd27a")
		_flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _flash_mat

func _tracer_material() -> StandardMaterial3D:
	if _tracer_mat == null:
		_tracer_mat = StandardMaterial3D.new()
		_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_mat.albedo_color = Color("ffe9a0")
	return _tracer_mat

func _process(delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or not is_instance_valid(Game.player):
		return
	var px: float = Game.player.global_position.x
	for s in spots:
		var node: MeshInstance3D = s.node
		if absf(px - float(s.x)) > ACTIVE:
			node.visible = false
			continue
		if s.left > 0.0:
			s.left -= delta
			if s.left <= 0.0:
				node.visible = false
			continue
		s.next -= delta
		if s.next <= 0.0:
			s.next = _rng.randf_range(0.3, 2.6)
			s.left = 0.07
			node.visible = true
			node.scale = Vector3.ONE * _rng.randf_range(0.7, 1.3)
			_tracer(Vector3(s.x, s.y, s.z), _rng.randf_range(-1.0, 1.0))
			if _rng.randf() < 0.2:
				Sfx.play_at("crowd_step", float(s.x), -16.0, _rng.randf_range(0.5, 0.8))
	for i in range(tracers.size() - 1, -1, -1):
		var t: Dictionary = tracers[i]
		t.life -= delta
		var node: Node3D = t.node
		if t.life <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			tracers.remove_at(i)
			continue
		node.position += t.vel * delta

func _tracer(from: Vector3, dir: float) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.9, 0.05, 0.05)
	node.mesh = mesh
	node.material_override = _tracer_material()
	node.position = from
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var heading := signf(dir) if absf(dir) > 0.1 else 1.0
	node.scale.x = heading
	tracers.append({"node": node, "vel": Vector3(heading * 38.0, _rng.randf_range(-0.5, 2.0), 0), "life": 0.5})
