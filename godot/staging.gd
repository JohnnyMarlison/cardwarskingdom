extends RefCounted


# Keep lane IDs stable for effects, even when the visible row closes a gap.
static func position_for(row: Array, lane: int) -> float:
	var occupied := 4 - row.count(null)
	if occupied == 0 or occupied == 4:
		return (lane - 1.5) * 2.8
	var rank := 0
	for j in lane:
		if (row[j] == null) == (row[lane] == null):
			rank += 1
	if row[lane]:
		return (rank - (occupied - 1) * 0.5) * 2.8
	return [[-2.8, 2.8, 5.6], [-4.2, 4.2], [5.6]][occupied - 1][rank]


static func closeup(panel, portraits) -> void:
	var focus := TextureRect.new()
	focus.texture = portraits[1].texture
	focus.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	focus.size = Vector2(218, 218)
	focus.position = Vector2(531, 152)
	focus.pivot_offset = focus.size / 2
	focus.scale = Vector2.ONE * 0.3
	focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(focus)
	var closeup := focus.create_tween()
	closeup.tween_property(focus, "scale", Vector2.ONE, 0.17).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	closeup.tween_interval(0.2)
	closeup.tween_property(focus, "modulate:a", 0.0, 0.14)
	closeup.tween_callback(focus.queue_free)
