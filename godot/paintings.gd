extends RefCounted
static var cache: Dictionary = {}


static func card_face(key: String, data: Dictionary) -> Texture2D:
	# Чат 19.12: иконка существа — всегда модельный рендер unit_* (бестиарий,
	# гарнизон/отряд, рука, каталог) — плоская карта только фолбэк, пока
	# рендер не дорисован. Нечеловеческие/не-существа идут как раньше.
	if int(data.get("hp", 0)) > 0:
		var pic := find("unit_" + key)
		if pic != null:
			return pic
	if data.has("book") or key in preload("res://grimoire.gd").FRONTIER:
		return find("unit_" + key)
	return find(key)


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
