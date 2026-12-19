extends Control
## Тематические иконки ресурсов (чат 19.12: «к ресурсам добавь тематические
## иконки»). Процедурный _draw в стиле wallet.gd: векторная чёткость, без
## растры — никаких проблем с прозрачностью и стилем UI.
## set_amounts([gold, wood, ore, ртуть, сера, кристаллы, камни], compact).

const TINT := [
	"ffc342",  # золото — монета
	"a97142",  # дерево — бревно
	"9aa4b1",  # руда — рудный камень
	"d8d8de",  # ртуть — колба
	"f0e68c",  # сера — кучка
	"68ddff",  # кристаллы — огранка
	"b0a89c",  # камни — валун
]

var amounts: Array = []
var compact := false


func set_amounts(a: Array, small := false) -> void:
	amounts = a
	compact = small
	queue_redraw()


func _draw() -> void:
	var step: int = 48 if compact else 110
	var fs: int = 12 if compact else 15
	var sc: float = 0.72 if compact else 1.0
	for i in amounts.size():
		var cx := 9.0 + step * i
		_res_icon(i, Vector2(cx, 9.0), sc)
		draw_string(
			get_theme_default_font(),
			Vector2(cx + 13.0, 14.0),
			str(int(amounts[i])),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			fs,
			Color("e8e6f0")
		)


func _res_icon(i: int, c: Vector2, sc: float) -> void:
	var tint := Color(TINT[i])
	var dark := tint.darkened(0.45)
	match i:
		0:  # золото — монета
			draw_circle(c, 7.0 * sc, tint)
			draw_arc(c, 4.5 * sc, 0.0, TAU, 20, dark, 1.5 * sc, true)
			draw_circle(c + Vector2(-2, -2) * sc, 1.6 * sc, Color.WHITE)
		1:  # дерево — бревно
			draw_rect(
				Rect2(c + Vector2(-8, -4) * sc, Vector2(16, 8) * sc),
				Color("8a5a33")
			)
			draw_circle(c + Vector2(-6, 0) * sc, 4.0 * sc, tint)
			draw_arc(
				c + Vector2(-6, 0) * sc, 2.2 * sc, 0.0, TAU, 16,
				Color("5f3c22"), 1.2 * sc, true
			)
		2:  # руда — рудный камень
			var pts := PackedVector2Array([
				c + Vector2(-7, 4) * sc, c + Vector2(-4, -5) * sc,
				c + Vector2(3, -7) * sc, c + Vector2(8, 1) * sc,
				c + Vector2(4, 6) * sc, c + Vector2(-2, 7) * sc,
			])
			draw_colored_polygon(pts, tint)
			draw_line(
				c + Vector2(-3, -2) * sc, c + Vector2(2, -4) * sc,
				Color.WHITE, 1.2 * sc
			)
		3:  # ртуть — колба
			draw_rect(
				Rect2(c + Vector2(-1.5, -8) * sc, Vector2(3, 6) * sc), tint
			)
			draw_circle(c + Vector2(0, 2) * sc, 5.0 * sc, tint)
			draw_circle(c + Vector2(1.5, 1) * sc, 1.5 * sc, Color.WHITE)
		4:  # сера — кучка
			var spts := PackedVector2Array([
				c + Vector2(-7, 5) * sc, c + Vector2(-2, -5) * sc,
				c + Vector2(3, -4) * sc, c + Vector2(7, 5) * sc,
			])
			draw_colored_polygon(spts, tint)
			draw_line(
				c + Vector2(-7, 5) * sc, c + Vector2(7, 5) * sc, dark, 1.5 * sc
			)
		5:  # кристалл — огранка
			var dpts := PackedVector2Array([
				c + Vector2(0, -8) * sc, c + Vector2(6, -2) * sc,
				c + Vector2(3, 7) * sc, c + Vector2(-3, 7) * sc,
				c + Vector2(-6, -2) * sc,
			])
			draw_colored_polygon(dpts, tint)
			draw_line(
				c + Vector2(0, -8) * sc, c + Vector2(0, 6) * sc,
				Color.WHITE, 1.2 * sc
			)
		_:  # камни — валун
			var mpts := PackedVector2Array([
				c + Vector2(-6, 3) * sc, c + Vector2(-5, -3) * sc,
				c + Vector2(1, -6) * sc, c + Vector2(7, -1) * sc,
				c + Vector2(5, 5) * sc, c + Vector2(-1, 6) * sc,
			])
			draw_colored_polygon(mpts, tint)
			draw_circle(c + Vector2(-2, -2) * sc, 1.5 * sc, Color.WHITE)
