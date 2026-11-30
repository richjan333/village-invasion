class_name Ambience
extends Node
# Zone-driven ambient soundscape: looping beds (wind, town hum, machines, forest canopy, crickets, tractor) that cross-fade
# when the hero walks into another area, plus sparse randomised one-shot accents (birds, dogs, bells, hens...).
# Owns its own AudioStreamPlayers, so Sfx's one-shot pool is never touched. Sounds: tools/make_ambience.py -> assets/audio/amb_*.wav.
# Created by main.gd; `--noambience` disables it, `--ambiencelog` prints the active beds and every accent,
# `--ambiencetour` (dev) teleports the hero through the zones of part 1, 9 s apart, to hear / log the cross-fades.

const DIR := "res://assets/audio/"
const FADE_SECONDS := 3.0           # every zone change cross-fades the beds over this long
const VOICES := 6                   # accent players
const END_DUCK := 0.4               # win / lose screens: the world gets quieter

const BED_FILES := {
	"wind": "amb_wind", "field": "amb_field", "town": "amb_town", "industry": "amb_industry",
	"forest": "amb_forest", "crickets": "amb_crickets", "tractor": "amb_tractor", "room": "amb_room",
}

# Accent pools: random variant per play.
const POOLS := {
	"sparrow": ["amb_sparrow_1", "amb_sparrow_2", "amb_sparrow_3"],
	"blackbird": ["amb_blackbird_1", "amb_blackbird_2", "amb_blackbird_3"],
	"dog": ["amb_dog_1", "amb_dog_2", "amb_dog_3"],
	"rooster": ["amb_rooster_1", "amb_rooster_2"],
	"bell": ["amb_bell_a", "amb_bell_b"],
	"pigeon": ["amb_pigeon_1", "amb_pigeon_2"],
	"pigeon_fly": ["amb_pigeon_fly"],
	"crow": ["amb_crow_1", "amb_crow_2"],
	"steam": ["amb_steam_1", "amb_steam_2"],
	"clank": ["amb_clank_1", "amb_clank_2", "amb_clank_3"],
	"lark": ["amb_lark_1", "amb_lark_2"],
	"fbird": ["amb_fbird_1", "amb_fbird_2", "amb_fbird_3", "amb_fbird_4"],
	"woodpecker": ["amb_woodpecker_1", "amb_woodpecker_2"],
	"cuckoo": ["amb_cuckoo"],
	"hen": ["amb_hen_1", "amb_hen_2", "amb_hen_3"],
	"moo": ["amb_moo_far_1", "amb_moo_far_2"],
}

# Accent entry: [pool, min seconds between, max seconds between, volume dB, pitch min, pitch max]
const A_GARDEN := [
	["sparrow", 2.5, 7.0, -20.0, 0.9, 1.12],
	["blackbird", 7.0, 16.0, -21.0, 0.92, 1.08],
	["dog", 20.0, 50.0, -12.0, 0.85, 1.15],
	["rooster", 45.0, 100.0, -17.0, 0.93, 1.07],
]
const A_TOWN := [
	["pigeon", 6.0, 16.0, -21.0, 0.9, 1.1],
	["pigeon_fly", 25.0, 60.0, -17.0, 0.9, 1.1],
	["dog", 25.0, 60.0, -13.0, 0.85, 1.15],
	["sparrow", 10.0, 25.0, -24.0, 0.9, 1.12],
	["crow", 35.0, 80.0, -17.0, 0.9, 1.1],
]

