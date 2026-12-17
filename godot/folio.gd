extends Button
const Art = preload("res://paintings.gd")
## Ink miniature; the same drawing is used for inspection and in hand.
var compact := false
var painting: Texture2D
var card: Dictionary
var tint: Color
var code: String
var resting := 0.0
var motion: Tween


func configure(key: String, data: Dictionary, hue: Color, angle: float) -> void:
	card = data
	painting = Art.find(key)
	code = key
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
	var realm: int = {"C": 1, "S": 2, "B": 3, "I": 4}.get(code.left(1), 1)
	if code.begins_with("SP") or code.begins_with("F"):
		realm = (
			{"SP03": 1, "SP09": 1, "SP02": 2, "SP06": 2, "SP05": 3, "SP07": 3, "SP04": 4, "SP10": 4}
			. get(code, 1 + posmod(code.hash(), 4))
		)
	var backdrop := Art.find("L0%d" % realm)
	if card.has("realm"):
		realm = 1 if card.realm == "C" else 4
	var landscape := code.length() == 3 and code.begins_with("L")
	draw_texture_rect(painting if landscape else backdrop, Rect2(7, 7, 118, 104), false)
	if painting and not landscape:
		draw_circle(center, 43, Color("fff1c577"))
		draw_texture_rect(painting, Rect2(18, 12, 96, 96), false)
	elif not landscape:
		draw_set_transform(center * 0.26, 0, Vector2.ONE * 0.74)
		_insignia(center, ink)
		draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(8, 110, 116, 69), paper)
	draw_rect(Rect2(5, 108, 122, 3), ink)
	var gem := PackedVector2Array(
		[
			Vector2(19, 1),
			Vector2(37, 15),
			Vector2(32, 34),
			Vector2(19, 41),
			Vector2(4, 33),
			Vector2(1, 14),
			Vector2(19, 1)
		]
	)
	draw_colored_polygon(gem, Color("743cc1"))
	draw_polyline(gem, ink, 3, true)
	draw_line(Vector2(7, 15), Vector2(18, 6), Color("ffccff"), 4, true)
	var sash := PackedVector2Array(
		[
			Vector2(2, 112),
			Vector2(130, 112),
			Vector2(124, 129),
			Vector2(131, 147),
			Vector2(1, 147),
			Vector2(7, 129),
			Vector2(2, 112)
		]
	)
	draw_colored_polygon(sash, Color("ffdb7c") if not code.begins_with("F") else Color("7feadc"))
	draw_polyline(sash, ink, 2, true)
	var font := preload("res://lettering.gd").face()
	draw_string(font, Vector2(2, 28), str(int(card.cost)), HORIZONTAL_ALIGNMENT_CENTER, 34, 19)
	draw_multiline_string(
		font, Vector2(10, 128), card.name, HORIZONTAL_ALIGNMENT_CENTER, 112, 13, 2, ink
	)
	if card.hp:
		draw_string(
			font,
			Vector2(7, 166),
			"%d АТК  •  %d HP" % [card.atk, card.hp],
			HORIZONTAL_ALIGNMENT_CENTER,
			118,
			13,
			ink
		)
	else:
		draw_multiline_string(
			font, Vector2(8, 161), card.text, HORIZONTAL_ALIGNMENT_CENTER, 116, 10, 2, ink
		)
	if disabled:
		draw_rect(Rect2(5, 5, 122, 178), Color("16132352"))


# Enamel insignia, drawn in the coordinate space of the card.
func _insignia(center: Vector2, ink: Color) -> void:
	var gold := Color("ffca5f")
	var frost := Color("80f6ff")
	var scarlet := Color("ff6356")
	var jade := Color("80e699")
	draw_circle(center, 43, ink)
	draw_arc(center, 40, 0, TAU, 60, gold, 2, true)
	for n in 12:
		draw_circle(center + Vector2.UP.rotated(n * TAU / 12) * 35, 1.3, gold)
	match code:
		"SP04", "SP10":
			for n in 6:
				var ray := Vector2.UP.rotated(n * TAU / 6)
				draw_line(center, center + ray * 30, frost, 4, true)
				for d in [-1, 1]:
					draw_line(
						center + ray * 14,
						center + ray * 24 + ray.orthogonal() * d * 8,
						frost,
						3,
						true
					)
			draw_circle(center, 8, Color.WHITE if code == "SP04" else Color("7860ef"))
		"F05", "SP06":
			draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(42, 39),
						Vector2(66, 31),
						Vector2(90, 39),
						Vector2(85, 69),
						Vector2(66, 86),
						Vector2(47, 69)
					]
				),
				gold
			)
			draw_colored_polygon(
				PackedVector2Array(
					[Vector2(66, 37), Vector2(84, 43), Vector2(80, 66), Vector2(66, 78)]
				),
				Color("ce6938")
			)
			draw_circle(center, 8, frost if code == "F05" else ink)
		"F03", "SP11":
			for n in 4:
				draw_line(
					center,
					center + Vector2.UP.rotated(n * PI / 2) * 24,
					jade if code == "F03" else gold,
					15,
					true
				)
			draw_circle(center, 5, Color.WHITE)
		"SP05", "SP07":
			draw_circle(center + Vector2.DOWN * 7, 17, jade if code == "SP05" else scarlet)
			draw_colored_polygon(
				PackedVector2Array([Vector2(66, 29), Vector2(51, 57), Vector2(81, 57)]),
				jade if code == "SP05" else scarlet
			)
			draw_circle(Vector2(59, 61), 4, Color.WHITE)
		"SP08", "SP12":
			for n in 3:
				draw_arc(
					center,
					9 + 8 * n,
					n,
					n + 4,
					32,
					frost if code == "SP08" else Color("e599ff"),
					5,
					true
				)
		"F06", "SP09", "F02":
			for i in 3:
				var tip := center + Vector2((i - 1) * 16, abs(i - 1) * 9 - 26)
				draw_line(tip + Vector2.DOWN * 42, tip, gold, 5, true)
				draw_colored_polygon(
					PackedVector2Array([tip, tip + Vector2(-8, 15), tip + Vector2(8, 15)]),
					jade if code == "SP09" else scarlet
				)
		_:
			draw_colored_polygon(
				PackedVector2Array(
					[
						Vector2(68, 29),
						Vector2(44, 62),
						Vector2(62, 62),
						Vector2(55, 88),
						Vector2(89, 49),
						Vector2(70, 49),
						Vector2(80, 29)
					]
				),
				frost if code == "F01" else gold if code == "F04" else scarlet
			)
