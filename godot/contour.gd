extends RefCounted
## Continuous cross sections: height, horizontal radius, depth radius, forward offset.
static var cache: Dictionary = {}


static func skin(id: String, sections: Array) -> ArrayMesh:
	if cache.has(id):
		return cache[id]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 18
	for i in sections.size():
		var ring: Array = sections[i]
		for j in count:
			var a := TAU * j / count
			surface.add_vertex(Vector3(cos(a) * ring[1], ring[0], sin(a) * ring[2] + ring[3]))
			if i == 0:
				continue
			var left := (i - 1) * count + j
			var right := (i - 1) * count + (j + 1) % count
			for index in [left, right, left + count, right, right + count, left + count]:
				surface.add_index(index)
	surface.generate_normals()
	cache[id] = surface.commit()
	return cache[id]
