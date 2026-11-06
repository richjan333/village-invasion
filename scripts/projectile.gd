class_name Projectile
extends Node3D
# Slow enemy plasma bolt. Hurts the hero and villagers, stopped by the world.

var velocity := Vector3.ZERO
var damage := 8
var radius := 0.55
var life := 4.0
var color := Color(1.0, 0.25, 0.75)
var arena := false         # on the square: bolts fly in 3D, hit by distance, and the planters, sandbags and the rocket stop them

var _light: OmniLight3D    # the bolt's own light (only the first few bolts on screen get one, see LightFx)
var _halo: MeshInstance3D
var _t := randf() * TAU

func _ready() -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 10
	sm.rings = 5
	sm.material = Fx._glow_mat(color)
	mi.mesh = sm
	add_child(mi)
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.3
	hm.height = 0.6
	hm.radial_segments = 10
	hm.rings = 5
	hm.material = Fx._glow_mat(color, 0.3)
	halo.mesh = hm
	add_child(halo)
	_halo = halo
	if LightFx.take_bolt_light():
		_light = LightFx.bolt_light(color)
		add_child(_light)
	add_to_group("projectile")

func _exit_tree() -> void:
	if _light != null:
		LightFx.release_bolt_light()
		_light = null

func _process(delta: float) -> void:
	_t += delta
	var pulse := 1.0 + 0.18 * sin(_t * 22.0) + 0.08 * sin(_t * 37.0 + 1.0)
	_halo.scale = Vector3.ONE * pulse
	if _light != null:
		_light.light_energy = 2.8 * pulse * minf(1.0, life * 3.0)      # dies down as the bolt runs out of life

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var from := global_position
	var to := from + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		Fx.burst(hit.position, color, 8, 3.0, 0.06, 0.3)
		LightFx.impact(hit.position + hit.normal * 0.4, color)
		if arena:
			CrowdPerson.shock(get_tree(), hit.position, 4.5)
		var broke := Destructible.hit(hit.collider, hit.position, damage)
		if arena:
			if not broke:
				HitMarks.add(hit.position, hit.normal, true)
		elif not broke and hit.normal.z > 0.5 and hit.position.y > 0.2 and EstateDamage.in_estate(hit.position.x):
			EstateDamage.strike(hit.position, damage)
		elif not broke and Game.part2 and hit.normal.y < 0.5 and hit.position.y > 0.2:
			HitMarks.add(hit.position, hit.normal, true)      # behind the JZD and in the ship walls, covers and stairs keep the scorch of every hit
		queue_free()
		return
	global_position = to
	if not arena and to.z < 0.0 and to.z > -1.2 and FenceDamage.hit(get_tree(), to, damage):      # a miss flies on into the garden fence behind the hero
		LightFx.impact(to, color, 0.7)
		queue_free()
		return
	if not arena and EstateDamage.hit(to, velocity, damage):      # a miss flies on into the facade of an estate block
		LightFx.impact(to, color, 0.8)
		queue_free()
		return
	if not arena and Game.part2 and FacadeDamage.hit(to, velocity, damage):      # ... or into a hut, the tower, the hangar or the ship's wall
		LightFx.impact(to, color, 0.8)
		queue_free()
		return
	if not arena and _cover_absorbs(to):
		for site in get_tree().get_nodes_in_group("barricade_site"):
			if absf((site as BarricadeSite).site_x - to.x) < 1.6:
				(site as BarricadeSite).take_hit(damage)
		Fx.debris(Vector3(to.x, minf(to.y, 1.0), clampf(to.z, 0.95, Level.CAR_Z)), signf(velocity.x))
		Game.add_shake(0.06)
		LightFx.impact(to, color, 0.7)
		queue_free()
		return
	var pl := Game.player as Player
	if pl and not pl.dead and _near(pl.global_position + Vector3(0, 0.8 if not pl.crouching else 0.5, 0), radius):
		pl.take_damage(damage, "proj")
		Fx.burst(global_position, color, 10, 3.5, 0.06, 0.3)
		LightFx.impact(global_position, color, 0.9)
		queue_free()
		return
	for n in get_tree().get_nodes_in_group("npc"):
		var npc := n as Npc
		if npc and npc.can_be_hit() and _near(npc.global_position + Vector3(0, 0.8, 0), radius):
			npc.take_damage(damage)
			Fx.burst(global_position, color, 10, 3.5, 0.06, 0.3)
			LightFx.impact(global_position, color, 0.9)
			queue_free()
			return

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
