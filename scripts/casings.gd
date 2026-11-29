class_name Casings
extends Node3D
# Spent cartridges (C1, Rich: "přidej hezké efekty"): the carbine and the pistol throw a brass case out to the side with every shot,
# the break-action shotgun drops its two red shells when it is opened. They arc, bounce once or twice on whatever ground is under them,
# lie a few seconds and shrink away. One node for all of them, at most MAX alive (the oldest is reused), no physics bodies.

const MAX := 24
const LIE := 4.0
const GRAVITY := 14.0

static var _inst: Casings

class Case:
	var node: MeshInstance3D
	var vel := Vector3.ZERO
	var spin := Vector3.ZERO
	var floor_y := 0.0
	var age := 0.0
	var resting := false

var _cases: Array[Case] = []
var _brass: StandardMaterial3D
var _red: StandardMaterial3D

static func eject(at: Vector3, side: float, shell := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	if _inst == null or not is_instance_valid(_inst):
		_inst = Casings.new()
		_inst.name = "Casings"
		tree.current_scene.add_child(_inst)
	_inst._spawn(at, side, shell)

func _ready() -> void:
	_brass = StandardMaterial3D.new()
	_brass.albedo_color = Color("c9a03c")
	_brass.metallic = 0.7
	_brass.roughness = 0.35
	_red = StandardMaterial3D.new()
	_red.albedo_color = Color("b8322a")
	_red.roughness = 0.6

func _spawn(at: Vector3, side: float, shell: bool) -> void:
	var c: Case
	if _cases.size() >= MAX:
		c = _cases.pop_front()
	else:
		c = Case.new()
		c.node = MeshInstance3D.new()
		c.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c.node)
	var cm := CylinderMesh.new()
	cm.radial_segments = 6
	cm.rings = 1
	cm.top_radius = 0.03 if not shell else 0.045      # oversized like the rest of the props: true size is 2-3 pixels from the game camera
	cm.bottom_radius = cm.top_radius
	cm.height = 0.1 if not shell else 0.14
	c.node.mesh = cm
	c.node.material_override = _red if shell else _brass
	c.node.global_position = at
	c.node.scale = Vector3.ONE
	c.node.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	c.vel = Vector3(side * randf_range(1.2, 2.2) * (0.4 if shell else 1.0), randf_range(2.2, 3.2) * (0.5 if shell else 1.0), randf_range(-0.4, 0.8))
	c.spin = Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14))
	c.age = 0.0
	c.resting = false
	c.floor_y = _ground_below(at)
	_cases.append(c)

func _ground_below(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.3, 0), at + Vector3(0, -6.0, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float((hit.position as Vector3).y) + 0.012 if not hit.is_empty() else at.y - 1.2

func _process(delta: float) -> void:
	for i in range(_cases.size() - 1, -1, -1):
		var c := _cases[i]
		c.age += delta
		if not c.resting:
			c.vel.y -= GRAVITY * delta
			var p := c.node.global_position + c.vel * delta
			c.node.rotation += c.spin * delta
			if p.y <= c.floor_y:
				p.y = c.floor_y
				if absf(c.vel.y) < 1.2:
					c.resting = true
					c.node.rotation = Vector3(0, c.node.rotation.y, PI * 0.5)      # lying on its side
				else:
					c.vel = Vector3(c.vel.x * 0.45, -c.vel.y * 0.35, c.vel.z * 0.45)      # a tinny bounce
					c.spin *= 0.5
			c.node.global_position = p
		elif c.age > LIE:
			var k := clampf(1.0 - (c.age - LIE) / 0.6, 0.0, 1.0)
			c.node.scale = Vector3.ONE * k
			if k <= 0.0:
				c.node.queue_free()
				_cases.remove_at(i)
