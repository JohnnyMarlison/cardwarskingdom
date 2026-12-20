extends VBoxContainer
## One selector for faction, hero and gift. IDs are independent of display text.
signal changed(value: int)
const Art = preload("res://paintings.gd")
const GiftIcon = preload("res://new_game/gift_icon.gd")

var entries: Array = []
var value := 0
var face: Button
var caption: Label
var popup: PopupPanel
var previous: Button
var next: Button
var glyph


func build(options: Array, current: int) -> void:
	entries = options
	value = current
	add_theme_constant_override("separation", 2)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 2)
	add_child(line)
	previous = _button("‹", 26)
	previous.tooltip_text = "Предыдущий вариант"
	previous.pressed.connect(_step.bind(-1))
	line.add_child(previous)
	face = _button("", 64)
	face.custom_minimum_size.y = 58
	face.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.expand_icon = true
	face.pressed.connect(_open)
	face.gui_input.connect(_face_input)
	line.add_child(face)
	glyph = GiftIcon.new()
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.add_child(glyph)
	next = _button("›", 26)
	next.tooltip_text = "Следующий вариант"
	next.pressed.connect(_step.bind(1))
	line.add_child(next)
	caption = Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size = Vector2(145, 44)
	caption.add_theme_font_size_override("font_size", 14)
	add_child(caption)
	popup = PopupPanel.new()
	popup.name = "SelectionPopup"
	add_child(popup)
	var margin := MarginContainer.new()
	popup.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = 3
	margin.add_child(grid)
	for entry in entries:
		var b := _button(String(entry.name), 135)
		b.custom_minimum_size.y = 62
		b.tooltip_text = String(entry.description)
		if entry.has("icon") and not String(entry.icon).is_empty():
			b.icon = Art.find(String(entry.icon))
			b.expand_icon = true
		b.pressed.connect(_pick.bind(int(entry.id)))
		grid.add_child(b)
	popup.popup_hide.connect(_restore_focus)
	refresh()


func _button(text: String, width: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 40)
	b.focus_mode = Control.FOCUS_ALL
	return b


func _step(direction: int) -> void:
	if entries.size() < 2:
		return
	var at := 0
	for i in entries.size():
		if int(entries[i].id) == value:
			at = i
			break
	_pick(int(entries[posmod(at + direction, entries.size())].id))


func _pick(id: int) -> void:
	value = id
	if popup.visible:
		popup.hide()
	refresh()
	changed.emit(value)


func _face_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
			_step(-1 if event.keycode == KEY_LEFT else 1)
			face.accept_event()


func _open() -> void:
	if not entries.is_empty():
		popup.popup_centered()


func _restore_focus() -> void:
	if is_inside_tree() and face.is_visible_in_tree():
		face.grab_focus()


func refresh() -> void:
	var found := false
	for entry in entries:
		if int(entry.id) != value:
			continue
		found = true
		glyph.gift_id = int(entry.get("resource", -1))
		glyph.queue_redraw()
		caption.text = String(entry.name)
		face.tooltip_text = String(entry.description)
		face.icon = (
			Art.find(String(entry.get("icon", "")))
			if not String(entry.get("icon", "")).is_empty()
			else null
		)
		face.text = (
			"?"
			if value < 0
			else (
				String(entry.get("glyph", "◆")) if face.icon == null and glyph.gift_id < 0 else ""
			)
		)
		break
	if not found:
		glyph.gift_id = -1
		glyph.queue_redraw()
		caption.text = "Нет вариантов"
		face.text = "—"
		face.icon = null
	face.disabled = not found
	previous.disabled = entries.size() < 2
	next.disabled = entries.size() < 2
