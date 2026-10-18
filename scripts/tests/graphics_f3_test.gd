extends Node
var failures:Array[String]=[]
func check(ok:bool,message:String) -> void:
	if not ok:failures.append(message);push_error(message)
func _ready() -> void:
	run.call_deferred()
func run() -> void:
	var main:Node3D=load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	get_tree().current_scene=main
	await get_tree().create_timer(.5).timeout
	main.story.skip()
	main.spawner.active=false
	check(is_instance_valid(VisualWorld.current),"Visual streamer not attached")
	var colliders_before:int=main.level.find_children("*","Solid",true,false).size()
	VisualWorld.current._build_tile(Vector2i(96,-4))
	check(VisualWorld.current._tiles.size()==1,"Grass tile was not built")
	var chunk:Node3D=VisualWorld.current._tiles[Vector2i(96,-4)]
	var tufts:=0
	for mi:MultiMeshInstance3D in chunk.get_children():
		tufts+=mi.multimesh.instance_count
		check(mi.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Grass casts expensive cascade shadows")
		for i in mi.multimesh.instance_count:
			var p:Vector3=mi.multimesh.get_instance_transform(i).origin
			check(absf(p.x-385)>1.0 and absf(p.z+14)>.8,"Grass obstructs courtyard paths")
	check(tufts>0,"Courtyard grass mask produced no grass")
	check(main.level.find_children("*","Solid",true,false).size()==colliders_before,"Visual grass changed colliders")
	for name in ["hero","runner","heavy","drone"]:
		var actor:=Art.model(name)
		check(actor!=null,"Character missing")
		if name!="drone":check(actor.get_node_or_null("LegL")!=null and actor.get_node_or_null("LegR")!=null,"Animation leg pivots lost")
		Art.set_flash(actor,1.0)
		Art.set_flash(actor,0.0)
		actor.free()
	var grove:=Node3D.new()
	add_child(grove)
	grove.add_child(Art.model("oak",false))
	var canopy_count:=grove.find_children("*","MultiMeshInstance3D",true,false).size()
	Art.merge_static(grove,[])
	await get_tree().process_frame
	check(canopy_count>0 and grove.find_children("*","MultiMeshInstance3D",true,false).size()==canopy_count,"Static batching deleted the tree canopy")
	for name in ["pine","pine2"]:
		var tree:=Art.model(name,false)
		var found:=false
		var meshes:Array=tree.find_children("*","MeshInstance3D",true,false)
		if tree is MeshInstance3D:meshes.append(tree)
		for mi:MeshInstance3D in meshes:
			for i in mi.mesh.get_surface_count():
				var mat:=mi.get_active_material(i) as ShaderMaterial
				if mat!=null and mat.shader!=null and mat.shader.resource_path.ends_with("foliage.gdshader") and mat.get_shader_parameter("alpha_leaves")==true:
					found=true
					check(mat.get_shader_parameter("foliage_tex")!=null,"Needle atlas lost")
					check(mat.get_shader_parameter("use_texture")==false,"Needle color multiplied twice")
		check(found,"Pine has no alpha-scissor material")
		tree.free()
	print("GRAPHICS_F3 ","OK" if failures.is_empty() else "FAIL: "+"; ".join(failures)," grass_tufts=",tufts)
	get_tree().quit(0 if failures.is_empty() else 1)
