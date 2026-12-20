extends Control
## Setup is an adapter over the existing hub state and Journey.start().
const SetupTheme = preload("res://new_game/theme.gd")
const PlayerRow = preload("res://new_game/player_row.gd")
const Art = preload("res://paintings.gd")

var hub
var rows: Array = []
var players_page: Control
var map_page: Control
var summary: Label
var warning: Label
var start_button: Button
var modal: Control
var launching := false


func build(owner_hub) -> void:
	hub = owner_hub
	name = "NewGameSetup"
	theme = SetupTheme.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_recenter()
	get_viewport().size_changed.connect(_on_viewport_resize)
	var dim := ColorRect.new()
	dim.color = Color("090e18ed")
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(1120, 650)
	center.add_child(frame)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	frame.add_child(outer)
	var title_line := HBoxContainer.new()
	outer.add_child(title_line)
	var title := _label("✦   ПОДГОТОВКА ПАРТИИ   ✦", 26, "e5bd68")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_line.add_child(title)
	if (
		not hub.trip.state.is_empty()
		and String(hub.trip.state.get("outcome", "")).is_empty()
	):
		var resume := _button("Продолжить · день %d" % int(hub.trip.state.get("day", 1)))
		resume.tooltip_text = "Вернуться к сохранённому путешествию"
		resume.pressed.connect(hub._resume)
		title_line.add_child(resume)
	outer.add_child(_rule())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	outer.add_child(body)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.25
	body.add_child(left)
	var tabs := HBoxContainer.new()
	left.add_child(tabs)
	var participants := _button("Участники")
	participants.pressed.connect(_show_page.bind(false))
	tabs.add_child(participants)
	var map := _button("Карта")
	map.pressed.connect(_show_page.bind(true))
	tabs.add_child(map)
	players_page = VBoxContainer.new()
	players_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(players_page)
	var headings := HBoxContainer.new()
	players_page.add_child(headings)
	var pad := Control.new()
	pad.custom_minimum_size.x = 86
	headings.add_child(pad)
	for text in ["ФРАКЦИЯ", "ГЕРОЙ", "СТАРТОВЫЙ ДАР"]:
		var h := _label(text, 14, "e5bd68")
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		headings.add_child(h)
	for i in 2:
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override(
			"panel",
			SetupTheme.box("1b304b" if i == 0 else "192b46", "9b6252" if i == 0 else "536f9b")
		)
		players_page.add_child(row_panel)
		var row := PlayerRow.new()
		row_panel.add_child(row)
		var values := (
			[hub.realm, hub.leader, hub.gift] if i == 0 else [hub.foe_f, hub.foe_h, hub.foe_g]
		)
		row.build(i, _options(i == 1), values)
		row.changed.connect(_change)
		rows.append(row)
	warning = _label("", 15, "ffb7a0")
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	players_page.add_child(warning)
	var hint := _label(
		"Стрелки листают варианты; нажмите портрет для прямого выбора.", 14, "b6c4d5"
	)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	players_page.add_child(hint)
	map_page = VBoxContainer.new()
	map_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(map_page)
	map_page.add_child(_label("КАРТА • ЧЕТЫРЕ ДОРОГИ", 20, "e5bd68"))
	for line in [
		"Размер: 55 × 55",
		"Карта: четыре дороги и центральный перевал",
		"Участники: человек и компьютер",
		"Сценарий и размер карты фиксированы."
	]:
		var item := _label(line, 17, "e3decf")
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		map_page.add_child(item)
	map_page.hide()
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", SetupTheme.box("10233c", "795c37"))
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	body.add_child(right)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	right.add_child(info)
	info.add_child(_label("ПУТЕШЕСТВИЕ", 15, "aabbd0"))
	var scenario := _label("ЧЕТЫРЕ ДОРОГИ", 24, "e5bd68")
	scenario.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(scenario)
	info.add_child(_label("55 × 55  •  2 участника", 16, "b6c4d5"))
	info.add_child(_rule())
	_section(
		info, "ОПИСАНИЕ СЦЕНАРИЯ", "Четыре дороги ведут к общему перевалу и владениям соперника."
	)
	_section(info, "✦  УСЛОВИЕ ПОБЕДЫ", "Пройдите перевал. Победите героя врага.")
	_section(info, "◆  ПРИ ПОРАЖЕНИИ", "Оступление к родному замку.")
	info.add_child(_rule())
	info.add_child(_label("ВАШ ВЫБОР", 15, "e5bd68"))
	summary = _label("", 16, "f4ead5")
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(summary)
	outer.add_child(_rule())
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	outer.add_child(actions)
	var spacer := _label("ЧЕТЫРЕ ДОРОГИ   •   НОВАЯ ИГРА", 14, "9eafc2")
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	start_button = _button("НАЧАТЬ")
	start_button.custom_minimum_size = Vector2(180, 43)
	start_button.add_theme_stylebox_override("normal", SetupTheme.box("a97c38", "ffe5a0", 2))
	start_button.add_theme_stylebox_override("hover", SetupTheme.box("d2a75b", "ffe5a0", 2))
	start_button.add_theme_color_override("font_color", Color("172335"))
	start_button.add_theme_color_override("font_hover_color", Color("172335"))
	start_button.pressed.connect(_request_start)
	actions.add_child(start_button)
	var back := _button("НАЗАД")
	back.custom_minimum_size = Vector2(140, 43)
	back.pressed.connect(hub.home)
	actions.add_child(back)
	_refresh()


