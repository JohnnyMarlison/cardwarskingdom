extends Control


func _draw() -> void:
	var center := Vector2(23, 22)
	for i in 8:
		var ray := Vector2.UP.rotated(i * PI / 4)
		draw_line(center + ray * 11, center + ray * 18, Color.WHITE, 7, true)
	draw_arc(center, 10, 0, TAU, 32, Color.WHITE, 8, true)
