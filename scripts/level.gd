class_name Level
extends Node3D
# Builds the whole first level in code: bedroom intro, then three zones
# (street, rooftops/scaffolds, village square) and the gate at the end.

# The suburb is four blocks of six family houses with a side street after each block (milestone 4); everything that used to follow the first
# eleven houses was pushed EX metres to the right.
const EX := 190.0
const ES_START := 150.0 + EX       # the three prefab estates (milestone 5) fill the stretch after the suburb
const ES_LEN := 340.0
const ES := ES_LEN - 65.0          # how far everything that used to follow the old estate moved on
const BLOCK := 6                 # family houses per block
const BLOCKS := 4
const ZONES := [
	{"name": "DOMEK", "x0": -17.5, "x1": 0.0},
	{"name": "RODINNÉ DOMKY", "x0": 0.0, "x1": 150.0 + EX},
	{"name": "SÍDLIŠTĚ", "x0": 150.0 + EX, "x1": 215.0 + EX + ES},
	{"name": "STARÁ OBEC", "x0": 215.0 + EX + ES, "x1": 300.0 + EX + ES},
	{"name": "TUZEX A HASIČI", "x0": 300.0 + EX + ES, "x1": 348.0 + EX + ES},
	{"name": "SÍDLIŠTĚ II", "x0": 348.0 + EX + ES, "x1": 390.0 + EX + ES},
	{"name": "OKRAJ OBCE", "x0": 390.0 + EX + ES, "x1": 455.0 + EX + ES + 10.0},
	{"name": "NÁMĚSTÍ MÍRU", "x0": 455.0 + EX + ES + 10.0, "x1": 1008.0},
	{"name": "SÍDLIŠTĚ ZA ÚV", "x0": 1008.0, "x1": 1168.0},      # part 2: see Part2.ZONES
	{"name": "PRŮMYSLOVÁ ZÓNA", "x0": 1168.0, "x1": 1348.0},
	{"name": "POLE", "x0": 1348.0, "x1": 1548.0},
	{"name": "LES", "x0": 1548.0, "x1": 1728.0},
	{"name": "JZD RUDÝ ŘÍJEN", "x0": 1728.0, "x1": 1948.0},
	{"name": "POLNÍ CESTA", "x0": 1948.0, "x1": 2240.0},      # part 3: see Part2.ZONES
	{"name": "LES ZA DRUŽSTVEM", "x0": 2240.0, "x1": 2420.0},
	{"name": "POLE U LETIŠTĚ", "x0": 2420.0, "x1": 2590.0},
	{"name": "AGROLETIŠTĚ", "x0": 2590.0, "x1": 2800.0},
]
static func _env_f(name: String, dflt: float) -> float:
	var v := OS.get_environment(name)
	return float(v) if v != "" else dflt

var setback := _env_f("SETBACK", 4.5)    # metres the family houses stand behind the old house line (front gardens)
# houses from Kája's own one on stand behind the front gardens; the old part on the left (his cutaway) keeps the old line
func _sb(x: float) -> float:
	return setback if x > -4.0 else 0.0

var foreground := _env_f("FG", 1.0) > 0.5

const MIN_X := -17.0
const MAX_X := 453.0 + EX + ES + 86.0
const END_X := 445.0 + EX + ES      # the village ends here; the square (milestone 6) follows
const SQ_X0 := END_X + 10.0         # the square: a paved arena where the first part ends at the Central Committee building
const SQ_X1 := SQ_X0 + 67.0
const SQ_ZF := 8.0                 # front edge (toward the camera) and back edge of the paving
const SQ_ZB := -33.0
const FACE_Z := 4.6
const ROAD_Z0 := 1.77     # the kerb: asphalt runs from here to the cut face
const CAR_Z := 2.15       # parked cars: near wheels on the pavement, the rest on the road
const LANE_Z := 3.7       # where the aliens walk (Enemy.LANE_Z mirrors this)
const GROUND_DIRT := Color(0.42, 0.30, 0.27)
const GROUND_GRASS := Color(0.30, 0.33, 0.30)

var bed_pos := Vector3(-12.5, 0.0, 0.0)
var gun_pos := Vector3(-13.0, 10.55, 0.0)
var win_x := -6.3
var trunk_lid: Node3D
var ladder: Node3D
var bed_solid: Solid
var door_pivot: Node3D
var milan: Npc
var phase2_nodes: Array = []     # barricades, crates, rubble and extra neighbours that appear after the first minute
var sites: Array[BarricadeSite] = []   # barricades built from junk by the neighbours
var _pending_covers: Array[Vector2] = []
var _pending_marks: Array = []
var interactables: Array = []    # {id, x, y, half, label}
var gun_node: Node3D
var siren_mat: ShaderMaterial
var siren_light: OmniLight3D
var ships: Array[Node3D] = []
var _clock := 0.0
var _flicker: Array = []

func zone_at(x: float) -> int:
	for i in ZONES.size():
		if x >= ZONES[i].x0 and x < ZONES[i].x1:
			return i
	return ZONES.size() - 1

func build() -> void:
	Game.level_min_x = MIN_X
	Game.level_max_x = MAX_X
	_peek_scenery()
	_ground()
	var n0 := get_child_count()
	_bedroom()
	_attic()
	_house_colliders()
	_door()
	_window_shafts()
	preload("res://scripts/house_polish.gd").apply(self, n0)
	_group_interior(n0)
	_layout()
	_milan()
	_garden_dressing()
	_build_keepouts()
	bus_stop_x = _free_near(77.5, 2.2, 12.0)
	if is_nan(bus_stop_x):
		bus_stop_x = 77.5
	_benches()
	_rubble()
	_roof_guards()
	_street_lamps()
	_mopeds()
	_dress_windows()
	_depth_rows()
	_west_backyards()
	Ambient.attach(self)
	Birds.attach(self)
	Animals.attach(self)
	_backdrop()
	_signs()
	_walls()
	_front_yards()
	_suburb_lawn()
	_collect_exterior()
	_street_dressing()
	_foreground_layer()
	Litter.attach(self)
	Dust.attach(self)
	Fires.attach(self)
	Beams.attach(self)
	Signage.attach(self)
	if use_scenery and ResourceLoader.exists(SCENERY_PATH):
		_load_scenery()
		Scaffold.strip_old(_scene_root)      # the old scaffold's planks and posts (the colliders stay); after --organize-scenery nothing is left to strip
		VillageGreen.strip_old(_scene_root)      # the well on the village green (likewise)
		_scenery.clear()
		EstatePolish.strip_old(_scene_root)      # tractor, chapel, old flat, old shops and kiosk; bigger fire station, playground off the pavement
		FenceDamage.tag(_scene_root)      # garden fences take stray alien bolts
		EstatePolish.build(self)      # new flat, Tuzex, butcher's and kiosk shop fronts
		_vary_parked_cars()      # the estate car parks were nearly all pink Trabants
	if use_scenery and _scene_root != null:
		var pavement := _box(Vector3(768.5, .055, .55), Vector3(177, .03, 2), Color("a6a297"))
		pavement.set_pattern(Color("b5afa2"), Color("a49f93"), 9, 1.2, true)
	# A separate post keeps the old-village sign out of the gate opening.
	_box(Vector3(690, 1.1, -.72), Vector3(.06, 2.2, .06), Color("5b615d"))
	_milan_path_dressing()
	OverlapFix.buildings(self)      # houses that grow into the house in front of them (side street rows) slide back; before the side streets' gardens are built
	SideStreetPolish.build(self)      # fences, gates, paths and flower beds in the side streets
	_milan_bushes()
	_left_barricade()
	OverlapFix.props(self)      # bins, barrels and crates standing inside parked cars slide out
	OverlapFix.trees(self)      # trees inside houses move along the street to a free spot
	preload("res://scripts/house_static_damage.gd").apply(self)
	Destructible.setup(self)
	Square.bake_nav(self)
	preload("res://scripts/neighbor_missions.gd").attach(self)

# ------------------------------------------------------------------ editable scenery
# Houses, trees, fences, lamps ... placed with _prop() are generated here once (`-- --bake-scenery`) into scenes/scenery.tscn, a small text scene of
# Prop nodes that you edit in the Godot editor. When that file exists the game uses it instead of the generated props (`-- --codeworld` ignores it).

const SCENERY_PATH := "res://scenes/scenery.tscn"
static var use_scenery := true
var _scenery: Array = []        # {node, model, outline, shadow, kids} of everything made by _prop()

# Props that are plain scenery: still a direct, untouched, visible child of the level and not referenced by the game logic.
func _scenery_entries() -> Array:
	var keep := {}
	for n in [gun_node, ladder, trunk_lid, door_pivot, milan] + ships + phase2_nodes:
		if n != null:
			keep[n] = true
	var out: Array = []
	for e in _scenery:
		var n: Node3D = e.node
		if not is_instance_valid(n) or n.get_parent() != self or keep.has(n) or not n.visible or n.get_child_count() != e.kids or n.get_script() != null:
			continue
		out.append(e)
	return out

# Static geometry made of Blocks, Solids and Undergrounds: direct, visible children of the level that the game logic does not hold on to.
func _static_nodes() -> Array:
	var keep := {}
	for n in [gun_node, ladder, trunk_lid, door_pivot, milan] + ships + phase2_nodes:
		if n != null:
			keep[n] = true
	var out: Array = []
	for c in get_children():
		if (c is Block or c is Solid or c is Underground) and not keep.has(c) and (c as Node3D).visible and not c.is_in_group("level_code"):
			out.append(c)
	return out

# scenes/scenery.tscn is instantiated once at the start: if it holds neighbour / barricade / parked-car markers, those (not the generator) decide who stands where.
func _peek_scenery() -> void:
	_use_markers = false
	if use_scenery and ResourceLoader.exists(SCENERY_PATH):
		_scene_root = (load(SCENERY_PATH) as PackedScene).instantiate() as Node3D
		for c in scenery_nodes(_scene_root):
			if c is NeighbourSpot or c is BarricadeSpot or c is ParkedCar:
				_use_markers = true
				break

# Every node of the scenery scene, however deep in the zone / kind folders (Node3D groups) it sits; the props' own model children are skipped.
static func scenery_nodes(root: Node) -> Array:
	var out: Array = []
	for c in root.get_children():
		if c is Prop or c is Block or c is Solid or c is Underground or c is NeighbourSpot or c is BarricadeSpot or c is StreetSign:
			out.append(c)
		elif c.get_class() == "Node3D" and c.get_script() == null:
			out.append_array(scenery_nodes(c))      # a folder
		else:
			out.append(c)
	return out

func _realize_markers() -> void:
	if not _use_markers:
		return
	for c in scenery_nodes(_scene_root):
		if c is NeighbourSpot:
			var n := c as NeighbourSpot
			_neighbour_realize(n.model, n.armed, n.mode, n.position, n.face, n.phase2, n.open_window)
			n.queue_free()
		elif c is BarricadeSpot:
			var b := c as BarricadeSpot
			_barricade_realize(b.kind, b.position.x, b.models)
			b.queue_free()
		elif c is ParkedCar:
			var pc := c as ParkedCar
			_car_cover(pc.position.x, pc.cover_half)

# The square was shrunk in code (Square.ZK): what Square.build made at x >= SQ_X0 - 4 is kept as it is, and the old square baked into scenes/scenery.tscn is dropped.
const SQUARE_FROM := SQ_X0 - 4.0
var _square_from_code := false

func _keep_square_from_code(first: int) -> void:
	_square_from_code = true
	var keep := {}
	for c in get_children().slice(first):
		if c is Node3D and (c as Node3D).position.x >= SQUARE_FROM:
			c.add_to_group("level_code")
			keep[c] = true
	_scenery = _scenery.filter(func(e): return not keep.has(e.node))

func _load_scenery() -> void:
	for e in _scenery_entries():
		(e.node as Node3D).free()
	for n in _static_nodes():
		n.free()
	if scenery_nodes(_scene_root).any(func(c): return c is StreetSign):
		for e in _street_signs:      # the scene carries the street's signs itself (editable StreetSign nodes)
			for k in e:
				if k != null and is_instance_valid(k):
					k.free()
		_street_signs.clear()
	if _square_from_code:
		for c in scenery_nodes(_scene_root):
			if c is Node3D and not c is StreetSign and (c as Node3D).position.x >= SQUARE_FROM:
				c.free()
	# The baked scenery still contains the old lamp props; replacements are code-built.
	for c in scenery_nodes(_scene_root):
		if c is Prop and c.model in ["lamp", "lamp2"]:
			c.free()
	add_child(_scene_root)
	_remove_old_panel_window_frames()
	_realize_markers()

# The saved map still contains the old oversized open-window Blocks. New
# panel models have their own reveals; these old sashes overlap adjacent slots.
func _remove_old_panel_window_frames() -> void:
	var panels: Array[Prop] = []
	for prop: Prop in _scene_root.find_children("*", "Prop", true, false):
		if TALL_BLOCKS.has(prop.model): panels.append(prop)
	var frame_sizes := [Vector3(1.5,.08,.1), Vector3(.08,1.76,.1), Vector3(.5,1.5,.045), Vector3(.2,1.5,.05)]
	for block: Block in _scene_root.find_children("*", "Block", true, false):
		if block.shape != Block.Shape.BOX: continue
		var old_frame := false
		for size_: Vector3 in frame_sizes:
			if block.size.is_equal_approx(size_): old_frame = true; break
		if not old_frame: continue
		for panel in panels:
			var offset := block.global_position - panel.global_position
			if absf(offset.x) < 6.6 and offset.y > .2 and offset.y < float(TALL_BLOCKS[panel.model])*3+1 and offset.z > -.2 and offset.z < 1.0:
				block.free()
				break

# Dev: writes the generated props to scenes/scenery.tscn (refuses to overwrite hand edits unless force).
func bake_scenery(force: bool) -> int:
	if ResourceLoader.exists(SCENERY_PATH) and not force:
		print("BAKE-SCENERY refused: ", SCENERY_PATH, " exists (your edits); add --force to overwrite")
		return ERR_ALREADY_EXISTS
	var root := Node3D.new()
	root.name = "Scenery"
	var i := 0
	for e in _scenery_entries():
		var n: Node3D = e.node
		var p: Prop = ParkedCar.new() if _car_nodes.has(e.node) else Prop.new()
		if p is ParkedCar:
			(p as ParkedCar).cover_half = float(_car_nodes[e.node])
		p.name = "%s_%d" % [e.model, i]
		i += 1
		p.transform = n.transform
		p.outline = e.outline
		p.shadow = e.shadow
		p.model = e.model
		root.add_child(p)
		p.owner = root
	for sp in _spots:
		var m: Node3D
		if sp.type == "neighbour":
			var ns := NeighbourSpot.new()
			ns.model = sp.model
			ns.armed = sp.armed
			ns.mode = sp.mode
			ns.face = sp.face
			ns.phase2 = sp.p2
			ns.open_window = sp.open_window
			ns.position = sp.pos
			ns.name = "Neighbour_%d" % i
			m = ns
		else:
			var bs := BarricadeSpot.new()
			bs.kind = sp.kind
			bs.models = sp.models
			bs.position = Vector3(sp.x, 0, 0)
			bs.name = "Barricade_%d" % i
			m = bs
		i += 1
		root.add_child(m)
		m.owner = root
	for n in _static_nodes():
		var copy: Node = n.to_scene_node()
		copy.name = "%s_%d" % [n.get_class() if n.get_script() == null else String(n.get_script().get_global_name()), i]
		i += 1
		root.add_child(copy)
		copy.owner = root
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, SCENERY_PATH)
	print("BAKE-SCENERY props=", i, " err=", err)
	return err


# Dev: `-- --organize-scenery` rewrites scenes/scenery.tscn for comfortable editing in the Godot editor:
# - the flat list of nodes goes into folders: one per zone (RODINNÉ DOMKY, SÍDLIŠTĚ ...), inside them one per kind (Budovy, Ploty, Stromy ...),
#   sorted by x; blocks longer than 60 m (road, pavement, ground) go to "00 CELÁ ULICE";
# - the street's signs (shop names, bus stop, banners, plates; until now made in code) become StreetSign nodes;
# - the fixes the game used to apply after loading (old scaffold planks, the village-green fence, well and tractor) are written into the file;
# - an EditorLook node gives the editor the game's dusk light and sky.
# Run it again any time (e.g. after adding things at the top level): it only regroups what is there.
func organize_scenery() -> int:
	var root := (load(SCENERY_PATH) as PackedScene).instantiate() as Node3D
	var stripped := Scaffold.strip_old(root) + VillageGreen.strip_old(root)
	await get_tree().process_frame      # the strip_old queue_free()s happen now
	var nodes := scenery_nodes(root).filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion() and not (c is EditorLook))
	var signs := 0
	if not nodes.any(func(c): return c is StreetSign):
		for e in _street_signs:
			var l: Label3D = e[0]
			if l == null or not is_instance_valid(l) or l.text.strip_edges() == "":
				continue
			var st := StreetSign.from_label(l, e[1] if e[1] != null and is_instance_valid(e[1]) else null)
			st.name = "Sign_%s_%d" % [l.text.split("\n")[0].validate_node_name().replace(" ", "_").left(24), signs]
			nodes.append(st)
			signs += 1
	for c in nodes:
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
	for c in root.get_children():      # old folders and the old EditorLook
		root.remove_child(c)
		c.free()
	var look := EditorLook.new()
	look.name = "EditorLook"
	root.add_child(look)
	look.owner = root
	nodes.sort_custom(func(a, b): return (a as Node3D).position.x < (b as Node3D).position.x)
	var folders := {}
	for c in nodes:
		var n3 := c as Node3D
		var zone := _organize_zone(n3)
		var kind := _organize_kind(n3)
		var key := zone + "/" + kind
		if not folders.has(key):
			if not folders.has(zone):
				var zf := Node3D.new()
				zf.name = zone
				root.add_child(zf)
				zf.owner = root
				folders[zone] = zf
			var kf := Node3D.new()
			kf.name = kind
			(folders[zone] as Node3D).add_child(kf)
			kf.owner = root
			folders[key] = kf
		(folders[key] as Node3D).add_child(c, true)
		c.owner = root
	_sort_folders(root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, SCENERY_PATH)
	print("ORGANIZE-SCENERY nodes=", nodes.size(), " new signs=", signs, " stripped=", stripped, " err=", err)
	root.free()
	return err

func _organize_zone(n: Node3D) -> String:
	if n is Block and (n as Block).size.x > 60.0 or n is Underground or n is Solid and (n as Solid).size.x > 60.0:
		return "00 CELÁ ULICE"
	var x := n.position.x
	if x < ZONES[0].x0:
		return "01 ZA ZÁPADNÍM OKRAJEM"
	var i := zone_at(x)
	return "%02d %s (%d–%d m)" % [i + 2, ZONES[i].name, int(ZONES[i].x0), int(ZONES[i].x1)]

const _KIND_BUILDINGS := ["house", "panelak", "posta", "kaple", "shop_a", "samoska", "kulturak", "hasicarna", "trafo", "obchodni_dum", "kulturni_dum",
	"hrbitov", "kravin", "lighthouse", "uv", "well"]
const _KIND_FENCES := ["fence", "gate", "hedge"]
const _KIND_GREEN := ["oak", "pine", "fruit_tree", "bush_round", "flowerbed", "flower_box", "plant", "hill"]

func _organize_kind(n: Node3D) -> String:
	if n is StreetSign:
		return "Nápisy"
	if n is NeighbourSpot:
		return "Sousedé"
	if n is BarricadeSpot:
		return "Barikády"
	if n is Underground:
		return "Podzemí"
	if n is Solid:
		return "Kolize (neviditelné)"
	if n is Block:
		return "Kvádry (silnice, chodník, zídky…)"
	if n is Prop:
		var m := (n as Prop).model
		if n is ParkedCar or m.begins_with("car") or m == "tractor":
			return "Auta"
		for k in _KIND_BUILDINGS:
			if m.begins_with(k):
				return "Budovy"
		for k in _KIND_FENCES:
			if m.begins_with(k):
				return "Ploty a živé ploty"
		for k in _KIND_GREEN:
			if m.begins_with(k):
				return "Stromy a zeleň"
		return "Mobiliář (lampy, lavičky, koše…)"
	return "Ostatní"

func _sort_folders(root: Node) -> void:
	var kids := root.get_children()
	kids.sort_custom(func(a, b): return String(a.name) < String(b.name))
	for i in kids.size():
		root.move_child(kids[i], i)
		var k: Node = kids[i]
		if k.get_script() == null and k.get_child_count() > 0 and k.get_child(0).get_script() == null:
			_sort_folders(k)      # a zone folder: sort its kind folders too (the scenery nodes inside them stay sorted by x)

# ------------------------------------------------------------------ signage and the prefab-estate skyline

