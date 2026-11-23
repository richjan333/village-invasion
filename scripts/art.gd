@tool
class_name Art
extends RefCounted
# Loads game models and their presentation; Kaja uses the generated skinned hero.
const TRIPO_HERO := preload("res://scripts/visual/kaja_tripo.gd")
const TRIPO_VILLAGER := preload("res://scripts/visual/villager_tripo.gd")
# Villagers with a generated skinned body (NPC only; the crowd merges meshes and keeps the vinyl models).
const UV_PROPS := {"uv_official_chair": "res://assets/tripo/uv/official_chair.glb", "uv_official_secretary": "res://assets/tripo/uv/official_secretary.glb", "uv_official_writer": "res://assets/tripo/uv/official_writer.glb",
	"uv_table": "res://assets/tripo/uv/uv_table.glb", "uv_chairseat": "res://assets/tripo/uv/uv_chairseat.glb", "uv_projector": "res://assets/tripo/uv/uv_projector.glb", "uv_typewriter": "res://assets/tripo/uv/uv_typewriter.glb",
	"uv_chandelier": "res://assets/tripo/uv/uv_chandelier.glb", "uv_loudspeaker": "res://assets/tripo/uv/uv_loudspeaker.glb", "uv_door": "res://assets/tripo/uv/uv_door.glb", "uv_clock": "res://assets/tripo/uv/uv_clock.glb",
	"uv_crt": "res://assets/tripo/uv/uv_crt.glb", "uv_phone": "res://assets/tripo/uv/uv_phone.glb", "uv_radio": "res://assets/tripo/uv/uv_radio.glb", "uv_bookshelf": "res://assets/tripo/uv/uv_bookshelf.glb",
	"uv_coatrack": "res://assets/tripo/uv/uv_coatrack.glb", "uv_plant": "res://assets/tripo/uv/uv_plant.glb", "uv_floorlamp": "res://assets/tripo/uv/uv_floorlamp.glb", "uv_trashbin": "res://assets/tripo/uv/uv_trashbin.glb",
	# Story props (tools/tripo_props.py): they replace the procedural models of the same name (--legacy-uv restores those).
	"mothership": "res://assets/tripo/story/mothership.glb", "raketa": "res://assets/tripo/story/raketa.glb",
	"oak": "res://assets/tripo/story/oak.glb", "oak2": "res://assets/tripo/story/oak2.glb", "oak3": "res://assets/tripo/story/oak.glb",
	"pine": "res://assets/tripo/story/pine.glb", "pine2": "res://assets/tripo/story/pine2.glb",
	"uv_official_commander": "res://assets/tripo/story/uv_official_commander.glb", "uv_official_operator": "res://assets/tripo/story/uv_official_operator.glb", "cmelak": "res://assets/tripo/story/cmelak.glb", "command_desk": "res://assets/tripo/story/command_desk.glb", "console_bank": "res://assets/tripo/story/console_bank.glb", "specimen_tube": "res://assets/tripo/story/specimen_tube.glb", "heal_station": "res://assets/tripo/story/heal_station.glb", "helm": "res://assets/tripo/story/helm.glb", "farmhouse": "res://assets/tripo/story/farmhouse.glb", "church": "res://assets/tripo/story/church.glb", "haystack": "res://assets/tripo/story/haystack.glb", "parachute_barrel": "res://assets/tripo/story/parachute_barrel.glb", "fruit_tree": "res://assets/tripo/story/fruit_tree.glb", "bush_round": "res://assets/tripo/story/bush_round.glb", "lamp2": "res://assets/tripo/story/lamp2.glb", "lamp": "res://assets/tripo/story/lamp.glb", "trash_bin": "res://assets/tripo/story/trash_bin.glb", "flowerbed": "res://assets/tripo/story/flowerbed.glb", "phonebooth": "res://assets/tripo/story/phonebooth.glb", "combine": "res://assets/tripo/story/combine.glb", "jzd_saucer": "res://assets/tripo/story/jzd_saucer.glb", "saucer_fighter": "res://assets/tripo/story/saucer_fighter.glb", "beamgun": "res://assets/tripo/story/beamgun.glb",
	"cow_suit": "res://assets/tripo/story/cow_suit.glb", "bench": "res://assets/tripo/story/bench.glb", "shrine": "res://assets/tripo/story/shrine.glb", "beehives": "res://assets/tripo/story/beehives.glb",
	"high_seat": "res://assets/tripo/story/high_seat.glb", "fuel_bowser": "res://assets/tripo/story/fuel_bowser.glb", "alien_crate": "res://assets/tripo/story/alien_crate.glb",
	"tatra813_tanker": "res://assets/tripo/story/tatra813_tanker.glb",
	"milk_churn": "res://assets/tripo/story/milk_churn.glb", "feeding_rack": "res://assets/tripo/story/feeding_rack.glb",
	# Batch 5 (2026-11-08): barricade cover, crates, barrels, hedges.
	"sandbags": "res://assets/tripo/story/sandbags.glb", "hay": "res://assets/tripo/story/hay.glb", "panels": "res://assets/tripo/story/panels.glb", "crate": "res://assets/tripo/story/crate.glb", "crate_small": "res://assets/tripo/story/crate_small.glb", "barrel": "res://assets/tripo/story/barrel.glb", "hedge": "res://assets/tripo/story/hedge.glb", "hedge3": "res://assets/tripo/story/hedge3.glb",
	"hedge2": "res://assets/tripo/story/hedge2.glb", "car_vb": "res://assets/tripo/story/car_vb.glb", "carpet_rack": "res://assets/tripo/story/carpet_rack.glb", "doghouse": "res://assets/tripo/story/doghouse.glb", "scarecrow": "res://assets/tripo/story/scarecrow.glb", "hen": "res://assets/tripo/story/hen.glb", "rooster": "res://assets/tripo/story/rooster.glb",
	# Batch 6 (2026-11-08): ground clutter, farm landmarks, ship machines.
	"rock_a": "res://assets/tripo/story/rock_a.glb", "rock_b": "res://assets/tripo/story/rock_b.glb", "rock_moss": "res://assets/tripo/story/rock_moss.glb", "stump": "res://assets/tripo/story/stump.glb", "log": "res://assets/tripo/story/log.glb", "fern": "res://assets/tripo/story/fern.glb", "water_tower": "res://assets/tripo/story/water_tower.glb", "silo": "res://assets/tripo/story/silo.glb", "trailer": "res://assets/tripo/story/trailer.glb", "round_bale": "res://assets/tripo/story/round_bale.glb", "windsock": "res://assets/tripo/story/windsock.glb", "cargo_robot": "res://assets/tripo/story/cargo_robot.glb", "cleaning_robot": "res://assets/tripo/story/cleaning_robot.glb", "camera_drone": "res://assets/tripo/story/camera_drone.glb", "stasis_pod": "res://assets/tripo/story/stasis_pod.glb", "centrifuge": "res://assets/tripo/story/centrifuge.glb", "holo_table": "res://assets/tripo/story/holo_table.glb", "terminal": "res://assets/tripo/story/terminal.glb",
	# Batch 7 (2026-11-09): the furniture of Kája's house (the Committee TV, radio, lamp, plant, coat rack and chandelier are reused for it).
	"crt": "res://assets/tripo/story/crt.glb", "radio": "res://assets/tripo/story/radio.glb", "floorlamp": "res://assets/tripo/story/floorlamp.glb", "plant": "res://assets/tripo/story/plant.glb", "coatrack": "res://assets/tripo/story/coatrack.glb", "chandelier": "res://assets/tripo/story/chandelier.glb", "bed": "res://assets/tripo/story/bed.glb", "wardrobe": "res://assets/tripo/story/wardrobe.glb", "nightstand": "res://assets/tripo/story/nightstand.glb", "desk": "res://assets/tripo/story/desk.glb", "chair": "res://assets/tripo/story/chair.glb", "fridge": "res://assets/tripo/story/fridge.glb", "kitchen": "res://assets/tripo/story/kitchen.glb", "sofa": "res://assets/tripo/story/sofa.glb", "sofa_cs": "res://assets/tripo/story/sofa_cs.glb", "tvstand": "res://assets/tripo/story/tvstand.glb", "coffeetable": "res://assets/tripo/story/coffeetable.glb", "wallunit": "res://assets/tripo/story/wallunit.glb", "bunkbed": "res://assets/tripo/story/bunkbed.glb", "kidsdesk": "res://assets/tripo/story/kidsdesk.glb", "wallshelf": "res://assets/tripo/story/wallshelf.glb", "guitar": "res://assets/tripo/story/guitar.glb", "amp": "res://assets/tripo/story/amp.glb", "boombox": "res://assets/tripo/story/boombox.glb", "phonetable": "res://assets/tripo/story/phonetable.glb",
	# Batch 8 (2026-11-09): repair plant machines, tools, milk truck, waste container.
	"lathe": "res://assets/tripo/story/lathe.glb", "milling_machine": "res://assets/tripo/story/milling_machine.glb", "workbench": "res://assets/tripo/story/workbench.glb", "forklift": "res://assets/tripo/story/forklift.glb", "wheelbarrow": "res://assets/tripo/story/wheelbarrow.glb", "crane_trolley": "res://assets/tripo/story/crane_trolley.glb", "milk_truck": "res://assets/tripo/story/milk_truck.glb", "waste_container": "res://assets/tripo/story/waste_container.glb"}
