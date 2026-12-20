# gdlint: disable=max-line-length
extends Control
const Catalog = preload("res://production/corn_lab/catalog.gd")
var group := 0
var selected := 0
var rows: Array[Button] = []
var tabs: Array[Button] = []
var artwork: TextureRect
var art_missing: Label
var title: Label
var subtitle: Label
var reference: Label
var implementation: Label
var validity: Label
var help: Label


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("15241b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	panel(Rect2(20,18,1240,64), Color("263e2d"))
	text("CORN PRODUCTION LAB", Rect2(42,27,600,32), 24, Color("f2d791"))
	text("CATALOGUE  /  ИЗОЛИРОВАННЫЙ ПРОТОТИП", Rect2(860,37,370,24), 13, Color("b8ceaa"))
	text("ПЕРСОНАЖИ И КАРТОЧНЫЕ СЛОТЫ", Rect2(30,103,500,27), 18, Color("e9d09a"))
	for i in 5:
		var b := button(Catalog.CREATURES[i], Rect2(30+i*246,140,235,38), func(): choose_group(i))
		tabs.append(b)
	panel(Rect2(30,192,500,401), Color("203329"))
	panel(Rect2(545,192,705,401), Color("202e25"))
	for i in 5:
		var row := button("", Rect2(48,210+i*70,464,58), func(): choose_card(i))
		rows.append(row)
	artwork = TextureRect.new()
	artwork.position = Vector2(565,212)
	artwork.size = Vector2(226,260)
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(artwork)
	art_missing = text("ИЛЛЮСТРАЦИЯ\nНЕ СОЗДАНА", Rect2(584,302,190,80), 18, Color("d3b78a"))
	art_missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title = text("", Rect2(810,211,410,30), 22, Color("f4d594"))
	subtitle = text("", Rect2(810,246,410,27), 14, Color("bad1a6"))
	reference = text("", Rect2(810,291,412,83), 16, Color("ede8d7"))
	implementation = text("", Rect2(810,388,412,120), 15, Color("d3dcc9"))
	validity = text("", Rect2(565,525,650,42), 14, Color("d9b970"))
	help = text("", Rect2(35,605,1210,30), 14, Color("b7cba9"))
	button("Линейка и анимации", Rect2(35,645,238,42), func(): get_tree().change_scene_to_file("res://production/corn_final_pair/showcase.tscn"))
	button("Боевая проба Archer", Rect2(283,645,238,42), func(): get_tree().change_scene_to_file("res://production/archer_dan/cards/lab.tscn"))
	button("Шаг четырёхногих", Rect2(531,645,238,42), func(): get_tree().change_scene_to_file("res://production/corn_quadrupeds/showcase.tscn"))
	text("Сцены не используют сохранения и не меняют баланс.", Rect2(795,651,450,30), 13, Color("aabfa2"))
	refresh()
	if "--catalog-capture" in OS.get_cmdline_user_args():
		capture.call_deferred()


func panel(rect: Rect2, color: Color) -> void:
	var node := Panel.new()
	node.position = rect.position
	node.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("a88d55")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	node.add_theme_stylebox_override("panel", style)
	add_child(node)


func text(value: String, rect: Rect2, size: int, color: Color) -> Label:
	var node := Label.new()
	node.position = rect.position
	node.size = rect.size
	node.text = value
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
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


func choose_group(index: int) -> void:
	group = index
	selected = 0
	refresh()


func choose_card(index: int) -> void:
	selected = index
	refresh()


func refresh() -> void:
	for i in 5:
		var id: String = Catalog.SLOTS[group][i]
		var card: Dictionary = Catalog.CARDS[id]
		rows[i].text = "%s   %d   %s   /   %s" % ["▶" if i == selected else "", card.cost, card.ru, card.en]
		tabs[i].modulate = Color("f5dc95") if i == group else Color.WHITE
	var id: String = Catalog.SLOTS[group][selected]
	var card: Dictionary = Catalog.CARDS[id]
	var path := Catalog.art_path(id)
	artwork.texture = load(path) if path != "" else null
	art_missing.visible = path == ""
	title.text = card.ru
	subtitle.text = "%s   •   %d энергии   •   %s" % [card.en, card.cost, card.get("type", "Заклинание")]
	reference.text = "РЕФЕРЕНС\n" + card.reference
	implementation.text = "ПРОЕКТ / НЕОПРЕДЕЛЁННОСТЬ\n" + card.project
	validity.text = "СТАТУС: %s    •    ИЛЛЮСТРАЦИЯ: %s" % [card.status, "КОНЦЕПТ AI" if path != "" else "НЕТ"]
	help.text = "25 слотов / 22 уникальные карты  •  Дубликаты сохранены  •  Это каталог, не подтверждение готовности эффектов"


func capture() -> void:
	await get_tree().create_timer(0.5).timeout
	for i in 5:
		choose_group(i)
		await get_tree().create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://production/corn_lab/previews/catalog_%d.png" % i)
	print("CORN_CATALOG_CAPTURE_OK")
	get_tree().quit()
