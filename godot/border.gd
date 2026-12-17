extends Node3D
## Scenery behind the picking plane. No shared RNG with battle or rewards.
const COLORS = ["ebb142", "ed87ae", "518c76", "80ceef"]
var season := -1


func grow(board, kind: int) -> void:
	if season == kind:
		return
	season = kind
	board.turf.set_shader_parameter("realm", kind)
	board.mill.visible = kind == 0
	board.grass.visible = kind == 0
	for old in get_children():
		old.queue_free()
	var dice := RandomNumberGenerator.new()
	dice.seed = 37 + kind
	var hue: String = COLORS[kind]
	for side in [-1, 1]:
		for i in 19:
			var at := Vector3(i - 9, -0.96, side * dice.randf_range(5.25, 5.9))
			board.orb(
				self, at, Vector3(2.6, 1.15, 2.1), ["827732", "9d4866", "265553", "447a9e"][kind]
			)
			var height := dice.randf_range(0.65, 1.6) * (1.0 if side < 0 else 0.46)
			var tip := at + Vector3.UP * height
			match kind:
				0:
					for j in 3:
						var delta := Vector3((j - 1) * 0.21, 0, j * 0.14)
						board.cube(
							self,
							at + delta + Vector3.UP * height * 0.5,
							Vector3(0.07, height, 0.07),
							"789439"
						)
						board.orb(self, tip + delta, Vector3(0.21, 0.62, 0.24), hue)
				1:
					var base := Vector3(at.x, 0, at.z)
					var h := height * .62
					var cake: Node3D = board.shape(
						self,
						CylinderMesh.new(),
						base + Vector3.UP * h * .5,
						Vector3(.89, h * .5, .89),
						"cb6681"
					)
					cake.rotation.z = .13 * sin(i)
					board.orb(self, base + Vector3.UP * h, Vector3(.94, .24, .94), "fff0da")
					board.orb(self, base + Vector3.UP * (h + .15), Vector3(.24, .25, .24), "e43160")
					if i % 3 == 0:
						var stick := base + Vector3(.41, 0, -.35)
						board.cube(
							self, stick + Vector3.UP * h, Vector3(.065, h * 2, .065), "fffcef"
						)
						for j in 3:
							board.orb(
								self,
								stick + Vector3.UP * h * 2 + Vector3.BACK * j * .06,
								Vector3(.74 - j * .23, .74 - j * .23, .21),
								"fff2d3" if j == 1 else "ec4381"
							)
				2:
					board.orb(
						self, at + Vector3.UP * height * 0.5, Vector3(0.27, height, 0.27), "ffe0af"
					)
					var cap := Vector3(1.25, 0.45, 1.25)
					board.orb(self, tip, cap, hue if i % 2 else "b84b43")
					board.orb(
						self, tip + cap.y * Vector3.UP * 0.47, Vector3(0.24, 0.11, 0.21), "ffefd6"
					)
				3:
					var crystal := CylinderMesh.new()
					crystal.radial_segments = 5
					crystal.top_radius = 0
					var shard: Node3D = board.shape(
						self, crystal, tip, Vector3(1.45, height, 1.45), hue if i % 2 else "dbf5ff"
					)
					shard.rotation.z = dice.randf_range(-0.3, 0.3)
