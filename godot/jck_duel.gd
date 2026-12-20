# gdlint: disable=max-returns,max-file-lines
## Jebus Card Kingdom — визуальная дуэль (копия duel.gd) на rules-движке jck_rules.gd.
extends "res://arena.gd"

const Staging = preload("res://staging.gd")
const Art = preload("res://paintings.gd")
const Letters = preload("res://lettering.gd")
const Folio = preload("res://folio.gd")
const Battle = preload("res://jck_rules.gd")
const LANDS = ["Кукуруза +1 ATK", "Конфеты +1 HP", "Болото +лечение", "Лёд +заморозка"]
const Save = preload("res://campaign.gd")
const LESSON = [
	[
		"play", 0, 0,
		"Перетащите верхнего бойца слева на первую нижнюю ячейку. Первый призыв бесплатен."
	],
	["end", 0, 0, "Нажмите «Конец хода». Следующий ваш ход начнётся с 4 ОД."],
	["drag", 0, 2, "Атакуйте третью верхнюю позицию за 3 ОД. Удар даёт следующий слот книги."],
	["play", 3, 0, "Примените карту Corn Growth к своему бойцу за 1 энергию."]
]
var hub := preload("res://hub.gd").new()
var model: Save
var checking := false
var orbit_start := Vector2.ZERO
var orbit_base := Vector2.ZERO
var orbiting := false
var camera_intro: Tween = null
var rotated := false
var showcase := false
# Песочница (чат 19.12): оба ИИ играют сами, скорость/шаг/лог — на панели.
var sandbox := false
var sandbox_seed := 0
var sandbox_speed := 1
var sandbox_done := false
var sandbox_log: Array = []
var sandbox_hud: Label
var path_arrow := preload("res://aim_path.gd").new()
var practice := false
var lesson := 0
var recorded := false
var delay := 0.65
var portraits: Array[TextureRect] = []
var names: Array[Label] = []
var route_request: Dictionary = {}
var game  # без типа: встречи на карте (journey) до роут-шага идут на battle.gd
var audio := preload("res://soundscape.gd").new()
var panel := CanvasLayer.new()
var badges := preload("res://formation.gd").new()
var hand := Control.new()
var hint: Label
var resources := preload("res://vitals.gd").new()
var selection := ""
var source := -1
var slots: Dictionary = {}
var origin := Vector2.ZERO
var dragging := false
var guide := preload("res://guide.gd").new()
var previous_cell := Vector2i(-1, -1)
var controls := []
var border := preload("res://border.gd").new()
var fans := []
var next_ai := 0.0
# Постановка за столом (docs/godot.md 60–61): первая сдача карты летят
# из колоды; флаг ставит start_match и снимает refresh_hand.
var dealing := false
# Крупный план размышления (docs/godot.md 68–71): камера уходит к стороне
# ИИ на его ход и возвращается к игроку; в песочнице не используется.
var was_thinking := false
var history := VBoxContainer.new()
var banner: Label
var banner_motion: Tween
var impact_point := Vector3.ZERO
var pointer := Vector2.ZERO
var zoom_angle := 36.0
var board_content: Dictionary


