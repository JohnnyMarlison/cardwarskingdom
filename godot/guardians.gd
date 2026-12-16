extends Node3D
## Original champion miniatures: wind, harvest and tide. Position away from lane picks.
const PALETTE = ["9c99ff", "ffc852", "4ed8cf", "ff93be", "78bbff", "aada78"]
var pieces: Array = []
var hp := [0, 0]


func setup(board, hero: int, chapter: int) -> void:
	for old in pieces:
		old.queue_free()
	pieces.clear()
	hp = [0, 0]
	for p in 2:
		var style: int = hero if p == 0 else [2, 5, 3, 0, 4, 3, 1, 1][chapter]
		var piece := Node3D.new()
		add_child(piece)
		piece.position = Vector3(6.8 if p else -6.8, 1.1, -2.25 if p else 2.25)
		piece.rotation.y = -0.4 if p else 0.4
		pieces.append(piece)
		var hue: String = PALETTE[style]
		board.shape(piece, CylinderMesh.new(), Vector3.ZERO, Vector3(1.9, 0.15, 1.9), "ffda87")
		var robe := CylinderMesh.new()
		robe.radial_segments = 8
		robe.top_radius = 0.32
		board.shape(piece, robe, Vector3.UP * 0.6, Vector3(1.3, 0.54, 1.3), hue)
		board.orb(piece, Vector3.UP * 1.33, Vector3(1.32, 1.15, 1.24), "192442")
		for d in [-1, 1]:
			board.orb(piece, Vector3(0.23 * d, 1.44, 0.58), Vector3(0.12, 0.23, 0.12), hue)
			var wing: Node3D = board.orb(
				piece, Vector3(0.69 * d, 1.1, 0), Vector3(0.43, 1.12, 0.55), hue
			)
			wing.rotation.z = -d * (0.32 + 0.14 * style)
		for i in style + 3:
			var a := TAU * i / (style + 3)
			var spike := CylinderMesh.new()
			spike.top_radius = 0
			spike.radial_segments = 5
			board.shape(
				piece,
				spike,
				Vector3(0.42 * cos(a), 1.91, 0.42 * sin(a)),
				Vector3(0.3, 0.29, 0.3),
				"ffe69b"
			)
		var gem: Node3D = board.cube(
			piece, Vector3(0, 1.02, 0.55), Vector3.ONE * 0.32, "ff826e" if p else "88ffdf"
		)
		gem.rotation.z = PI / 4


func update_health(values: Array) -> void:
	for p in pieces.size():
		if values[p] < hp[p]:
			var piece: Node3D = pieces[p]
			var recoil := piece.create_tween()
			recoil.tween_property(piece, "rotation:x", -0.29, 0.12)
			recoil.tween_property(piece, "rotation:x", 0, 0.24)
		hp[p] = values[p]
