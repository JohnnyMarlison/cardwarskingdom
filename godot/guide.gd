extends Node2D
var board
var ghost: Control
var trail := PackedVector2Array()
var clock := 0.0
var cost := -1
var card := ""


func clear() -> void:
	if is_instance_valid(ghost):
		ghost.free()
	ghost = null
	cost = -1
	card = ""
	trail.clear()
	queue_redraw()


func update_view(delta: float) -> void:
	clock += delta
	if board.locked() or board.selection not in ["play", "attack"] or board.source < 0:
		if cost >= 0:
			clear()
		return
	var g = board.game
	var source: int = board.source
	var side: Dictionary = g.sides[0]
	if board.selection == "attack":
		if card != "":
			clear()
		cost = side.row[source].attack_cost
	else:
		var id: String = side.hand[source]
		if id != card:
			clear()
			card = id
		cost = g.data.cards[id].cost
		var mouse: Vector2 = board.pointer
		if board.dragging and mouse.distance_to(board.origin) > 12:
			if not ghost:
				ghost = preload("res://folio.gd").new()
				ghost.configure(
					id,
					board._hand_info(id, source),
					Color(board.COLORS.get(g.data.factions[id], "ffc566")),
					0
				)
				ghost.pivot_offset = Vector2(66, 94)
				ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ghost.scale = Vector2.ONE * 0.73
				ghost.modulate.a = 0.87
				add_child(ghost)
			ghost.position = mouse - ghost.pivot_offset - Vector2(0, 76)
			ghost.rotation = clampf((mouse.x - board.origin.x) * 0.0006, -0.22, 0.22)
			trail.append(mouse)
			if trail.size() > 12:
				trail.remove_at(0)
	queue_redraw()


func _draw() -> void:
	if cost < 0:
		return
	var g = board.game
	var enough: bool = cost <= g.sides[0].energy
	var ink := Color("271939")
	var at: Vector2 = board.panel.offset + Vector2(137, 498)
	var font := preload("res://lettering.gd").face(true)
	draw_circle(at, 26, ink)
	draw_circle(at, 22, Color("8050d8") if enough else Color("ca3d44"))
	draw_string(font, at + Vector2(-25, 7), "−%d" % cost, HORIZONTAL_ALIGNMENT_CENTER, 50, 19)
	for i in trail.size():
		draw_circle(
			trail[i] + Vector2(sin(clock * 10 + i) * 7, 0), i * 0.55, Color(0.8, 0.55, 1, i / 15.0)
		)
	if not enough or (not g.turn and card != "" and not g.cheap(card)):
		return
	for p in 2:
		for j in 4:
			var u = g.sides[p].row[j]
			if card == "":
				if not p or not u:
					continue
			elif g.data.cards[card].hp:
				if p or u or (not g.turn and not g.cheap(card)):
					continue
			else:
				if not u:
					continue
				if (
					p
					!= int(
						(
							card in g.Book.HOSTILE
							or (
								card
								in ["SP01", "SP04", "SP05", "SP07", "SP10", "SP12", "F01", "F04"]
							)
						)
					)
				):
					continue
				if card == "SP03" and u.suit != "C":
					continue
				if card.begins_with("L") and g.EARTH.find(card) == u.land:
					continue
			var points := PackedVector2Array()
			for n in 7:
				var a := n * TAU / 6
				var pos: Vector3 = (
					board.point(j, p)
					+ Vector3(cos(a), 0.04, sin(a)) * (0.98 + 0.06 * sin(clock * 6))
				)
				points.append(board.camera.unproject_position(pos))
			var tone := Color("ff985e") if p else Color("83ffe0")
			draw_polyline(points, ink, 6, true)
			draw_polyline(points, tone, 3, true)
