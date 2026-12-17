extends RefCounted
static var cache: Dictionary = {}


static func find(key: String) -> Texture2D:
	if key not in ["C02", "I04", "S03", "SP02", "SP03"]:
		return null
	if not cache.has(key):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/%s.art" % key)) != OK:
			push_error("Missing illustration: " + key)
			return null
		img.fix_alpha_edges()
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]
