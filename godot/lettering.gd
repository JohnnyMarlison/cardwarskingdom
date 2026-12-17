extends RefCounted
static var fonts: Dictionary = {}


static func face(display := false) -> FontFile:
	if not fonts.has(display):
		var font := FontFile.new()
		var family := "RubikBubbles" if display else "Pangolin"
		font.data = FileAccess.get_file_as_bytes("res://fonts/%s.art" % family)
		fonts[display] = font
	return fonts[display]
