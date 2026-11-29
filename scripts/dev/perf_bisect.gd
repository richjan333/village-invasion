extends Node
# Dev: which node subtree eats the per-frame script time. `--perf-bisect` (with --perfprobe=... flags for the place): after the warm-up every
# child of the scene (and of a few big containers) has its processing switched off for 20 frames; prints the drop of TIME_PROCESS per subtree.
var _list: Array[Node] = []
var _i := -1
var _f := 0
var _sum := 0.0
var _base := 0.0
var _res := []
var _saved := {}

func start(roots: Array) -> void:
	for r in roots:
		for c in (r as Node).get_children():
			_list.append(c)

func _process(_d: float) -> void:
	var t := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_f += 1
	if _f <= 5:
		return      # settle after a switch
	_sum += t
	if _f < 25:
		return
	var avg := _sum / 20.0
	if _i < 0:
		_base = avg
	else:
		if is_instance_valid(_list[_i]):
			_res.append([_base - avg, _list[_i].get_path()])
			_toggle(_list[_i], true)
	_i += 1
	while _i < _list.size() and not is_instance_valid(_list[_i]):      # freed meanwhile (enemies, effects)
		_i += 1
	_f = 0
	_sum = 0.0
	if _i >= _list.size():
		_res.sort_custom(func(a, b): return a[0] > b[0])
		print("PERFBISECT base_process_ms=%.1f" % _base)
		for r in _res.slice(0, 15):
			print("PERFBISECT  -%.1f ms  %s" % [r[0], r[1]])
		get_tree().quit(0)
		return
	_toggle(_list[_i], false)

func _toggle(n: Variant, on: bool) -> void:
	if not is_instance_valid(n):
		return
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
