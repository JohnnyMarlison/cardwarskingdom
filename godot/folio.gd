extends Button
## Ink miniature; the same drawing is used for inspection and in hand.
var compact := false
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
	custom_minimum_size = Vector2(132, 188)
	pivot_offset = Vector2(66, 181)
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
	motion.tween_property(
		self,
		"scale",
		Vector2.ONE * ((0.83 if up else 0.59) if compact else (1.23 if up else 1.0)),
		0.13
	)


func _draw() -> void:
	var ink := Color("221934")
	var paper := Color("fff1c5")
	var center := Vector2(66, 58)
	var frame := StyleBoxFlat.new()
	frame.set_corner_radius_all(12)
	frame.set_border_width_all(4)
	frame.border_color = ink
	frame.bg_color = tint
	frame.shadow_size = 4
	frame.shadow_offset = Vector2(1, 3)
	draw_style_box(frame, Rect2(0, 0, 132, 188))
	draw_rect(Rect2(8, 9, 116, 102), tint.lightened(0.54))
	draw_circle(center, 42, tint.lightened(0.24))
	if painting:
		draw_texture_rect(painting, Rect2(15, 8, 102, 102), false)
	else:
		for i in 6:
			var axis := Vector2.RIGHT.rotated(i * PI / 3 + serial)
			draw_circle(center + axis * 23, 14, ink)
		draw_circle(center, 22, tint)
		draw_circle(center, 11, paper)
	draw_rect(Rect2(8, 110, 116, 69), paper)
	draw_rect(Rect2(5, 108, 122, 3), ink)
	draw_circle(Vector2(19, 21), 18, ink)
	draw_circle(Vector2(19, 21), 15, Color("673598"))
	var font := preload("res://lettering.gd").face()
	draw_string(font, Vector2(2, 28), str(int(card.cost)), HORIZONTAL_ALIGNMENT_CENTER, 34, 19)
	draw_multiline_string(
		font, Vector2(10, 128), card.name, HORIZONTAL_ALIGNMENT_CENTER, 112, 13, 2, ink
	)
	var line: String = (
		"%d АТК  •  %d HP" % [card.atk, card.hp]
		if card.hp
		else (
			"Земля"
			if card.name in ["Corn Field", "Candy Meadow", "Ice Field", "Swamp"]
			else "Заклинание"
		)
	)
	draw_string(font, Vector2(7, 166), line, HORIZONTAL_ALIGNMENT_CENTER, 118, 13, ink)
	if disabled:
		draw_rect(Rect2(5, 5, 122, 178), Color("16132352"))
