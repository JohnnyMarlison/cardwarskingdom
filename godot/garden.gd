extends Node3D
## Lane miniatures live outside the pick plane and are rebuilt only on terrain changes.
const GROUND = ["65432c", "703d59", "205753", "31597a"]
var land := [-1, -1, -1, -1]
var plots := [null, null, null, null]
var forts := [null, null]


func sync(board, biomes: Array, hp: Array) -> void:
	# Terrain is still used by the rules, not marked on every empty slot.
	land = biomes.duplicate()
	for side in 2:
		if hp[side] > 0:
			if not forts[side]:
				forts[side] = tower(board, side)
			forts[side].get_node("Health").text = "%d HP" % hp[side]
		elif forts[side]:
			var old: Node3D = forts[side]
			forts[side] = null
			var fall := old.create_tween()
			fall.tween_property(old, "rotation:z", 1.35, 0.2)
			fall.tween_property(old, "scale", Vector3.ONE * 0.01, 0.25)
			fall.tween_callback(old.queue_free)


func tower(board, side: int) -> Node3D:
	var base := Node3D.new()
	add_child(base)
	base.position = board.point(3, side) + Vector3(1.57, 0, 0)
	board.cube(base, Vector3.UP * 0.51, Vector3(0.64, 1.02, 0.78), "a194ba")
	board.cube(base, Vector3.UP * 1.03, Vector3(0.78, 0.16, 0.85), "665c91")
	for x in [-0.28, 0.28]:
		board.cube(base, Vector3(x, 1.19, 0), Vector3(0.19, 0.24, 0.82), "d2c9ec")
	var label := Label3D.new()
	label.name = "Health"
	label.position = Vector3(0, 1.63, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.008
	base.add_child(label)
	return base
