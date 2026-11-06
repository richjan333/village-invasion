class_name JzdFinale
extends Node3D
## Owns finite reinforcements; never delegates boss waves to Part2Director.
signal started

enum State { WAIT, REVEAL, FIGHT, PAUSE, RESCUE, DONE }
## Within FIGHT: the saucer glides over the next cow (shield up), then pulls it up (shield down); PAUSE is the calm after a hit.
enum Phase { ARRIVE, LIFT }
const TRIGGER_X := 1834.0
const ENEMY_CAP := 6
const HITS_TO_DOWN := 3
const PEN_COWS_X := [1856.0, 1849.0, 1842.0]      # the saucer takes them in this order
const COW_Z := -3.6
const LIFT_HEIGHT := 7.8
const LIFT_TIME := 10.0            # slowly: a cow climbs ~0.8 m/s and hangs under the saucer until it is hit
const ARRIVE_TIME := 3.0
const PAUSE_TIME := 4.0
const SPAWN_GAP := 2.0
const WAVES := [["runner", "runner", "drone"], ["runner", "runner", "heavy"], ["runner", "runner", "drone", "drone"]]

class Hull extends StaticBody3D:
	var finale: JzdFinale
	func take_damage(_amount: int, _kind := "") -> void:
		finale.hit_saucer()

var state := State.WAIT
var stage := -1
var phase := Phase.ARRIVE
var hits := 0
var spawned_kinds: Array[String] = []
var rescued := 0
var player: Player
var director: Part2Director
var spawner: Spawner
var hud: Hud
var camera: Camera3D
var evidence: Part2Evidence
var saucer: Node3D
var gate: Node3D
var cows: Array[Node3D] = []
var _queue: Array = []
var _timer := 0.0
var _phase_timer := 0.0
var _reveal_tween: Tween
var _cow_tween: Tween
var _hull: Hull
var _covers: Array[Vector2] = []
var fx: JzdFinaleFx
## The rule is one and visible: the saucer sits in an amber shield bubble with "ŠTÍT" under it and every shot glances off, except while
## it is pulling a cow up. Then the bubble bursts, a red target ring locks on, the label says "STŘÍLEJ!" and one hit drops the cow back
## into the pen, shield up again. Three hits and the saucer leaves, smoking. Before and between stages it is shielded.
var shield_up := true
var _shield: MeshInstance3D
var _shield_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _tag: Label3D
var _clock := 0.0
var _last_deflect_msg := -9.0

