extends Control
## Anchored at the home slot even while the body lunges.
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
	var font := preload("res://lettering.gd").face()
	for i in roster.size():
		var u: Dictionary = roster[i]
		var center := anchors[i] + Vector2(0, 23)
		var ratio := clampf(float(u.hp) / maxf(1, u.cap), 0, 1)
		var pivot := center - Vector2(0, 86)
		var start := PI / 2 - 0.39
		for width in [24, 16]:
			draw_arc(
				pivot,
				86,
				start,
				start + 0.78,
				25,
				ink if width == 24 else Color("553c53"),
				width,
				true
			)
		if ratio > 0:
			draw_arc(
				pivot,
				86,
				start,
				start + 0.78 * ratio,
				25,
				Color("48aa71" if ratio > 0.3 else "c34a46"),
				16,
				true
			)
		if u.shield:
			draw_circle(center + Vector2(-57, -11), 12, ink)
			draw_circle(center + Vector2(-57, -11), 9, Color("4faaff"))
		draw_circle(center + Vector2(-35, 0), 15, ink)
		draw_circle(center + Vector2(-35, 0), 12, Color("a63f35"))
		draw_string(
			font, center + Vector2(-49, 5), str(int(u.atk)), HORIZONTAL_ALIGNMENT_CENTER, 28, 14
		)
		draw_string(
			font, center + Vector2(-22, 5), "%d HP" % u.hp, HORIZONTAL_ALIGNMENT_CENTER, 52, 13
		)
		var state := PackedStringArray()
		if u.get("land", -1) >= 0:
			var icon := preload("res://paintings.gd").find("L0%d" % (u.land + 1))
			draw_texture_rect(icon, Rect2(center + Vector2(27, -14), Vector2(28, 28)), false)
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
			var at := center + Vector2(-86, 26)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 172, 12, 5, ink)
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 172, 12)
