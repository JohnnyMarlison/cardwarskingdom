extends Control
const Trip = preload("res://journey.gd")
const Map = preload("res://atlas.gd")
const COLORS = Map.COLORS
const GOLD = Map.GOLD
const INK = Color("100e20")
const MINI = Rect2(0, 0, 166, 166)
var atlas: Map


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		atlas.focus = event.position / size * Trip.W
		atlas.pan(Vector2.ZERO)


func _draw() -> void:
	var trip := atlas.trip
	var s := trip.state
	var start := atlas.focus - atlas.size / (2 * atlas.scale_px)
	draw_rect(MINI, INK)
	var unit := MINI.size.x / Trip.W
	for i in s.seen:
		draw_rect(
			Rect2(MINI.position + Vector2(trip.cell(i)) * unit, Vector2.ONE * (unit + .3)),
			Color(COLORS[trip.zone(i)])
		)
	for id in s.towns + Trip.GATE:
		if id in s.seen:
			draw_circle(
				MINI.position + Vector2(trip.cell(id)) * unit,
				2.3,
				Color.RED if id in Trip.GATE and id in s.guards else GOLD
			)
	if s.bot in s.seen:
		draw_circle(MINI.position + Vector2(trip.cell(s.bot)) * unit, 3, Color.RED)
	draw_rect(
		Rect2(MINI.position + start * unit, atlas.size / atlas.scale_px * unit),
		Color.WHITE,
		false,
		1
	)
	draw_circle(MINI.position + Vector2(trip.cell(s.pos)) * unit, 3, Color.CYAN)
	draw_rect(MINI, GOLD, false, 2)