func setup(p: Player, d: Part2Director, s: Spawner, h: Hud, c: Camera3D, e: Part2Evidence) -> void:
	player = p
	director = d
	spawner = s
	hud = h
	camera = c
	evidence = e
	var k := Part2Kit.new(self)
	# A readable, edge-on transport saucer (nine simple meshes, no huge mothership).
	saucer = Node3D.new()
	saucer.position = Vector3(1850, 10.5, -1.0)
	add_child(saucer)
	var ship := Art.model("jzd_saucer", false)      # assets/tripo/story/jzd_saucer.glb; the boxes below are the fallback
	if ship:
		saucer.add_child(ship)
	else:
		var sk := Part2Kit.new(saucer)
		sk.cyl(Vector3.ZERO, 5.3, 0.65, Color("526979"), false)
		var dome := sk.cyl(Vector3(0, 0.7, 0), 2.7, 1.1, Color("88aaa9"), false)
		(dome.mesh as CylinderMesh).top_radius = 1.2
		sk.cyl(Vector3(0, -0.45, 0), 2, 0.22, Color("81ffe0"), false, Color("50e8d5"), 1.5)
		for x in [-4, -2, 0, 2, 4]:
			sk.box(Vector3(x, 0, 4.1), Vector3(0.5, 0.14, 0.15), Color("b6ffde"), Color("72ffd8"), 1.5)
		Art.merge_static(saucer, [])
	_hull = Hull.new()
	_hull.finale = self
	_hull.collision_layer = 4
	_hull.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(10.6, 2.0, 3.5)
	cs.shape = shape
	_hull.add_child(cs)
	saucer.add_child(_hull)
	_build_shield()
	fx = JzdFinaleFx.new()
	add_child(fx)
	fx.setup(self)
	# The pen: a low rail fence (the cows stay visible over it) with a gate in the middle; scenery only, no layer-4 target on cows or rails.
	var fence := Node3D.new()
	fence.name = "Pen"
	add_child(fence)
	var fk := Part2Kit.new(fence)
	var rail := Color("a58a63")
	var x0 := 1838.5
	var x1 := 1860.5
	var zf := -1.6
	var zb := -6.4
	for x in range(int(x0), int(x1) + 1, 2):
		for z in [zf, zb]:
			fk.box(Vector3(x, 0.65, z), Vector3(0.18, 1.3, 0.18), rail)
	for z in [-2.4, -3.2, -4.0, -4.8, -5.6]:
		for x in [x0, x1]:
			fk.box(Vector3(x, 0.65, z), Vector3(0.18, 1.3, 0.18), rail)
	for y in [0.45, 0.95]:
		fk.box(Vector3((x0 + x1) * 0.5, y, zb), Vector3(x1 - x0, 0.1, 0.08), rail)
		for x in [x0, x1]:
			fk.box(Vector3(x, y, (zf + zb) * 0.5), Vector3(0.08, 0.1, zf - zb), rail)
		for seg in [[x0, 1847.0], [1851.0, x1]]:
			fk.box(Vector3((seg[0] + seg[1]) * 0.5, y, zf), Vector3(seg[1] - seg[0], 0.1, 0.08), rail)
	Art.merge_static(fence, [])
	gate = Node3D.new()
	gate.position = Vector3(1849.0, 0, zf)
	add_child(gate)
	var gk := Part2Kit.new(gate)
	for y in [0.45, 0.95]:
		gk.box(Vector3(0, y, 0), Vector3(4.0, 0.1, 0.08), Color("c2a679"))
	for x in [-2.0, 0.0, 2.0]:
		gk.box(Vector3(x, 0.65, 0), Vector3(0.12, 1.3, 0.12), Color("c2a679"))
	Art.merge_static(gate, [])
	for i in 3:
		var cow := k.prop("cow2" if i == 1 else "cow", Vector3(PEN_COWS_X[i], 0, COW_Z), 0.9, 0, false)
		if cow:
			Art.merge_static(cow, [])
			cows.append(cow)
	k.label("POSLEDNÍ SVOZ\nTalíř bere krávy z ohrady jednu po druhé.\nKdyž tahá, nemá štít – tehdy střílej. Tři zásahy.", Vector3(1840, 4.2, -1), 58, 0.004, Color("c0ffdf"))
	# Real cover in the hero's firing plane, with two approaches per node.
	for x in [1841, 1858, 1872, 1888, 1902, 1918]:
		k.box(Vector3(x, 0.55, 1.5), Vector3(3, 1.1, 0.8), Color("a3aaa0"))
		k.solid(Vector3(x, 0.55, 1.5), Vector3(3, 1.1, 0.8))
		var span := Vector2(Part2.world_x(x - 1.5), Part2.world_x(x + 1.5))      # Game.covers are in world x
		if not Game.covers.has(span):
			Game.covers.append(span)
			_covers.append(span)

func _build_shield() -> void:
	_shield = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 6.4
	sph.height = 12.8
	sph.radial_segments = 32
	sph.rings = 16
	_shield.mesh = sph
	_shield.scale = Vector3(1.0, 0.42, 1.0)
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_mat.albedo_color = Color(1.0, 0.66, 0.22, 0.22)
	_shield_mat.rim_enabled = false
	_shield.material_override = _shield_mat
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	saucer.add_child(_shield)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 6.2
	torus.outer_radius = 6.7
	torus.rings = 48
	torus.ring_segments = 6
	_ring.mesh = torus
	_ring.rotation.x = PI / 2.0      # faces the camera: a sight ring around the saucer
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.no_depth_test = true
	_ring_mat.albedo_color = Color(1.0, 0.25, 0.2, 0.9)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	saucer.add_child(_ring)
	_tag = Label3D.new()
	_tag.font_size = 64
	_tag.pixel_size = 0.012
	_tag.outline_size = 14
	_tag.outline_modulate = Color(0.08, 0.04, 0.02)
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.shaded = false
	_tag.position = Vector3(0, -3.4, 2.0)
	_tag.visible = false
	saucer.add_child(_tag)

