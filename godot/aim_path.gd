extends Node2D
var points := PackedVector2Array():
	set(value):
		points = value
		queue_redraw()


func clear_points() -> void:
	if not points.is_empty():
		points = PackedVector2Array()


func _draw() -> void:
	if points.size() < 2:
		return
	var start := points[0]
	var tip := points[1]
	var axis := (tip - start).normalized()
	var normal := axis.orthogonal()
	var length := start.distance_to(tip) - 32
	var count := maxi(1, int(length / 23))
	for shade in [true, false]:
		var lift := Vector2.DOWN * 5 if shade else Vector2.ZERO
		var color := Color("331952" if shade else "854bf6")
		for i in count:
			var p := start + axis * length * i / count + lift
			draw_line(p - normal * 12, p + normal * 12, color, 13, true)
		var base := tip - axis * 34 + lift
		draw_colored_polygon(
			PackedVector2Array([tip + lift, base + normal * 23, base - normal * 23]), color
		)
