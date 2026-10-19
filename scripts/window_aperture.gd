class_name WindowAperture
extends RefCounted
# Authored facades have opaque glazing (and, in older houses, a solid wall
# behind it). Open only occupied rectangles, retaining the surrounding sill.
static var shaders := {}
static func open(building: Node3D, sill: Vector3, height: float) -> void:
	var holes: PackedVector4Array = building.get_meta("neighbour_holes", PackedVector4Array())
	holes.append(Vector4(sill.x, sill.y, sill.z, height))
	building.set_meta("neighbour_holes", holes)
	var materials: Dictionary = building.get_meta("neighbour_materials", {})
	for mesh: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as ShaderMaterial
			if source == null: continue
			var material: ShaderMaterial
			if source.has_meta("neighbour_aperture"):
				material = source
			elif materials.has(source.get_instance_id()):
				material = materials[source.get_instance_id()]
			else:
				material = _material(source)
				materials[source.get_instance_id()] = material
			mesh.set_surface_override_material(surface, material)
			var pass_: Material = material
			while pass_ is ShaderMaterial:
				pass_.set_shader_parameter("neighbour_holes", holes)
				pass_.set_shader_parameter("neighbour_hole_count", holes.size())
				pass_ = pass_.next_pass
	building.set_meta("neighbour_materials", materials)
static func _material(source: ShaderMaterial) -> ShaderMaterial:
	var material := source.duplicate() as ShaderMaterial
	var original := source.shader
	if not shaders.has(original):
		var code := original.code
		code = code.replace("shader_type spatial;", """shader_type spatial;
uniform vec4 neighbour_holes[16];
uniform int neighbour_hole_count = 0;
varying vec3 neighbour_world;
""")
		var vertex := code.find("void vertex")
		if vertex < 0:
			code += "\nvoid vertex() { neighbour_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }\n"
		else:
			var brace := code.find("{", vertex) + 1
			code = code.insert(brace, "\nneighbour_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;\n")
		var fragment := code.find("void fragment")
		var brace := code.find("{", fragment) + 1
		code = code.insert(brace, """
for (int n=0; n<neighbour_hole_count; n++) {
    vec4 hole = neighbour_holes[n];
    if (abs(neighbour_world.x-hole.x)<0.60 && neighbour_world.y>hole.y+0.04 && neighbour_world.y<hole.y+hole.w
        && neighbour_world.z>hole.z-1.25 && neighbour_world.z<hole.z+0.24) { discard; }
}
""")
		var shader := Shader.new()
		shader.code = code
		shaders[original] = shader
	material.shader = shaders[original]
	material.set_meta("neighbour_aperture", true)
	if source.next_pass is ShaderMaterial: material.next_pass = _material(source.next_pass)
	return material
