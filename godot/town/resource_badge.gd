extends "res://res_icons.gd"
## A single enlarged copy of the existing resource glyph, without wallet text.
var resource_index := 0


func _draw() -> void:
	_res_icon(resource_index, Vector2(20, 20), 2.0)
