extends Node
# Dev: frame time and draw calls of a real windowed run (needs a GPU display), e.g.
#   godot --path . -- --perfprobe=jzd_fight --perf-warm=12 --perf-secs=30 --jzd=finale --god --infammo
#   godot --path . -- --perfprobe=flight --perf-warm=8 --perf-secs=40 --start=let --flightbot
#   godot --write-movie f.png --fixed-fps 30 --path . -- --perfprobe=walk --perf-walk=1 --part2=fields ...   frames for a flicker comparison
# Prints PERFPROBE <label> avg_fps, 1 % low fps, worst frame, draw calls (avg / max), primitives, objects; then quits.
# Created by the Save autoload, so it lives through the change from Main to the flight scene.

var label := "run"
var warm := 10.0
var secs := 30.0
var walk := 0.0              # --perf-walk=<dir>: the hero walks on his own (+1 right, -1 left) from the start, so that the camera moves
var off: PackedStringArray = []   # --perf-off=vfog,ssr,ssao,ssil,sdfgi,glow,shadow,reflect,mm,particles: switch a cost off every frame (find what the GPU time goes to)
var _t := 0.0
var _frames: Array[float] = []
var _draws: Array[int] = []
var _prims: Array[int] = []
var _objs: Array[int] = []
var _gpu: Array[float] = []       # ms the GPU spent on the frame (measured by the renderer, not throttled by a hidden window)
var _phys: Array[float] = []      # ms of the physics steps of the frame (scripts + physics server)
var _proc: Array[float] = []
var _cpu: Array[float] = []       # ms the CPU spent: rendering + scripts/physics of the frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--perfprobe="):
			label = a.trim_prefix("--perfprobe=")
		elif a.begins_with("--perf-warm="):
			warm = float(a.trim_prefix("--perf-warm="))
		elif a.begins_with("--perf-secs="):
			secs = float(a.trim_prefix("--perf-secs="))
		elif a.begins_with("--perf-off="):
			off = a.trim_prefix("--perf-off=").split(",")
		elif a.begins_with("--perf-walk="):
			walk = float(a.trim_prefix("--perf-walk="))

func _enter_tree() -> void:
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)

func _physics_process(_delta: float) -> void:
	if walk == 0.0:
		return
	var p := get_tree().get_first_node_in_group("player")
	if p is Player and Game.state == Game.State.PLAY:
		(p as Player).bot = true
		(p as Player).inp.move = walk

func _strip() -> void:
	var env: Environment = get_viewport().find_world_3d().environment if get_viewport().find_world_3d() else null
	var cam := get_viewport().get_camera_3d()
	if cam and cam.environment:
		env = cam.environment
	if env:
		if "vfog" in off: env.volumetric_fog_enabled = false
		if "ssr" in off: env.ssr_enabled = false
		if "ssao" in off: env.ssao_enabled = false
		if "ssil" in off: env.ssil_enabled = false
		if "sdfgi" in off: env.sdfgi_enabled = false
		if "glow" in off: env.glow_enabled = false
		if "fog" in off: env.fog_enabled = false
	for n in get_tree().root.find_children("*", "Light3D", true, false):
		if "shadow" in off: (n as Light3D).shadow_enabled = false
	if "mm" in off:      # every MultiMesh (grass, scatter, instanced dressing)
		for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
			(n as Node3D).visible = false
	if "particles" in off:
		for n in get_tree().root.find_children("*", "GPUParticles3D", true, false):
			(n as Node3D).visible = false
	if "reflect" in off:
		for n in get_tree().root.find_children("*", "SubViewport", true, false):
			(n as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED

func _process(delta: float) -> void:
	_t += delta
	if not off.is_empty() and Engine.get_process_frames() % 30 == 0:
		_strip()
	if _t < warm or Loading.is_busy():
		return
	if "--perf-bisect" in OS.get_cmdline_user_args():
		set_process(false)
		var b: Node = load("res://scripts/dev/perf_bisect.gd").new()
		add_child(b)
		var roots: Array = [get_tree().current_scene, get_tree().root]
		b.start(roots)
		return
	_frames.append(delta)
	_draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_prims.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	_objs.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
	var vp := get_viewport().get_viewport_rid()
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	_phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if _t >= warm + secs:
		_report()

func _avg(a: Array) -> float:
	var s := 0.0
	for v in a:
		s += float(v)
	return s / maxf(a.size(), 1)

func _report() -> void:
	set_process(false)
	var sorted := _frames.duplicate()
	sorted.sort()
	var p99: float = sorted[int(sorted.size() * 0.99)]
	var worst: float = sorted[sorted.size() - 1]
	var avg := _avg(_frames)
	var g := _gpu.duplicate()
	g.sort()
	var c := _cpu.duplicate()
	c.sort()
	var g99: float = g[int(g.size() * 0.99)]
	var c99: float = c[int(c.size() * 0.99)]
	# what the frame costs (GPU and CPU run in parallel, the slower one sets the pace): avg and 1 % worst
	var cost := maxf(_avg(_gpu), _avg(_cpu))
	var cost99 := maxf(g99, c99)
	print("PERFPROBE %s frames=%d shown_fps=%.1f gpu_ms=%.2f/%.2f cpu_ms=%.2f/%.2f possible_fps=%.0f low1%%_possible=%.0f worst_frame_ms=%.1f physics_ms=%.1f process_ms=%.1f draws_avg=%d draws_max=%d prims_avg=%dk objs_avg=%d gpu=%s" % [
		label, _frames.size(), 1.0 / avg, _avg(_gpu), g99, _avg(_cpu), c99, 1000.0 / maxf(cost, 0.01), 1000.0 / maxf(cost99, 0.01), worst * 1000.0, _avg(_phys), _avg(_proc),
		int(_avg(_draws)), _draws.max(), int(_avg(_prims) / 1000.0), int(_avg(_objs)), RenderingServer.get_video_adapter_name()])
	get_tree().quit(0)