# Zone profiles by the names in Level.ZONES. "beds": bed -> volume dB, "accents": see above.
const PROFILES := {
	# Kája's house and the intro / void: near silent, muffled.
	"DOMEK": {"beds": {"room": -27.0}, "accents": [["sparrow", 10.0, 25.0, -42.0, 0.7, 0.85]]},
	"RODINNÉ DOMKY": {"beds": {"wind": -21.0}, "accents": A_GARDEN},
	"SÍDLIŠTĚ": {"beds": {"town": -20.0, "wind": -27.0}, "accents": A_TOWN},
	"STARÁ OBEC": {"beds": {"wind": -21.0}, "accents": [
		["sparrow", 3.0, 8.0, -20.0, 0.9, 1.12],
		["blackbird", 8.0, 18.0, -21.0, 0.92, 1.08],
		["dog", 20.0, 50.0, -12.0, 0.85, 1.15],
		["rooster", 45.0, 100.0, -17.0, 0.93, 1.07],
		["pigeon", 15.0, 35.0, -22.0, 0.9, 1.1],
		["bell", 70.0, 150.0, -18.0, 0.98, 1.02],
	]},
	"TUZEX A HASIČI": {"beds": {"town": -22.0, "wind": -24.0}, "accents": [
		["pigeon", 8.0, 20.0, -21.0, 0.9, 1.1],
		["sparrow", 8.0, 20.0, -23.0, 0.9, 1.12],
		["dog", 35.0, 80.0, -14.0, 0.85, 1.15],
	]},
	"SÍDLIŠTĚ II": {"beds": {"town": -20.0, "wind": -27.0}, "accents": A_TOWN},
	"OKRAJ OBCE": {"beds": {"wind": -20.0, "crickets": -33.0}, "accents": [
		["sparrow", 3.0, 8.0, -21.0, 0.9, 1.12],
		["blackbird", 8.0, 18.0, -22.0, 0.92, 1.08],
		["dog", 20.0, 50.0, -12.0, 0.85, 1.15],
		["rooster", 45.0, 100.0, -17.0, 0.93, 1.07],
		["crow", 40.0, 90.0, -17.0, 0.9, 1.1],
	]},
	"NÁMĚSTÍ MÍRU": {"beds": {"town": -19.0, "wind": -26.0}, "accents": [
		["pigeon", 4.0, 10.0, -20.0, 0.9, 1.1],
		["pigeon_fly", 20.0, 50.0, -16.0, 0.9, 1.1],
		["dog", 40.0, 90.0, -14.0, 0.85, 1.15],
		["crow", 40.0, 90.0, -18.0, 0.9, 1.1],
	]},
	"SÍDLIŠTĚ ZA ÚV": {"beds": {"town": -20.0, "wind": -26.0}, "accents": A_TOWN},
	"PRŮMYSLOVÁ ZÓNA": {"beds": {"industry": -18.0, "wind": -27.0}, "accents": [
		["steam", 10.0, 24.0, -19.0, 0.9, 1.1],
		["clank", 7.0, 18.0, -16.0, 0.85, 1.15],
		["dog", 40.0, 90.0, -14.0, 0.85, 1.15],
		["crow", 40.0, 90.0, -17.0, 0.9, 1.1],
	]},
	"POLE": {"beds": {"field": -19.0, "crickets": -27.0}, "accents": [
		["lark", 6.0, 16.0, -20.0, 0.92, 1.08],
		["crow", 40.0, 90.0, -17.0, 0.9, 1.1],
		["dog", 50.0, 110.0, -14.0, 0.85, 1.15],
	]},
	"LES": {"beds": {"forest": -19.0, "wind": -31.0}, "accents": [
		["fbird", 3.0, 8.0, -22.0, 0.92, 1.08],
		["blackbird", 10.0, 25.0, -23.0, 0.92, 1.08],
		["woodpecker", 14.0, 35.0, -12.0, 0.95, 1.05],
		["cuckoo", 18.0, 45.0, -24.0, 0.97, 1.03],
	]},
	"VRANÍ PASEKA": {"beds": {"forest": -26.0, "wind": -17.0}, "accents": [      # CrowClearing: wind in the dead trees, crows (its own crows caw too)
		["crow", 6.0, 14.0, -16.0, 0.8, 1.0],
	]},
	"JZD RUDÝ ŘÍJEN": {"beds": {"wind": -22.0, "tractor": -23.0}, "accents": [
		["hen", 5.0, 13.0, -19.0, 0.92, 1.08],
		["moo", 18.0, 40.0, -20.0, 0.92, 1.08],
		["rooster", 25.0, 60.0, -17.0, 0.93, 1.07],
		["dog", 30.0, 70.0, -13.0, 0.85, 1.15],
		["sparrow", 8.0, 20.0, -25.0, 0.9, 1.12],
	]},
	# Part 3, the morning after: the dawn chorus over the field road, the forest waking up, larks over the airfield fields.
	"POLNÍ CESTA": {"beds": {"field": -20.0, "crickets": -31.0, "wind": -28.0}, "accents": [
		["lark", 5.0, 13.0, -20.0, 0.92, 1.08],
		["blackbird", 9.0, 20.0, -23.0, 0.92, 1.08],
		["rooster", 30.0, 70.0, -22.0, 0.93, 1.07],
		["crow", 25.0, 60.0, -18.0, 0.9, 1.1],
		["moo", 45.0, 100.0, -25.0, 0.92, 1.0],
	]},
	"LES ZA DRUŽSTVEM": {"beds": {"forest": -18.0, "wind": -32.0}, "accents": [
		["fbird", 2.0, 6.0, -21.0, 0.92, 1.1],
		["blackbird", 7.0, 18.0, -22.0, 0.92, 1.08],
		["woodpecker", 12.0, 30.0, -13.0, 0.95, 1.05],
		["cuckoo", 15.0, 40.0, -23.0, 0.97, 1.03],
	]},
	"POLE U LETIŠTĚ": {"beds": {"field": -19.0, "wind": -25.0}, "accents": [
		["lark", 4.0, 11.0, -19.0, 0.92, 1.08],
		["crow", 30.0, 70.0, -18.0, 0.9, 1.1],
		["sparrow", 10.0, 24.0, -25.0, 0.9, 1.12],
	]},
	"AGROLETIŠTĚ": {"beds": {"wind": -19.0, "field": -27.0}, "accents": [
		["lark", 7.0, 16.0, -22.0, 0.92, 1.08],
		["clank", 14.0, 32.0, -21.0, 0.85, 1.1],
		["crow", 35.0, 80.0, -19.0, 0.9, 1.1],
		["sparrow", 10.0, 24.0, -25.0, 0.9, 1.12],
	]},
	# Part 4, the mother ship: wind on the open deck, machine hum and hissing valves inside, the cows in their hall.
	"TALÍŘ – PALUBA": {"beds": {"wind": -16.0, "industry": -30.0}, "accents": [
		["clank", 12.0, 30.0, -24.0, 0.6, 0.75],
	]},
	"TALÍŘ": {"beds": {"industry": -23.0, "room": -24.0}, "accents": [
		["steam", 8.0, 18.0, -21.0, 0.8, 1.0],
		["clank", 9.0, 22.0, -22.0, 0.55, 0.75],
	]},
	"TALÍŘ – HALA DOBYTKA": {"beds": {"industry": -25.0, "room": -23.0}, "accents": [
		["moo", 6.0, 15.0, -17.0, 0.92, 1.08],
		["steam", 12.0, 26.0, -22.0, 0.8, 1.0],
		["clank", 14.0, 30.0, -24.0, 0.55, 0.75],
	]},
}
const INDOOR := "DOMEK"

