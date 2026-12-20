extends RefCounted
static var cache: Dictionary = {}
static var quality := 1


static func load_parts(key: String, detail: int) -> Dictionary:
	var asset := ("guardian" if key == "C06" else "fighter" + key) + str(detail)
	if asset in cache:
		return cache[asset]
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://%s.art" % asset))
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
			# Чат 19.12: LOD1 — квады subsurf; одна фаза (0,2,1) отбрасывала
			# вторую половину каждой грани — модель рвалась «пунктиром/спиралью»
			# в окне осмотра и в бою. Квад (a,b,c,d) = (a,c,b) + (a,d,c).
			indices.append(int(face[0]))
			indices.append(int(face[2]))
			indices.append(int(face[1]))
			if face.size() > 3:
				indices.append(int(face[0]))
				indices.append(int(face[3]))
				indices.append(int(face[2]))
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
	cache[asset] = meshes
	return meshes


static func mount(r, mini := false) -> void:
	var parts := load_parts(r.key, int(quality > 0 and not mini))
	var dog: bool = r.key in ["C01", "C02", "I04", "B04"]
	r.height = .61 if dog else (1.15 if r.key == "C06" else .98)
	var flies: Array = ["I05", "S03", "S04", "S01", "C03", "C05", "N01", "N02", "N03"]
	r.gait = "trot" if dog else ("float" if r.key in flies else "march")
	var joints := {
		"spine": Vector3.UP * r.height,
		# Чат 20.12: у псов z=.52 отрывал голову от корпуса (грудь лишь
		# .23 в глубину) — «модели не целостны»; .16 держит голову у
		# передней части груди. Таблица зеркальна paint_roster.py.
		"neck": Vector3(0, .29, .16 if dog else .04),
		"tail": Vector3(0, 0, -.48),
		"arm-1": Vector3(-.34, .01, .06),
		"arm1": Vector3(.34, .01, .06)
	}
	for j in 4 if dog else 2:
		joints["leg" + str(j)] = Vector3(
			.18 * (1 if j % 2 else -1), -.14, .32 * (1 if j < 2 else -1) if dog else 0
		)
	for name in joints:
		var pivot = r.joint(name, joints[name], -1 if name == "spine" else 0)
		if name in parts:
			var node := MeshInstance3D.new()
			node.mesh = parts[name]
			pivot.add_child(node)