func caption(at: Vector2, width: int, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", Letters.face(font_size >= 23))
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
	btn.add_theme_font_override("font", Letters.face())
	panel.add_child(btn)
	btn.text = title
	btn.position = Vector2(x, y)
	btn.size = Vector2(w, 45)
	btn.focus_mode = Control.FOCUS_NONE
	var leather := StyleBoxFlat.new()
	leather.bg_color = Color("225e79")
	leather.set_corner_radius_all(15)
	leather.border_color = Color("e2af64")
	leather.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", leather)
	btn.pressed.connect(callback)
	return btn


func _ready() -> void:
	add_child(preload("res://metrics.gd").new())
	var input_test := "--check-input" in OS.get_cmdline_user_args()
	var alpha_test := "--alpha-route" in OS.get_cmdline_user_args()
	checking = input_test or alpha_test or "--check-duel" in OS.get_cmdline_user_args()
	board_content = JSON.parse_string(FileAccess.get_file_as_string("res://duel.json"))
	for key in board_content.cards:
		var card: Dictionary = board_content.cards[key]
		if key in Battle.Book.FRONTIER:
			card.name = Battle.Book.FRONTIER[key]
		card.text = card.text.replace("Флюп:", "Приём:")
		if card.hp:
			card.cost = ceili(card.cost / 2.0)
			card.hp = 7 + 2 * int(card.hp)
			card.atk = maxi(2, int(card.atk))
	board_content.cards.C06.text = "Приём: +1 ATК всем кукурузным"
	board_content.cards.SP08.text = "Вернуть союзника в резерв"
	for id in ["N01", "N02", "B02"]:
		board_content.cards[id].text = (
			"Приём: взять карту из личной пятёрки" + (" • крит 12%" if id == "N02" else "")
		)
	board_content.cards.C05.text = "Страж • щит при призыве"
	board_content.cards.I03.text = "Броня 1 против обычных атак"
	board_content.cards.C03.text = "Приём: снять щит и нанести 2 урона"
	board_content.cards.B04.text = "Рывок"
	board_content.cards.I02.text = "Дальний удар • без ответа"
	board_content.cards.B03.text = "Лечится на 2 при нанесении урона"
	board_content.stages[5][1] = "Поддержка по чётным ходам"
	board_content.stages[3][1] = "Болото: +3 HP и лечение 1 при ударе"
	var effects := {
		"SP01": "%s урона цели",
		"SP05": "%s урона и яд",
		"SP07": "%s урона, лечение 2",
		"SP10": "%s всем и лёд",
		"SP12": "%s случайному врагу",
		"F01": "%s урона цели",
		"F04": "%s всем врагам"
	}
	for k in effects:
		board_content.cards[k].text = effects[k] % "Магия"
	game = Battle.new(board_content, randi())
	replay = {"opponent": board_content.opponent, "frames": []}
	landscape()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 36
	camera.v_offset = -1.18
	add_child(panel)
	panel.add_child(path_arrow)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(badges)
	add_child(audio)
	add_child(border)
	audio.enabled = not "--check-duel" in OS.get_cmdline_user_args()
	hud.free()
	panel.add_child(footer)
	footer.hide()
	for side in 2:
		var at := Vector2(23, 490) if not side else Vector2(1121, 16)
		var badge := Panel.new()
		panel.add_child(badge)
		badge.position = at
		badge.size = Vector2(136, 158)
		var plaque := StyleBoxFlat.new()
		plaque.bg_color = Color("292337")
		plaque.border_color = Color("ed7665" if side else "66dfd5")
		plaque.set_border_width_all(4)
		plaque.set_corner_radius_all(16)
		badge.add_theme_stylebox_override("panel", plaque)
		var face := TextureRect.new()
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.position = Vector2(21, 9)
		face.size = Vector2(94, 94)
		face.pivot_offset = face.size / 2
		badge.add_child(face)
		portraits.append(face)
		names.append(caption(at + Vector2(0, 98), 136, 14))
		var fan := preload("res://backs.gd").new()
		fan.enemy = side == 1
		fan.position = Vector2(68, 151 if side else 185)
		badge.add_child(fan)
		fans.append(fan)
	hud = caption(Vector2(0, 10), 1280, 23)
	resources.position = Vector2(23, 490)
	resources.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(resources)
	hint = caption(Vector2(20, 49), 1240, 17)
	hint.modulate = Color("ffe195")
	hand.position = Vector2(574, 514)
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hand)
	var avatar := Button.new()
	avatar.flat = true
	avatar.position = Vector2(23, 490)
	avatar.size = Vector2(136, 158)
	avatar.tooltip_text = "Книга флопа"
	avatar.pressed.connect(_show_flop)
	panel.add_child(avatar)
	history.position = Vector2(1144, 210)
	panel.add_child(history)
	banner = caption(Vector2(438, 94), 404, 28)
	banner.pivot_offset = Vector2(202, 23)
	banner.hide()
	var finish := button("Конец\nхода", 1151, 595, 100, command.bind("end", 0, 0))
	finish.size = Vector2(100, 100)
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color("148353")
	ring.set_border_width_all(5)
	ring.border_color = Color("ffd261")
	ring.set_corner_radius_all(50)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = ring.duplicate()
		style.bg_color = {
			"normal": Color("148353"),
			"disabled": Color("51495e"),
			"pressed": Color("13654a"),
			"hover": Color("21a662")
		}[state]
		finish.add_theme_stylebox_override(state, style)
	controls = [avatar, finish]
	var menu := button("", 12, 9, 46, leave)
	menu.tooltip_text = "В меню"
	var gear := preload("res://gear.gd").new()
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(gear)
	guide.board = self
	panel.add_child(guide)
	model = Save.new(board_content, "" if checking else "user://campaign.json")
	panel.hide()
	add_child(hub)
	hub.launch.connect(start_match)
	hub.preferences.connect(apply_options)
	var battle_layers := camera.cull_mask
	hub.visibility_changed.connect(func(): camera.cull_mask = 0 if hub.visible else battle_layers)
	camera.cull_mask = 0
	hub.setup(model)
	get_viewport().size_changed.connect(fit_window)
	fit_window()
	if input_test:
		var driver := preload("res://input_check.gd").new()
		if await driver.run(self):
			print("INPUT_OK")
			get_tree().quit()
		else:
			push_error("Mouse failed at %d [%s], %s" % [lesson, driver.fail_tag, hint.text])
			get_tree().quit(1)
	elif alpha_test:
		var driver := preload("res://alpha_route_check.gd").new()
		if await driver.run(self):
			print("ALPHA_ROUTE_OK")
			get_tree().quit()
		else:
			push_error("ALPHA_ROUTE_FAIL " + driver.fail_tag)
			get_tree().quit(1)
	elif checking:
		check_duel()


func restart() -> void:
	var chapter_code: int = -3
	if not sandbox:
		if hub.trip.pending >= 0:
			chapter_code = -2
		elif showcase:
			chapter_code = -1
		else:
			chapter_code = int(game.chapter)
	start_match(chapter_code, practice)


func apply_options(music: bool, quality: int, fast: bool) -> void:
	preload("res://harvest.gd").quality = quality
	audio.enabled = music and not checking
	delay = 0.25 if fast else 0.65
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	for child in get_children():
		if child is DirectionalLight3D:
			child.shadow_enabled = quality > 0


func leave() -> void:
	panel.hide()
	guide.clear()
	if sandbox:
		sandbox = false
		if sandbox_hud != null:
			sandbox_hud.hide()
		hub.home()
		return
	if hub.trip.pending >= 0:
		var applied: bool = hub.trip.apply_battle_result(route_request, {
			"won": false, "player_casualties": game.sides[0].discard.duplicate(),
			"enemy_casualties": game.sides[1].discard.duplicate(),
		})
		if not applied:
			hub.trip.abandon_battle_request(route_request)
		route_request.clear()
		hub._world()
		if not applied:
			hub.message.text = "Результат не применён: встреча или армия изменились."
	elif practice or showcase:
		hub.home()
	else:
		hub.campaign()