func _label(text: String, pos: Vector3, font_px := 96, px_size := 0.0035, color := Color(1, 1, 1), outline := Color(0.1, 0.05, 0.1), emissive := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = font_px
	l.pixel_size = px_size
	l.modulate = color
	l.outline_modulate = outline
	l.outline_size = 10
	l.shaded = false
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	add_child(l)
	return l

# A label that belongs to the street (shop names, bus stop, banners, plates): remembered, so `-- --organize-scenery` can move it into
# scenes/scenery.tscn as an editable StreetSign; once the scene has StreetSigns, these generated ones are dropped (_load_scenery).
var _street_signs: Array = []      # [Label3D, plate MeshInstance3D or null]

func _street_label(text: String, pos: Vector3, font_px := 96, px_size := 0.0035, color := Color(1, 1, 1), outline := Color(0.1, 0.05, 0.1)) -> Label3D:
	var l := _label(text, pos, font_px, px_size, color, outline)
	_street_signs.append([l, null])
	return l

# Enamel road/village sign on a post: white plate with a black rim and text.
func _plate(text: String, x: float, z: float, y := 1.9, w := 1.5, h := 0.55, bg := Color(0.95, 0.94, 0.9), fg := Color(0.08, 0.08, 0.1), font_px := 110) -> void:
	_cyl(Vector3(x - w / 2.0 + 0.1, y / 2.0, z), 0.04, y, Color(0.5, 0.5, 0.55), false, Color.BLACK, 0.0, true)
	_cyl(Vector3(x + w / 2.0 - 0.1, y / 2.0, z), 0.04, y, Color(0.5, 0.5, 0.55), false, Color.BLACK, 0.0, true)
	var rim := _box(Vector3(x, y + 0.1, z), Vector3(w + 0.1, h + 0.1, 0.04), fg)
	rim.set_shiny(fg, 0.3, 0.4)
	var pl := _box(Vector3(x, y + 0.1, z + 0.03), Vector3(w, h, 0.03), bg)
	pl.set_shiny(bg, 0.0, 0.3)
	_street_label(text, Vector3(x, y + 0.1, z + 0.06), font_px, 0.0034, fg, bg)

func _banner(text: String, x0: float, x1: float, y: float, z: float, bg: Color, fg: Color) -> void:
	for px in [x0, x1]:
		_cyl(Vector3(px, (y + 1.0) / 2.0, z), 0.07, y + 1.0, Color(0.45, 0.45, 0.5), false, Color.BLACK, 0.0, true)
	var cx := (x0 + x1) / 2.0
	var w := x1 - x0
	var cloth := _box(Vector3(cx, y, z), Vector3(w - 0.2, 0.95, 0.03), bg)
	for k in 4:
		_box(Vector3(x0 + 0.1 + k * (w - 0.2) / 3.0, y + 0.52, z), Vector3(0.04, 0.12, 0.04), Color(0.3, 0.3, 0.34))
	_street_label(text, Vector3(cx, y, z + 0.03), 120, 0.0042, fg, bg.darkened(0.5))
	cloth.set_toon(bg, Color.BLACK, 0.0, false)

const BUS_STOP_Z := 2.0      # on the pavement; the hero walks behind the shelter

func _bus_stop(x: float) -> void:
	var z := BUS_STOP_Z
	for px in [x - 1.3, x + 1.3]:
		_box(Vector3(px, 1.25, z), Vector3(0.1, 2.5, 0.1), Color(0.55, 0.58, 0.64)).set_shiny(Color(0.55, 0.58, 0.64), 0.9, 0.3)
	var roof := _box(Vector3(x, 2.58, z), Vector3(3.0, 0.14, 1.5), Color(0.5, 0.52, 0.5))
	roof.set_soil(Color(0.5, 0.52, 0.5))
	var back := _box(Vector3(x, 1.2, z - 0.6), Vector3(2.5, 1.9, 0.04), Color(0.55, 0.75, 0.78))
	back.set_shiny(Color(0.4, 0.62, 0.66), 0.6, 0.1)
	var bench := _box(Vector3(x, 0.52, z - 0.4), Vector3(2.1, 0.07, 0.4), Color(0.55, 0.36, 0.2))
	_box(Vector3(x, 0.8, z - 0.57), Vector3(2.1, 0.3, 0.05), Color(0.5, 0.32, 0.18))
	for sx in [-0.9, 0.9]:
		_box(Vector3(x + sx, 0.25, z - 0.4), Vector3(0.06, 0.5, 0.35), Color(0.3, 0.3, 0.34))
	bench.rotation_degrees.x = 0.0
	_box(Vector3(x, 2.35, z + 0.76), Vector3(3.0, 0.3, 0.04), Color(0.1, 0.35, 0.65))
	_street_label("AUTOBUSOVÁ ZASTÁVKA", Vector3(x, 2.35, z + 0.8), 72, 0.0033, Color(1, 1, 1), Color(0.05, 0.15, 0.3))
	var tt := _box(Vector3(x + 0.95, 1.5, z - 0.57), Vector3(0.45, 0.65, 0.03), Color(0.95, 0.9, 0.5))
	tt.set_toon(Color(0.95, 0.9, 0.5), Color.BLACK, 0.0, false)
	_street_label("JÍZDNÍ\nŘÁD", Vector3(x + 0.95, 1.55, z - 0.54), 40, 0.0033, Color(0.1, 0.1, 0.1), Color(0.95, 0.9, 0.5))

# Buildings added to scenes/scenery.tscn after the bake (tools/fix_part1.py old_village) have no entry in _houses: their signs are placed here.
const OLD_VILLAGE_SIGNS := [["shop_a", 684.3, "HOSPODA"], ["shop_a", 786.4, "MASO UZENINY"], ["kiosk", 802.6, "TRAFIKA"]]

func _signs() -> void:
	# village entry sign, shop fascias, bus stop, banners and the end-of-village gate
	var names := ["POTRAVINY", "HOSPODA", "TUZEX", "UZENINY"]
	var k := 0
	for h in _houses:
		match h[0]:
			"shop_a":
				_street_label(h[2] if h[2] != "" else names[k % names.size()], Vector3(h[1], 3.5, -1.27 - _sb(h[1])), 118, 0.0036, Color(0.16, 0.0, 0.14), Color(1.0, 0.45, 0.9))
				k += 1
			"samoska":
				_street_label("SAMOOBSLUHA", Vector3(h[1] + 0.3, 3.25, -1.05 - _sb(h[1])), 108, 0.0036, Color(1.0, 0.97, 0.9), Color(0.35, 0.02, 0.05))
			"posta":
				_street_label("POŠTA", Vector3(h[1], 3.2, -1.43 - _sb(h[1])), 96, 0.0036, Color(0.1, 0.12, 0.35), Color(0.95, 0.8, 0.2))
			"kulturak":
				_street_label(h[2] if h[2] != "" else "KULTURNÍ DŮM", Vector3(h[1], 4.7, -0.86 - _sb(h[1])), 108, 0.0038, Color(1.0, 0.95, 0.85), Color(0.4, 0.04, 0.06))
			"hasicarna":
				_street_label("HASIČI", Vector3(h[1] - 0.7, 3.7, -1.38 - _sb(h[1])), 80, 0.0036, Color(1.0, 1.0, 1.0), Color(0.45, 0.04, 0.05))
	for e in OLD_VILLAGE_SIGNS:
		if e[0] == "kiosk":
			_street_label(e[2], Vector3(e[1], 2.78, -2.22), 80, 0.0036, Color(0.25, 0.1, 0.05), Color(0.95, 0.82, 0.25))
		else:
			_street_label(e[2], Vector3(e[1], 3.5, -1.27 - _sb(e[1])), 118, 0.0036, Color(0.16, 0.0, 0.14), Color(1.0, 0.45, 0.9))
	_bus_stop(bus_stop_x)
	_banner("VZORNÁ OBEC 1984", ES_START + 32.5, ES_START + 42.5, 4.6, 1.8, Color(0.78, 0.14, 0.18), Color(1, 1, 1))      # centred between two street lamps
	_banner("SPARTAKIÁDA 1985", ES_START + 168.5, ES_START + 178.5, 4.6, 1.8, Color(0.14, 0.28, 0.65), Color(1, 1, 1))
	_plate("LHOTA", END_X - 7.0, 1.7)
	var slash := _box(Vector3(END_X - 7.0, 2.0, 1.78), Vector3(0.08, 0.95, 0.03), Color(0.85, 0.12, 0.12))
	slash.rotation_degrees.z = -50.0

# Distant layers behind everything: hills and a housing estate with a TV tower, each lighter and hazier than the one before.
func _far_layers() -> void:
	var shader := load("res://shaders/far_layer.gdshader") as Shader
	var spec := [
		# z, kind, colour, haze, max height, seed, tower
		[-100.0, 0, Color(0.14, 0.30, 0.22), 0.30, 22.0, 1.0, Vector2(-1000.0, 0.0)],
		[-135.0, 1, Color(0.36, 0.42, 0.52), 0.42, 34.0, 2.0, Vector2(-1000.0, 0.0)],
		[-170.0, 0, Color(0.30, 0.46, 0.44), 0.52, 40.0, 3.0, Vector2(-1000.0, 0.0)],
		[-210.0, 1, Color(0.58, 0.60, 0.68), 0.62, 52.0, 4.0, Vector2(238.0, 96.0)],
	]
	for sp in spec:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(900.0, 120.0)
		q.mesh = qm
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("kind", sp[1])
		m.set_shader_parameter("color", sp[2])
		m.set_shader_parameter("haze_amount", sp[3])
		m.set_shader_parameter("max_height", sp[4])
		m.set_shader_parameter("seed", sp[5])
		m.set_shader_parameter("tower", sp[6])
		q.material_override = m
		q.position = Vector3((MIN_X + MAX_X) / 2.0, -18.0 + 60.0, sp[0])    # quad spans y = -18 .. +102 in the world
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)

func _skyline() -> void:
	# a 1980s housing estate on the horizon: concrete slabs with lit windows, a cooling tower and a striped chimney
	var rng := RandomNumberGenerator.new()
	rng.seed = 84
	var x := -40.0
	var k := 0
	while x < MAX_X + 80.0:
		var w := rng.randf_range(14.0, 22.0)
		var h := rng.randf_range(11.0, 19.0)
		var d := rng.randf_range(7.0, 9.0)
		var z := rng.randf_range(-58.0, -50.0) - setback      # far enough back to leave the sky open above the houses
		var mi := _box(Vector3(x, h / 2.0 - 0.5, z), Vector3(w, h, d), Color(0.52, 0.56, 0.64))
		mi.set_pattern(Color(0.56, 0.60, 0.68), Color(0.44, 0.48, 0.58), 8, 1.35, false, Vector2.ZERO, Vector2.ONE, float(k) * 7.0)
		_box(Vector3(x, h + 0.2, z), Vector3(w + 0.2, 0.4, d + 0.2), Color(0.35, 0.34, 0.4))
		_cyl(Vector3(x + w * 0.3, h + 1.6, z), 0.06, 2.4, Color(0.4, 0.4, 0.45), false)
		_box(Vector3(x - w * 0.3, h + 0.9, z), Vector3(0.2, 0.2, 0.2), Color(0.1, 0.1, 0.1), Color(1, 0.1, 0.1), 3.0)
		x += w + rng.randf_range(44.0, 80.0)
		k += 1
	# (the grey cooling towers and striped chimneys were removed: they blocked the sky and the sunset)

# ------------------------------------------------------------------ the prefab estates (milestone 5)
# Three estates, each a run of tall panel blocks around a mown lawn with a playground or pitch, plus a car park. Along the hero's street a courtyard is an open
# gap that shows the lawn, the play things and the blocks closing the yard at the back; the car park shows rows of parked cars.
const ESTATES := [
	[["b", "panelak_t6"], ["b", "panelak_t5"], ["court", 34.0, "play"], ["b", "panelak_t7"], ["park", 24.0], ["b", "panelak_t5"]],
	[["b", "panelak_t5"], ["b", "panelak_t7"], ["b", "samoska"], ["court", 34.0, "pitch"], ["b", "panelak_t6"], ["park", 22.0]],
	[["b", "kulturak"], ["b", "panelak_t6"], ["court", 34.0, "mix"], ["b", "panelak_t7"], ["park", 24.0], ["b", "panelak_t5"]],
]
const ESTATE_SPACING := 14.0
const BLOCK_MODELS := ["panelak_t5", "panelak_t6", "panelak_t7"]

func _estates(rng: RandomNumberGenerator) -> void:
	var x := ES_START
	var ei := 0
	for est in ESTATES:
		var prev_building := -1.0
		for seg in est:
			match seg[0]:
				"b":
					var cx := x + ESTATE_SPACING / 2.0
					var label := "KINO" if seg[1] == "kulturak" else ""
					var lr := RandomNumberGenerator.new()
					lr.seed = int(cx * 31.0) + 41
					_house(seg[1], cx, label)
					_window_slots(cx, seg[1], lr)
					if prev_building > 0.0:
						_gap_decor((prev_building + cx) / 2.0, lr)
					prev_building = cx
					x += ESTATE_SPACING
				"court":
					var cr := RandomNumberGenerator.new()
					cr.seed = int(x * 31.0) + 43
					_courtyard(x, seg[1], seg[2], cr)
					prev_building = -1.0
					x += seg[1]
				"park":
					var pr := RandomNumberGenerator.new()
					pr.seed = int(x * 31.0) + 47
					_car_park(x, seg[1], pr)
					prev_building = -1.0
					x += seg[1]
		ei += 1

func _paved(cx: float, cz: float, w: float, d: float, color := Color(0.7, 0.69, 0.66), y := 0.02) -> MeshInstance3D:
	var m := _box(Vector3(cx, y, cz), Vector3(w, 0.03, d), color)
	m.set_pattern(color.lightened(0.08), color.darkened(0.06), 9, 1.2, true)
	return m

func _courtyard(x0: float, len: float, kind: String, rng: RandomNumberGenerator) -> void:
	var cx := x0 + len / 2.0
	var z_front := -2.2
	var z_back := -29.0
	var zc := (z_front + z_back) / 2.0
	# the mown lawn with two crossing paths
	var lawn := _box(Vector3(cx, 0.012, zc), Vector3(len - 1.0, 0.02, z_front - z_back), Color(0.36, 0.52, 0.30))
	_paved(cx, zc, 2.0, z_front - z_back)
	_paved(cx, -14.0, len - 1.0, 1.6)
	# the blocks that close the yard at the back (seen between the front blocks)
	var back_models := ["panelak_t5", "panelak_t6", "panelak_t7"]
	_prop(back_models[rng.randi() % 3], Vector3(cx - 8.0, 0, z_back - 1.0), 1.0, true, false)
	_prop(back_models[rng.randi() % 3], Vector3(cx + 8.0, 0, z_back - 1.0), 1.0, true, false)
	# play things
	if kind == "play" or kind == "mix":
		_prop("hriste", Vector3(cx - 9.0, 0, -9.0), 1.0, true, false)
		_box(Vector3(cx - 8.0, 0.09, -5.4), Vector3(3.2, 0.18, 3.0), Color(0.82, 0.72, 0.5))        # the sandpit
	if kind == "pitch" or kind == "mix":
		_prop("pitch", Vector3(cx + (7.0 if kind == "mix" else 5.0), 0, -20.0), 1.0, true, false)
	if kind == "pitch":
		_prop("hriste", Vector3(cx - 11.0, 0, -9.0), 1.0, true, false)
	# benches along the path, a few trees, lamps, bins, a carpet-beating frame
	for bx in [-4.0, 4.0]:
		_bench_at(cx + bx, -3.4)
		_bench_at(cx + bx, -14.8)
	for k in 6:
		_prop("oak" if rng.randf() < 0.5 else "fruit_tree", Vector3(x0 + 2.0 + rng.randf() * (len - 4.0), 0, rng.randf_range(-27.0, -3.5)), rng.randf_range(0.7, 1.0), false, false)
	_prop("trash_bin", Vector3(cx + 2.2, 0, -3.6), 1.0, false, false)
	for px in [-7.0, 7.0]:       # the carpet-beating frame every estate has
		_box(Vector3(cx + px, 1.2, -25.0), Vector3(0.12, 2.4, 0.12), Color(0.35, 0.35, 0.4))
	_box(Vector3(cx, 2.35, -25.0), Vector3(14.0, 0.1, 0.1), Color(0.35, 0.35, 0.4))
	# cover in the open stretch: two barricades the neighbours build
	_barricade("sandbags", x0 + 7.0, [["villager_cap", true]])
	_barricade("panels", x0 + len - 8.0, [["villager_scarf", true], ["villager_f2", true]])

func _bench_at(x: float, z: float) -> void:
	_box(Vector3(x, 0.45, z), Vector3(1.6, 0.08, 0.45), Color(0.55, 0.36, 0.22))
	_box(Vector3(x, 0.72, z - 0.22), Vector3(1.6, 0.4, 0.06), Color(0.5, 0.33, 0.2))
	for lx in [-0.7, 0.7]:
		_box(Vector3(x + lx, 0.22, z), Vector3(0.08, 0.44, 0.4), Color(0.25, 0.25, 0.3))

# Parked cars of the baked scenery in the estates and estate II (deeper than the kerb): model and paint chosen from the position, so the
# lots mix Škodas, Wartburgs and fewer Trabants in several colours. The kerbside cars (cover for the hero, z > -3.5) keep theirs.
func _vary_parked_cars() -> void:
	for pr: Prop in _scene_root.find_children("*", "Prop", true, false):
		if not String(pr.model).begins_with("car_") or pr.model == "car_vb":
			continue
		var p := pr.global_position
		if p.z > -3.5 or p.x < ES_START or p.x > 400.0 + EX + ES:
			continue
		var h := absi(int(p.x * 7.3) * 31 + int(p.z * 3.7) * 17)
		var r := float(h % 100) / 100.0
		var want := "car_teal" if r < 0.4 else ("car_wartburg" if r < 0.74 else ("van_1203" if r < 0.84 else "car_pink"))      # C1: now and then a 1203 van (tools/make_van.py)
		if pr.model != want:
			pr.model = want
		var inst: Node3D = pr.get_child(pr.get_child_count() - 1) as Node3D
		if inst and want != "van_1203":
			_tint_car(inst, CAR_TINTS[(h / 7) % CAR_TINTS.size()])

# Parked cars of one model get a different paint: the skin's base colour multiplies the texture (white, sky blue, beige, sage, ivory, grey).
const CAR_TINTS := [Color(1, 1, 1), Color(0.78, 0.88, 1.0), Color(1.0, 0.9, 0.74), Color(0.8, 0.9, 0.78), Color(1.0, 0.97, 0.88), Color(0.78, 0.78, 0.8)]

func _tint_car(car: Node3D, tint: Color) -> void:
	_tint_car_static(car, tint)

static func _tint_car_static(car: Node3D, tint: Color) -> void:
	if tint == Color(1, 1, 1):
		return
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("base_color") != null:
				var d := (m as ShaderMaterial).duplicate() as ShaderMaterial
				var bc: Color = d.get_shader_parameter("base_color")
				d.set_shader_parameter("base_color", Color(bc.r * tint.r, bc.g * tint.g, bc.b * tint.b, bc.a))
				mi.set_surface_override_material(si, d)

func _car_park(x0: float, len: float, rng: RandomNumberGenerator) -> void:
	var cx := x0 + len / 2.0
	var asphalt := Color(0.28, 0.27, 0.31)
	_box(Vector3(cx, 0.016, -9.0), Vector3(len - 1.0, 0.02, 14.0), asphalt)
	var bays := int((len - 3.0) / 2.6)
	var bx0 := cx - bays * 2.6 / 2.0
	for row in [[-4.7, -2.2, -7.2], [-12.9, -10.4, -15.4]]:
		for i in bays + 1:
			_box(Vector3(bx0 + i * 2.6, 0.03, row[0]), Vector3(0.08, 0.01, 5.0), Color(0.85, 0.85, 0.8))
		for i in bays:
			if rng.randf() < 0.62:
				var r := rng.randf()      # fewer pink Trabants: the lots read as all one colour (2026-11-24)
				var model := "car_teal" if r < 0.42 else ("car_wartburg" if r < 0.8 else "car_pink")
				var c := _prop(model, Vector3(bx0 + (i + 0.5) * 2.6, 0, row[0]), 1.0, true, false)
				if c:
					c.rotation_degrees.y = (90.0 if rng.randf() < 0.5 else -90.0) + rng.randf_range(-6.0, 6.0)
					_tint_car(c, CAR_TINTS[rng.randi() % CAR_TINTS.size()])
	# the sign, a barrier at the entrance, a lamp, and a few cars at the kerb: those are cover for the hero
	var plate := _box(Vector3(x0 + 2.0, 2.7, -3.035), Vector3(1.3, 1.6, .045), Color("123a7a"))
	var sign_ := _street_label("P", Vector3(x0 + 2.0, 2.7, -3.0), 120, 0.008, Color(1, 1, 1), Color(0.1, 0.25, 0.7))
	_street_signs[-1][1] = plate
	sign_.no_depth_test = false
	_box(Vector3(x0 + 2.0, 1.2, -3.05), Vector3(0.1, 2.4, 0.1), Color(0.35, 0.35, 0.4))
	_parked_car(CARS[rng.randi() % CARS.size()], x0 + len * 0.3)
	_parked_car(CARS[rng.randi() % CARS.size()], x0 + len * 0.72)

# ------------------------------------------------------------------ helpers

func _box(pos: Vector3, size: Vector3, color: Color, emission := Color.BLACK, energy := 0.0, outline := false) -> Block:
	var b := Block.box(pos, size, color, emission, energy, outline)
	add_child(b)
	return b

func _ruler() -> void:
	const TOP := -0.3
	const BAR := 0.84
	const Z := FACE_Z + 0.02
	var bar := SurfaceTool.new()
	bar.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ticks := SurfaceTool.new()
	ticks.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ruler_quad(bar, MIN_X, MAX_X, TOP - BAR, TOP, Z)
	for i in range(int(floor(MIN_X / 10.0)), int(ceil(MAX_X / 10.0)) + 1):
		var m := i * 10
		var big := m % 50 == 0
		var half := 0.14 if big else 0.08
		_ruler_quad(ticks, m - half, m + half, TOP - BAR, TOP - BAR + (0.34 if big else 0.2), Z + 0.05)
		if big:
			_label(str(m), Vector3(m, TOP - BAR + 0.58, Z + 0.08), 96, 0.0045, Color(0.2, 0.15, 0.13), Color(0.84, 0.8, 0.68))
	var am := ArrayMesh.new()
	bar.set_material(Art.toon(Color(0.84, 0.8, 0.68), Color(0.84, 0.8, 0.68), 0.35, false))
	bar.commit(am)
	ticks.set_material(Art.toon(Color(0.2, 0.15, 0.13), Color.BLACK, 0.0, false))
	ticks.commit(am)
	var mi := MeshInstance3D.new()
	mi.name = "Ruler"
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_ruler_fives()

# The numerals every 5 m (the 10 m ticks and the 50 m numerals are drawn by _ruler): small ticks for the odd fives and a number at every five, from the start of the street.
func _ruler_fives() -> void:
	const TOP := -0.3
	const BAR := 0.84
	const Z := FACE_Z + 0.02
	var ticks := SurfaceTool.new()
	ticks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(int(floor(MIN_X / 5.0)), int(ceil(MAX_X / 5.0)) + 1):
		var m := i * 5
		if m % 10 != 0:
			_ruler_quad(ticks, m - 0.04, m + 0.04, TOP - BAR, TOP - BAR + 0.12, Z + 0.05)
		if m >= 0 and m % 50 != 0:
			var l := _label(str(m), Vector3(m, TOP - BAR + 0.55, Z + 0.08), 80, 0.0038, Color(0.2, 0.15, 0.13), Color(0.84, 0.8, 0.68))
			l.visibility_range_end = 40.0      # ~90 numerals along the street: only the ones near the camera are drawn
	var am := ArrayMesh.new()
	ticks.set_material(Art.toon(Color(0.2, 0.15, 0.13), Color.BLACK, 0.0, false))
	ticks.commit(am)
	var mi := MeshInstance3D.new()
	mi.name = "RulerFives"
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _ruler_quad(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	st.set_normal(Vector3.BACK)
	for p in [Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), Vector3(x0, y1, z), Vector3(x1, y1, z)]:
		st.add_vertex(p)

func _solid(center: Vector3, size: Vector3) -> Solid:
	var b := Solid.make(center, size)
	add_child(b)
	return b

const NO_SHADOW_MODELS := Art.NO_SHADOW_MODELS   # the crowns are thousands of triangles: no shadow-cascade pass for them

func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)

func _variant(model: String, pos: Vector3) -> String:
	var h := int(absf(pos.x * 13.0 + pos.z * 7.0)) % 3
	if model == "oak":
		return ["oak", "oak", "oak", "oak3", "oak", "oak", "oak2", "oak"][int(absf(pos.x * 7.0 + pos.z * 3.0)) % 8]
	if model == "pine":
		return ["pine", "pine2", "pine"][h]
	if model == "hedge":
		return ["hedge", "hedge", "hedge2", "hedge3", "hedge"][int(absf(pos.x * 3.0)) % 5]
	return model

func _prop(model: String, pos: Vector3, scale_f := 1.0, outline := true, shadow := true) -> Node3D:
	model = _variant(model, pos)
	var m := Art.model(model, outline)
	if m == null:
		return null
	if not shadow or model in NO_SHADOW_MODELS:
		_no_shadow(m)      # small or distant things do not need to be redrawn into the shadow cascades
	m.position = pos
	m.scale = Vector3.ONE * scale_f
	add_child(m)
	_scenery.append({"node": m, "model": model, "outline": outline, "shadow": shadow and not model in NO_SHADOW_MODELS, "kids": m.get_child_count()})
	return m

# Neighbours (window, balcony, roof, scaffold): recorded as specs; made straight away from code, or (when scenes/scenery.tscn has NeighbourSpot markers) from the markers.
var _spots: Array = []                 # specs recorded while the level is generated (what --bake-scenery writes)
var _use_markers := false
var _scene_root: Node3D                # scenes/scenery.tscn instantiated once at the start of build()

func _neighbour(model: String, armed: bool, mode: String, pos: Vector3, face := 1, p2 := false, open_window := false) -> void:
	_spots.append({"type": "neighbour", "model": model, "armed": armed, "mode": mode, "pos": pos, "face": face, "p2": p2, "open_window": open_window})
	if not _use_markers:
		_neighbour_realize(model, armed, mode, pos, face, p2, open_window)

func _neighbour_realize(model: String, armed: bool, mode: String, pos: Vector3, face: int, p2: bool, open_window: bool) -> void:
	var panel := _panel_neighbour(pos) if mode == "window" else {}
	if not panel.is_empty():
		pos = panel.position
		mode = panel.mode
		open_window = false # New model already has real reveals/glazing; old overlay is oversized.
	if open_window:
		_open_window(pos.x, pos.y + 0.76)
	var neighbour := _npc(model, armed, mode, pos, face, p2)
	if mode == "cover" and pos.y < 1.0 and not panel.is_empty():      # a ground-floor doorway has no railing to hide behind: ducking must not sink him into the floor
		neighbour._duck_depth = .1
	if mode == "window" and not panel.is_empty():
		neighbour._window_wall_z = -.16
		neighbour._window_pose(0.0, 1.0)
	if mode == "window": _open_neighbour_aperture(pos, not panel.is_empty())

func _open_neighbour_aperture(pos: Vector3, panel: bool) -> void:
	var candidates: Array[Node3D] = []
	if is_instance_valid(_scene_root) and _scene_root.is_inside_tree():
		for prop: Prop in _scene_root.find_children("*", "Prop", true, false):
			if prop.model.begins_with("house_") or prop.model in TALL_BLOCKS: candidates.append(prop)
	else:
		for entry in _scenery:
			if entry.model.begins_with("house_") or entry.model in TALL_BLOCKS: candidates.append(entry.node)
	for building in candidates:
		var bounds := AABB()
		var first := true
		for mesh: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
			var mesh_bounds: AABB = mesh.global_transform * mesh.get_aabb()
			bounds = mesh_bounds if first else bounds.merge(mesh_bounds)
			first = false
		if pos.x < bounds.position.x or pos.x > bounds.end.x or absf(building.global_position.z-pos.z) > 1.3: continue
		var sill := pos + Vector3(0,0,-.16 if panel else -.35)
		WindowAperture.open(building, sill, 1.27 if panel else 1.48)
		if panel: _open_window(pos.x, pos.y+.675, sill.z, false)
		break

