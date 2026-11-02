class_name VbCar
extends Node3D
# A Public Security (VB) patrol car abandoned at the kerb with its beacon still turning. [E] searches it: Kája finds a service pistol in the glove box
# and from then on carries two weapons (Q / mouse wheel switches). Placed by Main after the level is built; the car is not cover (like a plain parked car it stands
# in front of the hero's plane), so nothing in the level changes.

signal pistol_found

const MODEL := "car_vb"
const CAR_Z := 2.15
const ID := "vb_car"

var player: Player
var level: Level
var looted := false
var _beacon_light: OmniLight3D
var _clock := 0.0
var _busy := false
var _hinted := false

# The x nearest to `want` (within `reach`) that is at least 7 m from every other car at the kerb.
static func free_x(root: Node, want: float, reach := 60.0) -> float:
	var xs: Array[float] = []
	for n in root.find_children("*", "Node3D", true, false):
		var nm := String(n.name).to_lower()
		if (n is ParkedCar or nm.begins_with("car")) and (n as Node3D).position.z > 1.0:
			xs.append((n as Node3D).global_position.x)
	var d := 0.0
	while d <= reach:
		for sgn in [1.0, -1.0]:
			var x: float = want + sgn * d
			var ok := true
			for cx in xs:
				if absf(cx - x) < 7.0:
					ok = false
					break
			if ok:
				return x
		d += 1.0
	return want

func setup(level_: Level, player_: Player, x: float) -> void:
	level = level_
	player = player_
	x = free_x(level, x)
	position = Vector3(x, 0.0, CAR_Z)
	var car := Art.model(MODEL, true)
	if car == null:
		push_warning("VbCar: model %s missing" % MODEL)
		return
	add_child(car)
	# "VB" on the near front door, white letters on the blue flank stripe
	var tag := Label3D.new()
	tag.text = "VB"
	tag.font_size = 96
	tag.pixel_size = 0.0035
	tag.modulate = Color(0.12, 0.25, 0.65)
	tag.outline_modulate = Color(1, 1, 1)
	tag.outline_size = 14
	tag.position = Vector3(-0.2, 0.48, 0.884)
	add_child(tag)
	var tag_b := tag.duplicate() as Label3D
	tag_b.position = Vector3(0.5, 0.48, 0.884)
	tag_b.text = "SNB"
	add_child(tag_b)
	_beacon_light = OmniLight3D.new()
	_beacon_light.light_color = Color(0.25, 0.4, 1.0)
	_beacon_light.omni_range = 7.0
	_beacon_light.light_energy = 0.0
	_beacon_light.position = Vector3(-0.3, 1.9, 0.0)
	add_child(_beacon_light)
	level.add_interactable(ID, x, 0.0, 2.6, "prohledat auto")

func _process(delta: float) -> void:
	_clock += delta
	if not _hinted and not looted and player and absf(player.global_position.x - position.x) < 22.0:
		_hinted = true
		Game.say("KÁJA: Pozor, vpředu stojí opuštěné auto VB. Mrknu se, jestli tam nezbylo něco k střelbě.", 4.5)
	var pulse := maxf(0.0, sin(_clock * 6.0))      # two flashes a second
	if _beacon_light:
		_beacon_light.light_energy = 2.2 * pulse if not looted else 0.0

# Called by Main when the [E] prompt of the car is used.
func search() -> void:
	if looted or _busy:
		return
	_busy = true
	player.locked = true
	player.velocity = Vector3.ZERO
	Sfx.play("door", -4.0, 1.3)
	Game.say("KÁJA: Otevřené… a klíčky v zapalování. Auto po VB. Kam se poděli?", 3.2)
	await get_tree().create_timer(1.2).timeout
	Sfx.play("rummage", -4.0)
	await get_tree().create_timer(1.0).timeout
	Sfx.play("pickup")
	looted = true
	level.remove_interactable(ID)
	player.give_weapon("pistol")
	pistol_found.emit()
	Game.say("KÁJA: Služební pistole! S flintou na to mám dvě zbraně. Q nebo kolečko myši přepíná.", 5.0)
	player.locked = false
	_busy = false
