extends Node
# Fanda under the overturned trailer: lying on his back in the straw with a bottle, drunk as a lord (opilý jak Dán). He sways, hiccups, sings
# off-key, now and then tries to sit up and flops back, and shouts nonsense at whoever walks past. Empty bottles all around him.
# A live StageActor (no collision, not in any combat group), asleep when the hero is far away.
const LINES := [
	"Já tu nejsem! Nikdo tu není!",
	"Hic… To není dobytek! To je… zá-základní prostředek!",
	"Nestřílejte, já jsem z družstva! Myslím…",
	"Kdo parkuje ten talíř na mý mezi?!",
	"Ještě jednu a jdu domů… hic. Kde je domů?",
	"Soudruhu, máte propustku na ty létající věci?",
	"Traktor nechte! Je v něm rum!",
	"Hlásím, že hlásím! Nebo ne? Hic!",
	"Ono to svítilo! Já to říkal! Nebo kdo?",
	"Ta kráva… mi zamávala. Kopytem. Z nebe.",
	"Země se točí. Dneska nějak… víc.",
	"Pšenice je… zelená. Já jsem… taky zelenej. Hic.",
]
const SONGS := [
	"♪ Ta naše… ta naše mez… lalala… hic ♪",
	"♪ Kravičky… kravičky mý… kam jste… odletěly… ♪",
	"♪ Rum a čaj… a čaj a rum… hic… a rum ♪",
]
const GET_UP := ["Já vstanu… hned… teď…", "Hop! …ne. Zítra.", "Kdo mi… přišpendlil zem?"]
const KAJA := "Kájo! Kájo, ty seš… dva! Proč seš dva? Hic!"
const INTERACT_LINES := [
	"Franta: Já nejsem opilej, já se jen opírám o povoz.",
	"Franta: Ufouni? Ty mi dluží za ten sud.",
	"Franta: Kájo, povoz stojí. To já se trochu houpám."
]
const RANGE := 15.0
const LIE := -70.0
var actor: StageActor
var _t := 2.0
var _clock := 0.0
var _last := -1
var _greeted := false
var _lift := 0.0        # 0 = flat in the straw, 1 = half sitting up (a failed attempt to get up)
var _hic := 4.0
var _interact_line := 0

static func attach(parent: Node, at: Vector3) -> Node:
	var f := new()
	f.name = "FandaDrunk"
	parent.add_child(f)
	var a := StageActor.create(parent, "villager_cap", at, 0.0, "fanda")
	a.rotation_degrees.z = LIE      # on his back under the high side of the bed
	a.busy = true
	a.face(1.0)
	f.actor = a
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3f6b3a")
	mat.roughness = 0.35
	# one bottle in the hand side, the rest empty and scattered around the straw
	var spots := [[Vector3(0.9, 0.12, 0.45), Vector3(0, 0, 80)], [Vector3(-1.4, 0.07, 0.7), Vector3(90, 30, 0)],
		[Vector3(1.6, 0.07, -0.3), Vector3(0, 70, 90)], [Vector3(-0.4, 0.16, 1.1), Vector3.ZERO], [Vector3(2.2, 0.07, 0.6), Vector3(90, -40, 0)]]
	for s in spots:
		var bottle := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.035
		m.bottom_radius = 0.06
		m.height = 0.32
		bottle.mesh = m
		bottle.material_override = mat
		bottle.position = at + (s[0] as Vector3)
		bottle.rotation_degrees = s[1]
		parent.add_child(bottle)
	return f

func _process(delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(Game.player):
		return
	var d := (Game.player as Node3D).global_position.distance_to(actor.global_position)
	if d > RANGE + 10.0:
		return
	_clock += delta
	# the whole body rolls from side to side like a boat; a failed attempt to sit up lifts it for a moment
	actor.rotation_degrees.z = LIE + _lift * 38.0 + sin(_clock * 1.25) * 7.0 + sin(_clock * 2.9) * 2.0
	actor.rotation_degrees.x = sin(_clock * 0.8) * 5.0
	if d > RANGE:
		return
	_hic -= delta
	if _hic <= 0.0:
		_hic = randf_range(3.0, 6.0)
		_hiccup()
	if not _greeted and absf((Game.player as Node3D).global_position.x - actor.global_position.x) < 4.0:
		_greeted = true
		_t = 4.0
		_speak(KAJA)
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = randf_range(5.0, 8.0)
	var roll := randf()
	if roll < 0.22:
		_try_get_up()
	elif roll < 0.42:
		_speak(SONGS[randi() % SONGS.size()])
	else:
		var i := randi() % LINES.size()
		if i == _last:
			i = (i + 1) % LINES.size()
		_last = i
		_speak(LINES[i])

func interact() -> void:
	if not is_instance_valid(actor) or not is_instance_valid(Game.player):
		return
	actor.face(signf((Game.player as Node3D).global_position.x - actor.global_position.x))
	actor.say(INTERACT_LINES[_interact_line], 3.2)
	_interact_line = (_interact_line + 1) % INTERACT_LINES.size()

func _speak(text: String) -> void:
	actor.say(text, 3.2)
	_unroll_bubble()
	actor.glance_at_hero(2.5)
	actor.set_arms(2.3, 1.2)      # waves the bottle
	await get_tree().create_timer(1.8).timeout
	if is_instance_valid(actor):
		actor.rest_arms()

# The actor's bubble sits above its head in local space; Fanda lies on his side, so pull it upright over the straw.
func _unroll_bubble() -> void:
	var b := actor._bubble
	if is_instance_valid(b):
		b.top_level = true
		b.global_position = actor.global_position + Vector3(0.4, 1.7, 0.4)

func _hiccup() -> void:
	var l := Label3D.new()
	l.text = "hic!"
	l.font_size = 36
	l.pixel_size = 0.0085
	l.outline_size = 8
	l.modulate = Color(1.0, 0.85, 0.7)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.top_level = true
	actor.add_child(l)
	l.global_position = actor.global_position + Vector3(randf_range(-0.2, 0.5), 0.8, 0.5)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.9, 1.2)
	tw.tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)
	# the hiccup jolts him a little
	var jolt := create_tween()
	jolt.tween_property(self, "_lift", 0.18, 0.08)
	jolt.tween_property(self, "_lift", 0.0, 0.25)

func _try_get_up() -> void:
	actor.say(GET_UP[randi() % GET_UP.size()], 2.6)
	_unroll_bubble()
	actor.set_arms(1.6, 1.6)
	var tw := create_tween()
	tw.tween_property(self, "_lift", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.35)
	tw.tween_property(self, "_lift", -0.12, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)      # flops back into the straw
	tw.tween_property(self, "_lift", 0.0, 0.3)
	tw.tween_callback(func(): if is_instance_valid(actor): actor.rest_arms())
