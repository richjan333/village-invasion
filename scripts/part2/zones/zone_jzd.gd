class_name ZoneJzd
extends RefCounted
# Farm staging. Part2Setpieces attaches the independent JzdFinale controller; the foreground comes from jzd_foreground.gd.
const Foreground = preload("res://scripts/part2/zones/jzd_foreground.gd")
const Details = preload("res://scripts/part2/zones/jzd_details.gd")
const Props = preload("res://scripts/part2/zones/jzd_props.gd")
const Dressing = preload("res://scripts/part2/zones/nature_dressing.gd")

# Dev jump points (route x) for `--jzd=<name>`, see Main._expand_dev_presets. act1..act3 follow the JZD v2 design (docs/DESIGN_jzd_v2.md);
# until the climb exists they point at the same places as the current finale (node1..node3 also pick the matching finale stage).
const STAGES := {
	"gate": 1736.0, "yard": 1776.0, "window": 1806.0, "finale": 1834.0,
	"node1": 1850.0, "node2": 1880.0, "node3": 1910.0, "end": 1940.0,
	"act1": 1736.0, "act2": 1834.0, "act3": 1910.0,
}

static func stage_x(name: String) -> float:
	if JzdTower.spot(name).x >= 0.0:
		return JzdTower.spot(name).x
	return float(STAGES.get(name, -1.0))

# Height of a tower spot (t1..t4, leap); the other spots stand on the ground.
static func stage_y(name: String) -> float:
	return JzdTower.spot(name).y

static func build(k: Part2Kit, x0: float, x1: float) -> void:
	preload("res://scripts/part2/zones/route_details.gd").jzd(k)
	k.prop("moped", Vector3(1750.0, 0.0, -4.4), 1.0, 20.0, true, false)      # between the gatehouse and the right pier (at 1758 it stood inside a hay stack)
	k.prop("van_1203", Vector3(1770.0, 0.0, -9.5), 1.0, 160.0, true, false)      # the cooperative's 1203 by the office (tools/make_van.py)      # somebody from the shift came on the Pionýr (tools/make_moped.py)
	var floor_block := k.ground(x0, x1, Color("414a4c"), -42, 12)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://shaders/farm_ground.gdshader")
	floor_block.material_override = floor_mat
	Details.live.clear()
	Details.tractors.clear()
	Details.bozenka = null
	Details.ship = null
	k.box(Vector3(1838, 0.015, -0.7), Vector3(220, 0.04, 5.5), Color("777b76"))
	for i in range(28):
		k.box(Vector3(1730 + i * 8, 0.045, -0.7), Vector3(0.045, 0.015, 5.5), Color("414b50"))
	# World sections remain independently culled after batching.
	for i in range(4):
		var section := Node3D.new()
		section.name = "JzdSection%d" % i
		k.root.add_child(section)
		var d := Part2Kit.new(section)
		match i:
			0: Details.entrance(d)
			1: Details.barn(d)
			2: Details.yard(d, 1832, 1880)
			3: Details.yard(d, 1880, 1948)
		Art.merge_static(section, Details.live)
	Details.skyline(k)
	Props.build(k)
	Foreground.build(k, x0, x1)
	Foreground.lamps(k)
	Foreground.verge(k, x0, x1)
	Dressing.jzd(k, x0, x1)
	preload("res://scripts/part2/zones/jzd_depth.gd").build(k, x0, x1)
	if JzdTower.active:
		JzdTower.build(k)
	var life := JzdLife.new()
	k.root.add_child(life)
	life.setup(k, Details.bozenka, Details.tractors, Details.ship)
	# No meshes, lights, collision, scripts or interactions on the future beam nodes.
	for i in range(3):
		var marker := Node3D.new()
		marker.name = "BeamNode%d" % (i + 1)
		marker.position = Vector3(1850 + i * 30, 3, 0)
		k.root.add_child(marker)

static func encounters() -> Array:
	return [
		{"x": 1770.0, "waves": [[["burrower", 2, "both"], ["rider", 1, "R"], ["runner", 3, "R"]]], "label": "Vrátnice prázdná. Dvůr bohužel ne."},
		{"x": 1792.0, "waves": [[["burrower", 2, "R"], ["runner", 3, "both"]]], "label": "Z výdejního okna volá teta Boženka! Prosekej se k ní."},
	]

static func evidence() -> Dictionary:
	return {}
