extends HBoxContainer
signal changed(row: int, column: int, value: int)
const Selector = preload("res://new_game/selector.gd")
var selectors: Array = []


func build(row: int, options: Array, values: Array) -> void:
	add_theme_constant_override("separation", 4)
	var identity := VBoxContainer.new()
	identity.custom_minimum_size = Vector2(86, 0)
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(identity)
	var flag := Label.new()
	flag.text = "◆  I" if row == 0 else "◆  II"
	flag.add_theme_color_override("font_color", Color("e87866") if row == 0 else Color("7ba9e4"))
	flag.add_theme_font_size_override("font_size", 20)
	identity.add_child(flag)
	var who := Label.new()
	who.text = "ИГРОК\nЧеловек" if row == 0 else "СОПЕРНИК\nКомпьютер"
	who.add_theme_font_size_override("font_size", 13)
	identity.add_child(who)
	for col in 3:
		var s := Selector.new()
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(s)
		s.build(options[col], int(values[col]))
		s.changed.connect(_changed.bind(row, col))
		selectors.append(s)


func _changed(value: int, row: int, col: int) -> void:
	changed.emit(row, col, value)
