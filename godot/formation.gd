extends Control
## Anchored at the home slot even while the body lunges.
const Letters = preload("res://lettering.gd")
var view: Camera3D
var roster: Array = []
var anchors: Array[Vector2] = []
var ink := Color("292134")


func sync(board, units: Array) -> void:
	view = board.camera
	roster = units
	anchors.clear()
	for u in units:
		anchors.append(view.unproject_position(board.point(u.lane, u.side)))
	queue_redraw()


func _draw() -> void:
	var font := Letters.face()
	for i in roster.size():
		var u: Dictionary = roster[i]
		var center := anchors[i] + Vector2(0, 15)
		var ratio := clampf(float(u.hp) / maxf(1, u.cap), 0, 1)
		var pivot := center - Vector2(0, 65)
		var start := PI / 2 - 0.82
		draw_arc(pivot, 65, start, start + 1.64, 32, ink, 13, true)
		draw_arc(pivot, 65, start, start + 1.64 * ratio, 32, Color("59ce64"), 7, true)
		var hp := center - Vector2(0, 15)
		draw_circle(hp, 12, ink)
		draw_string(font, hp + Vector2(-18, 5), str(int(u.hp)), HORIZONTAL_ALIGNMENT_CENTER, 36, 15)
		_badge(center + Vector2(-51, 1), "7635bb", "–" if u.key == "I03" else str(u.attack_cost))
		_badge(center + Vector2(25, 9), "cc372b", str(u.atk))
		_badge(center + Vector2(51, 0), "3059b7", str(u.magic))
		var state := PackedStringArray()
		if u.get("land", -1) >= 0:
			var icon := preload("res://paintings.gd").find("L0%d" % (u.land + 1))
			draw_texture_rect(icon, Rect2(center + Vector2(58, -35), Vector2(28, 28)), false)
		if u.ice:
			state.append("Лёд")
		if u.poison:
			state.append("Яд %d" % u.poison)
		if u.shield:
			state.append("Щит")
		if u.tired:
			state.append("Отдых")
		if state.size():
			var text := " · ".join(state)
			var at := center + Vector2(-86, -94)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 172, 12, 5, ink)
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 172, 12)


func _badge(at: Vector2, hue: String, value: String) -> void:
	draw_circle(at, 14, ink)
	draw_circle(at, 11, Color(hue))
	var font := Letters.face()
	draw_string(font, at + Vector2(-14, 5), value, HORIZONTAL_ALIGNMENT_CENTER, 28, 14)
