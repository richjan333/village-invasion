extends Node
# Fanda under the overturned trailer: lying on his back in the straw with a bottle, drunk, he shouts nonsense at whoever walks past and now
# and then lifts the bottle. A live StageActor (no collision, not in any combat group), asleep when the hero is far away.
const LINES := [
	"Já tu nejsem! Nikdo tu není!",
	"Hic… To není dobytek! To je… základní prostředek!",
	"Nestřílejte, já jsem z družstva!",
	"Kdo parkuje ten talíř na mý mezi?!",
	"Ještě jednu a jdu domů… hic.",
	"Soudruhu, máte propustku na ty létající věci?",
	"Traktor nechte! Je v něm rum!",
	"Hlásím, že hlásím! Nebo ne?",
	"Ono to svítilo! Já to říkal! Nebo kdo?",
]
const RANGE := 15.0
var actor: StageActor
var _t := 2.0
var _last := -1

static func attach(parent: Node, at: Vector3) -> Node:
	var f := new()
	f.name = "FandaDrunk"
	parent.add_child(f)
	var a := StageActor.create(parent, "villager_cap", at, 0.0, "fanda")
	a.rotation_degrees.z = -70      # on his back under the high side of the bed
	a.busy = true
	a.face(1.0)
	f.actor = a
	var bottle := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.035
	m.bottom_radius = 0.06
	m.height = 0.32
	bottle.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3f6b3a")
	mat.roughness = 0.4
	bottle.material_override = mat
	bottle.position = at + Vector3(0.9, 0.12, 0.45)
	bottle.rotation_degrees.z = 80
	parent.add_child(bottle)
	return f

func _process(delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(Game.player):
		return
	var d := (Game.player as Node3D).global_position.distance_to(actor.global_position)
	if d > RANGE:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = randf_range(5.5, 9.0)
	var i := randi() % LINES.size()
	if i == _last:
		i = (i + 1) % LINES.size()
	_last = i
	actor.say(LINES[i], 3.0)
	actor.glance_at_hero(2.5)
	actor.set_arms(2.3, 1.2)      # waves the bottle
	await get_tree().create_timer(1.8).timeout
	if is_instance_valid(actor):
		actor.rest_arms()
