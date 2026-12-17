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
		_badge(center + Vector2(-51, 1), "7635bb", str(u.attack_cost))
		_badge(center + Vector2(25, 9), "cc372b", str(u.atk))
		_badge(center + Vector2(51, 0), "3059b7", str(u.magic))
		var state := PackedStringArray()
		if u.get("land", -1) >= 0:
			var icon := preload("res://paintings.gd").find("L0%d" % (u.land + 1))
			draw_texture_rect(icon, Rect2(center + Vector2(58, -35), Vector2(28, 28)), false)
		if u.ice:
			state.append("ice")
		if u.poison:
			state.append("poison")
		if u.shield:
			state.append("shield")
		if u.tired:
			state.append("rest")
		if u.temp > 0:
			state.append("buff")
		for n in state.size():
			var at := center + Vector2((n - (state.size() - 1) * 0.5) * 31, -107)
			_status(at, state[n], int(u.poison))


func _status(at: Vector2, kind: String, turns: int) -> void:
	var colors := {
		"poison": "82aa2d", "ice": "1998da", "shield": "4267cb", "rest": "725581", "buff": "e77733"
	}
	draw_circle(at, 14, ink)
	draw_circle(at, 11, Color(colors[kind]))
	var font := Letters.face()
	var duration := "1 т."
	match kind:
		"ice":
			for i in 6:
				draw_line(at, at + Vector2.UP.rotated(i * TAU / 6) * 8, Color.WHITE, 2, true)
		"poison":
			duration = "%d т." % turns
			draw_circle(at, 6, Color.WHITE)
			for d in [-1, 1]:
				draw_circle(at + Vector2(d * 2.5, 0), 1.8, ink)
			draw_rect(Rect2(at + Vector2(-3, 4), Vector2(6, 4)), Color.WHITE)
		"shield":
			duration = "1×"
			draw_colored_polygon(
				PackedVector2Array(
					[
						at + Vector2(-6, -6),
						at + Vector2(6, -6),
						at + Vector2(5, 3),
						at + Vector2(0, 8),
						at + Vector2(-5, 3)
					]
				),
				Color.WHITE
			)
		_:
			draw_string(
				font,
				at + Vector2(-10, 5),
				"Z" if kind == "rest" else "+",
				HORIZONTAL_ALIGNMENT_CENTER,
				20,
				16
			)
	var label := at + Vector2(-16, -17)
	draw_string_outline(font, label, duration, HORIZONTAL_ALIGNMENT_CENTER, 32, 12, 4, ink)
	draw_string(font, label, duration, HORIZONTAL_ALIGNMENT_CENTER, 32, 12)


func _badge(at: Vector2, hue: String, value: String) -> void:
	draw_circle(at, 14, ink)
	draw_circle(at, 11, Color(hue))
	var font := Letters.face()
	draw_string(font, at + Vector2(-14, 5), value, HORIZONTAL_ALIGNMENT_CENTER, 28, 14)