# Tripo props replace whole models everywhere (static GLBs; --legacy-props restores the old ones).
const TRIPO_PROPS := {"car_teal": "res://assets/tripo/props/car_skoda.glb", "car_pink": "res://assets/tripo/props/car_trabant.glb", "car_wartburg": "res://assets/tripo/props/car_wartburg.glb",
	"tractor": "res://assets/tripo/story/zetor.glb", "cow": "res://assets/tripo/props/cow.glb", "cow2": "res://assets/tripo/props/cow2.glb",
	"rider": "res://assets/tripo/props/rider.glb",      # the burrower stays the original drill model
	"runner": "res://assets/tripo/props/alien_runner.glb", "runner_rig": "res://assets/tripo/props/alien_runner_rig.glb", "heavy": "res://assets/tripo/props/alien_heavy.glb", "heavy_rig": "res://assets/tripo/props/alien_heavy_rig.glb", "villager_cap_rig": "res://assets/tripo/neighbours/villager_cap_rig.glb", "milan_rig": "res://assets/tripo/neighbours/milan_rig.glb", "villager_m3_rig": "res://assets/tripo/neighbours/villager_m3_rig.glb", "villager_scarf_rig": "res://assets/tripo/neighbours/villager_scarf_rig.glb", "villager_f2_rig": "res://assets/tripo/neighbours/villager_f2_rig.glb", "villager_f3_rig": "res://assets/tripo/neighbours/villager_f3_rig.glb", "villager_old_rig": "res://assets/tripo/neighbours/villager_old_rig.glb", "drone": "res://assets/tripo/props/alien_drone.glb"}
