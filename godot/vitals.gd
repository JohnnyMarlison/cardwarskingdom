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
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("231c33f7")
	frame.set_corner_radius_all(14)
	frame.border_color = Color("66dfd5")
	frame.set_border_width_all(3)
	draw_style_box(frame, Rect2(0, 0, 142, 158))
	var font := Letters.face()
	var valid := cost <= energy
	var hue := Color("86f2de") if valid else Color("ff8779")
	var amount := (
		str(energy)
		if cost < 0
		else ("%d → %d" % [energy, energy - cost] if valid else "Нужно %d" % cost)
	)
	draw_string(font, Vector2(7, 23), "Энергия", HORIZONTAL_ALIGNMENT_CENTER, 128, 15, hue)
	draw_string(font, Vector2(7, 50), amount, HORIZONTAL_ALIGNMENT_CENTER, 128, 23, hue)
	for i in 10:
		var color := Color("453956")
		if i < energy:
			color = Color("ffbb55") if cost >= 0 and i >= energy - cost else hue
		draw_rect(Rect2(12 + i * 12, 59, 9, 12), color)
	draw_string(
		font,
		Vector2(14, 95),
		"Флоп    %d / 5" % meter,
		HORIZONTAL_ALIGNMENT_LEFT,
		118,
		16,
		Color("ffd880")
	)
	for i in 5:
		draw_rect(Rect2(12 + i * 24, 103, 21, 7), Color("ffd880") if i < meter else Color("51435e"))
	draw_string(font, Vector2(14, 139), "В руке     %d" % cards, HORIZONTAL_ALIGNMENT_LEFT, 117, 16)
