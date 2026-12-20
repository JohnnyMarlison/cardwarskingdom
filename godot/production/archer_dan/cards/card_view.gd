# gdlint: disable=max-line-length
extends Control
## Modular card: artwork, cost, labels and frame remain independent.
signal selected(index: int)
signal hovered(index: int)
signal inspect_requested(index: int)
signal left_card
var index := 0
var info: Dictionary = {}
var compact := false
var highlighted := false
var chosen := false
var unavailable := false
var illustration: TextureRect


func configure(i: int, data: Dictionary, preview := false) -> void:
	index = i
	info = data
	compact = preview


func _ready() -> void:
	custom_minimum_size = Vector2(200, 270)
	size = Vector2(200, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if compact else Control.MOUSE_FILTER_STOP
	illustration = TextureRect.new()
	illustration.name = "Artwork"
	illustration.position = Vector2(10, 34)
	illustration.size = Vector2(180, 139)
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	illustration.texture = load("res://production/archer_dan/cards/art/" + info.id + ".png")
	illustration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(illustration)
	label(String(info.name), Vector2(10, 177), Vector2(180, 24), 14, Color("ffe6a0"), true)
	label(String(info.text), Vector2(12, 202), Vector2(176, 44), 11, Color("f5e8ce"), false)
	label(String(info.type).to_upper(), Vector2(12, 248), Vector2(176, 16), 11, Color("b6d29a"), true)
	var number := label(str(info.cost), Vector2(8, 4), Vector2(30, 28), 20, Color("fff7db"), true)
	number.name = "Cost"
	label("CORN  •  " + ("LAND" if info.type == "Ландшафт" else "SPELL"),
		Vector2(48, 8), Vector2(140, 20), 10, Color("efd298"), false)
	mouse_entered.connect(_entered)
	mouse_exited.connect(_exited)
	queue_redraw()


func label(text: String, at: Vector2, bounds: Vector2, font_size: int, color: Color, center: bool) -> Label:
	var node := Label.new()
	node.position = at
	node.size = bounds
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.clip_text = true
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(node)
	return node


func _draw() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("25231a" if not unavailable else "393831")
	frame.border_color = Color("f9df8a" if highlighted or chosen else "ab854b")
	frame.set_border_width_all(3 if highlighted or chosen else 2)
	frame.set_corner_radius_all(8)
	frame.shadow_color = Color("100f0aaa")
	frame.shadow_size = 4
	draw_style_box(frame, Rect2(Vector2.ZERO, Vector2(200, 270)))
	draw_rect(Rect2(8, 174, 184, 2), Color("a58142"))
	draw_circle(Vector2(23, 19), 16, Color("405f31"))
	draw_arc(Vector2(23, 19), 16, 0, TAU, 30, Color("e3bd69"), 2.0, true)
	for x in [12.0, 188.0]:
		draw_circle(Vector2(x, 262), 2.5, Color("dabb6c"))
	if chosen:
		draw_rect(Rect2(5, 5, 190, 260), Color("f7dd8a"), false, 2.0)


func _entered() -> void:
	highlighted = true
	queue_redraw()
	hovered.emit(index)


func _exited() -> void:
	highlighted = false
	queue_redraw()
	left_card.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			selected.emit(index)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			inspect_requested.emit(index)
			accept_event()