# Carrying poses of the barricade builders: pre-posed Tripo bodies with the hands out in front (the load is added by CarrierPose).
# Panicking townspeople for the crowd: one rigid mid-sprint mesh each (the crowd only bobs and leans them).
const TRIPO_PANIC := ["villager_cap_panic", "villager_m3_panic", "villager_scarf_panic", "villager_f2_panic", "villager_f3_panic", "villager_old_panic"]
const TRIPO_CARRIERS := {"villager_cap_panic": "res://assets/tripo/neighbours/villager_cap_panic.glb", "villager_m3_panic": "res://assets/tripo/neighbours/villager_m3_panic.glb", "villager_scarf_panic": "res://assets/tripo/neighbours/villager_scarf_panic.glb", "villager_f2_panic": "res://assets/tripo/neighbours/villager_f2_panic.glb", "villager_f3_panic": "res://assets/tripo/neighbours/villager_f3_panic.glb", "villager_old_panic": "res://assets/tripo/neighbours/villager_old_panic.glb", "villager_cap_carry": "res://assets/tripo/neighbours/villager_cap_carry.glb", "villager_m3_carry": "res://assets/tripo/neighbours/villager_m3_carry.glb", "villager_scarf_carry": "res://assets/tripo/neighbours/villager_scarf_carry.glb", "villager_f2_carry": "res://assets/tripo/neighbours/villager_f2_carry.glb", "villager_f3_carry": "res://assets/tripo/neighbours/villager_f3_carry.glb", "villager_old_carry": "res://assets/tripo/neighbours/villager_old_carry.glb", "villager_cap_tuck": "res://assets/tripo/neighbours/villager_cap_tuck.glb", "villager_m3_tuck": "res://assets/tripo/neighbours/villager_m3_tuck.glb", "villager_scarf_tuck": "res://assets/tripo/neighbours/villager_scarf_tuck.glb", "villager_f2_tuck": "res://assets/tripo/neighbours/villager_f2_tuck.glb", "villager_f3_tuck": "res://assets/tripo/neighbours/villager_f3_tuck.glb", "villager_old_tuck": "res://assets/tripo/neighbours/villager_old_tuck.glb"}
const TRIPO_VILLAGERS := {"villager_cap": "res://assets/tripo/neighbours/villager_cap_aim.glb", "villager_m3": "res://assets/tripo/neighbours/villager_m3_aim.glb", "villager_scarf": "res://assets/tripo/neighbours/villager_scarf_aim.glb", "villager_f2": "res://assets/tripo/neighbours/villager_f2_aim.glb", "villager_f3": "res://assets/tripo/neighbours/villager_f3_aim.glb", "villager_old": "res://assets/tripo/neighbours/villager_old_aim.glb", "milan": "res://assets/tripo/neighbours/milan_walk.glb"}

static var _toon: Shader = load("res://shaders/toon.gdshader")
static var _outline_mat: ShaderMaterial = null
static var _cache := {}

static var _outline_thin := {}
static var visual := VisualStyle.new()
const VISUAL_MODELS := {
	"house_a":"house_a_bevel", "house_c":"house_c_bevel", "house_bungalow":"house_bungalow_bevel",
	"car_teal":"car_teal_bevel", "car_pink":"car_pink_bevel", "car_wartburg":"car_wartburg_bevel",
	"fence":"fence_bevel", "lamp":"lamp_bevel", "visual_planter":"preview_planter",
	"panelak_t5":"panelak_t5_refined", "panelak_t6":"panelak_t6_refined", "panelak_t7":"panelak_t7_refined",
	"hriste":"hriste_refined", "pine":"pine_lab", "pine2":"pine2_lab",
	"kulturni_dum":"kulturni_dum", "obchodni_dum":"obchodni_dum", "uv":"uv",
}
static var no_outline := false     # dev: gallery --nooutline to inspect geometry

# F toggles the window flashing (photosensitivity): all lit panes share one material
static func set_window_calm(on: bool) -> void:
	if _tvwin_mat == null:
		_tvwin_mat = ShaderMaterial.new()
		_tvwin_mat.shader = _tvwin
	_tvwin_mat.set_shader_parameter("calm", 1.0 if on else 0.0)

static func outline_material(width := 0.0) -> ShaderMaterial:
	if no_outline:
		width = 0.0001
	if width > 0.0:
		var k := snappedf(width, 0.001)
		if not _outline_thin.has(k):
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/outline.gdshader")
			m.set_shader_parameter("width", k)
			_outline_thin[k] = m
		return _outline_thin[k]
	if _outline_mat == null:
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = load("res://shaders/outline.gdshader")
	return _outline_mat

# Models made by tools/make_characters.py: finer outlines, and no outline at all on the small face parts.
const CHAR_MODELS := ["hero", "milan", "villager_cap", "villager_scarf", "villager_old", "villager_m3", "villager_f2", "villager_f3", "runner", "heavy", "drone", "rider", "burrower"]
const NO_OUTLINE := ["eyewhite", "pupilblack", "glint", "mouthdark", "nostril", "teeth", "lipm_", "iris_", "blush"]
const CHAR_OUTLINE := 0.013
const NO_SHADOW_MODELS := ["hedge", "hedge2", "hedge3", "fence_wire", "fence", "plant", "oak", "oak2", "oak3", "pine", "pine2", "fruit_tree", "bush_round"]   # the crowns are thousands of triangles: no shadow-cascade pass for them

