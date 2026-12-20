extends Control
const Trip = preload("res://journey.gd")
const Map = preload("res://atlas.gd")
const COLORS = Map.COLORS
const GOLD = Map.GOLD
const INK = Color("100e20")
var atlas: Map
var terrain: ImageTexture


func _square() -> Rect2:
	var edge := minf(size.x, size.y)
	return Rect2((size - Vector2.ONE * edge) * .5, Vector2.ONE * edge)


func _move(point: Vector2) -> void:
	var rect := _square()
	var normalized := ((point - rect.position) / rect.size).clamp(Vector2.ZERO, Vector2.ONE)
	atlas.focus = normalized * Trip.W
	atlas.pan(Vector2.ZERO)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_move(event.position)
		accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_move(event.position)
		accept_event()


func _draw() -> void:
	if not is_instance_valid(atlas) or atlas.trip.state.is_empty():
		return
	var trip := atlas.trip
	var s := trip.state
	var mini := _square()
	var unit := mini.size.x / Trip.W
	draw_rect(mini, INK)
	if terrain == null:
		var image := Image.create(Trip.W, Trip.W, false, Image.FORMAT_RGBA8)
		image.fill(INK)
		for i in s.seen:
			var p: Vector2i = trip.cell(i)
			image.set_pixelv(p, Color(COLORS[trip.zone(i)]))
		for i in s.roads:
			if i in s.seen:
				image.set_pixelv(trip.cell(i), Color("d9b976"))
		terrain = ImageTexture.create_from_image(image)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect(terrain, mini, false)
	for id in s.towns + Trip.GATE:
		if id in s.seen:
			draw_circle(
				mini.position + (Vector2(trip.cell(id)) + Vector2.ONE * .5) * unit,
				2.3,
				Color.RED if id in Trip.GATE and id in s.guards else GOLD
			)
	if s.bot in s.seen:
		draw_circle(
			mini.position + (Vector2(trip.cell(s.bot)) + Vector2.ONE * .5) * unit, 3, Color.RED
		)
	for h in s.party:
		var pos: int = int(s.pos) if int(h) == int(s.hero) else int(s.party[h].get("pos", -1))
		if pos >= 0 and pos in s.seen:
			draw_circle(
				mini.position + (Vector2(trip.cell(pos)) + Vector2.ONE * .5) * unit, 3, Color.CYAN
			)
	var start := atlas.focus - atlas.size / (2 * atlas.scale_px)
	var view := (
		Rect2(mini.position + start * unit, atlas.size / atlas.scale_px * unit).intersection(mini)
	)
	draw_rect(view, Color.WHITE, false, 1)
	draw_rect(mini, GOLD, false, 2)
