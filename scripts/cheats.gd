class_name Cheats
extends Node
# Dev cheats on the function keys (also as flags: --god, --infammo, --nospawn):
#   F1 godmode   F2 infinite ammo   F3 kill every alien   F4 alien spawner on / off   F5 skip to the start of the next part
#   F10 heal + refill
#   F6 teleport to the next zone (Shift: previous)   F7 teleport onto the square   F8 end the fight on the square (the door opens)

var player: Player
var level: Level
var spawner: Spawner
var arena: Arena
var cam: Camera3D
# The keys work in the editor / debug builds; the exported tester build (release) has them off unless started with `-- --cheats`.
var keys_on := OS.is_debug_build() or "--cheats" in OS.get_cmdline_user_args()

func _unhandled_input(event: InputEvent) -> void:
	if not keys_on or not (event is InputEventKey and event.pressed and not event.echo) or player == null:
		return
	match (event as InputEventKey).keycode:
		KEY_F1:
			set_god(not player.god)
		KEY_F2:
			set_infinite_ammo(not player.inf_ammo)
		KEY_F3:
			kill_all()
		KEY_F4:
			spawner.active = not spawner.active
			Game.say("CHEAT: útočníci %s" % ("zapnuti" if spawner.active else "vypnuti"), 1.6)
		KEY_F5:
			_skip_part()
		KEY_F10:
			player.heal(Player.MAX_HEALTH)
			player.ammo = player.max_ammo
			player.reloading = false
			player.ammo_changed.emit(player.ammo, player.max_ammo, false)
			Game.say("CHEAT: zdraví a náboje doplněny", 1.6)
		KEY_F6:
			teleport_zone(-1 if (event as InputEventKey).shift_pressed else 1)
		KEY_F7:
			teleport_to(Level.SQ_X0 + 12.0, 3.0)
		KEY_F8:
			if arena:
				arena.debug_finish_fight()
				Game.say("CHEAT: boj na náměstí ukončen, dveře ÚV jsou otevřené", 2.0)
		KEY_F9:
			Enemy.death_style = "D" if Enemy.death_style == "A" else "A"
			Game.say("CHEAT: smrt vetřelců styl %s" % Enemy.death_style, 1.6)

# F5: the next part. Parts that build their world on the way go under the loading screen.
func _skip_part() -> void:
	var main := get_parent() as Node
	var next: String = main.peek_next_part()
	var heavy: bool = next != "" and main.skip_is_heavy(next) and Loading.active() and not Loading.is_busy()
	if heavy:
		await Loading.cover(next)
	var part: String = main.skip_to_next_part()
	if heavy:
		await Loading.uncover()
	Game.say("CHEAT: další část – " + part if part != "" else "CHEAT: dál už se přeskočit nedá", 1.6)

func set_god(on: bool) -> void:
	player.god = on
	Game.say("CHEAT: nesmrtelnost %s" % ("ZAP" if on else "VYP"), 1.6)

func set_infinite_ammo(on: bool) -> void:
	player.inf_ammo = on
	Game.say("CHEAT: nekonečné náboje %s" % ("ZAP" if on else "VYP"), 1.6)

func kill_all() -> void:
	var counting := Game.counting_kills
	Game.counting_kills = false
	for n in get_tree().get_nodes_in_group("enemy"):
		(n as Enemy).take_damage(9999)
	Game.counting_kills = counting
	Game.say("CHEAT: všichni vetřelci pryč", 1.6)

func teleport_to(x: float, z := 0.0) -> void:
	var in_arena := x > Level.SQ_X0 + 1.0
	player.set_arena(in_arena)
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(x, 0.05, z if in_arena else 0.0)
	if cam and cam.has_method("snap"):
		cam.snap()

func teleport_zone(dir: int) -> void:
	var zi := level.zone_at(player.global_position.x)
	zi = clampi(zi + dir, 1, Level.ZONES.size() - 1)
	var z: Dictionary = Level.ZONES[zi]
	teleport_to(float(z.x0) + 4.0)
	Game.say("CHEAT: " + String(z.name), 1.6)
