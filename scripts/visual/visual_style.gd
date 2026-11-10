@tool
class_name VisualStyle
extends RefCounted
var night := false
var night_amount := 0.0
var material_cache := {}
var concrete_cache := {}
var texture_cache := {}
var tiled_cache := {}
# part 1 box buildings: their wall / roof / brick / wood / stone surfaces get the tileable matte textures (TileTex)
const TILED_ASSETS := ["house_", "panelak", "posta", "kaple", "shop_a", "samoska", "kulturak", "hasicarna", "trafo", "fence", "under_brick_wall", "kiosk", "barn", "shed", "hangar"]
var surface_shader = preload("res://shaders/visual/surface.gdshader")
func material(col: Color, r := 0.85, m := 0.0, kind := 0, vcol := false, linearize := false, emit := Color.BLACK, power := 0.0, foliage := false) -> ShaderMaterial:
	var key := str([col,r,m,kind,vcol,linearize,emit,power,foliage])
	if material_cache.has(key): return material_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/visual/foliage.gdshader") if foliage else surface_shader
	mat.set_shader_parameter("base_color", col)
	mat.set_shader_parameter("rough", r)
	mat.set_shader_parameter("metal", m)
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("vertex_color", vcol)
	mat.set_shader_parameter("vertex_linearize", linearize)
	mat.set_shader_parameter("emission_color", Vector3(emit.r,emit.g,emit.b))
	mat.set_shader_parameter("emission_power", power)
	mat.set_shader_parameter("variation", 0.13 if kind in [1,3,4] else 0.055)
	mat.set_shader_parameter("bump_strength", 0.045 if kind in [0,2,3,4] else 0.025)
	mat.set_shader_parameter("wetness", night_amount * 0.65 if kind == 3 else 0.0)
	material_cache[key] = mat
	return mat

func tiled(mat: ShaderMaterial, preset: String, amount_scale := 1.0) -> ShaderMaterial:
	if not TileTex.enabled or mat.shader != surface_shader: return mat
	var key := str([mat.get_instance_id(), preset, amount_scale])
	if not tiled_cache.has(key):
		tiled_cache[key] = TileTex.apply(mat.duplicate() as ShaderMaterial, preset, amount_scale)
	return tiled_cache[key]

func _tile_preset(label: String, asset: String) -> String:
	var ok := false
	for a: String in TILED_ASSETS:
		if asset.begins_with(a):
			ok = true
			break
	if not ok or "mortar" in label: return ""
	if "eternit" in label: return "fiber_roof"
	if asset.begins_with("barn") or asset.begins_with("shed") or asset.begins_with("hangar"):
		if "wood" in label: return "barn_boards"
		if "wall" in label: return "damp_plaster"
		if "paint" in label or "sheet" in label: return "painted_sheet"
	if "wall" in label and "wallpaper" not in label: return "plaster"
	if "roof" in label: return "roof"
	if "brick" in label: return "brick"
	if "stone" in label: return "concrete"
	if "wood" in label and "dwood" not in label: return "wood"
	if label == "dwood" or label.begins_with("dwood_"): return "wood"
	return ""

