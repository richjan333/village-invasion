@tool
class_name VisualWorld
extends Node3D
# Visual-only dressing. No colliders or navigation data are created here.
static var current: VisualWorld
var _regions: Array = []
var _registered := {}
var _tiles := {}
var _pending: Array[Vector2i] = []
var _meshes: Array[ArrayMesh] = []
var _clock := 0.0
var _anchor := Vector2i(999999,999999)
var _frame_b := false
var _lawns: Array[AABB] = []
var _paths: Array[AABB] = []
var _obstacles: Array[AABB] = []
var _level: Level

static func attach(level: Level) -> void:
	var world := VisualWorld.new()
	world.name="GraphicsF3"
	current=world
	world._level=level
	level.add_child(world)
	for b in level.find_children("*","Block",true,false):world._register(b)
	world._dress(level)
	var damage := Node3D.new()
	damage.set_script(preload("res://scripts/visual/progressive_damage.gd"))
	damage.level = level
	world.add_child(damage)
	if DisplayServer.get_name()=="headless":world.set_process(false)

static func register_block(block: Block) -> void:
	if is_instance_valid(current) and not Engine.is_editor_hint():current._register(block)

# Registration can happen before callers rotate a Block or merge its parent.
# Freeze the final local transform at merge time; live blocks refresh on lookup.
static func freeze_block(block: Block) -> void:
	if not is_instance_valid(current): return
	var id := block.get_instance_id()
	if current._registered.has(id):
		var region: Dictionary = current._regions[current._registered[id]]
		region.transform = block.transform

func _register(block: Block) -> void:
	if _registered.has(block.get_instance_id()) or block.shape != Block.Shape.BOX or block.size.y > .45 or block.size.x < .5 or block.size.z < .5: return
	var grass := block.color.g > block.color.r * 1.06 and block.color.g > block.color.b * 1.06
	_registered[block.get_instance_id()] = _regions.size()
	_regions.append({"owner": block.get_parent(), "source": weakref(block), "transform": block.transform, "box": AABB(-block.size * .5, block.size), "grass": grass})

func _refresh_masks() -> void:
	_lawns = _bounds(true)
	_paths = _bounds(false)
	_obstacles.clear()
	for solid: Solid in _level.find_children("*", "Solid", true, false):
		if solid.global_position.y <= 0 or solid.collision_layer == 0: continue
		_obstacles.append((solid.global_transform * AABB(-solid.size * .5, solid.size)).grow(.20))

func _dress(level: Level) -> void:
	var helper:=VisualDressing.new()
	helper.name="PermanentDressing"
	add_child(helper)
	helper.rng.seed=1984
	# The department-store forecourt is an authored SurfaceTool mesh, not a Block.
	# Explicit paving mask prevents the underlying large lawn growing through it.
	_regions.append({"owner":level,"source":null,"transform":Transform3D.IDENTITY,"box":AABB(Vector3(704.5,-.1,-4.1),Vector3(49,.2,6.0)),"grass":false})
	for b: Block in level.find_children("*","Block",true,false):
		if b.size.y<.15 and b.color.g>b.color.r*1.06 and b.color.g>b.color.b*1.06:_lawn_material(b,level)
		if b.size.length() < 5.0: b.visibility_range_end = 65
		var p:=b.global_position
		if p.x>Square.X0 and p.x<Square.X1 and b.size.is_equal_approx(Vector3(2,.12,2)):
			b.hide()
			helper.flowers(Vector3(p.x,.30,p.z))
		if p.x>340 and p.x<680 and b.size.is_equal_approx(Vector3(3.2,.18,3.0)):b.hide()
		if b.size.is_equal_approx(Vector3(1.6,.08,.45)):
			b.hide()
			var bench:Node3D=load("res://assets/visual/bench_slats.glb").instantiate()
			helper.add_child(bench)
			bench.global_transform=b.global_transform
			bench.global_position-=Vector3(0,.45,0)
			for mi:MeshInstance3D in bench.find_children("*","MeshInstance3D",true,false):
				var mat:=ShaderMaterial.new()
				mat.shader=preload("res://shaders/visual/bench_wood.gdshader")
				mi.material_override=mat
		elif b.size.is_equal_approx(Vector3(1.6,.4,.06)):b.hide()
	for pos in [Vector3(Square.UV_X,5,-22),Vector3(385,6,-10),Vector3(510,6,-10),Vector3(616,6,-10)]:
		var probe:=ReflectionProbe.new()
		probe.position=pos
		probe.size=Vector3(76,22,60) if pos.x>Square.X0 else Vector3(90,24,55)
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		probe.box_projection=true
		probe.max_distance=65
		add_child(probe)

func _lawn_material(block:Block,level:Level) -> void:
	var center:=block.global_position
	var paths:=_bounds(false)
	paths.sort_custom(func(a:AABB,b:AABB):return a.get_center().distance_squared_to(center)<b.get_center().distance_squared_to(center))
	var rects:=PackedVector4Array()
	for box:AABB in paths.slice(0,8):rects.append(Vector4(box.position.x,box.position.z,box.end.x,box.end.z))
	var path_count:=rects.size()
	rects.resize(8)
	var roots:Array[Vector3]=[]
	for prop in level.find_children("*","Prop",true,false):
		if prop.model.begins_with("oak") or prop.model in ["pine","pine2","fruit_tree"]:roots.append(prop.global_position)
	roots.sort_custom(func(a:Vector3,b:Vector3):return a.distance_squared_to(center)<b.distance_squared_to(center))
	var root_positions:=PackedVector4Array()
	for root_pos:Vector3 in roots.slice(0,16):root_positions.append(Vector4(root_pos.x,root_pos.y,root_pos.z,0))
	var root_count:=root_positions.size()
	root_positions.resize(16)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/visual/lawn.gdshader")
	mat.set_shader_parameter("base_color",block.color.lerp(Color("596c42"),.65))
	mat.set_shader_parameter("paths",rects)
	mat.set_shader_parameter("path_count",path_count)
	mat.set_shader_parameter("roots",root_positions)
	mat.set_shader_parameter("root_count",root_count)
	TileTex.apply(mat,"grass")
	block.material_override=mat

