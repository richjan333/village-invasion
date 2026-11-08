class_name FlightEnemy
extends Node3D
# Air enemies of the flight (grey box). They steer relative to the plane, so they stay on screen whatever its speed:
#   drone  – flies in from the right, holds a slot ahead of the plane and fires slow orbs, then leaves up and back.
#            Top speed 34 m/s: a plane at full throttle (40) can get past it and spray it from behind.
#   saucer – comes from behind at 46 m/s, weaves and rams. Counter: the spray cloud the plane leaves behind.
#   pickup – a chemical barrel on a parachute dropped by the tower operator; flying through it refills the tank.
# Jammed by the spray (gunk >= GUNK_LIMIT) an enemy stops, tumbles and falls.

const KINDS := {
	"drone": {"hp": 20, "radius": 0.8, "max_speed": 34.0, "accel": 22.0, "hold": 6.0, "cd": 2.0},
	"saucer": {"hp": 30, "radius": 1.1, "max_speed": 46.0, "accel": 30.0, "hold": 0.0, "cd": 0.0},
	"pickup": {"hp": 1, "radius": 1.4, "max_speed": 28.0, "accel": 4.0, "hold": 0.0, "cd": 0.0},
}
const GUNK_LIMIT := 0.45
const RAM_DMG := 12
const ORB_SPEED := 16.0

var kind := "drone"
var hp := 20
var radius := 0.8
var slot := Vector2.ZERO       # wanted offset from the plane (drone) / start offset (saucer, pickup)
var vel := Vector2.ZERO
var gunk := 0.0
var jammed := false
var dead := false
var leaving := false
var _cfg: Dictionary
var _age := 0.0
var _cd := 1.2
var _wobble := 0.0
var _body: Node3D

func setup(k: String, at: Vector3, wanted: Vector2, start_vel: Vector2) -> void:
	kind = k
	_cfg = KINDS[k]
	hp = int(_cfg.hp)
	radius = float(_cfg.radius)
	slot = wanted
	vel = start_vel
	position = at
	_wobble = randf() * TAU
	_build()

# One step. Returns an orb to fire as {pos, vel} or an empty dictionary.
func step(delta: float, plane: FlightPlane) -> Dictionary:
	_age += delta
	var shot := {}
	if jammed:
		vel.y -= 18.0 * delta
		vel.x = move_toward(vel.x, plane.speed * 0.6, 10.0 * delta)
		_body.rotate_z(delta * 7.0)
	else:
		match kind:
			"drone":
				leaving = leaving or _age > float(_cfg.hold) + 2.0
				var goal := plane.position + Vector3(slot.x, slot.y + sin(_age * 1.7 + _wobble) * 1.2, 0.0)
				if leaving:
					goal = plane.position + Vector3(-70.0, 30.0, 0.0)
				_steer(goal, plane, delta)
				_cd -= delta
				var dx := position.x - plane.position.x
				if not leaving and _cd <= 0.0 and dx > 3.0 and dx < 30.0:
					_cd = float(_cfg.cd)
					var d := (plane.position - position).normalized()
					shot = {"pos": position, "vel": Vector3(vel.x, vel.y, 0.0) + d * ORB_SPEED}
			"saucer":
				var dx := position.x - plane.position.x
				var weave := 0.0 if dx > -15.0 and dx < 0.0 else sin(_age * 2.3 + _wobble) * 2.0   # homes in for the ram
				var gy := plane.position.y + weave
				vel.x = move_toward(vel.x, float(_cfg.max_speed), float(_cfg.accel) * delta)
				vel.y = move_toward(vel.y, clampf((gy - position.y) * 2.0, -12.0, 12.0), 30.0 * delta)
			"pickup":
				vel = Vector2(float(_cfg.max_speed), -2.0)
				_body.rotate_y(delta * 1.5)
	position.x += vel.x * delta
	position.y += vel.y * delta
	if kind == "saucer" and _body:
		_body.rotate_y(delta * 6.0)
	return shot

# Keeps pace with the plane (feed-forward of its velocity) and closes the gap to the goal, within the drone's top speed.
func _steer(goal: Vector3, plane: FlightPlane, delta: float) -> void:
	var to := Vector2(goal.x - position.x, goal.y - position.y)
	var want := Vector2(plane.speed, plane.vy) + to * 1.8
	var top := float(_cfg.max_speed)
	if want.length() > top:
		want = want.normalized() * top
	vel = vel.move_toward(want, float(_cfg.accel) * delta)

func add_gunk(amount: float) -> void:
	if kind == "pickup" or jammed:
		return
	gunk += amount
	if gunk >= GUNK_LIMIT:
		jammed = true

func take_hit(dmg: int) -> void:
	if kind == "pickup":
		return
	hp -= dmg
	if hp <= 0:
		dead = true

# Grey boxes: drone = dark box with a red eye, saucer = flat disc with a dome, pickup = barrel under a parachute.
func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	match kind:
		"drone":
			var drone_model := FlightScenery._fit_model("drone", 2.2)      # the same Tripo alien drone as on the ground; the box below is the fallback
			if drone_model:
				_body.add_child(drone_model)
				return
			FlightPlane._box(_body, Vector3.ZERO, Vector3(1.2, 0.7, 1.2), FlightPlane._mat(Color(0.25, 0.27, 0.32)))
			var eye := FlightPlane._box(_body, Vector3(-0.6, 0.0, 0.0), Vector3(0.1, 0.3, 0.3), _glow(Color(1.0, 0.2, 0.15)))
			eye.name = "Eye"
		"saucer":
			var fighter := Art.model("saucer_fighter", false)      # assets/tripo/story: guns to -X, the boxes below are the fallback
			if fighter:
				_body.add_child(fighter)
				return
			var disc := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 1.3
			c.bottom_radius = 1.0
			c.height = 0.35
			disc.mesh = c
			disc.material_override = FlightPlane._mat(Color(0.55, 0.6, 0.66))
			_body.add_child(disc)
			FlightPlane._box(_body, Vector3(0, 0.3, 0), Vector3(0.7, 0.35, 0.7), _glow(Color(0.3, 1.0, 0.85)))
		"pickup":
			var chute_model := Art.model("parachute_barrel", false)      # assets/tripo/story/parachute_barrel.glb, centred; boxes below as the fallback
			if chute_model:
				chute_model.position.y = 1.45
				_body.add_child(chute_model)
				return
			var barrel := MeshInstance3D.new()
			var b := CylinderMesh.new()
			b.top_radius = 0.4
			b.bottom_radius = 0.4
			b.height = 0.9
			barrel.mesh = b
			barrel.material_override = FlightPlane._mat(Color(0.2, 0.55, 0.25))
			_body.add_child(barrel)
			var chute := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 1.6
			s.height = 1.4
			chute.mesh = s
			chute.position.y = 2.2
			chute.scale.y = 0.5
			chute.material_override = FlightPlane._mat(Color(0.95, 0.95, 0.9))
			_body.add_child(chute)

static func _glow(c: Color) -> StandardMaterial3D:
	var m := FlightPlane._mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 2.0
	return m
