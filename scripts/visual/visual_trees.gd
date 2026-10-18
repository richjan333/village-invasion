@tool
class_name VisualTrees
extends RefCounted
# Shared canopy resources preserve the source trunks, apples, origin and bounds.
static var _cache := {}
static var _hidden: StandardMaterial3D
static var _leaf: ArrayMesh
static func apply(root: Node3D, model: String) -> void:
	if not _cache.has(model):
		var rng := RandomNumberGenerator.new()
		rng.seed = 1985+model.hash()
		var entries: Array = []
		_collect(root,root,Transform3D.IDENTITY,rng,entries)
		_cache[model]=entries
	if _hidden==null:
		_hidden=StandardMaterial3D.new()
		_hidden.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		_hidden.albedo_color=Color(0,0,0,0)
	for entry in _cache[model]:
		var source := root.get_node(entry.path) as MeshInstance3D
		source.set_surface_override_material(entry.surface,_hidden)
		var mi := MultiMeshInstance3D.new()
		mi.name="FineCanopy"
		mi.multimesh=entry.multimesh
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end=80.0
		root.add_child(mi)

static func _collect(root:Node3D,node:Node3D,xf:Transform3D,rng:RandomNumberGenerator,entries:Array) -> void:
	if node is MeshInstance3D:
		var mi:=node as MeshInstance3D
		for surface in mi.mesh.get_surface_count():
			var src:=mi.mesh.surface_get_material(surface)
			if src==null:continue
			var label:=src.resource_name.to_lower()
			if "leaf" not in label and "foliage" not in label:continue
			var verts:PackedVector3Array=mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			if verts.is_empty():continue
			var bounds:=AABB(verts[0],Vector3.ZERO)
			for v in verts:bounds=bounds.expand(v)
			if _leaf==null:
				var helper:=VisualDressing.new()
				_leaf=helper.leaf_mesh()
				helper.free()
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_colors=true
			mm.mesh=_leaf
			mm.instance_count=2400
			for j in mm.instance_count:
				var dir:=Vector3(rng.randfn(0,1),rng.randfn(0,1),rng.randfn(0,1)).normalized()
				var radius:=pow(rng.randf(),.33)
				var a:=float(j%5)*TAU/5.
				var lobe:=Vector3(cos(a)*.18,.04+sin(a*2.)*.06,sin(a)*.18)
				var p:=bounds.get_center()+(lobe+dir*Vector3(.34,.42,.34)*radius)*bounds.size
				var basis:=Basis.from_euler(Vector3(rng.randf_range(-1.2,1.2),rng.randf()*TAU,rng.randf_range(-.8,.8))).scaled(Vector3.ONE*rng.randf_range(.9,1.6))
				mm.set_instance_transform(j,xf*Transform3D(basis,p))
				mm.set_instance_color(j,Color("49663a").lerp(Color("77904b"),rng.randf()*.7).darkened((1.-radius)*.2).srgb_to_linear())
			entries.append({"path":root.get_path_to(mi),"surface":surface,"multimesh":mm})
	for child in node.get_children():
		if child is Node3D:_collect(root,child,xf*child.transform,rng,entries)
