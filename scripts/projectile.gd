class_name Projectile
extends Node3D
# Slow enemy plasma bolt. Hurts the hero and villagers, stopped by the world.

var velocity := Vector3.ZERO
var damage := 8
var radius := 0.55
var life := 4.0
var color := Color(1.0, 0.25, 0.75)
var arena := false         # on the square: bolts fly in 3D, hit by distance, and the planters, sandbags and the rocket stop them

var _light: OmniLight3D    # the bolt's own light (only the first few bolts on screen get one, see LightFx), made once and switched on/off
var _has_light := false
var _vis: MeshInstance3D   # the plasma billboard (PlasmaFx), one shared mesh + material for every bolt
var _t := randf() * TAU
var _released := false

const POOL_MAX := 24
static var _pool: Array[Projectile] = []

# A bolt from the pool (or a new one): set damage, velocity, colour and the rest, add it to the scene, then set its position.
static func make() -> Projectile:
	while not _pool.is_empty():
		var p: Projectile = _pool.pop_back()
		if is_instance_valid(p) and not p.is_inside_tree():
			p._reset()
			return p
	return Projectile.new()

func _init() -> void:
	_vis = PlasmaFx.make_bolt_visual()
	add_child(_vis)

func _reset() -> void:
	velocity = Vector3.ZERO
	damage = 8
	radius = 0.55
	life = 4.0
	color = Color(1.0, 0.25, 0.75)
	arena = false

func _enter_tree() -> void:
	_released = false
	_t = randf() * TAU
	set_physics_process(true)
	PlasmaFx.style_bolt(_vis, color, velocity, randf())
	_vis.visible = "--no-fx-bolts" not in OS.get_cmdline_user_args()
	if LightFx.take_bolt_light():
		_has_light = true
		if _light == null:
			_light = LightFx.bolt_light(color)
			add_child(_light)
		_light.light_color = color
		_light.visible = true
	elif _light != null:
		_light.visible = false
	add_to_group("projectile")

func _exit_tree() -> void:
	if _has_light:
		LightFx.release_bolt_light()
		_has_light = false

# Instead of queue_free: the bolt leaves the scene and waits in the pool for the next shot.
func _release() -> void:
	if _released:
		return
	_released = true
	set_physics_process(false)
	_vis.visible = false
	if _light != null:
		_light.visible = false
	_detach.call_deferred()

func _detach() -> void:
	var par := get_parent()
	if par != null:
		par.remove_child(self)
	if _pool.size() < POOL_MAX:
		_pool.append(self)
	else:
		queue_free()

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		_release()
		return
	_t += delta
	if life < 0.35:
		_vis.set_instance_shader_parameter("fade", life / 0.35)      # the bolt dies down as it runs out of life
	if _has_light:
		var pulse := 1.0 + 0.18 * sin(_t * 22.0) + 0.08 * sin(_t * 37.0 + 1.0)
		_light.light_energy = 2.8 * pulse * minf(1.0, life * 3.0)
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		PlasmaFx.impact(hit.position + hit.normal * 0.05, hit.normal, color)
		LightFx.impact(hit.position + hit.normal * 0.4, color)
		if arena:
			CrowdPerson.shock(get_tree(), hit.position, 4.5)
		var broke := Destructible.hit(hit.collider, hit.position, damage)
		if arena:
			if not broke:
				HitMarks.add(hit.position, hit.normal, true)
		elif not broke and hit.normal.z > 0.5 and hit.position.y > 0.2 and EstateDamage.in_estate(hit.position.x):
			EstateDamage.strike(hit.position, damage)
		elif not broke:
			_scorch(hit.position, hit.normal)      # the ground, a wall, cover or a stair: every hit leaves a scorch
		_release()
		return
	global_position = to
	if not arena and to.y < 0.0:      # no collider under the bolt (the ground beyond the hero's plane): it still burns into the ground
		var gp := Vector3(to.x, 0.02, to.z)
		PlasmaFx.impact(gp + Vector3.UP * 0.05, Vector3.UP, color)
		LightFx.impact(gp + Vector3.UP * 0.4, color)
		_scorch(gp, Vector3.UP)
		_release()
		return
	if not arena and to.z < 0.0 and to.z > -1.2 and FenceDamage.hit(get_tree(), to, damage):      # a miss flies on into the garden fence behind the hero
		PlasmaFx.impact(to, -velocity, color, 0.7)
		LightFx.impact(to, color, 0.7)
		_release()
		return
	if not arena and HouseDamage.hit(to, velocity, damage, color):      # ... or into the front of a family house
		PlasmaFx.impact(to, -velocity, color, 0.8)
		LightFx.impact(to, color, 0.8)
		_release()
		return
	if not arena and EstateDamage.hit(to, velocity, damage):      # a miss flies on into the facade of an estate block
		PlasmaFx.impact(to, -velocity, color, 0.8)
		LightFx.impact(to, color, 0.8)
		_release()
		return
	if not arena and Game.part2 and FacadeDamage.hit(to, velocity, damage):      # ... or into a hut, the tower, the hangar or the ship's wall
		PlasmaFx.impact(to, -velocity, color, 0.8)
		LightFx.impact(to, color, 0.8)
		_release()
		return
	if not arena and _cover_absorbs(to):
		for site in get_tree().get_nodes_in_group("barricade_site"):
			if absf((site as BarricadeSite).site_x - to.x) < 1.6:
				(site as BarricadeSite).take_hit(damage)
		Fx.debris(Vector3(to.x, minf(to.y, 1.0), clampf(to.z, 0.95, Level.CAR_Z)), signf(velocity.x))
		Game.add_shake(0.06)
		PlasmaFx.impact(to, -velocity, color, 0.7)
		LightFx.impact(to, color, 0.7)
		_release()
		return
	var pl := Game.player as Player
	if pl and not pl.dead and _near(pl.global_position + Vector3(0, 0.8 if not pl.crouching else 0.5, 0), radius):
		pl.take_damage(damage, "proj")
		PlasmaFx.impact(global_position, -velocity, color, 0.9)
		LightFx.impact(global_position, color, 0.9)
		_release()
		return
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as Npc
		if npc and npc.can_be_hit() and _near(npc.global_position + Vector3(0, 0.8, 0), radius):
			npc.take_damage(damage)
			PlasmaFx.impact(global_position, -velocity, color, 0.9)
			LightFx.impact(global_position, color, 0.9)
			_release()
			return

# A burnt patch where a bolt hit something solid: dark scorch with a faint plasma tint, bigger on the ground.
func _scorch(pos: Vector3, normal: Vector3) -> void:
	var dark := Color(0.07, 0.06, 0.06, 0.92).lerp(Color(color.r, color.g, color.b, 0.92), 0.12)
	HitMarks.add(pos, normal, true, dark, 1.4 if normal.y > 0.5 else 1.0)

func _near(p: Vector3, r: float) -> bool:
	var d := global_position - p
	if arena:
		return d.length() < r
	return Vector2(d.x, d.y).length() < r

# A barricade eats bolts that would reach the hero (while he is in cover) or a neighbour crouching behind it.
func _cover_absorbs(p: Vector3) -> bool:
	if p.y > 1.35:
		return false
	var c := Game.cover_range_at(p.x, 0.0)
	if c == Vector2.ZERO:
		return false
	var pl := Game.player as Player
	if pl and pl.covered and pl.global_position.x >= c.x - 0.3 and pl.global_position.x <= c.y + 0.3:
		return true
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as Npc
		if npc and npc.protected and not npc.dead and npc.global_position.x >= c.x - 0.3 and npc.global_position.x <= c.y + 0.3:
			return true
	return false
