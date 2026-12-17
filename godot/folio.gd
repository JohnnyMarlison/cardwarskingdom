extends Button
const Letters = preload("res://lettering.gd")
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
	painting = Art.card_face(key, data)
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
		Vector2.ONE * ((1.12 if up else 1.0) if compact else (1.23 if up else 1.0)),
		0.13
	)


func _reserve(frame: StyleBoxFlat, ink: Color, paper: Color) -> void:
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(5, 5, 132, 68), ink)
	if painting:
		draw_texture_rect(painting, Rect2(7, 5, 68, 68), false)
	var font := Letters.face()
	var title: String = card.name.get_slice(" ", card.name.count(" ")).capitalize()
	var fs := 13
	while fs > 8 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 65:
		fs -= 1
	draw_string(font, Vector2(72, 25), title, HORIZONTAL_ALIGNMENT_CENTER, 65, fs, paper)
	draw_circle(Vector2(88, 51), 15, Color("8243b9"))
	draw_string(font, Vector2(74, 57), str(int(card.cost)), HORIZONTAL_ALIGNMENT_CENTER, 28, 17)
	draw_string(
		font,
		Vector2(104, 47),
		"АТК %d" % card.atk,
		HORIZONTAL_ALIGNMENT_CENTER,
		33,
		9,
		Color("ff9280")
	)
	draw_string(
		font,
		Vector2(104, 62),
		"HP %d" % card.hp,
		HORIZONTAL_ALIGNMENT_CENTER,
		33,
		10,
		Color("9cffa4")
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
	if compact:
		_reserve(frame, ink, paper)
		return
	draw_style_box(frame, Rect2(0, 0, 132, 188))
	var realm: int = {"C": 1, "S": 2, "B": 3, "I": 4}.get(code.left(1), 1)
	if code.begins_with("SP") or code.begins_with("F"):
		realm = (
			{"SP03": 1, "SP09": 1, "SP02": 2, "SP06": 2, "SP05": 3, "SP07": 3, "SP04": 4, "SP10": 4}
			. get(code, 1 + posmod(code.hash(), 4))
		)
	if card.has("realm"):
		realm = 1 if card.realm == "C" else 4
	var backdrop := Art.find("L0%d" % realm)
	if code == "Cornlands":
		painting = backdrop
	var landscape := code == "Cornlands" or code.length() == 3 and code.begins_with("L")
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
	draw_colored_polygon(
		sash,
		Color("ffdb7c") if code.length() != 3 or not code.begins_with("F") else Color("7feadc")
	)
	draw_polyline(sash, ink, 2, true)
	var font := Letters.face()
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
	if card.has("realm"):
		_sigil(center)
		return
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


func _sigil(c: Vector2) -> void:
	var gold := Color("ffcc4c")
	var ice := Color("70efff")
	var leaf := Color("78ef8d")
	var red := Color("ff5f59")
	var violet := Color("c094ff")
	match code:
		"Primal Rage", "Toxic Toughness", "Brazenness":
			for j in [-1, 0, 1]:
				var x := float(j) * 15
				draw_colored_polygon(
					PackedVector2Array(
						[
							c + Vector2(x - 10, 21),
							c + Vector2(x + 6, -28 + absf(x)),
							c + Vector2(x + 1, 12)
						]
					),
					leaf if code == "Toxic Toughness" else red
				)
		"Cornish Rage", "Genie's Wish", "Portal To Nowhere":
			draw_arc(c, 22, -2.8, 2.1, 26, violet if code == "Portal To Nowhere" else gold, 8, true)
			draw_colored_polygon(
				PackedVector2Array([c + Vector2(-23, 25), c + Vector2(2, 26), c + Vector2(-13, 5)]),
				ice
			)
		"Cripple Seeds", "Legion of Pops", "Gang Up", "Underdogs", "BFFs":
			var tint := leaf if code == "Cripple Seeds" else gold
			for j in [-1, 0, 1]:
				draw_circle(c + Vector2(j * 17, absf(j) * 16 - 9), 9, tint)
			draw_arc(c, 24, .5, 2.65, 20, tint, 4, true)
		"Ghost of Maize", "Ghost Thief":
			draw_circle(c, 21, ice)
			draw_rect(Rect2(c + Vector2(-21, 0), Vector2(42, 20)), ice)
			for j in [-1, 1]:
				draw_circle(c + Vector2(j * 8, -2), 4, Color("211732"))
			for j in [-1, 0, 1]:
				draw_circle(c + Vector2(j * 14, 20), 7, ice)
		"Maize Arrow", "Glowing Green Shot", "Blue Comet", "Elven Bullying":
			draw_line(c + Vector2(-21, 21), c + Vector2(20, -20), leaf, 6, true)
			if code == "Blue Comet":
				draw_circle(c + Vector2(13, -14), 14, ice)
			else:
				draw_colored_polygon(
					PackedVector2Array(
						[c + Vector2(25, -25), c + Vector2(-2, -17), c + Vector2(17, 2)]
					),
					gold
				)
		"Frenzy Ring", "Blue Eye Ring", "Magic Ring", "Ring of Damage", "Lucky Penny":
			draw_arc(c, 22, 0, TAU, 40, gold, 8, true)
			draw_circle(c, 10, red if code == "Ring of Damage" else ice)
			draw_circle(c + Vector2(-5, -6), 4, Color.WHITE)
		"Lost Kung Fu Manual", "Abraca Amadeus", "School House", "Infant Scholar":
			for j in [-1, 1]:
				draw_rect(
					Rect2(c + Vector2(j * 13 - 11, -20), Vector2(22, 40)), violet if j == 1 else ice
				)
				for y in [-11, 0, 11]:
					draw_line(c + Vector2(j * 20, y), c + Vector2(j * 6, y), Color("49375b"), 2)
		_:
			var tint := red if code in ["Blood Transfusion", "Elf Blood"] else ice
			draw_colored_polygon(
				PackedVector2Array(
					[
						c + Vector2(0, -29),
						c + Vector2(23, -6),
						c + Vector2(0, 29),
						c + Vector2(-23, -6)
					]
				),
				tint
			)
			draw_colored_polygon(
				PackedVector2Array([c + Vector2(0, -29), c + Vector2(23, -6), c + Vector2(0, 29)]),
				violet
			)
