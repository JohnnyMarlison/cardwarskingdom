extends Skeleton3D
## Two rigid articulated limbs; decorations are local to the figure.
var elapsed := 0.0
var speed := 2.0
var swing := 0.0


func assemble(board, body: Node3D, unit: Dictionary, hue: String) -> void:
	var index := int(str(unit.get("key", "N01")).right(1))
	costume(board, body, unit.get("key", "C01"), hue)
	speed = 1.4 + index * 0.32
	elapsed = float(unit.uid) * 0.5
	body.scale = Vector3(0.89 + index * 0.024, 0.84 + index * 0.045, 1)
	for i in 2:
		var d := i * 2 - 1
		var joint := add_bone("wing%d" % i)
		var origin := Vector3(d * 0.54, 0.85, 0.08)
		set_bone_rest(joint, Transform3D(Basis.IDENTITY, origin))
		set_bone_pose_position(joint, origin)
		var arm := BoneAttachment3D.new()
		add_child(arm)
		arm.bone_idx = joint
		board.orb(arm, Vector3(d * 0.12, -0.13, 0.04), Vector3(0.33, 0.45, 0.36), hue)
		match unit.suit:
			"C":
				var leaf: Node3D = board.orb(
					body, Vector3(d * 0.18, 1.49, 0), Vector3(0.2, 0.59, 0.22), "88ba57"
				)
				leaf.rotation.z = -0.71 * d
			"S":
				board.orb(body, Vector3(d * 0.45, 1.28, 0.23), Vector3.ONE * 0.39, "fff1cb")
				board.orb(body, Vector3(d * 0.45, 1.31, 0.39), Vector3.ONE * 0.16, "e84e81")
			"I":
				var ice := CylinderMesh.new()
				ice.radial_segments = 5
				ice.top_radius = 0.0
				board.shape(
					arm, ice, Vector3(d * 0.17, 0.22, 0), Vector3(0.38, 0.5, 0.35), "c7fbff"
				)
			"B":
				board.orb(body, Vector3(d * 0.3, 1.41, 0.16), Vector3.ONE * 0.44, "367655")
				board.orb(body, Vector3(d * 0.32, 1.5, 0.27), Vector3.ONE * 0.18, "bef461")
			"N":
				board.cube(arm, Vector3(d * 0.1, 0, 0.08), Vector3(0.44, 0.13, 0.44), "ffb74c")
	for j in index:
		var a := (float(j) - (index - 1) * 0.5) * 0.39
		var jewel: Node3D = board.cube(
			body, Vector3(sin(a) * 0.47, 1.29, cos(a) * 0.46), Vector3.ONE * 0.11, "fff3bf"
		)
		jewel.rotation.z = PI * 0.25


func _process(delta: float) -> void:
	elapsed += delta * speed
	swing = maxf(0, swing - delta * 3.4)
	for i in get_bone_count():
		var a := (2 * i - 1) * (0.32 * sin(elapsed) + swing * 1.8)
		set_bone_pose_rotation(i, Quaternion(Vector3.BACK, a))


func costume(board, body: Node3D, key: String, hue: String) -> void:
	var gold := "ffd880"
	var top := Vector3.UP * 1.48
	match key:
		"C04", "C05", "B05", "I05":
			var hat := CylinderMesh.new()
			hat.top_radius = 0.0 if key != "C04" else 0.38
			hat.radial_segments = 8
			var cloth: String = {"C04": "d59142", "C05": "754634", "B05": "924473", "I05": "4161ab"}[key]
			board.orb(body, top, Vector3(1.85, 0.16, 1.55), cloth)
			board.shape(body, hat, top + Vector3.UP * 0.28, Vector3(1, 0.35, 1), cloth)
			board.orb(body, top + Vector3(0, 0.19, 0.37), Vector3.ONE * 0.22, gold)
		"B02", "N01", "N03":
			var trunk := key != "B02"
			board.orb(
				body, Vector3(0, 0.75, 0.72), Vector3(0.4, 0.91 if trunk else 0.26, 0.26), hue
			)
			for d in [-1, 1]:
				board.orb(body, Vector3(d * 0.58, 1.15, 0), Vector3(0.62, 0.84, 0.25), hue)
				board.orb(body, Vector3(d * 0.13, 0.74, 0.85), Vector3.ONE * 0.074, "372345")
		"B04", "B03", "I04":
			for d in [-1, 1]:
				for i in 3:
					var fin: Node3D = board.orb(
						body,
						Vector3(d * (0.6 + i * 0.19), 1.1, 0),
						Vector3(0.35, 0.94 - i * 0.14, 0.18),
						hue
					)
					fin.rotation.z = d * (0.64 if key == "I04" else -0.47)
		"C01", "N02", "I01":
			board.orb(body, Vector3(0, 0.81, 0.68), Vector3(0.6, 0.36, 0.37), "ffedc5")
			board.orb(body, Vector3(0, 0.86, 0.87), Vector3.ONE * 0.16, "252039")
		_:
			for i in int(key.right(1)) + 2:
				var a := i * TAU / (int(key.right(1)) + 2)
				var petal: Node3D = board.cube(
					body,
					top + Vector3(0.46 * cos(a), 0, 0.42 * sin(a)),
					Vector3(0.22, 0.52, 0.22),
					gold if i % 2 else hue
				)
				petal.rotation.z = cos(a) * 0.38
