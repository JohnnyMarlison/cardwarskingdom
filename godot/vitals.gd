extends Control
const Letters = preload("res://lettering.gd")
var energy := 0
var meter := 0
var cards := 0
var cost := -1


func sync(side: Dictionary, total: int) -> void:
	energy = side.energy
	meter = side.meter
	cards = total
	cost = -1
	queue_redraw()


func preview(value: int) -> void:
	if cost != value:
		cost = value
		queue_redraw()


func _draw() -> void:
	var font := Letters.face(true)
	var at := Vector2(14, 12)
	draw_circle(at, 33, Color("221332"))
	draw_circle(at, 30, Color("62dfff" if cost <= energy else "ff5843"))
	draw_circle(at, 26, Color("43156a"))
	draw_circle(at + Vector2(-11, -15), 6, Color("ab73d9"))
	draw_string(font, at + Vector2(-27, 10), str(energy), HORIZONTAL_ALIGNMENT_CENTER, 54, 29)
	draw_rect(Rect2(6, 132, 124, 20), Color("14132e"))
	draw_rect(Rect2(8, 134, 120 * meter / 5.0, 16), Color("ca863b"))
	draw_string(
		Letters.face(), Vector2(8, 147), "Флоп  %d/5" % meter, HORIZONTAL_ALIGNMENT_CENTER, 120, 13
	)