var _log := false
var _tour := -1.0                   # seconds until the next tour jump (-1: no tour)
var _tour_zone := 0
var _zone := ""
var _beds := {}                     # bed -> {player, gain (linear, current), from, to (cross-fade endpoints)}
var _targets := {}                  # bed -> target volume dB for the current zone
var _voices: Array[AudioStreamPlayer] = []
var _streams := {}                  # sound name -> AudioStream
var _timers := {}                   # accent pool -> seconds until it may play again (counts only in zones that use it)
var _last_variant := {}
var _duck := 1.0
var _log_clock := 0.0
var _fade_t := 1.0                  # 0..1 progress of the running cross-fade
var _zone_x0 := 1.0
var _zone_x1 := -1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_log = "--ambiencelog" in OS.get_cmdline_user_args()
	if "--ambiencetour" in OS.get_cmdline_user_args():
		_tour = 4.0
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = Settings.BUS_SFX
		add_child(p)
		_voices.append(p)

func _process(delta: float) -> void:
	if _tour >= 0.0:
		_tour_step(delta)
	var zone := _current_zone()
	if zone != _zone:
		_enter_zone(zone)
	var end := Game.state == Game.State.WIN or Game.state == Game.State.LOSE
	_duck = move_toward(_duck, END_DUCK if end else 1.0, delta / FADE_SECONDS)
	_fade_beds(delta)
	_tick_accents(delta)

