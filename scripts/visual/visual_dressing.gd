@tool
class_name VisualDressing
extends Node3D
var rng := RandomNumberGenerator.new()

func plain(col: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func leaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(0,0,0),Vector3(-.045,.015,.09),Vector3(0,.035,.20),Vector3(.045,.015,.09),Vector3(0,.035,.085)]
	for tri in [[0,1,4],[1,2,4],[2,3,4],[3,0,4]]:
		for idx in tri: st.add_vertex(pts[idx]*.65)
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .91
	mesh.surface_set_material(0,mat)
	return mesh

func instances(mesh: Mesh, transforms: Array, colors: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
		mm.set_instance_color(i,colors[i].srgb_to_linear())
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)

func bush(center: Vector3) -> void:
	var transforms := []
	var colors := []
	for j in 1900:
		var lobe := j%5
		var cx := -.90+float(lobe)*.45
		var dir := Vector3(rng.randfn(0,1),absf(rng.randfn(0,1)),rng.randfn(0,1)).normalized()
		var radius := pow(rng.randf(),.33)
		var p := center+Vector3(cx,0,0)+dir*Vector3(.40,.58,.43)*radius
		var basis := Basis.from_euler(Vector3(rng.randf_range(-1.2,1.2),rng.randf()*TAU,rng.randf_range(-.9,.9)))
		transforms.append(Transform3D(basis.scaled(Vector3.ONE*rng.randf_range(.75,1.4)),p))
		colors.append(Color("405b32").lerp(Color("78904a"),rng.randf()).darkened((1.-radius)*.25))
	instances(leaf_mesh(),transforms,colors)

func flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Faceted flower heads with bent, overlapping petals; no alpha cards.
	for petal in 7:
		var a := float(petal)*TAU/7.
		var center := Vector3(cos(a)*.045,.20,sin(a)*.045)
		var along := Vector3(cos(a),0,sin(a))
		var across := Vector3(-sin(a),0,cos(a))
		var p := [Vector3(0,.19,0),center-across*.035,center+along*.045+Vector3(0,.018,0),center+across*.035]
		for idx in [0,1,2,0,2,3]:
			st.set_color(Color(1,.93,.85))
			st.add_vertex(p[idx])
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .86
	mesh.surface_set_material(0,mat)
	return mesh

func flowers(center: Vector3) -> void:
	var transforms := []
	var colors := []
	var leaves := []
	var greens := []
	for i in 260:
		var p := center+Vector3(rng.randf_range(-1.04,1.04),0,rng.randf_range(-1.04,1.04))
		var s := rng.randf_range(.65,1.45)
		transforms.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*s),p))
		colors.append([Color("b8473c"),Color("db8b45"),Color("d8ba73"),Color("a63c38")][i%4])
		for j in 4:
			leaves.append(Transform3D(Basis.from_euler(Vector3(-.5,rng.randf()*TAU,0)).scaled(Vector3.ONE*rng.randf_range(.8,1.5)),p+Vector3(0,.02,0)))
			greens.append(Color("49603a").lightened(rng.randf()*.15))
	instances(flower_mesh(),transforms,colors)
	instances(leaf_mesh(),leaves,greens)
