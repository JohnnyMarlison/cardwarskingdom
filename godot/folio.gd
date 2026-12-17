extends Button
## Ink miniature; the same drawing is used for inspection and in hand.
var painting: Texture2D
var card: Dictionary
var tint: Color
var serial: int
var resting := 0.0
var motion: Tween


func configure(key: String, data: Dictionary, hue: Color, angle: float) -> void:
	card = data
	painting = preload("res://paintings.gd").find(key)
	serial = key.hash() % 97
	tint = hue
	resting = angle
	custom_minimum_size = Vector2(171, 131)
	pivot_offset = Vector2(85, 120)
	rotation = angle
	focus_mode = FOCUS_NONE
	tooltip_text = data.name + " • " + data.rarity + "\n" + data.text
	for state in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(lift.bind(true))
	mouse_exited.connect(lift.bind(false))


func lift(up: bool) -> void:
	if motion:
		motion.kill()
	z_index = int(up) * 4
	motion = create_tween().set_parallel()
	motion.tween_property(self, "rotation", 0.0 if up else resting, 0.13)
	motion.tween_property(self, "scale", Vector2.ONE * (1.23 if up else 1.0), 0.13)


func _draw() -> void:
	var ink := Color("221934")
	var paper := Color("fff1c5")
	var center := Vector2(86, 39)
	draw_rect(Rect2(0, 0, 171, 131), ink)
	draw_rect(Rect2(3, 3, 165, 125), tint)
	draw_rect(Rect2(7, 7, 157, 117), tint.darkened(0.54))
	for i in 12:
		var axis := Vector2.RIGHT.rotated(i * PI / 6 + serial)
		draw_colored_polygon(
			PackedVector2Array([center, center + axis * 32, center + axis.rotated(0.21) * 32]), tint
		)
	if painting:
		draw_texture_rect(painting, Rect2(53, 6, 66, 66), false)
	elif card.hp:
		for d in [-1, 1]:
			var ear := center + Vector2(d * 17, -14)
			draw_circle(ear, 9, ink)
			draw_circle(ear, 6, tint)
		draw_circle(center, 23, ink)
		draw_circle(center, 20, tint.lightened(0.22))
		for d in [-1, 1]:
			var eye := center + Vector2(d * 8, -2)
			draw_circle(eye, 4 + serial % 3, ink)
			draw_circle(eye - Vector2.ONE, 2, Color.WHITE)
		draw_arc(center, 10, 0.6, 2.5, 10, ink, 2)
	else:
		for i in 5:
			draw_circle(center + Vector2.RIGHT.rotated(serial + i * TAU / 5) * 15, 10, ink)
		draw_circle(center, 15, tint)
		draw_circle(center, 8, paper)
	draw_circle(Vector2(22, 21), 19, ink)
	draw_circle(Vector2(22, 21), 16, Color("703fa3"))
	var font := get_theme_font("font")
	draw_string(font, Vector2(4, 28), str(card.cost), HORIZONTAL_ALIGNMENT_CENTER, 36, 19)
	draw_rect(Rect2(6, 71, 159, 53), paper)
	var fs := mini(
		15,
		floori(151.0 * 15 / font.get_string_size(card.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	)
	draw_string(font, Vector2(6, 91), card.name, HORIZONTAL_ALIGNMENT_CENTER, 159, fs, ink)
	var stats: String = "АТК %d     HP %d" % [card.atk, card.hp] if card.hp else card.rarity
	draw_string(font, Vector2(6, 114), stats, HORIZONTAL_ALIGNMENT_CENTER, 159, 14, ink)
	if disabled:
		draw_rect(Rect2(0, 0, 171, 131), Color("16132364"))
