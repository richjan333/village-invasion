class_name Npc
extends StaticBody3D
# Villager. Never moves: armed ones pop out of a window / from behind a
# barricade, fire at robots in range and duck again; unarmed ones just hide.

const SHOT_DAMAGE := 7
const RANGE := 15.0
const MAX_HEALTH := 30
const MAX_AMMO := 2             # a break-action gun: two shots, then it has to be broken open and reloaded
const RELOAD_TIME := 1.5
const IDLE_DUCK := 0.35         # neighbours hunker down but always stay visible
const MAX_DUCK := 0.6
const HIT_DUCK := 0.3           # only hittable while popped up (below this)
const BUBBLE_RANGE := 9.0
const LINES := [
	"Schovej se, ty blázne, zastřelí tě!",
	"Běž do krytu, Franto, rychle!",
	"Dolů! Dolů, říkám, ať tě nezasáhnou!",
	"Do baráku, než tě sundají!",
	"Lehni si za ty pytle, ty troubo!",
	"Neblbni, nestůj tam jak tvrdej Y!",
	"Pozor, nahoře je ten dron!",
	"Zalez, já to tady jistím!",
	"Za barikádu, honem, ať tě nemusím zachraňovat!",
	"Sbal se do bezpečí, manželka ti už chystá oběd!",
]
static var bubbles_open := 0

var model_name := "villager_cap"
var armed := true
var mode := "cover"   # "window" (pops in/out of view) or "cover" (ducks behind a barricade)
var health := MAX_HEALTH
var dead := false
var facing := 1
var dormant := false
var protected := false          # behind a barricade: shots splash into the cover instead
var _ammo := MAX_AMMO
var _reload_t := 0.0
var _ejected := false
var _hinge: Node3D
var _bubbled := false
var _base := 0.0                # lifts neighbours behind a barricade so head and shoulders show above it
var _bubble_node: Node3D

var _model: Node3D
var _gun_pivot: Node3D
var _state := "idle"
var _timer := randf_range(0.2, 1.5)
var _shots_left := 0
var _target: Enemy = null
var _scan_in := randf() * 0.4
var _aim_dir := Vector2.RIGHT
var _duck := 0.0   # 0 = up, 1 = fully hidden

func setup(model: String, is_armed: bool, post_mode: String, face := 1) -> void:
	model_name = model
	armed = is_armed
	mode = post_mode
	facing = face

func _ready() -> void:
	add_to_group("npc")
	collision_layer = 8
	collision_mask = 0
	Game.npcs_total += 1
	Game.npcs_alive += 1
	_model = Art.model(model_name)
	if _model == null:
		_model = Node3D.new()
	add_child(_model)
	_model.scale.x = float(facing)
	_gun_pivot = _model.get_node_or_null("GunPivot") as Node3D
	if _gun_pivot:
		var barrel := _gun_pivot.find_child("barrel", true, false) as Node3D
		if barrel:
			_hinge = Node3D.new()
			_hinge.position = Vector3(0.62, 0, 0.0)
			_gun_pivot.add_child(_hinge)
			barrel.reparent(_hinge, true)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.8, 1.5, 0.8)
	cs.shape = b
	cs.position.y = 0.75
	add_child(cs)
	_set_duck(0.0 if mode == "stand" else IDLE_DUCK)

func can_be_hit() -> bool:
	return not dead and not dormant and not protected and _duck < HIT_DUCK

# Waiting for phase 2: invisible, untargetable and idle.
func make_protected() -> void:
	protected = true
	_base = 0.5
	_set_duck(_duck)

func set_dormant(on: bool) -> void:
	dormant = on
	visible = not on
	set_physics_process(not on)
	collision_layer = 0 if on else 8
	if on:
		remove_from_group("npc")
	else:
		add_to_group("npc")

func _set_duck(v: float) -> void:
	_duck = v
	_model.position.y = _base - 0.5 * v

func _physics_process(delta: float) -> void:
	if dead:
		return
	if mode == "stand":
		_model.scale.x = float(facing)
		return
	_timer -= delta
	_scan_in -= delta
	if _scan_in <= 0.0:
		_scan_in = 0.3
		_target = _find_target()
	var threatened := _target != null
	if armed:
		_armed_logic(delta, threatened)
	else:
		_civilian_logic(delta, threatened)
	if _gun_pivot:
		if _state == "reload":
			_animate_reload()
		else:
			_gun_pivot.rotation.z = atan2(_aim_dir.y, absf(_aim_dir.x))
			if _hinge:
				_hinge.rotation.z = lerpf(_hinge.rotation.z, 0.0, delta * 18.0)
	_model.scale.x = float(facing)
	_bubble_check()

