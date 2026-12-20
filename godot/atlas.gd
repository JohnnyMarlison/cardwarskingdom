extends Control
signal changed
signal hover_info(text: String)
signal open_city(q: int)
signal travel(id: int)
const Trip = preload("res://journey.gd")
const COLORS = ["abc35a", "e3a1ad", "579781", "7962a0", "efc680", "31637a"]
const ROOFS = ["b0442f", "ac377c", "395952", "467bbc"]
const INK = Color("28283e")
const GOLD = Color("ffda76")

var board
var trip: Trip
var path: Array = []
var focus := Vector2.ZERO
var scale_px := 48.0
var world := preload("res://overland.gd").new()
var inspect := Label.new()
var anchor := Vector2.ZERO
var panning := false
var hovered := -1
var fog: CanvasTexture


func center_on(id: int) -> void:
	if world.is_inside_tree():
		focus = Vector2(trip.cell(id)) + Vector2.ONE * .5
		pan(Vector2.ZERO)
		return
	add_child(world)
	world.setup(trip, size, board)
	fog = CanvasTexture.new()
	fog.diffuse_texture = ImageTexture.create_from_image(
		preload("res://adventure/fog.gd").make_image(trip.state.seen, Trip.W)
	)
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(_resize_world)
	mouse_exited.connect(_mouse_left)
	add_child(inspect)
	inspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inspect.add_theme_font_override("font", preload("res://lettering.gd").face())
	inspect.add_theme_font_size_override("font_size", 19)
	inspect.add_theme_color_override("font_color", GOLD)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("101d30fa")
	frame.border_color = Color("d8ad62")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(2)
	frame.set_content_margin_all(10)
	frame.shadow_color = Color("00000099")
	frame.shadow_size = 4
	inspect.add_theme_stylebox_override("normal", frame)
	focus = Vector2(trip.cell(id)) + Vector2.ONE * .5
	pan(Vector2.ZERO)


func _resize_world() -> void:
	if world.is_inside_tree() and size.x > 0 and size.y > 0:
		world.size = Vector2i(size)
		pan(Vector2.ZERO)


func _mouse_left() -> void:
	inspect.hide()
	hovered = -1
	path.clear()
	queue_redraw()
	tooltip_text = ""
	hover_info.emit("")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		inspect.hide()
		panning = false


func pan(delta: Vector2) -> void:
	var span := (size / (scale_px * 2)).min(Vector2.ONE * Trip.W * .5)
	focus = (focus + delta).clamp(span, Vector2.ONE * Trip.W - span)
	world.frame(focus, scale_px)
	changed.emit()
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
			inspect.hide()
			pan(-event.relative / scale_px)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if not event.pressed:
			inspect.hide()
			panning = false
			return
		anchor = m
		panning = false
		var tile := Vector2i(((m - size * .5) / scale_px + focus).floor())
		if tile.x < 0 or tile.y < 0 or tile.x >= Trip.W or tile.y >= Trip.W:
			return
		var id := tile.x + tile.y * Trip.W
		if id in trip.state.seen:
			inspect.text = report(id)
			inspect.reset_size()
			inspect.position = (m + Vector2(12, 12)).min(size - inspect.size).max(Vector2.ZERO)
			inspect.show()
		return
	if not Rect2(Vector2.ZERO, size).has_point(m):
		return
	var tile := Vector2i(((m - size * .5) / scale_px + focus).floor())
	if tile.x < 0 or tile.y < 0 or tile.x >= Trip.W or tile.y >= Trip.W:
		return
	var id := tile.x + tile.y * Trip.W
	var s := trip.state
	if event is InputEventMouseMotion and hovered != id:
		hovered = id
		path = trip.route(s.pos, id) if id in s.seen else []
		# Hover belongs to the status bar, never the default popup tooltip.
		tooltip_text = ""
		hover_info.emit(report(id).split("\n")[0] if id in s.seen else "Не разведано")
		queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if id == s.pos and trip.town() >= 0:
					open_city.emit(trip.town())
				elif id in s.seen and id != s.pos:
					_request(id)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var world_at_pointer := focus + (m - size * .5) / scale_px
				scale_px = clampf(
					scale_px + (6 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -6), 30, 72
				)
				focus = world_at_pointer - (m - size * .5) / scale_px
				pan(Vector2.ZERO)


func _request(id: int) -> void:
	var s := trip.state
	var prev: int = s.pos
	var left: int = s.moves
	for step in trip.route(prev, id):
		left -= trip.step_cost(step, prev)  # H09: та же цена, что в move() и превью
		if left < 0:
			break
		if step in s.guards or step == s.bot:
			if step not in s.seen or s.army.is_empty():
				break
			var dialog := ConfirmationDialog.new()
			dialog.title = "Разведка • на пути противник"
			dialog.dialog_text = report(step) + "\n\nПогибшие бойцы покинут отряд. Вступить в бой?"
			dialog.ok_button_text = "В бой"
			dialog.cancel_button_text = "Отмена"
			add_child(dialog)
			dialog.confirmed.connect(travel.emit.bind(id))
			dialog.canceled.connect(dialog.queue_free)
			dialog.popup_centered()
			return
		prev = step
	travel.emit(id)