static func toon(color: Color, emission := Color.BLACK, energy := 0.0, outline := true, ow := 0.0, vcol := false, vsrgb := false) -> ShaderMaterial:
	var key := "%s|%s|%s|%s|%s|%s|%s" % [color.to_html(), emission.to_html(), energy, outline, ow, vcol, vsrgb]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _toon
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("emission_color", Vector3(emission.r, emission.g, emission.b))
	m.set_shader_parameter("emission_energy", energy)
	m.set_shader_parameter("use_vertex_color", vcol)
	m.set_shader_parameter("vertex_srgb", vsrgb)
	if ow > 0.0:
		m.set_shader_parameter("rim", 0.32)
		m.set_shader_parameter("band_soft", 0.22)
	if outline:
		m.next_pass = outline_material(ow)
	_cache[key] = m
	return m

static var _fabric: Shader = load("res://shaders/fabric.gdshader")
static var _mono: Shader = load("res://shaders/monoscope.gdshader")
static var _tvwin: Shader = load("res://shaders/tvwindow.gdshader")
static var _tvwin_mat: ShaderMaterial = null
static var _tint_hue := -1.0      # alien kinds get their own hue (emissive parts keep theirs)
const ALIEN_HUES := {"runner": 0.96, "heavy": 0.30, "drone": 0.07}
static var _building := false
const BUILDING_PREFIXES := ["house_", "panelak", "shop_a", "samoska", "posta", "kulturak", "hasicarna", "kaple"]
const WINDOW_PANES := ["winglass", "winlit", "atticglass", "doorglass", "stairglass", "stairwin"]
static var _pattern: Shader = load("res://shaders/pattern.gdshader")
static var _soil: Shader = load("res://shaders/soil.gdshader")
static var _shiny: Shader = load("res://shaders/shiny.gdshader")

const FABRIC_KINDS := {"plain": 0, "knit": 1, "denim": 2, "shell": 3, "chevron": 4, "plaid": 5, "floral": 6, "dots": 7,
	"tweed": 8, "alien": 9, "cord": 10, "leather": 11, "stripes": 12, "apron": 13, "hair": 14, "skin": 15, "plate": 16, "tex": 17}

# Procedural fabric: material name "pat|kind|#A|#B|#C|perimeter|p1,p2,p3,p4" (see tools/charlib.py).
static func fabric(spec: String, outline := true) -> ShaderMaterial:
	var key := "FAB%s|%s" % [spec, outline]
	if _cache.has(key):
		return _cache[key]
	var f := spec.split("|")
	var m := ShaderMaterial.new()
	m.shader = _fabric
	var kind_name := f[1]
	m.set_shader_parameter("kind", FABRIC_KINDS.get(kind_name, 0))
	m.set_shader_parameter("col_a", Color(f[2]))
	m.set_shader_parameter("col_b", Color(f[3]))
	m.set_shader_parameter("col_c", Color(f[4]))
	m.set_shader_parameter("perimeter", float(f[5]))
	var pr := f[6].split(",")
	var pv := Vector4(0, 0, 0, 0)
	for i in mini(pr.size(), 4):
		pv[i] = float(pr[i])
	m.set_shader_parameter("prm", pv)
	if kind_name in ["shell", "chevron", "leather"]:
		m.set_shader_parameter("sheen", 0.5)
	if outline:
		var w := 0.007 if kind_name == "skin" else (0.009 if kind_name == "hair" else CHAR_OUTLINE)
		m.next_pass = outline_material(w)
	_cache[key] = m
	return m

# Painted-texture material (character faces): the glb carries an albedo texture on a plain material.
static func painted(tex: Texture2D, outline := true) -> ShaderMaterial:
	var key := "PNT%s|%s" % [tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id()), outline]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _fabric
	m.set_shader_parameter("kind", 17)
	m.set_shader_parameter("tex", tex)
	if outline:
		m.next_pass = outline_material(0.007)
	_cache[key] = m
	return m

# TV test card sized to a screen mesh (uses the mesh's own bounds so any CRT model works).
static func monoscope(half: Vector2, centre: Vector2, seed_v := 0.0) -> ShaderMaterial:
	var key := "MONO%s|%s|%s" % [half, centre, seed_v]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _mono
	m.set_shader_parameter("half_size", half)
	m.set_shader_parameter("centre", centre)
	m.set_shader_parameter("seed", seed_v)
	_cache[key] = m
	return m

static func pattern(a: Color, b: Color, mode: int, cell: float, use_xz := false, origin := Vector2.ZERO, extent := Vector2.ONE, seed_v := 0.0) -> ShaderMaterial:
	if mode == 9 and use_xz:
		var tile_key := "PBR_PAVING"+str([a,b])
		if not _cache.has(tile_key):
			var paving := ShaderMaterial.new()
			paving.shader = preload("res://shaders/visual/paving.gdshader")
			paving.set_shader_parameter("base_color",a.lerp(b,0.5))
			TileTex.apply(paving,"paving")
			_cache[tile_key]=paving
		return _cache[tile_key]
	var key := "PAT%s|%s|%d|%s|%s|%s|%s|%s" % [a.to_html(), b.to_html(), mode, cell, use_xz, origin, extent, seed_v]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _pattern
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("use_xz", use_xz)
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("extent", extent)
	m.set_shader_parameter("seed", seed_v)
	_cache[key] = m
	return m

static func soil(color: Color) -> ShaderMaterial:
	var key := "SOIL" + color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _soil
	m.set_shader_parameter("albedo", color)
	_cache[key] = m
	return m

# Reflective variant of toon(): metal/clearcoat surfaces such as car paint, chrome and pipes.
static func shiny(color: Color, metallic := 0.6, rough := 0.25, emission := Color.BLACK, energy := 0.0, outline := false) -> ShaderMaterial:
	var key := "S%s|%s|%s|%s|%s|%s" % [color.to_html(), metallic, rough, emission.to_html(), energy, outline]
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shiny
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("metallic_amt", metallic)
	m.set_shader_parameter("rough_amt", rough)
	m.set_shader_parameter("emission_color", Vector3(emission.r, emission.g, emission.b))
	m.set_shader_parameter("emission_energy", energy)
	if outline:
		m.next_pass = outline_material()
	_cache[key] = m
	return m

