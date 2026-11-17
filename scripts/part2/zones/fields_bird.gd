extends StaticBody3D
# One scene-tree node per target; the mesh is rendered directly by RenderingServer.
var phase := 0.0
var _time := 0.0
var _home: Vector3
var _falling := false
var _visual: RID
var _mesh: ArrayMesh
var _material: StandardMaterial3D

func _ready() -> void:
	_home = position
	collision_layer = 4
	collision_mask = 0
	var shape := SphereShape3D.new()
	shape.radius = 0.34
	var owner_id := create_shape_owner(self)
	shape_owner_add_shape(owner_id, shape)
	_mesh = Ambient._bird_mesh()
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 1.0
	_visual = RenderingServer.instance_create2(_mesh.get_rid(), get_world_3d().scenario)
	RenderingServer.instance_geometry_set_material_override(_visual, _material.get_rid())
	RenderingServer.instance_geometry_set_cast_shadows_setting(_visual, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	_sync_visual()

func _physics_process(delta: float) -> void:
	if not _falling:
		_time += delta
		position = _home + Vector3(sin(_time * 0.65 + phase) * 2.0, sin(_time * 2.0 + phase) * 0.18, 0.0)
		rotation.z = sin(_time * 5.0 + phase) * 0.12
	_sync_visual()

func _sync_visual() -> void:
	if _visual.is_valid():
		RenderingServer.instance_set_transform(_visual, global_transform.scaled_local(Vector3.ONE * 1.7))

func take_damage(_amount: int) -> void:
	if _falling:
		return
	_falling = true
	collision_layer = 0
	Fx.burst(global_position, Color(0.12, 0.11, 0.13), 10, 2.0, 0.07, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", 0.15, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation:z", rotation.z + PI, 1.3)
	tw.chain().tween_interval(0.7)
	tw.chain().tween_callback(queue_free)

func _exit_tree() -> void:
	if _visual.is_valid():
		RenderingServer.free_rid(_visual)
