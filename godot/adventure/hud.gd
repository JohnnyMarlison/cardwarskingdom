extends Control
## Presentation and existing hub actions; no game state is stored here.
const SkinTheme = preload("res://new_game/theme.gd")
const Art = preload("res://paintings.gd")
const GiftIcon = preload("res://new_game/gift_icon.gd")
const Compass = preload("res://compass.gd")

var hub
var atlas
var status: Label
var minimap
var sidebar: VBoxContainer
var menu: PopupPanel
var note_visible := false


func build(owner_hub, map) -> void:
	hub = owner_hub
	atlas = map
	name = "AdventureHUD"
	theme = SkinTheme.make()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_on_resize)
	var side_frame := PanelContainer.new()
	side_frame.name = "AdventureSidebar"
	var side_style := SkinTheme.box("101f35", "b38a4a", 2)
	side_style.shadow_color = Color("080d18aa")
	side_style.shadow_size = 4
	side_frame.add_theme_stylebox_override("panel", side_style)
	side_frame.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side_frame.offset_left = -236
	side_frame.offset_bottom = -54
	add_child(side_frame)
	sidebar = VBoxContainer.new()
	sidebar.add_theme_constant_override("separation", 3)
	side_frame.add_child(sidebar)
	minimap = Compass.new()
	minimap.name = "Minimap"
	minimap.atlas = atlas
	minimap.custom_minimum_size = Vector2(0, 180)
	minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.add_child(minimap)
	atlas.changed.connect(minimap.queue_redraw)
	_management()
	_hero_card()
	_army()
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_child(fill)
	var end := _button("ЗАВЕРШИТЬ ДЕНЬ", "Завершить день и получить доход")
	end.name = "EndDay"
	end.custom_minimum_size.y = 34
	end.pressed.connect(_end_day.bind(end))
	sidebar.add_child(end)
	_bottom_bar()
	atlas.hover_info.connect(_hover)


func _management() -> void:
	var heading := _label("ГЕРОИ    •    КОМАНДЫ    •    ГОРОДА", 12, "efd18d")
	sidebar.add_child(heading)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 4)
	sidebar.add_child(columns)
	var heroes := VBoxContainer.new()
	heroes.name = "HeroList"
	heroes.add_theme_constant_override("separation", 2)
	columns.add_child(heroes)
	var s: Dictionary = hub.trip.state
	for h in s.party:
		var id := int(h)
		var moves: int = int(s.moves) if id == s.hero else int(s.party[h].get("moves", 0))
		var portrait := _button("", "%s • движение: %d" % [hub.db.heroes[id], moves])
		portrait.name = "Hero%d" % id
		portrait.custom_minimum_size = Vector2(45, 42)
		portrait.icon = Art.find("H%d" % id)
		portrait.expand_icon = true
		if id == s.hero:
			portrait.add_theme_stylebox_override("normal", SkinTheme.box("294565", "f5cf78", 2))
		elif moves <= 0:
			portrait.modulate = Color("a0a9b5")
		portrait.pressed.connect(_select_hero.bind(id))
		heroes.add_child(portrait)
	var commands := GridContainer.new()
	commands.name = "ActionGrid"
	commands.columns = 2
	commands.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(commands)
	_add_command(commands, "ГЕРОЙ", "Открыть героя", hub._hero)
	_add_command(commands, "К НЕМУ", "Центрировать на герое", atlas.center_on.bind(s.pos))
	_add_command(commands, "ЗАМОК", "Открыть выбранный замок", _open_town)
	commands.get_child(-1).name = "OpenTown"
	_add_command(commands, "КАТАЛОГ", "Воины фракций", hub._catalog.bind(0 if s.home != 3 else 5))
	_add_command(commands, "ТАВЕРНА", "Нанять героя в замке за 2500 золота", _tavern)
	_add_command(commands, "МЕНЮ", "Меню путешествия", _menu)
	var towns := VBoxContainer.new()
	towns.name = "TownList"
	towns.add_theme_constant_override("separation", 2)
	columns.add_child(towns)
	if not hub.trip.owns(hub.castle):
		hub.castle = s.home
	for q in s.towns.size():
		if not hub.trip.owns(q):
			continue
		var icon := _button("", "%s • замок %d" % [hub.trip.REALMS[hub.trip.faction(q)], q + 1])
		icon.name = "Town%d" % q
		icon.custom_minimum_size = Vector2(45, 42)
		icon.icon = Art.find("L0%d" % (hub.trip.faction(q) + 1))
		icon.expand_icon = true
		if q == hub.castle:
			icon.add_theme_stylebox_override("normal", SkinTheme.box("294565", "e5bd68", 2))
		icon.pressed.connect(_select_town.bind(q))
		towns.add_child(icon)


