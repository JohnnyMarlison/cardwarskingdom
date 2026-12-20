# gdlint: disable=max-line-length,max-public-methods
extends Control
const Data = preload("res://production/archer_dan/cards/card_data.gd")
const Card = preload("res://production/archer_dan/cards/card_view.gd")
const Lab = preload("res://production/archer_dan/cards/lab_state.gd")
const Rig = preload("res://production/archer_dan/dan_rig.gd")
var state := Lab.new()
var puppet: Node2D
var card_nodes: Array = []
var status: Label
var hint: Label
var log_text: Label
var target_buttons: Array = []
var preview: Control
var preview_card: Control
var preview_info: Label
var flash: ColorRect
var capture_mode := false


func _ready() -> void:
	scale = Vector2.ONE * 0.88
	position = Vector2(30, 4)
	state.reset()
	build_ui()
	refresh()
	if "--card-capture" in OS.get_cmdline_user_args():
		capture_mode = true
		capture_sequence.call_deferred()


func panel(rect: Rect2, color: Color, border: Color = Color("816b43")) -> Panel:
	var node := Panel.new()
	node.position = rect.position
	node.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	node.add_theme_stylebox_override("panel", style)
	add_child(node)
	return node


func text(value: String, rect: Rect2, font_size: int, color: Color = Color("eee5ce")) -> Label:
	var node := Label.new()
	node.position = rect.position
	node.size = rect.size
	node.text = value
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node


func button(value: String, rect: Rect2, callback: Callable) -> Button:
	var node := Button.new()
	node.position = rect.position
	node.size = rect.size
	node.text = value
	node.add_theme_font_size_override("font_size", 14)
	node.pressed.connect(callback)
	add_child(node)
	return node


func build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("111c18")
	background.position = Vector2(-50, -50)
	background.size = Vector2(1600, 1000)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	panel(Rect2(18, 16, 1329, 61), Color("253a2b"), Color("ad965c"))
	text("CORN  /  CREATURE & CARD LAB", Rect2(36, 26, 650, 32), 23, Color("ffe4a3"))
	text("ИЗОЛИРОВАННЫЙ ПРОТОТИП   •   JCK", Rect2(949, 32, 380, 24), 13, Color("c7d2b1"))
	panel(Rect2(18, 88, 320, 408), Color("263a2b"))
	text("ARCHER DAN", Rect2(38, 106, 280, 31), 24, Color("ffdf90"))
	text("ЛУЧНИК  •  CORN  •  RARE  ★★", Rect2(38, 138, 280, 24), 12, Color("b8d2a3"))
	text("РЕФЕРЕНС: ур. 10   HP 358   ATK 152\nMGC 131   CRT 20%   стоимость 4", Rect2(38, 407, 275, 49), 13)
	text("Визуальная модель — прототип", Rect2(38, 463, 280, 20), 12, Color("a8c79f"))
	puppet = Rig.new()
	puppet.position = Vector2(40, 145)
	puppet.scale = Vector2(0.32, 0.32)
	add_child(puppet)
	panel(Rect2(350, 88, 645, 408), Color("202e25"))
	text("УЧЕБНОЕ ПОЛЕ", Rect2(370, 105, 400, 28), 20, Color("ffdf90"))
	text("Выберите карту и дружественную линию. ПКМ — крупный просмотр.", Rect2(370, 137, 600, 24), 13, Color("bad0aa"))
	status = text("", Rect2(370, 172, 580, 27), 16, Color("f0d49a"))
	for lane in 4:
		var target := button("", Rect2(370 + lane * 150, 212, 140, 107), func(): play_target(lane))
		target_buttons.append(target)
	button("Призвать союзника", Rect2(370, 334, 187, 34), deploy)
	button("Сбросить опыт", Rect2(565, 334, 155, 34), reset_lab)
	button("Анимация атаки", Rect2(728, 334, 177, 34), func(): puppet.play_animation("attack"))
	hint = text("", Rect2(370, 382, 595, 95), 13, Color("c8d4b7"))
	panel(Rect2(1007, 88, 340, 408), Color("202b23"))
	text("ЖУРНАЛ", Rect2(1028, 105, 270, 27), 20, Color("ffdf90"))
	log_text = text("", Rect2(1028, 147, 296, 310), 14, Color("d7dec8"))
	text("ЛИЧНЫЕ КАРТЫ  /  ВЫБОР И ОСМОТР", Rect2(24, 504, 750, 28), 18, Color("ffdf90"))
	for i in Data.CARDS.size():
		var card := Card.new()
		card.configure(i, Data.CARDS[i])
		card.position = Vector2(24 + i * 213, 538)
		card.selected.connect(select_card)
		card.hovered.connect(hover_card)
		card.inspect_requested.connect(show_preview)
		add_child(card)
		card_nodes.append(card)
	text("НАВЕДЕНИЕ — ПОДСКАЗКА\nПКМ — ОСМОТР КАРТЫ\nЛКМ — ВЫБОР ДЛЯ РОЗЫГРЫША", Rect2(1100, 563, 235, 92), 13, Color("b8c9ae"))
	text("Референсные характеристики не подменяют данные боя. Иллюстрации AI — концепты, не копии оригинала.", Rect2(1100, 681, 235, 115), 12, Color("a1b69d"))
	flash = ColorRect.new()
	flash.position = Vector2(350, 88)
	flash.size = Vector2(645, 408)
	flash.color = Color(0.95, 0.83, 0.3, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	build_preview()


func build_preview() -> void:
	preview = Control.new()
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.visible = false
	add_child(preview)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.025, 0.88)
	shade.position = Vector2(-50, -50)
	shade.size = Vector2(1600, 1000)
	preview.add_child(shade)
	preview_info = Label.new()
	preview_info.position = Vector2(820, 220)
	preview_info.size = Vector2(400, 220)
	preview_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_info.add_theme_font_size_override("font_size", 19)
	preview.add_child(preview_info)
	var close := Button.new()
	close.position = Vector2(820, 490)
	close.size = Vector2(180, 40)
	close.text = "Закрыть  [Esc]"
	close.pressed.connect(func(): preview.visible = false)
	preview.add_child(close)


