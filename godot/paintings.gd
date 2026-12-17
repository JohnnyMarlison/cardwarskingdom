extends RefCounted
static var cache: Dictionary = {}


static func find(key: String) -> Texture2D:
	if not FileAccess.file_exists("res://art/%s.art" % key):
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