func _hero_card() -> void:
	var s: Dictionary = hub.trip.state
	var panel := PanelContainer.new()
	panel.name = "HeroInfoPanel"
	panel.add_theme_stylebox_override("panel", SkinTheme.box("10233c", "795c37"))
	sidebar.add_child(panel)
	var content := HBoxContainer.new()
	panel.add_child(content)
	var portrait := _button("", "Открыть окно героя")
	portrait.icon = Art.find("H%d" % s.hero)
	portrait.expand_icon = true
	portrait.custom_minimum_size = Vector2(48, 50)
	portrait.pressed.connect(hub._hero)
	content.add_child(portrait)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(labels)
	var name_label := _label(String(hub.db.heroes[s.hero]), 16, "e5bd68")
	name_label.clip_text = true
	name_label.tooltip_text = String(hub.db.heroes[s.hero])
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	labels.add_child(name_label)
	labels.add_child(_label("Ур. %d • ход %d" % [hub.trip.hero_level(), s.moves], 13, "f4ead5"))
	var attrs := _label("Атака %d  •  Защита %d" % [s.get("atk", 0), s.get("def", 0)], 12, "b6c4d5")
	labels.add_child(attrs)


func _army() -> void:
	var s: Dictionary = hub.trip.state
	var content: Dictionary = hub.db.duplicate(true)
	preload("res://jck_rules.gd").Book.install(content)
	sidebar.add_child(_label("ОТРЯД • %d / 7" % s.army.size(), 12, "e5bd68"))
	var slots := GridContainer.new()
	slots.name = "ArmyPanel"
	slots.columns = 4
	sidebar.add_child(slots)
	for i in 7:
		var button := _button("", "Пустое место в отряде")
		button.custom_minimum_size = Vector2(45, 38)
		if i < s.army.size():
			var key: String = s.army[i]
			button.icon = Art.card_face(key, content.cards[key])
			button.expand_icon = true
			button.tooltip_text = String(content.cards[key].name)
			button.pressed.connect(hub._beast.bind(key, hub._world, "Боец отряда"))
		else:
			button.disabled = true
		slots.add_child(button)


func _bottom_bar() -> void:
	var foot := PanelContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.add_theme_stylebox_override("panel", SkinTheme.box("101f35", "b38a4a", 2))
	foot.offset_top = -54
	add_child(foot)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	foot.add_child(lines)
	status = _label("", 13, "e5bd68")
	status.name = "StatusBar"
	status.clip_text = true
	lines.add_child(status)
	var resources := HBoxContainer.new()
	resources.name = "ResourceBar"
	resources.add_theme_constant_override("separation", 6)
	lines.add_child(resources)
	var s: Dictionary = hub.trip.state
	var amounts: Array = [s.gold, s.wood, s.ore, s.rare[0], s.rare[1], s.rare[2], s.rare[3]]
	var names := ["Золото", "Дерево", "Руда", "Ртуть", "Сера", "Кристаллы", "Самоцветы"]
	for i in amounts.size():
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.tooltip_text = "%s: %s" % [names[i], amounts[i]]
		resources.add_child(cell)
		var glyph = GiftIcon.new()
		glyph.gift_id = i
		glyph.custom_minimum_size = Vector2(20, 20)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(glyph)
		var value := _label(str(amounts[i]), 14, "f4ead5")
		cell.add_child(value)
	var date := _label("Неделя %d • день %d" % [hub.trip.week(), s.day], 14, "e5bd68")
	resources.add_child(date)
	status.text = (
		hub.trip.note if not hub.trip.note.is_empty() else "Четыре дороги • выберите клетку карты"
	)


