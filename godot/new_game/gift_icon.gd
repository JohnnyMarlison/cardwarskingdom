extends "res://res_icons.gd"
## Reuses the game's vector resource art rather than emoji or an external asset.
var gift_id := -1


func _draw() -> void:
	var center := size * 0.5
	if gift_id in range(7):
		_res_icon(gift_id, center, 1.8)
	elif gift_id == 7:
		draw_colored_polygon(
			PackedVector2Array(
				[
					center + Vector2(0, -14),
					center + Vector2(11, 0),
					center + Vector2(0, 14),
					center + Vector2(-11, 0)
				]
			),
			Color("e5bd68")
		)
		draw_circle(center, 4, Color("3c6386"))
