extends Control
signal travel(id: int)
const COLORS = ["b76a53", "7aab59", "5979ae", "b69a69", "d6ad54", "233744"]
var trip
var path: Array = []


func _gui_input(event: InputEvent) -> void:
	var p := Vector2i(get_local_mouse_position() / 30)
	var id := p.x + p.y * 29
	if event is InputEventMouseMotion:
		path = trip.route(trip.state.pos, id)
		tooltip_text = trip.SITES[trip.state.sites[id]] if id in trip.state.sites else ""
		if id in trip.state.get("values", {}):
			tooltip_text += " • Ценность %d" % trip.state.values[id]
		queue_redraw()
	elif (
		event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	):
		travel.emit(id)


func _draw() -> void:
	var s: Dictionary = trip.state
	for i in 551:
		var p := Vector2(trip.cell(i)) * 30
		var hue := Color(COLORS[trip.zone(i)])
		if i in trip.GATE:
			hue = Color("af8355")
		draw_rect(Rect2(p, Vector2.ONE * 29), hue.darkened((i * 37 % 13) * .008))
		if i in path:
			draw_circle(p + Vector2.ONE * 15, 4, Color.WHITE)
		if i in s.sites and (i not in s.taken or s.sites[i] < 3 or s.sites[i] >= 7):
			draw_circle(p + Vector2.ONE * 15, 14, Color("222438"))
			draw_string(
				preload("res://lettering.gd").face(),
				p + Vector2(0, 22),
				["З", "Л", "Р", "О", "!", "А", "$", "Рт", "С", "К", "См", "Зл"][s.sites[i]],
				HORIZONTAL_ALIGNMENT_CENTER,
				30,
				19,
				Color("fff1b8")
			)
			if i in s.guards:
				draw_circle(p + Vector2(25, 5), 5, Color("ff4a35"))
		if i == s.pos or i == s.bot:
			draw_arc(
				p + Vector2.ONE * 15,
				13,
				0,
				TAU,
				32,
				Color("ff3845" if i == s.bot else "5affed"),
				4,
				true
			)
			draw_colored_polygon(
				PackedVector2Array([p + Vector2(8, 4), p + Vector2(24, 10), p + Vector2(8, 16)]),
				Color.RED if i == s.bot else Color.CYAN
			)