func _process(delta: float) -> void:
	# Spread tile creation across frames; materials/meshes are shared by all chunks.
	for i in mini(1,_pending.size()):_build_tile(_pending.pop_back())
	_clock+=delta
	if _clock<.4 or not is_instance_valid(Game.player):return
	_clock=0
	var p:=Game.player.global_position
	var anchor:=Vector2i(floori(p.x/4),floori(p.z/4))
	if anchor==_anchor and _frame_b==Part2.frame_b:return
	if _frame_b!=Part2.frame_b:
		for tile in _tiles.values():tile.queue_free()
		_tiles.clear()
	_frame_b=Part2.frame_b
	_anchor=anchor
	_pending.clear()
	var desired:={}
	_refresh_masks()
	var bounds := _lawns
	for x in range(anchor.x-8,anchor.x+9):
		for z in range(anchor.y-8,anchor.y+4):
			var key:=Vector2i(x,z)
			var tile:=AABB(Vector3(x*4,-1,z*4),Vector3(4,3,4))
			if not bounds.any(func(b:AABB):return tile.intersects(b.grow(.01))):continue
			desired[key]=true
			if not _tiles.has(key):_pending.append(key)
	_pending.sort_custom(func(a:Vector2i,b:Vector2i):return a.distance_squared_to(anchor)>b.distance_squared_to(anchor))
	for key in _tiles.keys():
		if not desired.has(key):
			_tiles[key].queue_free()
			_tiles.erase(key)

func _bounds(grass: bool) -> Array[AABB]:
	var out:Array[AABB]=[]
	for region in _regions:
		if region.grass!=grass or not is_instance_valid(region.owner):continue
		var source = region.source.get_ref() if region.source != null else null
		if is_instance_valid(source):
			if not source.visible and not source.is_queued_for_deletion(): continue
			region.transform = source.transform
			region.box = AABB(-source.size * .5, source.size)
		var xf:Transform3D=region.owner.global_transform*region.transform
		var box:AABB=xf*region.box
		if box.end.y<-.15 or box.position.y>.20:continue
		out.append(box)
	return out

func _build_tile(key: Vector2i) -> void:
	if _tiles.has(key):return
	if _lawns.is_empty(): _refresh_masks()
	if _meshes.is_empty():
		for v in 4:_meshes.append(Art.visual.grass_mesh(.18,v))
	var tile:=AABB(Vector3(key.x*4,-1,key.y*4),Vector3(4,3,4))
	var lawns:=_lawns.filter(func(b:AABB):return tile.intersects(b.grow(.01)))
	var paths:=_paths.filter(func(b:AABB):return tile.intersects(b.grow(.1)))
	var obstacles := _obstacles.filter(func(box: AABB): return tile.intersects(box))
	var rng:=RandomNumberGenerator.new()
	rng.seed=absi(hash(key))+1984
	var buckets:=[[],[],[],[]]
	var near:=is_instance_valid(Game.player) and Vector2(Game.player.global_position.x-key.x*4,Game.player.global_position.z-key.y*4).length()<28
	for i in (380 if near else 140):
		var x:=key.x*4+rng.randf()*4
		var z:=key.y*4+rng.randf()*4
		var height:float=-INF
		for lawn:AABB in lawns:
			if x>=lawn.position.x and x<=lawn.end.x and z>=lawn.position.z and z<=lawn.end.z:height=maxf(height,lawn.end.y)
		if height==-INF:continue
		var blocked:=false
		var edge:=1.0
		for box:AABB in paths+obstacles:
			if x>box.position.x-.10 and x<box.end.x+.10 and z>box.position.z-.10 and z<box.end.z+.10:blocked=true;break
			var distance:=Vector2(maxf(maxf(box.position.x-x,x-box.end.x),0),maxf(maxf(box.position.z-z,z-box.end.z),0)).length()
			edge=minf(edge,smoothstep(.05,.5,distance))
		if blocked:continue
		var density:=.65+.25*sin(x*.81)*sin(z*1.13)
		if rng.randf()>density:continue
		var scale_v:=rng.randf_range(.55,1.15)*lerpf(.4,1.,edge)
		var v := rng.randi_range(0, 3) if near else 0
		var xf:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_v),Vector3(x,height+.002,z))
		buckets[v].append([xf,Color("607344").lerp(Color("95865d"),rng.randf()*.20).srgb_to_linear()])
	var chunk:=Node3D.new()
	chunk.name="Grass_%d_%d"%[key.x,key.y]
	add_child(chunk)
	_tiles[key]=chunk
	for v in 4:
		if buckets[v].is_empty():continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=_meshes[v]
		mm.instance_count=buckets[v].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,buckets[v][i][0])
			mm.set_instance_color(i,buckets[v][i][1])
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end=65
		chunk.add_child(mi)