var _panel_npc_slots := {}
func _panel_neighbour(pos: Vector3) -> Dictionary:
	var origin := Vector3.INF
	if is_instance_valid(_scene_root) and _scene_root.is_inside_tree():
		for prop in _scene_root.find_children("*","Prop",true,false):
			if not prop.model in TALL_BLOCKS or absf(prop.rotation.y)>0.01:continue
			var p:Vector3=prop.global_position
			if absf(p.z-pos.z)<1.2 and absf(p.x-pos.x)<6.3 and pos.y<float(TALL_BLOCKS[prop.model])*3:
				origin=p
				break
	else:
		for house in _houses:
			if house[0] in TALL_BLOCKS and absf(float(house[1])-pos.x)<6.3:
				origin=Vector3(house[1],0,-1.5-_sb(house[1]))
				break
	if origin==Vector3.INF:return {}
	var floor_i:=maxi(0,int(floor((pos.y-origin.y)/3.)))
	var old:=pos.x-origin.x
	var target:= -4.65 if old< -4 else (-2.25 if old< -2 else (.15 if old<0 else 4.27))
	for candidate in [target,-4.65,-2.25,.15,4.27]:
		var key:=str([origin,floor_i,candidate])
		if _panel_npc_slots.has(key):continue
		_panel_npc_slots[key]=true
		var balcony:=float(candidate)>3
		return {"position":Vector3(origin.x+candidate,origin.y+floor_i*3+(.18 if balcony else .90),origin.z+(-.45 if balcony else .16)),"mode":"cover" if balcony else "window"}
	return {}

func _npc(model: String, armed: bool, mode: String, pos: Vector3, face := 1, p2 := false) -> Npc:
	var n := Npc.new()
	n.setup(model, armed, mode, face)
	n.position = pos
	add_child(n)
	if p2:
		_p2(n)
	return n

# Marks a node as belonging to phase 2: hidden (and without collision / AI) until activate_phase2().
func _p2(n: Node3D) -> void:
	if n == null:
		return
	phase2_nodes.append(n)
	n.visible = false
	if n is Npc:
		(n as Npc).set_dormant(true)
	elif n is StaticBody3D:
		n.set_meta("layer", (n as StaticBody3D).collision_layer)
		(n as StaticBody3D).collision_layer = 0

var _houses: Array = []          # [model, x]
var _used_windows := {}          # "x|wx" -> true (windows with a villager)

var _npc_count := {}             # hx -> neighbours already placed at this house
var _mirrored := {}              # hx -> true when the house model is flipped (door on the left)

func _house(model: String, hx: float, label := "") -> void:
	var m := _prop(model, Vector3(hx, 0, -1.5 - _sb(hx)))
	var mir := FAMILY.has(model) and hx > 0.0 and int(hx * 3.0) % 2 == 1
	if mir and m:
		m.scale.x = -1.0
		_mirrored[hx] = true
	_houses.append([model, hx, label, mir])
	if FAMILY.has(model):
		HouseDamage.add(hx, -1.5 - _sb(hx))      # the facade plane the stray bolts hit
		var info: Array = HOUSE_INFO.get(model, [6.0, 2.1])
		add_interactable("home", hx + info[1] * (-1.0 if mir else 1.0), 0.0, 0.7, "Vejít do domu")
		_balcony_npc(model, hx)
		_house_details(model, hx, mir)
	elif REST_BUILDINGS.has(model):
		var rinfo: Array = HOUSE_INFO.get(model, [6.0, 2.1])
		add_interactable("home", hx + rinfo[1], 0.0, 0.8, "Vejít dovnitř")   # a rest spot in the harder zones too

# Small things that make a house somebody's home: number plate, door lamp, letter box, drainpipe, bin.
func _house_details(model: String, hx: float, mir: bool) -> void:
	var info: Array = HOUSE_INFO.get(model, [6.0, 2.1])
	var sgn := -1.0 if mir else 1.0
	var dx: float = hx + info[1] * sgn
	var zf := -1.5 - _sb(hx) + 0.02          # the facade plane
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hx * 17.0) + 5
	var plate := _prop("house_number_plate", Vector3(dx + 0.95 * sgn, 1.85, zf), 1.0, false, false)
	if plate:
		var num := Label3D.new()
		num.text = str(3 + int(maxf(hx, 0.0) / 6.0) * 2 + (1 if hx < 0.0 else 0))
		num.font_size = 72
		num.pixel_size = 0.0028
		num.modulate = Color(0.1, 0.18, 0.4)
		num.no_depth_test = false
		num.position = Vector3(dx + 0.95 * sgn, 1.85, zf + 0.03)
		add_child(num)
	# (door lamp, letter box, drainpipe and flower boxes are part of the house models now)
	if rng.randf() < 0.45:
		_prop("trash_bin", Vector3(dx - 1.9 * sgn, 0.0, zf + 0.6), 1.0, false, false)

# The kostka houses have a balcony over the door: some neighbours stand behind its railing (cover mode, like a barricade).
func _balcony_npc(model: String, hx: float) -> void:
	if not model.begins_with("house_kostka") or hx < 0.0 or int(hx * 2.0) % 2 != 0:
		return
	var vm: String = VILLAGERS[int(hx) % VILLAGERS.size()]
	var sgn := -1.0 if _mirrored.has(hx) else 1.0
	_neighbour(vm, vm != "villager_old", "cover", Vector3(hx + sgn * (2.1 + (0.3 if int(hx) % 2 == 0 else -0.3)), 3.1, -0.85 - _sb(hx)), 1 if int(hx) % 2 == 0 else -1)
	_npc_count[hx] = _npc_count.get(hx, 0) + 1

# NPC in a window: x offset is the window's local x (see tools/make_assets.py).
func _window_npc(hx: float, wx: float, model: String, armed := true, face := 1, y := 1.04) -> void:
	_used_windows["%.1f|%.1f|%.1f" % [hx, wx, y]] = true
	_neighbour(model, armed, "window", Vector3(hx + wx, y, -1.15 - _sb(hx)), face, false, true)

static var _room_shader: Shader = load("res://shaders/window_room.gdshader")

# An open window: the pane is replaced by a view into a small lit room (interior mapping), with curtains and the two sashes
# swung out into the street. Only windows with a neighbour in them get this.
func _open_window(x: float, cy: float, facade_z := NAN, frames := true) -> void:
	var n0 := get_child_count()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 31.0) + int(cy * 7.0)
	var z := -1.31 - _sb(x) if is_nan(facade_z) else facade_z
	var room := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(3.2, 3.6)
	room.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = _room_shader
	m.set_shader_parameter("half_size", Vector2(1.6, 1.8))
	m.set_shader_parameter("seed", rng.randf() * 3.0)
	var tones := [[Color(0.78, 0.62, 0.44), Color(0.66, 0.5, 0.36)], [Color(0.74, 0.7, 0.5), Color(0.62, 0.58, 0.4)], [Color(0.72, 0.5, 0.52), Color(0.6, 0.4, 0.44)], [Color(0.55, 0.68, 0.64), Color(0.45, 0.58, 0.55)]]
	var tn: Array = tones[rng.randi() % tones.size()]
	m.set_shader_parameter("wall_a", tn[0])
	m.set_shader_parameter("wall_b", tn[1])
	room.material_override = m
	# Put the interior backdrop behind the withdrawn body, not in the facade.
	room.position = Vector3(x, cy, z - 1.6)
	add_child(room)
	if not frames: return
	var white := Color(0.93, 0.92, 0.88)
	_box(Vector3(x, cy + 0.84, z + 0.02), Vector3(1.5, 0.08, 0.1), white)
	_box(Vector3(x, cy - 0.84, z + 0.02), Vector3(1.5, 0.08, 0.1), white)
	for sx in [-1.0, 1.0]:
		_box(Vector3(x + sx * 0.71, cy, z + 0.02), Vector3(0.08, 1.76, 0.1), white)
		# the sash, opened outwards: seen nearly edge-on from the street
		var sash := _box(Vector3(x + sx * 0.9, cy, z + 0.34), Vector3(0.5, 1.5, 0.045), white)
		sash.rotation_degrees.y = sx * 68.0
		# curtain
		var cc: Color = [Color(0.85, 0.35, 0.3), Color(0.9, 0.8, 0.5), Color(0.4, 0.6, 0.55)][rng.randi() % 3]
		_box(Vector3(x + sx * 0.52, cy + 0.05, z + 0.03), Vector3(0.2, 1.5, 0.05), cc)
	for i in range(n0, get_child_count()):
		_no_shadow(get_child(i))      # window dressing is too small to be worth a shadow-cascade draw

# Sandbag/plank barricade standing in front of the hero's plane; villagers
# crouch behind it. A crouching hero in its x range counts as covered.
var _cover_marks: Array = []     # {node, mid, half}: "[C]" prompts floating above barricades

func _barricade(model: String, x: float, villagers: Array) -> void:
	var names := PackedStringArray()
	for v in villagers:
		names.append(v[0])
	_spots.append({"type": "barricade", "kind": model, "x": x, "models": names})
	if not _use_markers:
		_barricade_realize(model, x, names)

func _barricade_realize(model: String, x: float, villagers: PackedStringArray) -> void:
	var site := BarricadeSite.new()
	add_child(site)
	site.setup(self, x, int(x * 10.0))
	sites.append(site)
	var half := BarricadeSite.HALF_COVER
	_pending_covers.append(Vector2(x - half, x + half))
	site.cover = Vector2(x - half, x + half)
	var mk := _label("[C]", Vector3(x, 1.85, 0.95), 64, 0.006, Color(0.45, 1.0, 0.9), Color(0.0, 0.15, 0.15))
	mk.visible = false
	mk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_pending_marks.append({"node": mk, "mid": x, "half": half})
	var i := 0
	for v in villagers:
		var off := (i - (villagers.size() - 1) / 2.0) * 1.0
		_npc(v, v != "villager_old", "cover", Vector3(x + off, 0, 0.2), 1, true).make_protected()
		i += 1

func _platform(x0: float, x1: float, top: float, villagers: Array = []) -> void:
	var len := x1 - x0
	var cx := (x0 + x1) / 2.0
	_solid(Vector3(cx, top - 0.175, 0), Vector3(len, 0.35, 3.0))      # the look is Scaffold's (scripts/scaffold.gd)
	var i := 0
	for v in villagers:
		var off := (i - (villagers.size() - 1) / 2.0) * 3.0
		_neighbour(v[0], v[1], "cover", Vector3(cx + off, top, -0.9), v[2] if v.size() > 2 else 1, true)
		i += 1

# A car parked at the kerb: its near wheels are on the pavement, the rest on the road. It stands in front of the hero's plane, so
# nothing collides with it; it is cover instead (like a barricade), and the aliens' bolts from the road stop at it.
func _parked_car(model: String, x: float) -> void:
	var car := _prop(model, Vector3(x, 0, CAR_Z))
	if car:
		_car_nodes[car] = 1.7
	if not _use_markers:
		_car_cover(x, 1.7)

var _car_nodes := {}      # car prop -> cover half-length (baked as ParkedCar)

func _car_cover(x: float, half: float) -> void:
	_pending_covers.append(Vector2(x - half, x + half))
	var mk := _label("[C]", Vector3(x, 1.85, 0.95), 64, 0.006, Color(0.45, 1.0, 0.9), Color(0.0, 0.15, 0.15))
	mk.visible = false
	mk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_pending_marks.append({"node": mk, "mid": x, "half": half})

func _crate(x: float, size := 1.0, y := 0.0) -> void:
	_p2(_prop("crate" if size >= 1.0 else "crate_small", Vector3(x, y, 0)))
	_p2(_solid(Vector3(x, y + size / 2.0, 0), Vector3(size, size, 1.0)))

func _lamp(x: float, old := false) -> void:
	# CSSR street lighting: concrete pole with a sodium "cobra" head and loudspeakers, or an older cast-iron twin lamp
	var l := OmniLight3D.new()
	if old:
		l.light_color = Color(1.0, 0.86, 0.6)
		l.light_energy = 1.3
		l.omni_range = 9.0
		l.position = Vector3(x, 5.5, 2.95)
	else:
		l.light_color = Color(1.0, 0.7, 0.35)
		l.light_energy = 1.9
		l.omni_range = 12.0
		l.position = Vector3(x, 5.5, 2.95)
	add_child(l)
	if int(x) % 7 == 3:
		_flicker.append({"l": l, "base": l.light_energy, "ph": x, "bad": true})

# Street furniture (lamps, benches, bins, bus stop) never stands in front of a garden gate or the mouth of a side street.
var bus_stop_x := 77.5
var _keepouts: Array = []          # x ranges: the gates of the family houses and the mouths of the side streets
var furniture: Array = []          # [kind, x]: what was placed, for the audit in the selftest

func _build_keepouts() -> void:
	_keepouts.clear()
	for h in _houses:
		if FAMILY.has(h[0]) and h[1] > 0.0:
			var info: Array = HOUSE_INFO.get(h[0], [6.0, 2.1])
			var dx: float = h[1] + info[1] * (-1.0 if (h.size() > 3 and h[3]) else 1.0)
			_keepouts.append(Vector2(dx - 1.7, dx + 1.7))
	for k in range(BLOCK - 1, BLOCK * BLOCKS, BLOCK):
		var gx := 6.0 + 13.8 * k + 6.9
		_keepouts.append(Vector2(gx - 4.0, gx + 4.0))

# Selftest: every placed lamp / bench / foreground object clear of the gates and side-street mouths? Returns the offenders.
func audit_furniture() -> Array:
	var bad: Array = []
	for f in furniture:
		if not _free_at(f[1], 0.3):
			bad.append(f)
	if not _free_at(bus_stop_x, 1.3):
		bad.append(["bus_stop", bus_stop_x])
	return bad

func _free_at(x: float, half := 0.6) -> bool:
	for r in _keepouts:
		if x + half >= r.x and x - half <= r.y:
			return false
	return true

# The nearest free x to the wanted one (searching outward), or NAN when nothing within `reach` is free (the caller then skips the object).
func _free_near(x: float, half := 0.6, reach := 7.0) -> float:
	var d := 0.0
	while d <= reach:
		for sgn in [1.0, -1.0]:
			if _free_at(x + sgn * d, half):
				return x + sgn * d
		d += 0.5
	return NAN

# A few red mopeds (tools/make_moped.py) on their stands by the garden fences: the street where the neighbours live.
func _mopeds() -> void:
	for want in [36.0, 148.0, 262.0, 477.0]:      # (470: a crate of the street clutter stood in it)
		var mx := _free_near(want, 1.1, 8.0)
		if is_nan(mx):
			continue
		var m := _bg_prop("moped", Vector3(mx, 0.0, -0.45), 1.0, true, false)
		if m:
			m.rotation_degrees.y = 180.0 if int(want) % 2 == 0 else 0.0
			m.rotation_degrees.x = -4.0      # leaning a little on its stand
		furniture.append(["moped", mx])

func _street_lamps() -> void:
	var x := 12.0
	var k := 0
	var last_x := -100.0
	var chunk: Part2Kit
	var chunk_index := -1
	while x < END_X + 6.0:
		var lx := _free_near(x, 1.0, 5.0)
		if not is_nan(lx) and lx > SCAFFOLD_X + 0.5 and lx < SCAFFOLD_X + 38.5:      # C1: lamps stood in the middle of the Akce Z scaffold's decks: into the nearest gap
			var best := lx
			for gx in [5.0, 11.0, 27.0, 33.0]:
				if absf(SCAFFOLD_X + gx - lx) < absf(best - lx) or best == lx:
					best = SCAFFOLD_X + gx
			lx = best
		# Keep the original lights even where a densely spaced model is removed.
		if not is_nan(lx) and absf(lx - bus_stop_x) > 2.4 and not (lx > 40.0 and lx < 51.0 and absf(lx - 45.5) < 5.0) and not (lx > 294.0 + EX + ES and lx < 308.0 + EX + ES):
			_lamp(lx, lx >= 210.0 + EX and k % 2 == 1)
			k += 1
			if lx - last_x < 18.0 or absf(lx - nearest_door(lx)) < 2.5:
				x += 17.0
				continue
			if int(lx / 100.0) != chunk_index:
				if chunk != null:
					preload("res://scripts/part2/zones/estate_life.gd").finish(chunk)
				chunk_index = int(lx / 100.0)
				chunk = preload("res://scripts/part2/zones/estate_life.gd").chunk(Part2Kit.new(self), "StreetLamps%d" % chunk_index)
			preload("res://scripts/part2/zones/street_lamp.gd").build(chunk, Vector3(lx, 0.08, 1.65), 1.0)
			last_x = lx
			furniture.append(["lamp", lx])
		x += 17.0
	if chunk != null:
		preload("res://scripts/part2/zones/estate_life.gd").finish(chunk)

const HOUSE_INFO := {
	"house_a": [6.0, 2.1], "house_b": [6.0, 2.1], "house_c": [6.0, 2.1], "house_d": [6.0, 2.1],
	"house_kostka": [7.0, 2.1], "house_kostka2": [7.0, 2.1], "house_bungalow": [9.0, -3.4], "house_bungalow2": [9.0, -3.4],
	"panelak3": [12.0, 4.4], "panelak3b": [12.0, 4.4], "panelak_t5": [12.0, 5.0], "panelak_t6": [12.0, 5.0], "panelak_t7": [12.0, 5.0], "posta": [6.0, 2.1], "kaple": [4.6, 0.0],
	"shop_a": [6.0, -2.0], "samoska": [9.0, -2.0], "kulturak": [12.0, 0.0], "hasicarna": [8.0, 99.0], "trafo": [2.4, 99.0],
}
const WINDOW_SLOTS := {
	"shop_a": [0.0, 1.9], "samoska": [0.0, 1.9], "panelak3": [-4.0, -1.9, 0.0, 2.1], "panelak3b": [-4.0, -1.9, 0.0, 2.1], "panelak_t5": [-5.0, -3.0, -1.0, 1.0, 3.0], "panelak_t6": [-5.0, -3.0, -1.0, 1.0, 3.0], "panelak_t7": [-5.0, -3.0, -1.0, 1.0, 3.0],
	"kaple": [], "kulturak": [], "hasicarna": [], "trafo": [],
}
const GARDEN := ["house_a", "house_b", "house_c", "house_d", "house_e", "house_f", "house_g", "house_h", "house_kostka", "house_kostka2", "house_bungalow", "house_bungalow2", "posta", "panelak3", "panelak3b", "panelak_t5", "panelak_t6", "panelak_t7", "kaple"]

# Front gardens: privet hedges and red wire-mesh fences along the street, with a gap at each front door.
func _garden_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var zline := -0.7
	var prev_end := -1e9
	var prev_garden := false
	for h in _houses:
		var model: String = h[0]
		var hx: float = h[1]
		var info: Array = HOUSE_INFO.get(model, [6.0, 2.1])
		var w: float = info[0]
		var door: float = info[1] * (-1.0 if (h.size() > 3 and h[3]) else 1.0)
		var garden := GARDEN.has(model)
		rng.seed = int(hx * 17.0) + 21
		var start := hx - w / 2.0
		# continue the fence across the gap to the previous garden
		if garden and prev_garden and start - prev_end >= 1.8 and not _is_side_gap((start + prev_end) / 2.0):
			var gx := prev_end + 1.0
			while gx < start - 0.5:
				_fence_piece("fence_wire", gx, zline)
				gx += 2.0
		if garden:
			# one unbroken red wire fence along the frontage (only the door gap is open); some houses also have a hedge right behind it
			var x := start + 1.0
			var end := hx + w / 2.0
			var hedge_behind := rng.randf() < 0.55
			while x <= end - 0.9:
				if absf((x - hx) - door) > 1.3:
					_fence_piece("fence_wire", x, zline)
					if hedge_behind:
						_prop("hedge", Vector3(x, 0, zline - 0.62), 1.0, true, false)
				x += 2.0
		if garden and hx > 0.0:
			for ps in [-1.0, 1.0]:      # stone gate pillars either side of the garden path
				_prop("gate_pillar", Vector3(hx + door + ps * 1.3, 0.0, zline), 1.0, false, false)
		prev_end = hx + w / 2.0
		prev_garden = garden

# ------------------------------------------------------------------ pieces

# A mown lawn along the whole suburb between the front fences and the houses (and in the gaps), so the gardens are green, not bare ground.
func _suburb_lawn() -> void:
	var x0 := MIN_X - 40.0
	var x1 := ES_START
	var depth := 9.0
	var lawn := _box(Vector3((x0 + x1) / 2.0, 0.006, -0.78 - depth / 2.0), Vector3(x1 - x0, 0.012, depth), Color(0.36, 0.52, 0.30))
	lawn.set_toon(Color(0.36, 0.52, 0.30), Color.BLACK, 0.0, false)


func _ground() -> void:
	# Cross-section of the world: the front of the ground is cut away at FACE_Z so the
	# camera sees soil strata, pipes, a sewer and buried relics beneath the road.
	var x0 := MIN_X - 40.0
	var x1 := MAX_X + 40.0
	var depth := FACE_Z + 1.4
	var zc := (FACE_Z - 1.4) / 2.0
	# road surface (thin dirt cap) and the grass field behind it
	_box(Vector3((x0 + x1) / 2.0, -0.15, zc), Vector3(x1 - x0, 0.3, depth), GROUND_DIRT)
	_box(Vector3((MIN_X + MAX_X) / 2.0, -0.2, -48.0), Vector3(MAX_X - MIN_X + 200, 0.4, 93.0), GROUND_GRASS)
	_solid(Vector3((MIN_X + MAX_X) / 2.0, -1.0, 0), Vector3(MAX_X - MIN_X + 20, 2.0, 6.0))
	# a solid mass of dark earth behind the cut face, so that a camera swinging round (the turn into the side street, the step onto the square) sees earth and not
	# the empty back of the soil tiles
	_box(Vector3((x0 + x1) / 2.0, -7.7, (FACE_Z - 0.55 - 95.0) / 2.0), Vector3(x1 - x0, 14.8, FACE_Z - 0.55 + 95.0), Color(0.2, 0.14, 0.11))
	# cross-section under the road (curb, brick wall, soil, pipes, sewers, relics) in strips of 120 m: each one is an Underground node you can edit or delete
	var ux := x0
	var ui := 0
	while ux < x1:
		var u := Underground.new()
		u.x0 = ux
		u.x1 = minf(ux + 120.0, x1)
		u.seed_v = 5 + ui
		u.face_z = FACE_Z
		add_child(u)
		ux += 120.0
		ui += 1
	# _ruler()      # the metre rule on the cut face (ticks and distances) is switched off at the user's request
	# painted dashes down the road for readability of movement
	var x := -3.0
	while x < MAX_X:
		_box(Vector3(x, 0.005, 3.3), Vector3(1.6, 0.01, 0.16), Color(0.7, 0.55, 0.45))
		x += 5.0

func _cyl(pos: Vector3, radius: float, length: float, color: Color, along_x := true, emission := Color.BLACK, energy := 0.0, shiny := false) -> Block:
	var b := Block.cyl(pos, radius, length, color, along_x, emission, energy, shiny)
	add_child(b)
	return b

const F2 := 4.74        # second-floor surface
const CEIL2 := 9.14     # second-floor ceiling
const F3 := 9.26        # attic floor
const LOFT_BASE := Vector3(-7.1, F2, -0.95)      # foot of the loft stairs (F2 floor): steep folding stairs against the back wall of the kids' room, off the walking lane
const LOFT_TOP := Vector3(-5.0, F3, -0.95)      # the last tread meets the attic floor
const LOFT_STEPS := 15
const CEIL3 := 12.5     # attic ceiling / eaves

func _walls() -> void:
	_solid(Vector3(MIN_X - 0.5, 10, 0), Vector3(1, 30, 6))
	_solid(Vector3(MAX_X + 0.5, 4, 0), Vector3(1, 10, 6))

# A patterned slab: wallpaper, tiles, floorboards or a rug (see shaders/pattern.gdshader).
func _pat(pos: Vector3, size: Vector3, a: Color, b: Color, mode: int, cell: float, use_xz := false) -> MeshInstance3D:
	var mi := _box(pos, size, a)
	mi.set_pattern(a, b, mode, cell, use_xz)
	return mi

func _furnish(model: String, x: float, z: float, rot_y := 0.0, scale_f := 1.0, y := 0.0, lean := 0.0) -> Node3D:
	var n := _prop(model, Vector3(x, y, z), scale_f)
	if n:
		n.rotation_degrees.y = rot_y
		n.rotation_degrees.z = lean
	return n

func _pendant(pos: Vector3, color: Color, energy: float, rng_: float) -> void:
	_cyl(pos + Vector3(0, 0.45, 0), 0.012, 0.9, Color(0.15, 0.15, 0.18), false)
	_box(pos, Vector3(0.34, 0.14, 0.34), Color(0.3, 0.3, 0.34), color, 1.6)
	var l := OmniLight3D.new()
	l.position = pos + Vector3(0, -0.3, 0.8)
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_
	add_child(l)