func escorts_left() -> int:
	return _queue.size() + _alive()

## True while the saucer is pulling a cow up: the only time its shield is down.
func lifting() -> bool:
	return state == State.FIGHT and phase == Phase.LIFT

func _set_shield(up: bool) -> void:
	if up == shield_up:
		return
	shield_up = up
	_shield.visible = up
	_ring.visible = not up
	if up:
		_shield.scale = Vector3(0.2, 0.08, 0.2)
		create_tween().tween_property(_shield, "scale", Vector3(1.0, 0.42, 1.0), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	# the bubble bursts: flash, shards, a jolt, and everyone says it at once
	Fx.flash(saucer.global_position, Color(1.0, 0.7, 0.3), 7.0, 0.25)
	Fx.burst(saucer.global_position, Color(1.0, 0.75, 0.35), 26, 9.0, 0.08, 0.7, 2.5)
	Game.add_shake(0.3)
	Sfx.play("zap", -4.0, 0.7)
	hud.set_objective("Táhne krávu %d/3 — ŠTÍT JE DOLE! Střílej do talíře!" % (stage + 1))
	hud.show_hint("TÁHNE KRÁVU – štít je dole. Teď střílej do talíře (červený kruh)!", 4.0)
	Game.say("Teta Boženka: Kájo, teď! Dokud ji táhne, nemá štít, pal!" if stage == 0 else "Teta Boženka: Zase tahá! Teď, Kájo!", 2.6)

func _update_shield(delta: float) -> void:
	_clock += delta
	if _tag == null:
		return
	var showing := state in [State.REVEAL, State.FIGHT, State.PAUSE]
	_tag.visible = showing
	if not showing:
		_shield.visible = false
		_ring.visible = false
		return
	_set_shield(not lifting())
	_shield.visible = shield_up
	if shield_up:
		_shield_mat.albedo_color.a = 0.16 + 0.07 * sin(_clock * 5.0) + 0.04 * sin(_clock * 21.0)
		_tag.modulate = Color("ffc46a")
		_tag.text = "ŠTÍT\nčeká, až začne tahat" if state == State.FIGHT else "ŠTÍT"
	else:
		var blink := 0.5 + 0.5 * sin(_clock * 9.0)
		_ring_mat.albedo_color.a = 0.55 + 0.4 * blink
		_ring.scale = Vector3.ONE * (1.0 + 0.05 * blink)
		_tag.modulate = Color(1.0, 0.35 + 0.4 * blink, 0.3)
		_tag.text = "STŘÍLEJ!"

func _process(delta: float) -> void:
	_update_shield(delta)

func _physics_process(delta: float) -> void:
	if not Game.part2 or Game.state != Game.State.PLAY or player.dead:
		return
	advance(delta)

func advance(delta: float) -> void:
	match state:
		State.WAIT:
			if JzdTower.active:
				return      # the v2 route replaces this finale (grey box, not built yet)
			if Part2.route_x(player.global_position.x) >= TRIGGER_X and not director.is_fighting() and _alive() == 0:
				start()
		State.REVEAL:
			_timer -= delta
			if _timer <= 0:
				_begin_stage(0)
		State.FIGHT:
			_timer -= delta
			if not _queue.is_empty() and _timer <= 0 and _alive() < ENEMY_CAP:
				_spawn_next()
			if phase == Phase.ARRIVE:
				_phase_timer -= delta
				if _phase_timer <= 0:
					_start_lift()
		State.PAUSE:
			_timer -= delta
			if _timer <= 0:
				_begin_stage(stage + 1)

# The saucer takes the hit only while it pulls a cow; otherwise the shield turns the shot away.
func hit_saucer() -> void:
	if lifting():
		_hit()
	else:
		AbductionBeam.deflect(saucer.global_position + Vector3(0, -1, 3))
		var tw := create_tween()      # the bubble flares where it was hit
		tw.tween_property(_shield_mat, "albedo_color:a", 0.6, 0.05)
		tw.tween_property(_shield_mat, "albedo_color:a", 0.2, 0.3)
		if _clock - _last_deflect_msg > 2.5:
			_last_deflect_msg = _clock
			Game.say("Kája: Odráží se to! Střílet musím, až bude tahat krávu." if state == State.FIGHT else "Kája: Má štít. Musím počkat.", 2.2)

func _hit() -> void:
	hits += 1
	var cow := cows[stage]
	Fx.explosion(saucer.global_position + Vector3(0, -0.6, 2.0), Color(1.0, 0.65, 0.3), 0.6)
	Fx.burst(saucer.global_position + Vector3(0, -0.6, 2.0), Color(0.9, 0.95, 1.0), 14, 6.0, 0.05, 0.5, 3.0)
	Game.add_shake(0.35)
	Sfx.play_at("hit", saucer.global_position.x, -6)
	_float_text("ZÁSAH %d/%d" % [hits, HITS_TO_DOWN], Color("ffd9a0"))
	fx.on_saucer_hit(hits)
	fx.on_lift_end()
	if hits < HITS_TO_DOWN:
		var tw := create_tween()
		tw.tween_property(saucer, "scale", Vector3.ONE * 1.06, 0.06)
		tw.tween_property(saucer, "scale", Vector3.ONE, 0.2)
	if hits >= HITS_TO_DOWN:
		_downed()
		return
	# the saucer lets go: the cow drops back into the pen, the shield closes and the saucer rests before the next one
	state = State.PAUSE
	_timer = PAUSE_TIME
	_drop(cow)
	_set_shield(true)
	hud.set_objective("Zásah %d/3! Kráva padá zpátky do ohrady, talíř kouří a jde pro další." % hits)
	Game.say("Kája: Pustil ji! Ještě %s." % ("dvakrát" if hits == 1 else "jednou"), 2.4)

func _drop(cow: Node3D) -> void:
	if _cow_tween:
		_cow_tween.kill()
	var tw := create_tween()
	tw.tween_property(cow, "position:y", 0.0, 0.5 + cow.position.y * 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		rescued += 1
		fx.on_cow_landed(cow))

# The third hit: smoke, a cow back on the ground and the escort without its orders; the saucer limps off toward the mothership.
func _downed() -> void:
	_queue.clear()
	for e in get_tree().get_nodes_in_group("enemy"):
		e.take_damage(9999)      # without the saucer's control the escort collapses
	rescue()      # lets the last cow down as well

# Dev (`--finale=stage2|stage3|rescue`): skip the earlier stages without playing them. Stage 1 is simply the normal start.
func debug_jump(target: String) -> void:
	if state == State.WAIT:
		start()
	var index := {"stage2": 1, "stage3": 2}.get(target, -1) as int
	if index >= 0:
		hits = index
		rescued = index
		if _reveal_tween:
			_reveal_tween.kill()
		for i in index:
			fx.on_saucer_hit(i + 1)
		_begin_stage(index)
	elif target == "rescue":
		hits = HITS_TO_DOWN
		rescue()

func _alive() -> int:
	return get_tree().get_nodes_in_group("enemy").size()

func start() -> void:
	started.emit()
	state = State.REVEAL
	director.set_physics_process(false)
	spawner.active = false
	_timer = 8.0
	camera.distance = 21.0
	hud.set_objective("Poslední svoz: talíř bere krávy z ohrady. Střílej do něj, když jednu táhne nahoru.")
	Game.say("Teta Boženka: Kájo, to je on! Bere mi krávy jednu po druhé – sestřel ho!", 4.5)
	hud.show_hint("Talíř má ŠTÍT. Spadne mu, jen když táhne krávu nahoru – tehdy střílej (3 zásahy).", 8.0)
	get_tree().create_timer(5.2).timeout.connect(_recognition_line)
	# Live abduction has no failure timer: the cow simply hangs under the saucer until it is hit.
	fx.on_start()

func _begin_stage(index: int) -> void:
	stage = index
	state = State.FIGHT
	phase = Phase.ARRIVE
	_phase_timer = ARRIVE_TIME
	_queue.append_array(WAVES[index])
	_timer = 0.7
	_set_shield(true)
	var cow := cows[index]
	hud.set_objective("Poslední svoz: kráva %d/3 — počkej, až ji talíř začne tahat, a pal." % (index + 1))
	if index == 0:
		Game.say("Doprovod přilétá zprava i zleva! Střílet do talíře se dá, až bude tahat krávu.", 2.8)
	if _reveal_tween:
		_reveal_tween.kill()
	_reveal_tween = create_tween()
	_reveal_tween.tween_property(saucer, "position:x", cow.position.x, ARRIVE_TIME * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _start_lift() -> void:
	phase = Phase.LIFT
	var cow := cows[stage]
	fx.on_lift_start(cow)
	if _cow_tween:
		_cow_tween.kill()
	_cow_tween = create_tween()
	_cow_tween.tween_property(cow, "position:y", LIFT_HEIGHT, LIFT_TIME).set_trans(Tween.TRANS_SINE)

# A line of text that rises over the saucer and fades: the feedback of a hit.
func _float_text(text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 44
	l.pixel_size = 0.008
	l.outline_size = 10
	l.modulate = color
	l.outline_modulate = Color(0.1, 0.05, 0.02)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	l.no_depth_test = true
	l.position = saucer.global_position + Vector3(0, -2.4, 1.2)
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.4, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tw.chain().tween_callback(l.queue_free)

func _spawn_next() -> void:
	var kind: String = _queue.front()
	var side := 1.0 if spawned_kinds.size() % 2 == 0 else -1.0
	var cx: float = spawner.camera.global_position.x
	var before := spawner._spawned
	spawner._spawn_at(kind, cx + side * (spawner._half_w() + 3.5))
	if spawner._spawned == before:
		spawner._spawn_at(kind, cx - side * (spawner._half_w() + 3.5))
	if spawner._spawned > before:
		spawned_kinds.append(kind)
		_queue.pop_front()
		_timer = SPAWN_GAP
		return
	_timer = 0.9 # retry a blocked/off-floor spawn; never silently lose a reinforcement

# What Kája recognises when the light comes on: the latest clue he has found says what it is that he sees (the clues are the causal chain of the part).
const RECOGNITION := {
	"d4": "Kája: Tohle je ten stroj z Hajného fotky. Kužel a krávy v něm.",
	"d3": "Kája: Spálený kruh, stopy jen dovnitř… tohle ho vypálilo.",
	"d2": "Kája: Tohle vysálo továrně proud ve tři dvanáct. Příčina: nad.",
	"d1": "Kája: Tak takhle ta konev přistála. Pustili ji shora.",
}
# The finished chain, one fragment per clue found (the conclusion of the part is built from what the player really collected).
const RECAP := {
	"d1": "konev dopadla na střechu shora",
	"d2": "elektroměr: špička ve tři dvanáct a pak nula, příčina nad",
	"d3": "spálený kruh se stopami jen dovnitř",
	"d4": "Hajného fotka s kuželem a krávami v něm",
}
# What the Committee makes of the report, by the number of clues in the folder (design doc § 4); 5/5 comes with the whole conversation.
const REPORT_EDIT := {
	"low": "Dobytek vyslán na zahraniční stáž. Plán splněn.",
	"mid": "Zaznamenán mimořádný pohyb dobytka směrem vzhůru. Příčina vyšetřována.",
	"full": "Dobytek odvezen mimozemskou technikou.",
}
var _skip := false
var _epilogue_running := false

func _input(event: InputEvent) -> void:
	if _epilogue_running and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_skip = true

# Real-time wait that Enter / Space cuts short (the epilogue is a cutscene).
func _pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until and not _skip:
		await get_tree().process_frame

func _recognition_line() -> void:
	if state != State.REVEAL and state != State.FIGHT:
		return
	for id in ["d4", "d3", "d2", "d1"]:
		if id in evidence.found:
			Game.say(String(RECOGNITION[id]), 4.5)
			return
	Game.say("Kája: Tak tohle je ta zahraniční stáž?", 4.0)

func recap_text() -> String:
	var parts: Array[String] = []
	for id in ["d1", "d2", "d3", "d4"]:
		if id in evidence.found:
			parts.append(String(RECAP[id]))
	if parts.is_empty():
		return "Kája: Důkazy jsem minul, ale tohle mi stačí. Vidím to na vlastní oči."
	return "Kája: %s – a teď to vidím na vlastní oči. Všechno do sebe zapadá." % "; ".join(parts)

# 0-2 clues in the folder: the absurd edit, 3-4: "under investigation", all five: the truth, which the Committee then refuses to write down.
func report_edit(count: int) -> String:
	if count >= 5:
		return String(REPORT_EDIT["full"])
	return String(REPORT_EDIT["mid"] if count >= 3 else REPORT_EDIT["low"])

func rescue() -> void:
	state = State.RESCUE
	hud.set_objective("Tři krávy zachráněny. Talíř odlétá a kouří.")
	evidence._layer.hide() # keep the folder clear of the longer cinematic captions and cards
	_skip = false
	if _cow_tween:
		_cow_tween.kill()
	if _reveal_tween:
		_reveal_tween.kill()
	_hull.set_deferred("collision_layer", 0)
	fx.on_rescue()
	player.invulnerable = true
	player.locked = true      # the epilogue is a cutscene (Enter / Space skip it)
	camera.focus_active = true
	camera.focus_pos = Vector2(Part2.world_x(1850.0), 4.3)
	camera.focus_dist = 22
	var tw := create_tween()
	tw.tween_property(gate, "position:y", 4.5, 1.5)
	for cow in cows:
		tw.parallel().tween_property(cow, "position:y", 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		rescued = cows.size()
		fx.on_cow_landed(cows[2])
		fx.on_cows_walk()
		fx.on_depart()
		Game.say("Kája: Oni je… odvážejí.", 3.4))
	for i in cows.size():
		tw.parallel().tween_property(cows[i], "position", Vector3(1824 - i * 2, 0, -1.8 - i * 0.7), 5.0).set_trans(Tween.TRANS_SINE)
	# the damaged saucer climbs toward the silhouette that hangs over the farm: it reports in
	tw.parallel().tween_property(saucer, "position", Vector3(1866, 24, -43), 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(saucer, "scale", Vector3.ONE * 0.25, 6.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_epilogue)

# The answer from above, the verdict of the Committee: Radio, milkmaid, Kája's conclusion built from the clues, the question that remains.
func _epilogue() -> void:
	_epilogue_running = true
	hud.show_hint("Enter / mezerník – přeskočit závěrečný rozhovor", 35.0)
	_signal_pulse(Vector3(1866, 24, -43))
	Game.say("Rozhlas: Díky rozhodnému zásahu se stav dobytka zvýšil z nuly na tři sta procent.", 4.2)
	await _pause(1.6)
	_answer_from_the_clouds()
	_frame_dialogue()
	await _pause(3.0)
	Game.say("Teta Boženka: Tři? Kájo, ráno jich bylo osmdesát!", 3.4)
	await _pause(3.8)
	var recap := recap_text()
	var reading_time := clampf(recap.length() / 22.0, 4.0, 14.0)
	Game.say(recap, reading_time)
	await _pause(reading_time + 0.4)
	Game.say("Kája: Krávy unášejí mimozemšťané.", 3.0)
	await _pause(3.3)
	Game.say("Teta Boženka: No jo, ale proč zrovna krávy?", 3.2)
	await _pause(3.6)
	Game.say("Kája: …Tohle je dobrá otázka.", 2.8)
	await _pause(3.0)
	Game.say("Teta Boženka: Pojď sem, ať tě obejmu, hrdino. A pak mi pomůžeš podojit ty tři.", 3.6)
	await _pause(3.9)
	await _finish()

# The talk with his aunt Boženka: Kája steps over to her window and the camera frames both of them, so the speakers are on screen together.
func _frame_dialogue() -> void:
	var bx := 1814.6
	var tw := create_tween()
	tw.tween_property(player, "global_position:x", Part2.world_x(bx + 5.5), 1.2).set_trans(Tween.TRANS_SINE)
	player.facing = -1
	camera.focus_pos = Vector2(Part2.world_x(bx + 2.7), 1.8)
	camera.focus_dist = 11

# The damaged saucer sends its position: three rings spread over the farm.
func _signal_pulse(at: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.5, 1.0, 0.85, 0.8)
	mat.no_depth_test = true
	for i in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.9
		torus.outer_radius = 1.0
		ring.mesh = torus
		ring.material_override = mat.duplicate()
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = at
		ring.rotation.x = PI / 2.0
		ring.scale = Vector3.ONE * 0.2
		add_child(ring)
		var t := ring.create_tween()
		t.tween_interval(i * 0.7)
		t.tween_property(ring, "scale", Vector3.ONE * 9.0, 2.2).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(ring.material_override, "albedo_color:a", 0.0, 2.2)
		t.tween_callback(ring.queue_free)
	Sfx.play("zap", -6.0, 0.5)

# Something answers over the clouds: two more dark silhouettes slide into the sky (the existing mothership model), and from several places it lows.
func _answer_from_the_clouds() -> void:
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color(0.03, 0.04, 0.07, 0.0)
	var n := 0
	for e in [[Vector3(1818, 31, -86), 1.5], [Vector3(1915, 36, -102), 1.9]]:
		var ship := Art.model("mothership", false)
		if ship == null:
			continue
		n += 1
		ship.name = "EpilogueShip%d" % n
		ship.position = e[0] + Vector3(-18, 6, 0)
		ship.scale = Vector3.ONE * float(e[1])
		add_child(ship)
		_shade_all(ship, shade)
		var t := ship.create_tween().set_parallel(true)
		t.tween_property(ship, "position", e[0], 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var fade := create_tween()
	fade.tween_property(shade, "albedo_color:a", 0.92, 3.0)
	# lowing from several places (the cows are gone; the sound comes from the empty yards)
	for i in 4:
		var x := 1790.0 + i * 38.0
		var label := Label3D.new()
		label.text = "Búúúú…"
		label.font_size = 40
		label.pixel_size = 0.007
		label.modulate = Color(0.9, 0.85, 0.7, 0.0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.shaded = false
		label.position = Vector3(x, 3.2 + (i % 2) * 1.2, -3.0)
		add_child(label)
		var lt := label.create_tween()
		lt.tween_interval(i * 0.55)
		lt.tween_property(label, "modulate:a", 1.0, 0.4)
		lt.tween_interval(1.6)
		lt.tween_property(label, "modulate:a", 0.0, 0.8)
		lt.tween_callback(label.queue_free)

func _shade_all(n: Node, mat: Material) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_override = mat
	for c in n.get_children():
		_shade_all(c, mat)

func _finish() -> void:
	# Record the eyewitness evidence only after the actual rescue.
	if not "d5" in evidence.found:
		for clue in evidence._clues:
			if clue.id == "d5":
				evidence._collect(clue)
	camera.focus_active = false
	var count := evidence.found.size()
	var edit := report_edit(count)
	var detail := "ÚV po úpravě: „%s“" % edit
	if count >= 5:
		detail += "\nPředseda: „Tohle nemůžeme zapsat.“\nTajemník: „Pak ji upravíme.“\nZapisovatelka: „…Už jsem to napsala.“"
	await hud.card_in("Zpráva pro ÚV", "Kája: „Krávy unášejí mimozemšťané.“", detail, 0.8, 4.0 if count >= 5 else 3.0)
	await _pause(5.5 if count >= 5 else 3.8)
	await hud.card_out(0.4)
	state = State.DONE
	_epilogue_running = false
	player.locked = false
	Game.set_state(Game.State.WIN)
	Sfx.play("win", -8)
	# Covers the generic part-one win screen without changing shared Hud.
	hud.card_in("2. část – KONEC", "Krávy nalezeny. Většina mimo katastr.", end_summary(), 0.6, 3.2)

func end_summary() -> String:
	var marks := PackedStringArray()
	for id in ["d1", "d2", "d3", "d4", "d5"]:
		marks.append("%s %s" % [id.to_upper(), "[x]" if id in evidence.found else "[ ]"])
	var text := "Zachráněny 3 krávy. Zbytek stáda mimo katastr.\nTAJNÉ – MLÉKO: %d/5   %s" % [evidence.found.size(), "  ".join(marks)]
	if evidence.found.size() >= 5:
		text += "\nPlná zpráva odemkla Kájův komentář ke 3. části: „Zítra se zeptám, proč zrovna krávy.“"
	return text + "\n\nEnter – pokračovat 3. částí"

func _exit_tree() -> void:
	for span in _covers:
		Game.covers.erase(span)