# True when the Tripo version of a prop is in use (the file exists and --legacy-uv is not given).
static func has_tripo(model_name: String) -> bool:
	return UV_PROPS.has(model_name) and not "--legacy-uv" in OS.get_cmdline_user_args() and ResourceLoader.exists(UV_PROPS[model_name])

# Returns an instance of assets/models/<name>.glb restyled as toon, or null if missing. The instance carries meta "art_model" = <name> (dev close-ups find it by that).
static func model(model_name: String, outline := true, tripo := false) -> Node3D:
	var inst := _model(model_name, outline, tripo)
	if inst != null:
		inst.set_meta("art_model", model_name)
	return inst

static func _model(model_name: String, outline: bool, tripo: bool) -> Node3D:
	if model_name == "lamp" and not "--tripo-lamp" in OS.get_cmdline_user_args():
		return street_lamp(outline)
	var path := "res://assets/visual/%s.glb" % VISUAL_MODELS[model_name] if VISUAL_MODELS.has(model_name) else "res://assets/models/%s.glb" % model_name
	var is_carrier := TRIPO_CARRIERS.has(model_name) and not "--legacy-villagers" in OS.get_cmdline_user_args() and ResourceLoader.exists(TRIPO_CARRIERS[model_name])
	if UV_PROPS.has(model_name) and not "--legacy-uv" in OS.get_cmdline_user_args() and ResourceLoader.exists(UV_PROPS[model_name]):
		return _uv_prop(model_name)
	var is_prop := is_carrier or TRIPO_PROPS.has(model_name) and not "--legacy-props" in OS.get_cmdline_user_args() and ResourceLoader.exists(TRIPO_PROPS[model_name])
	if is_prop:
		path = TRIPO_CARRIERS[model_name] if is_carrier else TRIPO_PROPS[model_name]
	var is_tripo := tripo and TRIPO_VILLAGERS.has(model_name) and not "--legacy-villagers" in OS.get_cmdline_user_args() and ResourceLoader.exists(TRIPO_VILLAGERS[model_name])
	if is_tripo:
		path = TRIPO_VILLAGERS[model_name]
	if not ResourceLoader.exists(path):
		push_warning("missing model " + path)
		return null
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	# The importer wraps the scene's single root object in an extra node; unwrap it
	# so callers can address LegL, GunPivot, ... directly.
	if inst.get_child_count() == 1 and inst.get_child(0) is Node3D:
		var inner := inst.get_child(0) as Node3D
		inst.remove_child(inner)
		inst.free()
		inst = inner
	if model_name == "hero" and not "--legacy-hero" in OS.get_cmdline_user_args():
		TRIPO_HERO.attach(inst)
	if is_prop:
		TRIPO_VILLAGER.apply_skin(inst)
		if model_name in METAL_TRIPO:
			TRIPO_VILLAGER.shine(inst)
		elif model_name in MATTE_TRIPO:
			_matte(inst)
			if model_name in NEEDLE_TREES:
				_needles(inst)
		if is_carrier and not model_name.ends_with("_panic"):
			TRIPO_VILLAGER.measure_carry(inst, model_name.ends_with("_tuck"))
		if (model_name in CHAR_MODELS or (is_carrier and not model_name.ends_with("_panic"))) and model_name != "heavy":      # heavy: wide stance, the knee axis would miss the leg; rigid legs swing like pendulums
			Rig.split_legs(inst)
		return inst
	if is_tripo:
		TRIPO_VILLAGER.prepare(inst)
	set_civilian_pose(inst, false)
	if model_name in CHAR_MODELS and model_name!="hero":outline=false
	_tint_hue = ALIEN_HUES.get(model_name, -1.0)
	_building = false
	for bp in BUILDING_PREFIXES:
		if model_name.begins_with(bp):
			_building = true
	if model_name in CHAR_MODELS or model_name.begins_with("tv") or model_name == "crt":
		_restyle(inst, outline, model_name in CHAR_MODELS)
	else:
		visual.restyle(inst,model_name)
	if model_name.begins_with("oak") or model_name == "fruit_tree":
		VisualTrees.apply(inst,model_name)
	if model_name in CHAR_MODELS:
		Rig.split_legs(inst)
	return inst