func _on_viewport_resize() -> void:
	call_deferred("_recenter")


func _recenter() -> void:
	# Hub uses a centred 1280×720 canvas offset; the setup covers the whole viewport.
	if not is_instance_valid(hub):
		return
	offset_left = -hub.offset.x
	offset_right = -hub.offset.x
	offset_top = -hub.offset.y
	offset_bottom = -hub.offset.y


func _options(opponent: bool) -> Array:
	var result := [[], [], []]
	if opponent:
		var explanations := [
			"Фракция соперника выбирается случайно при начале партии.",
			"Имя соперника не задано; используется общее имя «Соперник».",
			"Дар не задан: дополнительный боец сопернику не добавляется."
		]
		for i in result.size():
			result[i].append(
				{
					"id": -1,
					"name": "Случайно" if i == 0 else "Не задано",
					"description": explanations[i],
					"glyph": "?"
				}
			)

	for i in hub.trip.REALMS.size():
		result[0].append(
			{
				"id": i,
				"name": hub.trip.REALMS[i],
				"description": hub.trip.REALMS[i],
				"icon": "L0%d" % (i + 1)
			}
		)
	for i in hub.db.heroes.size():
		result[1].append(
			{"id": i, "name": hub.db.heroes[i], "description": hub.db.heroes[i], "icon": "H%d" % i}
		)
	for i in hub.trip.GIFTS.size():
		result[2].append(
			{
				"id": i,
				"name": hub.trip.GIFTS[i],
				"description":
				(
					(
						"Выбранный дар даёт противнику дополнительного бойца. "
						if opponent
						else "Стартовый дар: "
					)
					+ hub.trip.GIFTS[i]
				),
				"resource": i
			}
		)
	return result


func _change(row: int, col: int, value: int) -> void:
	if row == 0:
		match col:
			0:
				hub.realm = value
			1:
				hub.leader = value
			2:
				hub.gift = value
	else:
		match col:
			0:
				hub.foe_f = value
			1:
				hub.foe_h = value
			2:
				hub.foe_g = value
	_refresh()


func _refresh() -> void:
	var valid: bool = (
		hub.realm in range(hub.trip.REALMS.size())
		and hub.leader in range(hub.db.heroes.size())
		and hub.gift in range(hub.trip.GIFTS.size())
		and hub.foe_f in range(-1, hub.trip.REALMS.size())
		and hub.foe_h in range(-1, hub.db.heroes.size())
		and hub.foe_g in range(-1, hub.trip.GIFTS.size())
		and (hub.foe_f < 0 or hub.foe_f != hub.realm)
	)
	warning.text = "Выберите другую фракцию соперника или случайный выбор." if not valid else ""
	start_button.disabled = not valid or launching
	summary.text = (
		"%s\n%s  •  %s"
		% [hub.trip.REALMS[hub.realm], hub.db.heroes[hub.leader], hub.trip.GIFTS[hub.gift]]
	)


func _show_page(show_map: bool) -> void:
	players_page.visible = not show_map
	map_page.visible = show_map


func _request_start() -> void:
	if launching or start_button.disabled:
		return
	if (
		not hub.trip.state.is_empty()
		or (not hub.trip.file.is_empty() and FileAccess.file_exists(hub.trip.file))
	):
		_confirm()
	else:
		_launch()


func _confirm() -> void:
	if is_instance_valid(modal):
		return
	modal = Control.new()
	modal.name = "ConfirmNewGame"
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var shade := ColorRect.new()
	shade.color = Color("050910d9")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(500, 220)
	center.add_child(box)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 14)
	box.add_child(contents)
	contents.add_child(_label("НАЧАТЬ НОВУЮ ИГРУ?", 23, "e5bd68"))
	var text := "Существующее сохранение будет заменено."
	if not hub.trip.state.is_empty():
		text += "\nЧетыре дороги • день %d" % int(hub.trip.state.get("day", 1))
	var detail := _label(text, 17, "f4ead5")
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(detail)
	var buttons := HBoxContainer.new()
	contents.add_child(buttons)
	var yes := _button("Начать новую игру")
	yes.pressed.connect(_launch)
	buttons.add_child(yes)
	var cancel := _button("Отмена")
	cancel.pressed.connect(_cancel)
	buttons.add_child(cancel)
	cancel.grab_focus()


func _cancel() -> void:
	if is_instance_valid(modal):
		modal.queue_free()
		modal = null
	start_button.grab_focus()


func _launch() -> void:
	if launching or start_button.disabled:
		return
	launching = true
	start_button.disabled = true
	hub._found()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if is_instance_valid(modal):
			_cancel()
		else:
			hub.home()
		get_viewport().set_input_as_handled()


func _label(text: String, size: int, color: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(color))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 36
	b.focus_mode = Control.FOCUS_ALL
	return b


func _rule() -> HSeparator:
	var line := HSeparator.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _section(parent: Control, heading: String, text: String) -> void:
	parent.add_child(_label(heading, 15, "e5bd68"))
	var description := _label(text, 16, "f4ead5")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(description)
