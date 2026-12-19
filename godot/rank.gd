extends TextureButton
## The drag source carries its row so the drop knows whether the stack
## travels to the squad (from garrison) or back (from squad).
signal transfer(row: int, key: String)
var key := ""
var row := 0


func _get_drag_data(_at: Vector2) -> Variant:
	if disabled or key.is_empty():
		return null
	var pic := TextureRect.new()
	pic.texture = texture_normal
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.size = Vector2(56, 56)
	set_drag_preview(pic)
	return [row, key]


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return not disabled and key.is_empty() and data is Array and data.size() == 2 and data[0] != row


func _drop_data(_at: Vector2, data: Variant) -> void:
	# Чат 19.12: направление переноса = строка-источник (0 — из гарнизона).
	transfer.emit(int(data[0]), String(data[1]))