# Metal props keep their shine where the baked metal map says metal (Rich, 2026-11-08: non-metal matte, metal glossy); they are not flattened by _matte().
const METAL_TRIPO := ["lathe", "milling_machine", "workbench", "forklift", "wheelbarrow", "crane_trolley", "milk_truck", "waste_container", "chair", "fridge", "kitchen", "boombox", "amp", "floorlamp", "coatrack", "chandelier", "car_teal", "car_pink", "car_wartburg", "tractor", "car_vb", "combine", "fuel_bowser", "cmelak", "raketa", "barrel", "milk_churn", "alien_crate", "saucer_fighter", "jzd_saucer", "mothership", "beamgun", "cargo_robot", "cleaning_robot", "camera_drone", "centrifuge", "holo_table", "terminal", "stasis_pod", "command_desk", "console_bank", "helm", "heal_station", "specimen_tube", "silo", "lamp", "lamp2", "trash_bin", "phonebooth", "uv_projector", "uv_typewriter", "uv_phone", "uv_clock", "uv_loudspeaker"]
# Tripo bakes come with glossy ORM maps; leaves, bark, straw, feathers and old wood must stay matte (Rich, 2026-11-06: "stromy z tripa byly lesklé").
const MATTE_TRIPO := ["oak", "oak2", "oak3", "pine", "pine2", "scarecrow", "hen", "rooster", "bench", "shrine", "beehives", "doghouse", "carpet_rack", "cow_suit", "cmelak", "raketa", "cow", "cow2",
	"high_seat", "fuel_bowser", "alien_crate", "milk_churn", "feeding_rack",
	"sandbags", "hay", "panels", "crate", "crate_small", "barrel", "hedge", "hedge2", "hedge3", "car_vb",
	"bed", "wardrobe", "nightstand", "desk", "sofa", "sofa_cs", "tvstand", "coffeetable", "wallunit", "bunkbed", "kidsdesk", "wallshelf", "guitar", "phonetable", "crt", "radio", "plant",
	"rock_a", "rock_b", "rock_moss", "stump", "log", "fern", "water_tower", "silo", "trailer", "round_bale", "windsock", "cargo_robot", "cleaning_robot", "camera_drone", "centrifuge", "holo_table", "terminal"]

# Everything Tripo below `root` loses its gloss (Rich: shiny trees again on the Zetor ride): every skin material is flattened, whatever the model.
static func matte_all(root: Node) -> void:
	var seen := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mats: Array = [mi.material_override]
		if mi.mesh:
			for surface in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(surface))
		for m in mats:
			var sm := m as ShaderMaterial
			if sm == null or sm.shader == null or seen.has(sm):
				continue
			seen[sm] = true
			var names := []
			for u in sm.shader.get_shader_uniform_list():
				names.append(u.name)
			if "min_roughness" in names:
				sm.set_shader_parameter("min_roughness", 0.9)
				sm.set_shader_parameter("metallic_value", 0.0)
				sm.set_shader_parameter("use_metallic", false)
				sm.set_shader_parameter("specular_amount", 0.12)
				sm.set_shader_parameter("rim_amount", 0.05)

static var _matte_cache := {}      # source material id -> shared matte ShaderMaterial (every oak shares one: the tree rows still merge)

static func _matte(root: Node3D) -> void:
	var nodes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		nodes.append(root)
	for mi: MeshInstance3D in nodes:
		for surface in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(surface) as ShaderMaterial
			var src := mi.mesh.surface_get_material(surface)
			if m == null or src == null:
				continue
			var key := src.get_instance_id()
			if not _matte_cache.has(key):
				m.set_shader_parameter("min_roughness", 0.9)
				m.set_shader_parameter("metallic_value", 0.0)
				m.set_shader_parameter("use_metallic", false)
				m.set_shader_parameter("specular_amount", 0.12)
				m.set_shader_parameter("rim_amount", 0.05)
				_matte_cache[key] = m
			mi.set_surface_override_material(surface, _matte_cache[key])

# Conifers get a needle texture over their green crown (tripo_character.gdshader: world-space bristles, the bark stays as baked).
const NEEDLE_TREES := ["pine", "pine2"]
const NEEDLE_AMOUNT := 0.8      # 0 = smooth crown as before (dev: --no-needles)

static func _needles(root: Node3D) -> void:
	if "--no-needles" in OS.get_cmdline_user_args():
		return
	var nodes: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		nodes.append(root)
	for mi: MeshInstance3D in nodes:
		for surface in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(surface) as ShaderMaterial
			if m != null:
				m.set_shader_parameter("needle_amount", NEEDLE_AMOUNT)

# A Czechoslovak town street lamp (2026-11-22, Rich: the Tripo "lamp" was a street lamp crossed with a power pole, stretched to 6 m and
# squeezed to 60 % across, so its crossbar with insulators hung at head height). Built in code: a tapered concrete pole, a bent steel arm
# along +x and a flat lamp head whose underside glows. The origin is on the ground at the pole; ~7 m high. `--tripo-lamp` restores the old model.
static func street_lamp(outline := true) -> Node3D:
	var root := Node3D.new()
	var concrete := toon(Color("9c9a92"), Color.BLACK, 0.0, outline)
	var steel := toon(Color("5d6268"), Color.BLACK, 0.0, outline)
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.075
	pm.bottom_radius = 0.13
	pm.height = 6.4
	pm.radial_segments = 10
	pole.mesh = pm
	pole.position = Vector3(0, 3.2, 0)
	pole.material_override = concrete
	root.add_child(pole)
	var foot := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.17
	fm.bottom_radius = 0.2
	fm.height = 0.5
	fm.radial_segments = 10
	foot.mesh = fm
	foot.position = Vector3(0, 0.25, 0)
	foot.material_override = concrete
	root.add_child(foot)
	# the arm: three straight pieces bending out and slightly down
	var pts := [Vector3(0, 6.25, 0), Vector3(0.25, 6.75, 0), Vector3(0.8, 6.95, 0), Vector3(1.55, 6.85, 0)]
	for i in 3:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.045
		sm.bottom_radius = 0.05
		sm.height = a.distance_to(b) + 0.06
		sm.radial_segments = 8
		seg.mesh = sm
		seg.material_override = steel
		var dir := (b - a).normalized()
		var axis := Vector3.UP.cross(dir)
		var basis := Basis.IDENTITY if axis.length() < 0.001 else Basis(axis.normalized(), Vector3.UP.angle_to(dir))
		seg.transform = Transform3D(basis, (a + b) * 0.5)
		root.add_child(seg)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.85, 0.16, 0.34)
	head.mesh = hm
	head.position = Vector3(1.75, 6.8, 0)
	head.rotation_degrees.z = -6.0
	head.material_override = steel
	root.add_child(head)
	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.7, 0.05, 0.26)
	glass.mesh = gm
	glass.position = Vector3(1.75, 6.7, 0)
	glass.rotation_degrees.z = -6.0
	glass.material_override = toon(Color("fff1cf"), Color("ffc983"), 1.6, false)
	glass.name = "light_glass"
	root.add_child(glass)
	return root

