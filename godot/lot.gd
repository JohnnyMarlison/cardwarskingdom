extends Control
signal chosen
## Overlay uses projected geometry, not screen-space buttons on the roofs.
var hull: PackedVector2Array


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _has_point(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, hull)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		chosen.emit()
		accept_event()


func _draw() -> void:
	if _has_point(get_local_mouse_position()):
		draw_polyline(hull, Color("422527"), 5, true)
		draw_polyline(hull, Color("ffe288"), 2, true)
