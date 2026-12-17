extends Node3D
## Lane miniatures live outside the pick plane and are rebuilt only on terrain changes.
const GROUND = ["65432c", "703d59", "205753", "31597a"]
var land := [-1, -1, -1, -1]
var plots := [null, null, null, null]
var forts := [null, null]


func sync(board, biomes: Array, hp: Array) -> void:
	for lane in 4:
		if land[lane] == biomes[lane]:
			continue
		land[lane] = biomes[lane]
		if plots[lane]:
			plots[lane].queue_free()
		var plot := Node3D.new()
		add_child(plot)
		plots[lane] = plot
		for side in 2:
			var center: Vector3 = board.point(lane, side)
			var biome: int = biomes[lane]
			board.shape(
				plot, CylinderMesh.new(), center, Vector3(2.02, 0.018, 1.62), board.BIOMES[biome]
			)
			board.shape(plot, CylinderMesh.new(), center, Vector3(1.9, 0.024, 1.5), GROUND[biome])
			for i in 2:
				var pos := center + Vector3(1.2 if i % 2 else -1.2, 0.04, 0.13)
				var height := 0.26 + (i * 17 + lane * 3) % 5 * 0.055
				match biome:
					0:
						board.cube(
							plot,
							pos + Vector3.UP * height * 0.5,
							Vector3(0.06, height, 0.06),
							"6fab50"
						)
						board.orb(
							plot, pos + Vector3.UP * height, Vector3(0.13, 0.28, 0.13), "ffcf42"
						)
						var leaf: Node3D = board.orb(
							plot,
							pos + Vector3.UP * height * 0.46,
							Vector3(0.32, 0.1, 0.11),
							"ace063"
						)
						leaf.rotation.z = 0.6
					1:
						board.cube(
							plot,
							pos + Vector3.UP * height * 0.5,
							Vector3(0.05, height, 0.05),
							"ffedd6"
						)
						board.orb(
							plot,
							pos + Vector3.UP * height,
							Vector3(0.29, 0.29, 0.17),
							"ff7aa7" if i % 2 else "ffc78f"
						)
						board.orb(
							plot,
							pos + Vector3(0, height, 0.08),
							Vector3(0.16, 0.16, 0.04),
							"fff4d3"
						)
					2:
						board.orb(plot, pos, Vector3(0.36, 0.06, 0.39), "77cf85")
						var bubble: Node3D = board.orb(
							plot, pos + Vector3.UP * 0.1, Vector3.ONE * 0.12, "98ffd7"
						)
						var pulse := bubble.create_tween().set_loops()
						pulse.tween_property(bubble, "position:y", height, 1.3 + height)
						pulse.tween_property(bubble, "position:y", 0.1, 0.9)
					3:
						var gem := CylinderMesh.new()
						gem.radial_segments = 5
						gem.top_radius = 0
						var shard: Node3D = board.shape(
							plot,
							gem,
							pos + Vector3.UP * height * 0.54,
							Vector3(0.31, height * 0.75, 0.33),
							"b0efff"
						)
						shard.rotation.z = sin(i) * 0.32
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