func report(id: int) -> String:
	var s := trip.state
	if id not in s.seen:
		return "Не разведано"
	var text: String = [
		"Кукурузные поля", "Карамель", "Трясина", "Тёмная пустошь", "Пески", "Граница"
	][trip.zone(id)]
	if id in s.sites:
		var kind: int = s.sites[id]
		text = Trip.SITES[kind]
		if kind == 0:
			text += " • " + Trip.REALMS[trip.faction(s.towns.find(id))]
		if id in s.taken:
			text += "  •  Посещено"
		if kind == 0:
			text += "\nДоход: 150 золота в день"
		elif kind == 11:
			text += "\nДоход: 100 золота в день"
		elif kind in [1, 2, 7, 8, 9, 10]:
			text += "\nДоход: +1 в день"
		elif id not in s.taken:
			match kind:
				3:
					text += "\nЗнание +1"
				4:
					text += "\nПроход в пески • 350 золота"
				5:
					var n: int = s.loot[id]
					text += (
						"\n%s • %s +%d"
						% [
							Trip.RELICS[n],
							["Атака", "Защита", "Чары", "Знание"][n],
							2 if s.values[id] >= 25000 else 1
						]
					)
				6:
					text += "\nЗолото: %d" % maxi(25, roundi(s.values[id] / 50.0))
				18:
					text += "\nЗахватите: свой пул и найм на месте"
	if id == s.bot:
		# M08 (аудит): звёзды силы — после разведки; босс-герой «4–5».
		return text + "\nВражеский герой • 4–5 бойцов • ★★★★"
	if id in s.guards:
		var key: String = s.guards[id][0]
		var count: int = s.guards[id].size()
		var estimate := (
			"1–2 бойца"
			if count <= 2
			else ("4–5 бойцов" if count == 5 or (count == 4 and id in Trip.GATE) else "2–4 бойца")
		)
		text += (
			"\nДозорный: "
			+ preload("res://grimoire.gd").NAMES.get(key, board.game.data.cards[key].name)
		)
		# M08 (аудит заглушек): звёзды силы по точному составу — видны после
		# разведки (report открывается только для seen-клеток).
		text += "\nОхрана: " + estimate + " • " + "★".repeat(mini(count, 5))
	elif id in s.sites:
		text += "\nБез охраны"
	return text


func _star_row(c: Vector2, n: int) -> void:
	# M08 (аудит): ряд из n пятиконечных звёзд силы над дозорным.
	var step := 9.0
	var x0: float = c.x - (n - 1) * step * 0.5
	for i in n:
		var center := Vector2(x0 + i * step, c.y)
		var pts := PackedVector2Array()
		for k in 10:
			var ang := -PI / 2.0 + k * PI / 5.0
			var rr := 4.5 if k % 2 == 0 else 1.9
			pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
		draw_colored_polygon(pts, Color("ffd75e"))


func _markers(start: Vector2) -> void:
	var s := trip.state
	for i in s.sites:
		if i not in s.seen:
			continue
		var p: Vector2 = (Vector2(trip.cell(i)) + Vector2.ONE * .5 - start) * scale_px
		if not Rect2(Vector2.ZERO, size).grow(scale_px).has_point(p):
			continue
		if i in s.guards or i == s.bot:
			var at := p + Vector2(.33, .31) * scale_px
			draw_circle(at, 9, INK)
			draw_circle(at, 7, Color("cb2336"))
			draw_line(at + Vector2.UP * 5, at + Vector2.DOWN, Color.WHITE, 2, true)
			draw_circle(at + Vector2.DOWN * 4, 1.25, Color.WHITE)
			# M08: звёзды силы охраны (разведка) — над дозорным.
			var stars_n: int = mini(s.guards[i].size(), 5) if i in s.guards else 4
			_star_row(at + Vector2(0, -14), stars_n)
		if i in s.taken and s.sites[i] not in [3, 4, 5, 6]:
			var at := p + Vector2(-.32, .31) * scale_px
			draw_circle(at, 6, INK)
			draw_circle(at, 4, Color.AQUAMARINE)


func _draw() -> void:
	var s := trip.state
	var start := focus - size / (2 * scale_px)
	draw_texture(world.get_texture(), Vector2.ZERO)
	# Hidden cells are fully opaque; the translucent fringe lies on explored cells only.
	if fog != null:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		draw_texture_rect(fog, Rect2(-start * scale_px, Vector2.ONE * Trip.W * scale_px), false)
	if hovered >= 0 and hovered in s.seen:
		draw_rect(
			Rect2((Vector2(trip.cell(hovered)) - start) * scale_px, Vector2.ONE * scale_px),
			GOLD,
			false,
			2
		)
	var budget: int = s.moves
	var prev: int = s.pos
	for i in path:
		if i not in s.seen:
			break
		budget -= trip.step_cost(i, prev)  # H08/H09: та же цена, что в move()
		prev = i
		var p: Vector2 = (Vector2(trip.cell(i)) + Vector2.ONE * .5 - start) * scale_px
		draw_circle(p, 5, INK)
		draw_circle(p, 3, Color.GREEN_YELLOW if budget >= 0 else Color.SALMON)
		if i in s.guards or i == s.bot:
			break
	_markers(start)
	_hero_portraits(start)


func _hero_portraits(start: Vector2) -> void:
	var s := trip.state
	for hero in s.party:
		var id := int(hero)
		var cell: int = int(s.pos) if id == int(s.hero) else int(s.party[hero].get("pos", -1))
		if cell < 0 or cell not in s.seen or id not in range(3):
			continue
		var center := (Vector2(trip.cell(cell)) + Vector2(.36, .58) - start) * scale_px
		center += Vector2(0, -scale_px * .44)
		if not Rect2(Vector2.ZERO, size).grow(18).has_point(center):
			continue
		var side := clampf(scale_px * .38, 13, 24)
		draw_circle(center, side * .56, Color("1b2636"))
		draw_arc(
			center,
			side * .56,
			0,
			TAU,
			20,
			GOLD if id == int(s.hero) else Color("7299c4"),
			1.5,
			true
		)
		var texture := preload("res://paintings.gd").find("H%d" % id)
		if texture:
			draw_texture_rect(
				texture, Rect2(center - Vector2.ONE * side * .5, Vector2.ONE * side), false
			)
