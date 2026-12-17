extends Control
var hue: Color
var clock := 0.0


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()


func _draw() -> void:
	for i in 10:
		draw_circle(Vector2.ZERO, 149 - 9 * i, Color(hue, 0.045))
	for i in 24:
		var angle := TAU * i / 24 + clock * 0.09
		draw_arc(Vector2.ZERO, 142, angle, angle + 0.18, 8, Color(hue, 0.6), 2, true)
		if i % 3 == 0:
			draw_circle(Vector2.UP.rotated(angle) * 155, 3, hue)
	draw_set_transform(Vector2(0, 116), 0, Vector2(1, 0.19))
	draw_circle(Vector2.ZERO, 130, Color("131827"))
	draw_arc(Vector2.ZERO, 126, 0, TAU, 64, hue, 5, true)
