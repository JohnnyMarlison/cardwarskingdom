extends "res://arena.gd"

const Battle = preload("res://battle.gd")
const LANDS = ["Кукуруза +1 ATK", "Конфеты +1 HP", "Болото +лечение", "Лёд +заморозка"]
var game: Battle
var panel := CanvasLayer.new()
var hand := HBoxContainer.new()
var hint := Label.new()
var resources := Label.new()
var selection := ""
var source := -1
var offset := 0
var origin := Vector2.ZERO
var dragging := false
var marker: MeshInstance3D
var controls := []
var flip_button: Button
var hero_button: Button
var next_ai := 0.0
var board_content: Dictionary


func caption(at: Vector2, width: int, font_size: int) -> Label:
	var label := Label.new()
	panel.add_child(label)
	label.position = at
	label.size = Vector2(width, 36)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func button(title: String, x: int, y: int, w: int, callback: Callable) -> Button:
	var btn := Button.new()
	panel.add_child(btn)
	btn.text = title
	btn.position = Vector2(x, y)
	btn.size = Vector2(w, 45)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(callback)
	return btn


func _ready() -> void:
	board_content = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
	game = Battle.new(board_content, randi())
	replay = {"opponent": board_content.opponent, "frames": []}
	landscape()
	camera.size = 11.4
	camera.v_offset = -0.8
	add_child(panel)
	hud.free()
	panel.add_child(footer)
	footer.hide()
	hud = caption(Vector2(0, 10), 1280, 23)
	resources = caption(Vector2(0, 49), 1280, 18)
	resources.modulate = Color("94f4db")
	hint = caption(Vector2(20, 533), 1240, 17)
	hint.modulate = Color("ffe195")
	hand.position = Vector2(107, 583)
	hand.add_theme_constant_override("separation", 8)
	panel.add_child(hand)
	flip_button = button("Флюп", 22, 226, 143, select_mode.bind("flip"))
	hero_button = button("Сила +2", 22, 282, 143, select_mode.bind("hero"))
	controls = [
		flip_button, hero_button, button("Конец хода", 1114, 282, 145, command.bind("end", 0, 0))
	]
	button("Снова  [R]", 1114, 226, 145, restart)
	button("‹", 30, 609, 58, page.bind(-1))
	button("›", 1193, 609, 58, page.bind(1))
	marker = cube(self, Vector3.ZERO, Vector3(2.38, 0.012, 2.76), "64b796")
	marker.visible = false
	refresh()
	if "--check-duel" in OS.get_cmdline_user_args():
		check_duel()


func restart() -> void:
	get_tree().reload_current_scene()


func locked() -> bool:
	return game.active != 0 or game.winner != -1


func page(direction: int) -> void:
	offset = clampi(offset + direction, 0, maxi(0, game.sides[0].hand.size() - 6))
	refresh_hand()


func refresh_hand() -> void:
	for node in hand.get_children():
		hand.remove_child(node)
		node.queue_free()
	var cards: Array = game.sides[0].hand
	offset = mini(offset, maxi(0, cards.size() - 6))
	for i in range(offset, mini(cards.size(), offset + 6)):
		var c: Dictionary = game.data.cards[cards[i]]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(171, 105)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 14)
		var available: bool = (
			game.cheap(cards[i]) if not game.turn else game.sides[0].energy >= c.cost
		)
		btn.disabled = locked() or not available
		var label: String = c.name
		if label.length() > 18:
			label = label.replace("Maize ", "Maize\n")
		btn.text = (
			"◆ %d\n%s\n%s"
			% [c.cost, label, "%d ATK  •  %d HP" % [c.atk, c.hp] if c.hp else "Заклинание"]
		)
		btn.tooltip_text = c.text
		btn.button_down.connect(select_card.bind(i))
		hand.add_child(btn)


func select_card(i: int) -> void:
	if locked():
		return
	selection = "play"
	source = i
	dragging = true
	origin = get_viewport().get_mouse_position()
	var c: Dictionary = game.data.cards[game.sides[0].hand[i]]
	hint.text = c.name + "  •  " + c.text + "  •  Выберите дорожку"


func select_mode(mode: String) -> void:
	if locked() or not game.turn:
		return
	selection = mode
	source = -1
	hint.text = (
		"Выберите своего бойца с флюпом, затем цель"
		if mode == "flip"
		else "Выберите союзника • +2 ATK до конца хода, раз за бой"
	)


