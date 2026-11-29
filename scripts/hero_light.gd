class_name HeroLight
extends Node3D
# Kája's own light for the dark stretches of part 2 (fields at dusk, the night forest, the farm yard): by default a torch strapped under
# the gun that follows the aim, with a cigarette lighter as the alternative (L switches, H turns it off). The shadows and the darkness of
# the world stay as they are; the light only fades in with the zone (see DARKNESS) and out again when the day comes back.

enum Mode { TORCH, LIGHTER, OFF }

const DARKNESS := {"fields": 0.65, "forest": 1.0, "jzd": 0.5}      # how much of the light is on in a zone (0 = day, light off)
const TORCH_COLOR := Color(1.0, 0.95, 0.82)
const FLAME_COLOR := Color(1.0, 0.62, 0.26)
const FADE := 2.5

static var mode := Mode.TORCH          # kept across respawns and zones
static var hinted := false            # the keys were told once this run
static var dark_override := -1.0       # dev: --hero-light=<0..1> forces the darkness (screenshots in any zone)

var _player: Player
var _torch: SpotLight3D
var _torch_body: Node3D
var _glow: OmniLight3D
var _flame: OmniLight3D
var _flame_mesh: MeshInstance3D
var _dir := Vector3.RIGHT
var _level := 0.0
var _t := 0.0

