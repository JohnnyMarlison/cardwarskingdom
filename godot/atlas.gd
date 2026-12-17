extends Control
const COLORS = ["d4ac50", "da8498", "649d76", "75afcb"]
const POINTS = [
	Vector2(83, 66),
	Vector2(250, 56),
	Vector2(75, 196),
	Vector2(223, 160),
	Vector2(311, 202),
	Vector2(372, 238)
]
var trip


func point(id: int) -> Vector2:
	if id == 24:
		return Vector2(438, 293)
	var p: Vector2 = POINTS[id % 6]
	var q := floori(id / 6.0)
	return Vector2(876 - p.x if q % 2 else p.x, 586 - p.y if q >= 2 else p.y)


func _draw() -> void:
	var ink := Color("282339")
	for q in 4:
		var origin := Vector2(q % 2 * 438, floori(q / 2.0) * 293)
		var hue := Color(COLORS[q])
		draw_rect(Rect2(origin + Vector2.ONE * 3, Vector2(432, 287)), hue.darkened(.25))
		for i in 55:
			var p := origin + Vector2(25 + (i * 103) % 388, 26 + (i * 67) % 243)
			draw_circle(p, 13, hue.darkened(.32))
			draw_colored_polygon(
				PackedVector2Array([p + Vector2(-9, 4), p + Vector2(0, -17), p + Vector2(10, 4)]),
				hue
			)
		for edge in trip.ROADS:
			var a := point(q * 6 + edge[0])
			var b := point(24 if edge[1] == 24 else q * 6 + edge[1])
			draw_line(a, b, ink, 12, true)
			draw_line(a, b, Color("ffe1a2"), 7, true)
	for i in 25:
		var p := point(i)
		draw_circle(p, 31, ink)
		draw_circle(
			p,
			27,
			Color(
				(
					"ffe98b"
					if i in trip.neighbors(trip.state.pos)
					else "f7d2ad" if i in trip.state.taken else "bdaab1"
				)
			)
		)
		if i % 6 == 0:
			for n in [-1, 0, 1]:
				var base := p + Vector2(14 * n, 0)
				draw_rect(Rect2(base + Vector2(-7, -9), Vector2(14, 26)), Color("fff7cf"))
				draw_colored_polygon(
					PackedVector2Array(
						[
							base + Vector2(-9, -8),
							base + Vector2(0, -25 + abs(n) * 7),
							base + Vector2(9, -8)
						]
					),
					Color("c23d42")
				)
			draw_rect(Rect2(p + Vector2(-4, 6), Vector2(8, 11)), ink)
		else:
			draw_string(
				preload("res://lettering.gd").face(true),
				p + Vector2(-25, 8),
				["", "Л", "Р", "О", "!", "А"][i % 6],
				HORIZONTAL_ALIGNMENT_CENTER,
				50,
				23,
				ink
			)
	draw_arc(point(trip.state.pos), 34, 0, TAU, 64, Color("69ffda"), 5, true)