func refresh() -> void:
	render_frame(game.frame())
	var a: Dictionary = game.sides[0]
	resources.text = (
		"Энергия %d   •   Урон герою %d/2   •   Флюп %d/5   •   Карт в руке: %d"
		% [a.energy, game.pressure, a.meter, a.hand.size()]
	)
	for btn in controls:
		btn.disabled = locked() or game.turn == 0
	hero_button.disabled = hero_button.disabled or game.skill_used
	refresh_hand()
	hint.text = "Выберите бойца и цель напротив. Перетаскивание даёт заклинание. ПКМ — отмена."
	if game.turn == 0:
		hint.text = "Расстановка: перетащите доступное существо в нижний ряд. Первый призыв бесплатный."
	if game.active == 1:
		hint.text = "Ход соперника…"
	if game.winner != -1:
		hint.text = ("Победа!" if game.winner == 0 else "Поражение") + "   •   R — новая партия"
		hud.text = hint.text


func command(kind: String, i: int, j: int) -> void:
	if locked():
		return
	var ok: bool = game.act(kind, i, j)
	selection = ""
	source = -1
	dragging = false
	if not ok:
		hint.text = "Действие недоступно: проверьте цель, энергию и готовность бойца."
		return
	offset = 0
	next_ai = 0.65
	refresh()


func cell(pos: Vector2) -> Vector2i:
	var ray := camera.project_ray_origin(pos)
	var hit = Plane(Vector3.UP, 0.3).intersects_ray(ray, camera.project_ray_normal(pos))
	if hit != null:
		for j in 4:
			for p in 2:
				var delta: Vector3 = hit - point(j, p)
				if absf(delta.x) < 1.35 and absf(delta.z) < 1.56:
					return Vector2i(j, p)
	return Vector2i(-1, -1)


func choose(square: Vector2i, pos: Vector2) -> void:
	var lane := square.x
	if selection in ["play", "hero"]:
		command(selection, maxi(source, 0), lane)
	elif source >= 0:
		if selection == "attack" and square.y != 1:
			hint.text = "Выберите противоположную ячейку или отмените выбор правой кнопкой."
			return
		command(selection, source, lane)
	elif square.y == 0 and game.sides[0].row[lane]:
		var unit: Dictionary = game.sides[0].row[lane]
		if unit.tired:
			hint.text = "Этот боец отдыхает до следующего хода."
			return
		source = lane
		if selection != "flip":
			selection = "attack"
		origin = pos
		dragging = true
		hint.text = (
			game.data.cards[unit.key].text
			if selection == "flip"
			else "Атакуйте ячейку напротив • перетащите бойца для добора"
		)


func _input(event: InputEvent) -> void:
	if locked() or not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		source = -1
		selection = ""
		dragging = false
		hint.text = "Выбор отменён"
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and dragging:
		dragging = false
		var target := cell(event.position)
		if target.x < 0 or origin.distance_to(event.position) < 12:
			return
		if selection == "attack" and target.y == 1:
			command("drag", source, target.x)
		elif selection in ["flip", "play"]:
			command(selection, source, target.x)


func _unhandled_input(event: InputEvent) -> void:
	if locked() or not event is InputEventMouseButton:
		return
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var target := cell(event.position)
		if target.x >= 0:
			choose(target, event.position)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		restart()


func _process(delta: float) -> void:
	angle = clampf(angle + Input.get_axis("ui_left", "ui_right") * delta, -0.23, 0.23)
	aim()
	var target := cell(get_viewport().get_mouse_position())
	marker.visible = target.x >= 0 and not locked()
	if marker.visible:
		marker.position = point(target.x, target.y) + Vector3.UP * 0.04
	if game.winner != -1 or game.active == 0:
		return
	next_ai -= delta
	if next_ai <= 0:
		game.bot()
		next_ai = 0.65
		refresh()


func check_duel() -> void:
	for seed_value in 50:
		game = Battle.new(board_content, seed_value)
		assert(not game.act("end"))
		for i in game.sides[0].hand.size():
			if game.act("play", i, 0):
				break
		for step in 500:
			if game.winner != -1:
				break
			game.bot()
			if seed_value == 0:
				refresh()
		if game.winner == -1:
			push_error("Unfinished duel")
			get_tree().quit(1)
			return
	print("DUEL_OK 50")
	get_tree().quit()
