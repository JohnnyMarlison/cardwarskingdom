extends Control
var hue: Color
var portrait: Texture2D
var current: bool
var sealed: bool


func _draw() -> void:
	var ink := Color("281c36")
	var gold := Color("ffce50")
	var frame := StyleBoxFlat.new()
	frame.set_corner_radius_all(30)
	frame.set_border_width_all(6)
	frame.bg_color = hue.darkened(0.58)
	frame.border_color = gold if current else ink
	frame.shadow_size = 9
	frame.shadow_offset = Vector2(0, 6)
	draw_style_box(frame, Rect2(0, 0, 248, 397))
	var hub := Vector2(124, 151)
	draw_circle(hub, 106, hue)
	for j in 12:
		var angle := j * TAU / 12
		draw_colored_polygon(
			PackedVector2Array(
				[
					hub,
					hub + Vector2.RIGHT.rotated(angle) * 105,
					hub + Vector2.RIGHT.rotated(angle + 0.22) * 105
				]
			),
			hue.lightened(0.25)
		)
	draw_texture_rect(portrait, Rect2(29, 53, 190, 190), false)
	var ribbon := PackedVector2Array(
		[
			Vector2(-7, 231),
			Vector2(124, 220),
			Vector2(255, 231),
			Vector2(246, 251),
			Vector2(255, 273),
			Vector2(124, 266),
			Vector2(-7, 273),
			Vector2(2, 251),
			Vector2(-7, 231)
		]
	)
	draw_colored_polygon(ribbon, gold)
	draw_polyline(ribbon, ink, 3, true)
	if sealed:
		draw_arc(Vector2(75, 353), 8, PI, TAU, 16, gold, 5, true)
		draw_rect(Rect2(64, 353, 22, 17), gold)
		draw_circle(Vector2(75, 360), 3, ink)