func show_preview(index: int) -> void:
	if is_instance_valid(preview_card):
		preview_card.queue_free()
	var card := Card.new()
	card.configure(index, Data.CARDS[index], true)
	card.position = Vector2(390, 168)
	card.scale = Vector2(1.8, 1.8)
	preview.add_child(card)
	preview_card = card
	preview_info.text = "%s\n%s  •  стоимость %d\n\n%s\n\n%s" % [Data.CARDS[index].name, Data.CARDS[index].type, Data.CARDS[index].cost, Data.CARDS[index].text, Data.CARDS[index].reference]
	preview.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		get_tree().change_scene_to_file("res://production/corn_lab/launcher.tscn")
		return
	if event.is_action_pressed("ui_cancel"):
		preview.visible = false


func select_card(index: int) -> void:
	state.choose(index)
	refresh()


func hover_card(index: int) -> void:
	hint.text = "%s  •  %d энергии\n%s\n%s" % [Data.CARDS[index].key, Data.CARDS[index].cost, Data.CARDS[index].text, Data.CARDS[index].reference]


func play_target(lane: int) -> void:
	var selected := state.selected
	if state.play(lane):
		puppet.play_animation("hurt" if selected == 2 else "attack")
		flash.color.a = 0.38
		var tween := create_tween()
		tween.tween_property(flash, "color:a", 0.0, 0.7)
	refresh()


func deploy() -> void:
	state.deploy()
	refresh()


func reset_lab() -> void:
	state.reset()
	refresh()


func refresh() -> void:
	var g = state.game
	status.text = "ЭНЕРГИЯ  %d / 10     •     СОЮЗНИКОВ  %d" % [g.sides[0].energy, g.units(0).size()]
	for lane in 4:
		var unit = g.unit_at(0, lane)
		var label := "ЛИНИЯ %d\nПУСТО" % (lane + 1)
		if unit:
			label = "ЛИНИЯ %d  •  %s\nHP %d/%d   ATK %d\nМетк. %d  Броня %d\nЗемля %s" % [lane + 1, unit.key, unit.hp, unit.cap, g.power(unit), unit.aim, unit.armor, "CORN" if unit.land == 0 else "—"]
		target_buttons[lane].text = label
	for i in card_nodes.size():
		card_nodes[i].chosen = state.selected == i
		card_nodes[i].unavailable = Data.CARDS[i].key not in g.sides[0].hand
		card_nodes[i].modulate = Color(0.55, 0.55, 0.55) if card_nodes[i].unavailable else Color.WHITE
		card_nodes[i].queue_redraw()
	log_text.text = "\n\n".join(state.logs)
	if state.selected >= 0:
		hover_card(state.selected)
	elif hint.text == "":
		hint.text = "Карта действует по существующим правилам проекта. Здесь нет пользовательского сохранения."


func capture_sequence() -> void:
	await get_tree().create_timer(1.5).timeout
	await snapshot("overview")
	for i in Data.CARDS.size():
		show_preview(i)
		await get_tree().create_timer(0.35).timeout
		await snapshot(Data.CARDS[i].id)
	preview.visible = false
	card_nodes[0]._entered()
	await get_tree().create_timer(0.35).timeout
	await snapshot("hover")
	card_nodes[0]._exited()
	select_card(2)
	await get_tree().create_timer(0.3).timeout
	await snapshot("targeting")
	play_target(0)
	await get_tree().create_timer(0.4).timeout
	await snapshot("result")
	get_tree().quit()


func snapshot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://production/archer_dan/cards/previews/" + name + ".png")
	print("CARD_CAPTURE ", name)
