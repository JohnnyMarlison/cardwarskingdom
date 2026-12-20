extends RefCounted

const Letters = preload("res://lettering.gd")


static func box(bg: String, border := "806037", width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.border_color = Color(border)
	s.set_border_width_all(width)
	s.set_corner_radius_all(2)
	s.content_margin_left = 7
	s.content_margin_right = 7
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


static func make() -> Theme:
	var t := Theme.new()
	t.default_font = Letters.face()
	t.default_font_size = 16
	t.set_stylebox("panel", "PanelContainer", box("142642", "b38a4a", 2))
	t.set_stylebox("panel", "Panel", box("10233c", "795c37"))
	t.set_stylebox("normal", "Button", box("274568", "a9844e"))
	t.set_stylebox("hover", "Button", box("365c84", "f2d28a", 2))
	t.set_stylebox("pressed", "Button", box("102039", "e5bd68", 2))
	t.set_stylebox("focus", "Button", box("00000000", "ffe5a0", 2))
	t.set_stylebox("disabled", "Button", box("172536", "4e5260"))
	t.set_color("font_color", "Button", Color("f4ead5"))
	t.set_color("font_hover_color", "Button", Color("ffffff"))
	t.set_color("font_pressed_color", "Button", Color("ffe5a0"))
	t.set_color("font_focus_color", "Button", Color("ffffff"))
	t.set_color("font_disabled_color", "Button", Color("78889a"))
	t.set_color("font_color", "Label", Color("f4ead5"))
	t.set_stylebox("panel", "TooltipPanel", box("10233c", "d2ab69", 2))
	t.set_color("font_color", "TooltipLabel", Color("f4ead5"))
	return t