func start_match(chapter: int, training: bool) -> void:
	print("DIAG START_MATCH chapter=%d training=%s" % [chapter, training])
	if chapter == -2 and not route_request.is_empty():
		return  # duplicate click/restart must not reset an in-progress battle
	route_request = {}
	if chapter == -2:
		route_request = hub.trip.begin_battle_request(board_content)
		if route_request.is_empty():
			hub._world()
			hub.message.text = "Бой не начат: встреча или состав армии недоступны."
			return
	guide.clear()
	for node in figures.values():
		node.queue_free()
	figures.clear()
	selection = ""
	source = -1
	dragging = false
	for item in history.get_children():
		item.free()
	banner.hide()
	orbiting = false
	# Переход камеры (60–61): старт с «взгляда со стороны», плавный подлёт
	# к столу; тильт живёт в диапазоне _process [10, 15].
	# В checking (--check-input/--check-duel) твин не запускаем: он живёт
	# 1.15 с и в input-прогоне перетирает угол орбиты — T17 (СКМ-драг)
	# требует |angle| ≥ 1 сразу после жеста.
	if camera_intro != null and camera_intro.is_valid():
		camera_intro.kill()
	camera_intro = null
	if checking:
		angle = 0.0
		tilt = 14.5
		aim()
	else:
		angle = 0.8
		tilt = 10.0
		aim()
		camera_intro = create_tween().set_parallel(true)
		camera_intro.tween_property(self, "angle", 0.0, 1.15).set_trans(
			Tween.TRANS_CUBIC
		).set_ease(Tween.EASE_OUT)
		camera_intro.tween_property(self, "tilt", 14.5, 1.15).set_trans(
			Tween.TRANS_CUBIC
		).set_ease(Tween.EASE_OUT)
	dealing = true
	sandbox = chapter == -3
	sandbox_done = false
	sandbox_log.clear()
	if sandbox:
		chapter = 0
	showcase = chapter == -1
	if showcase:
		chapter = 0
	practice = training
	path_arrow.clear_points()
	lesson = 0
	recorded = false
	if chapter == -2:
		game = hub.trip.encounter(board_content, route_request)
		chapter = game.chapter
	elif sandbox:
		sandbox_seed = randi()
		game = Battle.new(board_content, sandbox_seed)
		game.tracing = true
	elif showcase:
		game = Battle.new(board_content, 137)
		game.turn = 4
		game.sides[0].energy = 7
		game.sides[0].hand = ["C02", "S03", "I04", "SP03", "SP02", "L01", "L02", "L04"]
		for i in 3:
			game._spawn(0, game.sides[0].hand[i], i)
			game.sides[0].row[i].tired = false
			game._spawn(1, game.sides[0].hand[2 - i], i)
		game._spawn(0, "B05", 3)
		game.sides[0].row[3].tired = false
		game._spawn(1, "B05", 3)
		game.sides[0].row[0].hp -= 1
		for side in game.sides:
			side.roster = ["C02", "S03", "I04", "B05", "S01"]
			side.hand = side.hand.filter(func(k): return not board_content.cards[k].hp)
			side.hand.push_front("S01")
			side.origins.clear()
			side.card_instances.clear()
			for i in side.hand.size():
				if not game._is_creature(side.hand[i]):
					game._register_hand_card(side, i, side.hand[i], "SUPPORT")
	elif training:
		game = Battle.new(board_content, 888)
		game.sides[0].hand = ["C02", "S03", "SP01", "I04"]
		game.sides[0].support.clear()
		game.sides[0].origins.clear()
		game.sides[0].card_instances.clear()
		for i in game.sides[0].hand.size():
			if not game._is_creature(game.sides[0].hand[i]):
				game._register_hand_card(game.sides[0], i, game.sides[0].hand[i], "SUPPORT")
		# jck: без фазы расстановки (turn0) — мишень урока 3 ставим явно
		game._spawn(1, "B02", 2)
	else:
		game = Battle.new(board_content, randi(), chapter, model.p.hero, model.p.deck)
	replay.opponent = game.data.opponent
	var region: int = [0, 0, 1, 2, 3, 1, 2, 3][chapter]
	if hub.trip.pending >= 0 and not training and not showcase:
		region = hub.trip.zone(hub.trip.pending)
		if region > 3:
			region = hub.trip.state.home
	var border_start := Time.get_ticks_msec()
	print("DIAG MATCH BORDER begin realm=%d" % region)
	border.grow(self, region)
	print("DIAG MATCH BORDER done ms=%d" % (Time.get_ticks_msec() - border_start))
	var art := Art
	print("DIAG MATCH PORTRAIT 0 begin")
	portraits[0].texture = art.find("H%d" % game.hero)
	print("DIAG MATCH PORTRAIT 1 begin")
	portraits[1].texture = art.find(["H2", "R1", "R2", "R3", "R4", "R5", "H1", "H1"][chapter])
	print("DIAG MATCH PORTRAITS done")
	hub.hide()
	print("DIAG MATCH HUB hidden")
	panel.show()
	print("DIAG MATCH PANEL shown")
	print("DIAG MATCH REFRESH begin")
	refresh()
	print("DIAG MATCH REFRESH done")
	if sandbox:
		_sandbox_hud()
		_announce("Песочница: ИИ против ИИ", false)
	elif not showcase:
		_announce("Расстановка", false)


func locked() -> bool:
	return sandbox or hub.visible or game.active != 0 or game.winner != -1


## Шаг песочницы: обе стороны играют сами; события уходят в HUD-лог.
func _sandbox_tick(delta: float) -> void:
	_sandbox_drain()
	if game.winner != -1:
		if not sandbox_done:
			sandbox_done = true
			_announce("Победа ИИ-%d • ходов %d" % [game.winner, game.turn], game.winner == 1)
			refresh()
		_sandbox_hud_text()
		return
	next_ai -= delta
	if next_ai <= 0:
		game.bot()
		refresh()
		next_ai = [0.65, 0.15, 0.0][sandbox_speed]
	_sandbox_hud_text()