func _bedroom() -> void:
	# ---- layout: bedroom [MIN_X .. -10.2], kitchen [-10.2 .. -5.0], living room [-5.0 .. 0]
	var ceil_y := 4.62
	var cream := Color(0.86, 0.78, 0.66)
	# floors: boards in the bedroom and living room, checkered lino in the kitchen
	_pat(Vector3(-13.85, 0.02, 1.0), Vector3(7.3, 0.06, 5.2), Color(0.55, 0.36, 0.22), Color(0.42, 0.27, 0.17), 2, 0.5, true)
	_pat(Vector3(-7.6, 0.02, 1.0), Vector3(5.2, 0.06, 5.2), Color(0.9, 0.86, 0.76), Color(0.58, 0.66, 0.64), 1, 0.45, true)
	_pat(Vector3(-2.5, 0.02, 1.0), Vector3(5.0, 0.06, 5.2), Color(0.55, 0.36, 0.22), Color(0.42, 0.27, 0.17), 2, 0.5, true)
	# rugs
	_pat(Vector3(-12.5, 0.07, 0.5), Vector3(4.2, 0.03, 2.8), Color(0.72, 0.28, 0.3), Color(0.25, 0.45, 0.5), 5, 0.4, true)
	_pat(Vector3(-2.9, 0.07, 2.0), Vector3(3.2, 0.03, 1.35), Color(0.22, 0.38, 0.45), Color(0.85, 0.65, 0.35), 3, 0.35, true)
	# back wall: diamond paper, tiled kitchen, striped living room
	_pat(Vector3(-13.85, 2.3, -1.65), Vector3(7.3, 4.6, 0.2), Color(0.72, 0.5, 0.56), Color(0.62, 0.4, 0.48), 3, 0.5)
	_pat(Vector3(-7.6, 2.3, -1.65), Vector3(5.2, 4.6, 0.2), Color(0.95, 0.88, 0.62), Color(0.85, 0.78, 0.5), 0, 5.0)
	_pat(Vector3(-7.6, 0.95, -1.55), Vector3(5.2, 1.9, 0.06), Color(0.3, 0.55, 0.55), Color(0.4, 0.65, 0.62), 4, 0.25)
	_pat(Vector3(-2.5, 2.3, -1.65), Vector3(5.0, 4.6, 0.2), Color(0.86, 0.78, 0.62), Color(0.78, 0.68, 0.52), 0, 0.4)
	# baseboards, picture rail and crown molding
	for seg in [[-13.85, 7.3], [-7.6, 5.2], [-2.5, 5.0]]:
		_box(Vector3(seg[0], 0.1, -1.5), Vector3(seg[1], 0.2, 0.08), Color(0.36, 0.23, 0.15))
		_box(Vector3(seg[0], ceil_y - 0.1, -1.5), Vector3(seg[1], 0.2, 0.1), cream)
	# left outer wall and the doorway (frame posts + lintel) on the street side
	_box(Vector3(MIN_X - 0.1, 2.3, 0.4), Vector3(0.3, 4.6, 4.4), Color(0.62, 0.45, 0.5))
	_box(Vector3(MIN_X - 0.1, F2 + 2.2, 0.4), Vector3(0.3, 4.5, 4.4), Color(0.62, 0.45, 0.5))
	_box(Vector3(-0.1, F2 + 2.2, 0.3), Vector3(0.5, 4.5, 4.4), Color(0.7, 0.58, 0.48))
	_house_portal(-0.1, 0.0, 4.6, Color(0.7, 0.58, 0.48))
	# Matching painted timber jambs make the cutaway read as separate rooms.
	for dx in [-10.2, -5.0]:
		_house_portal(dx, 0.0, 4.6, Color(0.82, 0.74, 0.6))
	# first-floor ceiling / second-floor slab with exposed cut face (open above the stairwell)
	var slab_col := Color(0.9, 0.84, 0.72)
	_box(Vector3(-11.45, ceil_y + 0.04, 1.0), Vector3(13.1, 0.16, 5.2), slab_col, Color.BLACK, 0.0, true)
	_box(Vector3(0.175, ceil_y + 0.04, 1.0), Vector3(1.05, 0.16, 5.2), slab_col, Color.BLACK, 0.0, true)
	_box(Vector3(-2.625, ceil_y + 0.04, 2.65), Vector3(4.55, 0.16, 1.9), slab_col)
	_box(Vector3(-2.625, ceil_y + 0.04, -0.575), Vector3(4.55, 0.16, 2.15), slab_col)      # the hall floor upstairs goes on over the lower flight: the hole is only over the upper flight (z 0.5 .. 1.7), so Kája walks on a floor up there
	_upstairs()
	_stairs()
	_roof(-18.0, 0.7, CEIL3)
	# ---- bedroom
	_furnish("wardrobe", -16.3, -1.25)      # (at -16.5 it stood 0.2 m in the outer wall)
	_furnish("amp", -15.3, -1.25)
	_furnish("guitar", -14.75, -1.2, 0.0, 1.0, 0.0, -7.0)
	_furnish("nightstand", -14.05, -1.15)
	_furnish("boombox", -14.05, -1.15, 0.0, 0.34, 0.72)
	_prop("bed", bed_pos)
	bed_solid = _solid(Vector3(bed_pos.x, 0.4, 0.0), Vector3(2.45, 0.8, 1.35))      # as long and wide as the bed model (the old 3.2 m box stopped him in the air beside it)      # a bed is an obstacle (low enough to jump onto); off during the wake-up film
	bed_solid.add_to_group("level_code")
	_furnish("desk", -10.95, -1.15)
	_furnish("chair", -10.95, -0.72, 90.0)      # pushed in at the desk, out of the lane
	_furnish("pizza_pile", -14.55, 1.05)      # (by the foot of the bed the thrown-off duvet landed on it)
	_furnish("wallshelf", -15.15, -1.4, 0.0, 1.0, 2.4)
	_furnish("poster", -12.5, -1.52, 0.0, 1.0, 3.0)
	_furnish("poster", -16.5, -1.52, 0.0, 0.8, 3.35)
	_pendant(Vector3(-12.5, 3.85, -0.2), Color(1.0, 0.86, 0.6), 0.9, 8.0)
	var lamp_l := OmniLight3D.new()
	lamp_l.position = Vector3(-14.0, 1.4, -0.2)
	lamp_l.light_color = Color(1.0, 0.7, 0.4)
	lamp_l.light_energy = 0.7
	lamp_l.omni_range = 4.0
	add_child(lamp_l)
	# ---- kitchen
	_furnish("fridge", -9.3, -1.15)
	_furnish("boombox", -9.3, -1.15, 0.0, 0.85, 1.9)
	_furnish("kitchen", -6.8, -1.22)
	# Enamel pot and a crocheted cloth on the stove; simple blocks reuse the shared Block material.
	_box(Vector3(-6.8, 1.04, -1.02), Vector3(0.46, 0.06, 0.38), Color(0.86, 0.82, 0.72))
	_cyl(Vector3(-6.8, 1.2, -1.02), 0.22, 0.27, Color(0.79, 0.83, 0.76), false)
	_cyl(Vector3(-6.8, 1.35, -1.02), 0.24, 0.035, Color(0.28, 0.34, 0.34), false)
	_box(Vector3(-7.5, 1.035, -0.8), Vector3(0.52, 0.025, 0.44), Color(0.88, 0.82, 0.72))
	# 1984 calendar on the kitchen wall.
	_box(Vector3(-8.1, 2.55, -1.48), Vector3(0.62, 0.88, 0.045), Color(0.92, 0.88, 0.74))
	var calendar := Label3D.new()
	calendar.text = "1984\nKVĚTEN\nPo  Út  St  Čt  Pá"
	calendar.font_size = 52
	calendar.pixel_size = 0.004
	calendar.modulate = Color(0.28, 0.18, 0.16)
	calendar.outline_size = 0
	calendar.shaded = false
	calendar.position = Vector3(-8.1, 2.62, -1.44)
	add_child(calendar)
	_pendant(Vector3(-7.4, 3.9, -0.1), Color(0.85, 0.95, 1.0), 0.9, 8.0)
	_cyl(Vector3(-5.4, 0.2, -1.0), 0.13, 0.4, Color(0.55, 0.35, 0.25), false)
	for k in 5:
		var leaf := _box(Vector3(-5.4 + (k - 2) * 0.12, 0.8 + (k % 2) * 0.12, -1.0), Vector3(0.1, 0.45, 0.04), Color(0.25, 0.55, 0.3))
		leaf.rotation_degrees.z = (k - 2) * 14.0
	_box(Vector3(-9.3, 3.35, -1.5), Vector3(0.5, 0.5, 0.06), Color(0.92, 0.9, 0.84), Color.BLACK, 0.0, true)
	_box(Vector3(-9.3, 3.35, -1.46), Vector3(0.04, 0.2, 0.02), Color(0.1, 0.1, 0.1))
	# ---- the siren window above the sink
	siren_mat = Art.toon(Color(0.2, 0.1, 0.1), Color(0.75, 0.14, 0.12), 1.2, false).duplicate()
	var win := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.7, 1.5, 0.06)
	win.mesh = bm
	win.material_override = siren_mat
	win.position = Vector3(win_x, 2.75, -1.46)
	add_child(win)
	_box(Vector3(win_x, 2.75, -1.5), Vector3(2.0, 1.8, 0.05), Color(0.95, 0.92, 0.85))
	for mx in [-0.28, 0.28]:
		_box(Vector3(win_x + mx, 2.75, -1.42), Vector3(0.05, 1.5, 0.04), Color(0.95, 0.92, 0.85))
	_box(Vector3(win_x, 2.75, -1.42), Vector3(1.7, 0.05, 0.04), Color(0.95, 0.92, 0.85))
	_box(Vector3(win_x, 1.88, -1.35), Vector3(2.2, 0.07, 0.3), Color(0.95, 0.92, 0.85))
	for sx in [-1.0, 1.0]:
		_box(Vector3(win_x + sx * 0.95, 2.85, -1.38), Vector3(0.38, 1.9, 0.08), Color(0.78, 0.42, 0.3))
	_box(Vector3(win_x, 3.88, -1.38), Vector3(2.3, 0.04, 0.04), Color(0.7, 0.55, 0.25), Color.BLACK, 0.0)
	siren_light = OmniLight3D.new()
	siren_light.position = Vector3(win_x + 0.2, 3.0, 1.5)
	siren_light.omni_range = 14.0
	siren_light.light_energy = 1.1
	siren_light.light_color = Color(1.0, 0.25, 0.2)
	add_child(siren_light)
	# ---- living room
	_furnish("sofa", -2.8, 2.35, 180.0, 0.85)
	_furnish("floorlamp", -0.45, 2.45)      # (was at -4.25: it stood between the camera and Kája at the phone)
	_furnish("tvstand", -1.15, 2.35, 180.0, 0.72)
	_furnish("crt", -1.15, 2.35, 180.0, 0.8, 0.46)
	_furnish("coatrack", -0.5, -1.15, 0.0, 0.72)      # by the door, clear of the first tread
	_furnish("phonetable", -3.7, -1.2)      # the telephone lives on the ground floor, beside the foot of the stairs
	# A pair of house slippers by the threshold.
	_box(Vector3(0.35, 0.08, 0.15), Vector3(0.32, 0.1, 0.16), Color(0.42, 0.32, 0.25))
	_box(Vector3(0.72, 0.08, 0.35), Vector3(0.32, 0.1, 0.16), Color(0.48, 0.36, 0.26))
	# A small family photograph in a plain frame beside the television.
	_box(Vector3(-4.25, 2.15, -1.48), Vector3(0.56, 0.48, 0.05), Color(0.38, 0.25, 0.16))
	_box(Vector3(-4.25, 2.15, -1.44), Vector3(0.44, 0.36, 0.025), Color(0.76, 0.68, 0.52))
	for i in 3:
		_cyl(Vector3(-4.39 + i * 0.14, 2.08, -1.41), 0.055, 0.035, [Color(0.62, 0.35, 0.28), Color(0.3, 0.42, 0.56), Color(0.72, 0.62, 0.43)][i], false)
	var ll := OmniLight3D.new()
	ll.position = Vector3(-1.8, 1.8, -0.3)
	ll.light_color = Color(1.0, 0.75, 0.45)
	ll.light_energy = 0.9
	ll.omni_range = 5.5
	add_child(ll)
	# ---- the flintlock waiting on the wall pegs
	gun_node = _prop("flintlock", gun_pos, 1.0)
	if gun_node:
		gun_node.rotation.z = deg_to_rad(8)
		gun_node.visible = false
	# ---- by the front door: mat and a potted plant
	_pat(Vector3(0.9, 0.02, 0.2), Vector3(1.3, 0.04, 0.8), Color(0.45, 0.3, 0.2), Color(0.3, 0.2, 0.14), 0, 0.12, true)
	# Warm street light revealed as the door swings open.
	_box(Vector3(0.36, 1.3, 0.0), Vector3(0.08, 2.45, 1.1), Color(1.0, 0.72, 0.38), Color(1.0, 0.54, 0.22), 1.2)


# ------------------------------------------------------------------ second floor: a 1980s Czechoslovak flat
func _upstairs() -> void:
	var fy := F2 + 0.05           # furniture base on the new floor
	var wall_y := F2 + 2.2
	var wall_h := 4.4
	var hole_x0 := -4.9
	var hole_x1 := -0.35
	# Parquet stops at the stairwell; a cutaway strip remains along the front.
	_pat(Vector3(-11.15, F2 + 0.03, 1.0), Vector3(12.5, 0.06, 5.2), Color(0.62, 0.42, 0.26), Color(0.5, 0.33, 0.2), 2, 0.45, true)
	_pat(Vector3(-2.625, F2 + 0.03, 2.65), Vector3(4.55, 0.06, 1.9), Color(0.62, 0.38, 0.2), Color(0.38, 0.24, 0.14), 1, 0.4, true)
	_pat(Vector3(-2.625, F2 + 0.03, -0.575), Vector3(4.55, 0.06, 2.15), Color(0.62, 0.38, 0.2), Color(0.38, 0.24, 0.14), 1, 0.4, true)
	_pat(Vector3(-8.0, F2 + 0.07, 0.4), Vector3(3.6, 0.03, 2.4), Color(0.2, 0.5, 0.52), Color(0.85, 0.7, 0.35), 5, 0.4, true)
	# walls: floral paper, striped kids' room, ochre hall with wood panelling
	_pat(Vector3(-14.0, wall_y, -1.65), Vector3(6.8, wall_h, 0.2), Color(0.88, 0.76, 0.5), Color(0.82, 0.45, 0.2), 7, 0.36)
	_pat(Vector3(-7.8, wall_y, -1.65), Vector3(5.6, wall_h, 0.2), Color(0.8, 0.88, 0.8), Color(0.5, 0.68, 0.7), 0, 0.3)
	_pat(Vector3(-2.7, wall_y, -1.65), Vector3(4.6, wall_h, 0.2), Color(0.9, 0.84, 0.66), Color(0.55, 0.62, 0.35), 7, 0.4)
	_box(Vector3(-2.7, F2 + 0.7, -1.52), Vector3(4.6, 1.4, 0.06), Color(0.5, 0.31, 0.18)).set_shiny(Color(0.5, 0.31, 0.18), 0.0, 0.32)
	for seg in [[-14.0, 6.8], [-7.8, 5.6], [-2.7, 4.6]]:
		_box(Vector3(seg[0], F2 + 0.1, -1.5), Vector3(seg[1], 0.2, 0.08), Color(0.36, 0.23, 0.15))
		_box(Vector3(seg[0], CEIL2 - 0.1, -1.5), Vector3(seg[1], 0.2, 0.1), Color(0.86, 0.78, 0.66))
	for dx in [-10.6, -5.0]:
		_house_portal(dx, F2, wall_h, Color(0.82, 0.74, 0.6))
	# the attic floor has a gap where the loft stairs come up (x -7.6 .. -5.0, only over the stairs at the back: in front of them the lane has a floor)
	_box(Vector3(-6.3, CEIL2 + 0.04, 1.6), Vector3(2.6, 0.16, 4.0), Color(0.9, 0.84, 0.72), Color.BLACK, 0.0, true)
	_box(Vector3(-12.65, CEIL2 + 0.04, 1.0), Vector3(10.1, 0.16, 5.2), Color(0.9, 0.84, 0.72), Color.BLACK, 0.0, true)
	_box(Vector3(-2.4, CEIL2 + 0.04, 1.0), Vector3(5.2, 0.16, 5.2), Color(0.9, 0.84, 0.72), Color.BLACK, 0.0, true)
	# the carpet on the wall: a staple of every flat
	var carpet := _box(Vector3(-11.95, F2 + 2.05, -1.5), Vector3(2.8, 1.7, 0.05), Color(0.6, 0.15, 0.15))
	carpet.set_pattern(Color(0.6, 0.14, 0.14), Color(0.88, 0.7, 0.35), 6, 0.3, false, Vector2(-13.35, F2 + 1.2), Vector2(2.8, 1.7))
	# ---- living room with the sektorový nábytek wall unit
	# (rearranged: the lamp grew out of the wall unit, a plant stood in the doorway post and another in the outer wall, the coffee table in the walking lane)
	_furnish("wallunit", -15.1, -1.31, 0.0, 1.0, fy)
	_furnish("radio", -16.0, -1.31, 0.0, 0.9, fy + 2.1)
	_furnish("floorlamp", -12.95, -1.05, 0.0, 0.85, fy)
	_furnish("sofa_cs", -11.72, -1.08, 0.0, 0.9, fy)
	_furnish("coffeetable", -11.72, 0.95, 0.0, 1.0, fy)      # in front of the lane: he walks between the sofa and the table
	_furnish("plant", -16.55, 1.0, 0.0, 0.8, fy)
	_furnish("chandelier", -12.6, -0.1, 0.0, 1.0, CEIL2)
	var cl := OmniLight3D.new()
	cl.position = Vector3(-13.5, CEIL2 - 1.2, 0.7)
	cl.light_color = Color(1.0, 0.78, 0.5)
	cl.light_energy = 1.0
	cl.omni_range = 8.0
	add_child(cl)
	# ---- the kids' room: bunk bed, desk with a Merkur crane, Mishka and the hockey team
	_furnish("bunkbed", -9.45, -1.0, 0.0, 1.0, fy)
	_furnish("kidsdesk", -7.8, -1.2, 0.0, 0.8, fy)      # between the bunk bed and the foot of the loft stairs
	_furnish("chair", -7.8, -0.7, 90.0, 1.0, fy)      # pushed in at the desk, out of the lane
	_furnish("poster_misha", -7.75, -1.52, 0.0, 1.0, F2 + 2.55)
	_furnish("poster_cs", -9.45, -1.52, 0.0, 0.9, F2 + 3.0)
	_furnish("wallshelf", -8.4, -1.4, 0.0, 0.8, F2 + 1.75)
	_stick(Vector3(-5.35, fy, -1.3))      # in the corner under the loft stairs
	var kl := OmniLight3D.new()
	kl.position = Vector3(-8.0, F2 + 3.4, 0.7)
	kl.light_color = Color(0.9, 0.95, 1.0)
	kl.light_energy = 0.8
	kl.omni_range = 7.0
	add_child(kl)
	_cyl(Vector3(-8.0, CEIL2 - 0.45, -0.2), 0.012, 0.9, Color(0.15, 0.15, 0.18), false)
	_box(Vector3(-8.0, CEIL2 - 0.95, -0.2), Vector3(0.5, 0.3, 0.5), Color(0.95, 0.9, 0.75), Color(1.0, 0.9, 0.6), 1.0)
	# ---- hall with telephone table, coat rack and a mirror
	_furnish("coatrack", -2.2, -1.15, 0.0, 1.0, fy)      # (at -1.5 it stood in the wall)
	var mir := _box(Vector3(-1.5, F2 + 2.05, -1.5), Vector3(0.6, 0.9, 0.04), Color(0.8, 0.85, 0.95))
	mir.set_shiny(Color(0.8, 0.85, 0.95), 1.0, 0.04)
	_box(Vector3(-1.5, F2 + 2.05, -1.52), Vector3(0.7, 1.0, 0.03), Color(0.5, 0.3, 0.15))
	_box(Vector3(-2.8, F2 + 2.9, -1.5), Vector3(0.3, 0.3, 0.04), Color(0.92, 0.9, 0.84))
	_box(Vector3(-2.8, F2 + 2.9, -1.47), Vector3(0.03, 0.12, 0.02), Color(0.1, 0.1, 0.1))
	_pendant(Vector3(-1.8, CEIL2 - 0.9, -0.2), Color(1.0, 0.85, 0.55), 0.8, 6.0)
	# guard rail around the stairwell opening
	var rail_y := F2 + 0.95
	for rz in [0.5, 1.72]:      # both long edges of the hole over the upper flight
		_box(Vector3((hole_x0 + hole_x1) / 2.0 - 0.3, rail_y, rz), Vector3(hole_x1 - hole_x0 - 0.6, 0.06, 0.06), Color(0.45, 0.28, 0.16)).set_shiny(Color(0.45, 0.28, 0.16), 0.0, 0.3)
		for k in 5:
			_box(Vector3(hole_x0 + 0.12 + k * (hole_x1 - hole_x0 - 0.84) / 4.0, F2 + 0.5, rz), Vector3(0.05, 0.95, 0.05), Color(0.35, 0.22, 0.12))

func _flag(pos: Vector3, w: float, h: float) -> void:
	_box(pos + Vector3(w / 2.0, h / 4.0, 0), Vector3(w, h / 2.0, 0.03), Color(0.95, 0.94, 0.9))
	_box(pos + Vector3(w / 2.0, -h / 4.0, 0), Vector3(w, h / 2.0, 0.03), Color(0.78, 0.14, 0.18))
	var tri := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(h, w * 0.5, 0.04)
	tri.mesh = pm
	tri.material_override = Art.toon(Color(0.1, 0.25, 0.6), Color.BLACK, 0.0, false)
	tri.rotation_degrees.z = -90.0
	tri.position = pos + Vector3(w * 0.25, 0, 0.02)
	add_child(tri)

func _flagpole(pos: Vector3) -> void:
	_cyl(pos + Vector3(0.9, 0, 0), 0.04, 1.9, Color(0.6, 0.55, 0.5), true, Color.BLACK, 0.0, true)
	_flag(pos + Vector3(0.55, -0.05, 0.05), 1.5, 1.0)

func _stick(pos: Vector3) -> void:
	var st := _box(pos + Vector3(0, 1.0, 0), Vector3(0.05, 2.0, 0.05), Color(0.7, 0.5, 0.3))
	st.rotation_degrees.z = -8.0
	var bl := _box(pos + Vector3(0.14, 0.12, 0), Vector3(0.45, 0.14, 0.05), Color(0.75, 0.55, 0.32))
	bl.rotation_degrees.z = -4.0

# Open doorways in an X-normal cutaway wall: 1.1 m clear width,
# centred on the gameplay lane. The foreground wall is cut away above dado height.
func _house_portal(x: float, base: float, height: float, plaster: Color) -> void:
	var opening := 1.1
	var head := 2.55
	var trim := Color(0.68, 0.52, 0.34)
	_box(Vector3(x, base + height / 2.0, -1.15), Vector3(0.22, height, 1.0), plaster)
	_box(Vector3(x, base + (height + head) / 2.0, 0), Vector3(0.22, height - head, opening + 0.24), plaster)
	# A low cut face suggests the removed front wall without hiding the hero.
	_box(Vector3(x, base + 0.3, 2.15), Vector3(0.22, 0.6, 2.96), plaster)
	for z in [-1.0, 1.0]:
		_box(Vector3(x, base + head / 2.0, z * (opening / 2.0 + 0.06)), Vector3(0.32, head, 0.12), trim).set_meta("house_wood", true)
	_box(Vector3(x, base + head + 0.06, 0), Vector3(0.34, 0.12, opening + 0.24), trim).set_meta("house_wood", true)
	_box(Vector3(x, base + 0.045, 0), Vector3(0.34, 0.06, opening), Color(0.42, 0.28, 0.17))

