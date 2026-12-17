extends Control
signal travel(id: int)
const Trip = preload("res://journey.gd")
const COLORS = ["abc35a", "e3a1ad", "579781", "b6e2ed", "efc680", "31637a"]
const ROOFS = ["b0442f", "ac377c", "395952", "467bbc"]
const INK = Color("28283e")
const GOLD = Color("ffda76")
const MINI = Rect2(741, 441, 121, 121)
var trip: Trip
var path: Array = []
var focus := Vector2.ZERO
var scale_px := 48.0
var world := preload("res://overland.gd").new()
var inspect := Label.new()
var anchor := Vector2.ZERO
var panning := false
var hovered := -1


func center_on(id: int) -> void:
	add_child(world)
	world.setup(trip, size)
	add_child(inspect)
	inspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspect.add_theme_font_override("font", preload("res://lettering.gd").face())
	inspect.add_theme_font_size_override("font_size", 19)
	inspect.add_theme_color_override("font_color", GOLD)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("30202af7")
	frame.border_color = GOLD
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(9)
	frame.set_content_margin_all(16)
	inspect.add_theme_stylebox_override("normal", frame)
	focus = Vector2(trip.cell(id)) + Vector2.ONE * .5
	pan(Vector2.ZERO)


func pan(delta: Vector2) -> void:
	var span := size / (scale_px * 2)
	focus = (focus + delta).clamp(span, Vector2.ONE * Trip.W - span)
	world.frame(focus, scale_px)
	inspect.hide()
	hovered = -1
	path.clear()
	tooltip_text = ""
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var m: Vector2 = event.position
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		if panning or m.distance_to(anchor) > 5:
			panning = true
			pan(-event.relative / scale_px)
		return
	if event is InputEventMouseButton and event.pressed:
		inspect.hide()
		anchor = m
		panning = false
	if not Rect2(Vector2.ZERO, size).has_point(m):
		return
	var tile := Vector2i(((m - size * .5) / scale_px + focus).floor())
	var id := tile.x + tile.y * Trip.W
	var s := trip.state
	if MINI.has_point(m):
		tooltip_text = "Обзор местности"
		if event is InputEventMouseButton and event.pressed:
			focus = (m - MINI.position) / MINI.size * Trip.W
			pan(Vector2.ZERO)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if not event.pressed and not panning and id in s.seen:
			inspect.text = report(id)
			inspect.reset_size()
			inspect.position = (m + Vector2(12, 12)).min(size - inspect.size)
			inspect.show()
		return
	if event is InputEventMouseMotion and hovered != id:
		hovered = id
		path = trip.route(s.pos, id) if id in s.seen else []
		tooltip_text = "Не разведано" if id not in s.seen else ""
		if id in s.seen and id in s.sites:
			tooltip_text = Trip.SITES[s.sites[id]]
		queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if id in s.seen and id != s.pos:
					travel.emit(id)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				scale_px = clampf(
					scale_px + (6 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -6), 30, 72
				)
				pan(Vector2.ZERO)


func report(id: int) -> String:
	var s := trip.state
	var text: String = ["Колосья", "Карамель", "Трясина", "Ледники", "Пески", "Граница"][trip.zone(
		id
	)]
	if id in s.sites:
		text = Trip.SITES[s.sites[id]]
		if id in s.taken:
			text += "  •  Посещено"
		elif s.sites[id] == 5:
			text += "\n" + Trip.RELICS[s.loot[id]]
		elif s.sites[id] == 6:
			text += "\nЗолото: %d" % maxi(25, roundi(s.values[id] / 50.0))
	if id == s.bot:
		return text + "\nВражеский герой • 4–5 бойцов"
	if id in s.guards:
		var count: int = s.guards[id].size()
		text += (
			"\nОхрана: "
			+ ("1–2 бойца" if count <= 2 else ("2–4 бойца" if count <= 4 else "4–5 бойцов"))
		)
	elif id in s.sites:
		text += "\nБез охраны"
	return text


func _draw() -> void:
	var s := trip.state
	var start := focus - size / (2 * scale_px)
	draw_texture(world.get_texture(), Vector2.ZERO)
	if hovered >= 0:
		draw_rect(
			Rect2((Vector2(trip.cell(hovered)) - start) * scale_px, Vector2.ONE * scale_px),
			GOLD,
			false,
			2
		)
	var budget: int = s.moves
	var prev: int = s.pos
	for i in path:
		budget -= 141 if trip.cell(prev).distance_squared_to(trip.cell(i)) == 2 else 100
		prev = i
		var p: Vector2 = (Vector2(trip.cell(i)) + Vector2.ONE * .5 - start) * scale_px
		draw_circle(p, 5, INK)
		draw_circle(p, 3, Color.GREEN_YELLOW if budget >= 0 else Color.SALMON)
		if i in s.guards or i == s.bot:
			break
	draw_rect(MINI, INK)
	var unit := MINI.size.x / Trip.W
	for i in s.seen:
		draw_rect(
			Rect2(MINI.position + Vector2(trip.cell(i)) * unit, Vector2.ONE * (unit + .3)),
			Color(COLORS[trip.zone(i)])
		)
	draw_rect(Rect2(MINI.position + start * unit, size / scale_px * unit), Color.WHITE, false, 1)
	draw_circle(MINI.position + Vector2(trip.cell(s.pos)) * unit, 3, Color.CYAN)
	draw_rect(MINI, GOLD, false, 2)