func _sandbox_drain() -> void:
	for ev in game.events:
		sandbox_log.append(JSON.stringify(ev))
	game.events.clear()
	if sandbox_log.size() > 40:
		sandbox_log = sandbox_log.slice(sandbox_log.size() - 40)


func _sandbox_hud() -> void:
	if sandbox_hud == null:
		sandbox_hud = Label.new()
		sandbox_hud.position = Vector2(18, 92)
		sandbox_hud.add_theme_font_size_override("font_size", 15)
		sandbox_hud.add_theme_color_override("font_color", Color("8be0ff"))
		sandbox_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(sandbox_hud)
	sandbox_hud.show()
	_sandbox_hud_text()


func _sandbox_hud_text() -> void:
	if sandbox_hud == null:
		return
	var lines := PackedStringArray()
	lines.append(
		(
			"ПЕСОЧНИЦА • seed %d • ход %d • скорость ×%s"
			% [sandbox_seed, game.turn, ["1", "4", "∞"][sandbox_speed]]
		)
	)
	lines.append(
		(
			"ИИ-0: ОД %d   •   ИИ-1: ОД %d   •   событий %d"
			% [int(game.sides[0].energy), int(game.sides[1].energy), sandbox_log.size()]
		)
	)
	for i in range(maxi(0, sandbox_log.size() - 5), sandbox_log.size()):
		lines.append(String(sandbox_log[i]))
	lines.append("1/2/3 — скорость • Пробел — шаг • R — заново • Esc — в меню")
	sandbox_hud.text = "\n".join(lines)


func _indices(creatures: bool) -> Array:
	var cards: Array = game.sides[0].hand
	return range(cards.size()).filter(
		func(i): return bool(game.data.cards[cards[i]].hp) == creatures
	)


func refresh_hand() -> void:
	if selection == "play":
		selection = ""
		source = -1
		dragging = false
	for node in hand.get_children():
		hand.remove_child(node)
		node.queue_free()
	slots.clear()
	var units := _indices(true)
	var spells := _indices(false)
	for tray in [units, spells]:
		for n in tray.size():
			var i: int = tray[n]
			var key: String = game.sides[0].hand[i]
			var c: Dictionary = _hand_info(key, i)
			c.cost = game.play_cost(0, i)
			var btn := Folio.new()
			var color := Color(COLORS.get(game.data.factions[key], "ffc566"))
			var spread: float = (
				(n - (tray.size() - 1) * 0.5) * minf(1.0, 6.8 / maxi(1, tray.size() - 1))
			)
			btn.configure(key, c, color, 0 if c.hp else spread * 0.043)
			if game.sides[0].origins.has(i) and game.sides[0].origins[i].key != "":
				btn.tooltip_text += (
					"\nИсточник: " + game.data.cards[game.sides[0].origins[i].key].name
				)
			btn.payable = game.play_cost(0, i) <= game.sides[0].energy
			if c.hp:
				btn.reserve = true
				btn.pivot_offset = Vector2.ZERO
				btn.scale = Vector2.ONE * .66
				btn.resting = .29 + .025 * n
				btn.rotation = btn.resting
				btn.position = Vector2(23, 74 + n * 62) - hand.position
			else:
				var spacing := minf(101, 610.0 / maxi(1, tray.size() - 1))
				btn.position = Vector2(
					(n - (tray.size() - 1) * .5) * spacing, spread * spread * .48 - 1
				)
			var source_blocked: bool = game._source_card_blocked(game.sides[0], i)
			btn.disabled = locked() or source_blocked
			if source_blocked:
				btn.tooltip_text += "\nЗаблокировано: Silence / Block Card на источнике"
			btn.button_down.connect(select_card.bind(i))
			hand.add_child(btn)
			slots[i] = btn
	if dealing:
		# Постановка за столом (60–61): карта первой сдачи приезжает из
		# колоды — снизу, с доводкой поворота и проявлением, каскадом.
		# Резервный фан (верхняя стопка, лок. y < -100) не двигаем: T10
		# кликает по верхней карте резерва в первые кадры — сдвиг сломал
		# бы промахом цепочку select_card → hub.preview.
		dealing = false
		var step := 0
		for node in hand.get_children():
			var card := node as Control
			var final_pos: Vector2 = card.position
			var final_rot: float = card.rotation
			var slide: bool = final_pos.y > -100.0
			var lag: float = 0.06 * step
			if slide:
				card.position = final_pos + Vector2(0, 110)
				card.rotation = 0.0
			card.modulate.a = 0.0
			var tw := card.create_tween().set_parallel(true)
			if slide:
				tw.tween_property(card, "position", final_pos, 0.34).set_trans(
					Tween.TRANS_CUBIC
				).set_ease(Tween.EASE_OUT).set_delay(lag)
				tw.tween_property(card, "rotation", final_rot, 0.34).set_trans(
					Tween.TRANS_SINE
				).set_ease(Tween.EASE_OUT).set_delay(lag)
			tw.tween_property(card, "modulate:a", 1.0, 0.24).set_delay(lag)
			step += 1


func _hand_info(key: String, i: int) -> Dictionary:
	var c: Dictionary = game.data.cards[key].duplicate()
	if key in Battle.SPELL_SHIFT:
		c.text = c.text.replace("Магия", str(game.spell_damage(key, i, 0)))
	return c


func select_card(i: int) -> void:
	if locked():
		return
	if game._source_card_blocked(game.sides[0], i):
		hint.text = "Карта заблокирована: Silence / Block Card источника. ОД не списаны."
		return
	selection = "play"
	source = i
	dragging = true
	var c: Dictionary = _hand_info(game.sides[0].hand[i], i)
	hint.text = c.name + " • " + c.text + " • Выберите цель"