# Committee (ÚV) briefing room models (tools/tripo_uv.py): static Tripo meshes with the PBR skin shader; the officials come as rigid Body / Head / ArmL / ArmR pivots.
const LAMP_THIN := 0.6      # across the street (pole, crossbar, horn, insulators)
const LAMP_LOW := 1.2      # height
static func _uv_prop(model_name: String) -> Node3D:
	var inst := (load(UV_PROPS[model_name]) as PackedScene).instantiate() as Node3D
	if inst.get_child_count() == 1 and inst.get_child(0) is Node3D:
		var inner := inst.get_child(0) as Node3D
		inst.remove_child(inner)
		inst.free()
		inst = inner
	TRIPO_VILLAGER.apply_skin(inst)
	if model_name in METAL_TRIPO:
		TRIPO_VILLAGER.shine(inst)
	elif model_name in MATTE_TRIPO:
		_matte(inst)
		if model_name in NEEDLE_TREES:
			_needles(inst)
	if model_name == "cmelak":
		cmelak_nose(inst)
	if model_name == "lamp":
		# the Tripo street lamp is a 5 m pole 0.4 m thick with a 2.6 m crossbar: slimmer and a bit lower. Callers set the scale of the returned root, so
		# the thinning goes on a wrapper's child (the pole stays on the origin).
		var wrap := Node3D.new()
		wrap.add_child(inst)
		inst.scale = Vector3(LAMP_THIN, LAMP_LOW, LAMP_THIN)
		return wrap
	return inst

# The Tripo Čmelák's nose is an open ring (the baked propeller was cut away and the pilot shows through it): a dark engine face and a spinner close it.
# Coordinates are the model's own (tools/prepare_cmelak.py: the propeller axis is 3.33 m ahead of the origin and 2.05 m up).
static func cmelak_nose(model: Node3D) -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.17, 0.16, 0.16)
	dark.roughness = 0.9
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.72, 0.2, 0.14)
	red.roughness = 0.85
	var disc := MeshInstance3D.new()
	disc.name = "EngineFace"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.55
	cm.height = 0.5
	disc.mesh = cm
	disc.material_override = dark
	disc.rotation_degrees = Vector3(0, 0, 90)      # the cylinder's axis along the flight direction
	disc.position = Vector3(3.08, 2.0, 0.0)
	model.add_child(disc)
	var spinner := MeshInstance3D.new()
	spinner.name = "Spinner"
	var sm := SphereMesh.new()
	sm.radius = 0.27
	sm.height = 0.54
	spinner.mesh = sm
	spinner.material_override = red
	spinner.scale = Vector3(1.5, 1.0, 1.0)
	spinner.position = Vector3(3.34, 2.0, 0.0)
	model.add_child(spinner)

# A parked Čmelák stands with its propeller stopped at a slant.
static func cmelak_blade(model: Node3D) -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.13)
	dark.roughness = 0.9
	var blade := MeshInstance3D.new()
	blade.name = "ParkedBlade"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 1.95, 0.15)
	blade.mesh = bm
	blade.material_override = dark
	blade.position = Vector3(3.42, 2.0, 0.0)
	blade.rotation_degrees = Vector3(35, 0, 0)
	model.add_child(blade)

# True when a Tripo model exists for this name (e.g. the carrying pose of a neighbour).
static func has_tripo_carrier(model_name: String) -> bool:
	return TRIPO_CARRIERS.has(model_name) and not "--legacy-villagers" in OS.get_cmdline_user_args() and ResourceLoader.exists(TRIPO_CARRIERS[model_name])

# Villager models carry a relaxed replacement for the weapon-side arm.
# Select the matching presentation without removing an arm from unarmed civilians.
static func set_civilian_pose(root: Node3D, civilian: bool) -> void:
	var rest := root.get_node_or_null("RestArm") as Node3D
	if rest == null:
		return
	rest.visible = civilian
	var gun := root.get_node_or_null("GunPivot") as Node3D
	if gun:
		gun.visible = not civilian
	var back := root.get_node_or_null("ArmB") as Node3D
	if back:
		back.visible = true

# Bakes every mesh below `root` that is not part of (or inside) one of the `keep` nodes into one mesh with one surface per
# material: a villager has ~100 surfaces, but only ~16 distinct materials. `keep` are the animated pivots; hidden nodes are dropped.
static func merge_static(root: Node3D, keep: Array) -> void:
	# Keep instanced leaves when the source trunk meshes are merged/freed.
	for leaf:MultiMeshInstance3D in root.find_children("*","MultiMeshInstance3D",true,false):
		var parent:Node=leaf
		var protected:=false
		var xf:=Transform3D.IDENTITY
		while parent!=root:
			if parent in keep or (parent is Node3D and not parent.visible):protected=true;break
			if parent is Node3D:xf=parent.transform*xf
			parent=parent.get_parent()
			if parent==null:protected=true;break
		if not protected and leaf.get_parent()!=root:
			leaf.reparent(root,false)
			leaf.transform=xf
	var buckets := {}      # material -> SurfaceTool
	var gone: Array[Node] = []
	_collect_static(root, Transform3D.IDENTITY, keep, buckets, gone)
	if buckets.is_empty():
		return
	var am := ArrayMesh.new()
	var mats: Array = []
	for mat in buckets:
		(buckets[mat] as SurfaceTool).commit(am)
		mats.append(mat)
	var mi := MeshInstance3D.new()
	mi.name = "Merged"
	mi.mesh = am
	for i in mats.size():
		mi.set_surface_override_material(i, mats[i])      # set_flash() works on the override materials
	root.add_child(mi)
	for g in gone:
		g.get_parent().remove_child(g)
		g.queue_free()

