extends RefCounted
# Floor origin, +X forward, +Z toward the street camera. GLBs use the same contract.
const METAL := Color("252c3b")
const RIM := Color("7b899b")
const RED := Color("be4037")
const GOLD := Color("f6bd54")
const CYAN := Color("49fff0")

static func make(kind: String) -> Node3D:
	if ResourceLoader.exists("res://assets/models/%s.glb" % kind):
		return Art.model(kind)
	var root := Node3D.new()
	root.name = "Rider" if kind == "rider" else "Burrower"
	if kind == "rider":
		var wheel := Node3D.new()
		wheel.name = "Wheel"
		wheel.position.y = 0.33
		root.add_child(wheel)
		var tire := cylinder(wheel, "Tire", Vector3.ZERO, 0.33, 0.38, METAL)
		tire.rotation_degrees.x = 90
		var hub := cylinder(wheel, "Hub", Vector3(0, 0, 0.21), 0.19, 0.035, GOLD)
		hub.rotation_degrees.x = 90
		box(wheel, "Spoke", Vector3(0, 0, 0.24), Vector3(0.3, 0.055, 0.025), RED)
		box(root, "Body", Vector3(0, 0.54, 0), Vector3(0.7, 0.23, 0.5), METAL)
		var dome := cylinder(root, "Dome", Vector3(0, 0.71, 0), 0.31, 0.25, METAL)
		(dome.mesh as CylinderMesh).top_radius = 0.17
		box(root, "Shield", Vector3(0.41, 0.44, 0), Vector3(0.12, 0.43, 0.62), RED)
		box(root, "ShieldRim", Vector3(0.48, 0.45, 0), Vector3(0.035, 0.1, 0.64), GOLD)
		box(root, "Eye", Vector3(0.29, 0.77, 0), Vector3(0.23, 0.14, 0.38), CYAN, true)
		box(root, "Brow", Vector3(0.27, 0.86, 0), Vector3(0.31, 0.04, 0.45), RIM)
	else:
		cylinder(root, "Body", Vector3(0, 0.42, 0), 0.4, 0.65, METAL)
		cylinder(root, "Collar", Vector3(0, 0.22, 0), 0.46, 0.13, RED)
		var drill := cylinder(root, "Drill", Vector3(0, 0.95, 0), 0.37, 0.58, RIM)
		(drill.mesh as CylinderMesh).top_radius = 0.025
		for i in 3:
			cylinder(root, "DrillBand%d" % i, Vector3(0, 0.74 + i * 0.13, 0), 0.32 - i * 0.085, 0.05, GOLD)
		box(root, "Eye", Vector3(0, 0.55, 0.4), Vector3(0.43, 0.13, 0.06), CYAN, true)
		for side in [-1, 1]:
			box(root, "ClawL" if side < 0 else "ClawR", Vector3(side * 0.46, 0.23, 0), Vector3(0.25, 0.22, 0.42), GOLD)
	return root

static func box(root: Node3D, label: String, at: Vector3, size: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(root, label, at, mesh, color, glow)

static func cylinder(root: Node3D, label: String, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return part(root, label, at, mesh, color)

static func part(root: Node3D, label: String, at: Vector3, mesh: Mesh, color: Color, glow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.position = at
	node.mesh = mesh
	node.set_surface_override_material(0, Art.shiny(color, 0.65, 0.4, color if glow else Color.BLACK, 1.5 if glow else 0.0, true))
	root.add_child(node)
	return node