func select_mode(mode: String) -> void:
	if locked() or not game.turn:
		return
	selection = mode
	source = -1
	hint.text = "Выберите бойца, затем цель приёма"


func _show_flop() -> void:
	hub.flop_book(game)


func refresh() -> void:
	guide.clear()
	var snapshot: Dictionary = game.frame()
	if game.last_action in ["attack", "drag"]:
		snapshot.contact = impact_point
	render_frame(snapshot)
	for node in figures.values():
		node.get_node("Stats").hide()
	badges.sync(self, snapshot.units)
	for side in 2:
		if fans[side].charge > snapshot.meter[side]:
			portraits[side].scale = Vector2(1.15, 0.81)
			portraits[side].create_tween().tween_property(
				portraits[side], "scale", Vector2.ONE, 0.23
			)
		names[side].text = game.data.opponent if side else board_content.heroes[game.hero]
		var total := 0
		for id in game.sides[side].hand:
			if not game.data.cards[id].hp:
				total += 1
		fans[side].sync(total, snapshot.meter[side])
	var phase := "РАССТАНОВКА" if not game.started else ("ХОД ИИ" if game.active else "ВАШ ХОД")
	hud.text = "%s   •   %02d" % [phase, game.turn]
	# Крупный план размышления (68–71): мягкий уход камеры к сопернику.
	if not sandbox:
		var thinking: bool = bool(game.active) and game.winner == -1
		if thinking != was_thinking:
			was_thinking = thinking
			var cam_tw := camera.create_tween()
			cam_tw.tween_property(
				camera, "v_offset", -1.66 if thinking else -1.18, 0.55
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var a: Dictionary = game.sides[0]
	resources.sync(a, _indices(false).size())
	if game.rush:
		hud.text += "   •   Рывок"
	if game.chapter == 7:
		hud.text += "   •   Фаза %d/3" % game.phase
	for btn in controls:
						btn.disabled = locked()
	refresh_hand()
	hint.text = (
		"Боец → враг: одна атака за ход. Удар выдаёт следующий слот личной книги. "
		+ "СКМ — осмотр / вращение."
	)
	if not game.started and not game.sides[0].deployed:
		hint.text = "Расстановка: первый боец бесплатен; последующие выставления оплачиваются ОД."
	if game.active == 1:
		hint.text = "Ход соперника…"
	if practice and lesson < LESSON.size():
		hint.text = "%d/%d  •  %s" % [lesson + 1, LESSON.size(), LESSON[lesson][3]]
	if showcase:
		hint.text = "СКМ: клик — осмотр, тянуть — вращение • R — заново"
		if game.winner != -1:
			hud.text = "Победа!" if game.winner == 0 else "Поражение"
			hint.text = "R — повторить   •   Esc — в меню"
		return
	if game.winner != -1 and not recorded and not practice:
		recorded = true
		if hub.trip.pending >= 0:
			panel.hide()
			guide.clear()
			var won: bool = game.winner == 0
			var applied: bool = hub.trip.apply_battle_result(route_request, {
				"won": won, "player_casualties": game.sides[0].discard.duplicate(),
				"enemy_casualties": game.sides[1].discard.duplicate(),
			})
			if not applied:
				hub.trip.abandon_battle_request(route_request)
			route_request.clear()
			if not applied:
				hub._world()
				hub.message.text = "Результат не применён: встреча или армия изменились."
				return
			if won:
				# §7/§9 «после победы — опыт герою»: +50 (чат 18.12) —
				# опыт живёт в матче (§1, чат 18.12); эхо — в профиле,
				# граница — как в campaign.finish.
				var echo_gain: int = hub.trip.grant_xp(50)
				if echo_gain > 0:
					model.p.echo += echo_gain
					model.save()
			hub._journey_battle_results(
				won, game.sides[0].discard.duplicate(), game.sides[1].discard.duplicate()
			)
			return
		var old_xp := int(model.p.xp)
		var first: bool = game.chapter == model.p.stage
		var result := model.finish(game.chapter, game.winner == 0, game.turn)
		panel.hide()
		guide.clear()
		hub.results(game.chapter, game.winner == 0, game.turn, old_xp, first, result)


func command(kind: String, i: int, j: int) -> void:
	if locked():
		return
	if practice and LESSON[lesson].slice(0, 3) != [kind, i, j]:
		selection = ""
		source = -1
		dragging = false
		hint.text = "Повторите: " + LESSON[lesson][3]
		return
	var played: String = (
		game.sides[0].hand[i] if kind == "play" and i < game.sides[0].hand.size() else ""
	)
	var previous_meter: int = game.sides[0].meter
	if kind in ["attack", "drag"]:
		impact_point = point(j, 1)
	var ok: bool = game.act(kind, i, j)
	selection = ""
	source = -1
	dragging = false
	if not ok:
		hint.text = "Действие недоступно: проверьте цель, энергию и готовность бойца."
		return
	if played != "":
		var tile := Folio.new()
		tile.configure(played, game.data.cards[played], Color("ffcc63"), 0)
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(tile)
		tile.position = guide.ghost.position if guide.ghost else slots[i].global_position
		var fly := tile.create_tween().set_parallel()
		var end := camera.unproject_position(
			point(j, 1 if played in ["SP01", "SP04", "SP05", "SP07", "F01"] else 0)
		)
		fly.tween_property(tile, "position", end - panel.offset - tile.pivot_offset, 0.26)
		fly.tween_property(tile, "scale", Vector2.ONE * 0.32, 0.26)
		fly.tween_property(tile, "modulate:a", 0, 0.14).set_delay(0.15)
		fly.chain().tween_callback(tile.queue_free)
	if practice:
		lesson += 1
		if game.active:
			game.act("end")
		if lesson >= LESSON.size():
			leave()
			hub.message.text = "Тренировка завершена. Теперь можно начать матч!"
			return
	if kind == "play" and game.sides[0].meter < previous_meter:
		var reward: String = game.sides[0].hand.back()
		_announce("Флоп • " + game.data.cards[reward].name, false)
	next_ai = delay
	feedback()
	refresh()


func point(lane: int, side: int) -> Vector3:
	var pos := super.point(lane, side)
	if game and lane >= 0 and lane < 4:
		pos.z = 2.83 if side == 0 else -2.83
		pos.x = Staging.position_for(game.sides[side].row, lane)
	return pos


func cell(pos: Vector2) -> Vector2i:
	var ray := camera.project_ray_origin(pos)
	var hit = Plane(Vector3.UP, 0.3).intersects_ray(ray, camera.project_ray_normal(pos))
	if hit != null:
		for j in 4:
			for p in 2:
				var delta: Vector3 = hit - point(j, p)
				if absf(delta.x) < 1.34 and absf(delta.z) < 1.56:
					return Vector2i(j, p)
	return Vector2i(-1, -1)


func _drop(square: Vector2i) -> void:
	var k: String = game.sides[0].hand[source]
	if k in Battle.Book.SPELLS and square.y != int(k in Battle.Book.HOSTILE):
		hint.text = "Нужен противник" if k in Battle.Book.HOSTILE else "Нужен союзник"
		return
	if k in ["SP01", "SP04", "SP05", "SP07", "F01"] and square.y != 1:
		hint.text = "Выберите вражеского бойца"
		return
	if (
		square.y != 0
		and (
			k in Battle.EARTH
			or game.data.cards[k].hp
			or k in ["SP02", "SP03", "SP06", "SP08", "SP11"]
		)
	):
		hint.text = "Нужен нижний ряд"
		return
	if k in Battle.EARTH and not game.sides[0].row[square.x]:
		hint.text = "Выберите своего бойца. Новая земля заменяет старую."
		return
	command("play", source, square.x)


func choose(square: Vector2i, pos: Vector2) -> void:
	if sandbox:
		return
	var lane := square.x
	if selection == "play":
		_drop(square)
	elif source >= 0:
		if selection == "attack" and square.y != 1:
			hint.text = "Выберите вражескую цель или отмените выбор правой кнопкой."
			return
		command(selection, source, lane)
	elif square.y == 0 and game.sides[0].row[lane]:
		var unit: Dictionary = game.sides[0].row[lane]
		# One shared calculation keeps the hint, UI badge, AI and resolver in parity.
		var cost: int = game.attack_cost(unit)
		if selection != "flip" and game.sides[0].energy < cost:
			hint.text = "Не хватает стамины: нужно %d" % cost
			return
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
			else "Атакуйте любого врага • каждый удар даёт карту"
		)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = event.position
	if hub.visible:
		return
	if event is InputEventMouseMotion and orbiting:
		var shift: Vector2 = event.position - orbit_start
		rotated = rotated or shift.length() > 6
		if rotated:
			angle = wrapf(orbit_base.x - shift.x * 0.006, -PI, PI)
			tilt = clampf(orbit_base.y + shift.y * 0.025, 10, 15)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		if event.pressed:
			if camera_intro != null and camera_intro.is_valid():
				camera_intro.kill()
			camera_intro = null
			orbiting = not dragging
			orbit_start = event.position
			orbit_base = Vector2(angle, tilt)
			rotated = false
		else:
			var inspect := orbiting and not rotated and not locked()
			orbiting = false
			if inspect:
				var spot := cell(event.position)
				if spot.x >= 0 and game.sides[spot.y].row[spot.x]:
					hub.examine(self, game.sides[spot.y].row[spot.x])
		return
	if (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	):
		zoom_angle = clampf(
			zoom_angle + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1), 33, 41
		)
		fit_window()
		badges.sync(self, badges.roster)
		return
	if locked() or not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		origin = event.position
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		source = -1
		selection = ""
		dragging = false
		hint.text = LESSON[lesson][3] if practice else "Выбор отменён"
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and dragging:
		dragging = false
		var target := cell(event.position)
		if (
			selection == "play" and slots.has(source)
			and origin.distance_to(event.position) < 12 and route_request.is_empty()
		):
			var key: String = game.sides[0].hand[source]
			hub.preview(key, _hand_info(key, source))
			selection = ""
			source = -1
			return
		if target.x < 0 or origin.distance_to(event.position) < 12:
			return
		if selection == "attack" and target.y == 1:
			command("drag", source, target.x)
		elif selection in ["flip", "play"]:
			if selection == "play":
				_drop(target)
			else:
				command(selection, source, target.x)