static func _collect_static(n: Node3D, xf: Transform3D, keep: Array, buckets: Dictionary, gone: Array[Node]) -> void:
	for c in n.get_children():
		if not (c is Node3D) or c in keep or not (c as Node3D).visible or (c is Skeleton3D):
			continue
		var cx := xf * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).skin == null:
			var mi := c as MeshInstance3D
			if mi is Block:
				VisualWorld.freeze_block(mi)
			for si in mi.mesh.get_surface_count():
				var mat: Material = mi.material_override
				if mat == null:
					mat = mi.get_surface_override_material(si)
				if mat == null:
					mat = mi.mesh.surface_get_material(si)
				if not buckets.has(mat):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					st.set_material(mat)
					buckets[mat] = st
				(buckets[mat] as SurfaceTool).append_from(mi.mesh, si, cx)
			c.visible = false
			gone.append(c)
		_collect_static(c, cx, keep, buckets, gone)

static func _restyle(n: Node, outline: bool, thin := false) -> void:
	if n.has_meta("tripo_body"):
		return # Tripo keeps its baked PBR maps and hit-flash material.
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if String(mi.name).begins_with("screen") or String(mi.name) == "tvscreen":
			var bb := mi.mesh.get_aabb()
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, monoscope(Vector2(bb.size.x, bb.size.y) * 0.5, Vector2(bb.get_center().x, bb.get_center().y), float(abs(hash(String(n.name))) % 100) / 10.0))
			return
		for wp in WINDOW_PANES:
			if String(mi.name).begins_with(wp):
				if _tvwin_mat == null:
					_tvwin_mat = ShaderMaterial.new()
					_tvwin_mat.shader = _tvwin
				for s in mi.mesh.get_surface_count():
					mi.set_surface_override_material(s, _tvwin_mat)
				return
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			if _building and src is StandardMaterial3D and String(src.resource_name) == "glass":
				if _tvwin_mat == null:
					_tvwin_mat = ShaderMaterial.new()
					_tvwin_mat.shader = _tvwin
				mi.set_surface_override_material(s, _tvwin_mat)
			elif src is StandardMaterial3D and String(src.resource_name).begins_with("pat|"):
				mi.set_surface_override_material(s, fabric(String(src.resource_name), outline))
			elif src is StandardMaterial3D and (src as StandardMaterial3D).albedo_texture != null and not String(mi.name).begins_with("screen"):
				mi.set_surface_override_material(s, painted((src as StandardMaterial3D).albedo_texture, outline))
			elif src is StandardMaterial3D and thin and _is_face_part(String(src.resource_name)):
				var fm := src as StandardMaterial3D
				mi.set_surface_override_material(s, toon(fm.albedo_color, fm.emission if fm.emission_enabled else Color.BLACK, fm.emission_energy_multiplier if fm.emission_enabled else 0.0, false))
			elif src is StandardMaterial3D:
				var sm := src as StandardMaterial3D
				var em := sm.emission if sm.emission_enabled else Color.BLACK
				var energy := sm.emission_energy_multiplier if sm.emission_enabled else 0.0
				if energy < 0.5 and (sm.metallic >= 0.3 or sm.roughness <= 0.35) and not sm.vertex_color_use_as_albedo and not String(sm.resource_name).contains("vertex"):
					mi.set_surface_override_material(s, shiny(sm.albedo_color, sm.metallic * 0.9, maxf(sm.roughness, 0.1), em, energy, outline))
				else:
					var col := sm.albedo_color
					if String(sm.resource_name) == "MAT_leaf" and not sm.vertex_color_use_as_albedo and col.r > 0.95 and col.g > 0.95 and col.b > 0.95:
						col = Color(0.27, 0.5, 0.24)      # a few kit models (hedge, flowerbed) shipped a white leaf material without vertex colours
					# Finished invaders carry their own palette, including skin / armor separation.
					if _tint_hue >= 0.0 and energy < 0.5 and col.s > 0.12 and not String(sm.resource_name).begins_with("invader_"):
						col = Color.from_hsv(_tint_hue, col.s, col.v)
					mi.set_surface_override_material(s, toon(col, em, energy, outline and energy < 0.5 and not String(sm.resource_name).contains("leafcard"), CHAR_OUTLINE if thin else 0.0, sm.vertex_color_use_as_albedo or String(sm.resource_name).contains("vertex"), sm.vertex_color_is_srgb))
	for c in n.get_children():
		_restyle(c, outline, thin)

static func _is_face_part(n: String) -> bool:
	for p in NO_OUTLINE:
		if n.begins_with(p):
			return true
	return false

static func set_flash(root: Node, amount: float) -> void:
	# Tints every toon surface under root white; used for hit feedback.
	for c in root.get_children():
		set_flash(c, amount)
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m is ShaderMaterial:
				var dup: ShaderMaterial = mi.get_meta("flash_mat_%d" % s) if mi.has_meta("flash_mat_%d" % s) else null
				if dup == null:
					dup = (m as ShaderMaterial).duplicate()
					mi.set_meta("flash_mat_%d" % s, dup)
					mi.set_surface_override_material(s, dup)
				dup.set_shader_parameter("flash", amount)