# Two flights, 26 equal risers and a full turning landing.
# Decorative stairs use the same scripted E traversal as the original cutaway.
func _stairs() -> void:
	var n := 13
	var run := 3.0
	var rise := F2 / (2.0 * n)
	var tread := run / n
	var wood := Color(0.52, 0.34, 0.21)
	for flight in 2:
		var z := -0.95 if flight == 0 else 1.1      # the upper flight runs in front of the lane, so the hall upstairs has a floor over the lower one
		var base := flight * F2 / 2.0
		var start := -0.9 if flight == 0 else -3.9
		var direction := -1.0 if flight == 0 else 1.0
		for i in n:
			var x := start + direction * (i + 0.5) * tread
			var y := base + (i + 1) * rise
			_box(Vector3(x, y - rise / 2.0, z), Vector3(tread, rise, 1.1), wood).set_meta("house_wood", true)
			_box(Vector3(x, y + 0.018, z), Vector3(tread + 0.025, 0.036, 1.14), Color(0.68, 0.47, 0.29)).set_meta("house_wood", true)
			if i % 3 == 0 or i == n - 1:
				_box(Vector3(x, y + 0.46, z + 0.58), Vector3(0.055, 0.92, 0.055), wood).set_meta("house_wood", true)
		var angle := atan2(direction * F2 / 2.0, run)
		for offset in [-0.16, 0.96]:
			var beam := _box(Vector3(-2.4, base + F2 / 4.0 + offset, z + 0.58), Vector3(Vector2(run, F2 / 2.0).length(), 0.09, 0.09), wood)
			beam.set_meta("house_wood", true)
			beam.rotation.z = angle
	_box(Vector3(-0.6, F2 - 0.06, 1.1), Vector3(0.6, 0.12, 1.1), wood).set_meta("house_wood", true)
	_box(Vector3(-4.4, F2 / 2.0 - 0.08, 0.075), Vector3(1.1, 0.16, 3.15), wood).set_meta("house_wood", true)
	_box(Vector3(-4.9, F2 / 2.0 + 0.96, 0.075), Vector3(0.08, 0.08, 3.15), wood).set_meta("house_wood", true)
	for z in [-1.45, 0.075, 1.6]:
		_box(Vector3(-4.9, F2 / 2.0 + 0.46, z), Vector3(0.07, 0.92, 0.07), wood).set_meta("house_wood", true)

# Pitched roof over the hero's house: shingle rows climbing from the front eave to a ridge at the back.
func _roof(x_left: float, x_right: float, ceil_y: float) -> void:
	var eave := Vector3(0, ceil_y + 0.15, 4.0)
	var ridge := Vector3(0, ceil_y + 2.1, -1.9)
	var dir := (ridge - eave)
	var length := dir.length()
	var ang := atan2(dir.y, -dir.z)
	var width := x_right - x_left
	var cx := (x_left + x_right) / 2.0
	var rows := 10
	var step := length / rows
	var tones := [Color(0.34, 0.24, 0.36), Color(0.28, 0.2, 0.32)]
	for k in rows:
		var t := (k + 0.5) * step
		var c := eave + dir.normalized() * t
		var mi := _box(Vector3(cx, c.y, c.z), Vector3(width, 0.12, step * 0.98), tones[k % 2])
		mi.rotation.x = ang
		mi.set_shiny(tones[k % 2], 0.25, 0.45)
	var rcap := _cyl(Vector3(cx, ridge.y + 0.05, ridge.z), 0.14, width + 0.2, Color(0.22, 0.16, 0.26), true)
	rcap.set_shiny(Color(0.22, 0.16, 0.26), 0.3, 0.4)
	_cyl(Vector3(cx, ceil_y + 0.05, eave.z + 0.05), 0.09, width + 0.3, Color(0.7, 0.72, 0.78), true, Color.BLACK, 0.0, true)
	_cyl(Vector3(0.25, (ceil_y + 0.05) / 2.0, 2.45), 0.06, ceil_y + 0.05, Color(0.7, 0.72, 0.78), false, Color.BLACK, 0.0, true)
	var chim := _box(Vector3(-15.0, ceil_y + 1.75, -0.8), Vector3(0.7, 1.4, 0.7), Color(0.5, 0.26, 0.2))
	chim.set_soil(Color(0.52, 0.27, 0.2))
	_box(Vector3(-15.0, ceil_y + 2.5, -0.8), Vector3(0.9, 0.12, 0.9), Color(0.55, 0.55, 0.58))

# Front gardens between the fence and the set-back houses: a paved path to the door, flower beds, a small tree.
func _front_yards() -> void:
	if setback < 1.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	for h in _houses:
		var model: String = h[0]
		var hx: float = h[1]
		if not FAMILY.has(model) or hx < -4.0:
			continue
		var info: Array = HOUSE_INFO.get(model, [6.0, 2.1])
		var dx: float = hx + info[1] * (-1.0 if (h.size() > 3 and h[3]) else 1.0)
		rng.seed = int(hx * 19.0) + 321
		var zf := -1.5 - setback
		var path := _box(Vector3(dx, 0.015, (-0.55 + zf) / 2.0), Vector3(1.0, 0.03, -0.55 - zf), Color(0.66, 0.63, 0.58))
		path.set_pattern(Color(0.68, 0.65, 0.6), Color(0.6, 0.57, 0.53), 1, 0.5, true)
		for side in [-1.0, 1.0]:
			var bx: float = dx + side * 1.6
			if absf(bx - hx) < 2.9:
				_prop("flowerbed", Vector3(bx, 0.0, (-0.9 + zf) / 2.0), 1.0, false, false)
				if rng.randf() < 0.5:
					_prop("bush_round", Vector3(bx + side * 1.0, 0.0, (-0.9 + zf) / 2.0 + 0.3), rng.randf_range(0.8, 1.1), false, false)
		if rng.randf() < (0.8 if hx < 130.0 else 0.4):
			var tx := hx + rng.randf_range(-2.8, 2.8)
			if absf(tx - dx) > 1.6:      # never in front of the door
				_prop("fruit_tree" if rng.randf() < 0.5 else "oak", Vector3(tx, 0, zf + 1.6 + rng.randf_range(0.0, 1.4)), rng.randf_range(0.9, 1.1) if rng.randf() < 0.5 else rng.randf_range(0.4, 0.58), false, false)

# Foreground layer near the camera (low things on the pavement and overhanging crowns above): depth cues, never in front of the hero.
func _foreground_layer() -> void:
	if not foreground:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 654
	for seg in [[6.0, ES_START + ES_LEN], [394.0 + EX + ES, 447.0 + EX + ES]]:
		var x: float = seg[0]
		while x < seg[1]:
			x += rng.randf_range(14.0, 26.0)
			var fgx := _free_near(x, 1.0, 5.0)
			var kind := rng.randi() % 4
			if is_nan(fgx):
				continue
			furniture.append(["foreground", fgx])
			if kind == 0:
				_prop("hedge", Vector3(fgx, 0, 1.3), 0.8, true, false)
			elif kind == 1:
				_prop("trash_bin", Vector3(fgx, 0.0, 1.25), 1.0, false, false)
			else:
				_prop("bush_round", Vector3(fgx, 0.0, 1.2), 0.9, false, false)      # (the hanging crowns showed bare trunks with the flatter camera)

# ------------------------------------------------------------------ depth: back gardens, a second and third row of houses, side streets
# Not playable, only seen through the gaps between the front houses.

func _is_side_gap(gx: float) -> bool:
	# a side street after every BLOCK-th house of the suburb (the gap after house k is centred at 6 + 13.8 k + 6.9)
	if gx > 20.0 and gx < 6.0 + 13.8 * (BLOCK * BLOCKS) + 12.0:
		var k := int(roundf((gx - 6.9 - 6.0) / 13.8))
		return (k + 1) % BLOCK == 0
	if gx > 398.0 + EX + ES and gx < 450.0 + EX + ES:
		return int(roundf((gx - EX - ES - 6.0) / 13.8)) % 3 == 1
	return false

func _family_xs() -> Array:
	var out: Array = []
	for h in _houses:
		if FAMILY.has(h[0]) and h[1] > 0.0:
			out.append(h[1])
	return out

func _in_villa_gap(x: float) -> bool:
	var best := 1e9
	for hx in _family_xs():
		best = minf(best, absf(x - hx))
	return best > 3.5 and best < 8.0

func _depth_rows() -> void:
	setback = maxf(setback, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var xs := _family_xs()
	for i in xs.size() - 1:
		if xs[i + 1] - xs[i] > 14.0:
			continue
		var gx: float = (xs[i] + xs[i + 1]) / 2.0
		if _is_side_gap(gx):
			_side_street(gx, rng)
		else:
			_backyards(gx, rng)

func _far_house(gx: float, z: float, scale_f: float, rng: RandomNumberGenerator, rot := 0.0) -> void:
	var m := _prop(FAMILY[rng.randi() % FAMILY.size()], Vector3(gx, 0, z), scale_f, true, false)
	if m:
		m.rotation_degrees.y = rot
		if rot == 0.0 and rng.randf() < 0.5:
			m.scale.x = -scale_f

# Back gardens between two houses: a boundary hedge, beds, fruit trees, and the roofs of the next two rows behind them.
func _backyards(gx: float, rng: RandomNumberGenerator) -> void:
	_far_house(gx + rng.randf_range(-2.5, 2.5), -15.0 - setback + rng.randf_range(-2.0, 2.0), 1.0, rng)
	_far_house(gx + rng.randf_range(-5.0, 5.0), -27.0 - setback + rng.randf_range(-3.0, 3.0), 1.2, rng)
	for k in range(-3, 4):
		_prop("hedge", Vector3(gx + k * 2.0, 0, -9.5 - setback), 1.0)
	for t in rng.randi_range(2, 3):
		_prop("oak", Vector3(gx + rng.randf_range(-3.0, 3.0), 0, rng.randf_range(-8.0, -4.2) - setback), rng.randf_range(0.5, 0.85), false, false)
	for b in rng.randi_range(1, 2):
		var bx := gx + rng.randf_range(-2.4, 2.4)
		_box(Vector3(bx, 0.07, rng.randf_range(-7.0, -5.6) - setback), Vector3(2.2, 0.14, 0.9), Color(0.34, 0.22, 0.15))
		for k in 5:
			_box(Vector3(bx - 0.8 + k * 0.4, 0.28, -6.3 - setback), Vector3(0.22, 0.28, 0.22), Color(0.3, 0.55, 0.28))
	if rng.randf() < 0.5:
		_prop("pine", Vector3(gx + rng.randf_range(-3.5, 3.5), 0, -20.0 - setback), rng.randf_range(1.6, 2.4), false, false)

# A side street running away from the main one (milestone 4): a dropped kerb at the main pavement, a road with a pavement on each side, family houses
# facing it, lamps, parked cars, an alien chase and a saucer. The hero never gets in, but it is a working street seen through the gap between two houses.
const SIDE_HALF := 1.7         # half the road width; the pavements run from here to SIDE_OUT
const SIDE_OUT := 3.3          # the front houses' side walls
var side_streets: Array[float] = []      # x of every side street (SideStreetPolish dresses them after the scenery is loaded)
var _street_actors: Array = []   # {node, legs, arms, z0, z1, speed, dir, phase}: aliens and neighbours moving along a side street

func _side_street(gx: float, rng: RandomNumberGenerator) -> void:
	side_streets.append(gx)
	var z0 := -0.5
	var z1 := -70.0
	var asphalt := Color(0.3, 0.29, 0.33)
	var milan_path := absf(gx - MilanRescue.GX) < 1.0
	var paved_end := -8.0 if milan_path else z1
	var paved_zc := (z0 + paved_end) / 2.0
	var paved_len := z0 - paved_end
	if not milan_path:      # uncle Milan's alley gets its footpath and green in _milan_path_dressing (also over the loaded scenery)
		# the road runs across the main pavement and kerb (a dropped kerb), then away between the houses
		_box(Vector3(gx, 0.045, 0.55), Vector3(SIDE_HALF * 2.0, 0.03, 2.1), asphalt)
		_box(Vector3(gx, 0.08, 1.64), Vector3(SIDE_HALF * 2.0, 0.16, 0.24), asphalt)
		_box(Vector3(gx, 0.014, paved_zc), Vector3(SIDE_HALF * 2.0, 0.012, paved_len), asphalt)
		var dz := -3.0
		while dz > paved_end:
			_box(Vector3(gx, 0.022, dz), Vector3(0.16, 0.01, 1.6), Color(0.7, 0.55, 0.45))
			dz -= 5.0
	for sgn in [-1.0, 1.0]:
		var pw: float = SIDE_OUT - SIDE_HALF - 0.2
		if not milan_path:
			var pave := _box(Vector3(gx + sgn * (SIDE_HALF + 0.2 + pw / 2.0), 0.015, paved_zc), Vector3(pw, 0.03, paved_len), Color(0.7, 0.69, 0.66))
			pave.set_pattern(Color(0.80, 0.78, 0.74), Color(0.70, 0.68, 0.66), 9, 1.2, false, Vector2.ZERO, Vector2.ONE)
			_box(Vector3(gx + sgn * (SIDE_HALF + 0.1), 0.07, paved_zc), Vector3(0.2, 0.14, paved_len), Color(0.74, 0.72, 0.68))
		# behind the front houses: low garden walls and hedges along the pavement, family houses facing the street
		var wall := _box(Vector3(gx + sgn * (SIDE_OUT + 0.1), 0.3, (-8.4 + z1) / 2.0), Vector3(0.2, 0.6, -8.4 - z1), Color(0.62, 0.6, 0.57))
		wall.set_pattern(Color(0.64, 0.62, 0.58), Color(0.56, 0.54, 0.5), 1, 0.5, false)
		var z := -13.5
		while z > -66.0:
			var model: String = FAMILY[rng.randi() % FAMILY.size()]
			var m: Node3D = null
			if not (milan_path and z < MILAN_GREEN.x and z > MILAN_GREEN.y):      # no houses round the green
				m = _prop(model, Vector3(gx + sgn * (SIDE_OUT + 2.3 + 0.92), 0, z), 1.0, true, false)
			if m:
				m.rotation_degrees.y = -90.0 * sgn           # the façade (local +Z) turned toward the street
			if rng.randf() < 0.6:
				_prop("hedge" if rng.randf() < 0.5 else "bush_round", Vector3(gx + sgn * (SIDE_OUT + 0.7), 0, z + rng.randf_range(-2.5, 2.5)), 0.9, false, false)
			z -= 8.4 + rng.randf_range(-0.3, 0.6)
	# parked cars, near wheels on the pavement like on the main road (none on Milan's footpath: the random draws stay, so the other streets keep their cars)
	var cl_model: String = CARS[rng.randi() % CARS.size()]
	if absf(gx - MilanRescue.GX) < 1.0 and cl_model == "car_teal":
		cl_model = "car_pink"      # no turquoise car in Milan's alley (Rich's playtest)
	var cl := _prop(cl_model, Vector3(gx - SIDE_HALF + 0.51, 0, -19.0), 1.0) if not milan_path else null
	if cl:
		cl.rotation_degrees.y = 90.0
	var cr_model: String = CARS[rng.randi() % CARS.size()]
	if absf(gx - MilanRescue.GX) < 1.0 and cr_model == "car_teal":
		cr_model = "car_wartburg"
	var cr := _prop(cr_model, Vector3(gx + SIDE_HALF - 0.51, 0, -44.0), 1.0) if not milan_path else null
	if cr:
		cr.rotation_degrees.y = -90.0
	# the invasion in the side street: aliens dash across it (never toward the main street and the hero), neighbours flee, a heavy at the far end,
	# a drone and a saucer with a beam
	# every street plays its own scene on a loop (SideStreetLife: crossfire, abduction, chase, drone hunt); the plain dashing runners only run in the abduction and drone streets
	var scene := SideStreetLife.variant_for(gx)
	if scene == 1 or scene == 3:
		_street_actor("runner", gx - 0.6, -10.0 - rng.randf() * 8.0, 3.4, rng)
		_street_actor("runner", gx + 0.6, -22.0 - rng.randf() * 8.0, 3.0, rng)
	else:
		rng.randf()
		rng.randf()
	rng.randi()
	rng.randi()
	_street_actor("heavy", gx, -52.0, 0.9, rng)
	var drone := _street_actor("drone", gx, -26.0, 1.0, rng)
	if drone:
		drone.node.position.y = 7.0
	var ufo := _prop("mothership", Vector3(gx + rng.randf_range(-3.0, 3.0), 17.0, -34.0), 0.55, false, false)
	if ufo:
		var beam := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.7
		cone.bottom_radius = 4.2
		cone.height = 17.0
		cone.radial_segments = 14
		beam.mesh = cone
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(0.5, 1.0, 0.8, 0.12)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.position = Vector3(ufo.position.x, 8.5, ufo.position.z)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
	SideStreetLife.attach(self, gx, Vector3(ufo.position.x, 0.0, ufo.position.z) if ufo else Vector3.ZERO)
	# the end of the street: a wall of trees
	for k in 6:
		_prop("pine", Vector3(gx + rng.randf_range(-5.0, 5.0), 0, -68.0 + rng.randf_range(-2.0, 2.0)), rng.randf_range(2.0, 3.2), false, false)


# Uncle Milan's alley (Rich 2026-11-22: "a path between the houses and a little green, not a street"): the main pavement runs on unbroken, a worn
# earth path winds between the garden fences, and round Milan (MilanRescue.MILAN_Z) the houses step back for a village green: trodden earth under a
# big lime tree, a bench, a sandbox, a climbing frame and a clothes line. Nothing here is solid (MilanRescue adds the invisible walls of the fight);
# the furniture stands outside the hero's lane (|dx| > MilanRescue.HALF_W) or is flat.
const MILAN_GREEN := Vector2(-28.0, -46.0)      # z range of the green (the houses on both sides are left out)

func _milan_path(gx: float) -> void:
	var prng := RandomNumberGenerator.new()      # its own generator: the street's rng keeps its sequence for the houses and cars
	prng.seed = 1651
	# the main pavement and its kerb carry on across the mouth (no dropped kerb, no road)
	var pv := _box(Vector3(gx, 0.04, 0.55), Vector3(SIDE_OUT * 2.0, 0.03, 2.1), Color(0.7, 0.69, 0.66))
	pv.set_pattern(Color(0.80, 0.78, 0.74), Color(0.70, 0.68, 0.66), 9, 1.2, false, Vector2.ZERO, Vector2.ONE)
	_box(Vector3(gx, 0.08, 1.64), Vector3(SIDE_OUT * 2.0, 0.16, 0.24), Color(0.74, 0.72, 0.68))
	# a few stepping slabs from the pavement onto the grass, then the trodden path winding to the green and on to the end
	for i in 4:
		var sz := -0.9 - i * 0.85
		_box(Vector3(gx + prng.randf_range(-0.15, 0.15), 0.04, sz), Vector3(0.75, 0.04, 0.55), Color(0.62, 0.6, 0.56)).rotation_degrees.y = prng.randf_range(-12.0, 12.0)
	_milan_ribbon(gx, prng)
	# the green: a round patch of trodden earth with grass at its rim
	var gz := (MILAN_GREEN.x + MILAN_GREEN.y) * 0.5
	_milan_patch(gx, gz, prng)      # trodden earth that fades into the grass with an uneven edge (was a hard 8-sided disc)
	# a big lime tree on the left with a round bench under it
	_prop("oak", Vector3(gx - 5.2, 0, gz - 1.5), 1.25, false, true)
	for a in 6:
		var ang := a * TAU / 6.0
		_box(Vector3(gx - 5.2 + cos(ang) * 1.3, 0.42, gz - 1.5 + sin(ang) * 1.3), Vector3(1.3, 0.07, 0.4), Color(0.55, 0.36, 0.22)).rotation_degrees.y = -rad_to_deg(ang) + 90.0
	# a bench facing the path on the right, beside Milan
	var bench_p := Vector3(gx + 4.2, 0, gz + 3.6)
	var bench := _prop("bench", bench_p, 1.0, false, true)      # the Tripo park bench, turned to face the middle of the green
	if bench:
		bench.rotation.y = atan2(gx - bench_p.x, gz - bench_p.z) - PI * 0.5
	else:
		_bench_at(bench_p.x, bench_p.z)
	# a sandbox with a forgotten bucket and spade (left, nearer)
	var sb := Vector3(gx - 4.3, 0, gz + 4.0)
	for e in [[Vector3(0, 0.15, 1.0), Vector3(2.2, 0.3, 0.14)], [Vector3(0, 0.15, -1.0), Vector3(2.2, 0.3, 0.14)], [Vector3(1.05, 0.15, 0), Vector3(0.14, 0.3, 2.1)], [Vector3(-1.05, 0.15, 0), Vector3(0.14, 0.3, 2.1)]]:
		_box(sb + e[0], e[1], Color(0.6, 0.42, 0.25))
	_box(sb + Vector3(0, 0.12, 0), Vector3(2.0, 0.2, 1.9), Color(0.86, 0.78, 0.55))
	_cyl(sb + Vector3(0.4, 0.33, 0.3), 0.13, 0.22, Color(0.85, 0.2, 0.2), false)
	_box(sb + Vector3(-0.3, 0.26, -0.2), Vector3(0.5, 0.04, 0.12), Color(0.2, 0.45, 0.8))
	# a climbing frame of steel tubes (an arch ladder, painted red and yellow), right, further back
	var cf := Vector3(gx + 3.6, 0, gz - 3.6)      # inside the bush ring (it hid the frame at +5), still outside the hero's lane (|dx| > HALF_W)
	for k in 7:
		var ang := PI * k / 6.0
		var px := cos(ang) * 1.3
		var py := sin(ang) * 1.6
		for side in [-0.6, 0.6]:
			_cyl(cf + Vector3(px, py, side), 0.04, 0.12, Color(0.85, 0.2, 0.18) if k % 2 == 0 else Color(0.95, 0.78, 0.2), false)
		_cyl(cf + Vector3(px, py, 0), 0.035, 1.2, Color(0.85, 0.2, 0.18) if k % 2 == 0 else Color(0.95, 0.78, 0.2), false).rotation = Vector3(PI * 0.5, 0, 0)
	for k in 6:
		var a0 := PI * k / 6.0
		var a1 := PI * (k + 1) / 6.0
		for side in [-0.6, 0.6]:
			var p0 := Vector3(cos(a0) * 1.3, sin(a0) * 1.6, side)
			var p1 := Vector3(cos(a1) * 1.3, sin(a1) * 1.6, side)
			var t := _cyl(cf + (p0 + p1) * 0.5, 0.04, p0.distance_to(p1) + 0.04, Color(0.85, 0.2, 0.18), false)      # an upright tube turned into the segment's direction
			t.rotation = Vector3(0, 0, atan2(p1.y - p0.y, p1.x - p0.x) - PI * 0.5)
	# a clothes line between two posts behind the sandbox, with the washing still on it
	var c0 := Vector3(gx - 6.4, 0, gz + 6.0)
	var c1 := Vector3(gx - 6.4, 0, gz - 5.5)
	for c in [c0, c1]:
		_box(c + Vector3(0, 1.0, 0), Vector3(0.1, 2.0, 0.1), Color(0.45, 0.45, 0.48))
	_box((c0 + c1) * 0.5 + Vector3(0, 1.9, 0), Vector3(0.02, 0.02, c0.distance_to(c1)), Color(0.9, 0.9, 0.9))
	var cloth := [Color(0.95, 0.95, 0.92), Color(0.55, 0.7, 0.9), Color(0.9, 0.55, 0.55), Color(0.95, 0.85, 0.4), Color(0.95, 0.95, 0.92)]
	for k in cloth.size():
		var cz := c0.z - 1.6 - k * 2.0
		_box(Vector3(c0.x, 1.55, cz), Vector3(0.02, 0.65, 0.8 + (k % 2) * 0.3), cloth[k])
	# marigolds and daisies in little clumps along the inside of the bush ring
	for k in 9:
		var ang := PI * 0.15 + k * PI * 1.35 / 8.0
		var fx := gx + cos(ang) * 5.4
		var fz := gz - absf(sin(ang)) * 4.7
		if absf(fx - gx) < MilanRescue.HALF_W + 0.2:
			continue
		for f in 5:
			var fp := Vector3(fx + prng.randf_range(-0.35, 0.35), 0.0, fz + prng.randf_range(-0.3, 0.3))
			_box(fp + Vector3(0, 0.12, 0), Vector3(0.03, 0.24, 0.03), Color(0.3, 0.5, 0.25))
			_box(fp + Vector3(0, 0.25, 0), Vector3(0.11, 0.05, 0.11), [Color(0.98, 0.7, 0.15), Color(0.97, 0.96, 0.9), Color(0.92, 0.4, 0.2)][(k + f) % 3])
	# a lamp at the edge of the green, a ball left in the grass, a worn spot under the bench and a few tufts round the rim
	_park_lamp(Vector3(gx - 3.4, 0, gz - 4.6))
	# a small sign where the path enters the green
	var sgn_p := Vector3(gx - 3.1, 0, gz + 5.4)
	_box(sgn_p + Vector3(0, 0.55, 0), Vector3(0.07, 1.1, 0.07), Color(0.35, 0.27, 0.2))
	_box(sgn_p + Vector3(0, 1.15, 0.0), Vector3(0.95, 0.38, 0.05), Color(0.93, 0.9, 0.8))
	var lbl := Label3D.new()
	lbl.text = "DĚTSKÉ HŘIŠTĚ\nPSŮM VSTUP ZAKÁZÁN"
	lbl.font_size = 40
	lbl.pixel_size = 0.0035
	lbl.modulate = Color(0.2, 0.25, 0.3)
	lbl.outline_size = 0
	lbl.position = sgn_p + Vector3(0, 1.15, 0.03)
	add_child(lbl)
	var ball := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.12
	sph.height = 0.24
	ball.mesh = sph
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.85, 0.2, 0.18)
	ball.material_override = bm
	ball.position = Vector3(gx + 2.1, 0.12, gz + 4.9)
	add_child(ball)
	for k in 14:
		var ang := prng.randf_range(0.0, TAU)
		var r := 6.6 + prng.randf_range(-0.3, 0.6)
		var tx := gx + cos(ang) * r
		var tz := gz + sin(ang) * r * 0.85
		for b in 3:
			_box(Vector3(tx + prng.randf_range(-0.15, 0.15), 0.12, tz + prng.randf_range(-0.15, 0.15)), Vector3(0.05, 0.24 + prng.randf_range(0.0, 0.12), 0.05), Color(0.4, 0.56, 0.3).lerp(Color(0.62, 0.62, 0.36), prng.randf())).rotation_degrees = Vector3(prng.randf_range(-15, 15), prng.randf_range(0, 90), prng.randf_range(-15, 15))

