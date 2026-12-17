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
var hovered := -1


func center_on(id: int) -> void:
	focus = Vector2(trip.cell(id)) + Vector2.ONE * .5
	pan(Vector2.ZERO)


func pan(delta: Vector2) -> void:
	var span := size / (scale_px * 2)
	focus = (focus + delta).clamp(span, Vector2.ONE * Trip.W - span)
	hovered = -1
	path.clear()
	tooltip_text = ""
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var m: Vector2 = event.position
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		pan(-event.relative / scale_px)
		return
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
	if event is InputEventMouseMotion and hovered != id:
		hovered = id
		path = trip.route(s.pos, id) if id in s.seen else []
		tooltip_text = "Не разведано" if id not in s.seen else ""
		if id in s.seen and id in s.sites:
			tooltip_text = Trip.SITES[s.sites[id]]
			if id in s.guards:
				tooltip_text += " • Охрана: %d" % s.guards[id].size()
			if id in s.values:
				tooltip_text += " • Ценность %d" % s.values[id]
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


func poly(points: Array, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0, points.size(), 2):
		pts.append(Vector2(points[i], points[i + 1]))
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, INK, 1.5, true)


func tree(x: int, y: int, c: Color) -> void:
	draw_line(Vector2(x, y), Vector2(x, y - 11), INK, 4)
	poly([x - 9, y - 6, x, y - 27, x + 9, y - 6], c)
	draw_line(Vector2(x, y - 23), Vector2(x - 5, y - 10), c.lightened(.32), 2)


func land(i: int, z: int) -> void:
	var hue := Color(COLORS[z])
	draw_rect(Rect2(-24, -24, 49, 49), hue.darkened((i * 37 % 11) * .007))
	draw_rect(Rect2(-24, -24, 48, 48), Color("19293921"), false, 1)
	if i in trip.state.roads:
		var horizontal := trip.cell(i).y == 27
		draw_rect(Rect2(-24, -8, 49, 16) if horizontal else Rect2(-8, -24, 16, 49), Color("dba566"))
	elif z == 5 and i not in Trip.GATE:
		if i % 5 < 2:
			poly([-24, 18, -6, -22, 9, -4, 14, -12, 24, 18], Color("686788"))
			poly([-14, -5, -6, -22, 3, -10, -4, -12], Color.WHITE)
		else:
			draw_polyline(
				PackedVector2Array(
					[Vector2(-16, 2), Vector2(-5, -2), Vector2(7, 2), Vector2(16, 0)]
				),
				Color("7fbfcb"),
				2
			)
	elif i in trip.state.walls:
		var leaf := Color(["548235", "ce518a", "215b50", "6196ac", "ac713e"][z])
		tree(-11, 10, leaf)
		tree(9, 6, leaf)
		tree(1, 21, leaf.lightened(.12))
	else:
		for j in 3:
			var p := Vector2((i * 17 + j * 11) % 40 - 20, (i * 23 + j * 7) % 40 - 20)
			draw_line(p, p + Vector2(2, -4), hue.darkened(.22), 2)


func site(i: int, k: int) -> void:
	var s := trip.state
	draw_circle(Vector2(0, 5), 18, Color("28253b60"))
	match k:
		0, 4:
			var roof := Color(ROOFS[trip.faction(s.towns.find(i))]) if k == 0 else Color("904638")
			for x in [-13, 13, 0]:
				var y := -9 if x == 0 else 0
				poly([x - 7, y - 5, x + 7, y - 5, x + 7, 15, x - 7, 15], Color("ffe2ad"))
				poly([x - 10, y - 4, x, y - 18, x + 10, y - 4], roof)
				draw_line(Vector2(x, y), Vector2(x, y + 5), INK, 3)
			draw_rect(Rect2(-4, 6, 8, 10), INK)
		5:
			poly([-12, -5, 0, -18, 12, -5, 0, 15], Color("9a55fa"))
			poly([-12, -5, 0, -18, 0, -3], Color("e5dbff"))
		6:
			poly([-16, -8, 14, -8, 14, 12, -16, 12], Color("a85b33"))
			draw_rect(Rect2(-15, -4, 29, 4), GOLD)
			draw_rect(Rect2(-4, -5, 7, 9), GOLD)
		3:
			draw_circle(Vector2.ZERO, 14, INK)
			draw_circle(Vector2.ZERO, 11, Color("81cdff"))
			draw_arc(Vector2.ZERO, 17, 0, TAU, 28, GOLD, 2)
		_:
			poly([-20, 14, -13, -9, 1, -15, 15, -6, 20, 14], Color("897478"))
			draw_rect(Rect2(-9, -4, 18, 18), INK)
			var gem := Color(
				[
					"ffffff",
					"bf6635",
					"bec7dc",
					"ffffff",
					"ffffff",
					"ffffff",
					"ffffff",
					"64cce0",
					"ffe866",
					"ef4861",
					"ad7ef1",
					"ffb432"
				][k]
			)
			poly([-9, -11, 0, -19, 9, -11, 0, -2], gem)
	if i in s.guards:
		poly([7, 4, 22, 4, 21, 16, 15, 22, 8, 16], Color("c83142"))
		draw_line(Vector2(14, 7), Vector2(14, 15), Color.WHITE, 3)
	elif i in s.taken:
		draw_circle(Vector2(15, -14), 5, Color.AQUAMARINE)


func _draw() -> void:
	var s := trip.state
	var start := focus - size / (2 * scale_px)
	draw_rect(Rect2(Vector2.ZERO, size), Color("19263b"))
	for i in s.seen:
		var p: Vector2 = (Vector2(trip.cell(i)) + Vector2.ONE * .5 - start) * scale_px
		if not Rect2(Vector2.ZERO, size).grow(scale_px).has_point(p):
			continue
		draw_set_transform(p, 0, Vector2.ONE * scale_px / 48)
		land(i, trip.zone(i))
		if i in s.sites and (i not in s.taken or s.sites[i] < 3 or s.sites[i] >= 7):
			site(i, s.sites[i])
		if i in [s.pos, s.bot]:
			var c := Color.RED if i == s.bot else Color.CYAN
			draw_circle(Vector2.ZERO, 17, INK)
			draw_circle(Vector2.ZERO, 14, c)
			poly([-10, 10, 0, -12, 10, 10, 0, 6], INK)
		if i == hovered:
			draw_rect(Rect2(-23, -23, 46, 46), GOLD, false, 2)
	draw_set_transform(Vector2.ZERO)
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
