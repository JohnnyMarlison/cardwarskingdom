extends Node2D
var count := 0
var enemy := false
var charge := 0


func sync(total: int, meter: int) -> void:
	if total != count:
		scale = Vector2.ONE * 0.94
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_SINE)
	count = total
	charge = meter
	queue_redraw()


func _draw() -> void:
	var ink := Color("29192e")
	var gold := Color("ffe083")
	var frame := StyleBoxFlat.new()
	frame.set_corner_radius_all(4)
	frame.set_border_width_all(2)
	frame.border_color = ink
	frame.bg_color = Color("bd3741" if enemy else "266a9b")
	var spacing := minf(18, 108.0 / maxi(1, count - 1))
	for i in count:
		var x: float = (i - (count - 1) * 0.5) * spacing
		draw_set_transform(Vector2(x, x * x * 0.002), x * 0.007)
		draw_style_box(frame, Rect2(-14, -19, 28, 38))
		draw_rect(Rect2(-10, -15, 20, 30), gold, false, 1.25, true)
		draw_colored_polygon(
			PackedVector2Array([Vector2(0, -10), Vector2(7, 0), Vector2(0, 10), Vector2(-7, 0)]),
			gold
		)
		draw_circle(Vector2.ZERO, 3, ink)
	draw_set_transform(Vector2.ZERO)
	if count > 6:
		draw_circle(Vector2(61, 12), 13, ink)
		draw_string(
			preload("res://lettering.gd").face(),
			Vector2(46, 17),
			str(count),
			HORIZONTAL_ALIGNMENT_CENTER,
			30,
			15
		)
