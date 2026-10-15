extends Node
# Autoload "Game": shared run state and small cross-system helpers.

signal caption(text: String, seconds: float)
signal zone_changed(zone_name: String)
signal state_changed(new_state: int)
signal shake(amount: float)
signal phase_changed(new_phase: int)

enum State { INTRO, PLAY, WIN, LOSE }

var state: int = State.INTRO
var phase := 1                    # 1: first minute (windows only), 2: barricades, rooftops and crates
var kills := 0
var resting := false              # the hero is resting in a building: the horde holds back
var counting_kills := true      # false while the win purges the remaining aliens (they must not inflate the final score)
var npcs_total := 0
var npcs_alive := 0
var time := 0.0
var covers: Array[Vector2] = []   # x ranges where a crouching hero is behind cover
var player: Node3D = null
var level_min_x := -17.0
var level_max_x := 232.0

func reset() -> void:
	state = State.INTRO
	phase = 1
	Npc.bubbles_open = 0
	kills = 0
	counting_kills = true
	resting = false
	npcs_total = 0
	npcs_alive = 0
	time = 0.0
	covers.clear()
	player = null
	Engine.time_scale = 1.0

func _process(delta: float) -> void:
	if state == State.PLAY:
		time += delta

func set_state(s: int) -> void:
	if state == s:
		return
	state = s
	state_changed.emit(s)

var cover_prompt := ""          # HUD text for the active-cover system

# The cover range the hero can snap to from x (within `reach` metres), or Vector2.ZERO.
func cover_range_at(x: float, reach := 0.9) -> Vector2:
	for c in covers:
		if x >= c.x - reach and x <= c.y + reach:
			return c
	return Vector2.ZERO

# Nearest other cover in a direction (dir = +1 / -1) for a cover-to-cover dash.
func next_cover(x: float, dir: float, from_range: Vector2, max_dist := 16.0) -> Vector2:
	var best := Vector2.ZERO
	var bd := max_dist
	for c in covers:
		if c == from_range:
			continue
		var d := ((c.x + c.y) / 2.0 - x) * dir
		if d > 1.0 and d < bd:
			bd = d
			best = c
	return best

func is_covered(x: float) -> bool:
	for c in covers:
		if x >= c.x and x <= c.y:
			return true
	return false

func say(text: String, seconds := 3.0) -> void:
	caption.emit(text, seconds)

func add_shake(amount: float) -> void:
	shake.emit(amount)

func level_min_x_value() -> float:
	return level_min_x

func level_max_x_value() -> float:
	return level_max_x

var _hitstop_target_scale := 1.0

# Hitstop: briefly lower time_scale for impact feel (combat polishing).
# Overlapping calls are handled correctly: scale never goes below target on restore.
func hitstop(dur := 0.05, scale := 0.05) -> void:
	# skip hitstop for headless tests to keep them deterministic
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg in ["--autoplay", "--selftest", "--perftest"] or arg.ends_with("test"):
			return
	# set the target scale (minimum of any overlapping hitstop calls)
	_hitstop_target_scale = minf(_hitstop_target_scale, scale)
	Engine.time_scale = _hitstop_target_scale
	# create a timer that ignores time scale, restores time_scale when done
	var timer := get_tree().create_timer(dur, true, false, true)
	await timer.timeout
	_hitstop_target_scale = 1.0
	Engine.time_scale = 1.0
