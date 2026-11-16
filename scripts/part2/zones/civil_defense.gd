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

# An olive steel helmet (a half dome with a brim and a red star) on the actor's head, sized to the head mesh; added once the model is in the tree.
static func helmet(actor: StageActor) -> void:
	if actor.is_node_ready():
		_attach_helmet(actor)
	else:
		actor.ready.connect(_attach_helmet.bind(actor), CONNECT_ONE_SHOT)

static func _attach_helmet(actor: StageActor) -> void:
	var head := actor.model.get_node_or_null("Head") as Node3D if actor.model else null
	if head == null:
		return
	var box := AABB()
	var first := true
	for mi in head.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var bb := (head.global_transform.affine_inverse() * m.global_transform) * m.mesh.get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	if first:
		return
	var r := maxf(box.size.x, box.size.z) * 0.62
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("5b6b45")
	mat.roughness = 0.75
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.is_hemisphere = false
	dome.mesh = sm
	dome.scale = Vector3(1.0, 0.72, 1.0)
	dome.material_override = mat
	dome.position = Vector3(box.get_center().x, box.position.y + box.size.y * 0.78, box.get_center().z)
	head.add_child(dome)
	var brim := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 1.22
	cm.bottom_radius = r * 1.22
	cm.height = r * 0.08
	brim.mesh = cm
	brim.material_override = mat
	brim.position = dome.position + Vector3(0, -r * 0.1, 0)
	head.add_child(brim)
	var star := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(r * 0.55, r * 0.55)
	star.mesh = qm
	var sm2 := StandardMaterial3D.new()
	sm2.albedo_color = Color("c9332b")
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star.material_override = sm2
	star.position = dome.position + Vector3(r * 0.97, r * 0.05, 0)
	star.rotation_degrees.y = 90.0
	head.add_child(star)
	var star2 := star.duplicate() as MeshInstance3D
	star2.position.x = dome.position.x - r * 0.97
	star2.rotation_degrees.y = -90.0
	head.add_child(star2)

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
		mesh.top_radius = 0.11
		mesh.bottom_radius = 0.11
		mesh.height = 0.14
		mesh.radial_segments = 10
		band.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = BAND
		mat.roughness = 0.9
		band.material_override = mat
		band.position = Vector3(0, -0.25, 0)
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
		var piece := k.box((p0 + p1) * 0.5, Vector3(p0.distance_to(p1), 0.16, 0.03), TAPE_RED if i % 2 == 0 else TAPE_WHITE)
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
			k.box(Vector3(x, 0.17 + row * 0.3, z), Vector3(1.15, 0.3, 0.65), SAND.darkened(0.04 * row))
	if car != "":
		k.prop(car, Vector3(gx + 2.6, 0, z + 0.2), 1.0, 0, false, false)
	for j in 3:
		k.prop("crate", Vector3(gx - half + 1.0 + j * 0.9, 1.0 + (j % 2) * 0.45, z - 0.2), 0.7, j * 17, false, false)
	for side in [-1.0, 1.0]:
		k.box(Vector3(gx + side * 1.6, 1.0, z + 0.5), Vector3(0.14, 2.0, 0.14), Color("56616f"))
	tape(k, Vector3(gx - 1.6, 1.7, z + 0.5), Vector3(gx + 1.6, 1.7, z + 0.5), 10)
	tape(k, Vector3(gx - 1.6, 1.3, z + 0.5), Vector3(gx + 1.6, 1.3, z + 0.5), 10)
	k.box(Vector3(gx, 2.5, z + 0.3), Vector3(3.2, 0.7, 0.06), Color("2a4a66"))
	k.label("CIVILNÍ OBRANA", Vector3(gx, 2.5, z + 0.35), 72, 0.0036, Color("e8e3d4"))

# A gate the hero walks through: a gantry over the lane with the CIVILNÍ OBRANA board, a raised-by-hand barrier arm (live, see civil_gate.gd),
# a tape strip cut open, and sandbag walls with a crate or two on both sides just behind the lane. Returns the live nodes to keep out of the merge.
static func gate(k: Part2Kit, gx: float, z := -0.9, wall_z := -1.9) -> Array:
	var steel := Color("56616f")
	for dz in [-2.3, 2.3]:
		k.box(Vector3(gx, 1.7, z + dz), Vector3(0.18, 3.4, 0.18), steel)
		k.box(Vector3(gx, 0.08, z + dz), Vector3(0.7, 0.16, 0.7), Color("6d6a63"))
	k.box(Vector3(gx, 3.45, z), Vector3(0.22, 0.2, 4.9), steel)
	k.box(Vector3(gx + 0.02, 3.0, z), Vector3(0.07, 0.7, 3.6), Color("2a4a66"))
	var title := k.label("CIVILNÍ OBRANA", Vector3(gx + 0.08, 3.1, z), 64, 0.0036, TAPE_WHITE)
	title.rotation.y = PI / 2.0
	var notice := k.label("PRŮCHOD POVOLEN", Vector3(gx + 0.08, 2.78, z), 40, 0.0030, TAPE_RED.lightened(0.35))
	notice.rotation.y = PI / 2.0
	for j in 2:
		var tp := Vector3(gx, 1.9 - j * 0.35, z + 2.3)      # the cut tape dangles from the right post
		for i in 4:
			k.box(tp + Vector3(0, -i * 0.18, -0.22 - i * 0.03), Vector3(0.03, 0.16, 0.1), TAPE_RED if (i + j) % 2 == 0 else TAPE_WHITE)
	for side in [-1.0, 1.0]:
		for row in 3:
			for n in 5:
				var x: float = gx + side * (3.0 + n * 1.05 + (row % 2) * 0.5)
				if row == 2 and n > 3:
					continue
				k.box(Vector3(x, 0.17 + row * 0.3, wall_z), Vector3(1.0, 0.3, 0.6), SAND.darkened(0.04 * row))
		k.box(Vector3(gx + side * 3.4, 1.25, wall_z - 0.1), Vector3(0.9, 0.9, 0.7), Color("976b52"))
	var gl := preload("res://scripts/part2/zones/civil_gate.gd").new()
	gl.name = "CivilGate"
	gl.gate_x = gx
	var pivot := Node3D.new()
	pivot.position = Vector3(gx, 1.05, z - 2.3)
	gl.arm = pivot
	k.root.add_child(pivot)
	k.root.add_child(gl)
	for i in 8:
		var seg := k.box(Vector3(gx, 1.05, z - 2.3 + 0.25 + i * 0.5), Vector3(0.1, 0.12, 0.5), TAPE_RED if i % 2 == 0 else TAPE_WHITE)
		seg.reparent(pivot, true)
	return [pivot, gl]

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
	# a column of soft translucent puffs (the old opaque 8-segment blobs read as piles of grey rocks over the halls)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = RouteLife._puff()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(0.2, 0.19, 0.2, 0.5)
	var quad := QuadMesh.new()
	quad.material = mat
	for i in 12:
		var t := float(i) / 11.0
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var r := 3.0 + t * 7.0
		mi.scale = Vector3(r, r, r)
		mi.position = Vector3(x + sin(i * 1.7) * 0.8 + t * 3.0, 1.0 + t * height, z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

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