func restyle(node: Node, asset: String) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for surface in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(surface) as StandardMaterial3D
			if src == null: continue
			var label := src.resource_name.to_lower()
			var col := src.albedo_color
			var rough := 0.78
			var metal := 0.0
			var kind := 0
			var vcol := src.vertex_color_use_as_albedo or "vertex" in label
			var em := Color.BLACK
			var power := 0.0
			if src.emission_enabled:
				em = src.emission
				power = minf(src.emission_energy_multiplier, 2.0)
			if "wall" in label: col = Color("d8c7a3")
			elif "panelc" in label or "concrete" in label or "bconc" in label:
				rough = 0.9
				kind = 0
			elif "roof" in label:
				col = Color("9c4d36").lightened(0.10 if "hi" in label else 0.0).darkened(0.12 if "dark" in label else 0.0)
				kind = 2
			elif "eternit" in label or "silob" in label:
				kind = 7
				rough = .89 if "eternit" in label else .62
				metal = 0.0 if "eternit" in label else .35
			elif "hay" in label:
				kind = 8
				rough = .97
			elif "curt" in label:
				kind = 5
				rough = .9
			elif "wood" in label or "walnut" in label or "bark" in label:
				kind = 1
				rough = 0.82
				if "world" in label: col = Color("73513b").lightened(0.08 if "hi" in label else 0.0)
			elif "trim" in label: col = Color("e7dcc5")
			elif "stone" in label: col = Color("88867c")
			elif label == "hill": col = Color("6c817b")
			elif "brick" in label: col = Color("865642") if not "mortar" in label else Color("a29b89")
			elif "steel" in label or "brass" in label or "chrome" in label:
				rough = 0.27
				metal = 0.8
				kind = 6
			elif "glass" in label:
				col = Color("263d45")
				rough = 0.12
				metal = 0.25
				kind = 6
			elif "body_car" in label:
				col = Color("39736e")
				rough = 0.29
				metal = 0.4
				kind = 6
			elif "rubber" in label: rough = 0.95
			elif "soil" in label or "sand" in label:
				kind=4
				rough=0.97
			elif "leaf" in label or "foliage" in label or "needles" in label:
				rough = 0.93
				if "needles" not in label:
					col = Color("386039")
					vcol = false
			elif "jacket" in label or "denim" in label or "jeans" in label or "shirt" in label:
				kind = 5
				rough = 0.9
			elif "skin" in label or "ear_" in label:
				kind = 6
				rough = 0.63
			elif "hair" in label:
				kind = 6
				rough = 0.52
			if asset in ["rider", "burrower"]:
				if "emission" in label:
					col = Color("75c9b6")
					em = col
					power = .45
				elif "purple" in label or "chitin" in label:
					col = Color("704d58") if "purple" in label else Color("3d3942")
					rough = .72
			if asset in ["drone","mothership"] and ("signal" in label or "lens" in label):
				em = Color("c94aff")
				power = 2.5
			if "light" in label and asset in ["lamp","house_a","house_c","house_bungalow","panelak3"]:
				em = Color("ffc17d")
				power = 2.5 if night else 0.35
			var mat := material(col,rough,metal,kind,vcol,src.vertex_color_is_srgb,em,power,"leaf" in label or "foliage" in label or "needles" in label)
			if src.albedo_texture != null:
				var texture_key:=str([mat.get_instance_id(),src.albedo_texture.get_instance_id()])
				if not texture_cache.has(texture_key):
					var textured:=mat.duplicate() as ShaderMaterial
					textured.set_shader_parameter("albedo_tex",src.albedo_texture)
					textured.set_shader_parameter("use_texture",true)
					texture_cache[texture_key]=textured
				mat=texture_cache[texture_key]
			if "glass" in label and asset.begins_with("panelak_t"):
				mat = ShaderMaterial.new()
				mat.shader = preload("res://shaders/visual/window_glass.gdshader")
			elif "panelc" in label or "concrete" in label or "bconc" in label:
				mat = concrete(mi,col,asset=="visual_planter")
			elif "rocketw" in label:
				mat = material(Color("bfc5c3"),0.42,0.45,6)
			if "needles" in label and src.albedo_texture != null:
				mat.set_shader_parameter("base_color",Color.WHITE)
				mat.set_shader_parameter("use_texture",false)
				mat.set_shader_parameter("alpha_leaves",true)
				mat.set_shader_parameter("foliage_tex",src.albedo_texture)
			var preset := _tile_preset(label, asset)
			if preset != "" and mat.shader == surface_shader and not mat.get_shader_parameter("use_texture"): mat = tiled(mat, preset)
			mi.set_surface_override_material(surface,mat)
	for child in node.get_children(): restyle(child,asset)
func grass_mesh(height: float, variant: int) -> ArrayMesh:
	var local := RandomNumberGenerator.new()
	local.seed = 8931+variant*713
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each tuft has six individual curved ribbons, not three upright triangles.
	for blade in 6:
		var angle := local.randf()*TAU
		var along := Vector3(cos(angle),0,sin(angle))
		var across := Vector3(-sin(angle),0,cos(angle))
		var base := along*local.randf_range(0.0,0.065)
		var tall := height*local.randf_range(0.62,1.3)
		var lean := along*tall*local.randf_range(0.25,0.9)
		var width := local.randf_range(0.006,0.014)
		if variant == 3:
			tall *= 0.42
			lean = along*height*local.randf_range(0.32,0.65)
			width *= 2.4
		for segment in 4:
			var points: Array[Vector3] = []
			var colors: Array[Color] = []
			for step in [segment,segment+1]:
				var t := float(step)/4.0
				var center := base+Vector3(0,tall*t,0)+lean*t*t
				var w := width*(1.0-t)*(0.75+sin(t*PI)*0.55)
				var shade := lerpf(0.62,1.18,smoothstep(0.0,1.0,t))
				var color := Color(shade*1.02,shade,shade*0.87)
				points.append(center-across*w)
				points.append(center+across*w)
				colors.append(color)
				colors.append(color)
			for i in [0,1,3,0,3,2]:
				st.set_color(colors[i])
				st.add_vertex(points[i])
	st.generate_normals()
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/visual/grass.gdshader")
	mesh.surface_set_material(0,mat)
	return mesh

func concrete(mi: MeshInstance3D, col: Color, weathered := false) -> ShaderMaterial:
	var key:=str([mi.mesh.get_instance_id(),col,weathered])
	if concrete_cache.has(key):return concrete_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/visual/concrete.gdshader") if weathered else preload("res://shaders/visual/estate_concrete.gdshader")
	mat.set_shader_parameter("base_color",col)
	mat.set_shader_parameter("bounds_min",mi.get_aabb().position)
	mat.set_shader_parameter("bounds_size",mi.get_aabb().size)
	if not weathered: TileTex.apply(mat,"concrete")
	concrete_cache[key]=mat
	return mat

func set_night(amount: float) -> void:
	if is_equal_approx(night_amount,amount):return
	night_amount=amount
	for mat: ShaderMaterial in material_cache.values():
		if int(mat.get_shader_parameter("kind")) == 3:
			mat.set_shader_parameter("wetness",amount*0.65)