# Dev tour: walk the hero through the zones of part 1 (the state check lets the intro finish first).
func _tour_step(delta: float) -> void:
	if Game.state != Game.State.PLAY or not is_instance_valid(Game.player):
		return
	_tour -= delta
	if _tour > 0.0:
		return
	_tour = 9.0
	var z: Dictionary = Level.ZONES[_tour_zone % 8]
	_tour_zone += 1
	Game.player.global_position.x = (float(z.x0) + float(z.x1)) * 0.5
	if _log:
		print("AMBIENCE tour: hero teleported to x=%.0f (%s)" % [Game.player.global_position.x, z.name])

# --------------------------------------------------------------------- zones

func _current_zone() -> String:
	if Game.state == Game.State.INTRO:
		return INDOOR
	var p := Game.player
	if not is_instance_valid(p):
		return _zone if _zone != "" else INDOOR
	var x := p.global_position.x
	if Game.part2:
		x = Part2.route_x(x)
	if Part4Story.active:      # part 4: inside the mother ship (its route x lies past the last zone, which would play the airfield's larks)
		if x < Part4Build.DECK_X1:
			return "TALÍŘ – PALUBA"
		return "TALÍŘ – HALA DOBYTKA" if x >= Part4Build.HALL_X0 and x < Part4Build.HALL_X1 else "TALÍŘ"
	if Game.part2 and x >= CrowClearing.X0 and x < CrowClearing.X1:      # Vraní paseka inside the forest: its own sound (no cuckoo in a haunted clearing)
		_zone_x0 = CrowClearing.X0
		_zone_x1 = CrowClearing.X1
		return "VRANÍ PASEKA"
	if x >= _zone_x0 and x < _zone_x1:      # still inside the cached zone: no lookup
		return _zone
	var zones: Array = Level.ZONES
	var found: Dictionary = zones[zones.size() - 1]
	for z: Dictionary in zones:
		if x >= z.x0 and x < z.x1:
			found = z
			break
	if x < float(zones[0].x0):
		found = zones[0]
	_zone_x0 = found.x0
	_zone_x1 = found.x1
	return String(found.name)

func _enter_zone(zone: String) -> void:
	_zone = zone
	if zone == INDOOR:
		_zone_x0 = 1.0       # the indoor profile is state-driven too: never trust the cached x range
		_zone_x1 = -1.0
	var profile: Dictionary = PROFILES.get(zone, PROFILES["RODINNÉ DOMKY"])
	_targets = profile.beds
	for a: Array in profile.accents:
		var pool: String = a[0]
		if not _timers.has(pool):
			_timers[pool] = randf_range(0.25, 1.0) * float(a[2])      # first accent of each kind comes at a random moment
		else:
			_timers[pool] = minf(_timers[pool], float(a[2]))
	for bed in _targets:
		_ensure_bed(bed)
	for bed in _beds:      # restart the cross-fade from wherever every bed is right now
		var b: Dictionary = _beds[bed]
		b.from = b.gain
		b.to = db_to_linear(float(_targets[bed])) if _targets.has(bed) else 0.0
	_fade_t = 0.0
	if _log:
		print("AMBIENCE zone=", zone, " beds=", _targets, " accents=", profile.accents.map(func(a): return a[0]))

