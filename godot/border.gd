extends Node3D
## Scenery behind the picking plane. No shared RNG with battle or rewards.
const COLORS = ["ebb142", "ed87ae", "518c76", "80ceef"]
var season := -1


func grow(board, level: int) -> void:
	var kind: int = [0, 0, 1, 2, 3, 1, 2, 3][level]
	if season == kind:
		return
	season = kind
	for old in get_children():
		old.queue_free()
	var dice := RandomNumberGenerator.new()
	dice.seed = 37 + kind
	var hue: String = COLORS[kind]
	for side in [-1, 1]:
		for i in 19:
			var at := Vector3(i - 9, -0.96, side * dice.randf_range(4.85, 5.6))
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
				1, 2:
					board.orb(
						self, at + Vector3.UP * height * 0.5, Vector3(0.27, height, 0.27), "ffe0af"
					)
					var cap := Vector3(1.25, 0.45, 1.25) if kind == 2 else Vector3.ONE * 1.16
					board.orb(
						self, tip, cap, hue if i % 2 else ("b84b43" if kind == 2 else "ffe0d9")
					)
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