func _unhandled_input(event: InputEvent) -> void:
	if locked() or not event is InputEventMouseButton:
		return
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var target := cell(event.position)
		if target.x >= 0:
			choose(target, event.position)


func _unhandled_key_input(event: InputEvent) -> void:
	if hub.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if sandbox:
		# Песочница: 1/2/3 — скорость, Пробел — шаг ИИ, R — новая партия,
		# Esc — выход в меню.
		if event.keycode == KEY_1:
			sandbox_speed = 0
		elif event.keycode == KEY_2:
			sandbox_speed = 1
		elif event.keycode == KEY_3:
			sandbox_speed = 2
		elif event.keycode == KEY_SPACE and game.winner == -1:
			game.bot()
			refresh()
		elif event.keycode == KEY_R:
			restart()
		elif event.keycode == KEY_ESCAPE:
			leave()
		return
	if event.keycode == KEY_ESCAPE:
		if not selection.is_empty():
			selection = ""
			source = -1
			dragging = false
			hint.text = "Выбор отменён"
		else:
			leave()
	if event.keycode == KEY_R:
		restart()


func _process(delta: float) -> void:
	if hub.visible:
		return
	var old_view := camera.global_transform
	tilt = clampf(tilt + Input.get_axis("ui_down", "ui_up") * delta * 6, 10, 15)
	angle = wrapf(angle + Input.get_axis("ui_left", "ui_right") * delta, -PI, PI)
	aim()
	if camera.global_transform != old_view:
		badges.sync(self, badges.roster)
	var target := cell(get_viewport().get_mouse_position())
	if (
		not practice
		and not locked()
		and selection == ""
		and target.x >= 0
		and game.turn
		and target != previous_cell
	):
		var hovered = game.sides[target.y].row[target.x]
		hint.text = (
			(LANDS[hovered.land] if hovered and hovered.land >= 0 else "Без земли")
			+ (
				"   •   " + game.data.cards[hovered.key].text
				if hovered
				else "   •   Свободная ячейка"
			)
		)
	previous_cell = target
	path_arrow.clear_points()
	if selection == "attack" and source >= 0 and not locked():
		var origin_px := camera.unproject_position(point(source, 0) + Vector3.UP * 0.45)
		var lane := target.x if target.y == 1 and target.x >= 0 else source
		var defender = game.defender_for(game.sides[0].row[source], lane)
		var end_px := camera.unproject_position(
			point(defender.lane if defender else source, 1) + Vector3.UP * 0.45
		)
		var delta_px := (end_px - origin_px).normalized()
		var tip := end_px - delta_px * 32
		if game.sides[1].row[lane]:
			path_arrow.points = PackedVector2Array([origin_px + delta_px * 40, tip])
	guide.update_view(delta)
	resources.preview(guide.cost)
	if sandbox:
		_sandbox_tick(delta)
		return
	if game.winner != -1 or game.active == 0:
		return
	next_ai -= delta
	if next_ai <= 0:
		var targets := []
		for lane in 4:
			targets.append(point(lane, 0))
		game.bot()
		if game.last_action in ["attack", "drag"]:
			impact_point = targets[game.impact]
			feedback()
		next_ai = delay
		refresh()