# --- speech bubble: shouted once when the hero comes near
func _bubble_check() -> void:
	if _bubbled or mode == "stand" or Game.state != Game.State.PLAY or bubbles_open >= 2:
		return
	var pl := Game.player as Node3D
	if pl == null:
		return
	if absf(pl.global_position.x - global_position.x) < BUBBLE_RANGE and absf(pl.global_position.y - global_position.y) < 3.5:
		_bubbled = true
		say(LINES[randi() % LINES.size()])

func say(text: String, seconds := 3.6) -> void:
	bubbles_open += 1
	var root := Node3D.new()
	root.position = Vector3(0, 2.5, 0.35)
	add_child(root)
	_bubble_node = root
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	quad.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.98, 0.9)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mat.render_priority = 10
	quad.material_override = mat
	root.add_child(quad)
	var tail := MeshInstance3D.new()
	var tm := QuadMesh.new()
	tm.size = Vector2(0.2, 0.2)
	tail.mesh = tm
	tail.material_override = mat
	root.add_child(tail)
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.0055
	l.width = 360.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	l.no_depth_test = true
	l.render_priority = 11
	l.modulate = Color(0.1, 0.06, 0.04)
	l.outline_size = 0
	root.add_child(l)
	var px := ThemeDB.fallback_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, 360.0, 40)
	var sz := Vector2(minf(px.x, 360.0), px.y) * 0.0055
	qm.size = Vector2(sz.x + 0.3, sz.y + 0.2)
	tail.position = Vector3(0, -(sz.y + 0.2) / 2.0 - 0.02, 0)
	tail.rotation_degrees.z = 45.0
	root.scale = Vector3.ONE * 0.2
	var tw := create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds)
	tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(func():
		bubbles_open = maxi(bubbles_open - 1, 0)
		_bubble_node = null
		root.queue_free())

func _exit_tree() -> void:
	if is_instance_valid(_bubble_node):
		bubbles_open = maxi(bubbles_open - 1, 0)

# --- break-action reload: tilt the gun down, snap the barrel open, eject the shells, load, snap shut
func _animate_reload() -> void:
	var t := _reload_t
	var down := -1.15
	var open := -0.6
	if t < 0.3:
		var k := t / 0.3
		_gun_pivot.rotation.z = lerpf(_gun_pivot.rotation.z, down, 0.3)
		if _hinge:
			_hinge.rotation.z = lerpf(0.0, open, k)
	elif t < RELOAD_TIME - 0.25:
		_gun_pivot.rotation.z = down + sin(t * 14.0) * 0.04
		if _hinge:
			_hinge.rotation.z = open
		if not _ejected and t > 0.4:
			_ejected = true
			var at := _gun_pivot.global_position + Vector3(0.4 * facing, -0.2, 0)
			Fx.burst(at, Color(0.85, 0.2, 0.15), 4, 1.6, 0.045, 0.5)
			Fx.burst(at, Color(0.9, 0.75, 0.3), 3, 1.2, 0.035, 0.5)
			Sfx.play_at("rummage", global_position.x, -8.0, 1.6)
	else:
		var k := (t - (RELOAD_TIME - 0.25)) / 0.25
		_gun_pivot.rotation.z = lerpf(down, 0.0, clampf(k, 0.0, 1.0))
		if _hinge:
			_hinge.rotation.z = lerpf(open, 0.0, minf(k * 2.0, 1.0))

func _find_target() -> Enemy:
	var best: Enemy = null
	var best_d := RANGE
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead:
			continue
		var dx := e.global_position.x - global_position.x
		var dy := e.global_position.y - global_position.y
		var d := Vector2(dx, dy).length()
		if d < best_d and absf(dy) < 7.0:
			if absf(dx) > 0.4 and not _ray_clear(e):
				continue
			best_d = d
			best = e
	return best