func _ready() -> void:
	_player = get_parent() as Player
	top_level = true
	_torch = SpotLight3D.new()
	_torch.light_color = TORCH_COLOR
	_torch.spot_range = 22.0
	_torch.spot_angle = 34.0
	_torch.spot_angle_attenuation = 0.8
	_torch.spot_attenuation = 0.9
	_torch.shadow_enabled = true
	_torch.shadow_bias = 0.08      # the beam starts a hand from the gun and the body: no self-shadow acne that flickers while running
	_torch.shadow_normal_bias = 1.5
	_torch.shadow_blur = 2.5
	_torch.light_volumetric_fog_energy = 1.4      # the beam shows in the night mist
	add_child(_torch)
	_glow = OmniLight3D.new()      # a faint spill so Kája himself is not a silhouette
	_glow.light_color = TORCH_COLOR
	_glow.omni_range = 4.0
	_glow.light_energy = 0.0
	add_child(_glow)
	_flame = OmniLight3D.new()
	_flame.light_color = FLAME_COLOR
	_flame.omni_range = 6.5
	_flame.omni_attenuation = 1.3
	_flame.shadow_enabled = true
	add_child(_flame)
	_torch_body = _build_torch()
	add_child(_torch_body)
	_flame_mesh = _build_flame()
	add_child(_flame_mesh)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hero-light="):
			dark_override = clampf(float(a.get_slice("=", 1)), 0.0, 1.0)
		elif a == "--hero-lighter":
			mode = Mode.LIGHTER
	_apply(0.0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_L:
			mode = Mode.LIGHTER if mode != Mode.LIGHTER else Mode.TORCH
		elif e.keycode == KEY_H:
			mode = Mode.OFF if mode != Mode.OFF else Mode.TORCH

# The darkness the hero is standing in, blended over the zone transition like the world environment.
static func darkness_at(x: float) -> float:
	if dark_override >= 0.0:
		return dark_override
	if not Game.part2:
		return 0.0
	var rx: float = Part2.route_x(x)
	var half := Part2EnvController.TRANSITION_METERS * 0.5
	var zones: Array = Part2.ZONES
	for i in range(1, zones.size()):
		var edge: float = zones[i].x0
		if rx < edge - half:
			return DARKNESS.get(String(zones[i - 1].id), 0.0)
		if rx <= edge + half:
			return lerpf(DARKNESS.get(String(zones[i - 1].id), 0.0), DARKNESS.get(String(zones[i].id), 0.0), smoothstep(edge - half, edge + half, rx))
	return DARKNESS.get(String(zones.back().id), 0.0)

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		return
	_t += delta
	var want := 0.0
	if mode != Mode.OFF and not _player.dead:
		want = darkness_at(_player.global_position.x)
	_level = move_toward(_level, want, delta / FADE)
	if not hinted and _level > 0.5 and Game.state == Game.State.PLAY and not _player.locked:      # C1: the keys were never told to the player
		hinted = true
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("show_hint"):
			hud.show_hint("Setmělo se: Kája si rozsvítil svítilnu pod hlavní.   L – svítilna / zapalovač   H – zhasnout", 7.0)
	_apply(delta)

func _apply(delta: float) -> void:
	var on := _level > 0.01
	visible = on
	if not on or _player == null:
		return
	var aim := Vector2(_player.aim_dir.x, _player.aim_dir.y) if _player.has_gun else Vector2(_player.facing, -0.15)
	if aim.length() < 0.1:
		aim = Vector2(_player.facing, 0.0)
	aim = aim.normalized()
	var base := _player.global_position
	# strapped under the real barrel (the carbine's pivot follows the running bob and the gun's own pose), not floating at a fixed offset from the feet
	var gun_dir := Vector3(aim.x, aim.y, 0.0)
	var muzzle := base + Vector3(float(_player.facing) * 0.3, 1.0, 0.28)
	if _player.has_gun:
		var gt := _player.gun_pivot_transform()
		gun_dir = gt.basis.x.normalized()
		muzzle = gt.origin + gun_dir * 0.72 + gt.basis.y.normalized() * 0.15      # the carbine's barrel runs ~0.24 above the socket, the torch hangs just under it
	var want := Vector3(gun_dir.x, gun_dir.y - 0.08, -0.5).normalized()      # a little away from the camera: the faces turned to the screen get lit
	_dir = _dir.slerp(want, minf(delta * 14.0, 1.0)) if delta > 0.0 else want
	var torch_on := mode == Mode.TORCH
	_torch.visible = torch_on
	_glow.visible = torch_on
	_torch_body.visible = torch_on
	_flame.visible = not torch_on
	_flame_mesh.visible = not torch_on
	if torch_on:
		_torch.global_position = muzzle + gun_dir * 0.12      # the lens sits just ahead of the body, so the barrel does not shade it
		_torch.look_at(_torch.global_position + _dir, Vector3.UP)
		_torch.light_energy = 12.0 * _level
		_glow.global_position = base + Vector3(0, 1.2, 0.8)
		_glow.light_energy = 0.9 * _level      # C1: 0.45 left Kája a silhouette in the night forest
		_torch_body.global_position = muzzle + gun_dir * 0.05
		_torch_body.look_at(muzzle + gun_dir, Vector3.UP)
	else:
		var wob := 0.88 + 0.12 * sin(_t * 23.0) + 0.06 * sin(_t * 41.0 + 1.3)
		var fp := base + Vector3(float(_player.facing) * 0.5, 1.12 if not _player.crouching else 0.8, 0.3)
		_flame.global_position = fp + Vector3(0, 0.12, 0.1)
		_flame.light_energy = 2.2 * _level * wob
		_flame_mesh.global_position = fp + Vector3(0, 0.07, 0)
		_flame_mesh.scale = Vector3(0.7, 1.0 + 0.25 * sin(_t * 17.0), 0.7) * _level

# A small black torch: a body with a bright lens, pointing along -Z in its own space (look_at aims it).
func _build_torch() -> Node3D:
	var root := Node3D.new()
	root.name = "Torch"
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.045
	cyl.bottom_radius = 0.036
	cyl.height = 0.2
	body.mesh = cyl
	body.rotation_degrees = Vector3(90, 0, 0)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.1, 0.1, 0.12)
	steel.metallic = 0.5
	steel.roughness = 0.45
	body.material_override = steel
	body.position = Vector3(0, 0, -0.1)
	root.add_child(body)
	var lens := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.04
	disc.bottom_radius = 0.04
	disc.height = 0.012
	lens.mesh = disc
	lens.rotation_degrees = Vector3(90, 0, 0)
	lens.position = Vector3(0, 0, -0.205)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = TORCH_COLOR
	glass.emission_enabled = true
	glass.emission = TORCH_COLOR
	glass.emission_energy_multiplier = 3.0
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.material_override = glass
	root.add_child(lens)
	return root

# The lighter's flame: a bright teardrop above a tiny case.
func _build_flame() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "LighterFlame"
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.14
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.4)
	mat.emission_enabled = true
	mat.emission = FLAME_COLOR
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	var case := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.08, 0.025)
	case.mesh = box
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.6, 0.6, 0.62)
	steel.metallic = 0.8
	steel.roughness = 0.3
	case.material_override = steel
	case.position = Vector3(0, -0.1, 0)
	m.add_child(case)
	return m