func check_models() -> bool:
	var count := 0
	for key in board_content.cards:
		if not board_content.cards[key].hp:
			continue
		for side in 2:
			var piece := spirit({"key": key, "suit": key[0], "side": side, "uid": count, "lane": 0})
			var actor: Node3D = piece.get_node("Body")
			var rig = actor.get_node("Rig")
			var forward := point(0, 1 - side) - point(0, side)
			var ok: bool = (
				actor.basis.z.dot(forward) > 0 and rig.get_bone_count() >= 7 and rig.key == key
			)
			var attached := 0
			for part in rig.find_children("*", "MeshInstance3D", true, false):
				if part.has_meta("joint_contour"):
					attached += 1
					ok = (
						ok
						and part.get_parent() is BoneAttachment3D
						and part.position.length() < 0.4
					)
			ok = ok and attached == {"C02": 2, "I04": 2}.get(key, 0)
			rig.velocity = -4.5 / rig.mass
			for tick in 120:
				rig._physics_process(1.0 / 60.0)
			ok = ok and absf(rig.lean) < 0.01
			piece.free()
			if not ok:
				return false
			count += 1
	return count == 48


func check_duel() -> void:
	if (
		not check_models()
		or not audio.FOLEY.keys().all(func(k): return not audio.effect(k).data.is_empty())
	):
		push_error("Model orientation or recoil failed")
		get_tree().quit(1)
		return
	hub.heroes()
	hub._new_game(1)
	hub.options()
	hub.open_deck()
	hub._inspect("C02")
	for order in 4:
		hub._sort()
	for i in 8:
		hub.scroll(1)
	hub.lab()
	model.p.gold = 250
	hub._purchase_pack()
	if model.p.gold != 0:
		push_error("Pack price")
	hub.results(0, false, 7, 0, true, "Поражение")
	hub.results(7, true, 25, 0, true, "Победа")
	hub._credits()
	hub.begin(0, true)
	for cmd in LESSON:
		command(cmd[0], cmd[1], cmd[2])
	if not hub.visible or model.p.wins != 0:
		push_error("Training changed profile or failed")
		get_tree().quit(1)
		return
	for level in 8:
		model.p.stage = level
		hub.begin(level, false)
		leave()
	practice = false
	var verify := preload("res://checks.gd").new()
	var n := 100 if "--balance" in OS.get_cmdline_user_args() else 3
	for test in [
		"roads", "budget", "elimination", "cycles", "targeting", "lands", "cards", "profile"
	]:
		if not verify.call(test, board_content):
			push_error("Campaign check failed: " + test)
			get_tree().quit(1)
			return
	if (
		not verify.matches(board_content, n)
		or not verify.walkthrough(board_content)
		or (n == 100 and not verify.extended(board_content))
	):
		push_error("Balance checks failed")
		get_tree().quit(1)
		return
	for yaw in [-0.23, 0.0, 0.23]:
		angle = yaw
		aim()
		for side in 2:
			for lane in 4:
				var center := camera.unproject_position(point(lane, side) + Vector3.UP * 0.3)
				if cell(center) != Vector2i(lane, side):
					push_error("Board projection mismatch")
					get_tree().quit(1)
					return
	garden.sync(self, [3, 2, 1, 0], [6, 6])
	garden.sync(self, [0, 1, 2, 3], [0, 0])
	for seed_value in 50:
		game = Battle.new(board_content, seed_value)
		# jck: фазы расстановки (turn0) нет — пропуск разрешён (T04), assert старой игры убран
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


