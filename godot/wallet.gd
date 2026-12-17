extends Control


func _draw() -> void:
	for i in 4:
		var center := Vector2(15 + 107 * i, 16)
		var tint := Color(["a2e865", "ffc342", "68ddff", "cb91ff"][i])
		draw_circle(center, 15, Color("231831"))
		if i == 1:
			draw_circle(center, 12, tint)
			draw_arc(center, 8, 0, TAU, 24, Color("bc6b23"), 2, true)
			draw_line(center - Vector2.UP * 5, center + Vector2.UP * 5, Color.WHITE, 3)
		elif i == 3:
			for r in [5, 10]:
				draw_arc(center, r, -2.4, 2.4, 24, tint, 3, true)
			draw_circle(center, 2, Color.WHITE)
		else:
			var points := PackedVector2Array()
			for j in 10:
				var radius := 12 if j % 2 == 0 else 6
				if i == 2:
					radius = 12 if j % 5 == 0 else 8
				points.append(center + Vector2.UP.rotated(j * TAU / 10) * radius)
			draw_colored_polygon(points, tint)
			draw_circle(center - Vector2(1, 2), 2, Color.WHITE)