func _clear_note() -> void:
	note_visible = false


func _hover(text: String) -> void:
	if not note_visible:
		status.text = text if not text.is_empty() else "Четыре дороги • выберите клетку карты"


func _on_resize() -> void:
	call_deferred("_fit_view")


func _fit_view() -> void:
	if not is_instance_valid(hub) or not is_instance_valid(atlas):
		return
	offset_left = -hub.offset.x
	offset_right = -hub.offset.x
	offset_top = -hub.offset.y
	offset_bottom = -hub.offset.y
	atlas.offset_left = -hub.offset.x
	atlas.offset_right = -hub.offset.x - 236
	atlas.offset_top = -hub.offset.y
	atlas.offset_bottom = -hub.offset.y - 54


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not is_instance_valid(menu):
			_menu()
			get_viewport().set_input_as_handled()


func _select_hero(id: int) -> void:
	if id == hub.trip.state.hero:
		atlas.center_on(hub.trip.state.pos)
	else:
		hub._travel(hub.trip.select.bind(id))


func _select_town(id: int) -> void:
	if hub.castle == id:
		hub._town(id)
	else:
		hub.castle = id
		atlas.center_on(hub.trip.state.towns[id])
		hub._world()
		var new_map = hub.screen.get_node_or_null("AdventureMap")
		if new_map:
			new_map.center_on(hub.trip.state.towns[id])


func _open_town() -> void:
	if hub.trip.owns(hub.castle):
		hub._town(hub.castle)


func _tavern() -> void:
	# Existing tavern is available through the selected owned castle.
	if hub.trip.owns(hub.castle):
		hub._town(hub.castle)


func _end_day(button: Button) -> void:
	if button.disabled:
		return
	button.disabled = true
	hub._travel(hub.trip.rest)


func _menu() -> void:
	if is_instance_valid(menu):
		return
	atlas.inspect.hide()
	menu = PopupPanel.new()
	menu.name = "AdventureMenu"
	var menu_style := SkinTheme.box("101f35", "d6ae69", 2)
	menu_style.set_content_margin_all(9)
	menu_style.shadow_color = Color("000000aa")
	menu_style.shadow_size = 6
	menu.add_theme_stylebox_override("panel", menu_style)
	add_child(menu)
	var list := VBoxContainer.new()
	menu.add_child(list)
	_add_command(list, "Продолжить", "Закрыть меню", menu.hide)
	_add_command(list, "Новое путешествие", "Подготовка новой игры", hub._choose_realm)
	_add_command(
		list, "Уволить героя", "Армия и артефакты героя будут потеряны", _dismiss_from_menu
	)
	list.get_child(-1).disabled = hub.trip.state.party.size() <= 1
	_add_command(list, "Главное меню", "Вернуться в главное меню", hub.home)
	menu.popup_hide.connect(menu.queue_free)
	menu.popup_centered()


func _dismiss_from_menu() -> void:
	menu.hide()
	hub._confirm_dismiss()


func _add_command(parent: Node, text: String, hint: String, action: Callable) -> void:
	var button := _button(text, hint)
	button.add_theme_font_size_override("font_size", 12)
	button.custom_minimum_size = Vector2(58, 28)
	button.pressed.connect(action)
	parent.add_child(button)


func _button(text: String, tip: String) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	return button


func _label(text: String, fontsize: int, color: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", fontsize)
	label.add_theme_color_override("font_color", Color(color))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