func feedback() -> void:
	var verbs := {
		"attack": "Удар + карта",
		"drag": "Удар + карта",
		"flip": "Приём",
		"play": "Карта",
		"end": "Конец хода"
	}
	if game.last_action == "end" and game.active and delay > 0.4:
		Staging.closeup(panel, portraits)
	if game.last_action == "end":
		_announce("Ход соперника" if game.active else "Ваш ход", game.active == 1)
	if game.last_card != "":
		var tile := TextureRect.new()
		tile.custom_minimum_size = Vector2(46, 46)
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.texture = Art.card_face(game.last_card, game.data.cards[game.last_card])
		var card: Dictionary = game.data.cards[game.last_card]
		tile.tooltip_text = (
			("ИИ" if game.last_side else "Вы")
			+ " • "
			+ verbs[game.last_action]
			+ " • "
			+ card.name
			+ (
				" • линия %d"
				% ((game.impact if game.last_action in ["attack", "drag"] else game.last_lane) + 1)
			)
		)
		var frame := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("392742")
		style.border_color = Color("ff7562" if game.last_side else "62dffd")
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		frame.add_theme_stylebox_override("panel", style)
		frame.add_child(tile)
		if not tile.texture:
			var mark := Folio.new()
			mark.configure(game.last_card, card, Color("ffda87"), 0)
			mark.pivot_offset = Vector2.ZERO
			mark.scale = Vector2.ONE * 0.37
			mark.position = Vector2(-1, 1)
			tile.clip_contents = true
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(mark)
		history.add_child(frame)
		history.move_child(frame, 0)
		if history.get_child_count() > 5:
			history.get_child(5).free()
	var pos := point(game.last_lane, game.last_side)
	var sound: String = String(game.last_action)
	if sound == "play" and game.last_card != "" and not game.data.cards[game.last_card].hp:
		pos = point(
			game.last_lane,
			(
				1 - game.last_side
				if game.last_card in ["SP01", "SP04", "SP05", "SP07", "F01"]
				else game.last_side
			)
		)
		sound = (
			"land"
			if game.last_card in Battle.EARTH
			else (
				{"SP02": "heal", "SP04": "ice", "SP05": "poison", "SP06": "shield", "SP11": "heal"}
				. get(game.last_card, "spell")
			)
		)
	audio.cue(sound, pos)
	if game.last_action == "end":
		return
	if game.last_action in ["drag", "attack"]:
		pos = impact_point
		audio.cue("thump", pos)
		for j in 8:
			var axis := Vector3(cos(j * PI / 4), 0, sin(j * PI / 4))
			var puff := orb(self, pos + Vector3.UP * 0.48, Vector3.ONE * 0.01, "ffedbc")
			var burst := puff.create_tween()
			burst.tween_interval(0.28)
			burst.tween_property(puff, "scale", Vector3.ONE * 0.48, 0.07)
			burst.parallel().tween_property(
				puff, "position", pos + axis * 0.83 + Vector3.UP * 0.69, 0.17
			)
			burst.tween_property(puff, "scale", Vector3.ONE * 0.01, 0.14)
			burst.tween_callback(puff.queue_free)
	if game.last_action in ["play", "flip"]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.87
		ring.outer_radius = 1.0
		var tone: String = {"play": "6deada", "flip": "c493ff"}[game.last_action]
		var wave := shape(self, ring, pos + Vector3.UP * 0.24, Vector3.ONE * 0.12, tone)
		var pulse := wave.create_tween()
		pulse.tween_property(wave, "scale", Vector3(1.31, 0.25, 1.31), 0.34)
		pulse.tween_callback(wave.queue_free)
	for i in 10:
		var a := i * TAU / 10
		var spark := cube(
			self,
			pos + Vector3.UP * 0.55,
			Vector3.ONE * 0.09,
			"ffda65" if game.last_side == 0 else "ff8c85"
		)
		var tween := spark.create_tween().set_parallel()
		tween.tween_property(spark, "position", pos + Vector3(cos(a), 1.6, sin(a)), 0.44)
		tween.tween_property(spark, "scale", Vector3.ONE * 0.001, 0.44)
		tween.chain().tween_callback(spark.queue_free)


func _announce(title: String, enemy: bool) -> void:
	if banner_motion:
		banner_motion.kill()
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(22)
	style.set_border_width_all(4)
	style.border_color = Color("ffc753")
	style.bg_color = Color("b53449" if enemy else "165b95")
	banner.add_theme_stylebox_override("normal", style)
	banner.text = title
	banner.show()
	banner.modulate.a = 1
	banner.scale = Vector2.ONE * 0.5
	banner_motion = banner.create_tween()
	(
		banner_motion
		. tween_property(banner, "scale", Vector2.ONE, 0.15)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	banner_motion.tween_interval(0.38)
	banner_motion.tween_property(banner, "modulate:a", 0.0, 0.19)


func fit_window() -> void:
	var area := get_viewport().get_visible_rect().size
	var inset := (area - Vector2(1280, 720)) * 0.5
	panel.offset = inset
	hub.offset = inset
	hub.village.position = -inset
	hub.village.get_child(0).size = Vector2i(area.ceil())
	guide.position = -inset
	badges.position = -inset
	path_arrow.position = -inset
	camera.fov = rad_to_deg(2 * atan(tan(deg_to_rad(zoom_angle) * 0.5) * area.y / 720))
	badges.sync(self, badges.roster)


func _on_departure(at: Vector3) -> void:
	audio.cue("fall", at)