func _ray_clear(e: Enemy) -> bool:
	var from := global_position + Vector3(0, 1.1, 0)
	var to := Vector3(e.global_position.x, e.aim_point().y, global_position.z)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _armed_logic(delta: float, threatened: bool) -> void:
	match _state:
		"idle":
			_set_duck(lerpf(_duck, IDLE_DUCK, delta * 6.0))
			if _ammo <= 0:
				_start_reload()
			elif threatened and _timer <= 0.0:
				_state = "peek"
				_timer = 0.35
				_shots_left = 2
		"peek":
			_set_duck(lerpf(_duck, 0.0, delta * 14.0))
			if _target and is_instance_valid(_target) and not _target.dead:
				var d := _target.aim_point() - (global_position + Vector3(0, 1.1, 0))
				_aim_dir = Vector2(d.x, d.y).normalized()
				if absf(d.x) > 0.1:
					facing = 1 if d.x > 0.0 else -1
			if _timer <= 0.0:
				if _target and is_instance_valid(_target) and not _target.dead and _ammo > 0:
					_fire()
					_ammo -= 1
					_shots_left -= 1
					_timer = 0.55
				else:
					_shots_left = 0
				if _shots_left <= 0 or _target == null or _ammo <= 0:
					_state = "duck"
					_timer = randf_range(0.7, 1.3)
		"duck":
			_set_duck(lerpf(_duck, MAX_DUCK, delta * 16.0))
			if _timer <= 0.0:
				_state = "idle"
				_timer = randf_range(0.1, 0.5)
		"reload":
			_set_duck(lerpf(_duck, 0.45, delta * 10.0))
			_reload_t += delta
			if _reload_t >= RELOAD_TIME:
				_ammo = MAX_AMMO
				_state = "idle"
				_timer = randf_range(0.1, 0.4)
				Sfx.play_at("reload", global_position.x, -9.0, 1.2)

func _start_reload() -> void:
	_state = "reload"
	_reload_t = 0.0
	_ejected = false

func _civilian_logic(delta: float, threatened: bool) -> void:
	if threatened:
		_set_duck(lerpf(_duck, MAX_DUCK, delta * 8.0))
		if _timer <= 0.0:
			_timer = randf_range(3.0, 5.0)
			_state = "peek"
	else:
		_set_duck(lerpf(_duck, 0.15, delta * 4.0))
		_timer = 1.0
	if _state == "peek":
		_set_duck(lerpf(_duck, 0.1, delta * 10.0))
		if _timer < 2.6:
			_state = "idle"

func _fire() -> void:
	var from := global_position + Vector3(0, 1.1, 0)
	if _gun_pivot:
		from = _gun_pivot.global_position
	var aim := _target.aim_point()
	aim.z = from.z
	var err := Vector3(randf_range(-0.55, 0.55), randf_range(-0.45, 0.45), 0.0)
	var dir := ((aim + err) - from).normalized()
	var end := from + dir * (RANGE + 3.0)
	# hit test against the target's circle
	var to_t := aim - from
	var along := to_t.dot(dir)
	var perp := (to_t - dir * along).length()
	var hit := along > 0.0 and perp < 0.65
	if hit and is_instance_valid(_target):
		end = from + dir * along
		_target.take_damage(SHOT_DAMAGE)
	var muzzle := from + dir * 1.0
	Fx.tracer(muzzle, end, Color(1.0, 0.9, 0.6), 0.035, 0.12)
	Fx.burst(muzzle, Color(0.9, 0.9, 0.95), 4, 1.2, 0.08, 0.5, -0.5)
	Sfx.play_at("npc_shot", global_position.x, -4.0)

func take_damage(amount: int, _kind := "") -> void:
	if dead:
		return
	health -= amount
	Fx.burst(global_position + Vector3(0, 0.9, 0), Color(1, 0.4, 0.3), 6, 3.0, 0.06, 0.3)
	if health <= 0:
		_die()
	elif armed and _state != "reload":
		_state = "duck"
		_timer = 1.0

func _die() -> void:
	dead = true
	remove_from_group("npc")
	Game.npcs_alive -= 1
	Sfx.play_at("hurt", global_position.x, -4.0, 1.2)
	Fx.burst(global_position + Vector3(0, 0.9, 0), Color(1, 0.6, 0.5), 12, 4.0, 0.08, 0.5)
	var tw := create_tween()
	tw.tween_property(_model, "rotation:z", -PI / 2.0, 0.4)
	tw.parallel().tween_property(_model, "scale", Vector3(0.01, 0.01, 0.01), 0.6)
	tw.tween_callback(func(): _model.visible = false)
	Game.say("Ztratili jsme souseda!", 1.8)
