extends Button
## Small original, deterministic building portrait; no scene capture or game RNG.
const Letters = preload("res://lettering.gd")
var faction := 0
var building := 0
var economy := false
var built := false
var title := ""
var state_text := ""
var state_color := Color("b39158")


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	var skin := preload("res://new_game/theme.gd")
	add_theme_stylebox_override("normal", skin.box("11233b", "957545", 2))
	add_theme_stylebox_override("hover", skin.box("1b3652", "f2d28a", 2))
	add_theme_stylebox_override("pressed", skin.box("0c1929", "ffe5a0", 2))
	add_theme_stylebox_override("focus", skin.box("00000000", "ffe5a0", 2))
	var caption := Label.new()
	caption.text = title
	caption.position = Vector2(8, 109)
	caption.size = Vector2(size.x - 16, 28)
	caption.clip_text = true
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_override("font", Letters.face())
	caption.add_theme_font_size_override("font_size", 15)
	caption.add_theme_color_override("font_color", Color("f4ead5"))
	add_child(caption)
	var status := Label.new()
	status.text = state_text
	status.position = Vector2(8, 139)
	status.size = Vector2(size.x - 16, 24)
	status.clip_text = true
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_font_override("font", Letters.face())
	status.add_theme_font_size_override("font_size", 13)
	status.add_theme_color_override("font_color", state_color)
	add_child(status)


func _draw() -> void:
	var sky: String = ["536e50", "895c76", "395d57", "414a69"][faction]
	var roof := Color(["b94b28", "d23873", "385344", "4f70a1"][faction])
	var wall := Color(["e4bd77", "f5d5c3", "a6a385", "998db6"][faction])
	var dark := Color("1a2230")
	var center := size.x * .5
	draw_rect(Rect2(5, 5, size.x - 10, 98), Color(sky))
	draw_rect(Rect2(5, 85, size.x - 10, 18), Color("283c35"))
	# Each stage has a different silhouette and ornaments, not a repeated house icon.
	var width := 42.0 + building * 8.0 if not economy else 68.0 + building * 9.0
	var height := 39.0 + building * 6.0 if not economy else 43.0 + building * 7.0
	var base := Rect2(center - width * .5, 85 - height, width, height)
	draw_rect(base, wall)
	draw_rect(base, dark, false, 2)
	var peak := base.position.y - 16.0 - building * 2.0
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(base.position.x - 6, base.position.y),
				Vector2(center, peak),
				Vector2(base.end.x + 6, base.position.y)
			]
		),
		roof
	)
	draw_rect(Rect2(center - 7, 64, 14, 21), dark)
	for i in building + 1:
		var x := base.position.x + 8 + i * (width - 16) / maxf(1, building + 1)
		draw_rect(Rect2(x, base.position.y + 9, 5, 7), Color("ffe7a0"))
	if economy:
		for side in [-1, 1]:
			var x: float = center + side * (width * .48)
			draw_rect(Rect2(x - 5, base.position.y - 9, 10, height + 9), wall)
			draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(x - 7, base.position.y - 9),
						Vector2(x, peak - 5),
						Vector2(x + 7, base.position.y - 9)
					]
				),
				roof
			)
		for i in building + 1:
			draw_circle(
				Vector2(center + (i - building * .5) * 12, base.position.y + 10), 3, Color("ffe192")
			)
	else:
		for i in building:
			draw_rect(Rect2(base.position.x + i * 9, base.position.y - 7, 5, 7), wall)
	if not economy:
		match building:
			0:  # Stable: paired doors and a low rail.
				draw_line(Vector2(center - 30, 85), Vector2(center - 30, 68), dark, 3)
				draw_line(Vector2(center - 30, 72), Vector2(center + 30, 72), dark, 2)
			1:  # Kennels: three small roof peaks.
				for n in 3:
					var cx := center + (n - 1) * 20
					draw_colored_polygon(
						PackedVector2Array(
							[Vector2(cx - 10, 75), Vector2(cx, 63), Vector2(cx + 10, 75)]
						),
						roof
					)
					draw_rect(Rect2(cx - 4, 75, 8, 10), dark)
			2:  # Archery range target.
				draw_circle(Vector2(center + 40, 69), 12, wall)
				draw_circle(Vector2(center + 40, 69), 8, roof)
				draw_circle(Vector2(center + 40, 69), 3, Color("ffe7a0"))
			3:  # Burrow: round entrance and earthen mound.
				draw_circle(Vector2(center, 73), 12, dark)
				draw_arc(Vector2(center, 73), 14, PI, TAU, 18, wall, 3)
			4:  # Forge: chimney, sparks and anvil.
				draw_rect(Rect2(center + 25, peak - 9, 8, 29), dark)
				draw_circle(Vector2(center + 29, peak - 13), 3, Color("ffe7a0"))
				draw_rect(Rect2(center - 45, 76, 22, 6), dark)
				draw_rect(Rect2(center - 38, 82, 8, 4), dark)
	if not built:
		draw_rect(Rect2(5, 5, size.x - 10, 98), Color("11131a55"))
	draw_line(Vector2(5, 103), Vector2(size.x - 5, 103), Color("d0a35c"), 1)