# A park lamp of the time: a slim green pole, a curved arm and a white glass globe.
func _park_lamp(at: Vector3) -> void:
	var pole := Color(0.22, 0.32, 0.26)
	_cyl(at + Vector3(0, 1.6, 0), 0.05, 3.2, pole, false)
	_cyl(at + Vector3(0, 0.12, 0), 0.11, 0.24, pole, false)
	_box(at + Vector3(0.22, 3.15, 0), Vector3(0.45, 0.05, 0.05), pole)
	var globe := MeshInstance3D.new()
	var gs := SphereMesh.new()
	gs.radius = 0.17
	gs.height = 0.3
	globe.mesh = gs
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.95, 0.93, 0.85)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.9, 0.7)
	gm.emission_energy_multiplier = 0.4
	globe.material_override = gm
	globe.position = at + Vector3(0.42, 2.98, 0)
	add_child(globe)

# The green's trodden earth as one mesh: worn light earth in the middle, darker toward the edge, a noisy rim that blends into the grass
# (vertex colours, no texture), just above the alley grass and below the footpath.
func _milan_patch(gx: float, gz: float, prng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre_c := Color(0.6, 0.53, 0.4)
	var earth := Color(0.5, 0.43, 0.32)
	var seg := 48
	var radii: Array = []
	for i in seg:
		var a := TAU * i / seg
		radii.append(5.6 + 0.55 * sin(a * 3.0 + 0.7) + 0.35 * sin(a * 7.0 + 2.1) + prng.randf_range(-0.15, 0.15))
	var rings := [[0.0, centre_c, 0.031], [0.55, earth.lerp(centre_c, 0.5), 0.031], [0.92, earth, 0.03], [1.2, Color(earth, 0.0), 0.03]]      # fraction of the radius, colour, height; the rim fades out over the grass
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var r0: float = radii[i]
		var r1: float = radii[(i + 1) % seg]
		for k in rings.size() - 1:
			var f0: float = rings[k][0]
			var f1: float = rings[k + 1][0]
			var pts := [Vector3(gx + cos(a0) * r0 * f0, rings[k][2], gz + sin(a0) * r0 * f0 * 0.85), Vector3(gx + cos(a1) * r1 * f0, rings[k][2], gz + sin(a1) * r1 * f0 * 0.85),
				Vector3(gx + cos(a1) * r1 * f1, rings[k + 1][2], gz + sin(a1) * r1 * f1 * 0.85), Vector3(gx + cos(a0) * r0 * f1, rings[k + 1][2], gz + sin(a0) * r0 * f1 * 0.85)]
			var cols := [rings[k][1], rings[k][1], rings[k + 1][1], rings[k + 1][1]]
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_color(cols[idx])
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[idx])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.name = "MilanGreen"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# The footpath as one smooth ribbon (Rich: not brown planks): trodden earth in the middle fading into the grass at its edges, a little wider
# where it opens onto the green, with pebbles scattered on it. It ends on the green: behind it the alley closes in a thicket.
func _milan_ribbon(gx: float, prng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var earth := Color(0.47, 0.39, 0.29)
	var worn := Color(0.56, 0.48, 0.36)
	var grass := Color(0.36, 0.5, 0.3)
	var rows: Array = []
	var z := -3.6
	var z_end := MILAN_GREEN.x - 6.0
	while z >= z_end:
		var cx := gx + _path_dx(z)
		var w := 0.62 + 0.12 * sin(z * 0.7 + 0.4) + 0.3 * smoothstep(MILAN_GREEN.x + 6.0, MILAN_GREEN.x, z)
		var n := sin(z * 1.9) * 0.5 + 0.5
		rows.append([Vector3(cx - w * 1.45, 0.029, z), Vector3(cx - w, 0.034, z), Vector3(cx, 0.037, z), Vector3(cx + w, 0.034, z), Vector3(cx + w * 1.45, 0.029, z),
			[grass, earth.lerp(worn, n * 0.5), worn.lerp(earth, n), earth.lerp(worn, 1.0 - n * 0.5), grass]])
		z -= 0.5
	for i in rows.size() - 1:
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		var c0: Array = r0[5]
		var c1: Array = r1[5]
		for k in 4:
			var quad := [[r0[k], c0[k]], [r0[k + 1], c0[k + 1]], [r1[k + 1], c1[k + 1]], [r1[k], c1[k]]]
			for idx in [0, 2, 1, 0, 3, 2]:      # z decreases from r0 to r1: this order faces up (Godot front faces wind clockwise seen from the normal)
				st.set_color(quad[idx][1])
				st.set_normal(Vector3.UP)
				st.add_vertex(quad[idx][0])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true      # the colours above are written as sRGB (else the path comes out pale grey)
	mat.roughness = 1.0
	st.set_material(mat)
	var mi := MeshInstance3D.new()
	mi.name = "MilanFootpath"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for i in 40:      # pebbles
		var pz := prng.randf_range(z_end, -3.6)
		_box(Vector3(gx + _path_dx(pz) + prng.randf_range(-0.7, 0.7), 0.05, pz), Vector3(0.12, 0.05, 0.1), Color(0.62, 0.6, 0.56)).rotation_degrees.y = prng.randf_range(0, 90)

# Bushes (Rich 2026-11-22): along the garden fences of the alley (not in front of the gates), in a ring round the green and as a thicket with
# trees across the alley behind it, where the street used to go on. Called after SideStreetPolish (the gates exist). Nothing is solid.
func _milan_bushes() -> void:
	var gx := MilanRescue.GX
	var rng := RandomNumberGenerator.new()
	rng.seed = 1652
	var gates: Array[float] = []
	for pr: Prop in find_children("*", "Prop", true, false):
		if pr.model == "gate_pillar" and absf(absf(pr.global_position.x - gx) - (SIDE_OUT + 0.12)) < 0.3:
			gates.append(pr.global_position.z)
	var gz := (MILAN_GREEN.x + MILAN_GREEN.y) * 0.5
	# along the fences, inside the alley
	for sgn in [-1.0, 1.0]:
		var z := -9.0
		while z > MILAN_GREEN.x + 1.0:
			var free := true
			for g in gates:
				if absf(z - g) < 1.6:
					free = false
			if free and rng.randf() < 0.8:
				var model := "bush_round" if rng.randf() < 0.65 else "hedge"
				var b := _prop(model, Vector3(gx + sgn * (SIDE_OUT - 0.35), 0, z), rng.randf_range(0.75, 1.05), false, false)
				if b and model == "hedge":
					b.rotation_degrees.y = 90.0
			z -= rng.randf_range(1.3, 2.0)
	# a ring of bushes round the green, open toward the path from the street
	for k in 22:
		var ang := k * TAU / 22.0 + rng.randf_range(-0.08, 0.08)
		var dir := Vector2(cos(ang), sin(ang))
		if dir.y > 0.72:      # the opening where the path comes in (+z: toward the main street)
			continue
		var r := rng.randf_range(6.7, 7.6)
		var p := Vector3(gx + dir.x * r, 0, gz + dir.y * r)
		if absf(p.x - gx) < MilanRescue.HALF_W + 0.3 and p.z > gz:
			continue
		var gzz := (MILAN_GREEN.x + MILAN_GREEN.y) * 0.5
		if Vector2(p.x - (gx + 3.6), p.z - (gzz - 3.6)).length() < 2.6 or Vector2(p.x - (gx - 3.4), p.z - (gzz - 4.6)).length() < 1.4:
			continue      # leave the climbing frame and the lamp in the open
		_prop("bush_round", p, rng.randf_range(0.9, 1.35), false, false)
	# the thicket closing the alley behind the green, and an orchard of trees where the houses went
	var tz := MILAN_GREEN.y - 2.5
	while tz > -62.0:
		var x := gx - 8.0
		while x < gx + 8.0:
			_prop("bush_round" if rng.randf() < 0.7 else "hedge", Vector3(x + rng.randf_range(-0.4, 0.4), 0, tz + rng.randf_range(-0.5, 0.5)), rng.randf_range(1.1, 1.6), false, false)
			x += rng.randf_range(1.2, 1.8)
		tz -= 2.6
	for i in 9:
		var model: String = ["oak", "fruit_tree", "pine"][i % 3]
		_prop(model, Vector3(gx + rng.randf_range(-9.0, 9.0), 0, rng.randf_range(-52.0, -66.0)), rng.randf_range(0.9, 1.4) if model != "pine" else rng.randf_range(1.8, 2.6), false, false)
	# a grove on the far side of the green (Rich: "put trees there"): from the turned camera it stands behind the green and hides the long
	# white roof and the bare yards where the houses went. Only on the -x side: the +x side is the cut-away toward the camera.
	for i in 16:
		var model: String = ["oak", "pine", "fruit_tree", "oak", "pine2"][i % 5]
		var p := Vector3(gx - rng.randf_range(8.5, 17.0), 0, rng.randf_range(MILAN_GREEN.x + 4.0, MILAN_GREEN.y - 6.0))
		var sc := rng.randf_range(1.2, 1.7) if model in ["oak", "fruit_tree"] else rng.randf_range(2.2, 3.0)
		var t := _prop(model, p, sc, false, true)
		if t:
			t.rotation_degrees.y = rng.randf_range(0.0, 360.0)
	for i in 12:      # a taller back row of pines and limes in front of the long white roof further back
		var model: String = ["pine", "oak", "pine2"][i % 3]
		var p := Vector3(gx - rng.randf_range(16.0, 26.0), 0, rng.randf_range(MILAN_GREEN.x - 2.0, MILAN_GREEN.y - 14.0))
		_prop(model, p, rng.randf_range(2.6, 3.4) if model != "oak" else rng.randf_range(1.6, 2.1), false, false)
	# the railway embankment (Ambient, z -46) stops 8 m short of the alley: its pale top with the rails read as a white roof behind the green;
	# a bank of big bushes hides the cut end
	for i in 9:
		_prop("bush_round", Vector3(gx - rng.randf_range(6.0, 13.0), 0, rng.randf_range(-42.5, -50.0)), rng.randf_range(1.8, 2.4), false, false)
	for i in 7:      # wide crowns right behind the thicket, so no roof shows between the trunks over the end of the alley
		_prop(["oak", "fruit_tree"][i % 2], Vector3(gx - rng.randf_range(1.0, 11.0), 0, rng.randf_range(-50.0, -58.0)), rng.randf_range(1.3, 1.7), false, true)
	for i in 10:      # tall spruces right in front of the flat white roof of the panel house behind (x ~ gx - 46) that the turned camera sees over the grove
		_prop("pine", Vector3(gx - rng.randf_range(27.0, 38.0), 0, rng.randf_range(-36.0, -64.0)), rng.randf_range(3.6, 4.6), false, false)
	for i in 10:      # undergrowth between the trunks
		_prop("bush_round", Vector3(gx - rng.randf_range(8.0, 15.0), 0, rng.randf_range(MILAN_GREEN.x + 3.0, MILAN_GREEN.y - 4.0)), rng.randf_range(0.9, 1.4), false, false)

# the footpath swings gently between the garden fences (less than a metre: it stays inside the hero's lane)
func _path_dx(z: float) -> float:
	return sin(z * 0.11) * 0.7 + sin(z * 0.29 + 1.3) * 0.25

# The editable scenery contains the original street blocks. Shorten only those
# surfaces at runtime; the quest's collision solids are independent of them.
func _milan_path_dressing() -> void:
	var gx := MilanRescue.GX
	if use_scenery and _scene_root != null:
		for b: Block in _scene_root.find_children("*", "Block", true, false):
			var p := b.global_position
			if absf(p.x - gx) < 0.05 and p.z <= -8.0 and b.size.is_equal_approx(Vector3(0.16, 0.01, 1.6)):
				b.visible = false
			elif absf(p.x - gx) < SIDE_OUT and absf(p.z + 35.25) < 0.05 and absf(b.size.z - 69.5) < 0.05 and b.size.y <= 0.14:
				b.size.z = 7.5
				b.position.z = -4.25
		# 2026-11-22 (Rich: a path between the houses and a little green, not a street): the rest of the baked street goes too, the asphalt at the
		# mouth and the first metres, the pavements and kerbs along it, the parked cars, and the houses where the green opens
		for b: Block in _scene_root.find_children("*", "Block", true, false):
			var p := b.global_position
			if absf(p.x - gx) < SIDE_OUT + 0.05 and p.z < 2.6 and p.z > -70.0 and b.size.y <= 0.2 and b.size.x <= SIDE_OUT * 2.0 + 0.1:
				b.visible = false
				b.process_mode = Node.PROCESS_MODE_DISABLED
		for pr: Prop in _scene_root.find_children("*", "Prop", true, false):
			var p := pr.global_position
			var in_alley := absf(p.x - gx) < SIDE_OUT and p.z < -2.0 and p.z > -70.0
			var round_green := FAMILY.has(pr.model) and absf(p.x - gx) > SIDE_OUT and absf(p.x - gx) < 10.0 and p.z < MILAN_GREEN.x + 3.0      # and behind it: the alley ends in a thicket
			var pale_hill := pr.model == "hill" and absf(p.x - gx) < 45.0 and p.z < -50.0      # the turned camera saw their flat pale tops as a long white roof behind the green
			var on_green := String(pr.model).begins_with("hedge") or String(pr.model).begins_with("bush")
			on_green = on_green and absf(p.x - gx) < 6.8 and p.z < MILAN_GREEN.x - 1.0 and p.z > MILAN_GREEN.y - 2.0      # the green has its own ring of bushes; these stood in the climbing frame
			if (in_alley and String(pr.model).begins_with("car")) or round_green or pale_hill or on_green:
				pr.free()
	_box(Vector3(gx, 0.018, -39.0), Vector3(SIDE_OUT * 2.0, 0.018, 62.0), Color(0.36, 0.52, 0.30))      # grass between the garden fences
	_milan_path(gx)

# One walker of a side street. Neighbours run along it, back and forth; the aliens on foot run across it from pavement to pavement and back
# (they stay deep in the street, never coming toward the hero), the drone patrols the far half.
func _street_actor(model: String, x: float, z: float, speed: float, rng: RandomNumberGenerator) -> Dictionary:
	var holder := Node3D.new()
	var m: Node3D = null
	if VILLAGERS.has(model):
		m = Art.model(model + "_panic", true)      # the textured Tripo sprint pose, not the baked vinyl doll
	if m == null:
		m = Art.model(model, true)
	if m == null:
		return {}
	holder.add_child(m)
	holder.position = Vector3(x, 0.0, z)
	add_child(holder)
	var alien := model in ["runner", "heavy", "drone"]
	var cross := model in ["runner", "heavy"]
	var dir := 1.0 if alien else -1.0          # along z +1: toward the camera (+Z); across: +1 toward +X
	holder.rotation_degrees.y = 0.0 if cross else -90.0 * dir
	var a := {"node": holder, "model": m, "legs": [m.get_node_or_null("LegL"), m.get_node_or_null("LegR")],
		"arms": [m.get_node_or_null("ArmL"), m.get_node_or_null("ArmR")], "z0": -20.0 if alien else -4.0, "z1": -66.0, "speed": speed, "dir": dir,
		"phase": rng.randf() * 6.0, "fly": model == "drone", "kind": model, "cross": cross, "x0": x - SIDE_OUT - 0.3, "x1": x + SIDE_OUT + 0.3}
	if cross:
		holder.position.z = minf(z, -12.0)
	_street_actors.append(a)
	return a

func _update_street_actors(delta: float) -> void:
	for a in _street_actors:
		var n: Node3D = a.node
		if a.cross:
			n.position.x += a.dir * a.speed * delta
			if n.position.x > a.x1:
				a.dir = -1.0
				n.rotation_degrees.y = 180.0
			elif n.position.x < a.x0:
				a.dir = 1.0
				n.rotation_degrees.y = 0.0
		else:
			n.position.z += a.dir * a.speed * delta
			if n.position.z > a.z0:
				a.dir = -1.0
				n.rotation_degrees.y = 90.0
			elif n.position.z < a.z1:
				a.dir = 1.0
				n.rotation_degrees.y = -90.0
		var ph: float = a.phase + _clock * a.speed * 2.6
		if a.fly:
			n.position.y = 7.0 + sin(_clock * 2.0 + a.phase) * 0.4
			var spin := (a.model as Node3D).get_node_or_null("Spin") as Node3D
			if spin:
				spin.rotation.y += delta * 25.0
			continue
		var sw := sin(ph) * (0.9 if a.kind == "runner" else 0.5)
		var legs: Array = a.legs
		if legs[0]:
			(legs[0] as Node3D).rotation.z = sw
		if legs[1]:
			(legs[1] as Node3D).rotation.z = -sw
		var arms: Array = a.arms
		if arms[0]:
			(arms[0] as Node3D).rotation.z = -sw * 0.6
		if arms[1]:
			(arms[1] as Node3D).rotation.z = sw * 0.6
		(a.model as Node3D).position.y = absf(cos(ph)) * 0.05


# ------------------------------------------------------------------ the village, west to east
# family houses -> prefab blocks, supermarket, cinema -> the square -> Tuzex, fire station -> prefab blocks -> family houses -> gate

const FAMILY := ["house_a", "house_b", "house_c", "house_d", "house_e", "house_f", "house_g", "house_h", "house_kostka", "house_kostka2"]
const FLOORS := {"house_a": 2, "house_b": 3, "house_c": 2, "house_d": 3, "house_e": 1, "house_f": 2, "house_g": 1, "house_h": 2, "house_kostka": 2, "house_kostka2": 2}
const CARS := ["car_teal", "car_pink", "car_wartburg"]   # Škoda 120 L, Trabant 601, Wartburg 353
const REST_BUILDINGS := ["panelak3", "panelak3b", "panelak_t5", "panelak_t6", "panelak_t7", "posta", "samoska", "kulturak"]
const MAX_NEIGHBOURS := 2   # armed neighbours per family house (windows + balcony)
const VILLAGERS := ["villager_cap", "villager_scarf", "villager_old", "villager_m3", "villager_f2", "villager_f3"]


# ------------------------------------------------------------------ Kája's house: cutaway interior -> ordinary house in the row

var interior: Node3D       # the three-storey cutaway the intro plays in
var exterior: Node3D       # Kája's ordinary house, garden and fence in the same row as the neighbours (appears when he leaves)
const KAJA_HOUSE_X := -3.1

func _group_interior(n0: int) -> void:
	interior = Node3D.new()
	interior.name = "KajaInterior"
	var kids := get_children().slice(n0)
	add_child(interior)
	for k in kids:
		k.reparent(interior, false)

func _collect_exterior() -> void:
	exterior = Node3D.new()
	exterior.name = "KajaExterior"
	add_child(exterior)
	for k in get_children():
		if k is Node3D and k != interior and k != exterior and not (k is StaticBody3D):
			var p := (k as Node3D).position
			if p.x > MIN_X - 1.4 and p.x < 0.6 and p.z < -0.5 and p.z > -3.7 - setback and p.y < 0.6:
				k.reparent(exterior, false)
	exterior.visible = false

# Where Kája's front door of the row house is (x) and the doorstep (z, a little in front of the facade).
func kaja_door_x() -> float:
	return KAJA_HOUSE_X + 2.1

func kaja_door_z() -> float:
	return -1.5 - _sb(KAJA_HOUSE_X) + 0.5

# The street to the left of Kája's door is closed by a barricade (Rich's playtest: a barrier on the left, so the first walk leads only one way, to the right).
# It belongs to the exterior (hidden while the intro plays in the house) and only becomes solid when the street appears.
const LEFT_BARRICADE_X := -9.5
var _left_solid: Solid
var _left_solid_layer := 1

func _left_barricade() -> void:
	if exterior == null:
		return
	var root := Node3D.new()
	root.name = "LeftBarricade"
	exterior.add_child(root)
	var bx := LEFT_BARRICADE_X
	for spec in [["sandbags", Vector3(bx, 0.0, 0.2), 0.0], ["crate", Vector3(bx - 1.6, 0.0, 0.0), 0.0], ["crate_small", Vector3(bx - 1.5, 1.0, 0.0), 12.0], ["car_wartburg", Vector3(bx - 3.6, 0.0, 0.7), 74.0], ["barrel", Vector3(bx + 1.4, 0.0, 0.6), 0.0]]:
		var m := _prop(spec[0], spec[1], 1.0)
		if m:
			m.rotation_degrees.y = spec[2]
			m.reparent(root, true)
	_left_solid = Solid.make(Vector3(bx - 1.0, 1.0, 0.0), Vector3(6.4, 2.0, 1.6))
	root.add_child(_left_solid)      # (Solid sets its layer to 1 in _ready, so it is switched off after it is in the tree)
	_left_solid_layer = 1
	_left_solid.collision_layer = 0      # the house interior reaches here: solid only once the street is out

func _left_barricade_solid(on: bool) -> void:
	if _left_solid and is_instance_valid(_left_solid):
		_left_solid.collision_layer = _left_solid_layer if on else 0

func swap_to_exterior(animate := true) -> void:
	_left_barricade_solid(true)
	if animate:
		_disable_colliders(interior)
		var interior_scale := interior.scale
		var exterior_scale := exterior.scale
		interior.visible = true
		exterior.visible = true
		exterior.scale = Vector3(1.0, 0.02, 1.0)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(exterior, "scale", exterior_scale, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(interior, "scale", Vector3(interior_scale.x, 0.02, interior_scale.z), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func(): interior.visible = false)
	else:
		interior.visible = false
		_disable_colliders(interior)
		exterior.visible = true

# ---- the house in the dark: the intro plays in a black void, only Kája's house stands in it and light falls in through its windows

var void_on := false
var _void_hidden: Array = []      # level children that were visible before the void
var _void_env := {}

var house_backdrop: HouseBackdrop

func set_void(on: bool) -> void:
	if on == void_on:
		return
	void_on = on
	var env: Environment = null
	var lights: Array = []
	for n in get_parent().get_children():
		if n is WorldEnvironment:
			env = (n as WorldEnvironment).environment
		elif n is DirectionalLight3D:
			lights.append(n)
	if on:
		_void_hidden.clear()
		for c in get_children():
			if c is Node3D and c != interior and c.visible:
				_void_hidden.append(c)
				(c as Node3D).visible = false
		milan.visible = false
		if env:
			_void_env = {"bg": env.background_mode, "amb": env.ambient_light_energy, "fog": env.fog_enabled}
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.42, 0.6, 0.84)      # the morning sky's top colour, past the edge of the backdrop
			env.ambient_light_energy = 0.12
			env.fog_enabled = false
		if not "--no-house-backdrop" in OS.get_cmdline_user_args():
			house_backdrop = HouseBackdrop.build(self)      # C1: the house stands in its garden at dawn, not in a black void
	else:
		if house_backdrop and is_instance_valid(house_backdrop):
			house_backdrop.queue_free()
		house_backdrop = null
		for c in _void_hidden:
			if is_instance_valid(c):
				(c as Node3D).visible = true
		_void_hidden.clear()
		if env and not _void_env.is_empty():
			env.background_mode = _void_env.bg
			env.ambient_light_energy = _void_env.amb
			env.fog_enabled = _void_env.fog
	for l in lights:
		(l as DirectionalLight3D).visible = not on

# The house goes dark: its lamps, the window light and the ambient glow fade to black.
func fade_house_dark(duration: float) -> void:
	var env: Environment = null
	for n in get_parent().get_children():
		if n is WorldEnvironment:
			env = (n as WorldEnvironment).environment
	var tw := create_tween().set_parallel(true)
	_collect_lights(interior, tw, duration)
	if env:
		tw.tween_property(env, "ambient_light_energy", 0.0, duration)
	await tw.finished

func _collect_lights(n: Node, tw: Tween, duration: float) -> void:
	if n is Light3D:
		tw.tween_property(n, "light_energy", 0.0, duration).set_trans(Tween.TRANS_SINE)
	for c in n.get_children():
		_collect_lights(c, tw, duration)

# Windows on the back wall throw slanted light into the dark house: every shaft falls the same way (right and down).
func _window_shafts() -> void:
	_shaft(win_x, 2.75, 0.85, 0.75, Color(1.0, 0.3, 0.22), 0.6, false)
	_shaft(-13.7, 2.8, 0.6, 0.6, Color(0.7, 0.8, 1.0), 0.55, true)
	_shaft(-8.5, F3 + 2.2, 0.5, 0.5, Color(0.6, 0.75, 1.0), 0.5, false)

func _shaft(cx: float, cy: float, hw: float, hh: float, col: Color, alpha: float, pane: bool) -> void:
	var dir := Vector2(0.8, -1.0)
	var floor_y := (F3 if cy > F3 else (F2 if cy > F2 else 0.0)) + 0.05
	var t := (cy - hh - floor_y) / 1.0
	var d := dir * t
	if pane:
		_box(Vector3(cx, cy, -1.5), Vector3(hw * 2.0 + 0.3, hh * 2.0 + 0.3, 0.05), Color(0.95, 0.92, 0.85))
		_box(Vector3(cx, cy, -1.46), Vector3(hw * 2.0, hh * 2.0, 0.06), col, col, 1.4)
	# beam: hull of the window rectangle and the rectangle pushed along `d`, fading with distance
	var pts: Array = [Vector2(cx - hw, cy + hh), Vector2(cx + hw, cy + hh), Vector2(cx + hw, cy + hh) + d, Vector2(cx + hw, cy - hh) + d, Vector2(cx - hw, cy - hh) + d, Vector2(cx - hw, cy - hh)]
	var near := [true, true, false, false, false, true]
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in pts.size():
		verts.append(Vector3(pts[i].x, pts[i].y, -1.3))
		cols.append(Color(col.r, col.g, col.b, alpha if near[i] else 0.0))
	var idx := PackedInt32Array()
	for i in range(1, pts.size() - 1):
		idx.append_array([0, i, i + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# and the real light, so the floor and furniture catch a patch of it
	var sp := SpotLight3D.new()
	sp.transform = Transform3D(Basis.looking_at(Vector3(dir.x, dir.y, 0.55).normalized(), Vector3.UP), Vector3(cx, cy, -1.3))
	sp.light_color = col
	sp.light_energy = 2.2
	sp.spot_range = 8.0
	sp.spot_angle = 38.0
	add_child(sp)

func _disable_colliders(n: Node) -> void:
	if n is CollisionShape3D:
		(n as CollisionShape3D).set_deferred("disabled", true)
	for c in n.get_children():
		_disable_colliders(c)

func _fence_piece(kind: String, x: float, z := -0.7) -> void:
	_prop(kind, Vector3(x, 0, z), 1.0)
	if kind == "fence_wire":
		# low concrete plinth under the wire mesh, like the fences along real streets
		var pl := _box(Vector3(x, 0.2, z + 0.1), Vector3(2.0, 0.4, 0.2), Color(0.62, 0.6, 0.57))
		pl.set_pattern(Color(0.64, 0.62, 0.58), Color(0.56, 0.54, 0.5), 1, 0.5, false)

# Pavement, kerb, asphalt, telegraph poles with wires: the family-house streets look like a real Czech village street.
func _street_dressing() -> void:
	var poles: Array = []
	for seg in [[MIN_X - 45.0, ES_START + ES_LEN], [ES_START + ES_LEN, SQ_X0 + 4.0]]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		var len := x1 - x0
		var cx := (x0 + x1) / 2.0
		var pave := _box(Vector3(cx, 0.012, 0.55), Vector3(len, 0.03, 2.0), Color(0.7, 0.69, 0.66))
		pave.set_pattern(Color(0.80, 0.78, 0.74), Color(0.70, 0.68, 0.66), 9, 1.2, true)
		_box(Vector3(cx, 0.075, 1.64), Vector3(len, 0.15, 0.22), Color(0.74, 0.72, 0.68))
		_box(Vector3(cx, 0.0, (ROAD_Z0 + FACE_Z + 0.07) / 2.0), Vector3(len, 0.008, FACE_Z + 0.07 - ROAD_Z0), Color(0.3, 0.29, 0.33))
		var mx := x0 + 20.0
		while mx < x1:
			_prop("manhole", Vector3(mx, 0.012, 3.3), 1.0, false, false)
			mx += 38.0
		var px := ceilf(x0 / 34.0) * 34.0 + 6.0
		while px < x1 - 2.0:
			poles.append(px)
			px += 34.0
		poles.append("|")
	var run: Array = []
	for e in poles:
		if e is String:
			_wire_run(run)
			run = []
		else:
			run.append(e)

func _wire_run(xs: Array) -> void:
	for x in xs:
		_cyl(Vector3(x, 3.9, -0.3), 0.1, 7.8, Color(0.62, 0.6, 0.57), false)
		_box(Vector3(x, 7.45, -0.3), Vector3(0.12, 0.12, 1.7), Color(0.4, 0.34, 0.3))
		for dz in [-0.7, 0.0, 0.7]:
			_box(Vector3(x, 7.62, -0.3 + dz), Vector3(0.1, 0.16, 0.1), Color(0.85, 0.88, 0.9))
	if xs.size() < 2:
		return
	var wire_mat := StandardMaterial3D.new()
	wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wire_mat.albedo_color = Color(0.16, 0.12, 0.16)
	wire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	# One ribbon surface per street, with the original twelve sag segments.
	for i in xs.size() - 1:
		for dz in [-0.7, 0.0, 0.7]:
			var start := vertices.size()
			for k in 13:
				var t := k / 12.0
				var center := Vector3(lerpf(xs[i], xs[i + 1], t), 7.7 - 0.55 * sin(t * PI), -0.3 + dz)
				var tangent := Vector2(float(xs[i + 1]) - float(xs[i]), -0.55 * PI * cos(t * PI)).normalized()
				var side := Vector3(-tangent.y, tangent.x, 0.0) * 0.015
				vertices.append(center - side)
				vertices.append(center + side)
				if k < 12:
					var v := start + k * 2
					indices.append_array(PackedInt32Array([v, v + 2, v + 1, v + 1, v + 2, v + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, wire_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _layout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	# 0) Kája's own house in the same row (hidden until he leaves the cutaway), with a fenced garden to its left
	_house("house_c", KAJA_HOUSE_X)
	if not interactables.is_empty() and interactables.back().id == "home":
		remove_interactable_at(interactables.back())
	var fx := -16.4
	while fx < KAJA_HOUSE_X - 3.2:
		_fence_piece("hedge" if int(fx) % 6 == 0 else "fence_wire", fx)
		fx += 2.0
	var joint := _prop("fence_wire", Vector3(-18.2, 0, -0.7), 1.0)      # closes the hole to the west-edge fence (that one ends at -18.94)
	joint.scale.x = 0.71
	var pl := _box(Vector3(-18.2, 0.2, -0.6), Vector3(1.5, 0.4, 0.2), Color(0.62, 0.6, 0.57))
	pl.set_pattern(Color(0.64, 0.62, 0.58), Color(0.56, 0.54, 0.5), 1, 0.5, false)
	# the next-door house in the row (the street had a hole here); the garden gap is still generated and dropped, so the random sequence
	# of the rest of the village (houses, labels, doors) stays the same as in scenes/scenery.tscn
	var c0 := get_child_count()
	_garden_gap(-14.0, rng)
	for c in get_children().slice(c0):
		c.free()
	_scenery = _scenery.filter(func(e): return is_instance_valid(e.node))
	_prop("house_a", Vector3(-13.4, 0, -1.5 - setback), 1.0, true, false)
	_prop("fruit_tree", Vector3(-8.3, 0, -3.6), 1.0, false)
	_prop("flowerbed", Vector3(-8.3, 0, -2.2), 1.0, false, false)
	_west_edge(rng)
	# 1) a long row of family houses
	_row_family(6.0, BLOCK * BLOCKS, rng)
	_side_street_end(rng)
	# 2) three prefab estates with a lawn, playground and car park each, the supermarket and the cinema among them
	_estates(rng)
	# 3) the village green: post office, war memorial, benches, phone booth, cottages, a chapel
	_building_row([["posta", 693, ""]], rng)
	_solid(Vector3(725, 0.45, -2.5), Vector3(1.6, 0.9, 1.6))      # the steps of the war memorial (scripts/village_green.gd; the well that stood here is gone)
	VillageGreen.build(self)
	_house("kaple", 757)
	_prop("phonebooth", Vector3(703, 0, -0.5))
	_prop("antenna", Vector3(711, 0, -3.0))
	_barricade("sandbags", 709, [["villager_cap", true], ["villager_scarf", true]])
	_barricade("hay", 717, [["villager_scarf", true]])
	_barricade("sandbags", 731, [["villager_cap", true]])
	_barricade("panels", 740, [["villager_old", false], ["villager_cap", true]])
	_barricade("sandbags", 749, [["villager_scarf", true], ["villager_cap", true]])
	_parked_car("car_pink", 701)
	_prop("tractor", Vector3(745, 0, VillageGreen.TRACTOR_Z))      # parked on the road, not on the pavement: scenery, no collider
	_crate(713)
	_crate(735, 0.6)
	_crate(753.5)
	# 4) Tuzex, the fire station, the transformer
	_building_row([["shop_a", 779, "TUZEX"], ["hasicarna", 795, ""], ["trafo", 807, ""]], rng)
	# 5) second prefab estate with scaffolding ("akce Z")
	_building_row([["panelak_t5", 821, ""], ["panelak_t6", 835, ""]], rng)
	_scaffolds(SCAFFOLD_X)
	_prop("hriste", Vector3(851, 0, -1.0))
	# 6) family houses again, then the gate
	_row_family(863, 4, rng)
	var sq0 := get_child_count()
	Square.build(self)
	_keep_square_from_code(sq0)
	_build_keepouts()
	var ax := _free_near(73.0, 1.0, 8.0)
	_prop("antenna", Vector3(73.0 if is_nan(ax) else ax, 0, -3.0))
	var px := _free_near(80.4, 1.0, 8.0)
	_prop("phonebooth", Vector3(80.4 if is_nan(px) else px, 0, -0.5))
	furniture.append(["phonebooth", 80.4 if is_nan(px) else px])
	_parked_car("car_teal", 52.0)

# C1 (Rich: "na začátku je nalevo jakoby prázdno a jde vidět, že je to start mapy"): the strip behind the first gardens, between the
# street and the prefab blocks on the horizon, was a bare grey plain. A second row of the village: cottages turned a little, a chapel
# with lime trees, a barn with hay, a well and fruit trees, so the start looks like the middle of a village, not the edge of the map.
# A background model that the scenery scene does not replace (_prop's are dropped when scenes/scenery.tscn loads).
func _bg_prop(model: String, pos: Vector3, scale_f := 1.0, outline := true, shadow := true) -> Node3D:
	var m := Art.model(_variant(model, pos), outline)
	if m == null:
		return null
	if not shadow:
		_no_shadow(m)
	m.position = pos
	m.scale = Vector3.ONE * scale_f
	add_child(m)
	return m

func _west_backyards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	var x := -78.0
	var i := 0
	while x < 22.0:
		var hz := -21.0 - rng.randf_range(0.0, 4.0)
		var h := _bg_prop(FAMILY[(i * 7 + 3) % FAMILY.size()], Vector3(x, 0, hz), rng.randf_range(0.85, 0.95), true, false)
		if h:
			h.rotation_degrees.y = rng.randf_range(-12.0, 12.0)
		# a fruit tree or two and a hedge in the garden in front of it
		_bg_prop("fruit_tree", Vector3(x + rng.randf_range(-4.0, 4.0), 0, hz + rng.randf_range(5.0, 7.0)), rng.randf_range(0.8, 1.05), false, false)
		if i % 2 == 0:
			_bg_prop("hedge2", Vector3(x + rng.randf_range(-2.0, 2.0), 0, hz + 7.5), 1.0, false, false)
		_bg_prop(["oak", "pine", "oak2", "pine2"][i % 4], Vector3(x + rng.randf_range(5.0, 7.0), 0, hz - rng.randf_range(3.0, 7.0)), rng.randf_range(1.1, 1.5), false, false)
		x += rng.randf_range(13.0, 17.0)
		i += 1
	# the gaps between the front cottages are what the camera looks through: a tree and a cottage right in each of them
	var gi := 0
	for gx in [-47.0, -33.0, -20.0, -6.5, 7.0]:
		_bg_prop(["oak2", "fruit_tree", "pine", "oak", "fruit_tree"][gi], Vector3(gx + rng.randf_range(-1.5, 1.5), 0, -13.5 - rng.randf_range(0.0, 2.0)), rng.randf_range(1.0, 1.3), false, false)
		var gh := _bg_prop(FAMILY[(gi * 3 + 5) % FAMILY.size()], Vector3(gx + rng.randf_range(-2.0, 2.0), 0, -28.0), 0.85, true, false)
		if gh:
			gh.rotation_degrees.y = rng.randf_range(-10.0, 10.0)
		_bg_prop("hedge2", Vector3(gx - 3.0, 0, -18.5), 1.0, false, false)
		_bg_prop("hedge2", Vector3(gx + 3.0, 0, -18.5), 1.0, false, false)
		gi += 1
	# the chapel among lime trees, a little apart, and a barn with hay behind the last cottages
	var kap := _bg_prop("kaple", Vector3(-46.0, 0, -31.0), 1.0, true, false)
	if kap:
		kap.rotation_degrees.y = 8.0
	for lx in [-50.5, -41.5]:
		_bg_prop("oak3", Vector3(lx, 0, -32.5), 1.3, false, false)
	_bg_prop("kravin", Vector3(-12.0, 0, -38.0), 0.8, true, false)
	for hx in [-18.0, -15.5, -6.0]:
		_bg_prop("hay", Vector3(hx, 0, -31.0 + rng.randf_range(-1.0, 1.0)), 1.0, false, false)
	_bg_prop("well", Vector3(-30.0, 0, -15.5), 1.0, false, false)
	var stork := _bg_prop("stork_nest", Vector3(-6.0, 0, -21.0), 1.0, true, false)      # tools/make_stork.py: seen over the roofs from the first street
	if stork:
		stork.rotation_degrees.y = 200.0
	_bg_prop("tractor", Vector3(4.0, 0, -32.0), 0.9, false, false)

# Beyond the west wall of the level (the hero never gets there) the street goes on with a few houses, fences and trees, so the first screen is not an empty plain.
func _west_edge(rng: RandomNumberGenerator) -> void:
	var xs := [-26.0, -40.0, -54.0]
	for i in xs.size():
		var hx: float = xs[i]
		_prop(FAMILY[(i * 3 + 2) % FAMILY.size()], Vector3(hx, 0, -1.5), 1.0, true, false)
		var fx := hx - 6.0
		while fx < hx + 7.0:
			_fence_piece("hedge" if int(fx) % 6 == 0 else "fence_wire", fx)
			fx += 2.0
		_prop("flowerbed", Vector3(hx + 2.1, 0, -2.4), 1.0, false, false)
		_prop("oak" if i % 2 == 0 else "fruit_tree", Vector3(hx + rng.randf_range(-6.5, -4.5), 0, -4.0), rng.randf_range(0.9, 1.2), false, false)
		_prop("pine", Vector3(hx + rng.randf_range(4.5, 6.5), 0, -5.5), rng.randf_range(1.3, 1.8), false, false)
	for gx in [-32.0, -46.0]:
		_garden_gap(gx, rng)

# The side street after the last house of the suburb (the rows only make the gaps between two houses): blocked at its mouth like the others.
func _side_street_end(rng: RandomNumberGenerator) -> void:
	var gx := 6.0 + 13.8 * (BLOCK * BLOCKS - 1) + 6.9
	_side_street(gx, rng)

func _row_family(x0: float, count: int, _rng: RandomNumberGenerator, spacing := 13.8) -> void:
	# every house, its windows, woods and gap decoration are seeded by their own position: changing one part never reshuffles the others
	var prev := ""
	for i in count:
		var hx := x0 + i * spacing
		var hr := RandomNumberGenerator.new()
		hr.seed = 7000 + int(hx * 131.0)
		var model: String = FAMILY[hr.randi() % FAMILY.size()]
		while model == prev:
			model = FAMILY[hr.randi() % FAMILY.size()]
		prev = model
		var lr := RandomNumberGenerator.new()
		lr.seed = int(hx * 31.0) + 17
		_house(model, hx)
		_window_slots(hx, model, lr)
		if (i / 3) % 2 == 0 or hx < 130.0:
			_forest(hx - spacing / 2.0, hx + spacing / 2.0, lr)
		if i < count - 1:
			var gap := hx + spacing / 2.0
			if not _is_side_gap(gap):             # the mouth of a side street stays open
				var info: Array = HOUSE_INFO.get(model, [6.0, 2.1])
				var mir: bool = _houses.back()[3]
				var gate_x: float = hx + info[1] * (-1.0 if mir else 1.0)
				_gap_decor(gap, lr, gate_x)
				_garden_gap(gap, lr)

# A stretch of woods behind the houses (the rest of the street keeps the estate skyline).
func _forest(xa: float, xb: float, rng: RandomNumberGenerator) -> void:
	# only directly behind the house: the gaps between houses show the back gardens and the next rows
	var c := (xa + xb) / 2.0
	for k in 5:      # was 15: every crown is thousands of triangles now
		var m := "pine" if rng.randf() < 0.6 else "oak"
		_prop(m, Vector3(rng.randf_range(c - 3.3, c + 3.3), 0, rng.randf_range(-11.0, -5.2) - setback), rng.randf_range(1.5, 2.6), false)

# Gap between two family houses: living hedge, a flower bed, fruit trees, sometimes a shed.
func _garden_gap(gx: float, rng: RandomNumberGenerator) -> void:
	# the gap between two houses (about 6 m): lawn, two tall trees with conifers behind, a hedge section and a fruit tree, flower bed in front
	var zb := -0.7 - setback
	var hx := gx - 2.0
	while hx <= gx + 2.1:
		_prop("hedge", Vector3(hx, 0, zb + 0.3), 1.0)
		hx += 2.0
	_prop("oak", Vector3(gx - 2.4 + rng.randf_range(-0.4, 0.4), 0, zb - 1.2), rng.randf_range(1.1, 1.45), false)
	_prop("pine", Vector3(gx + 2.3 + rng.randf_range(-0.4, 0.4), 0, zb - 1.6), rng.randf_range(0.95, 1.25), false)
	if rng.randf() < 0.6:
		_prop("fruit_tree", Vector3(gx + rng.randf_range(-1.0, 1.0), 0, zb - 0.4), rng.randf_range(0.9, 1.1), false)
	_prop("flowerbed", Vector3(gx + rng.randf_range(-0.8, 0.8), 0, zb + 1.0), 1.0, false, false)
	if rng.randf() < 0.4:
		var sx := gx + rng.randf_range(-1.2, 1.2)
		_box(Vector3(sx, 0.9, -3.4), Vector3(1.7, 1.8, 1.3), Color(0.55, 0.4, 0.26), Color.BLACK, 0.0, true)
		var roof := _box(Vector3(sx, 1.95, -3.4), Vector3(2.0, 0.14, 1.6), Color(0.3, 0.25, 0.3))
		roof.rotation_degrees.z = 4.0

func _building_row(list: Array, rng: RandomNumberGenerator) -> void:
	for i in list.size():
		var e: Array = list[i]
		var lr := RandomNumberGenerator.new()
		lr.seed = int(float(e[1]) * 31.0) + 29
		_house(e[0], e[1], e[2])
		_window_slots(e[1], e[0], lr)
		if i < list.size() - 1:
			_gap_decor((e[1] + list[i + 1][1]) / 2.0, lr)

# Window slots of a building as [x offset, sill height]; family houses have a row of windows per floor.
func _slots(model: String) -> Array:
	var out := []
	if FLOORS.has(model):
		var kostka := model.begins_with("house_kostka")
		for f in FLOORS[model]:
			var xs: Array = [-1.9, 0.0] if (f == 0 or kostka) else [-1.9, 0.0, 1.9]
			for wx in xs:
				out.append([wx, 1.04 + f * (2.7 if kostka else 3.0)])
	else:
		for wx in WINDOW_SLOTS.get(model, [-1.9, 0.0]):
			out.append([wx, 1.04])
	return out

const TALL_BLOCKS := {"panelak_t5": 5, "panelak_t6": 6, "panelak_t7": 7}    # floors
const MAX_BLOCK_NEIGHBOURS := 6

func _window_slots(hx: float, model: String, rng: RandomNumberGenerator) -> void:
	var slots := _slots(model)
	var sgn := -1.0 if _mirrored.has(hx) else 1.0
	if FAMILY.has(model):
		# villa district: one or two neighbours per house in total (balcony included), at random windows
		var target := 1 + rng.randi() % MAX_NEIGHBOURS
		var n: int = maxi(0, target - int(_npc_count.get(hx, 0)))
		var idx := range(slots.size())
		idx.shuffle()
		for k in mini(n, idx.size()):
			var sl: Array = slots[idx[k]]
			var vm: String = VILLAGERS[rng.randi() % VILLAGERS.size()]
			_window_npc(hx, sl[0] * sgn, vm, vm != "villager_old", 1 if rng.randf() < 0.5 else -1, sl[1])
		_npc_count[hx] = int(_npc_count.get(hx, 0)) + mini(n, idx.size())
		return
	if TALL_BLOCKS.has(model):
		# a tall block: at most MAX_BLOCK_NEIGHBOURS neighbours at random windows on random floors, not all on the ground floor
		var all: Array = []
		for f in int(TALL_BLOCKS[model]):
			for wx in [-5.0, -3.0, -1.0, 1.0] + ([3.0] if f == 0 else []):
				all.append([wx, 1.04 + f * 3.0])
		all.shuffle()
		var want := 3 + rng.randi() % (MAX_BLOCK_NEIGHBOURS - 2)
		for k in mini(want, all.size()):
			var sl2: Array = all[k]
			var vm3: String = VILLAGERS[rng.randi() % VILLAGERS.size()]
			_window_npc(hx, sl2[0], vm3, vm3 != "villager_old", 1 if rng.randf() < 0.5 else -1, sl2[1])
		return
	for sl in slots:
		if rng.randf() < 0.55:
			var vm2: String = VILLAGERS[rng.randi() % VILLAGERS.size()]
			_window_npc(hx, sl[0], vm2, vm2 != "villager_old", 1 if rng.randf() < 0.5 else -1, sl[1])

# What fills the gap between two buildings: a barricade, a parked car, crates, a barrel.
func _gap_decor(gx: float, rng: RandomNumberGenerator, barricade_x := NAN) -> void:
	var bx := gx if is_nan(barricade_x) else barricade_x      # in the villa streets the neighbours build in front of their own gate
	var groups := [[["villager_cap", true]], [["villager_scarf", true]], [["villager_m3", true]], [["villager_f2", true]], [["villager_f3", true], ["villager_m3", true]], [["villager_old", false], ["villager_cap", true]], [["villager_scarf", true], ["villager_cap", true]], [["villager_f2", true], ["villager_old", false]]]
	var kinds := ["sandbags", "panels", "hay"]
	match rng.randi() % 10:
		0, 1, 2, 3, 4:
			_barricade(kinds[rng.randi() % 3], bx, groups[rng.randi() % groups.size()])
		5, 6:
			var car: String = CARS[rng.randi() % CARS.size()]
			_parked_car(car, gx)
			_crate(gx + 3.0, 0.6)
		7:
			_p2(_prop("barrel", Vector3(gx, 0, 0)))
			_p2(_solid(Vector3(gx, 0.45, 0), Vector3(0.7, 0.9, 0.7)))
			_crate(gx + 1.6)
		8:
			_barricade(kinds[rng.randi() % 3], bx, groups[rng.randi() % groups.size()])
			_crate(gx + 2.4, 0.6)
		_:
			_crate(gx)

# Scaffolding walkway beside the second estate.
const SCAFFOLD_X := 803.0      # the Akce Z scaffold on the second estate: decks o..o+4, o+6..o+10, o+12..o+26, o+28..o+32, o+34..o+38

func _scaffolds(o: float) -> void:
	_platform(o, o + 4, 1.1)
	_platform(o + 6, o + 10, 2.2)
	_platform(o + 12, o + 26, 3.3, [["villager_cap", true], ["villager_scarf", true]])
	_platform(o + 28, o + 32, 2.2)
	_platform(o + 34, o + 38, 1.1)
	Scaffold.build(self, [[o, o + 4, 1.1], [o + 6, o + 10, 2.2], [o + 12, o + 26, 3.3], [o + 28, o + 32, 2.2], [o + 34, o + 38, 1.1]])

# Free windows get a glowing CRT set on the sill: cassette-punk dressing.
func _dress_windows() -> void:
	return   # no more TV sets in the windows: the panes themselves flicker with the emergency broadcast (tvwindow.gdshader)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for h in _houses:
		for sl in _slots(h[0]):
			if _used_windows.has("%.1f|%.1f|%.1f" % [h[1], sl[0], sl[1]]) or rng.randf() < 0.35:
				continue
			_prop("crt", Vector3(h[1] + sl[0], sl[1], -1.25), 1.15)

func _backdrop() -> void:
	_far_layers()
	_skyline()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var x := -40.0
	while x < MAX_X + 80.0:
		var h := _prop("hill", Vector3(x, -1.0, -52.0 - rng.randf() * 16.0), rng.randf_range(1.0, 1.9), false)
		if h:
			h.scale = Vector3(rng.randf_range(1.2, 2.0), rng.randf_range(0.8, 1.6), 2.0)
		x += rng.randf_range(32.0, 48.0)
	x = -14.0
	while x < MAX_X + 10.0:
		var m := "pine" if rng.randf() < 0.55 else "oak"
		if not _in_villa_gap(x) and not (x > SQ_X0 - 6.0 and x < SQ_X1 + 6.0):      # the square stays clear
			_prop(m, Vector3(x + rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-6.5, -4.6) - setback), rng.randf_range(0.8, 1.45))
		x += rng.randf_range(8.0, 15.0)      # fewer background trees: each Codex crown is thousands of triangles
	# (the big mother ships were removed from the skyline: the small saucers and beams of Ambient stay)
	_estate_grove()

# The panelák grove of part 2 pushed far behind the family houses: real slabs and a lawn instead of flat cut-out layers. It lives in its own node, so the scenery swap keeps it.
func _estate_grove() -> void:
	var holder := Node3D.new()
	holder.name = "EstateGrove"
	add_child(holder)
	EstateBackdrop.build(Part2Kit.new(holder), MIN_X, END_X, -36.0, 20.0, 20.0)

func _process(delta: float) -> void:
	_clock += delta
	var pl := Game.player as Player
	if pl:
		for m in _cover_marks:
			var near: bool = absf(pl.global_position.x - m.mid) < m.half + 2.2 and not pl.in_cover and not pl.dashing and Game.state == Game.State.PLAY
			(m.node as Label3D).visible = near
			if near:
				(m.node as Label3D).position.y = 1.85 + sin(_clock * 4.0) * 0.06
	for f in _flicker:
		var k := 1.0 + 0.08 * sin(_clock * 3.0 + f.ph)
		if f.bad and sin(_clock * 23.0 + f.ph) * sin(_clock * 7.3 + f.ph * 2.0) > 0.55:
			k = 0.15
		(f.l as OmniLight3D).light_energy = f.base * k
	_update_street_actors(delta)
	for i in ships.size():
		ships[i].position.x += delta * (0.5 + i * 0.15)
		ships[i].rotation.y = sin(_clock * 0.3 + i) * 0.05
	if siren_light and Game.state != Game.State.INTRO:
		siren_light.light_energy = lerpf(siren_light.light_energy, 0.4, delta)
	_update_prompts()
	if gun_node and gun_node.visible:
		gun_node.position.y = gun_pos.y + sin(_clock * 2.5) * 0.06


# ------------------------------------------------------------------ interactions ([E] prompts)

func add_interactable(id: String, x: float, y: float, half := 0.9, text := "") -> void:
	var l := _label("[E]" if text == "" else "[E] " + text, Vector3(x, y + 2.3, 0.9), 64 if text == "" else 48, 0.006 if text == "" else 0.0055, Color(1.0, 0.9, 0.45), Color(0.2, 0.1, 0.0))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.visible = false
	l.no_depth_test = true
	interactables.append({"id": id, "x": x, "y": y, "half": half, "label": l})

func remove_interactable_at(it: Dictionary) -> void:
	var i := interactables.find(it)
	if i >= 0:
		(it.label as Label3D).queue_free()
		interactables.remove_at(i)

func remove_interactable(id: String) -> void:
	for i in range(interactables.size() - 1, -1, -1):
		if interactables[i].id == id:
			(interactables[i].label as Label3D).queue_free()
			interactables.remove_at(i)

func clear_interactables(keep: Array = []) -> void:
	for i in range(interactables.size() - 1, -1, -1):
		if not interactables[i].id in keep:
			(interactables[i].label as Label3D).queue_free()
			interactables.remove_at(i)

# The closest interactable in reach of the hero (same floor), or {}.
func nearest_interactable() -> Dictionary:
	var pl := Game.player as Player
	if pl == null or pl.locked or pl.dead:
		return {}
	var best := {}
	var bd := 1e9
	var in_mall := pl.has_meta("hud_x")      # inside the department store (MallMission, a stage off the map): only its own prompts count
	for it in interactables:
		if in_mall and not String(it.id).begins_with("mall_"):
			continue
		if absf(pl.global_position.y - it.y) > 2.0:
			continue
		var d: float = absf(pl.global_position.x - it.x)
		if it.has("z") and pl.arena and absf(pl.global_position.z - it.z) > 2.6:      # prompts inside a side street also need the right depth
			continue
		if d <= it.half and d < bd:
			bd = d
			best = it
	return best

func _update_prompts() -> void:
	var near := nearest_interactable()
	for it in interactables:
		var on: bool = not near.is_empty() and it.id == near.id
		var pl3 := it.label as Label3D
		pl3.visible = on
		if on:
			style_prompt(pl3)
			pl3.position.y = it.y + 2.3 + sin(_clock * 4.0) * 0.06
			pl3.scale = Vector3.ONE * (1.0 + sin(_clock * 5.0) * 0.04)

# One look for every "[E] ..." prompt in the game (story scenes used to shrink them): big, bright, thick dark outline.
static func style_prompt(l: Label3D) -> void:
	l.font_size = 72
	l.pixel_size = 0.0062
	l.modulate = Color(1.0, 0.93, 0.35)
	l.outline_modulate = Color(0.05, 0.02, 0.0)
	l.outline_size = 28
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9

# ------------------------------------------------------------------ house: colliders, door, attic

func _house_colliders() -> void:
	# the upper floors are real: walkable slabs and an outer wall on the street side
	_solid(Vector3(-8.65, F2 - 0.2, 0), Vector3(18.1, 0.4, 3.0))
	_solid(Vector3(-8.65, F3 - 0.2, 0), Vector3(18.1, 0.4, 3.0))
	_solid(Vector3(0.6, 8.8, 0), Vector3(0.6, 9.0, 4.0))

func _door() -> void:
	# front door: a leaf hinged on the back post; closed it is edge-on to the camera, open it swings out into the street
	door_pivot = Node3D.new()
	door_pivot.position = Vector3(-0.1, 0.0, -0.55)
	add_child(door_pivot)
	var leaf := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 2.5, 1.1)
	leaf.mesh = bm
	leaf.material_override = Art.toon(Color(0.42, 0.26, 0.16), Color.BLACK, 0.0, true)
	leaf.position = Vector3(0, 1.25, 0.55)
	door_pivot.add_child(leaf)
	var handle := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.5, 0.08, 0.08)
	handle.mesh = hm
	handle.material_override = Art.shiny(Color(0.8, 0.7, 0.3), 0.9, 0.3)
	handle.position = Vector3(0, 1.2, 0.94)
	door_pivot.add_child(handle)
	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.16, 1.0, 0.7)
	panel.mesh = pm
	panel.material_override = Art.toon(Color(0.52, 0.34, 0.22), Color.BLACK, 0.0, false)
	panel.position = Vector3(0, 1.55, 0.55)
	door_pivot.add_child(panel)

func _milan() -> void:
	milan = Npc.new()
	milan.setup("milan", false, "stand", -1)
	milan.position = Vector3(4.4, 0, 0.2)
	add_child(milan)
	Game.npcs_total -= 1      # Milan is part of the story, not of the citizens' count
	Game.npcs_alive -= 1

func _attic() -> void:
	var x0 := -17.7
	var x1 := 0.4
	var cx := (x0 + x1) / 2.0
	var w := x1 - x0
	var h := CEIL3 - F3
	var wood := Color(0.5, 0.36, 0.22)
	# floorboards, back wall of planks, side walls
	_pat(Vector3((x0 - 7.6) / 2.0, F3 + 0.02, 1.0), Vector3(-7.6 - x0, 0.05, 5.2), Color(0.5, 0.36, 0.24), Color(0.38, 0.27, 0.18), 2, 0.5, true)
	_pat(Vector3(-6.3, F3 + 0.02, 1.6), Vector3(2.6, 0.05, 4.0), Color(0.5, 0.36, 0.24), Color(0.38, 0.27, 0.18), 2, 0.5, true)      # floor in front of the loft hatch
	_pat(Vector3((-5.0 + x1) / 2.0, F3 + 0.02, 1.0), Vector3(x1 + 5.0, 0.05, 5.2), Color(0.5, 0.36, 0.24), Color(0.38, 0.27, 0.18), 2, 0.5, true)
	_pat(Vector3(cx, F3 + h / 2.0, -1.65), Vector3(w, h, 0.2), Color(0.45, 0.32, 0.22), Color(0.36, 0.25, 0.17), 0, 0.28)
	_box(Vector3(MIN_X - 0.1, F3 + h / 2.0, 0.4), Vector3(0.3, h, 4.4), Color(0.4, 0.28, 0.2))
	_box(Vector3(-0.1, F3 + h / 2.0, 0.3), Vector3(0.5, h, 4.4), Color(0.7, 0.58, 0.48))
	# rafters and a ridge beam
	for bx in [-17.2, -12.0, -7.0, -2.0, 0.0]:
		_box(Vector3(bx, F3 + h / 2.0, -1.3), Vector3(0.22, h, 0.3), wood, Color.BLACK, 0.0, true)
	_box(Vector3(cx, CEIL3 - 0.2, -1.1), Vector3(w, 0.3, 0.3), wood, Color.BLACK, 0.0, true)
	for bx in [-14.5, -9.5, -4.5]:
		var strut := _box(Vector3(bx, CEIL3 - 0.9, -1.1), Vector3(0.14, 1.5, 0.14), wood)
		strut.rotation_degrees.z = 0.0
	# a small round gable window with moonlight
	var moon := _box(Vector3(-8.5, F3 + 2.2, -1.5), Vector3(1.0, 1.0, 0.06), Color(0.55, 0.65, 0.85), Color(0.55, 0.7, 1.0), 1.5)
	_box(Vector3(-8.5, F3 + 2.2, -1.46), Vector3(1.15, 0.06, 0.06), Color(0.9, 0.86, 0.8))
	_box(Vector3(-8.5, F3 + 2.2, -1.46), Vector3(0.06, 1.15, 0.06), Color(0.9, 0.86, 0.8))
	var ml := OmniLight3D.new()
	ml.position = Vector3(-8.5, F3 + 2.2, 0.6)
	ml.light_color = Color(0.55, 0.7, 1.0)
	ml.light_energy = 0.9
	ml.omni_range = 7.0
	add_child(ml)
	_pendant(Vector3(-12.0, CEIL3 - 1.4, -0.2), Color(1.0, 0.85, 0.55), 0.9, 8.0)
	_pendant(Vector3(-4.0, CEIL3 - 1.4, -0.2), Color(1.0, 0.85, 0.55), 0.6, 6.0)
	# --- the flintlock is not in a crate: grandad wrapped it in an old army blanket and tied it up with string, and it leans against the rafters
	var tx := -13.0
	trunk_lid = Node3D.new()      # (the bundle; the name is kept for the places that list the nodes the story moves)
	trunk_lid.position = Vector3(tx, F3 + 0.05, -0.85)
	trunk_lid.rotation_degrees.z = -7.0
	add_child(trunk_lid)
	var blanket := Art.toon(Color(0.36, 0.4, 0.3), Color.BLACK, 0.0, true)
	var wrap := CapsuleMesh.new()
	wrap.radius = 0.13
	wrap.height = 1.45
	var wrap_mi := MeshInstance3D.new()
	wrap_mi.mesh = wrap
	wrap_mi.material_override = blanket
	wrap_mi.position = Vector3(0, 0.75, 0)
	trunk_lid.add_child(wrap_mi)
	for by in [0.35, 0.8, 1.2]:
		var band := CylinderMesh.new()
		band.top_radius = 0.142
		band.bottom_radius = 0.142
		band.height = 0.035
		var band_mi := MeshInstance3D.new()
		band_mi.mesh = band
		band_mi.material_override = Art.toon(Color(0.62, 0.5, 0.32), Color.BLACK, 0.0, false)
		band_mi.position = Vector3(0, by, 0)
		trunk_lid.add_child(band_mi)
	var stock := _box(Vector3(0, 0, 0), Vector3(0.1, 0.22, 0.06), Color(0.4, 0.25, 0.14))      # the butt peeks out at the bottom
	remove_child(stock)
	stock.position = Vector3(0.01, 0.05, 0.02)
	trunk_lid.add_child(stock)
	# --- decoys: skis, a tailor's dummy, a bicycle, a rolled-up carpet, cardboard boxes
	for k in 2:
		var ski := _box(Vector3(-16.6 + k * 0.18, F3 + 1.0, -1.0), Vector3(0.08, 2.0, 0.04), Color(0.8, 0.5, 0.2))
		ski.rotation_degrees.z = -7.0 + k * 3.0
	_cyl(Vector3(-10.3, F3 + 0.55, -0.6), 0.02, 1.1, Color(0.3, 0.3, 0.34), false)
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.2
	tm.bottom_radius = 0.28
	tm.height = 0.8
	torso.mesh = tm
	torso.material_override = Art.toon(Color(0.82, 0.76, 0.6), Color.BLACK, 0.0, true)
	torso.position = Vector3(-10.3, F3 + 1.5, -0.6)
	add_child(torso)
	_box(Vector3(-10.3, F3 + 2.05, -0.6), Vector3(0.1, 0.3, 0.1), Color(0.82, 0.76, 0.6))
	for wx in [-9.0, -8.1]:
		var wheel := MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.38
		wm.bottom_radius = 0.38
		wm.height = 0.05
		wheel.mesh = wm
		wheel.material_override = Art.toon(Color(0.1, 0.1, 0.12), Color.BLACK, 0.0, false)
		wheel.rotation_degrees.x = 90.0
		wheel.position = Vector3(wx, F3 + 0.4, -0.7)
		add_child(wheel)
	_box(Vector3(-8.55, F3 + 0.75, -0.7), Vector3(0.95, 0.05, 0.05), Color(0.8, 0.2, 0.2))
	_box(Vector3(-8.2, F3 + 1.0, -0.7), Vector3(0.05, 0.6, 0.05), Color(0.8, 0.2, 0.2))
	_box(Vector3(-8.9, F3 + 0.95, -0.7), Vector3(0.3, 0.06, 0.1), Color(0.2, 0.2, 0.2))
	_cyl(Vector3(-2.6, F3 + 0.55, -1.0), 0.22, 1.1, Color(0.6, 0.15, 0.15), false)
	for bp in [Vector2(-4.1, 0.3), Vector2(-3.4, 0.3), Vector2(-3.75, 0.9)]:      # two boxes and one on top, clear of the loft stairs' top (x -5.0)
		_box(Vector3(bp.x, F3 + bp.y, -1.0), Vector3(0.7, 0.6, 0.6), Color(0.62, 0.5, 0.35), Color.BLACK, 0.0, true)
	# --- loft stairs (fold out once the hero has searched the flat): one straight flight from the kids' room up through a hole in the attic floor
	ladder = Node3D.new()
	add_child(ladder)
	var rise := (LOFT_TOP.y - LOFT_BASE.y) / float(LOFT_STEPS)
	var tread := (LOFT_TOP.x - LOFT_BASE.x) / float(LOFT_STEPS)
	var zc := LOFT_BASE.z
	var pieces: Array = []
	for i in LOFT_STEPS:
		var x := LOFT_BASE.x + (i + 0.5) * tread
		var top := LOFT_BASE.y + (i + 1) * rise
		pieces.append(_box(Vector3(x, top - 0.035, zc), Vector3(tread + 0.04, 0.07, 0.95), Color(0.66, 0.46, 0.28)))
		pieces.append(_box(Vector3(x - tread / 2.0, top - rise / 2.0, zc), Vector3(0.04, rise, 0.95), Color(0.45, 0.3, 0.18)))
	var slope := atan2(rise, tread)
	var length := Vector2(LOFT_TOP.x - LOFT_BASE.x, LOFT_TOP.y - LOFT_BASE.y).length()
	for zo in [-0.5, 0.5]:
		var beam := _box(Vector3((LOFT_BASE.x + LOFT_TOP.x) / 2.0, (LOFT_BASE.y + LOFT_TOP.y) / 2.0 - 0.15, zc + zo), Vector3(length + 0.3, 0.2, 0.07), Color(0.4, 0.27, 0.17))
		beam.rotation.z = slope
		pieces.append(beam)
	# handrail on the open (street) side with a baluster at every third tread
	var rail := _box(Vector3((LOFT_BASE.x + LOFT_TOP.x) / 2.0, (LOFT_BASE.y + LOFT_TOP.y) / 2.0 + 0.85, zc + 0.52), Vector3(length, 0.06, 0.06), Color(0.5, 0.33, 0.2))
	rail.rotation.z = slope
	pieces.append(rail)
	for i in range(0, LOFT_STEPS, 3):
		var bx := LOFT_BASE.x + (i + 0.5) * tread
		pieces.append(_box(Vector3(bx, LOFT_BASE.y + (i + 1) * rise + 0.42, zc + 0.52), Vector3(0.05, 0.84, 0.05), Color(0.4, 0.27, 0.17)))
	for pc in pieces:
		remove_child(pc)
		ladder.add_child(pc)
	# --- interactables
	add_interactable("window", win_x, 0.0, 1.0)
	add_interactable("stairs_up", -1.5, 0.0, 0.55)
	add_interactable("stairs_down", -0.9, F2, 0.85)
	add_interactable("bed", -12.5, 0.0, 1.0)
	add_interactable("wardrobe", -16.3, 0.0, 0.8)
	add_interactable("amp", -15.2, 0.0, 0.5)
	add_interactable("desk", -10.9, 0.0, 0.6)
	add_interactable("fridge", -9.3, 0.0, 0.6)
	add_interactable("kitchen", -6.8, 0.0, 0.9)
	add_interactable("calendar", -8.1, 0.0, 0.7, "Prohlédnout kalendář")
	add_interactable("radio", -16.0, F2, 0.9, "Zapnout rádio")
	add_interactable("television", -1.0, 0.0, 0.8, "Zapnout televizor")
	add_interactable("sofa", -3.1, 0.0, 0.75)
	add_interactable("wallunit", -15.1, F2, 1.2)
	add_interactable("sofa_cs", -11.72, F2, 0.9)
	add_interactable("bunkbed", -9.45, F2, 0.9)
	add_interactable("kidsdesk", -8.0, F2, 0.45)
	add_interactable("coatrack", -2.4, F2, 0.35)
	add_interactable("phone", -3.7, 0.0, 0.5)
	add_interactable("skis", -16.5, F3, 0.7)
	add_interactable("mannequin", -10.3, F3, 0.6)
	add_interactable("bike", -8.55, F3, 0.8)
	add_interactable("carpet", -2.6, F3, 0.6)
	add_interactable("bundle", -13.0, F3, 0.9)
	add_interactable("hatch_up", LOFT_BASE.x - 0.2, F2, 0.7)
	add_interactable("hatch_down", LOFT_TOP.x + 0.2, F3, 0.7)


# ------------------------------------------------------------------ phases

const ROOF_Y := {"shop_a": 3.15, "house_bungalow": 3.15, "house_bungalow2": 3.15, "samoska": 3.45, "posta": 3.75, "kulturak": 5.35}
const ROOF_MODELS := ["villager_cap", "villager_scarf", "villager_m3", "villager_f2", "villager_f3"]

# Phase 1 street furniture: benches in front of the gardens.
func _benches() -> void:
	var x := 17.0
	while x < END_X - 12.0:
		var bx := _free_near(x, 1.0, 5.0)
		if not is_nan(bx) and absf(bx - bus_stop_x) > 3.0 and not (bx > 40.0 and bx < 51.0):
			furniture.append(["bench", bx])
			var wood := Color(0.55, 0.36, 0.2)
			_box(Vector3(bx, 0.5, -0.45), Vector3(1.6, 0.07, 0.45), wood)
			_box(Vector3(bx, 0.8, -0.65), Vector3(1.6, 0.35, 0.05), wood)
			for sx in [-0.65, 0.65]:
				_box(Vector3(bx + sx, 0.25, -0.45), Vector3(0.07, 0.5, 0.4), Color(0.25, 0.25, 0.3))
		x += 23.0

# Rubble heaps that litter the street once the fighting is on.
func _rubble() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	var x := 9.0
	while x < END_X - 10.0:
		var heap := Node3D.new()
		heap.position = Vector3(x, 0, rng.randf_range(0.1, 0.5))
		for k in rng.randi_range(5, 9):
			var c := rng.randf_range(0.28, 0.5)
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var sz := rng.randf_range(0.12, 0.36)
			bm.size = Vector3(sz * rng.randf_range(0.8, 1.6), sz * rng.randf_range(0.5, 1.0), sz)
			b.mesh = bm
			b.material_override = Art.soil(Color(c, c * 0.92, c * 0.85))
			b.position = Vector3(rng.randf_range(-0.8, 0.8), bm.size.y / 2.0 + (0.12 if k > 4 else 0.0), rng.randf_range(-0.2, 0.2))
			b.rotation_degrees = Vector3(rng.randf_range(-15, 15), rng.randf_range(0, 90), rng.randf_range(-20, 20))
			heap.add_child(b)
		add_child(heap)
		_p2(heap)
		x += rng.randf_range(7.0, 13.0)

# Armed neighbours up on the flat roofs, peeking over the parapet.
func _roof_guards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for h in _houses:
		if not ROOF_Y.has(h[0]) or h[1] < 10.0:
			continue
		var n := 1 + rng.randi() % 2
		for i in n:
			var off := (i - (n - 1) / 2.0) * 2.0
			_neighbour(ROOF_MODELS[rng.randi() % ROOF_MODELS.size()], true, "cover", Vector3(h[1] + off, ROOF_Y[h[0]], -1.7 - _sb(h[1])), 1 if rng.randf() < 0.5 else -1, true)

# X of the front door closest to x: where the neighbours carry junk from.
# z of a family house's front door (the end of the garden path)
func door_z(x: float) -> float:
	return -1.5 - _sb(x) + 0.5

func nearest_door(x: float) -> float:
	var best := x
	var bd := 1e9
	for h in _houses:
		var info: Array = HOUSE_INFO.get(h[0], [6.0, 2.1])
		var sgn := -1.0 if (h.size() > 3 and h[3]) else 1.0      # a mirrored house has its door (and gate) on the other side
		var dx: float = h[1] + (info[1] * sgn if absf(info[1]) < 50.0 else 0.0)
		if absf(dx - x) < bd:
			bd = absf(dx - x)
			best = dx
	return best

# Cover is tied to place, not to the clock: a barricade counts as cover as soon as the neighbours have finished it.
func activate_cover_at(x: float) -> void:
	for i in range(_pending_covers.size() - 1, -1, -1):
		var c: Vector2 = _pending_covers[i]
		if x >= c.x and x <= c.y:
			Game.covers.append(c)
			_pending_covers.remove_at(i)
	for i in range(_pending_marks.size() - 1, -1, -1):
		var m: Dictionary = _pending_marks[i]
		if absf(float(m.mid) - x) < 0.6:
			_cover_marks.append(m)
			_pending_marks.remove_at(i)

func activate_phase2(instant := false) -> void:
	if Game.phase >= 2:
		return
	Game.phase = 2
	for site in sites:
		site.finish(instant)
	var px := (Game.player as Node3D).global_position.x if Game.player else 0.0
	for c in _pending_covers:
		Game.covers.append(c)
	_cover_marks.append_array(_pending_marks)
	_pending_covers.clear()
	_pending_marks.clear()
	for n in phase2_nodes:
		if not is_instance_valid(n):
			continue
		var node := n as Node3D
		var base := node.scale
		if node is Npc:
			(node as Npc).set_dormant(false)
		else:
			node.visible = true
			if node is StaticBody3D:
				node.collision_layer = node.get_meta("layer", 1)
		node.visible = true
		if instant:
			continue
		var dist := absf(node.global_position.x - px)
		if dist < 60.0:
			node.scale = base * 0.05
			var tw := create_tween()
			tw.tween_interval(randf_range(0.0, 2.5) + dist * 0.01)
			tw.tween_property(node, "scale", base, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	phase2_nodes.clear()
	Game.phase_changed.emit(2)
