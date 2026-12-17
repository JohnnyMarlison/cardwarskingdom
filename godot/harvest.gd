extends RefCounted
static var cache: Dictionary = {}
static var quality := 1


static func load_parts(detail: int) -> Dictionary:
	if detail in cache:
		return cache[detail]
	var src: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://guardian%d.art" % detail)
	)
	var material := ShaderMaterial.new()
	material.shader = preload("res://harvest.gdshader")
	var meshes := {}
	for joint in src:
		var part: Array = src[joint]
		var points := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for v in part[0]:
			points.append(Vector3(v[0], v[1], v[2]))
		for hue in part[2]:
			colors.append(Color(hue))
		for face in part[1]:
			# Blender's outward winding is opposite to Godot's clockwise front faces.
			indices.append(int(face[0]))
			indices.append(int(face[2]))
			indices.append(int(face[1]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var builder := SurfaceTool.new()
		builder.create_from(mesh, 0)
		builder.deindex()
		builder.generate_normals()
		builder.index()
		var result := builder.commit()
		result.surface_set_material(0, material)
		meshes[joint] = result
	cache[detail] = meshes
	return meshes


static func mount(r) -> void:
	var parts := load_parts(int(quality > 0))
	r.height = 1.15
	for name in ["spine", "neck", "tail", "arm-1", "arm1", "leg0", "leg1"]:
		var at: Vector3 = (
			{
				"spine": Vector3.UP * r.height,
				"neck": Vector3(0, .29, .04),
				"arm-1": Vector3(-.34, .01, .06),
				"arm1": Vector3(.34, .01, .06),
				"leg0": Vector3(-.18, -.14, 0),
				"leg1": Vector3(.18, -.14, 0)
			}
			. get(name, Vector3.ZERO)
		)
		var pivot = r.joint(name, at, -1 if name == "spine" else 0)
		if name in parts:
			var node := MeshInstance3D.new()
			node.mesh = parts[name]
			pivot.add_child(node)
