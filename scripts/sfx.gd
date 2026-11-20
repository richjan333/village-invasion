extends Node
# Autoload "Sfx": pooled one-shot sounds, looping ambience and music.

const POOL := 14
var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _loops := {}
var _next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = Settings.BUS_SFX
		add_child(p)
		_players.append(p)

func _stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		var path := "res://assets/audio/%s.wav" % sound
		_cache[sound] = load(path) if ResourceLoader.exists(path) else null
	return _cache[sound]

# Sounds that startle birds: {sound: scare radius in metres}. Game.noise carries them to scripts/birds.gd.
const LOUD := {"shot": 32.0, "npc_shot": 28.0, "explode": 40.0, "zap": 30.0}

func _startle(sound: String, x: float) -> void:
	if LOUD.has(sound) and Game.player != null:
		var p := (Game.player as Node3D).global_position
		Game.noise.emit(Vector3(x if not is_nan(x) else p.x, p.y, p.z), float(LOUD[sound]))

func play(sound: String, volume_db := 0.0, pitch := 1.0, jitter := 0.06) -> void:
	if sound == "shot":      # the hero's own shots (the far booms of ambient.gd and the story's explosions do not scare the birds)
		_startle(sound, NAN)
	var s := _stream(sound)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-jitter, jitter))
	p.play()

# Quieter the farther (in X) the sound is from the hero.
func play_at(sound: String, x: float, volume_db := 0.0, pitch := 1.0) -> void:
	_startle(sound, x)
	var d := 0.0
	if Game.player:
		d = absf(Game.player.global_position.x - x)
	if d > 40.0:
		return
	play(sound, volume_db - d * 0.55, pitch)

func start_loop(sound: String, volume_db := -6.0) -> void:
	if _loops.has(sound):
		return
	var base := _stream(sound) as AudioStreamWAV
	if base == null:
		return
	var s := base.duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / (2 if s.format == AudioStreamWAV.FORMAT_16_BITS else 1)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = volume_db
	p.bus = Settings.BUS_MUSIC if sound == "music" else Settings.BUS_SFX
	add_child(p)
	p.play()
	_loops[sound] = p

func set_loop_volume(sound: String, volume_db: float) -> void:
	if _loops.has(sound):
		(_loops[sound] as AudioStreamPlayer).volume_db = volume_db

func stop_loop(sound: String) -> void:
	if _loops.has(sound):
		(_loops[sound] as AudioStreamPlayer).queue_free()
		_loops.erase(sound)