# --------------------------------------------------------------------- beds

func _ensure_bed(bed: String) -> void:
	if _beds.has(bed):
		return
	var base := _stream(BED_FILES[bed]) as AudioStreamWAV
	if base == null:
		return
	var s := base.duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / (2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -80.0
	p.bus = Settings.BUS_SFX
	add_child(p)
	_beds[bed] = {"player": p, "gain": 0.0, "from": 0.0, "to": 0.0}

func _fade_beds(delta: float) -> void:
	var fading := _fade_t < 1.0
	_fade_t = minf(_fade_t + delta / FADE_SECONDS, 1.0)
	var angle := _fade_t * PI * 0.5        # equal-power cross-fade: rising beds follow sin, falling beds cos
	for bed in _beds:
		var b: Dictionary = _beds[bed]
		var from: float = b.from
		var to: float = b.to
		var gain := from + (to - from) * sin(angle) if to > from else to + (from - to) * cos(angle)
		b.gain = gain
		var p: AudioStreamPlayer = b.player
		var out := gain * _duck
		if out <= 0.0001 and to <= 0.0001:
			if p.playing:
				p.stop()
			continue
		p.volume_db = linear_to_db(maxf(out, 0.0001))
		if not p.playing:
			p.play(randf() * p.stream.get_length())        # beds do not always start at their beginning
	if not _log:
		return
	if fading:
		_log_clock += delta
		if _log_clock >= 1.0 or _fade_t >= 1.0:
			_log_clock = 0.0
			var parts := []
			for bed in _beds:
				parts.append("%s=%.3f" % [bed, _beds[bed].gain])
			print("AMBIENCE fade %3.0f%% zone=%s gains: %s" % [_fade_t * 100.0, _zone, " ".join(parts)])
		if _fade_t >= 1.0:
			print("AMBIENCE settled zone=", _zone, " beds=", _active_beds())

func _active_beds() -> Array:
	var out := []
	for bed in _beds:
		if float(_beds[bed].gain) > 0.0001:
			out.append("%s@%.1fdB" % [bed, linear_to_db(_beds[bed].gain)])
	return out

# --------------------------------------------------------------------- accents

func _tick_accents(delta: float) -> void:
	var profile: Dictionary = PROFILES.get(_zone, PROFILES["RODINNÉ DOMKY"])
	for a: Array in profile.accents:
		var pool: String = a[0]
		_timers[pool] = float(_timers.get(pool, 5.0)) - delta
		if _timers[pool] <= 0.0:
			_timers[pool] = randf_range(float(a[1]), float(a[2]))
			_play_accent(pool, float(a[3]), float(a[4]), float(a[5]))

func _play_accent(pool: String, volume_db: float, pitch_min: float, pitch_max: float) -> void:
	var names: Array = POOLS[pool]
	var k := randi() % names.size()
	if names.size() > 1 and k == int(_last_variant.get(pool, -1)):
		k = (k + 1 + randi() % (names.size() - 1)) % names.size()      # never the same variant twice in a row
	_last_variant[pool] = k
	var s := _stream(names[k])
	if s == null:
		return
	for v in _voices:
		if not v.playing:
			var db := volume_db + randf_range(-3.0, 1.5) + linear_to_db(_duck)
			var pitch := randf_range(pitch_min, pitch_max)
			v.stream = s
			v.volume_db = db
			v.pitch_scale = pitch
			v.play()
			if _log:
				print("AMBIENCE accent ", names[k], " zone=", _zone, " db=%.1f pitch=%.2f" % [db, pitch])
			return

func _stream(sound: String) -> AudioStream:
	if not _streams.has(sound):
		var path := "%s%s.wav" % [DIR, sound]
		_streams[sound] = load(path) if ResourceLoader.exists(path) else null
	return _streams[sound]
