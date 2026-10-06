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
		add_child(p)
		_players.append(p)

func _stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		var path := "res://assets/audio/%s.wav" % sound
		_cache[sound] = load(path) if ResourceLoader.exists(path) else null
	return _cache[sound]

func play(sound: String, volume_db := 0.0, pitch := 1.0, jitter := 0.06) -> void:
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
